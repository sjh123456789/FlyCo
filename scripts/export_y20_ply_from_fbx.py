#!/usr/bin/env python3
"""Export the UE-verified Y20 FBX as a ROS-frame XYZ-only PLY point cloud.

Run through Blender so the FBX geometry is decoded by Blender's importer:

  blender --factory-startup -b --python scripts/export_y20_ply_from_fbx.py -- \
    y20.fbx planner_simulator/src/rgb_point_map/check_scene/y20/model.ply
"""

import bisect
import math
import os
import random
import sys

import bpy


def parse_args():
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    if len(args) < 2:
        raise SystemExit(
            "usage: export_y20_ply_from_fbx.py INPUT_FBX OUTPUT_PLY "
            "[ROS_X ROS_Y ROS_Z SURFACE_SAMPLES]"
        )

    input_path = os.path.abspath(args[0])
    output_path = os.path.abspath(args[1])
    ros_origin = tuple(float(value) for value in (args[2:5] or (30.0, 5.0, 0.0)))
    surface_samples = int(args[5]) if len(args) > 5 else 100000
    return input_path, output_path, ros_origin, surface_samples


def import_fbx(input_path):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.fbx(filepath=input_path)

    mesh_objects = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    if not mesh_objects:
        raise RuntimeError("FBX contains no mesh objects: {}".format(input_path))
    return mesh_objects


def collect_geometry(mesh_objects):
    vertices = []
    seen_vertices = set()
    triangles = []
    cumulative_areas = []
    total_area = 0.0

    for obj in mesh_objects:
        mesh = obj.data
        mesh.calc_loop_triangles()
        world_vertices = [obj.matrix_world @ vertex.co for vertex in mesh.vertices]

        for point in world_vertices:
            key = tuple(round(value, 7) for value in point)
            if key not in seen_vertices:
                seen_vertices.add(key)
                vertices.append(point.copy())

        for loop_triangle in mesh.loop_triangles:
            a, b, c = (world_vertices[index] for index in loop_triangle.vertices)
            area = 0.5 * (b - a).cross(c - a).length
            if area <= 1e-12:
                continue
            total_area += area
            triangles.append((a.copy(), b.copy(), c.copy()))
            cumulative_areas.append(total_area)

    if not triangles:
        raise RuntimeError("FBX contains no non-degenerate triangles")
    return vertices, triangles, cumulative_areas, total_area


def sample_surface(triangles, cumulative_areas, total_area, count):
    rng = random.Random(20260715)
    points = []

    for _ in range(count):
        target_area = rng.random() * total_area
        triangle_index = bisect.bisect_left(cumulative_areas, target_area)
        a, b, c = triangles[triangle_index]

        root_u = math.sqrt(rng.random())
        v = rng.random()
        point = (1.0 - root_u) * a + root_u * (1.0 - v) * b + root_u * v * c
        points.append(point)

    return points


def to_ros(point, origin):
    # UE4 Force Front XAxis followed by this project's ENU X/Y swap.
    return point.x + origin[0], -point.y + origin[1], point.z + origin[2]


def write_ply(output_path, points):
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    with open(output_path, "w", encoding="ascii", newline="\n") as ply_file:
        ply_file.write("ply\n")
        ply_file.write("format ascii 1.0\n")
        ply_file.write("comment Generated from y20.fbx for FlyCo ROS ENU mapping\n")
        ply_file.write("element vertex {}\n".format(len(points)))
        ply_file.write("property float x\n")
        ply_file.write("property float y\n")
        ply_file.write("property float z\n")
        ply_file.write("end_header\n")
        for x, y, z in points:
            ply_file.write("{:.6f} {:.6f} {:.6f}\n".format(x, y, z))


def main():
    input_path, output_path, ros_origin, surface_sample_count = parse_args()
    mesh_objects = import_fbx(input_path)
    vertices, triangles, cumulative_areas, total_area = collect_geometry(mesh_objects)
    surface_points = sample_surface(
        triangles, cumulative_areas, total_area, surface_sample_count
    )
    ros_points = [to_ros(point, ros_origin) for point in vertices + surface_points]
    write_ply(output_path, ros_points)

    bounds_min = tuple(min(point[axis] for point in ros_points) for axis in range(3))
    bounds_max = tuple(max(point[axis] for point in ros_points) for axis in range(3))
    print("Y20_PLY_POINTS={}".format(len(ros_points)))
    print("Y20_PLY_SURFACE_AREA_M2={:.3f}".format(total_area))
    print("Y20_PLY_BOUNDS_MIN={}".format(tuple(round(value, 6) for value in bounds_min)))
    print("Y20_PLY_BOUNDS_MAX={}".format(tuple(round(value, 6) for value in bounds_max)))


if __name__ == "__main__":
    main()
