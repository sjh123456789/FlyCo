# Initial Flight And Activation Safety Design

## Problem

The initial trajectory publisher is destroyed immediately after publishing the
last initial trajectory. ROS publication is asynchronous, so the trajectory can
be lost before `traj_server` receives it. If the operator then activates the
planner, `FlyCoPlanManager::activate()` calls `ros::spin()` from inside a timer
callback while the process is already running the outer `ros::spin()`. This
re-enters the single-threaded callback queue and can segfault.

## Design

Keep the initial trajectory publisher alive for the lifetime of `Init_Traj`.
After its final trajectory, the existing trajectory id guard prevents another
initial generation, so retaining the publisher does not create duplicate
flights.

Make planner activation non-blocking: `activate()` starts all planning services
and returns. The `ros::spin()` in `flyco_planner_node.cpp::main()` remains the
single callback loop. Services remain active until normal process shutdown.

## Verification

Add an automated source contract that rejects both unsafe lifecycle patterns.
Build the affected planner packages, restart Y20, and verify that LB/Y produces
live position commands and movement before X/RB. Then activate planning and
verify that `/flyco_planner` remains alive.

