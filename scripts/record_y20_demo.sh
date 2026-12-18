#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
WORKSPACE="$ROOT_DIR/planner_simulator"
OUTPUT_DIR="${1:-$ROOT_DIR/recordings/y20}"
TIMESTAMP="$(date +'%Y-%m-%d_%H-%M-%S')"
BAG_FILE="$OUTPUT_DIR/y20_demo_${TIMESTAMP}.bag"

source /opt/ros/noetic/setup.bash
source /home/sjh/anaconda3/etc/profile.d/conda.sh
conda activate flyco
source "$WORKSPACE/devel/setup.bash"

command -v rosbag >/dev/null 2>&1 || {
  echo "rosbag is not available." >&2
  exit 1
}

mkdir -p "$OUTPUT_DIR"

if ! rosnode list >/dev/null 2>&1; then
  echo "ROS is not running. Start the Y20 stack first, but do not start the flight." >&2
  exit 1
fi

if ! "$SCRIPT_DIR/check_y20_start.py" --timeout 20; then
  echo "Recording was not started. Restart UE so the drone returns to the origin." >&2
  exit 1
fi

THROTTLE_PIDS=()
RECORDER_PID=""

cleanup() {
  trap - INT TERM EXIT
  if [[ -n "$RECORDER_PID" ]] && kill -0 "$RECORDER_PID" 2>/dev/null; then
    kill -INT "$RECORDER_PID" 2>/dev/null || true
    wait "$RECORDER_PID" 2>/dev/null || true
  fi
  if [[ ${#THROTTLE_PIDS[@]} -gt 0 ]]; then
    kill -TERM "${THROTTLE_PIDS[@]}" 2>/dev/null || true
    wait "${THROTTLE_PIDS[@]}" 2>/dev/null || true
  fi
  if [[ -f "$BAG_FILE" ]]; then
    echo "Saved Y20 demo bag: $BAG_FILE"
    rosbag info "$BAG_FILE" | sed -n '1,12p' || true
  fi
}
trap cleanup INT TERM EXIT

start_throttle() {
  local input_topic="$1"
  local rate="$2"
  local output_topic="$3"
  rosrun topic_tools throttle messages "$input_topic" "$rate" "$output_topic" >/dev/null 2>&1 &
  THROTTLE_PIDS+=("$!")
}

# Cumulative paths and maps grow throughout a run, so record bounded-rate copies.
start_throttle /traj_server/exec_traj 2.0 /flyco_record/traj_server/exec_traj
start_throttle /traj_server/odom_traj 2.0 /flyco_record/traj_server/odom_traj
start_throttle /traj_server/robot_vis 10.0 /flyco_record/traj_server/robot_vis
start_throttle /traj_server/fov_vis 10.0 /flyco_record/traj_server/fov_vis
start_throttle /traj_server/planned_pos_traj 5.0 /flyco_record/traj_server/planned_pos_traj
start_throttle /sdf_map/occupancy_all 0.5 /flyco_record/sdf_map/occupancy_all
start_throttle /sdf_map/target 0.5 /flyco_record/sdf_map/target
start_throttle /sdf_map/env 0.5 /flyco_record/sdf_map/env
start_throttle /hcopp/uncovered_area 1.0 /flyco_record/hcopp/uncovered_area
start_throttle /rgb_mapping/rgb_map 0.2 /flyco_record/rgb_mapping/rgb_map

DIRECT_TOPICS=(
  /planning/pos_cmd
  /gimbal_angle_euler_cmd
  /airsim_node/drone_1/odom_local_enu
  /gimbal_pose
  /tf
  /tf_static
  /prediction/mesh
  /hcopp/decomp_global_path
  /local_planning/vp_local
  /local_planning/local_updated_tour
  /local_planning/local_used_global_path
  /local_planning/local_used_global_prior
  /hcoppTraj/applied_trajectory
  /hcoppTraj/waypoints
)

THROTTLED_TOPICS=(
  /flyco_record/traj_server/exec_traj
  /flyco_record/traj_server/odom_traj
  /flyco_record/traj_server/robot_vis
  /flyco_record/traj_server/fov_vis
  /flyco_record/traj_server/planned_pos_traj
  /flyco_record/sdf_map/occupancy_all
  /flyco_record/sdf_map/target
  /flyco_record/sdf_map/env
  /flyco_record/hcopp/uncovered_area
  /flyco_record/rgb_mapping/rgb_map
)

sleep 1
echo "Recording from the stationary Y20 start."
echo "Bag: $BAG_FILE"
echo "Press Ctrl-C only after the inspection has finished."

rosbag record --lz4 --buffsize=512 -O "$BAG_FILE" \
  "${DIRECT_TOPICS[@]}" "${THROTTLED_TOPICS[@]}" &
RECORDER_PID="$!"
wait "$RECORDER_PID"
RECORDER_PID=""
