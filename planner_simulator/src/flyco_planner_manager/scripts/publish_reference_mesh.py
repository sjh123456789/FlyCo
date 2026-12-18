#!/usr/bin/env python3
"""Publish a static triangle PLY through FlyCo's predicted-mesh interface."""

import rospy
from quadrotor_msgs.msg import Mesh


def load_ascii_triangle_ply(path):
    vertex_count = None
    face_count = None
    with open(path, "r", encoding="ascii") as mesh_file:
        for line in mesh_file:
            fields = line.strip().split()
            if fields[:2] == ["element", "vertex"]:
                vertex_count = int(fields[2])
            elif fields[:2] == ["element", "face"]:
                face_count = int(fields[2])
            elif fields == ["end_header"]:
                break

        if vertex_count is None or face_count is None:
            raise ValueError("PLY must contain vertex and face elements")

        vertices = []
        for _ in range(vertex_count):
            values = mesh_file.readline().split()
            if len(values) < 3:
                raise ValueError("truncated PLY vertex data")
            vertices.extend(float(value) for value in values[:3])

        faces = []
        for _ in range(face_count):
            values = mesh_file.readline().split()
            if len(values) != 4 or values[0] != "3":
                raise ValueError("reference PLY must contain triangles only")
            faces.extend(int(value) for value in values[1:])

    return vertex_count, vertices, face_count, faces


def main():
    rospy.init_node("reference_mesh_publisher")
    mesh_file = rospy.get_param("~mesh_file")
    topic = rospy.get_param("~topic", "/reference_mesh")
    vertex_count, vertices, face_count, faces = load_ascii_triangle_ply(mesh_file)

    message = Mesh()
    message.trajectory_id = 1
    message.vertex_num = vertex_count
    message.vertex_matrix.data = vertices
    message.face_num = face_count
    message.face_matrix.data = faces

    publisher = rospy.Publisher(topic, Mesh, queue_size=1, latch=True)
    rospy.sleep(0.5)
    publisher.publish(message)
    rospy.logwarn(
        "Reference mesh published: file=%s vertices=%d faces=%d topic=%s",
        mesh_file,
        vertex_count,
        face_count,
        topic,
    )
    rospy.spin()


if __name__ == "__main__":
    main()
