import json
import unittest
from dataclasses import replace

from owner_gate import Binding, Gate, Grant, Live


def line(value):
    return json.dumps(value).encode() + b"\n"


def native(lane="A", request_id=7, **arguments):
    return {
        "id": request_id,
        "method": "item/tool/call",
        "params": {
            "threadId": f"root-{lane}",
            "turnId": f"turn-{lane}",
            "callId": "call-1",
            "tool": f"coa227_{lane.lower()}_step",
            "arguments": {
                "run": "test-run",
                "ticket": f"test-ticket-{lane}",
                "operation": f"READY_{lane}",
                **arguments,
            },
        },
    }


def result(text='{"studios":[]}', **extra):
    return {"content": [{"type": "text", "text": text}], **extra}


def remote(outbound_id=101, **body):
    return {"jsonrpc": "2.0", "id": outbound_id, **(body or {"result": result()})}


class OwnerGateTests(unittest.TestCase):
    def setUp(self):
        self.a = Grant(Binding(object(), object(), "owner-A", "root-A", "turn-A"), "test-ticket-A", 101)
        self.b = Grant(Binding(object(), object(), "owner-B", "root-B", "turn-B"), "test-ticket-B", 102)
        self.live_a = self.live(self.a)
        self.live_b = self.live(self.b)
        self.gate = self.new_gate()

    @staticmethod
    def live(grant):
        return Live(grant.binding, "test-run", 9, "call-1", 80, "admission",
                    guard=True, coverage=True, revoked=False, editor=False, child=False)

    def new_gate(self, other=None):
        return Gate("test-run", 9, 90, self.a, self.b if other is None else other)

    def request(self, lane="A", message=None, live=None, now=10):
        grant, current = (self.a, self.live_a) if lane == "A" else (self.b, self.live_b)
        return self.gate.request(grant.binding.native, line(native(lane) if message is None else message),
                                 current if live is None else live, now)

    def reply(self, lane="A", message=None, live=None, now=20):
        grant, current = (self.a, self.live_a) if lane == "A" else (self.b, self.live_b)
        return self.gate.reply(grant.binding.remote, line(remote(grant.outbound_id) if message is None else message),
                               current if live is None else live, now)

    def assert_unrouted(self, outcome, code):
        self.assertEqual(outcome.code, code)
        self.assertIsNone(outcome.route)

    def assert_receipt(self, outcome, grant, request_id, code):
        self.assertEqual(outcome.code, code)
        self.assertIs(outcome.route.connection, grant.binding.native)
        self.assertEqual(json.loads(outcome.route.line), {
            "id": request_id,
            "result": {
                "success": code == "discovery.empty",
                "contentItems": [{"type": "inputText", "text": code}],
            },
        })

    def test_fixed_dispatch_and_bounded_receipt(self):
        for lane, grant, request_id in (("A", self.a, "native-id"), ("B", self.b, 7)):
            with self.subTest(lane=lane):
                message = native(lane, request_id)
                if lane == "B":
                    message["params"]["namespace"] = None
                dispatch = self.request(lane, message)
                self.assertEqual(dispatch.code, "discovery.dispatch")
                self.assertIs(dispatch.route.connection, grant.binding.remote)
                self.assertEqual(json.loads(dispatch.route.line), {
                    "jsonrpc": "2.0", "id": grant.outbound_id, "method": "tools/call",
                    "params": {"name": "list_roblox_studios", "arguments": {}},
                })
                self.assert_receipt(self.reply(lane), grant, request_id, "discovery.empty")

    def test_binding_rejects_channel_or_lane_aliases(self):
        for other in (
            replace(self.b, binding=replace(self.b.binding, remote=self.a.binding.native)),
            replace(self.b, binding=replace(self.b.binding, native=self.a.binding.native)),
            replace(self.b, binding=replace(self.b.binding, root=self.a.binding.root)),
            replace(self.b, binding=replace(self.b.binding, turn=self.a.binding.turn)),
            replace(self.b, binding=replace(self.b.binding, owner=self.a.binding.owner)),
            replace(self.b, ticket=self.a.ticket),
            replace(self.b, outbound_id=self.a.outbound_id),
            replace(self.b, outbound_id=True),
        ):
            with self.subTest():
                with self.assertRaises(ValueError):
                    self.new_gate(other)

    def test_native_exact_shapes_and_types(self):
        for patch in (
            {"extra": 1}, {"jsonrpc": "2.0"}, {"method": "tools/call"},
            {"id": True}, {"id": None}, {"id": 2**63}, {"id": ""},
            {"params": []}, {"params": {**native()["params"], "owner": "owner-A"}},
            {"params": {**native()["params"], "namespace": ""}},
        ):
            with self.subTest(patch=patch):
                self.assert_unrouted(self.request(message={**native(), **patch}), "control.malformed_request")
        for arguments in (
            None, [], {}, {"run": "", "ticket": "test-ticket-A", "operation": "READY_A"},
            {"run": "test-run", "ticket": 1, "operation": "READY_A"},
            {"run": "test-run", "ticket": "test-ticket-A", "operation": "READY_A", "path": "example"},
        ):
            with self.subTest(arguments=arguments):
                message = native()
                message["params"]["arguments"] = arguments
                self.assert_unrouted(self.request(message=message), "control.malformed_request")

    def test_jsonl_rejects_ambiguous_and_unbounded_input(self):
        proper = line(native())
        for invalid in (
            proper.rstrip(), proper + proper, proper.replace(b'"id": 7', b'"id": 7, "id": 7'),
            proper.replace(b'"operation": "READY_A"', b'"operation": "READY_A", "operation": "READY_A"'),
            proper.replace(b'"id": 7', b'"id": NaN'), b"\xff\n",
            b" " * 8192 + proper, b"[" * 1500 + b"]" * 1500 + b"\n", b"null\n",
            line(native(request_id="\ud800")),
        ):
            with self.subTest():
                self.assert_unrouted(self.gate.request(self.a.binding.native, invalid, self.live_a, 10),
                                     "control.malformed_request")

    def test_native_role_root_turn_run_ticket_and_call(self):
        for message in (
            native("B"), native(operation="READY_B"), native(operation="EDIT"),
            {**native(), "params": {**native()["params"], "tool": "coa227_b_step"}},
            {**native(), "params": {**native()["params"], "threadId": "child-A"}},
            {**native(), "params": {**native()["params"], "turnId": "previous-turn"}},
            {**native(), "params": {**native()["params"], "callId": "stale-call"}},
            native(run="old-run"), native(ticket="old-ticket"), native(ticket=self.b.ticket),
        ):
            with self.subTest(message=message):
                self.assert_unrouted(self.request(message=message), "control.request_binding")
        self.assert_unrouted(self.gate.request(self.a.binding.remote, line(native()), self.live_a, 10),
                             "control.origin")

    def test_no_dispatch_without_current_positive_evidence(self):
        for live, expected in (
            (None, "control.evidence"), (replace(self.live_a, generation=8), "control.binding"),
            (replace(self.live_a, run="old-run"), "control.binding"),
            (replace(self.live_a, binding=replace(self.a.binding, owner="wrong-owner")), "control.binding"),
            (replace(self.live_a, binding=replace(self.a.binding, turn="prior")), "control.binding"),
            (replace(self.live_a, binding=replace(self.a.binding, remote=object())), "control.binding"),
            (replace(self.live_a, phase="other"), "control.phase"),
            (replace(self.live_a, guard=False), "control.guard"),
            (replace(self.live_a, guard=1), "control.guard"),
            (replace(self.live_a, coverage=False), "control.coverage"),
            (replace(self.live_a, revoked=True), "control.revoked"),
            (replace(self.live_a, editor=True), "control.scope"),
            (replace(self.live_a, child=True), "control.scope"),
            (replace(self.live_a, valid_until=10), "control.expired"),
        ):
            with self.subTest(expected=expected):
                gate = self.new_gate()
                self.assert_unrouted(gate.request(self.a.binding.native, line(native()), live, 10), expected)
                self.assert_unrouted(gate.request(self.a.binding.native, line(native()), self.live_a, 11),
                                     "control.closed")

    def test_consumption_replay_no_second_pending_or_retry(self):
        self.assertEqual(self.request().code, "discovery.dispatch")
        self.assert_unrouted(self.request(), "control.pending")
        self.assert_unrouted(self.request(message=native(request_id=8)), "control.pending")
        self.assert_receipt(self.reply(), self.a, 7, "discovery.empty")
        self.assert_unrouted(self.request(now=21), "control.closed")
        self.assert_unrouted(self.reply(now=22), "control.unexpected_reply")

    def test_lanes_overlap_with_equal_native_ids_and_equal_call_ids(self):
        for first in ("A", "B"):
            with self.subTest(first=first):
                self.gate = self.new_gate()
                self.assertEqual(self.request("A").code, "discovery.dispatch")
                self.assertEqual(self.request("B").code, "discovery.dispatch")
                for lane in (first, "B" if first == "A" else "A"):
                    self.assert_receipt(self.reply(lane), self.a if lane == "A" else self.b,
                                        7, "discovery.empty")

    def test_crossed_and_unexpected_responses_seal_only_receiving_lane(self):
        self.assertEqual(self.request("A").code, "discovery.dispatch")
        self.assertEqual(self.request("B").code, "discovery.dispatch")
        self.assert_unrouted(self.gate.reply(self.a.binding.native, line(remote()), self.live_a, 20),
                             "control.origin")
        self.assert_receipt(self.reply("B", remote(101)), self.b, 7, "control.reply_id")
        self.assert_unrouted(self.reply("B", now=21), "control.unexpected_reply")
        self.assert_unrouted(self.request("B", now=22), "control.closed")
        self.assert_receipt(self.reply("A"), self.a, 7, "discovery.empty")

        self.gate = self.new_gate()
        self.assert_unrouted(self.reply(now=9), "control.unexpected_reply")
        self.assert_unrouted(self.request(), "control.closed")

    def test_loss_while_pending_is_terminal_even_if_evidence_recovers(self):
        for live, code in (
            (replace(self.live_a, revoked=True), "control.revoked"),
            (replace(self.live_a, coverage=False), "control.coverage"),
            (replace(self.live_a, guard=False), "control.guard"),
            (replace(self.live_a, generation=10), "control.binding"),
            (replace(self.live_a, call="another-call"), "control.call"),
        ):
            with self.subTest(code=code):
                self.gate = self.new_gate()
                self.assertEqual(self.request().code, "discovery.dispatch")
                self.assert_unrouted(self.gate.observe(self.a.binding.native, live, 15), code)
                self.assert_unrouted(self.reply(), "control.unexpected_reply")
                self.assert_unrouted(self.request(now=21), "control.closed")

    def test_reply_rechecks_live_binding_and_deadlines(self):
        for live, now, expected in (
            (replace(self.live_a, revoked=True), 20, "control.revoked"),
            (replace(self.live_a, coverage=False), 20, "control.coverage"),
            (replace(self.live_a, generation=8), 20, "control.binding"),
            (replace(self.live_a, binding=replace(self.a.binding, turn="replacement")), 20, "control.binding"),
            (replace(self.live_a, call=None), 20, "control.call"),
            (replace(self.live_a, valid_until=100), 80, "control.expired"),
            (self.live_a, 9, "control.clock"),
        ):
            with self.subTest(expected=expected):
                self.gate = self.new_gate()
                self.assertEqual(self.request().code, "discovery.dispatch")
                self.assert_unrouted(self.reply(live=live, now=now), expected)
                self.assert_unrouted(self.reply(now=81), "control.unexpected_reply")
        self.gate = self.new_gate()
        self.assert_unrouted(self.request(live=replace(self.live_a, valid_until=100), now=90),
                             "control.expired")

    def test_fresh_snapshot_cannot_cover_an_elapsed_observation_gap(self):
        native_origin = self.a.binding.native
        for pending in (False, True):
            with self.subTest(pending=pending):
                self.gate = self.new_gate()
                if pending:
                    self.assertEqual(self.request(now=4).code, "discovery.dispatch")
                self.assert_unrouted(
                    self.gate.observe(native_origin, replace(self.live_a, valid_until=8), 5),
                    "control.current",
                )
                outcome = self.reply(now=8) if pending else self.request(now=8)
                self.assert_unrouted(outcome, "control.expired")
                self.assert_unrouted(self.request(now=9), "control.closed")

    def test_overlapping_evidence_keeps_lane_current(self):
        native_origin = self.a.binding.native
        self.assert_unrouted(self.gate.observe(native_origin, replace(self.live_a, valid_until=10), 5),
                             "control.current")
        self.assert_unrouted(self.gate.observe(native_origin, self.live_a, 9), "control.current")
        self.assertEqual(self.request().code, "discovery.dispatch")
        self.assert_receipt(self.reply(), self.a, 7, "discovery.empty")

    def test_rpc_id_is_exact_and_unparseable_reply_has_no_success(self):
        for invalid, code in (
            (line(remote(True)), "control.reply_id"),
            (line(remote("101")), "control.reply_id"),
            (line(remote(101.0)), "control.reply_id"),
            (line({"jsonrpc": "2.0", "result": result()}), "control.reply_id"),
            (b'{"id":101,"id":101}\n', "control.malformed_reply"),
            (b"garbage\n", "control.malformed_reply"),
        ):
            with self.subTest(code=code):
                self.gate = self.new_gate()
                self.assertEqual(self.request().code, "discovery.dispatch")
                outcome = self.gate.reply(self.a.binding.remote, invalid, self.live_a, 20)
                self.assert_receipt(outcome, self.a, 7, code)
                self.assert_unrouted(self.reply(now=21), "control.unexpected_reply")

    def test_remote_errors_and_nonempty_or_ambiguous_results_are_terminal(self):
        for payload, code in (
            (remote(error={"code": -32000, "message": "untrusted detail"}), "remote.rpc_error"),
            (remote(result=result("untrusted detail", isError=True)), "remote.tool_error"),
            (remote(result=result('{"studios":[{"id":"untrusted"}]}')), "remote.nonempty"),
            (remote(result=result('{"studios":null}')), "remote.protocol"),
            (remote(result=result('{"studios":[],"studios":[]}')), "remote.protocol"),
            (remote(result=result('{"studios":[],"other":0}')), "remote.protocol"),
            (remote(result=result('[]')), "remote.protocol"),
            (remote(result=result(structuredContent={"studios": []})), "remote.protocol"),
            (remote(result=result(isError=0)), "remote.protocol"),
            (remote(result={"content": result()["content"] * 2}), "remote.protocol"),
            (remote(result=result(), error={"code": -1, "message": "ambiguous"}), "remote.protocol"),
            (remote(error={"code": True, "message": "malformed"}), "remote.protocol"),
            ({**remote(), "jsonrpc": "1.0"}, "remote.protocol"),
        ):
            with self.subTest(code=code):
                self.gate = self.new_gate()
                self.assertEqual(self.request().code, "discovery.dispatch")
                self.assert_receipt(self.reply(message=payload), self.a, 7, code)
                self.assert_unrouted(self.request(now=21), "control.closed")
                self.assert_unrouted(self.reply(now=22), "control.unexpected_reply")

    def test_explicit_nonerror_accepts_exact_empty_result(self):
        self.assertEqual(self.request().code, "discovery.dispatch")
        self.assert_receipt(self.reply(message=remote(result=result(isError=False))),
                            self.a, 7, "discovery.empty")


if __name__ == "__main__":
    unittest.main()
