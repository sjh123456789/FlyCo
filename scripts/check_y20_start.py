#!/usr/bin/env python3
import argparse
import math
import sys
import time

import rospy
from nav_msgs.msg import Odometry


def parse_args():
    parser = argparse.ArgumentParser(
        description="Verify that the AirSim drone is stationary at the Y20 start."
    )
    parser.add_argument(
        "--topic", default="/airsim_node/drone_1/odom_local_enu"
    )
    parser.add_argument("--start-x", type=float, default=0.0)
    parser.add_argument("--start-y", type=float, default=0.0)
    parser.add_argument("--position-tolerance", type=float, default=0.75)
    parser.add_argument("--speed-tolerance", type=float, default=0.10)
    parser.add_argument("--stable-samples", type=int, default=5)
    parser.add_argument("--timeout", type=float, default=20.0)
    return parser.parse_args()


def main():
    args = parse_args()
    rospy.init_node("check_y20_start", anonymous=True, disable_signals=True)

    deadline = time.monotonic() + args.timeout
    stable_count = 0
    last_state = None

    while time.monotonic() < deadline and not rospy.is_shutdown():
        remaining = max(0.1, deadline - time.monotonic())
        try:
            msg = rospy.wait_for_message(
                args.topic, Odometry, timeout=min(2.0, remaining)
            )
        except rospy.ROSException:
            continue

        position = msg.pose.pose.position
        velocity = msg.twist.twist.linear
        horizontal_error = math.hypot(
            position.x - args.start_x, position.y - args.start_y
        )
        speed = math.sqrt(
            velocity.x * velocity.x
            + velocity.y * velocity.y
            + velocity.z * velocity.z
        )
        last_state = (position.x, position.y, position.z, horizontal_error, speed)

        if (
            horizontal_error <= args.position_tolerance
            and speed <= args.speed_tolerance
        ):
            stable_count += 1
            if stable_count >= args.stable_samples:
                print(
                    "Y20 start verified: "
                    f"position=({position.x:.3f}, {position.y:.3f}, {position.z:.3f}), "
                    f"speed={speed:.3f} m/s"
                )
                return 0
        else:
            stable_count = 0

    if last_state is None:
        print(f"No odometry received from {args.topic}.", file=sys.stderr)
    else:
        x, y, z, horizontal_error, speed = last_state
        print(
            "Drone is not stationary at the Y20 start: "
            f"position=({x:.3f}, {y:.3f}, {z:.3f}), "
            f"horizontal_error={horizontal_error:.3f} m, speed={speed:.3f} m/s. "
            "Restart the UE simulation before recording or replaying.",
            file=sys.stderr,
        )
    return 1


if __name__ == "__main__":
    sys.exit(main())
