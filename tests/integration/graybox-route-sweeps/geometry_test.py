"""Focused narrow-obstacle, rotation and floor-seam regression controls."""
import unittest

from geometry import Disk, Line, Pose, Sweep, Turn, box, ceiling


class GeometryTest(unittest.TestCase):
    def test_interval_hits_thin_obstacle_between_clear_poses(self):
        obstacle = box("thin off-axis", 1.008+0.9j, 0.002, 0.1, 0, 4)
        route = Line(0j, 4+0j)
        body = Disk(1, 3)
        sweep = Sweep([obstacle])
        for end in (route.start, route.end):
            self.assertIsNone(sweep.collision(Line(end, end + 0.001), body, 0, 0))
        hit = sweep.collision(route, body, 0, 0)
        self.assertEqual(hit["source"], "thin off-axis")
        self.assertLess(hit["signedMargin"], -0.01)

    def test_rotation_hits_without_translation(self):
        turn = Turn(0j, 0j, 1+0j, 1.5707963267948966)
        blocker = box("corner", 1.36+1.36j, 0.04, 0.04, 0, 4)
        body = Pose(0.4, 2, 3)
        self.assertIsNotNone(Sweep([blocker]).collision(turn, body, 0, 0))

    def test_floor_intervals_find_gap_and_accept_seam(self):
        route = Line(-1+0j, 1+0j)
        body = Pose(0.1, 0.1, 1)
        left = box("left", -1+0j, 1, 1, -1, 0)
        right = box("right", 1+0j, 1, 1, -1, 0)
        gap = box("gap-right", 1.02+0j, 1, 1, -1, 0)
        self.assertIsNone(Sweep([left, right]).unsupported(route, body, 0))
        self.assertIsNotNone(Sweep([left, gap]).unsupported(route, body, 0))

    def test_wedge_projection_uses_slope(self):
        wedge = ceiling("slope", [(x, y, z) for x in (-1, 1)
                                   for y, z in ((-1, -1), (-1, 1), (1, 1))])
        self.assertAlmostEqual(min(p.imag for p in wedge.section(0, 1)), 0)


if __name__ == "__main__":
    unittest.main()
