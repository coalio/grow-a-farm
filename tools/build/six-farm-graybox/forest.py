"""Seed simple forest proxies outside every surveyed clearing and travel band."""
from math import cos, sin
import json
from grade import OUTPUT, SOURCE, contour, points


def distance(p, a, b):
    delta = b - a
    projection = ((p - a) * delta.conjugate()).real / (abs(delta) ** 2)
    return abs(p - (a + max(0, min(1, projection)) * delta))


def segments(path, width):
    for a, b in zip(path, path[1:]):
        if abs(a - b) > .0001:
            yield a, b, width / 2


def forest(data):
    bands = []
    sites = []
    keep_clear = []
    for loop in data["loops"].values():
        bands.extend(segments(contour(loop["path"], 0), loop["width"]))
    for path in data["arms"].values():
        bands.extend(segments(points(path), 7))
    for n in (-1, 1):
        bands.extend(segments([n*485.5j, n*563j], 12))
        keep_clear.extend([n*504j, n*544j, n*complex(17,504), n*complex(-17,544), n*complex(97.5,12)])
    for plot in data["plots"]:
        gate = complex(*plot["gate"])
        s = plot["sign"]

        def local(r, i):
            return gate + s * complex(i, r)

        sites.append(local(0, 130))
        for band in data["template"]["bands"].values():
            for path in band["paths"]:
                bands.extend(segments([local(*at) for at in path], band["width"]))
        for r, i in [(0,-28.5), (-14.5,-28.5), (21,-28.5), (104.5,-28.5), (81,287), (-81,287),
                     (99.5,-23.5), (-76,282), (-36,59),(36,59)]:
            keep_clear.append(local(r, i))
        # The 53-wide forecourt can extend past the R148 low glade edge.
        bands.extend(segments([local(39, 11.25), local(92, 11.25)],41.5))
    for iz, z in enumerate(range(-598, 603, 20)):
        for ix, x in enumerate(range(-488, 489, 20)):
            t = ix * 33 + iz * 71
            at = complex(x + .63*sin(t), z + .63*cos(t))
            r = 4 + (t % 9) / 4
            if abs(at.real) < 473 and abs(at.imag) < 587 and ((ix//3 + iz//4) % 5 == 0):
                continue
            if abs(at) < 50+r or any(abs(at - c) < 148+r for c in sites):
                continue
            if any(abs(at-c) < 18+r for c in keep_clear):
                continue
            if any(distance(at,a,b) < half + 6.15+r for a,b,half in bands):
                continue
            yield [round(at.real, 4), round(at.imag, 4), r, 12 + (t % 7)]


if __name__ == "__main__":
    trees = list(forest(json.loads(SOURCE.read_text())))
    (OUTPUT / "forest.json").write_text(json.dumps(trees, separators=(",", ":")) + "\n")
    print(f"Forest: {len(trees)} bounded proxies")
