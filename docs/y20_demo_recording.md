# Y20 测试录包与回放

这套脚本用于从无人机静止在 UE 起点时开始记录一次完整 Y20 巡检，并在之后用同一个包驱动 UE、RViz，或仅回放其中一方。

## 1. 录制一次测试

1. 打开 UE4 的 Y20 场景，确认无人机位于初始位置。
2. 启动正常 Y20 系统，但暂时不要按 `1` 或 `2` 开始飞行：

   ```bash
   cd /home/sjh/FlyCo
   conda activate flyco
   ./scripts/run.sh --scene y20
   ```

3. 在另一个终端先启动录制：

   ```bash
   cd /home/sjh/FlyCo
   ./scripts/record_y20_demo.sh
   ```

   脚本会检查无人机是否位于 `(X,Y)=(0,0)` 附近并保持静止。检查失败时不会开始录制，需要重启 UE。

4. 看到 `Recording from the stationary Y20 start.` 后，才执行原来的 `before_ui`、选择目标、`after_ui` 流程。
5. 巡检自然结束后，在录制终端按 `Ctrl-C`。包保存在：

   ```text
   /home/sjh/FlyCo/recordings/y20/y20_demo_日期_时间.bag
   ```

录制内容包括精确的无人机位置指令、云台指令、实际里程计、规划轨迹、覆盖状态、地图、预测网格和彩色重建点云。累计路径和大点云做了限频，并使用 LZ4 压缩。

## 2. 同时回放 UE 和 RViz

先停止正常规划系统，并重新启动 UE4，使无人机回到起点：

```bash
cd /home/sjh/FlyCo
./scripts/kill.sh
./scripts/replay_y20_demo.sh recordings/y20/y20_demo_日期_时间.bag all
```

`all` 模式会自动启动 AirSim ROS 接口、控制器和 RViz。它只向 UE 回放 `/planning/pos_cmd` 与 `/gimbal_angle_euler_cmd`，不会回放旧的里程计、TF、相机或 LiDAR；这些消息由当前 UE 实时产生。因此 UE 内的无人机和 FPV 是实时重演，RViz 中的规划、覆盖和重建结果来自录包。

回放前同样会检查无人机是否静止在起点。正常规划器和 `traj_server` 不能同时运行，否则会产生两个控制指令发布者，脚本会拒绝启动。

## 3. 其他回放模式

只驱动 UE：

```bash
./scripts/replay_y20_demo.sh recordings/y20/y20_demo_日期_时间.bag ue
```

只看 RViz，不连接 UE：

```bash
./scripts/replay_y20_demo.sh recordings/y20/y20_demo_日期_时间.bag rviz
```

`rviz` 模式不包含录制的视频画面；`all` 模式下 FPV 由 UE 根据重演的飞行实时生成。

## 4. 演示注意事项

- UE 场景、无人机初始位置和 AirSim `settings.json` 必须与录制时一致。
- 按原速回放时，位置控制器按收到消息的当前时间处理，不依赖包内旧时间戳。
- 回放具有很好的重复性，但 UE 物理仿真不是逐帧确定性的，实际轨迹可能有小幅跟踪误差。
- 回放结束后，脚本只停止它自己启动的 ROS 进程，不关闭 UE。
