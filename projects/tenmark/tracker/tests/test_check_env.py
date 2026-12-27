"""Tests for the stage 0 environment check."""

import time
import unittest

import numpy as np

import check_env


class CheckCameraTest(unittest.TestCase):
    def test_reports_failure_for_a_camera_index_that_does_not_exist(self):
        ok = check_env.check_camera(
            index=9, backend="dshow", seconds=1, width=None, height=None, show=False
        )
        self.assertFalse(ok)



class _CameraThatStops:
    """Delivers one frame, then fails every read, like a camera unplugged mid-run."""

    def __init__(self, *args):
        self.failed_reads = 0

    def isOpened(self):
        return True

    def set(self, *args):
        return True

    def get(self, *args):
        return 0.0

    def getBackendName(self):
        return "FAKE"

    def release(self):
        pass

    def read(self):
        if self.failed_reads == 0 and not hasattr(self, "sent"):
            self.sent = True
            return True, np.zeros((4, 4, 3), dtype=np.uint8)
        self.failed_reads += 1
        if self.failed_reads > 2000:
            raise RuntimeError("check_camera kept reading past its time limit")
        time.sleep(0.001)
        return False, None


class CheckCameraTimeLimitTest(unittest.TestCase):
    def test_stops_at_the_time_limit_when_reads_fail_after_the_first_frame(self):
        ok = check_env.check_camera(
            index=0, backend="dshow", seconds=0.2, width=None, height=None,
            show=False, open_capture=_CameraThatStops,
        )
        self.assertFalse(ok)


if __name__ == "__main__":
    unittest.main()
