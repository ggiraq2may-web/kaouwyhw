"""Local-only test of the SDP adapter with two real Opus/DTLS/SRTP peers.
Uses synthetic audio. One receive slot suffices for a single remote peer.
"""

import asyncio
import os
import subprocess
from array import array
from fractions import Fraction
from av import AudioFrame
from unittest.mock import patch

from aiortc import (
    AudioStreamTrack,
    RTCBundlePolicy,
    RTCConfiguration,
    RTCPeerConnection,
    RTCSessionDescription,
)
from media import answer, offer_data


class ProcessedTrack(AudioStreamTrack):
    def __init__(self, pcm):
        super().__init__()
        self.pcm = pcm
        self.offset = 0

    async def recv(self):
        await super().recv()  # pace at 20 ms
        frame = AudioFrame(format="s16", layout="mono", samples=960)
        frame.sample_rate = 48000
        frame.time_base = Fraction(1, 48000)
        frame.pts = self.offset
        start = 2 * self.offset % len(self.pcm)
        frame.planes[0].update(self.pcm[start:start + 1920])
        self.offset += 960
        return frame


async def main():
    config = RTCConfiguration(iceServers=[], bundlePolicy=RTCBundlePolicy.MAX_BUNDLE)
    left, right = RTCPeerConnection(config), RTCPeerConnection(config)
    a = []
    b = []
    left.on("track", a.append)
    right.on("track", b.append)
    try:
        binary = os.getenv("KRO_CAPTURE")
        track = AudioStreamTrack()
        if binary:
            pcm = subprocess.check_output([binary, "--pcm"])
            assert len(pcm) == 96000
            track = ProcessedTrack(pcm)
        left.addTransceiver(track, direction="sendonly")
        peaks = []
        left.addTransceiver("audio", direction="recvonly")
        await left.setLocalDescription(await left.createOffer())
        offer = left.localDescription.sdp
        await right.setRemoteDescription(left.localDescription)
        remote = right.getTransceivers()[1]
        remote.sender.replaceTrack(AudioStreamTrack())
        remote.direction = "sendonly"
        await right.setLocalDescription(await right.createAnswer())
        raw = right.localDescription.sdp
        tr = offer_data("m=audio " + raw.split("m=audio ")[2])
        src = tr.pop("ssrc")
        tr["fingerprints"][0]["setup"] = "active"
        tr["candidates"] = []
        for line in raw.splitlines():
            if line.startswith("a=candidate:"):
                fields = line.split(":", 1)[1].split()
                tr["candidates"].append(
                    dict(
                        zip(
                            [
                                "foundation",
                                "component",
                                "protocol",
                                "priority",
                                "ip",
                                "port",
                                "typ",
                                "type",
                            ],
                            fields,
                        )
                    )
                )
        adapted = answer(offer, dict(transport=tr), [src], 1).replace(
            "a=ice-lite\r\n", ""
        )
        await left.setRemoteDescription(
            RTCSessionDescription(type="answer", sdp=adapted)
        )
        for i in range(12):
            frames = await asyncio.wait_for(asyncio.gather(a[0].recv(), b[0].recv()), 5)
            assert all(f.sample_rate == 48000 and f.samples > 0 for f in frames)
            if binary:
                decoded = frames[1]
                samples = array("h", bytes(decoded.planes[0])[:2 * decoded.samples * len(decoded.layout.channels)])
                peaks.append(max(map(abs, samples)))
        if binary:
            # The source is only 1311 units before the rack. Reject silence or dry bypass.
            assert min(peaks[-5:]) > 2300, peaks
            print("Decoded processed signal peaks:", peaks[-5:])
        assert left.connectionState == right.connectionState == "connected"
        print("12 decoded 48 kHz frames in each direction over local WebRTC.")
    finally:
        await left.close()
        await right.close()


with patch("aioice.ice.get_host_addresses", return_value=["127.0.0.1"]):
    asyncio.run(main())
