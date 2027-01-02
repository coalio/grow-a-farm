"""Verify that removing an obstruction reruns the real comparator."""
import unittest
from unittest.mock import patch

from geometry import Line, Pose, box
from run import Suite, output_destination


class RecoveryTest(unittest.TestCase):
    def test_recovery_reexecutes_comparator_after_removal(self):
        suite = Suite({"solids": []})
        route = [Line(0j, 4+0j)]
        body = Pose(.5, .5, 1)
        obstruction = box("obstruction", 2+0j, .1, .1, 0, 1)
        with patch.object(suite.scene, "test", wraps=suite.scene.test) as comparator:
            clean = suite.phase(route, body, floor=False)
            repeated = suite.phase(route, body, floor=False)
            blocked = suite.phase(route, body, additions=(obstruction,), floor=False)
            recovered = suite.phase(route, body, floor=False, fresh=True)
        self.assertEqual(comparator.call_count, 3)
        self.assertEqual([row["status"] for row in (clean, repeated, blocked, recovered)],
                         ["clear", "clear", "blocked", "clear"])
        self.assertEqual([row["comparatorExecutions"] for row in (clean, repeated, blocked, recovered)],
                         [1, 0, 1, 1])

    def test_output_rejects_protected_inputs(self):
        for path in ("world/six-farm-graybox/placement.json", "dist/six-farm-graybox.rbxl",
                     "dist/grow-a-farm.rbxl", "dist/place-audit.json"):
            with self.subTest(path=path):
                with self.assertRaises(ValueError):
                    output_destination(path)


if __name__ == "__main__":
    unittest.main()
