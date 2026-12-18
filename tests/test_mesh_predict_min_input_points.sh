#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LAUNCH_FILE="$ROOT_DIR/perception_predictor/src/mesh_predict/launch/mesh_predict.launch"
PARAMS_FILE="$ROOT_DIR/perception_predictor/src/mesh_predict/src/mesh_predict/ros/params.py"
ORCH_FILE="$ROOT_DIR/perception_predictor/src/mesh_predict/src/mesh_predict/core/orchestrator.py"
NODE_FILE="$ROOT_DIR/perception_predictor/src/mesh_predict/src/mesh_predict/ros/node.py"
PERCEPTION_SCRIPT="$ROOT_DIR/perception_predictor/scripts/run_percept_scaled_model.sh"

grep -Fq '<arg name="min_input_points" default=""/>' "$LAUNCH_FILE"
grep -Fq 'name="min_input_points" value="$(arg min_input_points)"' "$LAUNCH_FILE"
grep -Fq 'min_input_points: int' "$PARAMS_FILE"
grep -Fq 'default=_profile_value(profile, "min_input_points", 512)' "$PARAMS_FILE"
grep -Fq 'min_input_points: int = 512' "$ORCH_FILE"
grep -Fq 'len(self.state.input_pointcloud.points) >= self.min_input_points' "$ORCH_FILE"
grep -Fq 'min_input_points=params.min_input_points' "$NODE_FILE"
grep -Fq -- '--mesh-pc-topic /tracking/target_pointcloud' "$PERCEPTION_SCRIPT"
grep -Fq -- '--mesh-min-input-points 50' "$PERCEPTION_SCRIPT"
