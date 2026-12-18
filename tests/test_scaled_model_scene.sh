#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

PLANNER_SCRIPT="$ROOT_DIR/planner_simulator/script/run_map_plan_scaled_model.sh"
PERCEPTION_SCRIPT="$ROOT_DIR/perception_predictor/scripts/run_percept_scaled_model.sh"
LAUNCH_FILE="$ROOT_DIR/planner_simulator/src/flyco_planner_manager/launch/demo/flyco_planner_scaled_model.launch"
WAYPOINT_FILE="$ROOT_DIR/planner_simulator/src/flyco_planner_manager/config/init_path/scaled_model/initial_waypts.yaml"
RGB_MODEL_FILE="$ROOT_DIR/planner_simulator/src/rgb_point_map/check_scene/scaled_model/model.ply"

for file in "$PLANNER_SCRIPT" "$PERCEPTION_SCRIPT" "$LAUNCH_FILE" "$WAYPOINT_FILE" "$RGB_MODEL_FILE"; do
  if [[ ! -f "$file" ]]; then
    echo "Missing scaled_model scene file: $file" >&2
    exit 1
  fi
done

for script in "$PLANNER_SCRIPT" "$PERCEPTION_SCRIPT"; do
  if [[ ! -x "$script" ]]; then
    echo "Scene script must be executable: $script" >&2
    exit 1
  fi
done

grep -Fq 'flyco_planner_scaled_model.launch' "$PLANNER_SCRIPT"
grep -Fq 'rosrun joy joy_node' "$PLANNER_SCRIPT"
if grep -Fq 'roslaunch ue4_control joy_control.launch' "$PLANNER_SCRIPT"; then
  echo "scaled_model must not launch joy_cmd because it competes with traj_server on planning/pos_cmd" >&2
  exit 1
fi
grep -Fq 'scenario"           value="scaled_model"' "$LAUNCH_FILE"
grep -Fq 'map_size_x"         value="90.0"' "$LAUNCH_FILE"
grep -Fq 'map_size_y"         value="80.0"' "$LAUNCH_FILE"
grep -Fq 'map_size_z"         value="50.0"' "$LAUNCH_FILE"
grep -Fq 'map_back_x"         value="-45.0"' "$LAUNCH_FILE"
grep -Fq 'map_back_y"         value="-40.0"' "$LAUNCH_FILE"
grep -Fq 'global_solving"     value="160.0"' "$LAUNCH_FILE"
grep -Fq 'tsp_horizon"        value="120.0"' "$LAUNCH_FILE"
grep -Fq 'drone_radius"       value="0.8"' "$LAUNCH_FILE"
grep -Fq 'vp_sample_dist"     value="8.0"' "$LAUNCH_FILE"
grep -Fq 'vp_max_vis_dist"    value="35.0"' "$LAUNCH_FILE"
grep -Fq 'drone_radius"       value="$(arg drone_radius)"' "$LAUNCH_FILE"
grep -Fq 'vp_sample_dist"     value="$(arg vp_sample_dist)"' "$LAUNCH_FILE"
grep -Fq 'vp_max_vis_dist"    value="$(arg vp_max_vis_dist)"' "$LAUNCH_FILE"
head -1 "$RGB_MODEL_FILE" | grep -Fq 'ply'
HEZUN_PROMPT='A large bronze He Zun ritual vessel with a square pedestal base, rounded body, flared rim, and decorative relief patterns.'
grep -Fq "$HEZUN_PROMPT" "$PERCEPTION_SCRIPT"
grep -Fq -- '--min-height 0.3' "$PERCEPTION_SCRIPT"
grep -Fq -- '--cluster-tolerance 1.5' "$PERCEPTION_SCRIPT"
grep -Fq '[0.0, 0.0, 7.0, 0.0, 0.0]' "$WAYPOINT_FILE"

README_FILE="$ROOT_DIR/README_RUN_INSPECTION.md"
grep -Fq './scripts/run.sh -s scaled_model' "$README_FILE"
grep -Fq "$HEZUN_PROMPT" "$README_FILE"
grep -Fq 'before_ui = LB + Y' "$README_FILE"
grep -Fq 'after_ui = X + RB' "$README_FILE"
grep -Fq '不要在自主扫描流程里按 A' "$README_FILE"
