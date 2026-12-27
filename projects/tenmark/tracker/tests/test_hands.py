"""Tests for the MediaPipe-free hand types."""

import subprocess
import sys
import unittest
from pathlib import Path

from tenmark_tracker.hands import HAND_CONNECTIONS, LANDMARK_COUNT, hand_role

TRACKER_DIR = Path(__file__).resolve().parents[1]


class HandRoleTest(unittest.TestCase):
    def test_right_handed_owner_gestures_with_the_right_hand(self):
        self.assertEqual(hand_role("Right", gesture_hand="Right"), "gesture")
        self.assertEqual(hand_role("Left", gesture_hand="Right"), "other")

    def test_left_handed_option_swaps_the_roles(self):
        self.assertEqual(hand_role("Left", gesture_hand="Left"), "gesture")
        self.assertEqual(hand_role("Right", gesture_hand="Left"), "other")


class HandConnectionsTest(unittest.TestCase):
    def test_the_skeleton_joins_all_21_landmarks(self):
        reached = {0}
        changed = True
        while changed:
            changed = False
            for a, b in HAND_CONNECTIONS:
                if (a in reached) != (b in reached):
                    reached |= {a, b}
                    changed = True
        self.assertEqual(reached, set(range(LANDMARK_COUNT)))


class NoMediaPipeImportTest(unittest.TestCase):
    def test_recording_and_replay_modules_do_not_load_mediapipe(self):
        code = (
            "import sys\n"
            "import tenmark_tracker.hands, tenmark_tracker.session, tenmark_tracker.features\n"
            "import tenmark_tracker.motion, tenmark_tracker.raises, tenmark_tracker.overlay\n"
            "print('mediapipe' in sys.modules)\n"
        )
        result = subprocess.run(
            [sys.executable, "-c", code], cwd=TRACKER_DIR, capture_output=True, text=True
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.strip(), "False")


if __name__ == "__main__":
    unittest.main()
