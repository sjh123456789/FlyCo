#!/usr/bin/env python3
import argparse
import select
import sys
import termios
import threading
import time
import tty

import rospy
from sensor_msgs.msg import Joy


class FakeJoyKeyboard:
    """
    Keyboard-to-/joy publisher for FlyCo.

    Default Xbox-like mapping:
      A  -> buttons[0]
      B  -> buttons[1]
      X  -> buttons[2]
      Y  -> buttons[3]
      LB -> buttons[4]
      RB -> buttons[5]
      LT -> axes[2], released=1.0, pressed=-1.0
      RT -> axes[5], released=1.0, pressed=-1.0
    """

    def __init__(self, args):
        self.args = args
        rospy.init_node("fake_joy_keyboard", anonymous=True)

        self.pub = rospy.Publisher(args.topic, Joy, queue_size=20)
        self.lock = threading.Lock()

        self.axes = [0.0] * args.axes_count
        self.buttons = [0] * args.buttons_count
        self._set_neutral_locked()

        self.running = True
        self.publisher_thread = threading.Thread(target=self._publish_loop, daemon=True)

    def _set_neutral_locked(self):
        self.axes = [0.0] * self.args.axes_count
        self.buttons = [0] * self.args.buttons_count

        if 0 <= self.args.lt_axis < self.args.axes_count:
            self.axes[self.args.lt_axis] = self.args.trigger_released
        if 0 <= self.args.rt_axis < self.args.axes_count:
            self.axes[self.args.rt_axis] = self.args.trigger_released

    def start(self):
        self.publisher_thread.start()
        rospy.sleep(0.5)

    def stop(self):
        self.running = False
        self.publisher_thread.join(timeout=1.0)

    def _publish_loop(self):
        rate = rospy.Rate(self.args.hz)
        while not rospy.is_shutdown() and self.running:
            with self.lock:
                msg = Joy()
                msg.header.stamp = rospy.Time.now()
                msg.axes = list(self.axes)
                msg.buttons = list(self.buttons)
            self.pub.publish(msg)
            rate.sleep()

    def neutral(self, delay=0.15):
        with self.lock:
            self._set_neutral_locked()
        time.sleep(delay)

    def press_button(self, index, name, duration=None):
        duration = self.args.press_duration if duration is None else duration
        rospy.loginfo(f"[fake_joy] press {name}, button index={index}")

        self.neutral(0.10)
        with self.lock:
            self.buttons[index] = 1
        time.sleep(duration)

        self.neutral(0.20)

    def press_triggers(self, duration=None):
        duration = self.args.trigger_duration if duration is None else duration
        rospy.loginfo(
            f"[fake_joy] press LT+RT, axes=({self.args.lt_axis}, {self.args.rt_axis})"
        )

        self.neutral(0.10)
        with self.lock:
            self.axes[self.args.lt_axis] = self.args.trigger_pressed
            self.axes[self.args.rt_axis] = self.args.trigger_pressed
        time.sleep(duration)

        self.neutral(0.20)

    def unlock(self):
        # Your joy_control log says:
        #   trigger LT+RT to unlock
        #   press A to start joy control
        self.press_triggers()
        self.press_button(self.args.button_a, "A")

    def before_ui(self):
        # README workflow:
        #   LB initialize all modules
        #   Y start initial flight
        self.press_button(self.args.button_lb, "LB")
        time.sleep(self.args.before_ui_delay)
        self.press_button(self.args.button_y, "Y")

    def after_ui(self):
        # README workflow:
        #   X enable all services
        #   RB start autonomous scanning flight
        self.press_button(self.args.button_x, "X")
        time.sleep(1.0)
        self.press_button(self.args.button_rb, "RB")

    def stop_joy_control(self):
        self.press_button(self.args.button_b, "B")

    def print_help(self):
        print(
            f"""
================ FlyCo Fake Joystick ================

Single key mode:
  u : unlock manual joy control = LT + RT, then A
  a : press A     start manual joy control
  b : press B     stop manual joy control
  l : press LB    initialize all modules
  y : press Y     start initial flight
  x : press X     enable all services
  r : press RB    start autonomous scanning flight

Sequence mode:
  1 : before UI sequence = LB + Y
  2 : after UI sequence  = X + RB

Other:
  n : publish neutral joy
  h : show this help
  q : quit

Current mapping:
  A  buttons[{self.args.button_a}]
  B  buttons[{self.args.button_b}]
  X  buttons[{self.args.button_x}]
  Y  buttons[{self.args.button_y}]
  LB buttons[{self.args.button_lb}]
  RB buttons[{self.args.button_rb}]
  LT axes[{self.args.lt_axis}], released={self.args.trigger_released}, pressed={self.args.trigger_pressed}
  RT axes[{self.args.rt_axis}], released={self.args.trigger_released}, pressed={self.args.trigger_pressed}

Topic:
  {self.args.topic}

=====================================================
"""
        )

    def run_interactive(self):
        self.print_help()

        old_settings = termios.tcgetattr(sys.stdin)
        try:
            tty.setcbreak(sys.stdin.fileno())

            while not rospy.is_shutdown() and self.running:
                if select.select([sys.stdin], [], [], 0.1)[0]:
                    ch = sys.stdin.read(1).lower()

                    if ch == "q":
                        print("\nquit fake joystick")
                        break
                    elif ch == "h":
                        self.print_help()
                    elif ch == "n":
                        print("neutral")
                        self.neutral()
                    elif ch == "u":
                        self.unlock()
                    elif ch == "a":
                        self.press_button(self.args.button_a, "A")
                    elif ch == "b":
                        self.press_button(self.args.button_b, "B")
                    elif ch == "l":
                        self.press_button(self.args.button_lb, "LB")
                    elif ch == "y":
                        self.press_button(self.args.button_y, "Y")
                    elif ch == "x":
                        self.press_button(self.args.button_x, "X")
                    elif ch == "r":
                        self.press_button(self.args.button_rb, "RB")
                    elif ch == "1":
                        self.before_ui()
                    elif ch == "2":
                        self.after_ui()
                    else:
                        print(f"\nunknown key: {repr(ch)}, press h for help")

        finally:
            termios.tcsetattr(sys.stdin, termios.TCSADRAIN, old_settings)
            self.neutral(0.2)
            self.stop()

    def run_command(self, cmd):
        cmd = cmd.lower()

        if cmd == "unlock":
            self.unlock()
        elif cmd == "before_ui":
            self.before_ui()
        elif cmd == "after_ui":
            self.after_ui()
        elif cmd == "a":
            self.press_button(self.args.button_a, "A")
        elif cmd == "b":
            self.press_button(self.args.button_b, "B")
        elif cmd == "lb":
            self.press_button(self.args.button_lb, "LB")
        elif cmd == "y":
            self.press_button(self.args.button_y, "Y")
        elif cmd == "x":
            self.press_button(self.args.button_x, "X")
        elif cmd == "rb":
            self.press_button(self.args.button_rb, "RB")
        elif cmd == "neutral":
            self.neutral(0.5)
        else:
            raise ValueError(f"Unknown command: {cmd}")


def build_arg_parser():
    parser = argparse.ArgumentParser(description="Keyboard fake joystick for FlyCo.")
    parser.add_argument(
        "command",
        nargs="?",
        default="interactive",
        choices=[
            "interactive",
            "unlock",
            "before_ui",
            "after_ui",
            "a",
            "b",
            "lb",
            "y",
            "x",
            "rb",
            "neutral",
        ],
        help="Run one command or interactive keyboard mode.",
    )

    parser.add_argument("--topic", default="/joy")
    parser.add_argument("--hz", type=float, default=30.0)
    parser.add_argument("--axes-count", type=int, default=8)
    parser.add_argument("--buttons-count", type=int, default=12)

    parser.add_argument("--button-a", type=int, default=0)
    parser.add_argument("--button-b", type=int, default=1)
    parser.add_argument("--button-x", type=int, default=2)
    parser.add_argument("--button-y", type=int, default=3)
    parser.add_argument("--button-lb", type=int, default=4)
    parser.add_argument("--button-rb", type=int, default=5)

    parser.add_argument("--lt-axis", type=int, default=2)
    parser.add_argument("--rt-axis", type=int, default=5)
    parser.add_argument("--trigger-released", type=float, default=1.0)
    parser.add_argument("--trigger-pressed", type=float, default=-1.0)

    parser.add_argument("--press-duration", type=float, default=0.45)
    parser.add_argument("--trigger-duration", type=float, default=0.80)
    parser.add_argument(
        "--before-ui-delay",
        type=float,
        default=4.0,
        help="Delay between LB initialization and Y initial-flight trigger.",
    )

    return parser


def main():
    args = build_arg_parser().parse_args()
    joy = FakeJoyKeyboard(args)
    joy.start()

    if args.command == "interactive":
        joy.run_interactive()
    else:
        joy.run_command(args.command)
        joy.stop()


if __name__ == "__main__":
    main()
