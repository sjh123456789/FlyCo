# FlyCo 使用说明 · Y20 与何尊

本仓库基于 [FC-Family/FlyCo](https://github.com/FC-Family/FlyCo)，保留原项目 [LICENSE](LICENSE)。本说明面向 UE4 + AirSim 仿真。下文命令以 Bash 为例，每个新终端都从仓库根目录开始。仓库可以放在任意目录，旧文档中的绝对路径请换成本机路径。

## 1. 准备环境

建议使用 Ubuntu 20.04、ROS Noetic、catkin_tools、zsh、tmux、Conda 和支持 CUDA 的 NVIDIA 显卡。分别按 [规划端依赖](planner_simulator/README.md) 和 [感知端依赖](perception_predictor/README.md) 安装依赖，创建 Python 3.8 的 `flyco` 环境。

- 按感知端说明下载 SAM2 和网格预测权重。检查 `perception_predictor/src/sam_tracking/ckpt/` 与 [网格权重目录](perception_predictor/src/mesh_predict/resources/checkpoints/README.md)。权重未随源码提供。启动脚本默认离线运行，首次使用前应备齐依赖和本地模型缓存。
- 准备兼容的 UE4 与 AirSim 工程。本地使用 UE 4.27 环境，原作者文档使用 4.25，插件和工程版本应匹配。仓库提供 [y20.fbx](y20.fbx)，完整 UE 工程、打包场景和何尊资产需另备。
- 备份现有 AirSim 配置后，按 [settings.json](planner_simulator/script/setting/settings.json) 配置 `~/Documents/AirSim/settings.json`，使无人机名称、相机和雷达话题与脚本一致。

### 首次构建

两个工作空间分别构建。以下为新克隆目录的操作步骤。工作空间移动后请重新构建，避免沿用旧目录的缓存。

规划端在未激活 Conda 的终端执行：

```bash
source /opt/ros/noetic/setup.bash
cd planner_simulator
source src/3rdparty/embree-3/embree.bash
catkin config --extend /opt/ros/noetic --cmake-args -DCMAKE_BUILD_TYPE=Release -DPYTHON_EXECUTABLE=/usr/bin/python3
catkin build -j2
```

感知端另开终端执行：

```bash
source /opt/ros/noetic/setup.bash
conda activate flyco
cd perception_predictor
catkin config --extend /opt/ros/noetic --cmake-args -DCMAKE_BUILD_TYPE=Release -DPYTHON_EXECUTABLE="$CONDA_PREFIX/bin/python"
catkin build -j2
```

## 2. 搭建 Y20 场景

1. 在 AirSim 工程中复制已有场景（例如 arc），命名为 y20，保留地面、光照和无人机出生点，移除旧目标。
2. 将根目录的 `y20.fbx` 导入为静态网格，检查模型尺寸、朝向、材质与碰撞。UE 默认单位为厘米。参照 [场景截图](y20.png) 调整飞机，确认轮胎接地，起点无遮挡。
3. 以无人机出生点为参照，旧导出脚本采用 ROS 世界坐标约 (30, 5, 0) m，5 m 为水平偏移。UE 的轴向取决于场景与出生点朝向，请在 RViz 核对。模型已接地时不要再额外抬高 5 m。
4. 检查 [高平尾优先区域](perception_predictor/src/sam_tracking/config/cluster_y20.yaml)。当前世界坐标范围是 X 20 至 40、Y -25.5 至 -11、Z 11.5 至 17 m。改变飞机位置、姿态或比例后，同步调整范围或关闭 `priority_roi_enabled`。
5. 启动 UE 的 Play 模式，让无人机静止在初始位置。ROS 启动脚本不会自动打开 UE 或切换关卡。

FBX 供 UE 生成仿真场景。Y20 巡检和在线彩色重建无需导出 PLY。其他场景可能仍使用静态 PLY 筛选彩色点。

## 3. 启动和巡检

**终端 A** 启动规划与感知，等待 RViz、相机画面和感知界面就绪。

```bash
source /opt/ros/noetic/setup.bash
conda activate flyco
./scripts/run.sh --scene y20
```

脚本会创建 tmux 会话 `flyco_stack_y20`。按 Ctrl+B 再按 D 可离开会话并保持程序运行。需要返回时执行 `tmux attach-session -t flyco_stack_y20`。Conda 安装在非默认位置时，启动前将 `CONDA_ROOT` 设为安装根目录。

**终端 B** 先执行初始飞行。

```bash
source /opt/ros/noetic/setup.bash
source planner_simulator/devel/setup.bash
python3 scripts/fake_joy.py before_ui
```

等待无人机到达初始观察位置。在感知界面确认目标，发送飞机文本提示，必要时框选飞机。检查分割轮廓和 `/tracking/target_pc` 是否对应飞机。确认目标稳定后，在终端 B 执行：

```bash
python3 scripts/fake_joy.py after_ui
```

也可以使用交互模式 `python3 scripts/fake_joy.py`，按 1 执行初始飞行，选择目标后按 2 开始自主巡检。自主巡检期间避免启动额外的手动位置指令发布器。

**何尊场景** 先在 UE 切换至对应关卡，启动时改用 `./scripts/run.sh --scene scaled_model`。提示词和默认框选坐标见 [何尊感知脚本](perception_predictor/scripts/run_percept_scaled_model.sh)，操作细节见 [何尊说明](README_RUN_INSPECTION.md)。

## 4. 查看结果

| RViz 项 | 话题 | 用途 |
|---|---|---|
| Mapping / target | `/sdf_map/target` | 红色累计目标体素，检查目标识别范围 |
| Recon / rgb_point_map | `/rgb_mapping/rgb_map` | 相机真实颜色的累计点云，颜色转换选 RGB8 |
| Prediction / predicted_mesh_used_planning | `/prediction/mesh` | 规划器采用的预测表面 |
| State / cmd 和 odom | 见 [话题说明](docs/flyco_rviz_topics.md) | 对比指令与实际里程计轨迹 |

只看彩色结果时关闭遮挡表面的红色目标、占据地图和预测网格。Y20 发布完整累计云，建议将该显示项的 Decay Time 改为 0，避免 RViz 反复保留旧的整幅地图。此建议仅适用于累计发布模式。

正常结束可查看规划日志中的 `Flight Finished`。Y20 的 99.8% 阈值针对当前预测网格采样点，实际重建完整性还需查看彩色点云。若需要保留结果，请在关闭节点前另行保存。

## 5. 常见问题和停止

- **没有彩色点**：检查是否执行了 after_ui，以及 `/sdf_map/target` 和 `/airsim_node/drone_1/world_img_rgb_pcd` 是否都有数据。同一体素需要从至少两个相差约 7° 的视角观察，初始静止阶段可能没有输出。
- **无人机悬停**：查看 `rostopic info /planning/pos_cmd` 的发布者、预测网格和全局重规划日志。局部规划失败会请求重试，单凭悬停无法确认任务完成。
- **找不到 Embree 头文件**：在构建规划端的同一终端加载 embree.bash。若感知端报缺权重，先确认启动环境与权重路径。
- **再次运行**：检查当前 tmux 会话，确认可停止相关 FlyCo 进程后，在根目录执行 `./scripts/kill.sh`。在 UE 重置无人机至起点再开始下一轮。

更多信息见 [修改对照](FlyCo_GitHub_Comparison_20261218.md) 和 [录制与回放](docs/y20_demo_recording.md)。录制辅助脚本中的 Conda 路径可能需要按本机安装位置调整。
