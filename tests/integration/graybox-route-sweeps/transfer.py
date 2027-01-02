"""Model the S service transfer from the serialized marks and stock paths."""
from dataclasses import dataclass
import math

from geometry import EPS, Line, Turn, coord, dot, extent
from routes import BODIES, close, join_pivots, mark, split_line, turn_between, xz

MIN_RAIL_MARGIN = 0.50
STOCK = BODIES["loadedStock"]


@dataclass(frozen=True)
class Transfer:
    inward: complex
    branch: Line
    arrive: list[Line | Turn]
    hold: Turn
    withdraw: list[Line | Turn]
    apron: tuple
    turning_square: tuple


def local_limits(plot, polygon):
    relative = [point - plot.origin for point in polygon]
    return (*extent(relative, xz(plot.actual["right"])), *extent(relative, xz(plot.actual["inward"])))


def rectangle(plot, label):
    part, = plot.marks[label]
    center = xz(part["position"])
    heading = xz(part["look"])
    inward = xz(plot.actual["inward"])
    right = xz(plot.actual["right"])
    close(heading, inward, label + " orientation")
    dr, di = part["size"][0] / 2, part["size"][2] / 2
    limits = local_limits(plot, [center + where * right * dr + depth * heading * di
                                for where in (-1, 1) for depth in (-1, 1)])
    for actual, expected in zip(limits, plot.template["rectangles"][label]):
        close(actual, expected, label + " bounds")
    return limits


def transfer_route(plot, workers):
    contact = plot.contact("WH", "Stock1")
    close(mark(plot.marks, "SeedStockStop"), contact, "S mark at the wheat transfer face")
    close(contact, plot.at(-39.5, 126), "S contact")
    branch, stem = workers[11]
    close(stem.end, contact, "S stem end")
    close(branch.end, stem.start, "S junction seam")
    close(stem.start, plot.at(-39.5, 113), "S reserved junction")
    close(branch.start, plot.at(-111, 113), "S branch at the left spine")

    inward = xz(plot.actual["inward"])
    heading = stem.at(0)[1]
    close(heading, inward, "S final straight faces inward")
    _, depth = extent(STOCK.polygon(0j, heading), inward)
    pivot = contact - heading * (depth / dot(heading, inward))
    close(pivot, plot.at(-39.5, 124), "S body pivot")
    close(pivot - heading * STOCK.half_length, plot.at(-39.5, 122), "S rear face")
    front = pivot + heading * STOCK.half_length
    close(front, contact, "S leading face reaches the contact")

    # Include the actual dock-side legal connection through the left spine.
    connections = [split_line(line, [branch.start]) for line in workers[5]]
    (spine, _), = [pieces for pieces in connections if len(pieces) == 2]
    close(spine.end, branch.start, "left spine connection")
    approach = Line(spine.start, branch.start)
    traverse = Line(branch.start, stem.start)
    final = Line(stem.start, pivot, heading)
    hold = Turn(pivot, pivot, heading, 0)
    # Traverse the same stem backward while the load faces the transfer face.
    # The real heading is passed to join_pivots for the swept junction turn.
    backward = Line(pivot, stem.start, heading)
    return Transfer(inward, traverse, join_pivots([approach, traverse, final]), hold,
                    join_pivots([backward, traverse.reverse(), approach.reverse()]),
                    rectangle(plot, "apron-w-seed"), rectangle(plot, "worker-pass-5"))


def edge_margins(outer, inner):
    return [inner[0] - outer[0], outer[1] - inner[1], inner[2] - outer[2], outer[3] - inner[3]]


def motion_record(motion):
    start, heading = motion.at(0)
    end, final_heading = motion.at(1)
    row = {"startXZ": coord(start), "endXZ": coord(end),
           "startHeadingXZ": coord(heading), "endHeadingXZ": coord(final_heading)}
    if isinstance(motion, Turn):
        row.update(pivotXZ=coord(motion.center), degrees=math.degrees(motion.angle))
    return row


def rail_name(plot):
    return "Workspace.SixFarmGraybox.Plots." + plot.actual["name"] + ".Fences.FieldRail-4"


def transfer_evidence(suite, plot, transfer):
    center, heading = transfer.hold.at(0)
    body = STOCK.polygon(center, heading)
    dimensions = local_limits(plot, body)
    front = center + heading * STOCK.half_length
    rear = center - heading * STOCK.half_length
    junction = transfer.withdraw[0].end
    junction_r, _, junction_i, _ = local_limits(plot, [junction])
    corner_radius = math.hypot(STOCK.half_length, STOCK.half_width)
    swept_square = (junction_r - corner_radius, junction_r + corner_radius,
                    junction_i - corner_radius, junction_i + corner_radius)
    apron_margins = edge_margins(transfer.apron, dimensions)
    turn_margins = edge_margins(transfer.turning_square, swept_square)
    assert min(apron_margins) >= -EPS and min(turn_margins) >= 0, (apron_margins, turn_margins)

    _, body_depth = extent(body, transfer.inward)
    origin_i = dot(plot.origin, transfer.inward)
    rails = []
    for rail in suite.scene.solids:
        if rail.name == rail_name(plot):
            section = rail.section(EPS, STOCK.height)
            near, _ = extent(section, transfer.inward)
            rails.append({"name": rail.name, "y": [rail.ymin, rail.ymax],
                          "nearLocalI": near - origin_i, "margin": near - body_depth})
    assert len(rails) == 2, rails
    rails.sort(key=lambda row: row["y"])
    margin = min(row["margin"] for row in rails)
    return {
        "contactXYZ": plot.actual["sites"]["WH"]["Stock1"],
        "markXYZ": plot.marks["SeedStockStop"][0]["position"],
        "pivotXZ": coord(center), "frontXZ": coord(front), "rearXZ": coord(rear),
        "footY": 0, "topY": STOCK.height, "headingXZ": coord(heading),
        "bodyLocalBoundsRI": dimensions, "bodyCornersXZ": [coord(point) for point in body],
        "apronLocalBoundsRI": transfer.apron, "apronEdgeMargins": apron_margins,
        "junctionLocalBoundsRI": transfer.turning_square, "junctionTurnEdgeMargins": turn_margins,
        "junctionXZ": coord(junction),
        "occupancy": "One loaded proxy reserves the approach, apron and junction through the return.",
        "nearRailMargin": margin, "requiredNearRailMargin": MIN_RAIL_MARGIN, "nearRailParts": rails,
        "fenceParts": plot.actual["fences"],
        "arrivalMotions": [motion_record(motion) for motion in transfer.arrive],
        "holdMotion": motion_record(transfer.hold),
        "withdrawalMotions": [motion_record(motion) for motion in transfer.withdraw],
    }


def unsafe_transfer_turn(transfer):
    center, heading = transfer.hold.at(0)
    turn, = turn_between(heading, 1j * heading, center)
    return turn
