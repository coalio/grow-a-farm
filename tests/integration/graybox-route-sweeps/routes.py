"""Marked paths, directed survey loops and offline reservation scenarios."""
from dataclasses import dataclass
import math
import re

from geometry import Disk, Line, Pose, Turn, box, cross, dot, rotation, unit

MARK_EPS = 0.003
BODIES = {
    "avatar": Disk(1.5, 8), "shopper": Disk(1.5, 8), "loadedStock": Pose(2, 2, 8),
    "car": Pose(2, 2.75, 6), "truck": Pose(2.25, 3.25, 8),
}


def xz(vec):
    return complex(vec[0], vec[2])


def close(a, b, context):
    assert abs(a - b) <= MARK_EPS, f"{context}: expected {b}, got {a}"


def mark(map_, key):
    batch = map_[key]
    assert len(batch) == 1, (key, len(batch))
    return xz(batch[0]["position"])


def lines(points):
    return [Line(a, b) for a, b in zip(points, points[1:]) if abs(b - a) > MARK_EPS]


def reversed_route(route):
    return [step.reverse() for step in reversed(route)]


def verify_stripe(part, a, b, width):
    close(xz(part["position"]), (a + b) / 2, "stripe center")
    close(xz(part["look"]), unit(b - a), "stripe heading")
    close(part["size"][0], width, "stripe width")
    close(part["size"][2], abs(b - a), "stripe length")
    center = xz(part["position"])
    ahead = unit(xz(part["look"])) * part["size"][2] / 2
    return Line(center - ahead, center + ahead)


def arrow_heading(pair):
    assert len(pair) == 2
    return unit(sum(xz(part["look"]) for part in pair))


def survey_loop(spec):
    # Placement uses only short circular SVG arcs; traverse commands as written.
    tokens = iter(re.findall(r"[MLAZ]|-?[\d.]+", spec["path"]))
    assert next(tokens) == "M"
    point = start = complex(float(next(tokens)), float(next(tokens)))
    motions = []
    for op in tokens:
        if op == "Z":
            close(point, start, "loop seam")
            assert next(tokens, None) is None
            return motions
        if op == "L":
            motion = Line(point, complex(float(next(tokens)), float(next(tokens))))
        else:
            assert op == "A", op
            r, ry, angle, large, direction = (float(next(tokens)) for _ in range(5))
            assert r == ry and angle == large == 0 and direction in (0, 1)
            finish = complex(float(next(tokens)), float(next(tokens)))
            chord = finish - point
            sign = 1 if direction else -1
            center = (point + finish) / 2 + sign * 1j * unit(chord) * math.sqrt(r*r - abs(chord)**2/4)
            radial = point - center
            turn = math.atan2(cross(radial, finish - center), dot(radial, finish - center))
            motion = Turn(center, point, sign * 1j * unit(radial), turn)
        motions.append(motion)
        point = motion.end
    raise AssertionError("unclosed placement loop")


def turn_between(a, b, point):
    angle = math.atan2(cross(a, b), dot(a, b))
    return [Turn(point, point, a, angle)] if abs(angle) > 1e-5 else []


def join_pivots(steps, closed=False):
    result = []
    for i, motion in enumerate(steps):
        result.append(motion)
        if i + 1 < len(steps) or closed:
            following = steps[(i + 1) % len(steps)]
            close(motion.end, following.start, "route seam")
            result.extend(turn_between(motion.at(1)[1], following.at(0)[1], following.start))
    return result


def split_line(line, points):
    heading = unit(line.end - line.start)
    positions = [0, abs(line.end - line.start)]
    for point in points:
        advance = dot(heading, point - line.start)
        if MARK_EPS < advance < positions[1] - MARK_EPS and abs(cross(heading, point - line.start)) < MARK_EPS:
            positions.append(advance)
    return lines([line.start + p * heading for p in sorted(set(positions))])


def nearest_pose(motion, point):
    if isinstance(motion, Line):
        along = dot(point - motion.start, motion.at(0)[1])
        fraction = along / abs(motion.end - motion.start)
    else:
        radial = motion.start - motion.center
        target = point - motion.center
        fraction = math.atan2(cross(radial, target), dot(radial, target)) / motion.angle
        if fraction < 0 and abs(point - motion.end) < abs(point - motion.start):
            fraction = 1
    return motion.at(max(0, min(1, fraction)))


def lane_slice(loop, start, end):
    """Find the short directed tangent segment between two marked contacts."""
    for step in loop:
        if isinstance(step, Line):
            ahead = step.at(0)[1]
            if (dot(end - start, ahead) > 0
                    and all(abs(cross(ahead, p - step.start)) < MARK_EPS and
                            -MARK_EPS <= dot(ahead, p - step.start) <= abs(step.end - step.start) + MARK_EPS
                            for p in (start, end))):
                return Line(start, end)
    raise AssertionError(f"not on one directed through tangent: {start}, {end}")


@dataclass(frozen=True)
class Plot:
    actual: dict
    expected: dict
    template: dict

    def __post_init__(self):
        sign = self.expected["sign"]
        assert self.actual["id"] == self.expected["id"]
        assert self.actual["name"] == f"{self.actual['id']} {self.expected['name']}"
        close(self.origin, complex(*self.expected["gate"]), "plot origin")
        close(xz(self.actual["right"]), sign * 1j, "plot right")
        close(xz(self.actual["inward"]), sign + 0j, "plot inward")
        close(self.actual["up"][1], 1, "plot up")

    @property
    def origin(self):
        return xz(self.actual["pivot"])

    @property
    def marks(self):
        return self.actual["marks"]

    def at(self, r, i):
        return self.origin + r * xz(self.actual["right"]) + i * xz(self.actual["inward"])

    def marked_paths(self, group):
        band = self.template["bands"][group]
        marks = self.actual["paths"][group]
        paths = []
        for i, knots in enumerate(band["paths"], 1):
            if group == "players" and i == 1:
                near = verify_stripe(marks["Crossing-near-1"], self.at(0, -47), self.at(0, -33), band["width"])
                far = verify_stripe(marks["Gate-1"], self.at(0, -24), self.at(0, 41), band["width"])
                zebras = [mark(self.marks, f"Zebra-{j}") for j in range(1, 5)]
                center = sum(zebras) / 4
                close(center, self.at(0, -28.5), "gate crossing")
                assert near.end != far.start
                paths.append([near, Line(near.end, center), Line(center, far.start), far])
            else:
                knots = [self.at(*at) for at in knots]
                paths.append([verify_stripe(marks[f"{i}-{j}"], a, b, band["width"])
                              for j, (a, b) in enumerate(zip(knots, knots[1:]), 1)])
        return paths

    def contact(self, code, port, core=False):
        key = port + ("Core" if core else "")
        return xz(self.actual["sites"][code][key])


def tangent_bay(plot, key):
    name, radius = ("parking", 4) if key == "P" else ("loading", 5)
    spec = plot.template["bands"][name]
    nodes = [plot.at(*at) for at in spec["paths"][0]]
    straight = unit(nodes[2] - nodes[1])
    trim = radius * math.tan(math.pi / 8)
    fillets = []
    guide = []
    for i, vertex in enumerate(nodes):
        entering = unit(vertex - nodes[i - 1]) if i else straight
        leaving = unit(nodes[i + 1] - vertex) if i < len(nodes) - 1 else straight
        side = math.copysign(1, cross(entering, leaving))
        start = vertex - entering * trim
        turn = Turn(start + side * 1j * entering * radius, start, entering, side * math.pi / 4)
        close(turn.end, vertex + leaving * trim, "bay tangent exit")
        fillets.append(turn)
        guide.extend(Line(turn.at(j / 4)[0], turn.at((j + 1) / 4)[0]) for j in range(4))
    actual = plot.marks[key + "-Guide"]
    assert len(actual) == len(guide)
    unmatched = list(actual)
    for expected in guide:
        center = (expected.start + expected.end) / 2
        nearest = min(unmatched, key=lambda p: abs(xz(p["position"]) - center))
        verify_stripe(nearest, expected.start, expected.end, .22)
        unmatched.remove(nearest)
    for suffix, heading in (("Entry", fillets[0].at(1)[1]), ("Straight", straight),
                            ("Exit", fillets[3].at(0)[1])):
        close(arrow_heading([plot.marks[f"{key}-{suffix}Direction-{n}"][0] for n in (1, 2)]),
              heading, f"{key} {suffix} chevron")
    plus, minus = (mark(plot.marks, key + suffix) for suffix in ("-Transfer", "-Hold"))
    assert abs(cross(straight, plus - nodes[1])) < MARK_EPS
    assert abs(cross(straight, minus - nodes[1])) < MARK_EPS
    assert 0 < dot(straight, plus - fillets[1].end) < dot(straight, minus - fillets[1].end)
    assert dot(straight, fillets[2].start - minus) > 10
    route = {
        "approach": [fillets[0], Line(fillets[0].end, fillets[1].start), fillets[1], Line(fillets[1].end, plus)],
        "plusToMinus": [Line(plus, minus)],
        "exit": [Line(minus, fillets[2].start), fillets[2], Line(fillets[2].end, fillets[3].start), fillets[3]],
    }
    edges = {}
    # P/L edges are evaluated on the two approach and exit diagonals at
    # exactly half the nominal band width, including their full end stations.
    for phase, (a, b) in (("approach", (nodes[0], nodes[1])), ("exit", (nodes[2], nodes[3]))):
        normal = 1j * unit(b - a)
        for side in (-1, 1):
            offset = side * normal * spec["width"] / 2
            edges[f"{phase}:{side:+}"] = [Line(a + offset, b + offset)]
    for phase, pair in (("approach", nodes[:2]), ("exit", nodes[2:])):
        edges[f"{phase}:round"] = [
            Turn(center, center + rotation(j * math.pi / 2) * spec["width"] / 2,
                 1j * rotation(j * math.pi / 2), math.pi / 2)
            for center in pair for j in range(4)
        ]
    return route, edges, plus, minus, straight, fillets[-1]


def connects(edges, start):
    graph = {}
    for a, b in edges:
        graph.setdefault(a, []).append(b)
        graph.setdefault(b, [])
    todo = [start]
    seen = {start}
    while todo:
        for neighbor in graph[todo.pop()]:
            if neighbor not in seen:
                seen.add(neighbor)
                todo.append(neighbor)
    return seen


def point_key(point):
    # Measured marker transforms have float32 noise. Survey joins are on the
    # half/quarter grid, but keys do not snap geometry used in the comparator.
    return round(point.real * 16), round(point.imag * 16)


def route_graph(paths, anchors=(), reversible=True):
    segments = [line for path in paths for line in path]
    nodes = [v for line in segments for v in (line.start, line.end)] + list(anchors)
    for i, line in enumerate(segments):
        along = line.end - line.start
        for across in segments[i + 1:]:
            other = across.end - across.start
            determinant = cross(along, other)
            if abs(determinant) < MARK_EPS:
                continue  # Collinear overlaps are split at their endpoints.
            delta = across.start - line.start
            t = cross(delta, other) / determinant
            u = cross(delta, along) / determinant
            if 0 < t < 1 and 0 < u < 1:
                nodes.append(line.start + along * t)
    edges = []
    for line in segments:
        for part in split_line(line, nodes):
            edge = point_key(part.start), point_key(part.end)
            edges.append(edge)
            if reversible:
                edges.append(edge[::-1])
    return edges


def park_scenario(plus, minus, straight, body, exit_route):
    # Separate replay of each occupancy state. The mark pair is successive
    # poses of one probe, never two occupied spaces.
    ground = -.25

    def occupying(label, position, heading, width, length):
        return box(label, position, length, width, ground, ground + body.height, heading)

    full = occupying("synthetic occupied + mark", plus, straight, body.half_width, body.half_length)
    entry = exit_route[0]
    assert entry.start == minus
    diagonal = next(step for step in exit_route if isinstance(step, Line)
                    and abs(cross(straight, step.at(0)[1])) > .5)
    selector = diagonal.at(.5)
    obstruction = occupying("synthetic merge denial", *selector, .25, .125)
    return full, obstruction
