#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VISIBILITY_HEADER="$ROOT_DIR/planner_simulator/src/plan_utils/visibility_st.hpp"
PLANNER_SOURCE="$ROOT_DIR/planner_simulator/src/hierarchical_coverage_planner/src/fcplanner_pp.cpp"
NODE_SOURCE="$ROOT_DIR/planner_simulator/src/hierarchical_coverage_planner/src/planner_node.cpp"
LOCAL_REPLAN_SOURCE="$ROOT_DIR/planner_simulator/src/hierarchical_coverage_planner/src/local_replan.cpp"

incidence_body="$(sed -n '/inline bool incidenceCheck/,/^  }/p' "$VISIBILITY_HEADER")"
if grep -q 'std::abs' <<<"$incidence_body"; then
  echo "incidenceCheck must reject observations from the back side" >&2
  exit 1
fi
grep -Fq 'surface_normal.dot(surface_to_camera)' <<<"$incidence_body"

plan_setup="$(sed -n '/mapResults();/,/solver_->setStart/p' "$PLANNER_SOURCE")"
revise_line="$(grep -n 'reviseNormals();' <<<"$plan_setup" | head -n1 | cut -d: -f1)"
coverage_line="$(grep -n 'updateUncoveredArea();' <<<"$plan_setup" | head -n1 | cut -d: -f1)"
if (( revise_line >= coverage_line )); then
  echo "surface normals must be oriented before executed coverage is evaluated" >&2
  exit 1
fi

normal_revision="$(sed -n '/void FCPlanner_PP::reviseNormals()/,/^}/p' "$PLANNER_SOURCE")"
grep -Fq 'sub_space_ptnr[i]->points[j] = ptnr' <<<"$normal_revision"

progress_body="$(sed -n '/void FCPlanner_PP_Node::progressThread()/,/^}/p' "$NODE_SOURCE")"
grep -Fq 'executedCoverageRate()' <<<"$progress_body"
if grep -Eq 'visibilityCheck|finish_pub_|suspension_target_' <<<"$progress_body"; then
  echo "progressThread must display planner coverage without independently ending the flight" >&2
  exit 1
fi

local_replan_body="$(sed -n '/bool Local_Replan::replan/,/^}/p' "$LOCAL_REPLAN_SOURCE")"
grep -Fq 'feasible = false;' <<<"$local_replan_body"

local_failure_body="$(sed -n '/if (!local_continue || !local_feasible)/,/Trajectory<7> pos_traj/p' "$NODE_SOURCE")"
grep -Fq 'this->global_state_.push_back(GLOBAL_PLAN);' <<<"$local_failure_body"
if grep -Eq 'GLOBAL_FINISHED|LOCAL_FINISHED|finish_pub_' <<<"$local_failure_body"; then
  echo "a recoverable local planning failure must request a global retry, not finish the flight" >&2
  exit 1
fi

echo "Oriented coverage contract checks passed."
