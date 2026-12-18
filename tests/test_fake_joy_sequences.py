#!/usr/bin/env python3
import sys
import types
import unittest
from pathlib import Path


ROOT_DIR = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT_DIR / "scripts"))


class _FakeRospy(types.SimpleNamespace):
    def __init__(self):
        super().__init__(
            init_node=lambda *args, **kwargs: None,
            Publisher=lambda *args, **kwargs: _FakePublisher(),
            sleep=lambda *args, **kwargs: None,
            loginfo=lambda *args, **kwargs: None,
            Time=types.SimpleNamespace(now=lambda: 0),
            Rate=lambda *args, **kwargs: _FakeRate(),
            is_shutdown=lambda: False,
        )


class _FakePublisher:
    def publish(self, msg):
        pass


class _FakeRate:
    def sleep(self):
        pass


class _FakeJoy:
    def __init__(self):
        self.header = types.SimpleNamespace(stamp=None)
        self.axes = []
        self.buttons = []


sys.modules.setdefault("rospy", _FakeRospy())
sys.modules.setdefault("sensor_msgs", types.ModuleType("sensor_msgs"))
sensor_msgs_msg = types.ModuleType("sensor_msgs.msg")
sensor_msgs_msg.Joy = _FakeJoy
sys.modules.setdefault("sensor_msgs.msg", sensor_msgs_msg)

import fake_joy


class FakeJoySequenceTest(unittest.TestCase):
    def test_before_ui_does_not_start_manual_joy_control(self):
        args = fake_joy.build_arg_parser().parse_args(["interactive"])
        joy = fake_joy.FakeJoyKeyboard(args)
        sent_buttons = []

        def record_button(index, name, duration=None):
            sent_buttons.append(name)

        joy.unlock = lambda: sent_buttons.append("unlock")
        joy.press_button = record_button

        joy.before_ui()

        self.assertEqual(sent_buttons, ["LB", "Y"])

    def test_after_ui_sends_only_planner_activation_buttons(self):
        args = fake_joy.build_arg_parser().parse_args(["interactive"])
        joy = fake_joy.FakeJoyKeyboard(args)
        sent_buttons = []

        def record_button(index, name, duration=None):
            sent_buttons.append(name)

        joy.unlock = lambda: sent_buttons.append("unlock")
        joy.press_button = record_button

        joy.after_ui()

        self.assertEqual(sent_buttons, ["X", "RB"])


if __name__ == "__main__":
    unittest.main()
