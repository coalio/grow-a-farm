"""Convex horizontal sweeps against sections of serialized collision solids."""
from dataclasses import dataclass
from functools import lru_cache
import math

# Covers serialized float transforms and reconciles touching terrain tiles.
EPS = 0.003
ARC_STEP = math.radians(2)
ARC_LIMIT = math.radians(0.03125)
CELL = 16
LOOKUP_MARGIN = 1.0


def dot(a, b):
    return (a.conjugate() * b).real


def cross(a, b):
    return (a.conjugate() * b).imag


def unit(v):
    return v / abs(v)


def rotation(angle):
    return complex(math.cos(angle), math.sin(angle))


def hull(points):
    vertices = sorted(set(points), key=lambda p: (p.real, p.imag))

    def chain(sequence):
        row = []
        for p in sequence:
            while len(row) > 1 and cross(row[-1] - row[-2], p - row[-1]) <= 1e-12:
                row.pop()
            row.append(p)
        return row

    if len(vertices) < 2:
        return tuple(vertices)
    return tuple(chain(vertices)[:-1] + chain(reversed(vertices))[:-1])


def sides(poly):
    return zip(poly, poly[1:] + poly[:1])


def bounds(poly):
    return (min(p.real for p in poly), max(p.real for p in poly),
            min(p.imag for p in poly), max(p.imag for p in poly))


def cells(rect, pad=0):
    left, right, top, bottom = rect
    for x in range(math.floor((left - pad) / CELL), math.floor((right + pad) / CELL) + 1):
        for z in range(math.floor((top - pad) / CELL), math.floor((bottom + pad) / CELL) + 1):
            yield x, z


def overlap(a, b, pad=0):
    return a[0] <= b[1] + pad and b[0] <= a[1] + pad and a[2] <= b[3] + pad and b[2] <= a[3] + pad


def clip(poly, axis, limit):
    result = []
    for a, b in sides(poly):
        da, db = dot(a, axis) - limit, dot(b, axis) - limit
        if da <= 0:
            result.append(a)
        if (da < 0 < db) or (db < 0 < da):
            result.append(a + (b - a) * (da / (da - db)))
    return tuple(result)


def subtract(poly, cover):
    # Partition the uncovered region by the first violated half-plane.
    for a, b in sides(cover):
        if a == b:
            continue
        outward = -1j * unit(b - a)
        limit = dot(a, outward) + EPS
        outside = clip(poly, -outward, -limit)
        if area(outside) > 1e-10:
            yield outside
        poly = clip(poly, outward, limit)
        if area(poly) <= 1e-10:
            return


def area(poly):
    if len(poly) < 3:
        return 0
    origin = poly[0]
    return abs(sum(cross(a - origin, b - origin) for a, b in sides(poly))) / 2


def extent(poly, axis):
    values = [dot(p, axis) for p in poly]
    return min(values), max(values)


def axes(poly):
    return (1j * unit(b - a) for a, b in sides(poly) if a != b)


def margin(a, b):
    """Signed separating-axis margin in studs (positive is a lower bound)."""
    best = -math.inf
    for axis in (*axes(a), *axes(b)):
        lo_a, hi_a = extent(a, axis)
        lo_b, hi_b = extent(b, axis)
        best = max(best, lo_b - hi_a, lo_a - hi_b)
    return best


def intersection_pose(a, b, movement):
    """Find a real pose in the overlap of a translated convex body and obstacle."""
    low, high = 0.0, 1.0
    for axis in (*axes(a), *axes(b)):
        lo_a, hi_a = extent(a, axis)
        lo_b, hi_b = extent(b, axis)
        delta = dot(movement, axis)
        if abs(delta) < 1e-12:
            if lo_b > hi_a or lo_a > hi_b:
                return None
            continue
        t0, t1 = sorted(((lo_b - hi_a) / delta, (hi_b - lo_a) / delta))
        low, high = max(low, t0), min(high, t1)
        if low > high:
            return None
    return (low + high) / 2


@dataclass(eq=False)
class Solid:
    name: str
    vertices: tuple
    kind: str = "obstacle"

    def __post_init__(self):
        self.ymin = min(p[1] for p in self.vertices)
        self.ymax = max(p[1] for p in self.vertices)
        self.rect = bounds(tuple(complex(x, z) for x, _, z in self.vertices))

    @lru_cache(maxsize=16384)
    def section(self, low, high):
        # Every chord lies inside this convex solid. The true clipped vertices
        # are among the original vertices and intersections of edges with the
        # two planes, so considering every vertex pair is exact.
        if self.ymax < low or self.ymin > high:
            return ()
        vertices = [complex(x, z) for x, y, z in self.vertices if low <= y <= high]
        for level in (low, high):
            if not self.ymin < level < self.ymax:
                continue
            for x0, y0, z0 in self.vertices:
                for x1, y1, z1 in self.vertices:
                    if y0 < level < y1:
                        fraction = (level - y0) / (y1 - y0)
                        vertices.append(complex(x0 + (x1 - x0) * fraction, z0 + (z1 - z0) * fraction))
        return hull(vertices)


def ceiling(name, vertices, kind="obstacle"):
    return Solid(name, tuple(vertices), kind)


def box(name, center, half_length, half_width, bottom, top, forward=1+0j):
    points = Pose(half_width, half_length, top - bottom).polygon(center, forward)
    return ceiling(name, [(p.real, y, p.imag) for p in points for y in (bottom, top)])


@dataclass(frozen=True)
class Pose:
    half_width: float
    half_length: float
    height: float

    def polygon(self, center, forward):
        a, b = forward * self.half_length, forward * 1j * self.half_width
        return (center - a - b, center + a - b, center + a + b, center - a + b)


@dataclass(frozen=True)
class Disk:
    radius: float
    height: float

    def polygon(self, center, _forward):
        # The outer polygon covers the circle. At radius 1.5 its excess is
        # < .002 stud; the numeric tolerance absorbs that approximation.
        return tuple(center + vertex * self.radius for vertex in DISK_VERTICES)


DISK_VERTICES = tuple(rotation(math.tau * j / 64) / math.cos(math.pi / 64) for j in range(64))


@dataclass(frozen=True)
class Line:
    start: complex
    end: complex
    heading: complex | None = None

    def at(self, t):
        movement = self.end - self.start
        heading = unit(movement) if self.heading is None else self.heading
        return self.start + t * movement, heading

    def reverse(self):
        return Line(self.end, self.start, None if self.heading is None else -self.heading)

    def span(self, t0, t1, body):
        a, heading = self.at(t0)
        b, _ = self.at(t1)
        return hull((*body.polygon(a, heading), *body.polygon(b, heading))), 0

    def intervals(self):
        # Translation hulls are exact. Split long spans for spatial indexing.
        return max(1, math.ceil(abs(self.end - self.start) / 12))


@dataclass(frozen=True)
class Turn:
    center: complex
    start: complex
    heading: complex
    angle: float

    @property
    def end(self):
        return self.at(1)[0]

    def at(self, t):
        spin = rotation(self.angle * t)
        return self.center + (self.start - self.center) * spin, self.heading * spin

    def reverse(self):
        point, heading = self.at(1)
        return Turn(self.center, point, -heading, -self.angle)

    def span(self, t0, t1, body):
        a = body.polygon(*self.at(t0))
        b = body.polygon(*self.at(t1))
        max_radius = max(abs(p - self.center) for p in (*a, *b))
        sagitta = max_radius * (1 - math.cos(self.angle * (t1 - t0) / 2))
        return hull((*a, *b)), sagitta

    def intervals(self):
        return max(1, math.ceil(abs(self.angle) / ARC_STEP))


def envelope(poly, pad):
    if not pad:
        return poly
    return hull(tuple(p + pad * d for p in poly for d in (-1-1j, 1-1j, 1+1j, -1+1j)))


def coord(point):
    return [round(point.real, 6), round(point.imag, 6)]


class Sweep:
    def __init__(self, solids):
        self.solids = tuple(solids)
        self.grid = {}
        for index, solid in enumerate(solids):
            for key in cells(solid.rect, EPS):
                self.grid.setdefault(key, []).append(index)

    def nearby(self, rect, pad=0):
        indices = {index for key in cells(rect, pad) for index in self.grid.get(key, ())}
        return (self.solids[i] for i in sorted(indices) if overlap(rect, self.solids[i].rect, pad))

    def test(self, motion, body, foot_low, foot_high, floor_transition=None, additions=()):
        """Return the worst certified separation or a repeatable pose witness."""
        bottom = foot_low + EPS
        top = foot_high + body.height

        def interval(lo, hi):
            span, pad = motion.span(lo, hi, body)
            rect = bounds(span)
            best = {"signedMargin": LOOKUP_MARGIN}
            for solid in (*self.nearby(rect, LOOKUP_MARGIN + pad), *additions):
                if solid.ymax <= bottom or solid.ymin >= top:
                    continue
                if floor_transition and floor_transition(solid):
                    continue
                section = solid.section(bottom, top)
                if len(section) < 3:
                    continue
                clearance = margin(span, section) - pad
                if clearance >= best["signedMargin"]:
                    continue
                time = (lo + hi) / 2
                status = "clear"
                if clearance < -EPS:
                    if isinstance(motion, Line):
                        start, forward = motion.at(lo)
                        end, _ = motion.at(hi)
                        hit = intersection_pose(body.polygon(start, forward), section, end - start)
                        assert hit is not None, "translation hull disagrees with continuous SAT"
                        # Find a real overlapping pose. Check both end poses
                        # as well so stationary contact can be the witness.
                        _, time = min((margin(body.polygon(*motion.at(t)), section), t)
                                      for t in (lo, lo + hit * (hi - lo), hi))
                        status = "blocked"
                    else:
                        # An endpoint hull expanded by sagitta overcovers the arc.
                        # Require a real penetrated pose before labeling a hit.
                        direct = [(margin(body.polygon(*motion.at(t)), section), t)
                                  for t in (lo, time, hi)]
                        actual, time = min(direct)
                        if actual < -EPS:
                            status = "blocked"
                        elif abs(motion.angle) * (hi - lo) > ARC_LIMIT:
                            middle = (lo + hi) / 2
                            return min(interval(lo, middle), interval(middle, hi),
                                       key=lambda row: row["signedMargin"])
                        else:
                            status = "unresolved"
                point, heading = motion.at(time)
                if status == "blocked":
                    clearance = margin(body.polygon(point, heading), section)
                    if clearance >= -EPS:
                        status = "unresolved"
                best = {"status": status, "signedMargin": clearance, "positionXZ": coord(point),
                        "headingXZ": coord(heading), "source": solid.name,
                        "sourceY": [solid.ymin, solid.ymax], "fraction": time,
                        "interval": [lo, hi]}
            return best

        count = motion.intervals()
        return min((interval(i / count, (i + 1) / count) for i in range(count)),
                   key=lambda row: (row.get("status", "clear") != "blocked", row["signedMargin"]))

    def collision(self, motion, body, foot_low, foot_high):
        row = self.test(motion, body, foot_low, foot_high)
        return row if row.get("status") in ("blocked", "unresolved") else None

    def unsupported(self, motion, body, min_y, floor_only=False):
        """Cover every interval envelope with the union of floor sections."""
        count = motion.intervals()
        for i in range(count):
            span, pad = motion.span(i / count, (i + 1) / count, body)
            pending = [envelope(span, pad)]
            rect = bounds(pending[0])
            for solid in self.nearby(rect, EPS):
                if solid.ymax < min_y - EPS or (floor_only and solid.kind == "obstacle"):
                    continue
                section = solid.section(min_y - EPS, math.inf)
                if len(section) < 3:
                    continue
                cover_rect = bounds(section)
                pending = [piece for poly in pending
                           for piece in (subtract(poly, section) if overlap(bounds(poly), cover_rect, EPS)
                                         else (poly,))]
                if not pending:
                    break
            if pending:
                gap = max(pending, key=area)
                return {"status": "unsupported", "source": "serialized floor union",
                        "minY": min_y, "uncoveredArea": area(gap),
                        "positionXZ": coord(sum(gap) / len(gap)),
                        "interval": [i / count, (i + 1) / count]}
        return None
