"""Exercise real Telethon TL encoding with a deterministic in-memory peer."""

import datetime
import json
import unittest
from types import SimpleNamespace as NS

from media import MediaError, answer, offer_data
from telegram_voice import F, T, Voice, errors

FINGER = ":".join(["31"] * 32)
SDP = "v=0\r\n" + "".join(
    "m=audio 9 UDP/TLS/RTP/SAVPF 111\r\na=mid:%d\r\na=ice-ufrag:x567\r\na=ice-pwd:abcdefghijklmnopqrstuvwx\r\na=fingerprint:sha-256 %s\r\na=rtpmap:111 opus/48000/2\r\na=ssrc:4294967290 cname:mic\r\n"
    % (i, FINGER)
    for i in range(3)
)
TRANSPORT = dict(
    ufrag="x567",
    pwd="abcdefghijklmnopqrstuvwx",
    fingerprints=[dict(hash="sha-256", fingerprint=FINGER, setup="active")],
    candidates=[
        dict(
            foundation="1",
            ip="127.0.0.1",
            port=12000,
            priority="888",
            protocol="udp",
            type="host",
        )
    ],
)
CALL = T.InputGroupCall(321, 567)
ROOM = T.GroupCall(321, 567, 2, 10, 1)


def person(source, **opts):
    return T.GroupCallParticipant(
        T.PeerUser(abs(source)),
        datetime.datetime.now(datetime.timezone.utc),
        source,
        **opts,
    )


class Host:
    def __init__(self):
        self.events = []

    def emit(self, s):
        self.events.append(json.loads(s))

    def save(self, s):
        self.remember = s
        return True


class Peer:
    def __init__(self):
        self.calls = []
        self.session = NS(save=lambda: "session")
        self.users = [person(333)]

    async def __call__(self, req):
        self.calls.append(req)
        bytes(req)
        if isinstance(req, F.messages.GetFullChatRequest):
            return NS(full_chat=NS(call=CALL))
        if isinstance(req, F.phone.GetGroupCallRequest):
            return NS(call=ROOM, participants=self.users)
        if isinstance(req, F.phone.JoinGroupCallRequest):
            assert req.muted and req.video_stopped
            resp = T.UpdateGroupCallConnection(
                T.DataJSON(json.dumps(dict(transport=TRANSPORT)))
            )
            return NS(updates=[resp])
        return NS(updates=[])

    async def send_code_request(self, value):
        return NS(phone_code_hash="test")

    async def sign_in(self, **k):
        if "code" in k:
            raise errors.SessionPasswordNeededError(None)

    async def get_me(self):
        return NS(first_name="Example")

    async def iter_dialogs(self, **opts):
        yield NS(is_group=False, is_channel=False, entity=NS())
        yield NS(is_group=True, is_channel=False, entity=NS(call_active=False))
        yield NS(
            is_group=True,
            is_channel=False,
            id=-22,
            entity=NS(id=22, call_active=True),
            name="Studio",
        )

    async def log_out(self):
        return True

    async def disconnect(self):
        pass


class TestVoice(unittest.IsolatedAsyncioTestCase):
    def setUp(self):
        self.h = Host()
        self.v = Voice(self.h)
        self.peer = self.v.client = Peer()

    async def join(self):
        self.v.signed = True
        await self.v.list_rooms()
        await self.v.handle(dict(action="offer", room="-22", id=7, sdp=SDP))
        self.assertEqual(self.h.events[-1]["event"], "_answer")

    async def test_login_logic(self):
        await self.v.login("phone", "+1234567890")
        self.assertEqual(self.h.events[-1]["step"], "code")
        await self.v.login("code", "12345")
        self.assertEqual(self.h.events[-1]["step"], "password")
        await self.v.login("password", "unit-test")
        self.assertEqual(self.h.remember, "session")
        self.assertEqual(list(self.v.rooms), ["-22"])
        self.assertNotIn("unit-test", str(self.h.events))
        await self.v.logout()
        self.assertEqual(self.h.remember, "")

    async def test_mute_leave(self):
        await self.join()
        self.assertEqual(self.v.source, -6)
        self.assertIn("a=ssrc:333 ", self.h.events[-1]["sdp"])
        await self.v.handle(dict(action="mute", muted=False, id=7))
        self.assertFalse(self.h.events[-1]["muted"])
        self.v.merge([person(-6, is_self=True, muted=True, can_self_unmute=False)])
        self.assertTrue(self.v.locked)
        n = len(self.peer.calls)
        await self.v.mute(False)
        self.assertEqual(n, len(self.peer.calls))
        await self.v.handle(dict(action="leave", id=6))
        self.assertIsNotNone(self.v.call)
        await self.v.handle(dict(action="leave", id=7))
        self.assertIsNone(self.v.call)
        self.assertEqual(self.peer.calls[-1].source, -6)

    async def test_delayed_snapshot_does_not_remute(self):
        await self.join()
        revision = self.v.mic_revision
        await self.v.mute(False, request=12)
        self.v.merge([person(-6, is_self=True, muted=True, can_self_unmute=True),
                      person(456)], snapshot_revision=revision)
        self.assertFalse(self.v.muted_by_user)
        self.assertIn(456, self.v.slots)
        self.v.merge([person(-6, is_self=True, muted=True, can_self_unmute=False)])
        self.assertTrue(self.v.locked and self.v.muted_by_user)
        self.v.merge([person(-6, is_self=True, muted=False)], snapshot_revision=revision)
        self.assertTrue(self.v.locked)
        await self.v.leave()

    async def test_dynamic_speakers(self):
        await self.join()
        self.v.merge([person(333, left=True), person(-456)])
        self.v.respond(SDP)
        self.assertIn("a=ssrc:4294966840 ", self.h.events[-1]["sdp"])
        self.assertNotIn("a=ssrc:333 ", self.h.events[-1]["sdp"])
        await self.v.leave()

    async def test_stream_not_joined(self):
        self.v.signed = True
        await self.v.list_rooms()
        ROOM.rtmp_stream = True
        try:
            await self.v.handle(dict(action="offer", room="-22", id=8, sdp=SDP))
        finally:
            ROOM.rtmp_stream = False
        self.assertFalse(
            any(isinstance(x, F.phone.JoinGroupCallRequest) for x in self.peer.calls)
        )

    def test_transport(self):
        self.assertEqual(offer_data(SDP)["ssrc"], -6)
        for invalid in (
            dict(stream=True),
            dict(transport={**TRANSPORT, "pwd": "foo\r\na=sendrecv"}),
            dict(transport={**TRANSPORT, "candidates": []}),
        ):
            with self.assertRaises(MediaError):
                answer(SDP, invalid, [], 1)
        self.assertEqual(
            answer(SDP, dict(transport=TRANSPORT), [3, 4], 1).count("a=sendonly"), 2
        )
