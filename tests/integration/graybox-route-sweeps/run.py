"""Standalone COA-53 runner. Exit 1 signifies a reported sweep failure."""
import argparse
from collections import Counter
import hashlib
import json
import math
from pathlib import Path
import subprocess
import traceback

from geometry import EPS, Disk, Line, Sweep, Turn, box, ceiling, coord, cross, dot, rotation
from routes import (BODIES, MARK_EPS, Plot, arrow_heading, close, connects, join_pivots, lane_slice, lines,
                    nearest_pose, split_line,
                    mark, park_scenario, point_key, reversed_route, route_graph, survey_loop, tangent_bay,
                    turn_between, xz)
from transfer import MIN_RAIL_MARGIN, rail_name, transfer_evidence, transfer_route, unsafe_transfer_turn

HERE = Path(__file__).resolve().parent
GRAYBOX = "2931aa5453e34a98e4ace291fc378ffe0a9c2efddf704c6601f2b183b305cb43"
PLACEMENT = "be9952a5abc4e008bd4fec3be1baf603504d47e59b0df30b9f9acbe98e157793"
PLOT_KEYS = ("1 Birch", "2 Bramble", "3 Pine", "4 Aspen", "5 Stone", "6 Willow")
SITES = ("HQ", "ST", "MI", "BA", "WH", "LV", "DA", "OR", "WS")
SEED = {"name": "COA53SeedWillowParkingMerge", "center": [103.25, 2.75, 448],
        "size": [.0625, 6, .125]}


def source(path, digest):
    data = Path(path).read_bytes()
    assert hashlib.sha256(data).hexdigest() == digest, f"unexpected bytes: {path}"
    return data


def output_destination(argument):
    root = HERE.parents[2]
    destination = Path(argument).absolute()
    task_artifacts = root / ".dev/graybox-route-sweeps/artifacts"
    ignored_test_output = destination.parent == root / "dist" and destination.name.startswith("coa53-")
    if (destination.resolve() != destination or destination.suffix != ".json"
            or not (destination.parent == task_artifacts or ignored_test_output) or destination.exists()):
        raise ValueError("report requires a fresh JSON path in task artifacts or dist/coa53-*.json")
    return destination


def load(scene, obstruction=None):
    command = ["lune", "run", str(HERE / "export.luau"), scene]
    if obstruction is not None:
        command.append(json.dumps(obstruction))
    output = subprocess.run(command, check=True, stdout=subprocess.PIPE)
    data = json.loads(output.stdout)
    assert data["sha256"] == GRAYBOX
    assert tuple(plot["name"] for plot in data["plots"]) == PLOT_KEYS
    assert len(data["slots"]) == 6
    return data


def vehicle_floor_transition(solid):
    return solid.kind in ("Crossing-C", "Crossing-T") and solid.ymax <= EPS


def occupied(witness):
    return witness["status"] in ("blocked", "unsupported", "unresolved")


def minimum(rows):
    return min(rows, key=lambda row: (not occupied(row), row["status"] == "unresolved",
                                      row.get("signedMargin", 0), row.get("positionXZ", [])))


class Suite:
    def __init__(self, data):
        self.scene = Sweep([ceiling(row["name"], row["vertices"], row["kind"]) for row in data["solids"]])
        self.floor_cache = {}
        self.test_cache = {}

    def phase(self, route, body, foot=0, crossings=False, additions=(), floor=True, fresh=False):
        assert route and all(isinstance(m, Turn) or abs(m.end - m.start) > 1e-9 for m in route)
        results = []
        comparisons = 0
        floor_transition = vehicle_floor_transition if crossings else None
        for index, step in enumerate(route):
            test_key = step, body, foot, crossings
            if fresh or additions or test_key not in self.test_cache:
                value = self.scene.test(step, body, foot, 0 if crossings else foot, floor_transition, additions)
                comparisons += 1
                if not additions and not fresh:
                    self.test_cache[test_key] = value
            else:
                value = self.test_cache[test_key]
            witness = {"status": "clear", **value, "motion": index + 1}
            if floor:
                floor_key = step, body, foot
                if fresh:
                    gap = self.scene.unsupported(step, body, foot, floor_only=True)
                else:
                    if floor_key not in self.floor_cache:
                        self.floor_cache[floor_key] = self.scene.unsupported(step, body, foot, floor_only=True)
                    gap = self.floor_cache[floor_key]
                if gap and not occupied(witness):
                    witness = {**gap, "motion": index + 1}
            if occupied(witness):
                witness["motionStartXZ"] = coord(step.start)
                witness["motionEndXZ"] = coord(step.end)
                if isinstance(step, Turn):
                    witness["pivotXZ"] = coord(step.center)
                    witness["sweepDegrees"] = math.degrees(step.angle)
            results.append(witness)
        failures = sum(occupied(row) for row in results)
        return {**minimum(results), "motions": len(route), "comparatorExecutions": comparisons,
                "failedMotions": failures, "required": "clear"}

    def reversible(self, report, name, route, body):
        report[name + ":outward"] = self.phase(route, body)
        report[name + ":return"] = self.phase(reversed_route(route), body)


def verify_lane_directions(controls, loops):
    for code in ("C", "T"):
        for group in ("OneWay", "Return"):
            one, two = (controls["lanes"][f"{code}-{group}-{j}"] for j in (1, 2))
            assert len(one) == len(two) > 0
            for a, b in zip(one, two):
                heading = arrow_heading([a, b])
                # Chevron legs of equal length have the tip at their shared forward ends.
                tip_a = xz(a["position"]) + xz(a["look"]) * a["size"][2] / 2
                tip_b = xz(b["position"]) + xz(b["look"]) * b["size"][2] / 2
                close(tip_a, tip_b, f"{code} arrow legs")
                station = (tip_a + tip_b) / 2 - heading * a["size"][2] / math.sqrt(2)
                point, forward = min((nearest_pose(segment, station) for segment in loops[code]),
                                     key=lambda pose: abs(pose[0] - station))
                # One freight arrow is on a tangent extension alongside the
                # start of the S-bend. It still faces the lane's travel direction.
                assert abs(point - station) < 1 and dot(forward, heading) > .98, (code, station)


def public_network(suite, data, surveys, loops):
    shared = {}
    for role in ("avatar", "shopper"):
        body = BODIES[role]
        cases = shared[role] = {}
        for code in ("I", "O"):
            suite.reversible(cases, code, join_pivots(loops[code], closed=True), body)
        slots = [xz(row) for row in data["slots"]]
        for i, slot in enumerate(slots):
            close(slot, 16 * rotation(i * math.pi / 3), f"slot {i}")
        ring = [Turn(0j, slot, 1j * slot / abs(slot), math.pi / 3) for slot in slots]
        suite.reversible(cases, "ring", ring, body)
        for arm, nodes in surveys["arms"].items():
            suite.reversible(cases, "arm-" + arm, join_pivots(lines([complex(*p) for p in nodes])), body)
        for branch, sign in (("N", -1), ("S", 1)):
            control = data["controls"][branch]
            c = sum(mark(control, f"C-Zebra-{i}") for i in range(1, 5)) / 4
            t = sum(mark(control, f"T-Zebra-{i}") for i in range(1, 6)) / 5
            refuge = mark(control, "RefugeMark")
            close(c, 504j * sign, branch + " car table")
            close(t, 544j * sign, branch + " freight table")
            close(refuge, (c + t) / 2, branch + " refuge")
            for lane, middle, direction in (("C", c, sign), ("T", t, -sign)):
                stop = mark(control, lane + "-Hold")
                bar = mark(control, lane + "-YieldBar")
                close(stop, middle + direction * 17, branch + " hold")
                close(bar, middle + direction * 12, branch + " yield bar")
            endpoints = [485.5j * sign, 494j * sign, refuge, 554j * sign, 563j * sign]
            for index, (a, b) in enumerate(zip(endpoints, endpoints[1:])):
                suite.reversible(cases, f"{branch}:{index}", [Line(a, b)], body)
            # Close the refuge with a solid. This intentionally blocks the link
            # segment in both directions and leaves the other link untouched.
            barrier = box(f"synthetic {branch} link closure", refuge, 7, .125, 0, 8)
            for direction, route in (("outward", lines(endpoints)), ("return", reversed_route(lines(endpoints)))):
                row = suite.phase(route, body, additions=(barrier,))
                expect_block(row, barrier.name)
                cases[f"{branch}:closed:{direction}"] = row
    return shared


def public_connectivity(shared, results):
    table = {}
    for role in ("avatar", "shopper"):
        cases = shared[role]
        inner = ["I:N", "I:S", "I:W", "I:E"]
        outer = ["O:N", "O:S", "O:W", "O:E"]
        slots = [f"slot-{i}" for i in range(6)]
        plots = list(PLOT_KEYS)
        required_nodes = set((*inner, *outer, *slots, *plots))
        expected = {"open": ("N", "S"), "N-denied": ("S",), "S-denied": ("N",), "both-denied": ()}
        for mode, links in expected.items():
            edges = []

            def connection(a, b, report, key):
                for src, dst, direction in ((a, b, "outward"), (b, a, "return")):
                    if report[key + ":" + direction]["status"] == "clear":
                        edges.append((src, dst))

            for key, nodes in (("ring", slots), ("I", inner), ("O", outer)):
                for a, b in zip(nodes, nodes[1:] + nodes[:1]):
                    connection(a, b, cases, key)
            connection("slot-3", "I:W", cases, "arm-W")
            connection("slot-0", "I:E", cases, "arm-E")
            for index, plot in enumerate(plots):
                connection("I:W" if index < 3 else "I:E", plot, results[plot][role], "gate")
            for link in links:
                chain = [f"I:{link}", *(f"{link}:wait{i}" for i in range(3)), f"O:{link}"]
                for i, (a, b) in enumerate(zip(chain, chain[1:])):
                    connection(a, b, cases, f"{link}:{i}")
            reach = {node: sorted(required_nodes - connects(edges, node)) for node in sorted(required_nodes)}
            if mode == "both-denied":
                inner_side = set((*inner, *slots, *plots))
                passed = all(set(missing) == (set(outer) if node in inner_side else inner_side)
                             for node, missing in reach.items())
            else:
                passed = not any(reach.values())
            table[f"{role}:{mode}"] = {"status": "clear" if passed else "disconnected",
                                       "openLinks": links, "unreachableFrom": reach, "required": "clear"}
    return table


def gate_route(plot, loops):
    public = plot.marked_paths("players")
    crossing = public[0]
    # Join the exact fork along I in either direction, via the surveyed
    # S-bends as applicable. Bramble and Stone sit at the fork themselves.
    sign = plot.expected["sign"]
    fork = sign * (97.5 + 12j)
    contact = plot.at(0, -47)
    low, high = sorted((fork.imag, contact.imag))
    path = []
    for step in loops["I"] if high - low > MARK_EPS else ():
        if (step.start.real * sign <= 0 or step.end.real * sign <= 0 or
                max(step.start.imag, step.end.imag) <= low + MARK_EPS or
                min(step.start.imag, step.end.imag) >= high - MARK_EPS):
            continue
        if isinstance(step, Line):
            dy = step.end.imag - step.start.imag
            t0, t1 = sorted(((low - step.start.imag) / dy, (high - step.start.imag) / dy))
            path.append(Line(step.at(max(0, t0))[0], step.at(min(1, t1))[0]))
        else:
            assert low - MARK_EPS <= min(step.start.imag, step.end.imag) <= max(step.start.imag, step.end.imag) <= high + MARK_EPS
            path.append(step)
    if path and abs(path[0].start - fork) > MARK_EPS:
        path = reversed_route(path)
    if path:
        close(path[0].start, fork, "fork contact")
        close(path[-1].end, contact, "inner gate contact")
    # The gate case terminates at the plot-side public split.
    crossing = [*crossing[:3], Line(crossing[-1].start, plot.at(0, 30))]
    return join_pivots(path + crossing)


def trim_end(path, point, stop):
    last = path[-1]
    close(last.end, point, "contact stop")
    assert abs(last.end - last.start) > stop
    return [*path[:-1], Line(last.start, last.end - last.at(0)[1] * stop)]


def stock_transfer(suite, plot, workers):
    body = BODIES["loadedStock"]
    transfer = transfer_route(plot, workers)
    evidence = transfer_evidence(suite, plot, transfer)
    rows = {
        "workers:12:outward": suite.phase(transfer.arrive, body),
        "workers:12:return": suite.phase(transfer.withdraw, body),
        "S:hold": suite.phase([transfer.hold], body),
        "S:finalApproach": suite.phase(transfer.arrive[-1:], body, fresh=True),
        "S:straightReverse": suite.phase(transfer.withdraw[:1], body, fresh=True),
    }
    if rows["S:hold"]["status"] == "clear" and evidence["nearRailMargin"] < MIN_RAIL_MARGIN:
        rows["S:hold"].update(status="insufficientRailClearance", source=rail_name(plot),
                              signedMargin=evidence["nearRailMargin"])
    # The marked junction is one exclusive turning square. If it is already
    # occupied, the straight ingress is denied and the probe defers upstream.
    branch = transfer.branch
    other = box("synthetic occupied S junction", branch.end, body.half_length,
                body.half_width, 0, body.height, transfer.inward)
    rows["S:occupiedJunction"] = suite.phase([branch], body, additions=(other,))
    expect_block(rows["S:occupiedJunction"], other.name)
    return rows, evidence


def walk_plot(suite, plot, loops):
    report = {"avatar": {}, "shopper": {}, "loadedStock": {}}
    avatar, shopper, stock = (BODIES[role] for role in report)
    gate = gate_route(plot, loops)
    for role, body in (("avatar", avatar), ("shopper", shopper)):
        suite.reversible(report[role], "gate", gate, body)
        if plot.actual["id"] == 6:
            suite.reversible(report[role], "WillowMouth", [Line(plot.at(0, -19), plot.at(0, 3))], body)
    public_groups = {key: plot.marked_paths(key) for key in ("players", "approach", "seed-walk")}
    public = [path for group in public_groups.values() for path in group]
    workers = plot.marked_paths("workers")
    buyer = plot.marked_paths("customer")[0]
    source = point_key(plot.at(0, -47))
    dock = plot.at(0, 260)
    public_nodes = connects(route_graph(public), source)
    worker_nodes = connects(route_graph(workers), point_key(dock))
    assert point_key(mark(plot.marks, "D-Closed")) not in public_nodes
    admit, exit_ = (mark(plot.marks, name) for name in ("Admission", "BuyerExit"))
    close(admit, buyer[0].start, "buyer admission")
    close(exit_, buyer[-1].end, "buyer exit")
    for j in range(1, 4):
        q = mark(plot.marks, f"Queue-{j}")
        assert abs(cross(q - buyer[1].start, buyer[1].end - buyer[1].start)) < .1
        assert dot(q - buyer[1].start, q - buyer[1].end) < 0
    buyer_edges = route_graph([buyer], reversible=False)
    assert point_key(exit_) in connects(buyer_edges, point_key(admit))
    assert point_key(admit) not in connects(buyer_edges, point_key(exit_))

    for group, paths in public_groups.items():
        for j, path in enumerate(paths, 1):
            if group == "players" and j in (1, 7):
                code = "HQ" if j == 1 else "ST"
                path = trim_end(path, plot.contact(code, "Walk"), avatar.radius)
            suite.reversible(report["avatar"], f"{group}:{j}", join_pivots(path), avatar)

    # The marked public access graph is traversable to each contact. Work and
    # public endpoints terminating at solid walls stop with the leading face
    # at the interface. Core continuations use the serialized core marks.
    for site in SITES:
        assert point_key(plot.contact(site, "Walk")) in public_nodes, (plot.actual["name"], site)
        access = plot.actual["sites"][site]
        if "WalkCore" in access:
            suite.reversible(report["avatar"], f"core:{site}",
                             [Line(plot.contact(site, "Walk"), plot.contact(site, "Walk", True))], avatar)
        ports = [k for k in ("Stock1", "Stock2") if k in access]
        assert ports, site
        for port in ports:
            contact = plot.contact(site, port)
            assert point_key(contact) in worker_nodes, (plot.actual["name"], site, port)
            if port + "Core" in access:
                finish = plot.contact(site, port, True)
                extension = [Line(contact, finish)]
                if site in ("HQ", "ST"):
                    extension = trim_end(extension, finish, stock.half_length)
                suite.reversible(report["loadedStock"], f"core:{site}:{port}", extension, stock)
    for j, path in enumerate(workers, 1):
        if j != 12:
            suite.reversible(report["loadedStock"], f"workers:{j}", join_pivots(path), stock)
    transfer_rows, transfer = stock_transfer(suite, plot, workers)
    report["loadedStock"].update(transfer_rows)
    # Sweep loaded turns at every inter-path junction, using a stationary
    # centered pivot and excluding U-turns by the traverse-out-and-retrace rule.
    stock_lines = [step for path in workers for step in path]
    junctions = {}
    anchors = [p for step in stock_lines for p in (step.start, step.end)]
    for line in stock_lines:
        for step in split_line(line, anchors):
            for endpoint, away in ((step.start, step.at(0)[1]), (step.end, -step.at(1)[1])):
                directions = junctions.setdefault(point_key(endpoint), (endpoint, {}))[1]
                directions[point_key(away)] = away
    pivots = []
    for endpoint, directions in junctions.values():
        for arriving in directions.values():
            for leaving in directions.values():
                if abs(cross(arriving, leaving)) > .01:
                    pivots.extend(turn_between(-arriving, leaving, endpoint))
    assert pivots
    report["loadedStock"]["junctions:both"] = suite.phase(pivots, stock)

    # Legal customer order is P -> admission -> Q -> J -> P or gate.
    p = plot.at(50, -6)
    access_lines = lines([p, plot.at(50, 2), admit])
    return_p = [Line(exit_, p)]
    return_gate = lines([exit_, plot.at(0, 10), plot.at(0, 30)])
    for name, route in (("admit:forward", access_lines), ("checkout:forward", buyer),
                        ("exitToParking:forward", return_p), ("exitToGate:forward", return_gate),
                        ("closedDrain:forward", [*buyer, *return_p])):
        report["shopper"][name] = suite.phase(join_pivots(route), shopper)
    suite.reversible(report["shopper"], "parkingSpur", join_pivots(
        lines([plot.at(0, 30), plot.at(0, 10), exit_, p])), shopper)
    recover = join_pivots(lines([p, exit_, plot.at(0, 10), plot.at(0, 30)]))
    report["shopper"]["closedAdmission:forward"] = suite.phase(recover, shopper)
    full_queue = (box("synthetic shopper in spill", mark(plot.marks, "spill"), 1.5, 1.5, 0, 8),
                  *(box(f"synthetic shopper at Queue-{j}", mark(plot.marks, f"Queue-{j}"),
                        1.5, 1.5, 0, 8) for j in range(1, 4)))
    denied = suite.phase([buyer[0]], shopper, additions=full_queue)
    expect_block(denied, full_queue[0].name)
    report["shopper"]["fullQueue:forward"] = denied
    report["shopper"]["fullQueueBypass:forward"] = suite.phase(recover, shopper, additions=full_queue)
    report["shopper"]["reopenedQueue:forward"] = suite.phase(join_pivots(buyer), shopper, fresh=True)
    return report, transfer


def expect_block(row, expected):
    row["required"] = "blocked"
    row["expectedSource"] = expected


def run_bay(suite, plot, lane, loop):
    key, role = ("P", "car") if lane == "C" else ("L", "truck")
    body = BODIES[role]
    parts, edge_rays, plus, minus, straight, last = tangent_bay(plot, key)
    through = lane_slice(loop, parts["approach"][0].start, last.end)
    full, denied = park_scenario(plus, minus, straight, body, parts["exit"])
    result = {}

    def test(label, route, additions=(), proxy=body, allow_crossings=False, fresh=False):
        row = suite.phase(route, proxy, -.25, allow_crossings, additions, fresh=fresh)
        result[label + ":forward"] = row
        return row

    for phase, path in parts.items():
        test(phase, path)
    for phase, path in edge_rays.items():
        # The .00001 radius creates a nondegenerate point envelope. Exact
        # boundary contact within EPS is legal; an inset is never applied.
        test("nominalEdge:" + phase, path, proxy=Disk(.00001, body.height))
    test("through", [through], allow_crossings=True)
    expect_block(test("fullBranch", parts["approach"], (full,)), full.name)
    test("fullBypass", [through], (full,), allow_crossings=True)
    # Closure is placed downstream of the shared throat so through vehicles
    # can continue while branch admission remains closed.
    entry_bend = parts["approach"][1]
    center, heading = entry_bend.at(.65)
    closure = box("synthetic closed bay", center, .125, 1, -.25, -.25 + body.height, heading)
    expect_block(test("closedBranch", parts["approach"], (closure,)), closure.name)
    test("closedBypass", [through], (closure,), allow_crossings=True)
    expect_block(test("failedMerge", parts["exit"], (denied,)), denied.name)
    test("deniedHold", [Line(minus - straight * .01, minus)], (denied,))
    test("deniedBypass", [through], (denied,), allow_crossings=True)
    test("recoveredExit", parts["exit"], fresh=True)
    test("retryAdmission", parts["approach"], fresh=True)
    for index, turn in enumerate((parts["approach"][0], parts["approach"][2],
                                  parts["exit"][1], parts["exit"][3]), 1):
        row = test(f"fillet{index}", [turn])
        row.update(pivotXZ=coord(turn.center), startXZ=coord(turn.start), endXZ=coord(turn.end),
                   radius=abs(turn.start - turn.center), sweepDegrees=math.degrees(turn.angle))
    if plot.actual["id"] == 6 and key == "P":
        next_corner = next(step for step in loop if isinstance(step, Turn) and abs(step.start - 96-468j) < MARK_EPS)
        distance = abs(next_corner.start - last.end)
        close(distance, 11.84314575, "Willow post-trim straight")
        test("WillowRejoin", [Line(last.end, next_corner.start), next_corner])
        result["WillowRejoin:forward"]["straightAfterTrim"] = distance
    return result


def check_cases(results, common, connectivity):
    assert tuple(results) == PLOT_KEYS
    vehicle = {"approach", "plusToMinus", "exit", "through", "fullBranch", "fullBypass",
               "closedBranch", "closedBypass", "failedMerge", "deniedHold", "deniedBypass",
               "recoveredExit", "retryAdmission", "fillet1", "fillet2", "fillet3", "fillet4"}
    nominal = {f"nominalEdge:{phase}:{side}" for phase in ("approach", "exit")
               for side in ("-1", "+1", "round")}
    walk = ({f"players:{i}" for i in range(1, 10)} | {"gate", "approach:1", "seed-walk:1"} |
            {f"core:{site}" for site in ("MI", "BA", "WH", "LV", "DA", "OR", "WS")})
    worker = ({f"workers:{i}" for i in range(1, 14)} |
              {f"core:{site}:Stock1" for site in SITES if site != "WH"} | {"core:HQ:Stock2"})
    transfer = {"S:hold", "S:finalApproach", "S:straightReverse", "S:occupiedJunction"}
    shopper = {"admit", "checkout", "exitToParking", "exitToGate", "closedAdmission", "closedDrain",
               "fullQueue", "fullQueueBypass", "reopenedQueue"}
    for plot, roles in results.items():
        assert set(roles) == set(BODIES)
        exact = {
            "avatar": {f"{case}:{d}" for case in walk for d in ("outward", "return")},
            "shopper": {f"{case}:forward" for case in shopper} |
                       {f"{case}:{d}" for case in ("gate", "parkingSpur") for d in ("outward", "return")},
            "loadedStock": ({f"{case}:{d}" for case in worker for d in ("outward", "return")}
                            | {"junctions:both"} | transfer),
            "car": {f"{case}:forward" for case in vehicle | nominal} |
                   ({"WillowRejoin:forward"} if plot == "6 Willow" else set()),
            "truck": {f"{case}:forward" for case in vehicle | nominal},
        }
        if plot == "6 Willow":
            for role in ("avatar", "shopper"):
                exact[role].update({"WillowMouth:outward", "WillowMouth:return"})
        for role, required in exact.items():
            assert set(roles[role]) == required, (plot, role, required ^ set(roles[role]))
            assert all(row["motions"] > 0 for row in roles[role].values()), (plot, role)
        recovery_cases = (roles["shopper"]["reopenedQueue:forward"],
                          *(roles[role][case] for role in ("car", "truck")
                            for case in ("recoveredExit:forward", "retryAdmission:forward")))
        assert all(row["comparatorExecutions"] == row["motions"] for row in recovery_cases), plot
    for role in ("avatar", "shopper"):
        shared = {"I", "O", "ring", "arm-W", "arm-E"}
        shared |= {f"{note}:{part}" for note in ("N", "S") for part in (0, 1, 2, 3, "closed")}
        assert set(common[role]) == {f"{case}:{d}" for case in shared for d in ("outward", "return")}
    assert set(common["vehicles"]) == {"C:forward", "T:forward"}
    assert set(connectivity) == {f"{r}:{k}" for r in ("avatar", "shopper")
                                 for k in ("open", "N-denied", "S-denied", "both-denied")}


def mismatch(row):
    return row["required"] != row["status"] or (row["required"] == "blocked" and
                                                  row.get("expectedSource") != row.get("source"))


def accepted(suite, data, plan, loops):
    verify_lane_directions(data["controls"], loops)
    common = public_network(suite, data, plan, loops)
    common["vehicles"] = {f"{code}:forward": suite.phase(join_pivots(loops[code], closed=True), BODIES[role], -.25, True)
                          for code, role in (("C", "car"), ("T", "truck"))}
    results, transfers = {}, {}
    for actual, expected in zip(data["plots"], plan["plots"]):
        plot = Plot(actual, expected, plan["template"])
        rows, transfers[actual["name"]] = walk_plot(suite, plot, loops)
        rows["car"] = run_bay(suite, plot, "C", loops["C"])
        rows["truck"] = run_bay(suite, plot, "T", loops["T"])
        results[actual["name"]] = rows
        print("checked " + actual["name"], flush=True)
    connectivity = public_connectivity(common, results)
    check_cases(results, common, connectivity)
    flat = [(f"{plot}/{role}/{key}", row) for plot, roles in results.items()
            for role, cases in roles.items() for key, row in cases.items()]
    flat.extend((f"network/{role}/{key}", row) for role, cases in common.items() for key, row in cases.items())
    flat.extend((f"connectivity/{key}", row) for key, row in connectivity.items())
    failures = [{"case": key, **row} for key, row in flat if mismatch(row)]
    frames = {plot["name"]: {key: plot[key] for key in ("id", "pivot", "right", "inward", "up")}
              for plot in data["plots"]}
    history = {"scene": "COA-31 Iris 0101-1648 observations, lines 145 and 152",
               "initialRootXYZ": [124.191, 7.380, 352.183],
               "settledBeforeSteeringXYZ": [124.210, 1.867, 352.050],
               "afterSteeringRootXYZ": [124.210, 1.867, 350.183],
               "interpretation": "Historical navigation transient; no collision or clearance verdict."}
    return {"plots": results, "plotFrames": frames, "network": common, "connectivity": connectivity,
            "serviceTransfer": transfers,
            "willowHistoricalStudio": history, "cases": len(flat), "observed": dict(Counter(row["status"] for _, row in flat)),
            "unexpected": failures}, bool(failures)


def centered_stop(suite, data, plan, _loops):
    """Re-run the historical center-at-S route as a separate failing diagnostic."""
    failures = {}
    for actual, expected in zip(data["plots"], plan["plots"]):
        plot = Plot(actual, expected, plan["template"])
        route = join_pivots(plot.marked_paths("workers")[11])
        contact = plot.contact("WH", "Stock1")
        close(route[-1].end, contact, "old centered S endpoint")
        rows = failures[actual["name"]] = {}
        suite.reversible(rows, "centeredS", route, BODIES["loadedStock"])
        for row in rows.values():
            assert row["status"] == "blocked" and row["source"] == rail_name(plot), row
            assert row["signedMargin"] < -1.44 and row["positionXZ"] == coord(contact), row
    return {"reason": "Old centered S load overlaps FieldRail-4",
            "plots": failures, "diagnosticFailures": sum(map(len, failures.values()))}, True


def unsafe_turn(suite, data, plan, _loops):
    """Both stationary endpoints clear but an in-place handoff turn hits the rail."""
    failures = {}
    for actual, expected in zip(data["plots"], plan["plots"]):
        plot = Plot(actual, expected, plan["template"])
        transfer = transfer_route(plot, plot.marked_paths("workers"))
        spin = unsafe_transfer_turn(transfer)
        body = BODIES["loadedStock"]
        endpoint_rows = []
        for t in (0, 1):
            point, heading = spin.at(t)
            row = suite.phase([Turn(point, point, heading, 0)], body)
            assert row["status"] == "clear" and row["signedMargin"] >= MIN_RAIL_MARGIN, row
            endpoint_rows.append(row)
        hit = suite.phase([spin], body)
        assert hit["status"] == "blocked" and hit["source"] == rail_name(plot), hit
        assert 0 < hit["fraction"] < 1, hit
        failures[actual["name"]] = {"endpoints": endpoint_rows, "swept": hit}
    return {"reason": "Rotation at the handoff hits the wheat rail between clear endpoint poses",
            "plots": failures, "diagnosticFailures": len(failures)}, True


def seeded(suite, data, plan, loops):
    plot = Plot(data["plots"][-1], plan["plots"][-1], plan["template"])
    parts, _, _, _, _, last = tangent_bay(plot, "P")
    through = lane_slice(loops["C"], parts["approach"][0].start, last.end)
    descriptor = data["seed"]
    seed = ceiling(descriptor["name"], descriptor["vertices"])
    body = BODIES["car"]
    baseline = suite.phase(parts["exit"], body, -.25)
    red = suite.phase(parts["exit"], body, -.25, additions=(seed,))
    assert red["status"] == "blocked" and red["source"] == seed.name, red
    assert seed.name.endswith("." + SEED["name"]), seed.name
    assert abs(red["positionXZ"][0] - SEED["center"][0]) < 4, red
    assert abs(red["positionXZ"][1] - SEED["center"][2]) < 4, red
    bypass = suite.phase([through], body, -.25, True, (seed,))
    recovered = suite.phase(parts["exit"], body, -.25, fresh=True)
    assert recovered["comparatorExecutions"] == recovered["motions"], recovered
    assert baseline == recovered and baseline["status"] == bypass["status"] == "clear", (baseline, bypass)
    return {"plot": "6 Willow", "role": "car", "phase": "exit:forward", "seedBoundsXZ": seed.rect,
            "seedY": [seed.ymin, seed.ymax], "clean": baseline, "red": red,
            "bypass": bypass, "recovered": recovered, "diagnosticFailures": 1}, True


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    scenarios = {"accepted": accepted, "seeded": seeded, "centered": centered_stop, "unsafe-turn": unsafe_turn}
    parser.add_argument("mode", choices=scenarios)
    parser.add_argument("output", type=Path)
    parser.add_argument("--scene", default="dist/six-farm-graybox.rbxl")
    args = parser.parse_args()
    destination = output_destination(args.output)
    plan = json.loads(source("world/six-farm-graybox/placement.json", PLACEMENT))
    data = load(args.scene, SEED if args.mode == "seeded" else None)
    suite = Suite(data)
    loops = {name: survey_loop(spec) for name, spec in plan["loops"].items()}
    report, failed = scenarios[args.mode](suite, data, plan, loops)
    dimensions = {role: {"height": body.height, **({"diameter": 2 * body.radius} if isinstance(body, Disk)
                   else {"width": 2 * body.half_width, "length": 2 * body.half_length})}
                  for role, body in BODIES.items()}
    report.update(mode=args.mode, sceneSha256=GRAYBOX, placementSha256=PLACEMENT,
                  solidCount=len(suite.scene.solids), toleranceStuds=EPS, roleProxies=dimensions)
    with destination.open("x", encoding="utf-8") as output:
        output.write(json.dumps(report, indent=2, sort_keys=True, allow_nan=False) + "\n")
    failures = report.get("diagnosticFailures", len(report.get("unexpected", [])))
    print(f"{args.mode}: {failures} sweep failures")
    return int(failed)


if __name__ == "__main__":
    try:
        if not __debug__:
            raise RuntimeError("run with Python assertions enabled")
        result = main()
    except Exception:
        traceback.print_exc()
        result = 2
    raise SystemExit(result)
