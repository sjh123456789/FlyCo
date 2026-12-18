#include <cassert>

#include "visibility_st.hpp"

int main()
{
  ros::Time::init();

  auto preferred = boost::make_shared<pcl::PointCloud<pcl::PointXYZ>>();
  auto fallback = boost::make_shared<pcl::PointCloud<pcl::PointXYZ>>();
  fallback->push_back(pcl::PointXYZ(1.0F, 2.0F, 3.0F));

  auto selected = visibility_st::selectInlierCloud(preferred, fallback);
  assert(selected == fallback);

  auto empty = boost::make_shared<pcl::PointCloud<pcl::PointXYZ>>();
  visibility_st::setInliers(empty);
  Eigen::Vector3d position = Eigen::Vector3d::Zero();
  RTCScene scene = nullptr;
  assert(visibility_st::inlierCheck(position, scene));

  const Eigen::Vector3d surface_point = Eigen::Vector3d::Zero();
  const Eigen::Vector3d upward_normal = Eigen::Vector3d::UnitZ();
  const Eigen::Vector3d camera_above(0.0, 0.0, 5.0);
  const Eigen::Vector3d camera_below(0.0, 0.0, -5.0);
  const Eigen::Vector3d camera_at_grazing_angle(5.0, 0.0, 0.0);
  assert(visibility_st::incidenceCheck(camera_above, surface_point, upward_normal, 0.35));
  assert(!visibility_st::incidenceCheck(camera_below, surface_point, upward_normal, 0.35));
  assert(!visibility_st::incidenceCheck(camera_at_grazing_angle, surface_point, upward_normal, 0.35));
  assert(visibility_st::incidenceCheck(camera_below, surface_point, upward_normal, 0.0));

  return 0;
}
