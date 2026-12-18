#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MANAGER_SOURCE="$ROOT_DIR/planner_simulator/src/flyco_planner_manager/src/flyco_planner_manager.cpp"
INIT_TRAJ_SOURCE="$ROOT_DIR/planner_simulator/src/hierarchical_coverage_planner/src/init_traj.cpp"

activate_body="$(sed -n '/void FlyCoPlanManager::activate()/,/^}/p' "$MANAGER_SOURCE")"

if grep -q 'ros::spin()' <<<"$activate_body"; then
  echo "activate() must not re-enter ros::spin()" >&2
  exit 1
fi

if grep -q 'stopAllService' <<<"$activate_body"; then
  echo "activate() must not stop services immediately after activation" >&2
  exit 1
fi

publish_block="$(sed -n '/Publish Initial Trajectory/,/Initial ->/p' "$INIT_TRAJ_SOURCE")"

if grep -q 'traj_pub_ = ros::Publisher' <<<"$publish_block"; then
  echo "initial trajectory publisher must remain alive after publish" >&2
  exit 1
fi

echo "Initial flight activation lifecycle checks passed."
