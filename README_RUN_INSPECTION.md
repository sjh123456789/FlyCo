# FlyCo 何尊场景巡检运行流程

本文档记录当前电脑上可用的 FlyCo 启动流程。当前新场景名为 `scaled_model`，对应一个扫描模型放大 50 倍后的何尊，实际尺寸约为 `55m x 44.5m x 32m`。

## 1. 场景启动

先启动 UE / AirSim 中的何尊场景，确认 AirSim 车辆名是 `drone_1`。如果日志出现：

```text
Vehicle API for 'drone_1' is not available.
```

检查 `~/.airsim/settings.json`，确保有：

```json
"Vehicles": {
  "drone_1": {
    "VehicleType": "SimpleFlight",
    "AutoCreate": true
  }
}
```

修改后需要重启 UE / AirSim。

## 2. 启动 FlyCo

在仓库根目录启动 `scaled_model` 场景：

```bash
cd ~/FlyCo
./scripts/run.sh -s scaled_model
```

这个命令会同时启动：

```text
planner_simulator/script/run_map_plan_scaled_model.sh
perception_predictor/scripts/run_percept_scaled_model.sh
```

`scaled_model` 的 planner 启动脚本只启动 `/joy` 输入节点，不启动 `ue4_control joy_cmd`。这是有意的：`joy_cmd` 会发布到 `planning/pos_cmd`，会和自主扫描的 `traj_server` 抢同一个飞控命令话题。

控制 tmux 会话名：

```text
flyco_stack_scaled_model
```

进入会话：

```bash
tmux attach-session -t flyco_stack_scaled_model
```

退出 tmux 但不停止程序：

```text
Ctrl + b，然后按 d
```

## 3. 当前何尊提示词

`scaled_model` 的 send text / text prompt 已写在：

```text
perception_predictor/scripts/run_percept_scaled_model.sh
```

当前提示词：

```text
A large bronze He Zun ritual vessel with a square pedestal base, rounded body, flared rim, and decorative relief patterns.
```

如果 UI 里需要手动 send text，也使用同一句。不要重点写 “scanned” 或 “scaled”，因为模型看图像时更依赖可见外观。何尊更关键的视觉描述是：

```text
bronze ritual vessel
square pedestal base
rounded body
flared rim
decorative relief patterns
```

如果识别不稳定，可以换成更通用的版本：

```text
A dark bronze ancient Chinese ritual vessel with a flared opening, ornate patterned body, and square base.
```

## 4. 飞行安全边距

`scaled_model` 的安全边距在这里设置：

```text
planner_simulator/src/flyco_planner_manager/launch/demo/flyco_planner_scaled_model.launch
```

当前值：

```xml
<arg name="drone_radius"       value="0.8"/>
<arg name="vp_sample_dist"     value="10.0"/>
```

含义：

```text
drone_radius   规划和轨迹优化使用的无人机安全半径。默认是 0.25m，现在放大到 0.8m。
vp_sample_dist 视点采样距离。默认是 8m，现在放大到 10m，让无人机离何尊表面更远。
```

如果无人机仍然贴近或卡在何尊顶端，优先继续调大：

```xml
<arg name="drone_radius"       value="1.2"/>
<arg name="vp_sample_dist"     value="12.0"/>
```

代价是路径会更保守，可能绕得更远，覆盖效率下降。如果明显离目标太远导致看不清，再逐步降回 `0.8 / 10.0`。

## 5. Fake Joy 使用

没有实体手柄时，用仓库里的 fake joy：

```bash
cd ~/FlyCo
python3 scripts/fake_joy.py
```

交互按键：

```text
u : unlock manual joy control = LT + RT，然后 A
a : A，启动 manual joy control
b : B，停止 manual joy control
l : LB，选择/初始化起点
y : Y，开始初始飞行
x : X，启用 planner 服务
r : RB，开始自主扫描

1 : before_ui = LB + Y
2 : after_ui = X + RB

n : 发布 neutral joy
h : 显示帮助
q : 退出
```

也可以直接执行单次命令：

```bash
python3 scripts/fake_joy.py before_ui
python3 scripts/fake_joy.py after_ui
```

完整顺序通常是：

```text
1. 启动 UE / AirSim 何尊场景
2. ./scripts/run.sh -s scaled_model
3. python3 scripts/fake_joy.py before_ui
4. 在 UI 中确认/发送 points prompt 和 text prompt
5. python3 scripts/fake_joy.py after_ui
6. 观察 RViz / AirSim / tmux 日志
```

注意：不要在自主扫描流程里按 A。`A` 会让 `joy_cmd` 进入手动控制模式，并持续向 `planning/pos_cmd` 发布命令。`traj_server` 的自主轨迹命令也会发布到同一个 `planning/pos_cmd`，两个发布源同时存在时，UE 中实飞轨迹会被手动 joy 命令干扰，和 RViz 中显示的规划轨迹不一致。

## 6. Joy Control 和轨迹不一致问题

控制链路里有两个可能发布飞行位置命令的节点：

```text
traj_server -> /traj_server/pos_cmd -> planning/pos_cmd
joy_cmd     -> /joy_ctrl/pos_cmd    -> planning/pos_cmd
```

自主巡检时只应该让 `traj_server` 控制飞行。`joy_cmd` 只有在收到 `A` 后才会进入 `start_joy_=true` 并持续发布手动控制命令，所以当前 fake joy 的自主流程设计为：

```text
before_ui = LB + Y
after_ui = X + RB
```

`u` 和 `a` 只用于你确实要手动飞行的情况，不用于自主扫描流程。

当前 `scaled_model` 场景不会启动 `joy_cmd`。启动后检查：

```bash
rostopic info /planning/pos_cmd
```

自主扫描时 `Publishers` 里应只有 `/traj_server`，不应出现 `/joy_cmd`。

## 7. Stop Joy Control 的含义

日志：

```text
[Joy Node]: Stop Joy Control......
```

来自 `joy_cmd.cpp`，触发条件是 `/joy` 里的 `buttons[1] == 1`，也就是 `B` 键。它表示停止手动 joy 控制，不等于 planner 或 perception 崩溃。

当前 `fake_joy.py after_ui` 只发送：

```text
after_ui = X + RB
```

不会再自动发送 `B`。如果使用真实手柄仍出现 `Stop Joy Control`，检查 `/joy`：

```bash
rostopic echo /joy
```

看 `buttons[1]` 是否变成 `1`。如果是，说明真实手柄按键映射或手柄状态触发了 B。

如果 UE 实飞轨迹和 RViz 规划轨迹不一致，先检查 `planning/pos_cmd` 是否有多个发布者：

```bash
rostopic info /planning/pos_cmd
```

自主扫描时应避免看到 `joy_cmd` 同时作为发布者。如果已经误按了 `A`，可以按 `B` 停止手动 joy control，然后再重新执行：

```bash
python3 scripts/fake_joy.py after_ui
```

## 8. 关键话题和节点检查

检查 ROS 节点：

```bash
source /opt/ros/noetic/setup.bash
source ~/FlyCo/planner_simulator/devel/setup.bash
source ~/FlyCo/perception_predictor/devel/setup.bash
rosnode list
```

常见关键节点：

```text
/flyco_planner
/traj_server
/rgb_point_mapping_node
/sam_tracking_node
/mesh_predict_node
```

检查 prompt 和 tracking 话题：

```bash
rostopic list | grep -E "prompt|tracking|cloud|depth|mask"
```

检查 fake joy 是否发出：

```bash
rostopic echo /joy
```

按 `LB` 时应看到类似：

```text
buttons: [0, 0, 0, 0, 1, 0, ...]
```

按 `RB` 时应看到类似：

```text
buttons: [0, 0, 0, 0, 0, 1, ...]
```

## 9. 常见非致命日志

如果没有实体手柄，可能看到 joy 设备相关提示，这通常不是致命问题，因为可以用 `scripts/fake_joy.py` 往 `/joy` 发消息。

如果看到：

```text
Waiting for mesh prediction metadata...
```

通常表示 mesh prediction 在等待上游目标点云、mask 或 metadata，不一定是程序错误。

如果看到：

```text
Failed to get clustered point clouds.
Attempted to publish an empty point cloud.
```

优先检查：

```text
1. 何尊是否在相机视野内
2. UI 是否发布了 points prompt
3. text prompt 是否使用了本文档里的何尊描述
4. RGB / depth / pointcloud 是否有数据
5. min-height 或 cluster-tolerance 是否过严
```

何尊当前感知参数在 `run_percept_scaled_model.sh`：

```bash
--min-height 0.3
--cluster-tolerance 1.5
```

如果何尊和地面或背景粘连，先把 `cluster-tolerance` 降到 `1.0`。如果底部低处点云被过滤，不要调高 `min-height`。

## 10. 停止任务

统一停止 FlyCo 相关 tmux 会话：

```bash
cd ~/FlyCo
./scripts/kill.sh
```

如果 ROS 日志目录过大：

```bash
rosclean purge
```
