# FlyCo 本地修改说明

对比日期为 2026-12-18。本地目录为 `/home/sjh/Data/FlyCo`。基准为 [FC-Family/FlyCo 官方 master 快照](https://github.com/FC-Family/FlyCo/tree/992ab2b6d193f79e45ae925497228ec45def67fc)，提交 `992ab2b6d193f79e45ae925497228ec45def67fc`，日期为 2026-10-06。

## 一、汇报摘要

本地版本针对运-20和何尊增加了独立的巡检场景。针对无人机中途停止和部分表面漏检的问题，调整了局部规划失败后的处理方式，统一了任务结束判断，并把观察角度纳入覆盖率计算。针对运-20高平尾容易漏检的问题，额外保留指定区域内实际测得的激光雷达点。彩色重建方面，改用在线识别的飞机点云筛选相机采集的彩色点，免去了提前制作飞机 PLY 文件的步骤。

**PLY 只影响这里的彩色点云筛选和显示，巡检路径规划本身不依赖这份文件。** 飞行过程中规划器仍然使用在线预测的三维网格。当前 Y20 配置还保留了尾翼的位置范围，因此不能把整套方案描述为完全没有场景先验。

## 二、如何理解本次对比

本地 `.git` 为空，官方仓库本次可见历史仅有一个提交。部分本地备份早于官方快照。下文将备份能证明的本地改动与仅能确认的版本差异分开。官方新版新增的内容不能据此认定为本地主动删除。

本次只读取文件、比对 Git 对象哈希和文本差异。未运行项目、编译、测试或启动 UE。以下效果描述均是代码意图，不能代替实飞结果或覆盖率测量。

## 三、场景与启动

| 项目 | 官方快照 | 本地版本 |
|---|---|---|
| 启动入口 | 统一的 run_map_plan.sh、run_percept.sh 和 flyco_planner.launch | [run.sh](scripts/run.sh) 按场景名选择两端脚本，18 组场景脚本和独立 launch 共用 param.xml |
| 运-20 | 未提供该专用场景 | [规划参数](planner_simulator/src/flyco_planner_manager/launch/demo/flyco_planner_y20.launch)、[初始航点](planner_simulator/src/flyco_planner_manager/config/init_path/y20/initial_waypts.yaml)、[感知脚本](perception_predictor/scripts/run_percept_y20.sh)、[聚类配置](perception_predictor/src/sam_tracking/config/cluster_y20.yaml) |
| 何尊 | 未提供该专用场景 | [scaled_model](planner_simulator/src/flyco_planner_manager/launch/demo/flyco_planner_scaled_model.launch) 配置独立航点和 0.8 m 机体半径参数。[感知脚本](perception_predictor/scripts/run_percept_scaled_model.sh) 使用何尊文本和图像框，指定网格输入话题，最低输入点数设为 50 |
| 控制输入 | 通用脚本启动 joy_control.launch | [Y20 脚本](planner_simulator/script/run_map_plan_y20.sh) 单独启动 joy_node，避免手柄控制节点和轨迹服务器同时发布位置指令 |
| 环境管理 | 官方有 Docker 目录及统一启动脚本 | 本地以 tmux、ROS 和 Conda 为主，[感知入口](perception_predictor/scripts/start_percept_refactor.zsh) 支持 flyco 环境、离线模型、库路径及显存分配配置 |

### Y20 参数对照

官方列来自该提交的 [通用默认配置](https://github.com/FC-Family/FlyCo/blob/992ab2b6d193f79e45ae925497228ec45def67fc/planner_simulator/src/flyco_planner_manager/launch/demo/param.xml)。官方未提供 Y20 基准场景。

| 参数 | 官方通用默认值 | 本地 Y20 |
|---|---:|---:|
| 地图尺寸（米） | 120 × 80 × 55 | 80 × 90 × 40 |
| 地面高度 / 顶部高度（米） | -3 / 52 | 0 / 33 |
| 覆盖率阈值 | 99.0% | 99.8% |
| 视点采样距离 / 最大可视距离（米） | 8 / 10 | 6 / 12 |
| 视场角（垂直 / 水平） | 55° / 70° | 45° / 50° |
| 俯仰上限 | 35° | 75° |
| 无人机半径参数 | 0.25 m | 0.9 m |
| 最大速度 | 1.0 m/s | 1.0 m/s |
| 网格采样参数 | 5000 | 8000 |
| global_solving / tsp_horizon | 150 / 75 | 120 / 80 |

Y20 另设视点安全高度 1.8 m、视点迭代上限 5 和保留下限 1。早期本地备份 `flyco_planner_y20.launch_20260802_bak` 可确认覆盖阈值从 99.0% 调至 99.8%，视点距离从 8 m 调至 6 m。表中其他差异不一定经历了从官方默认值到本地值的变化。

## 四、覆盖率与任务终止

| 改动 | 原有行为与当前逻辑 | 本地依据 |
|---|---|---|
| 统一结束判断 | 官方进度线程会单独采样网格、计算覆盖率并发送结束信号。本地进度线程只显示全局规划器统计的覆盖率，正常结束由全局规划分支发布 /flight_end | [planner_node.cpp](planner_simulator/src/hierarchical_coverage_planner/src/planner_node.cpp#L891) |
| 加入表面朝向 | 先校正表面法线，再检查观察角度、相机视野和遮挡。Y20 要求有效法线和表面指向相机的方向余弦至少为 0.35，夹角约不超过 69.5°，减少背面和过度斜视被误计 | [方向检查](planner_simulator/src/plan_utils/visibility_st.hpp#L59)、[覆盖计算](planner_simulator/src/hierarchical_coverage_planner/src/fcplanner_pp.cpp#L1246) |
| 提高门槛 | 按已执行轨迹对当前预测表面采样点计算覆盖率。严格超过 99.8% 才触发 Y20 覆盖终止。采样点总数为零时统计置零，跳过该次阈值判断 | [fcplanner_pp.cpp](planner_simulator/src/hierarchical_coverage_planner/src/fcplanner_pp.cpp#L1282) |
| 局部失败重试 | 旧逻辑可能等待或直接结束。当前每次尝试先清空可行标志，找不到局部范围、轨迹生成失败或可行性检查失败时，尝试请求全局重规划 | [local_replan.cpp](planner_simulator/src/hierarchical_coverage_planner/src/local_replan.cpp#L108)、[重试分支](planner_simulator/src/hierarchical_coverage_planner/src/planner_node.cpp#L719) |

**99.8% 的分母是当前预测模型的采样点数。** 尚未进入预测模型的部位可能不在统计中。该数值也不能表示已有 99.8% 的真实飞机表面完成彩色重建。重试机制无法保证每次都生成可行路径。

关于时间参数，[hcsolver.cpp](planner_simulator/src/hierarchical_coverage_planner/src/hcsolver.cpp#L1252) 按航点间的空间距离累计路径长度，和 `global_solving=120` 比较，单位为米。周期性重规划使用 [fsm/global_plan_time](planner_simulator/src/flyco_planner_manager/launch/modules/async_planning_fsm.xml#L9)，默认 2 秒。两者都不代表任务总时限。

## 五、目标识别与彩色重建

### 高平尾补充识别

Y20 文本提示加入高置后掠翼、四台发动机和 T 形尾翼等特征。脚本传入最低高度 0.3 m 和聚类容差 1.5 m。[聚类代码](perception_predictor/src/sam_tracking/src/cluster/pc_cluster.cpp) 增加可选优先区域，允许常规聚类漏选时保留区域内的真实雷达回波。

当前区域为 X 轴 20 至 40 m，Y 轴 -25.5 至 -11 m，Z 轴 11.5 至 17 m。移动或旋转 UE 中的飞机后需要重新核对这些范围。该功能无法补出传感器没采到的点，也无法保证高平尾已全部拍摄。

### 去掉彩色显示对 PLY 的依赖

官方 RGB 映射先读取预制表面点坐标，保留距其小于 1 m 的 RGB-D 点。直接移除文件会使原筛选器缺少参照，导致真实彩色点云无法正常显示。颜色一直来自相机。

本地 [RGB 映射节点](planner_simulator/src/rgb_point_map/src/rgb_point_map.cpp#L152) 保留静态模式，Y20 启用在线模式。[目标回调](planner_simulator/src/rgb_point_map/src/rgb_point_map_utils.cpp#L196) 用累计目标云更新 KD-Tree，更新间隔至少 0.5 秒。通过多视角验证且距目标小于 0.6 m 的 RGB-D 体素进入累计地图，按 2 Hz 发布。原有多视角要求为至少两个相差约 7° 的观察方向。

| RViz 显示 | 话题 | 解释 |
|---|---|---|
| Mapping/target | `/sdf_map/target` | 在线目标几何体素，红色由 RViz 指定，供彩色点筛选使用 |
| Recon/rgb_point_map | `/rgb_mapping/rgb_map` | 来自 `/airsim_node/drone_1/world_img_rgb_pcd` 的相机颜色和三维坐标，按 5 cm 体素融合 |
| Prediction/predicted_mesh_used_planning | `/prediction/mesh` | 规划器采用的预测网格可视化，预测输入话题为 `/prediction/predicted_mesh` |

在线筛选效果受目标分割和 RGB-D 配准影响，靠近起落架的地面可能混入。当前 Y20 launch 未启用离线参考网格发布器，项目保留的模型导出脚本属于辅助工具。

## 六、飞行控制和运行稳定性

- [规划管理器](planner_simulator/src/flyco_planner_manager/src/flyco_planner_manager.cpp) 增加 X、RB 激活按键参数和数组边界检查。对照本地备份，激活函数移除了嵌套 ros::spin 和随后停止服务的调用。[初始轨迹](planner_simulator/src/hierarchical_coverage_planner/src/init_traj.cpp) 发布后继续保留发布器和订阅器。
- [轨迹服务器](planner_simulator/src/flyco_planner_manager/src/traj_server.cpp) 使用 [时间限制函数](planner_simulator/src/flyco_planner_manager/include/flyco_planner_manager/traj_server_utils.h)，将上一段轨迹取样时间限制在零和该段总时长之间。此处与官方快照有差异，本地 traj_server.cpp_bak 已包含该逻辑。
- [网格预测](perception_predictor/src/mesh_predict/src/mesh_predict/ros/node.py) 增加互斥控制和 CUDA 显存不足处理。输入点数门槛可配置，参数回退值为 512。[发布器](perception_predictor/src/mesh_predict/src/mesh_predict/ros/publishers.py) 遇到无效网格时复用上一份有效结果，无缓存时跳过网格发布。复用期间规划器看到的可能是旧几何。
- [可见性工具](planner_simulator/src/plan_utils/visibility_st.hpp) 在稠密内点为空时提供采样点云回退。[骨架分解](planner_simulator/src/skeleton_decomp/src/sk_decomp.cpp) 增加可视化开关，规划器初始化时可关闭内部显示。两个规划包的 CMake 文件增加 Embree 链接路径配置。

## 七、整理代码时的文件分类

| 分类 | 路径及处理说明 |
|---|---|
| 场景入口 | `scripts/run.sh`、`planner_simulator/script/run_map_plan_*.sh`、`perception_predictor/scripts/run_percept_*.sh`、`launch/demo/flyco_planner_*.launch` 需要按场景成套理解。官方已统一入口，不能把全部独立脚本都归为新增算法 |
| 开发与演示 | [模拟手柄](scripts/fake_joy.py)、[起点检查](scripts/check_y20_start.py)、[录制](scripts/record_y20_demo.sh)、[回放](scripts/replay_y20_demo.sh)、[场景运行说明](README_RUN_INSPECTION.md)、[话题说明](docs/flyco_rviz_topics.md)、[录制说明](docs/y20_demo_recording.md) |
| 离线资产工具 | [导出点云](scripts/export_y20_ply_from_fbx.py)、[导出参考网格](scripts/export_y20_reference_mesh.py)、[参考网格发布器](planner_simulator/src/flyco_planner_manager/scripts/publish_reference_mesh.py)。当前 Y20 在线巡检不要求运行这些工具 |
| 回归检查 | [tests](tests/) 下有场景配置、激活流程、模拟手柄、覆盖判断、局部重试、显存异常、空网格、空内点和轨迹时间边界等测试文件。本次未执行 |
| 独立保存 | Blender、FBX、图片、模型权重、录包、运行日志、构建目录、`backups/` 和源文件旁的 `*_bak` 分别属于资产、环境、实验记录或历史备份，未计入核心源码差异 |

## 附录：同路径文件差异索引

下表按本地相对路径分组，列出对比范围中内容哈希不同的同名文件。每行内的文件名均相对该行目录。扫描范围覆盖两个工作空间的 src 和启动脚本目录、根目录 scripts、docs、tests 中常见源码和配置扩展名。排除大型依赖目录、LKH solution、备份和二进制资产，另剔除 FPS 的 input.txt、output.txt 运行数据。新增文件和上游独有文件未纳入本表。

差异包括 SAM2 深度引导、掩码编码、预测模型配置与权重路径、A* 搜索接口、局部重规划、骨架采样、RViz 以及脚本组织。仅凭当前快照无法确认这些差异全部由本地开发产生，尤其是第三方代码、默认参数和接口版本。

| 目录 | 内容不同的文件 |
|---|---|
| `perception_predictor/src/mesh_predict/config/profiles/` | `sim.yaml` |
| `perception_predictor/src/mesh_predict/config/runtime/` | `pc_mesh_predict_model.yaml`、`pc_mesh_predict_model_alternating.yaml`、`pc_mesh_predict_runtime.yaml`、`pc_mesh_predict_runtime_alternating.yaml` |
| `perception_predictor/src/mesh_predict/launch/` | `mesh_predict.launch` |
| `perception_predictor/src/mesh_predict/resources/checkpoints/` | `README.md` |
| `perception_predictor/src/mesh_predict/src/mesh_predict/core/` | `orchestrator.py`、`processing.py` |
| `perception_predictor/src/mesh_predict/src/mesh_predict/pmp/models/pointclouds/` | `simplepoint.py` |
| `perception_predictor/src/mesh_predict/src/mesh_predict/ros/` | `node.py`、`params.py`、`publishers.py` |
| `perception_predictor/src/sam_tracking/config/` | `cluster.yaml`、`tracking.yaml`、`tracking_no_depth.yaml` |
| `perception_predictor/src/sam_tracking/include/sam_tracking/cluster/` | `pc_cluster.hpp` |
| `perception_predictor/src/sam_tracking/launch/` | `full_stack.launch`、`tracking.launch` |
| `perception_predictor/src/sam_tracking/` | `requirements.txt` |
| `perception_predictor/src/sam_tracking/src/cluster/` | `pc_cluster.cpp`、`test_cluster_node.cpp` |
| `perception_predictor/src/sam_tracking/src/sam_tracking/core/` | `depth_guidance.py`、`tracking_pipeline.py` |
| `perception_predictor/src/sam_tracking/src/sam_tracking/providers/` | `sam2_camera_provider.py` |
| `perception_predictor/src/sam_tracking/src/sam_tracking/ros/` | `message_builders.py`、`params.py`、`tracking_manager.py` |
| `perception_predictor/src/sam_tracking/thirdparty/sam2-realtime/sam2/modeling/` | `sam2_base.py`、`sam2_utils.py` |
| `planner_simulator/src/airsim_simulator/px4ctrl/launch/` | `ctrl_md.launch` |
| `planner_simulator/src/flyco_planner_manager/` | `CMakeLists.txt` |
| `planner_simulator/src/flyco_planner_manager/config/` | `FlyCo.rviz` |
| `planner_simulator/src/flyco_planner_manager/include/flyco_planner_manager/` | `flyco_planner_manager.h` |
| `planner_simulator/src/flyco_planner_manager/launch/demo/` | `param.xml` |
| `planner_simulator/src/flyco_planner_manager/launch/modules/` | `viewpoint_generation.xml` |
| `planner_simulator/src/flyco_planner_manager/src/` | `flyco_planner_manager.cpp`、`traj_server.cpp` |
| `planner_simulator/src/gcopter/` | `root_finder.hpp` |
| `planner_simulator/src/hierarchical_coverage_planner/` | `CMakeLists.txt` |
| `planner_simulator/src/hierarchical_coverage_planner/include/hierarchical_coverage_planner/` | `fcplanner_pp.h`、`local_replan.h`、`planner_node.h` |
| `planner_simulator/src/hierarchical_coverage_planner/src/` | `fcplanner_pp.cpp`、`hctraj.cpp`、`init_traj.cpp`、`local_replan.cpp`、`planner_node.cpp` |
| `planner_simulator/src/path_searching/include/path_searching/` | `astar2.h` |
| `planner_simulator/src/path_searching/src/` | `astar2.cpp` |
| `planner_simulator/src/plan_utils/` | `visibility_st.hpp` |
| `planner_simulator/src/rgb_point_map/include/rgb_point_map/` | `rgb_point_map.h` |
| `planner_simulator/src/rgb_point_map/src/` | `rgb_point_map.cpp`、`rgb_point_map_utils.cpp` |
| `planner_simulator/src/skeleton_decomp/fps/sampling_cpu/src/` | `kdtree_main.cpp` |
| `planner_simulator/src/skeleton_decomp/include/skeleton_decomp/` | `adaptive_utils.h`、`sk_decomp.h` |
| `planner_simulator/src/skeleton_decomp/src/` | `adaptive_utils.cpp`、`sk_decomp.cpp` |
| `planner_simulator/src/viewpoint_manager/include/viewpoint_manager/` | `viewpoint_manager.h` |
| `planner_simulator/src/viewpoint_manager/src/` | `viewpoint_manager.cpp` |
| `scripts/` | `run.sh` |
