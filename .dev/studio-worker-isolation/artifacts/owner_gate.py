"""One supervised discovery attempt per lane, with no transport or I/O."""

import json

from dataclasses import dataclass


@dataclass(frozen=True, repr=False)
class Binding:
    native: object
    remote: object
    owner: str
    root: str
    turn: str


@dataclass(frozen=True, repr=False)
class Grant:
    binding: Binding
    ticket: str
    outbound_id: int


@dataclass(frozen=True, repr=False)
class Live:
    binding: Binding
    run: str
    generation: int
    call: str | None
    valid_until: int
    phase: str
    guard: bool
    coverage: bool
    revoked: bool
    editor: bool
    child: bool


@dataclass(frozen=True, repr=False)
class Route:
    connection: object
    line: bytes


@dataclass(frozen=True)
class Outcome:
    code: str
    route: Route | None = None


@dataclass(frozen=True, repr=False)
class _Pending:
    request_id: int | str
    call: str
    expires: int


@dataclass(repr=False)
class _Lane:
    name: str
    grant: Grant
    covered_until: int
    consumed: bool = False
    pending: _Pending | None = None
    seen_at: int = 0

    def seal(self):
        self.consumed = True
        self.pending = None


def _label(value):
    return (type(value) is str and 0 < len(value) <= 256
            and not any(0xD800 <= ord(char) <= 0xDFFF for char in value))


def _natural(value):
    return type(value) is int and 0 <= value < 2**63


def _unique_object(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError("duplicate JSON key")
        result[key] = value
    return result


def _reject_constant(_):
    raise ValueError("non-JSON number")


def _json(raw):
    return json.loads(raw, object_pairs_hook=_unique_object, parse_constant=_reject_constant)


def _object_line(line):
    if (type(line) is not bytes or len(line) > 8192
            or not line.endswith(b"\n") or b"\n" in line[:-1]):
        return None
    try:
        value = _json(line.decode("utf-8"))
    except (ValueError, RecursionError):
        return None
    return value if type(value) is dict else None


def _route(connection, message):
    return Route(connection, json.dumps(message, separators=(",", ":")).encode("ascii") + b"\n")


def _native_request(line):
    message = _object_line(line)
    if (message is None or message.keys() != {"id", "method", "params"}
            or message["method"] != "item/tool/call"):
        return None
    request_id = message["id"]
    if not ((type(request_id) is int and -(2**63) <= request_id < 2**63) or _label(request_id)):
        return None
    params = message["params"]
    required = {"threadId", "turnId", "callId", "tool", "arguments"}
    if (type(params) is not dict or not required <= params.keys()
            or params.keys() - required - {"namespace"} or params.get("namespace") is not None
            or not all(_label(params[key]) for key in ("threadId", "turnId", "callId", "tool"))):
        return None
    args = params["arguments"]
    if (type(args) is not dict or args.keys() != {"run", "ticket", "operation"}
            or not all(_label(value) for value in args.values())):
        return None
    return request_id, params, args


def _discovery_result(line, outbound_id):
    message = _object_line(line)
    if message is None:
        return "control.malformed_reply"
    response_id = message.get("id")
    if type(response_id) is not int or response_id != outbound_id:
        return "control.reply_id"
    if message.get("jsonrpc") != "2.0":
        return "remote.protocol"
    if message.keys() == {"jsonrpc", "id", "error"}:
        error = message["error"]
        if (type(error) is dict and {"code", "message"} <= error.keys()
                and not error.keys() - {"code", "message", "data"}
                and type(error["code"]) is int and type(error["message"]) is str):
            return "remote.rpc_error"
        return "remote.protocol"
    if message.keys() != {"jsonrpc", "id", "result"}:
        return "remote.protocol"
    result = message["result"]
    if type(result) is not dict or "content" not in result or result.keys() - {"content", "isError"}:
        return "remote.protocol"
    content = result["content"]
    is_error = result.get("isError", False)
    if type(content) is not list or type(is_error) is not bool:
        return "remote.protocol"
    if is_error:
        return "remote.tool_error"
    if len(content) != 1:
        return "remote.protocol"
    item = content[0]
    if (type(item) is not dict or item.keys() != {"type", "text"}
            or item["type"] != "text" or type(item["text"]) is not str):
        return "remote.protocol"
    try:
        data = _json(item["text"])
    except (ValueError, RecursionError):
        return "remote.protocol"
    if type(data) is not dict or data.keys() != {"studios"} or type(data["studios"]) is not list:
        return "remote.protocol"
    return "remote.nonempty" if data["studios"] else "discovery.empty"


class Gate:
    """Single-use pair of lane grants. Call serially from the owner supervisor."""

    def __init__(self, run: str, generation: int, deadline: int, a: Grant, b: Grant):
        if not _label(run) or not _natural(generation) or not _natural(deadline) or deadline == 0:
            raise ValueError("invalid run, generation or deadline")
        for grant in (a, b):
            if type(grant) is not Grant or type(grant.binding) is not Binding:
                raise ValueError("invalid lane grant")
            binding = grant.binding
            if (not all(_label(value) for value in (binding.owner, binding.root, binding.turn, grant.ticket))
                    or type(grant.outbound_id) is not int or not 0 < grant.outbound_id < 2**53):
                raise ValueError("invalid lane grant fields")
        connections = (a.binding.native, a.binding.remote, b.binding.native, b.binding.remote)
        if any(connection is None for connection in connections) or len({id(c) for c in connections}) != 4:
            raise ValueError("each lane requires distinct connection handles")
        if (a.ticket == b.ticket or a.outbound_id == b.outbound_id
                or a.binding.owner == b.binding.owner or a.binding.root == b.binding.root
                or a.binding.turn == b.binding.turn):
            raise ValueError("lane grants must be distinct")
        self._run = run
        self._generation = generation
        self._deadline = deadline
        self._lanes = (_Lane("A", a, deadline), _Lane("B", b, deadline))

    def _lane(self, origin, channel):
        return next((lane for lane in self._lanes if origin is getattr(lane.grant.binding, channel)), None)

    def _live_error(self, lane, live, now):
        if not _natural(now) or now < lane.seen_at:
            return "control.clock"
        lane.seen_at = now
        if type(live) is not Live:
            return "control.evidence"
        if live.revoked is not False:
            return "control.revoked"
        if live.coverage is not True:
            return "control.coverage"
        if live.guard is not True:
            return "control.guard"
        if live.phase != "admission":
            return "control.phase"
        if live.editor is not False or live.child is not False:
            return "control.scope"
        if (not _natural(live.valid_until)
                or now >= min(live.valid_until, lane.covered_until, self._deadline)
                or (lane.pending is not None and now >= lane.pending.expires)):
            return "control.expired"
        expected = lane.grant.binding
        actual = live.binding
        if (not _natural(live.generation) or live.generation != self._generation or live.run != self._run
                or type(actual) is not Binding or actual.native is not expected.native
                or actual.remote is not expected.remote or actual.owner != expected.owner
                or actual.root != expected.root or actual.turn != expected.turn):
            return "control.binding"
        if lane.pending is not None and live.call != lane.pending.call:
            return "control.call"
        lane.covered_until = live.valid_until
        return None

    def request(self, origin: object, line: bytes, live: Live | None, now: int) -> Outcome:
        """Accept one native tool call and return a dispatch to the bound MCP handle."""
        lane = self._lane(origin, "native")
        if lane is None:
            return Outcome("control.origin")
        if lane.consumed and lane.pending is None:
            return Outcome("control.closed")
        failure = self._live_error(lane, live, now)
        if failure:
            lane.seal()
            return Outcome(failure)
        if lane.pending is not None:
            return Outcome("control.pending")
        request = _native_request(line)
        if request is None:
            return Outcome("control.malformed_request")
        request_id, params, args = request
        grant = lane.grant
        binding = grant.binding
        if (params["threadId"] != binding.root or params["turnId"] != binding.turn
                or params["callId"] != live.call or params["tool"] != f"coa227_{lane.name.lower()}_step"
                or args != {"run": self._run, "ticket": grant.ticket, "operation": f"READY_{lane.name}"}):
            return Outcome("control.request_binding")
        lane.consumed = True
        lane.pending = _Pending(request_id, params["callId"], min(live.valid_until, self._deadline))
        return Outcome("discovery.dispatch", _route(binding.remote, {
            "jsonrpc": "2.0", "id": grant.outbound_id, "method": "tools/call",
            "params": {"name": "list_roblox_studios", "arguments": {}},
        }))

    def reply(self, origin: object, line: bytes, live: Live | None, now: int) -> Outcome:
        """Resolve only the pending call for this exact MCP connection."""
        lane = self._lane(origin, "remote")
        if lane is None:
            return Outcome("control.origin")
        pending = lane.pending
        if pending is None:
            lane.seal()
            return Outcome("control.unexpected_reply")
        failure = self._live_error(lane, live, now)
        lane.seal()
        if failure:
            return Outcome(failure)
        code = _discovery_result(line, lane.grant.outbound_id)
        receipt = _route(lane.grant.binding.native, {
            "id": pending.request_id,
            "result": {
                "success": code == "discovery.empty",
                "contentItems": [{"type": "inputText", "text": code}],
            },
        })
        return Outcome(code, receipt)

    def observe(self, native: object, live: Live | None, now: int) -> Outcome:
        """Apply an authority update or deadline check without a wire message."""
        lane = self._lane(native, "native")
        if lane is None:
            return Outcome("control.origin")
        if lane.consumed and lane.pending is None:
            return Outcome("control.closed")
        failure = self._live_error(lane, live, now)
        if failure:
            lane.seal()
            return Outcome(failure)
        return Outcome("control.current")
