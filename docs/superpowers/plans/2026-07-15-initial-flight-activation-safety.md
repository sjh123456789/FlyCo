# Initial Flight And Activation Safety Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the Y20 initial flight and planner activation deterministic and crash-free.

**Architecture:** Preserve the initial trajectory publisher until node shutdown so ROS can deliver the asynchronous message. Keep one callback loop by letting activation start services and return to the outer `ros::spin()`.

**Tech Stack:** ROS Noetic, C++14, catkin, Bash regression tests

---

### Task 1: Add Lifecycle Regression Contract

**Files:**
- Create: `tests/test_initial_flight_activation_safety.sh`

- [ ] Write a shell test that extracts `FlyCoPlanManager::activate()` and the initial trajectory publish block.
- [ ] Assert that activation does not call `ros::spin()` or stop services immediately.
- [ ] Assert that the initial trajectory block does not destroy `traj_pub_` after publishing.
- [ ] Run `bash tests/test_initial_flight_activation_safety.sh` and confirm it fails on the current unsafe code.

### Task 2: Fix Both Lifecycle Races

**Files:**
- Modify: `planner_simulator/src/flyco_planner_manager/src/flyco_planner_manager.cpp:97`
- Modify: `planner_simulator/src/hierarchical_coverage_planner/src/init_traj.cpp:172`

- [ ] Back up each existing source file using the `_bak` suffix.
- [ ] Change `activate()` to call `startAllService()` and return to the outer spinner.
- [ ] Remove the final-trajectory publisher and subscriber destruction block.
- [ ] Run the source contract and confirm it passes.

### Task 3: Build And End-To-End Verification

**Files:**
- Test: `tests/test_initial_flight_activation_safety.sh`
- Test: `tests/test_visibility_empty_inliers.cpp`
- Test: `tests/test_traj_server_time_bounds.cpp`
- Test: `tests/test_y20_scene.sh`

- [ ] Source ROS, the `flyco` conda environment, and the bundled Embree environment.
- [ ] Build `hierarchical_coverage_planner` and `flyco_planner_manager` with catkin.
- [ ] Run all four regression tests.
- [ ] Restart Y20 and send LB/Y.
- [ ] Confirm `/planning/pos_cmd` publishes and odometry changes before activation.
- [ ] Send X/RB and confirm `/flyco_planner` remains alive and planning starts.

