# Y20 Scene Design

## Goal

Add the repository-side configuration needed to start a new `y20` scene after the user creates the corresponding UE4/AirSim map.

## Scene Assumptions

- The UE4 map is derived from the existing `arc` scene.
- The Y-20 aircraft center is approximately `(30, 5, 0)` in AirSim `odom_local_enu` coordinates.
- The aircraft is approximately 47 m long, 45 m wide, and 15 m high.
- AirSim keeps the existing `drone_1`, `front_center`, and LiDAR configuration.
- The reference model is an external asset supplied later as `planner_simulator/src/rgb_point_map/check_scene/y20/model.ply`; the repository must not create a fake model.

## Planner Configuration

Create `flyco_planner_y20.launch` as an expanded variant of `flyco_planner_arc.launch`.

The SDF map will use:

- `map_size_x=80`, `map_back_x=-10`, giving `x=[-10, 70]`.
- `map_size_y=80`, `map_back_y=-35`, giving `y=[-35, 45]`.
- `map_size_z=40`, `ground_height=-3`, giving `z=[-3, 37]`.
- `virtual_ceil=35`, `top_height=33`, and visualization truncation at `34.5`.

For an aircraft centered at `(30, 5, 0)`, these bounds contain the approximately `47 x 45 x 15 m` body, an 8 m viewpoint shell, and at least 4.5 m of horizontal map margin. This is preferred over a `90 x 90 x 45 m` map because, at the shared 0.15 m resolution, the smaller map avoids more than doubling the arc scene's voxel count.

Planning parameters will be sized for the larger aircraft target:

- `max_visible_dist=35`
- `local_length=8`, `global_overlap=8`
- `coverage_objective=99`
- `max_cvx_range=10`, `global_solving=120`, `tsp_horizon=80`
- `vis_inf=0.55`
- `drone_radius=0.6`
- `vp_sample_dist=8`, `vp_max_vis_dist=12`

All scene-specific parameters, including the three optional safety/viewpoint parameters, will be forwarded into the shared `param.xml` include.

## Initial Flight

Create `config/init_path/y20/initial_waypts.yaml` with the arc-derived destination:

```yaml
path:
  - waypoints:
    - [3.0, 0.0, 12.0, 1.0, 0.0]
```

The runtime odometry pose remains the actual trajectory start; this waypoint places the drone 12 m high and facing toward the target area before prompt selection.

## Launchers

Create `planner_simulator/script/run_map_plan_y20.sh` from the current safe `scaled_model` launcher pattern. Its four panes will start planner RViz, the AirSim ROS bridge, `joy_node`, and `flyco_planner_y20.launch`. It will not start `ue4_control joy_control.launch`, preventing `joy_cmd` from competing with `traj_server` on `planning/pos_cmd`.

Create `perception_predictor/scripts/run_percept_y20.sh` using the standard scene preset:

- `min_height=0.3`
- `cluster_tolerance=1.5`
- text prompt: `A large gray Y-20 military transport aircraft with high-mounted swept wings, four jet engines, and a T-tail.`
- `--ns` (`nksr_scale=0.2`)

No fixed image query points or nonstandard mesh input topic will be configured.

The existing dynamic dispatch in `scripts/run.sh` will discover both executable scripts, so it requires no modification.

## Validation

Add `tests/test_y20_scene.sh` before adding production scene files. The test will require:

- Both scene scripts to exist and be executable.
- The planner launch and initial waypoint file to exist.
- The planner launcher to reference `flyco_planner_y20.launch`, start `joy_node`, and omit `ue4_control joy_control.launch`.
- The launch to contain and forward the approved map, safety, and viewpoint parameters.
- The perception launcher to contain the approved prompt and clustering options.
- The initial waypoint to match the approved arc-derived waypoint.

The test intentionally will not require `model.ply`, because that UE-aligned external asset is not yet available. Runtime acceptance still requires the user to add that exact file before RGB mapping can function.

After implementation, validate the new test, XML syntax, existing planner launcher smoke test, perception launcher test, and fake joystick unit tests.
