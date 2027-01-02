"""Check the S transfer correction against the accepted serialized scene."""
import json
import math
import unittest

from geometry import Turn, coord, dot
from routes import Plot
from run import PLACEMENT, Suite, load, source, stock_transfer, unsafe_turn
from transfer import rail_name, transfer_route


class TransferTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.plan = json.loads(source("world/six-farm-graybox/placement.json", PLACEMENT))
        cls.data = load("dist/six-farm-graybox.rbxl")

    def test_s_route_clears_in_both_directions_on_each_plot(self):
        suite = Suite(self.data)
        for actual, expected in zip(self.data["plots"], self.plan["plots"]):
            plot = Plot(actual, expected, self.plan["template"])
            with self.subTest(plot=actual["name"]):
                rows, evidence = stock_transfer(suite, plot, plot.marked_paths("workers"))
                for label in ("workers:12:outward", "workers:12:return", "S:hold",
                              "S:finalApproach", "S:straightReverse"):
                    row = rows[label]
                    self.assertEqual(row["status"], "clear", row)
                for label in ("S:hold", "S:finalApproach", "S:straightReverse"):
                    self.assertGreaterEqual(rows[label]["signedMargin"], .50)
                    self.assertEqual(rows[label]["comparatorExecutions"], rows[label]["motions"])
                self.assertGreaterEqual(evidence["nearRailMargin"], .50)
                self.assertEqual(evidence["frontXZ"], coord(plot.contact("WH", "Stock1")))
                self.assertEqual(evidence["bodyLocalBoundsRI"], (-41.5, -37.5, 122, 126))
                self.assertEqual(rows["S:occupiedJunction"]["status"], "blocked")
                self.assertEqual(rows["S:occupiedJunction"]["source"], "synthetic occupied S junction")

    def test_load_faces_s_until_the_reserved_junction(self):
        for actual, expected in zip(self.data["plots"], self.plan["plots"]):
            plot = Plot(actual, expected, self.plan["template"])
            with self.subTest(plot=actual["name"]):
                transfer = transfer_route(plot, plot.marked_paths("workers"))
                pivot, heading = transfer.hold.at(0)
                junction = plot.at(-39.5, 113)
                self.assertEqual(transfer.arrive[-1].at(0), (junction, heading))
                self.assertEqual(transfer.withdraw[0].at(0), (pivot, heading))
                self.assertEqual(transfer.withdraw[0].at(1), (junction, heading))
                self.assertLess(dot(junction - pivot, heading), 0)
                for turn in (transfer.arrive[-2], transfer.withdraw[1]):
                    self.assertIsInstance(turn, Turn)
                    self.assertEqual(turn.center, junction)
                    self.assertAlmostEqual(abs(turn.angle), math.pi / 2)
                self.assertEqual(transfer.arrive[0].start, plot.at(-111, 179))
                self.assertEqual(transfer.withdraw[-1].end, transfer.arrive[0].start)
                path = [*transfer.arrive, transfer.hold, *transfer.withdraw]
                for a, b in zip(path, path[1:]):
                    self.assertAlmostEqual(abs(a.at(1)[0] - b.at(0)[0]), 0)
                    self.assertAlmostEqual(abs(a.at(1)[1] - b.at(0)[1]), 0)

    def test_unsafe_handoff_rotation_hits_between_two_clear_endpoints(self):
        report, failed = unsafe_turn(Suite(self.data), self.data, self.plan, {})
        self.assertTrue(failed)
        self.assertEqual(report["diagnosticFailures"], 6)
        for actual, expected in zip(self.data["plots"], self.plan["plots"]):
            plot = Plot(actual, expected, self.plan["template"])
            row = report["plots"][actual["name"]]
            with self.subTest(plot=actual["name"]):
                self.assertEqual([end["status"] for end in row["endpoints"]], ["clear", "clear"])
                self.assertEqual(row["swept"]["source"], rail_name(plot))
                self.assertLess(row["swept"]["signedMargin"], -.10)


if __name__ == "__main__":
    unittest.main()
