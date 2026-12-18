# FlyCo RViz 消息与显示项说明

本文档说明 [`FlyCo.rviz`](../planner_simulator/src/flyco_planner_manager/config/FlyCo.rviz) 中配置的所有 ROS 消息显示项。Y20 与其他场景通过 `flyco_planner_manager/launch/rviz.launch` 加载同一份配置，因此本文也适用于 Y20。

## 1. 阅读约定

### 1.1 默认开关

表格中的“默认”表示配置文件内显示项自身的 `Enabled` 值。父分组关闭时，即使子项自身为开启，也不会实际订阅或显示。

主要父分组默认状态如下：

| 分组 | 默认 | 内容 |
|---|---:|---|
| `State` | 开 | 执行轨迹、无人机模型、相机视场 |
| `Sensors` | 开 | AirSim 图像、深度图和原始 LiDAR |
| `Perception` | 关 | SAM 跟踪和目标/环境分类点云 |
| `Mapping` | 开 | 占据栅格、目标栅格、环境栅格和地图调试信息 |
| `Prediction` | 开 | 补全网络输入和预测网格 |
| `Planning/SpaceDecomp` | 关 | 骨架和空间分解调试信息 |
| `Planning/ViewpointGeneration` | 开 | 候选视点调试信息，但子项默认均关闭 |
| `Planning/GlobalPathPlanning` | 开 | 全局覆盖路径和未覆盖区域 |
| `Planning/LocalPathReplanning` | 开 | 局部视点、路径和避障调试信息 |
| `Planning/LocalMotionRelanning` | 开 | 最终轨迹、航点和走廊 |
| `Recon` | 开 | RGB 点云重建 |

### 1.2 RViz 消息类型

| RViz Class | ROS 消息类型 | 用途 |
|---|---|---|
| `rviz/PointCloud2` | `sensor_msgs/PointCloud2` | 点云、体素或采样点 |
| `rviz/Image` | `sensor_msgs/Image` | RGB、深度或网络输入图像 |
| `rviz/Path` | `nav_msgs/Path` | 连续位置轨迹 |
| `rviz/Odometry` | `nav_msgs/Odometry` | 位姿、速度和协方差 |
| `rviz/Marker` | `visualization_msgs/Marker` | 单个模型、曲线、网格或文字 |
| `rviz/MarkerArray` | `visualization_msgs/MarkerArray` | 一组视点、路径段、视场或状态标记 |

### 1.3 点云颜色不是传感器数量

RViz 可在显示阶段为同一份 XYZ 点云着色。颜色变换含义如下：

| Color Transformer | 含义 |
|---|---|
| `FlatColor` | 所有点使用 RViz 中设置的固定颜色 |
| `AxisColor` | 按指定坐标轴的数值映射颜色；本配置通常按 Z 高度显示彩虹色 |
| `Intensity` | 按点云的 `intensity` 字段映射颜色；没有该字段时显示可能无意义或出现状态警告 |
| `RGB8` | 使用点云消息自身携带的 RGB 颜色 |

AirSim 原始 LiDAR `/airsim_node/drone_1/lidar/LidarSensor1` 只有 `x/y/z` 字段，没有 RGB 或 intensity。配置中的多种颜色主要来自地图分类、Z 高度着色、规划 Marker 和 RGB 重建点云。

## 2. 基础坐标显示

| 显示名 | 类型 | 默认 | 说明 |
|---|---|---:|---|
| `Axes` | `rviz/Axes` | 开 | 固定坐标系原点及 XYZ 轴 |
| `Grid` | `rviz/Grid` | 关 | 世界坐标系水平参考网格 |

## 3. State：飞行状态与轨迹

主要发布节点：`/traj_server` 和 `/flyco_planner`。

| 显示名 | ROS 话题 | 类型 | 默认 | 说明 |
|---|---|---|---:|---|
| `cmd` | `/traj_server/exec_traj` | `nav_msgs/Path` | 开 | 轨迹服务器当前实际执行的位置轨迹，RViz 固定蓝色 |
| `odom` | `/traj_server/odom_traj` | `nav_msgs/Path` | 关 | 根据里程计累计得到的实际飞行轨迹，RViz 固定绿色 |
| `robot` | `/traj_server/robot_vis` | `Marker` | 开 | 当前无人机位置和姿态模型 |
| `ellipsoid` | `/traj_server/robot_ellipsoid` | `Marker` | 关 | 无人机碰撞/安全包络椭球 |
| `fov` | `/traj_server/fov_vis` | `Marker` | 开 | 当前相机或云台视场锥体 |
| `exec_section` | `/hcopp/exec_part` | `MarkerArray` | 关 | 全局覆盖路径中当前执行的区段 |
| `planned_pos_traj` | `/traj_server/planned_pos_traj` | `Marker` | 开 | 当前规划的位置多项式轨迹 |
| `planned_ori_traj` | `/traj_server/planned_ori_traj` | `MarkerArray` | 关 | 当前规划的机身/相机朝向轨迹 |

`cmd` 与 `odom` 的区别：前者是控制器收到的期望轨迹，后者是无人机实际运动轨迹。排查跟踪误差时应同时开启二者。

## 4. Sensors：AirSim 原始传感器

主要发布节点：`/airsim_node`。

| 显示名 | ROS 话题 | 类型 | 默认 | 说明 |
|---|---|---|---:|---|
| `FPV` | `/airsim_node/drone_1/front_center/Scene` | `sensor_msgs/Image` | 开 | 前置相机 RGB 画面 |
| `FPV_Depth` | `/airsim_node/drone_1/front_center/DepthPerspective` | `sensor_msgs/Image` | 关 | 前置相机透视深度图 |
| `LiDAR` | `/airsim_node/drone_1/lidar/LidarSensor1` | `PointCloud2` | 关 | LiDAR 传感器坐标系下的原始 XYZ 点云；配置为单色 `FlatColor` |

原始 LiDAR 默认关闭，因此默认界面中看到的彩色点云通常不是这一项。

## 5. Perception：目标跟踪与点云分类

父分组 `Perception` 默认关闭。主要发布节点是 `/sam_tracking_node`；`/tracking/all_pc` 在当前 Y20 运行中没有发布者，属于遗留/可选调试话题。

| 显示名 | ROS 话题 | 类型 | 子项默认 | 说明 |
|---|---|---|---:|---|
| `all_pc` | `/tracking/all_pc` | `PointCloud2` | 开 | 跟踪模块使用的全部累计点；当前栈通常不发布该话题 |
| `env_pc` | `/tracking/env_pc` | `PointCloud2` | 开 | 聚类后判定为非目标的环境点云 |
| `target_pc` | `/tracking/target_pc` | `PointCloud2` | 开 | 聚类后判定为目标飞机的点云，也是网格补全模块的主要输入 |
| `tracking_pose` | `/tracking/pose` | `nav_msgs/Odometry` | 关 | 目标聚类的估计位姿和协方差 |

这三个点云显示项配置为 `Intensity`，但跟踪节点发布的是 `pcl::PointXYZ`。需要稳定单色显示时，应改为 `FlatColor`。

## 6. Mapping：占据地图与目标地图

主要发布节点：`/flyco_planner` 内部的 `MapROS`。这里显示的是算法地图体素，不是原始 LiDAR 帧。

| 显示名 | ROS 话题 | 类型 | 默认 | 颜色/说明 |
|---|---|---|---:|---|
| `mapping_range` | `/sdf_map/mapping_range` | `MarkerArray` | 关 | 当前地图有效范围边界 |
| `occupied_all` | `/sdf_map/occupancy_all` | `PointCloud2` | 开 | 全局已占据体素；`AxisColor(Z)`，因此不同高度显示为不同颜色 |
| `occupied_all_inflate` | `/sdf_map/occupancy_all_inflate` | `PointCloud2` | 关 | 全局占据体素经过安全半径膨胀后的结果，灰色半透明盒体 |
| `occupied_local` | `/sdf_map/occupancy_local` | `PointCloud2` | 关 | 当前局部地图中的占据体素，按 Z 着色 |
| `occupied_local_inflate` | `/sdf_map/occupancy_local_inflate` | `PointCloud2` | 关 | 局部膨胀障碍物 |
| `unknown` | `/sdf_map/unknown` | `PointCloud2` | 开 | 未观测体素，灰色半透明；当前实现保留 Publisher，但常规全局发布代码已关闭 |
| `local_esdf` | `/sdf_map/esdf` | `PointCloud2` | 关 | 局部 ESDF 距离场，intensity 表示到障碍物的距离 |
| `local_range` | `/sdf_map/update_range` | `Marker` | 关 | 本次局部地图更新的包围范围 |
| `depth_cloud` | `/sdf_map/depth_cloud` | `PointCloud2` | 关 | 深度图反投影并变换到地图坐标系的点云 |
| `lidar_scan` | `/airsim_node/drone_1/world_lidar_cloud` | `PointCloud2` | 关 | 已变换到世界坐标系的 LiDAR 点云，按 Z 着色 |
| `rgb_scan` | `/airsim_node/drone_1/world_img_rgb_pcd` | `PointCloud2` | 关 | 单帧 RGB-D 世界点云，使用消息自带 RGB |
| `target` | `/sdf_map/target` | `PointCloud2` | 开 | 写入目标缓冲区的飞机占据体素，固定红色 |
| `environment` | `/sdf_map/env` | `PointCloud2` | 开 | 写入环境缓冲区的非目标占据体素，固定黑色 |
| `hc_inflate` | `/hcopp/internal` | `PointCloud2` | 关 | 覆盖规划器内部/膨胀区域，按 Z 着色 |
| `hc_occupied` | `/hcopp/occupied` | `PointCloud2` | 关 | 覆盖规划器判定的占据点，固定黑色球体 |

Y20 的 `/sdf_map/target` 由在线分割得到的 `/tracking/target_pc` 写入目标体素缓冲区，并在飞行过程中累计。它既可以作为固定红色的几何巡检结果，也会作为 Y20 RGB 重建的在线目标筛选依据。

默认界面中“彩虹色点云”的主要来源是 `occupied_all`，因为它明确使用 `AxisColor` 按 Z 高度着色。

## 7. Prediction：目标网格补全

主要发布节点：`/mesh_predict_node` 和 `/flyco_planner`。

| 显示名 | ROS 话题 | 类型 | 默认 | 说明 |
|---|---|---|---:|---|
| `pred_debug_pc` | `/mesh_predict_node/debug_pointcloud` | `PointCloud2` | 关 | 补全网络的调试点云 |
| `predict_input_imgs` | `/prediction/input_image` | `sensor_msgs/Image` | 关 | 网络输入或中间投影图像 |
| `predicted_mesh_used_planning` | `/prediction/mesh` | `Marker` | 开 | 已经被规划器接收并用于规划的预测网格 |
| `cur_predicted_mesh` | `/prediction/mesh_vis` | `Marker` | 关 | 补全节点最新生成的网格可视化，不保证已经被规划器采用 |

`predicted_mesh_used_planning` 是三角网格 Marker，不是 LiDAR 点云。飞机局部看起来像连续表面时，通常是这一项。

## 8. Planning/SpaceDecomp：骨架与空间分解

父分组默认关闭。消息由 `/flyco_planner` 的骨架分解和可视化模块发布，主要用于算法调试。

| 显示名 | ROS 话题 | 类型 | 子项默认 | 说明 |
|---|---|---|---:|---|
| `input_cloud` | `/skeleton_decomp_vis/input_cloud` | `PointCloud2` | 关 | 骨架分解输入表面点云，绿色 |
| `ROSA_pts` | `/skeleton_decomp_vis/drosa_pts` | `PointCloud2` | 关 | ROSA/dROSA 收缩后的骨架候选点，红色 |
| `rejected_candidates` | `/skeleton_decomp_debug/inlier_candidates_rejected` | `PointCloud2` | 关 | 可见性/内点筛选中被拒绝的候选点 |
| `relaxed_candidates` | `/skeleton_decomp_debug/inlier_candidates_relaxed` | `PointCloud2` | 关 | 放宽条件后接受的候选点 |
| `inliers` | `/skeleton_decomp_debug/inliers` | `PointCloud2` | 关 | 骨架或表面拟合使用的内点集合 |
| `skeleton_vertices` | `/skeleton_decomp_debug/dcrosa_topo_vertices` | `PointCloud2` | 开 | 最终拓扑骨架顶点，青色球体 |
| `skeleton_edges` | `/skeleton_decomp_debug/dcrosa_topo_edges` | `Marker` | 关 | 连接骨架顶点的拓扑边 |
| `skeleton_branches` | `/skeleton_decomp_debug/dcrosa_topo_branches` | `MarkerArray` | 开 | 按分支组织的骨架段 |
| `sub_space` | `/skeleton_decomp_vis/sub_space` | `PointCloud2` | 开 | 由骨架分解得到的子空间聚类；点云自带 RGB，不同颜色代表不同子空间 |

因为父分组 `SpaceDecomp` 默认关闭，上述三个“子项默认开启”的消息默认也不会实际显示。

## 9. Planning/ViewpointGeneration：视点生成

父分组开启，但四个子项默认均关闭。

| 显示名 | ROS 话题 | 类型 | 默认 | 说明 |
|---|---|---|---:|---|
| `correct_normals` | `/hcopp/correctNormals` | `MarkerArray` | 关 | 修正后的目标表面法向量 |
| `Init_Vps` | `/hcopp/init_vps` | `MarkerArray` | 关 | 根据目标表面生成的初始候选视点 |
| `viewpoint_fov` | `/hcopp/valid_vp` | `MarkerArray` | 关 | 有效候选视点及对应相机视场 |
| `sub_viewpoints` | `/hcopp/sub_finalvps` | `MarkerArray` | 关 | 分配到各个子空间后的最终视点 |

Marker 的颜色由发布消息自身决定，通常用于区分有效性、子空间或视点方向。

## 10. Planning/GlobalPathPlanning：全局覆盖路径

| 显示名 | ROS 话题 | 类型 | 默认 | 说明 |
|---|---|---|---:|---|
| `surface` | `/skeleton_decomp_vis/input_cloud` | `PointCloud2` | 关 | 规划使用的目标表面，按 Z 着色 |
| `global_uncovered_surf` | `/hcopp/global_uncovered_area` | `PointCloud2` | 关 | 全局累计未覆盖表面，粉色 |
| `cur_uncovered_surface` | `/hcopp/uncovered_area` | `PointCloud2` | 开 | 当前重规划周期仍未覆盖的表面，红色大点 |
| `global_seq` | `/hcopp/decomp_global_path` | `MarkerArray` | 开 | 分解后按访问顺序连接的全局路径 |
| `global_boundary` | `/hcopp/global_boundary` | `MarkerArray` | 关 | 全局规划区域或子空间边界 |
| `refine_joint` | `/hcopp/JointSphere` | `MarkerArray` | 关 | 路径拼接/细化连接点 |
| `global_yaw_path` | `/hcopp/yaw_traj_` | `MarkerArray` | 关 | 全局路径上的偏航方向 |
| `Order` | `/hcoppTraj/drone_status` | `MarkerArray` | 关 | 无人机沿全局序列的状态/顺序标记 |
| `path_vis_cloud` | `/hcopp/vis_path_cloud_` | `PointCloud2` | 关 | 用点云形式采样显示的路径 |
| `sub_paths` | `/hcopp/local_paths` | `MarkerArray` | 关 | 各子空间内部路径 |
| `global_start` | `/hcopp/global_start_` | `MarkerArray` | 关 | 全局规划起点标记 |
| `global_pos_path` | `/hcopp/HCOPP_Path` | `Marker` | 关 | HCOPP 输出的全局位置路径 |
| `sub_viewpoints` | `/hcopp/vps_decomp` | `MarkerArray` | 关 | 按空间分解归类的视点 |
| `global_waypoints` | `/hcopp/HCOPP_Waypts` | `Marker` | 关 | 全局路径航点 |
| `prior_path` | `/hcopp/before_consistency_path` | `Marker` | 关 | 一致性修正前的原始路径 |
| `viewpoints_vis_graph` | `/hcopp/vps_vis_graph` | `Marker` | 关 | 视点之间的可见性/连通图 |

`cur_uncovered_surface` 会随着巡检进度减少；其红色不表示碰撞或错误，而表示尚未完成覆盖的区域。

## 11. Planning/LocalPathReplanning：局部重规划

| 显示名 | ROS 话题 | 类型 | 默认 | 说明 |
|---|---|---|---:|---|
| `local_viewpoints` | `/local_planning/vp_local` | `MarkerArray` | 开 | 当前局部窗口内需要访问的视点 |
| `local_region` | `/local_planning/local_region` | `PointCloud2` | 关 | 局部重规划区域内的点云，按 Z 着色 |
| `local_box` | `/local_planning/local_box` | `Marker` | 关 | 局部重规划空间边界框 |
| `local_path` | `/local_planning/local_tour` | `MarkerArray` | 关 | 初始局部访问路径 |
| `local_path_order` | `/local_planning/local_tour_order` | `MarkerArray` | 关 | 初始局部路径的访问顺序 |
| `local_vis_region_st` | `/local_planning/local_visibility_st` | `PointCloud2` | 关 | 局部可见性安全区域，固定紫色 |
| `local_obstacle` | `/local_planning/local_env` | `PointCloud2` | 关 | 局部障碍点云，按 Z 着色 |
| `local_viewpoint_AABB` | `/local_planning/local_AABB` | `MarkerArray` | 关 | 局部视点集合的轴对齐包围盒 |
| `local_AABB_obstacle` | `/local_planning/local_AABB_obs` | `PointCloud2` | 关 | AABB 内障碍物，使用消息自带 RGB |
| `local_init_vis_st` | `/local_planning/local_init_visst` | `MarkerArray` | 关 | 局部路径初始可见性状态 |
| `local_occlusion` | `/local_planning/local_occlusion` | `PointCloud2` | 关 | 局部遮挡点，按 Z 着色 |
| `local_updated_path` | `/local_planning/local_updated_tour` | `MarkerArray` | 开 | 避障和一致性更新后的局部路径 |
| `local_updated_path_order` | `/local_planning/local_updated_tour_order` | `MarkerArray` | 关 | 更新后路径的访问顺序 |
| `local_updated_viewpoints` | `/local_planning/updated_vp_local` | `MarkerArray` | 关 | 更新后的局部视点 |
| `mesh_inside_check` | `/debug/test_vis` | `Marker` | 关 | 点/路径是否落入网格内部的调试标记 |
| `local_used_global_path` | `/local_planning/local_used_global_path` | `MarkerArray` | 开 | 局部规划实际采用的全局路径片段 |
| `local_used_global_prior` | `/local_planning/local_used_global_prior` | `MarkerArray` | 开 | 局部规划采用的上一周期先验路径 |

## 12. Planning/LocalMotionRelanning：轨迹优化

配置中的分组名称保留了原始拼写 `Relanning`。

| 显示名 | ROS 话题 | 类型 | 默认 | 说明 |
|---|---|---|---:|---|
| `pitch_traj` | `/hcoppTraj/PitchState` | `MarkerArray` | 关 | 优化轨迹上的俯仰角状态 |
| `yaw_traj` | `/hcoppTraj/YawState` | `MarkerArray` | 关 | 优化轨迹上的偏航角状态 |
| `gimbal_traj` | `/hcoppTraj/GimbalState` | `MarkerArray` | 关 | 云台姿态轨迹 |
| `pos_traj` | `/hcoppTraj/applied_trajectory` | `Marker` | 开 | 最终应用到轨迹服务器的位置轨迹 |
| `corridor_mesh` | `/hcopp/corridor/mesh` | `Marker` | 关 | 安全飞行走廊的面 |
| `corridor_edge` | `/hcopp/corridor/edge` | `Marker` | 关 | 安全飞行走廊的边 |
| `traj_route` | `/hcoppTraj/route` | `Marker` | 关 | 轨迹优化前后的路线参考线 |
| `traj_waypoints` | `/hcoppTraj/waypoints` | `Marker` | 开 | 轨迹优化使用的航点 |

## 13. Recon：RGB 点云重建

主要发布节点：`/rgb_point_mapping_node`。原有场景使用静态 PLY 筛选目标区域；Y20 使用累计的 `/sdf_map/target` 在线筛选 RGB-D 点，不加载预制 `model.ply`。

| 显示名 | ROS 话题 | 类型 | 默认 | 说明 |
|---|---|---|---:|---|
| `rgb_point_map` | `/rgb_mapping/rgb_map` | `PointCloud2` | 开 | 多帧 RGB-D 融合后的彩色目标体素地图；Y20 发布累计点云，RGB 值来自 UE 相机 |
| `img_3d` | `/rgb_mapping/img_3d` | `PointCloud2` | 关 | 当前图像投影形成的单帧三维彩色点云 |
| `cam` | `/rgb_mapping/fov` | `MarkerArray` | 关 | RGB 重建使用的相机位姿和视场 |

Y20 的彩色重建链路为 `/airsim_node/drone_1/world_img_rgb_pcd` + `/sdf_map/target` -> `/rgb_mapping/rgb_map`。PLY 不提供颜色，Y20 也不需要 PLY；在线目标地图只负责排除飞机之外的 RGB-D 点。

## 14. RViz 交互工具话题

这些话题由 RViz 工具主动发布，不是显示订阅。

| 工具/用途 | ROS 话题 | 消息类型 | 说明 |
|---|---|---|---|
| `2D Pose Estimate` | `/initialpose` | `geometry_msgs/PoseWithCovarianceStamped` | 设置初始位姿；当前规划器订阅此话题 |
| `2D Nav Goal` | `/move_base_simple/goal` | `geometry_msgs/PoseStamped` | 发送二维导航目标 |
| `Publish Point` | `/clicked_point` | `geometry_msgs/PointStamped` | 在三维视图中发布点击点 |

## 15. 当前 Y20 默认画面的快速判读

| 画面特征 | 最可能的显示项 |
|---|---|
| 随高度连续变化的彩虹色方块 | `Mapping/occupied_all` |
| 飞机表面的红色点 | `Mapping/target` 或 `GlobalPathPlanning/cur_uncovered_surface` |
| 黑色环境点 | `Mapping/environment` |
| 有三角面的飞机表面 | `Prediction/predicted_mesh_used_planning` |
| 具有相机画面真实颜色的点 | `Recon/rgb_point_map`（Y20 无 PLY 在线累计） |
| 蓝色连续曲线 | `State/cmd` |
| 绿色连续曲线 | `State/odom`，仅手动开启后显示 |
| 多个箭头、视锥或连线 | 规划模块发布的 Marker/MarkerArray |

## 16. 推荐显示组合

### 只看原始 LiDAR

关闭 `Mapping`、`Prediction`、`Planning` 和 `Recon`，然后开启 `State/LiDAR`。将其 `Color Transformer` 保持为 `FlatColor`，颜色选择白色或绿色，`Style` 建议使用 `Points`。

### 检查感知分割

开启 `Perception`，只保留 `env_pc` 与 `target_pc`。两项建议使用不同的 `FlatColor`，例如环境灰色、目标红色。关闭 `Mapping/occupied_all` 可避免占据地图遮挡原始分类结果。

### 检查轨迹跟踪误差

在 `State` 中同时开启 `cmd` 和 `odom`。蓝线是期望执行轨迹，绿线是实际里程计轨迹，两条线的空间偏差就是控制跟踪误差。

### 录制巡检 Demo

建议保留 `State/robot`、`State/fov`、`State/planned_pos_traj`、`Mapping/target`、`Prediction/predicted_mesh_used_planning`、`GlobalPathPlanning/cur_uncovered_surface`、`LocalPathReplanning/local_updated_path` 和 `LocalMotionRelanning/pos_traj`。关闭骨架和局部障碍调试项，避免画面信息过载。

## 17. 已知配置注意事项

| 项目 | 说明 |
|---|---|
| `/tracking/all_pc` | 当前 Y20 栈没有发布者，RViz 项属于遗留或可选调试配置 |
| `/sdf_map/unknown` | Publisher 存在，但常规全局地图发布函数中的实际 publish 已注释；开启显示不一定有数据 |
| `Intensity` + XYZ 点云 | `all_pc/env_pc/target_pc` 实际为 XYZ 点云，建议改用 `FlatColor` |
| 子项开、父组关 | `SpaceDecomp` 是典型情况；子项显示为开启并不代表 RViz 已订阅 |
| Marker 颜色 | Marker/MarkerArray 的颜色通常由发布节点写入消息，RViz 文件中不一定有固定颜色字段 |
| 显示不等于算法输入 | 在 RViz 中关闭任何显示项都不会停止对应算法，也不会改变规划结果 |

## 18. 相关实现位置

| 模块 | 文件 |
|---|---|
| RViz 启动 | [`rviz.launch`](../planner_simulator/src/flyco_planner_manager/launch/rviz.launch) |
| RViz 配置 | [`FlyCo.rviz`](../planner_simulator/src/flyco_planner_manager/config/FlyCo.rviz) |
| 地图点云发布 | [`map_ros.cpp`](../planner_simulator/src/plan_env/src/map_ros.cpp) |
| 规划可视化发布 | [`planning_visualization.cpp`](../planner_simulator/src/vis_utils/src/planning_visualization.cpp) |
| 轨迹显示发布 | [`traj_server.cpp`](../planner_simulator/src/flyco_planner_manager/src/traj_server.cpp) |
| RGB 点云地图 | [`rgb_point_map.cpp`](../planner_simulator/src/rgb_point_map/src/rgb_point_map.cpp) |
| SAM 点云聚类 | [`test_cluster_node.cpp`](../perception_predictor/src/sam_tracking/src/cluster/test_cluster_node.cpp) |
