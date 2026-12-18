#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PUBLISHERS_FILE="$ROOT_DIR/perception_predictor/src/mesh_predict/src/mesh_predict/ros/publishers.py"

grep -Fq 'self._last_valid_mesh = None' "$PUBLISHERS_FILE"
grep -Fq 'def _is_valid_mesh(self, mesh_v, mesh_f):' "$PUBLISHERS_FILE"
grep -Fq 'rospy.logwarn("Skipping empty mesh prediction; no cached valid mesh is available")' "$PUBLISHERS_FILE"
grep -Fq 'rospy.logwarn("Empty mesh prediction; reusing last valid mesh")' "$PUBLISHERS_FILE"
grep -Fq 'self._last_valid_mesh = (mesh_v.copy(), mesh_f.copy())' "$PUBLISHERS_FILE"
