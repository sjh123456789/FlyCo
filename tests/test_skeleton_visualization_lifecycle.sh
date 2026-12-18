#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HEADER="$ROOT_DIR/planner_simulator/src/skeleton_decomp/include/skeleton_decomp/sk_decomp.h"
SKELETON_SOURCE="$ROOT_DIR/planner_simulator/src/skeleton_decomp/src/sk_decomp.cpp"
PLANNER_SOURCE="$ROOT_DIR/planner_simulator/src/hierarchical_coverage_planner/src/fcplanner_pp.cpp"

if ! grep -Eq 'void init\(ros::NodeHandle& nh, bool enable_visualization = true\);' "$HEADER"; then
  echo "sk_decomp::init() must expose an optional visualization-timer switch" >&2
  exit 1
fi

init_body="$(sed -n '/void sk_decomp::init(/,/^void sk_decomp::set_mesh/p' "$SKELETON_SOURCE")"
timer_guard="$(sed -n '/if (enable_visualization)/,/^  }/p' <<<"$init_body")"

if ! grep -q 'createTimer' <<<"$timer_guard"; then
  echo "sk_decomp visualization timer creation must be guarded" >&2
  exit 1
fi

disabled_calls="$(grep -Ec 'skeleton_operator->init\([^;]*false\);' "$PLANNER_SOURCE" || true)"
if [[ "$disabled_calls" -ne 2 ]]; then
  echo "FCPlanner_PP must disable the transient skeleton timer during init and reset" >&2
  exit 1
fi

echo "Skeleton visualization lifecycle checks passed."
