#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  cat <<'EOF'
Usage: scripts/replay_y20_demo.sh BAG [all|ue|rviz]

  all   Drive UE and replay the RViz inspection display (default).
  ue    Drive UE only.
  rviz  Replay recorded RViz data without driving UE.

UE must be open on the Y20 scene and the drone must be at its origin for
the all and ue modes. Do not run the normal FlyCo planner at the same time.
EOF
}

if [[ $# -lt 1 || $# -gt 2 ]]; then
  usage >&2
  exit 2
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
WORKSPACE="$ROOT_DIR/planner_simulator"
BAG_FILE="$(readlink -f "$1")"
MODE="${2:-all}"

if [[ ! -f "$BAG_FILE" ]]; then
  echo "Bag file not found: $1" >&2
  exit 1
fi

case "$MODE" in
  all|ue|rviz) ;;
  *)
    usage >&2
    exit 2
    ;;
esac

source /opt/ros/noetic/setup.bash
source /home/sjh/anaconda3/etc/profile.d/conda.sh
conda activate flyco
source "$WORKSPACE/devel/setup.bash"

if ! rosbag info "$BAG_FILE" | grep -Fq '/planning/pos_cmd'; then
  echo "This bag does not contain /planning/pos_cmd and cannot drive UE." >&2
  exit 1
fi

CHILD_PIDS=()
LOG_DIR="$ROOT_DIR/planner_simulator/run_log/replay"
mkdir -p "$LOG_DIR"

cleanup() {
  trap - INT TERM EXIT
  if [[ ${#CHILD_PIDS[@]} -gt 0 ]]; then
    kill -INT "${CHILD_PIDS[@]}" 2>/dev/null || true
    wait "${CHILD_PIDS[@]}" 2>/dev/null || true
  fi
}
trap cleanup INT TERM EXIT

node_exists() {
  rosnode list 2>/dev/null | grep -Fxq "$1"
}

wait_for_master() {
  local attempt
  for attempt in $(seq 1 50); do
    rosnode list >/dev/null 2>&1 && return 0
    sleep 0.2
  done
  return 1
}

if ! rosnode list >/dev/null 2>&1; then
  roscore >"$LOG_DIR/roscore.log" 2>&1 &
  CHILD_PIDS+=("$!")
  wait_for_master || {
    echo "ROS master did not start." >&2
    exit 1
  }
fi

if [[ "$MODE" == "all" || "$MODE" == "ue" ]]; then
  if node_exists /flyco_planner || node_exists /traj_server; then
    echo "The normal planner is running and would compete with bag playback." >&2
    echo "Stop it first with: $SCRIPT_DIR/kill.sh" >&2
    exit 1
  fi

  if ! node_exists /airsim_node; then
    roslaunch airsim_ros_pkgs airsim_node.launch \
      >"$LOG_DIR/airsim_replay.log" 2>&1 &
    CHILD_PIDS+=("$!")
  fi

  if ! "$SCRIPT_DIR/check_y20_start.py" --timeout 30; then
    echo "Replay was not started. Restart UE and run the command again." >&2
    exit 1
  fi
fi

if [[ "$MODE" == "all" || "$MODE" == "rviz" ]]; then
  if ! node_exists /rvizvisualisation; then
    roslaunch flyco_planner_manager rviz.launch \
      >"$LOG_DIR/rviz_replay.log" 2>&1 &
    CHILD_PIDS+=("$!")
    sleep 2
  fi
fi

CONTROL_TOPICS=(
  /planning/pos_cmd
  /gimbal_angle_euler_cmd
)

VISUAL_TOPICS=(
  /prediction/mesh
  /hcopp/decomp_global_path
  /local_planning/vp_local
  /local_planning/local_updated_tour
  /local_planning/local_used_global_path
  /local_planning/local_used_global_prior
  /hcoppTraj/applied_trajectory
  /hcoppTraj/waypoints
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

REMAPS=(
  /flyco_record/traj_server/exec_traj:=/traj_server/exec_traj
  /flyco_record/traj_server/odom_traj:=/traj_server/odom_traj
  /flyco_record/traj_server/robot_vis:=/traj_server/robot_vis
  /flyco_record/traj_server/fov_vis:=/traj_server/fov_vis
  /flyco_record/traj_server/planned_pos_traj:=/traj_server/planned_pos_traj
  /flyco_record/sdf_map/occupancy_all:=/sdf_map/occupancy_all
  /flyco_record/sdf_map/target:=/sdf_map/target
  /flyco_record/sdf_map/env:=/sdf_map/env
  /flyco_record/hcopp/uncovered_area:=/hcopp/uncovered_area
  /flyco_record/rgb_mapping/rgb_map:=/rgb_mapping/rgb_map
)

echo "Replaying $BAG_FILE in mode: $MODE"
case "$MODE" in
  ue)
    rosbag play --delay=2 "$BAG_FILE" --topics "${CONTROL_TOPICS[@]}"
    ;;
  rviz)
    rosbag play --delay=2 "$BAG_FILE" "${REMAPS[@]}" --topics \
      /airsim_node/drone_1/odom_local_enu /gimbal_pose /tf /tf_static \
      "${VISUAL_TOPICS[@]}"
    ;;
  all)
    # AirSim supplies live odometry, TF, camera and LiDAR during combined replay.
    rosbag play --delay=2 "$BAG_FILE" "${REMAPS[@]}" --topics \
      "${CONTROL_TOPICS[@]}" "${VISUAL_TOPICS[@]}"
    ;;
esac
