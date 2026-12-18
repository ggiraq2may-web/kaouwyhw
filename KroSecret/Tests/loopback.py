"""Local-only test of the SDP adapter with two real Opus/DTLS/SRTP peers.
Uses synthetic audio. One receive slot suffices for a single remote peer.
"""

import asyncio
from unittest.mock import patch

from aiortc import (
    AudioStreamTrack,
    RTCBundlePolicy,
    RTCConfiguration,
    RTCPeerConnection,
    RTCSessionDescription,
)
from media import answer, offer_data


async def main():
    config = RTCConfiguration(iceServers=[], bundlePolicy=RTCBundlePolicy.MAX_BUNDLE)
    left, right = RTCPeerConnection(config), RTCPeerConnection(config)
    a = []
    b = []
    left.on("track", a.append)
    right.on("track", b.append)
    try:
        left.addTransceiver(AudioStreamTrack(), direction="sendonly")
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
        assert left.connectionState == right.connectionState == "connected"
        print("12 decoded 48 kHz frames in each direction over local WebRTC.")
    finally:
        await left.close()
        await right.close()


with patch("aioice.ice.get_host_addresses", return_value=["127.0.0.1"]):
    asyncio.run(main())
