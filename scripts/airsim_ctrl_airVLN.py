#!/usr/bin/env python3
# -*- coding: utf-8 -*-

import os
import sys
import time
import math


# ============================================================
# 强制避免导入 Colosseum 的 airsim PythonClient
# ============================================================

bad_keywords = [
    "Colosseum/PythonClient",
    "template/code/Colosseum/PythonClient",
]

new_sys_path = []
for p in sys.path:
    if any(k in p for k in bad_keywords):
        print(f"[WARN] remove from sys.path: {p}")
        continue
    new_sys_path.append(p)

sys.path = new_sys_path


import airsim
from pynput import keyboard


# =========================
# 参数区
# =========================

VEHICLE_NAME = ""          # 单机留空；多机时填 settings.json 里的车辆名

TAKEOFF_Z_NED = -3.0       # AirSim NED 坐标，z 负值表示上升，-3 表示 3 米高度
HORIZONTAL_SPEED = 3.0     # 水平速度 m/s
VERTICAL_SPEED = 3.0       # 上下速度 m/s
YAW_RATE = 45.0            # 偏航角速度 deg/s
CONTROL_HZ = 20            # 控制频率


# =========================
# 键盘状态
# =========================

pressed_keys = set()
running = True
landed = False


def check_official_airsim():
    """
    检查当前导入的 airsim 是不是原版 pip 包，而不是 Colosseum 版本
    """
    airsim_path = airsim.__file__
    print(f"[INFO] current airsim path: {airsim_path}")

    if "Colosseum" in airsim_path:
        print("[ERROR] 当前仍然导入了 Colosseum 版 airsim")
        print("[ERROR] 请用下面命令运行：")
        print("        env -u PYTHONPATH python airsim_ctrl_official.py")
        sys.exit(1)


def key_to_name(key):
    """
    普通按键：w/a/s/d/q/e/z/c/l
    特殊按键：Key.up / Key.down / Key.space
    """
    try:
        return key.char.lower()
    except AttributeError:
        return str(key)


def on_press(key):
    global running

    name = key_to_name(key)
    pressed_keys.add(name)

    if key == keyboard.Key.esc:
        running = False


def on_release(key):
    name = key_to_name(key)
    pressed_keys.discard(name)


def is_pressed(*names):
    return any(name in pressed_keys for name in names)


def get_yaw_from_pose(client):
    """
    原版 AirSim API 获取无人机 yaw
    """
    pose = client.simGetVehiclePose(vehicle_name=VEHICLE_NAME)

    pitch, roll, yaw = airsim.to_eularian_angles(pose.orientation)

    return yaw


def flu_body_velocity_to_ned_world(vx_flu, vy_flu, vz_flu, yaw):
    """
    FLU 机体系速度 -> AirSim NED 世界系速度

    FLU：
        x 前 Forward，正
        y 左 Left，正
        z 上 Up，正

    AirSim NED：
        x North / Forward，正
        y East  / Right，正
        z Down，正

    转换关系：
        forward = +x_flu
        right   = -y_flu
        down    = -z_flu
    """

    v_forward = vx_flu
    v_right = -vy_flu
    v_down = -vz_flu

    vx_ned = v_forward * math.cos(yaw) - v_right * math.sin(yaw)
    vy_ned = v_forward * math.sin(yaw) + v_right * math.cos(yaw)
    vz_ned = v_down

    return vx_ned, vy_ned, vz_ned


def print_help():
    print()
    print("========== 原版 AirSim 键盘控制脚本 ==========")
    print("内部控制坐标系：FLU")
    print("x 前 Forward：正")
    print("y 左 Left   ：正")
    print("z 上 Up     ：正")
    print("-------------------------------------------")
    print("W / ↑      ：前进，+x")
    print("S / ↓      ：后退，-x")
    print("A / ←      ：左移，+y")
    print("D / →      ：右移，-y")
    print("Q          ：上升，+z")
    print("E          ：下降，-z")
    print("Z          ：左转")
    print("C          ：右转")
    print("Space      ：悬停")
    print("L          ：降落并退出")
    print("Esc        ：悬停并退出")
    print("===========================================")
    print()


def main():
    global running, landed

    check_official_airsim()
    print_help()

    client = airsim.MultirotorClient()
    client.confirmConnection()

    print("[INFO] 已连接原版 AirSim")

    client.enableApiControl(True, vehicle_name=VEHICLE_NAME)
    client.armDisarm(True, vehicle_name=VEHICLE_NAME)

    print("[INFO] 起飞中...")
    client.takeoffAsync(vehicle_name=VEHICLE_NAME).join()

    print(f"[INFO] 上升到 {-TAKEOFF_Z_NED:.1f} 米高度...")
    client.moveToZAsync(
        TAKEOFF_Z_NED,
        velocity=3.0,
        vehicle_name=VEHICLE_NAME
    ).join()

    print("[INFO] 起飞完成，可以开始控制")

    listener = keyboard.Listener(
        on_press=on_press,
        on_release=on_release
    )
    listener.start()

    dt = 1.0 / CONTROL_HZ

    try:
        while running:
            # 降落并退出
            if is_pressed("l"):
                print("[INFO] 收到 L，开始降落...")
                client.hoverAsync(vehicle_name=VEHICLE_NAME).join()
                client.landAsync(vehicle_name=VEHICLE_NAME).join()
                landed = True
                running = False
                break

            # 空格悬停
            if is_pressed("Key.space"):
                client.hoverAsync(vehicle_name=VEHICLE_NAME)
                time.sleep(dt)
                continue

            # =========================
            # FLU 机体系速度
            # =========================
            vx_flu = 0.0
            vy_flu = 0.0
            vz_flu = 0.0
            yaw_rate = 0.0

            # 前后
            if is_pressed("w", "Key.up"):
                vx_flu += HORIZONTAL_SPEED
            if is_pressed("s", "Key.down"):
                vx_flu -= HORIZONTAL_SPEED

            # 左右，FLU 中左为正
            if is_pressed("a", "Key.left"):
                vy_flu += HORIZONTAL_SPEED
            if is_pressed("d", "Key.right"):
                vy_flu -= HORIZONTAL_SPEED

            # 上下，FLU 中上为正
            if is_pressed("q"):
                vz_flu += VERTICAL_SPEED
            if is_pressed("e"):
                vz_flu -= VERTICAL_SPEED

            # 偏航
            if is_pressed("z"):
                yaw_rate -= YAW_RATE
            if is_pressed("c"):
                yaw_rate += YAW_RATE

            # 获取当前 yaw
            yaw = get_yaw_from_pose(client)

            # FLU -> AirSim NED
            vx_ned, vy_ned, vz_ned = flu_body_velocity_to_ned_world(
                vx_flu,
                vy_flu,
                vz_flu,
                yaw
            )

            client.moveByVelocityAsync(
                vx_ned,
                vy_ned,
                vz_ned,
                duration=dt * 2,
                drivetrain=airsim.DrivetrainType.MaxDegreeOfFreedom,
                yaw_mode=airsim.YawMode(
                    is_rate=True,
                    yaw_or_rate=yaw_rate
                ),
                vehicle_name=VEHICLE_NAME
            )

            time.sleep(dt)

    except KeyboardInterrupt:
        print("\n[INFO] Ctrl+C 退出")

    finally:
        print("[INFO] 正在退出控制程序...")

        try:
            client.hoverAsync(vehicle_name=VEHICLE_NAME).join()

            if landed:
                client.armDisarm(False, vehicle_name=VEHICLE_NAME)
                client.enableApiControl(False, vehicle_name=VEHICLE_NAME)
                print("[INFO] 已降落、上锁、释放 API 控制")
            else:
                print("[INFO] 未降落，仅悬停")
                print("[INFO] 建议下次按 L 降落并退出")

        except Exception as e:
            print(f"[WARN] 退出清理失败: {e}")

        try:
            listener.stop()
        except Exception:
            pass

        print("[INFO] 程序结束")


if __name__ == "__main__":
    main()
