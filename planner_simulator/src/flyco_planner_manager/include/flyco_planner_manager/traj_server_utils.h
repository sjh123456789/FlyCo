#pragma once

#include <algorithm>

namespace flyco
{

inline double boundedPreviousTrajectoryDuration(const double start_gap,
                                                const double trajectory_duration)
{
  return std::max(0.0, std::min(start_gap, trajectory_duration));
}

}  // namespace flyco
