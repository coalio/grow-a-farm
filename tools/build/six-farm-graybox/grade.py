"""Bake the survey's planar surface partitions to native primitive footprints."""
import cmath
from dataclasses import dataclass
import json
import math
from pathlib import Path
import re

SOURCE = Path("world/six-farm-graybox/placement.json")
OUTPUT = Path("dist/six-farm-graybox-input")
EPS = 1e-7
ARC_ERROR = 0.08
CHUNK = 125


def points(coords):
    return [complex(x, z) for x, z in coords]


def rectangle(x0, x1, z0, z1):
    return [complex(x0, z0), complex(x1, z0), complex(x1, z1), complex(x0, z1)]


def circle(center, radius):
    n = math.ceil(math.pi / math.acos(1 - ARC_ERROR / radius))
    # Include the four extrema for axis-aligned contacts.
    n = math.ceil(n / 4) * 4
    return [center + cmath.rect(radius, math.tau * k / n) for k in range(n)]


def tangent_join(center, radius):
    # Tangencies on axes and diagonals meet the offset straight edges.
    half_step = math.acos(radius / (radius + ARC_ERROR))
    count = 8 * math.ceil(math.pi / (8 * half_step))
    vertex_radius = radius / math.cos(math.pi / count)
    return [center + cmath.rect(vertex_radius, math.tau * (j + .5) / count) for j in range(count)]


def arc(a, b, radius, sweep):
    chord = b - a
    center = (a + b) / 2 + sweep * 1j * chord / abs(chord) * math.sqrt(radius**2 - abs(chord)**2 / 4)
    angle = cmath.phase((b - center) / (a - center))
    return center, angle


def contour(path, shift):
    """Offset the tangent M/L/A/Z survey. Positive shift is left in X/Z."""
    tokens = iter(re.findall(r"[MLAZ]|-?[\d.]+", path))
    assert next(tokens) == "M", "expected initial survey point"
    start = complex(float(next(tokens)), float(next(tokens)))
    a = start
    result = []
    for operation in tokens:
        if operation == "Z":
            assert abs(a - start) < EPS, "open survey cycle"
            break
        if operation == "L":
            b = complex(float(next(tokens)), float(next(tokens)))
            normal = 1j * (b - a) / abs(b - a)
            result.extend([a + shift * normal, b + shift * normal])
        else:
            assert operation == "A", operation
            radius, other, rotation, large, flag = [float(next(tokens)) for _ in range(5)]
            assert radius == other and rotation == large == 0
            b = complex(float(next(tokens)), float(next(tokens)))
            sweep = 1 if flag else -1
            center, angle = arc(a, b, radius, sweep)
            radial = (a - center) / radius
            offset_radius = radius - sweep * shift
            steps = math.ceil(abs(angle) / (2 * math.acos(offset_radius / (offset_radius + ARC_ERROR))))
            step = angle / steps
            result.append(center + radial * offset_radius)
            if shift * sweep < 0:
                # Use tangent intersections on the outside, inscribed points
                # on the inside. The faceted band contains the surveyed band.
                for j in range(steps):
                    result.append(center + radial * cmath.rect(offset_radius / math.cos(step / 2), step * (j + .5)))
            else:
                for j in range(1, steps):
                    result.append(center + radial * cmath.rect(offset_radius, step * j))
            result.append(center + (b - center) * offset_radius / radius)
        a = b
    return result


@dataclass(frozen=True)
class Edge:
    polygon: int
    lo: float
    hi: float
    slope: float
    offset: float

    def x(self, z):
        return self.slope * z + self.offset

    @property
    def line(self):
        return self.slope, self.offset


class Ground:
    def __init__(self):
        self.edges = []
        self.layers = []
        self.zs = set()
        for x in range(-375, 500, CHUNK):
            self.edges.append(Edge(-1, -612, 612, 0, x))
        self.zs.update(range(-500, 612, CHUNK))

    def add(self, layer, outlines):
        """Contours within one polygon use even-odd fill. Layers use priority."""
        polygon = len(self.layers)
        self.layers.append(layer)
        for outline in outlines:
            for a, b in zip(outline, outline[1:] + outline[:1]):
                lo, hi = sorted((a.imag, b.imag))
                self.zs.update((round(lo, 7), round(hi, 7)))
                if hi - lo > EPS:
                    slope = (b.real - a.real) / (b.imag - a.imag)
                    self.edges.append(Edge(polygon, lo, hi, round(slope, 9), round(a.real - slope * a.imag, 8)))

    def patch(self, layer, vertices):
        self.add(layer, [vertices])

    def stroke(self, path, width, layer, round_ends=False):
        half = width / 2
        for a, b in zip(path, path[1:]):
            normal = 1j * (b - a) / abs(b - a) * half
            self.patch(layer, [a + normal, a - normal, b - normal, b + normal])
        for at in path if round_ends else path[1:-1]:
            self.patch(layer, tangent_join(at, half))

    def add_crossings(self, plots):
        # Every table includes the two 0.5-stud flush curb breaks.
        def crossing(at, across, width, road_type):
            along_z = across == 1
            def patch(start, end, half, h, gradient=0):
                outline = [
                    at + across * a + across * 1j * b
                    for a, b in [(half, start), (-half, start), (-half, end), (half, end)]
                ]
                dx, dz = (0, gradient) if along_z else (-gradient, 0)
                self.patch((90, road_type, h - dx * at.real - dz * at.imag, dx, dz), outline)
            patch(-3.5, 3.5, width / 2 + .5, 0)
            patch(-6.5, -3.5, width / 2, 3.5 / 12, 1 / 12)
            patch(3.5, 6.5, width / 2, 3.5 / 12, -1 / 12)

        for plot in plots:
            s = plot["sign"]
            crossing(complex(*plot["gate"]) - s * 28.5, 1, 9, "Crossing-C")
        for n in (-1, 1):
            crossing(complex(0, n * 504), 1j, 9, "Crossing-C")
            crossing(complex(0, n * 544), 1j, 10, "Crossing-T")

    def scan(self):
        """Sweep slabs between vertices and edge intersections, merging equal spans."""
        edges = sorted(self.edges, key=lambda edge: edge.lo)
        active = []
        zs = set(self.zs)
        for edge in edges:
            active = [old for old in active if old.hi > edge.lo + EPS]
            for old in active:
                if abs(edge.slope - old.slope) < EPS:
                    continue
                z = (old.offset - edge.offset) / (edge.slope - old.slope)
                if edge.lo + EPS < z < min(edge.hi, old.hi) - EPS:
                    zs.add(round(z, 7))
            active.append(edge)

        ordered = sorted(zs)
        active = []
        pending = {}
        cursor = 0
        for lo, hi in zip(ordered, ordered[1:]):
            if hi - lo < EPS:
                continue
            mid = (lo + hi) / 2
            active = [edge for edge in active if edge.hi > mid]
            while cursor < len(edges) and edges[cursor].lo < mid:
                edge = edges[cursor]
                if edge.hi > mid:
                    active.append(edge)
                cursor += 1
            cuts = sorted(active, key=lambda e: (round(e.x(mid), 7), e.polygon))
            inside = set()
            spans = {}
            for edge, following in zip(cuts, cuts[1:]):
                if edge.polygon >= 0:
                    inside.symmetric_difference_update((edge.polygon,))
                if not inside or following.x(mid) - edge.x(mid) < EPS:
                    continue
                layer = max((self.layers[i] for i in inside))
                if spans:
                    previous = next(reversed(spans))
                    # Remove polygon edges internal to the selected surface.
                    if previous[0] == layer and previous[2] == edge.line and edge.polygon >= 0:
                        del spans[previous]
                        spans[(layer, previous[1], following.line)] = None
                        continue
                spans[layer, edge.line, following.line] = None

            # Split large collision surfaces into spatial chunks even on long tangents.
            if round(lo, 7) in range(-500, 612, CHUNK):
                for span, bottom in pending.items():
                    yield self.cell(span, bottom, lo)
                pending.clear()
            for span, bottom in pending.items():
                if span not in spans:
                    yield self.cell(span, bottom, lo)
            pending = {span: pending.get(span, lo) for span in spans}

        for span, bottom in pending.items():
            yield self.cell(span, bottom, ordered[-1])

    @staticmethod
    def cell(span, lo, hi):
        (_, surface, h, dx, dz), (lm, lc), (rm, rc) = span
        corner = [lm * lo + lc, rm * lo + rc, rm * hi + rc, lm * hi + lc]
        return surface, lo, hi, corner, h, dx, dz


def layer(priority, name, height=0):
    return priority, name, height, 0, 0


def world_surfaces(data):
    ground = Ground()
    ground.patch(layer(0, "Grade"), rectangle(-500, 500, -612, 612))
    # Straight slopes behind the routes. The diagonal joins take the greater
    # of the X and Z edge profiles, eliminating a raised corner seam.
    for s in (-1, 1):
        ground.patch((2, "Berm", -482 / 6, s / 6, 0),
                     [complex(s*x, z) for x, z in [(482,-594),(500,-612),(500,612),(482,594)]])
        ground.patch((2, "Berm", -594 / 6, 0, s / 6),
                     [complex(x, s*z) for x, z in [(-482,594),(482,594),(500,612),(-500,612)]])

    for key, road in data["loops"].items():
        half = road["width"] / 2
        vehicular = key in "CT"
        if vehicular:
            ground.add(layer(30, "Curb-" + key, .10), [contour(road["path"], h) for h in [-half-.5, half+.5]])
        ground.add(layer(65 if vehicular else 20, "Road" if vehicular else key, -.25 if vehicular else 0),
                   [contour(road["path"], h) for h in [-half, half]])

    ground.patch(layer(5, "Plaza"), circle(0j, 44))
    ring_centerline = "M16,0 A16,16 0 0 1 0,16 A16,16 0 0 1 -16,0 A16,16 0 0 1 0,-16 A16,16 0 0 1 16,0 Z"
    ground.add(layer(22, "Ring"), [contour(ring_centerline, h) for h in [-3.5, 3.5]])
    for arm in data["arms"].values():
        ground.stroke(points(arm), 7, layer(21, "Arm"))
    for z in (-1, 1):
        ground.stroke([16j * z, 26j * z], 6, layer(21, "Arm"))
        ground.stroke([485.5j * z, 563j * z], 7, layer(26, "Link"))
        for at, width in [(494, 8), (524, 12), (554, 8)]:
            ends = sorted(((at - width / 2) * z, (at + width / 2) * z))
            ground.patch(layer(27, "Refuge"), rectangle(-width/2, width/2, *ends))
    for x in (-29, 29):
        ground.stroke([complex(x, 0), complex(x, -7)], 6, layer(21, "Arm"))
        ground.patch(layer(20, "Arm"), rectangle(x-5, x+5, -13, -7))

    template = data["template"]
    for plot in data["plots"]:
        s = plot["sign"]
        gate = complex(*plot["gate"])
        def local(vertices):
            return [gate + s * complex(r_i.imag, r_i.real) for r_i in vertices]
        for key, surface in [("parking", "P"), ("loading", "L")]:
            band = template["bands"][key]
            path = local(points(band["paths"][0]))
            ground.stroke(path, band["width"] + 1, layer(30, "Curb-" + surface), True)
            ground.stroke(path, band["width"], layer(64, "Road", -.25), True)
        for key, rect in template["rectangles"].items():
            if key in ("forecourt", "apron-P", "apron-L", "landing-near", "landing-far", "sill-P", "sill-L"):
                priority, name = (75, "Sill") if key.startswith("sill") else (25, "Apron")
                ground.patch(layer(priority, name), local(rectangle(*rect)))
    ground.add_crossings(data["plots"])
    return ground


if __name__ == "__main__":
    data = json.loads(SOURCE.read_text())
    ground = world_surfaces(data)
    cells = [cell for cell in ground.scan() if cell[0] != "Road" and cell[2]-cell[1] >= .001
             and (cell[3][1]-cell[3][0]) + (cell[3][2]-cell[3][3]) >= .002]
    (OUTPUT / "surfaces.json").write_text(json.dumps(cells, separators=(",", ":")) + "\n")
    print(f"Survey terrain: {len(cells)} planar cells")
