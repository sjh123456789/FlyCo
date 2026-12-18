#include <cassert>
#include <cmath>

#include "flyco_planner_manager/traj_server_utils.h"

int main()
{
  using flyco::boundedPreviousTrajectoryDuration;

  assert(std::abs(boundedPreviousTrajectoryDuration(270.0, 12.9) - 12.9) < 1e-9);
  assert(std::abs(boundedPreviousTrajectoryDuration(5.0, 12.9) - 5.0) < 1e-9);
  assert(std::abs(boundedPreviousTrajectoryDuration(-1.0, 12.9)) < 1e-9);
  assert(std::abs(boundedPreviousTrajectoryDuration(5.0, -1.0)) < 1e-9);

  return 0;
}
