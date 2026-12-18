#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

PLANNER_SCRIPT="$ROOT_DIR/planner_simulator/script/run_map_plan_y20.sh"
PERCEPTION_SCRIPT="$ROOT_DIR/perception_predictor/scripts/run_percept_y20.sh"
LAUNCH_FILE="$ROOT_DIR/planner_simulator/src/flyco_planner_manager/launch/demo/flyco_planner_y20.launch"
PARAM_FILE="$ROOT_DIR/planner_simulator/src/flyco_planner_manager/launch/demo/param.xml"
WAYPOINT_FILE="$ROOT_DIR/planner_simulator/src/flyco_planner_manager/config/init_path/y20/initial_waypts.yaml"
TAIL_CONFIG="$ROOT_DIR/perception_predictor/src/sam_tracking/config/cluster_y20.yaml"
CLUSTER_SOURCE="$ROOT_DIR/perception_predictor/src/sam_tracking/src/cluster/pc_cluster.cpp"
MAP_ROS_SOURCE="$ROOT_DIR/planner_simulator/src/plan_env/src/map_ros.cpp"
SDF_MAP_SOURCE="$ROOT_DIR/planner_simulator/src/plan_env/src/sdf_map.cpp"
RGB_MAP_HEADER="$ROOT_DIR/planner_simulator/src/rgb_point_map/include/rgb_point_map/rgb_point_map.h"
RGB_MAP_SOURCE="$ROOT_DIR/planner_simulator/src/rgb_point_map/src/rgb_point_map.cpp"
RGB_MAP_UTILS="$ROOT_DIR/planner_simulator/src/rgb_point_map/src/rgb_point_map_utils.cpp"
RECORD_SCRIPT="$ROOT_DIR/scripts/record_y20_demo.sh"
REPLAY_SCRIPT="$ROOT_DIR/scripts/replay_y20_demo.sh"
START_CHECK_SCRIPT="$ROOT_DIR/scripts/check_y20_start.py"
RECORDING_DOC="$ROOT_DIR/docs/y20_demo_recording.md"

for file in "$PLANNER_SCRIPT" "$PERCEPTION_SCRIPT" "$LAUNCH_FILE" "$PARAM_FILE" "$WAYPOINT_FILE" "$TAIL_CONFIG" "$CLUSTER_SOURCE" "$MAP_ROS_SOURCE" "$SDF_MAP_SOURCE" "$RGB_MAP_HEADER" "$RGB_MAP_SOURCE" "$RGB_MAP_UTILS" "$RECORD_SCRIPT" "$REPLAY_SCRIPT" "$START_CHECK_SCRIPT" "$RECORDING_DOC"; do
  if [[ ! -f "$file" ]]; then
    echo "Missing y20 scene file: $file" >&2
    exit 1
  fi
done

for script in "$PLANNER_SCRIPT" "$PERCEPTION_SCRIPT" "$RECORD_SCRIPT" "$REPLAY_SCRIPT" "$START_CHECK_SCRIPT"; do
  if [[ ! -x "$script" ]]; then
    echo "Scene script must be executable: $script" >&2
    exit 1
  fi
done

grep -Fq 'flyco_planner_y20.launch' "$PLANNER_SCRIPT"
grep -Fq 'rosrun joy joy_node' "$PLANNER_SCRIPT"
if grep -Fq 'roslaunch ue4_control joy_control.launch' "$PLANNER_SCRIPT"; then
  echo "y20 must not launch joy_cmd because it competes with traj_server on planning/pos_cmd" >&2
  exit 1
fi

grep -Fq 'scenario"           value="y20"' "$LAUNCH_FILE"
grep -Fq 'map_size_x"         value="80.0"' "$LAUNCH_FILE"
grep -Fq 'map_size_y"         value="90.0"' "$LAUNCH_FILE"
grep -Fq 'map_size_z"         value="40.0"' "$LAUNCH_FILE"
grep -Fq 'map_back_x"         value="-10.0"' "$LAUNCH_FILE"
grep -Fq 'map_back_y"         value="-40.0"' "$LAUNCH_FILE"
grep -Fq 'virtual_ceil"       value="35.0"' "$LAUNCH_FILE"
grep -Fq 'top_height"         value="33.0"' "$LAUNCH_FILE"
grep -Fq 'global_solving"     value="120.0"' "$LAUNCH_FILE"
grep -Fq 'tsp_horizon"        value="80.0"' "$LAUNCH_FILE"
grep -Fq 'max_vel"            value="1.0"' "$LAUNCH_FILE"
grep -Fq 'ground_height"      value="0.0"' "$LAUNCH_FILE"
grep -Fq 'ground_pos"         value="0.0"' "$LAUNCH_FILE"
grep -Fq 'drone_radius"       value="0.9"' "$LAUNCH_FILE"
grep -Fq 'coverage_objective" value="99.8"' "$LAUNCH_FILE"
grep -Fq 'vp_sample_dist"     value="6.0"' "$LAUNCH_FILE"
grep -Fq 'vp_max_vis_dist"    value="12.0"' "$LAUNCH_FILE"
grep -Fq 'vp_safe_height"     value="1.8"' "$LAUNCH_FILE"
grep -Fq 'vp_max_iter_num"    value="5"' "$LAUNCH_FILE"
grep -Fq 'vp_save_lower"      value="1"' "$LAUNCH_FILE"
grep -Fq 'min_view_incidence_cos" value="0.35"' "$LAUNCH_FILE"
grep -Fq 'pitch_upper_degs"   value="75.0"' "$LAUNCH_FILE"
grep -Fq 'mesh_sample_size"   value="8000"' "$LAUNCH_FILE"
grep -Fq 'fov_h"              value="45.0"' "$LAUNCH_FILE"
grep -Fq 'fov_w"              value="50.0"' "$LAUNCH_FILE"
grep -Fq 'enable_rgb_mapping" value="true"' "$LAUNCH_FILE"
grep -Fq 'rgb_use_online_target" value="true"' "$LAUNCH_FILE"
grep -Fq 'rgb_publish_cumulative" value="true"' "$LAUNCH_FILE"
grep -Fq 'rgb_target_max_distance" value="0.6"' "$LAUNCH_FILE"
grep -Fq 'rgb_target_update_interval" value="0.5"' "$LAUNCH_FILE"
grep -Fq 'rgb_publish_map_period" value="0.5"' "$LAUNCH_FILE"
if grep -Eq 'reference_mesh|publish_reference_mesh|planner_watchdog' "$LAUNCH_FILE"; then
  echo "Y20 planner must use the dynamic predicted mesh, not the full FBX reference mesh" >&2
  exit 1
fi
grep -Fq 'prediction_mesh_topic"    default="/prediction/predicted_mesh"' "$PARAM_FILE"
grep -Fq 'drone_radius"       value="$(arg drone_radius)"' "$LAUNCH_FILE"
grep -Fq 'max_vel"            value="$(arg max_vel)"' "$LAUNCH_FILE"
grep -Fq 'vp_sample_dist"     value="$(arg vp_sample_dist)"' "$LAUNCH_FILE"
grep -Fq 'vp_max_vis_dist"    value="$(arg vp_max_vis_dist)"' "$LAUNCH_FILE"
grep -Fq 'vp_safe_height"     value="$(arg vp_safe_height)"' "$LAUNCH_FILE"
grep -Fq 'vp_max_iter_num"    value="$(arg vp_max_iter_num)"' "$LAUNCH_FILE"
grep -Fq 'vp_save_lower"      value="$(arg vp_save_lower)"' "$LAUNCH_FILE"
grep -Fq 'min_view_incidence_cos" value="$(arg min_view_incidence_cos)"' "$LAUNCH_FILE"
grep -Fq 'pitch_upper_degs"   value="$(arg pitch_upper_degs)"' "$LAUNCH_FILE"
grep -Fq 'mesh_sample_size"   value="$(arg mesh_sample_size)"' "$LAUNCH_FILE"
grep -Fq 'fov_h"              value="$(arg fov_h)"' "$LAUNCH_FILE"
grep -Fq 'fov_w"              value="$(arg fov_w)"' "$LAUNCH_FILE"
grep -Fq 'enable_rgb_mapping" value="$(arg enable_rgb_mapping)"' "$LAUNCH_FILE"
grep -Fq 'rgb_use_online_target" value="$(arg rgb_use_online_target)"' "$LAUNCH_FILE"
grep -Fq 'rgb_publish_cumulative" value="$(arg rgb_publish_cumulative)"' "$LAUNCH_FILE"
grep -Fq 'rgb_target_max_distance" value="$(arg rgb_target_max_distance)"' "$LAUNCH_FILE"
grep -Fq 'enable_rgb_mapping"       default="true"' "$PARAM_FILE"
grep -Fq '<node if="$(arg enable_rgb_mapping)" pkg="rgb_point_map"' "$PARAM_FILE"
grep -Fq 'to="$(arg rgb_target_topic)"' "$PARAM_FILE"
grep -Fq 'rgb_mapping/use_online_target' "$PARAM_FILE"
grep -Fq 'rgb_mapping/publish_cumulative' "$PARAM_FILE"
grep -Fq 'advertise<sensor_msgs::PointCloud2>("/sdf_map/target"' "$MAP_ROS_SOURCE"
grep -Fq 'target_buffer_' "$SDF_MAP_SOURCE"
grep -Fq 'targetCloudCallback' "$RGB_MAP_HEADER"
grep -Fq 'if (this->use_online_target_)' "$RGB_MAP_SOURCE"
grep -Fq 'Using online target cloud; no PLY model will be loaded' "$RGB_MAP_SOURCE"
grep -Fq 'this->target_filter_ready_' "$RGB_MAP_UTILS"
grep -Fq 'this->target_max_distance_ * this->target_max_distance_' "$RGB_MAP_UTILS"
grep -Fq 'this->total_rgb_cloud_->points.insert' "$RGB_MAP_SOURCE"

for model in \
  "$ROOT_DIR/planner_simulator/src/rgb_point_map/check_scene/y20/model.ply" \
  "$ROOT_DIR/planner_simulator/src/flyco_planner_manager/config/reference_mesh/y20/model.ply"; do
  if [[ -e "$model" ]]; then
    echo "Y20 runtime must not depend on a prebuilt PLY: $model" >&2
    exit 1
  fi
done

Y20_PROMPT='A large gray Y-20 military transport aircraft with high-mounted swept wings, four jet engines, and a T-tail.'
grep -Fq "$Y20_PROMPT" "$PERCEPTION_SCRIPT"
grep -Fq -- '--min-height 0.3' "$PERCEPTION_SCRIPT"
grep -Fq -- '--cluster-tolerance 1.5' "$PERCEPTION_SCRIPT"
grep -Fq -- '--cluster-config-file "$SCRIPT_DIR/../src/sam_tracking/config/cluster_y20.yaml"' "$PERCEPTION_SCRIPT"
grep -Fq -- '--ns' "$PERCEPTION_SCRIPT"
grep -Fq 'priority_roi_enabled: true' "$TAIL_CONFIG"
grep -Fq 'priority_roi_min_x: 20.0' "$TAIL_CONFIG"
grep -Fq 'priority_roi_max_x: 40.0' "$TAIL_CONFIG"
grep -Fq 'priority_roi_min_y: -25.5' "$TAIL_CONFIG"
grep -Fq 'priority_roi_max_y: -11.0' "$TAIL_CONFIG"
grep -Fq 'priority_roi_min_z: 11.5' "$TAIL_CONFIG"
grep -Fq 'priority_roi_max_z: 17.0' "$TAIL_CONFIG"
grep -Fq 'point_in_priority_roi' "$CLUSTER_SOURCE"
grep -Fq '[3.0, 0.0, 12.0, 1.0, 0.0]' "$WAYPOINT_FILE"

grep -Fq 'check_y20_start.py' "$RECORD_SCRIPT"
grep -Fq 'rosbag record --lz4' "$RECORD_SCRIPT"
grep -Fq '/planning/pos_cmd' "$RECORD_SCRIPT"
grep -Fq '/gimbal_angle_euler_cmd' "$RECORD_SCRIPT"
grep -Fq '/flyco_record/sdf_map/target' "$RECORD_SCRIPT"
grep -Fq 'all|ue|rviz' "$REPLAY_SCRIPT"
grep -Fq '/flyco_record/sdf_map/target:=/sdf_map/target' "$REPLAY_SCRIPT"
grep -Fq 'node_exists /flyco_planner || node_exists /traj_server' "$REPLAY_SCRIPT"
