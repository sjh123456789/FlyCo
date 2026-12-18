#!/usr/bin/env python3
"""Export the largest FBX object as a ROS-frame triangle PLY for Y20 planning."""

import os
import sys

import bpy


def main():
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    if len(args) != 2:
        raise SystemExit("usage: export_y20_reference_mesh.py INPUT_FBX OUTPUT_PLY")

    input_path = os.path.abspath(args[0])
    output_path = os.path.abspath(args[1])

    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.fbx(filepath=input_path)

    mesh_objects = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    if not mesh_objects:
        raise RuntimeError("FBX contains no mesh objects")
    aircraft = max(mesh_objects, key=lambda obj: len(obj.data.polygons))
    aircraft.data.calc_loop_triangles()

    world_vertices = [aircraft.matrix_world @ vertex.co for vertex in aircraft.data.vertices]
    vertices = [(point.x + 30.0, -point.y + 5.0, point.z) for point in world_vertices]
    # Mirroring Blender Y into ROS Y reverses winding, so swap the last two indices.
    faces = [
        (triangle.vertices[0], triangle.vertices[2], triangle.vertices[1])
        for triangle in aircraft.data.loop_triangles
    ]

    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    with open(output_path, "w", encoding="ascii", newline="\n") as output:
        output.write("ply\n")
        output.write("format ascii 1.0\n")
        output.write("comment Complete Y20 triangle mesh in FlyCo ROS ENU coordinates\n")
        output.write("element vertex {}\n".format(len(vertices)))
        output.write("property float x\nproperty float y\nproperty float z\n")
        output.write("element face {}\n".format(len(faces)))
        output.write("property list uchar int vertex_indices\n")
        output.write("end_header\n")
        for x, y, z in vertices:
            output.write("{:.7f} {:.7f} {:.7f}\n".format(x, y, z))
        for a, b, c in faces:
            output.write("3 {} {} {}\n".format(a, b, c))

    bounds_min = [min(point[axis] for point in vertices) for axis in range(3)]
    bounds_max = [max(point[axis] for point in vertices) for axis in range(3)]
    print("Y20_REFERENCE_VERTICES={}".format(len(vertices)))
    print("Y20_REFERENCE_FACES={}".format(len(faces)))
    print("Y20_REFERENCE_BOUNDS_MIN={}".format(tuple(round(v, 3) for v in bounds_min)))
    print("Y20_REFERENCE_BOUNDS_MAX={}".format(tuple(round(v, 3) for v in bounds_max)))


if __name__ == "__main__":
    main()
