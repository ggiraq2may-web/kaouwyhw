"""Bridge between a Unified Plan audio offer and Telegram group voice JSON.

The first media section is the local microphone. Each later one is a separate
receive slot. No remote SDP blob is executed or blindly concatenated.
"""

import ipaddress
import re


class MediaError(ValueError):
    pass


def check(ok):
    if not ok:
        raise MediaError("Unsupported voice transport")


def match(value, pattern):
    v = str(value)
    check(re.fullmatch(pattern, v) is not None)
    return v


def sdp_field(section, key):
    m = re.search("^a=" + re.escape(key) + r":([^\r\n]+)", section, re.M)
    check(m)
    return m.group(1)


def offer_data(sdp):
    first = sdp.split("m=audio ")[1]
    ufrag = sdp_field(sdp, "ice-ufrag")
    pwd = sdp_field(sdp, "ice-pwd")
    algo, fp = sdp_field(sdp, "fingerprint").split()
    source = int(sdp_field(first, "ssrc").split()[0])
    check(0 < source < 2**32)
    return dict(
        ufrag=ufrag,
        pwd=pwd,
        ssrc=source if source < 2**31 else source - 2**32,
        fingerprints=[dict(hash=algo, fingerprint=fp, setup="passive")],
    )


def candidate(c):
    address = ipaddress.ip_address(str(c["ip"]))
    check(
        not address.is_unspecified
        and not address.is_multicast
        and "%" not in str(address)
    )
    port = int(c["port"])
    check(0 < port < 65536)
    proto = match(c["protocol"].lower(), "udp|tcp")
    kind = match(c["type"], "host|srflx|prflx|relay")
    part = match(c.get("component", 1), "1|2")
    foundation = match(c["foundation"], r"[a-zA-Z0-9+/]{1,32}")
    priority = match(c["priority"], r"[0-9]{1,10}")
    tcp = (
        ""
        if proto == "udp"
        else " tcptype " + match(c.get("tcptype", "passive"), "passive|active|so")
    )
    return f"a=candidate:{foundation} {part} {proto} {priority} {address} {port} typ {kind}{tcp} generation 0"


def answer(sdp, response, slots, revision):
    check(not response.get("stream") and not response.get("rtmp"))
    tr = response["transport"]
    user = match(tr["ufrag"], r"[A-Za-z0-9+/=_-]{1,256}")
    pwd = match(tr["pwd"], r"[A-Za-z0-9+/=_-]{1,256}")
    fp = next(v for v in tr["fingerprints"] if v["hash"] == "sha-256")
    fingerprint = match(fp["fingerprint"], r"(?:[0-9a-fA-F]{2}:){31}[A-Fa-f0-9]{2}")
    role = match(fp.get("setup", "active"), "active|passive|actpass")
    if role == "actpass":
        role = "active"
    candidates = [
        candidate(c) for c in tr["candidates"][:32] if int(c.get("component", 1)) == 1
    ]
    check(candidates)
    sections = sdp.split("m=audio ")[1:]
    check(sections)
    mids = [match(sdp_field(m, "mid"), r"[\w-]{1,24}") for m in sections]
    lines = [
        "v=0",
        f"o=- 928411 {int(revision)} IN IP4 0.0.0.0",
        "s=-",
        "t=0 0",
        "a=ice-lite",
        "a=group:BUNDLE " + " ".join(mids),
        "a=msid-semantic: WMS *",
    ]
    audio = response.get("audio", {})
    payloads = audio.get("payload-types", [])
    for i, m in enumerate(sections):
        opus = re.search(r"^a=rtpmap:(\d+) opus/48000/2\s*$", m, re.I | re.M)
        check(opus)
        pt = opus.group(1)
        if payloads:
            check(
                any(
                    str(p["id"]) == pt and p["name"].lower() == "opus" for p in payloads
                )
            )
        source = int(slots[i - 1]) & 0xFFFFFFFF if i and i <= len(slots) else 0
        direction = "recvonly" if i == 0 else ("sendonly" if source else "inactive")
        lines.extend(
            [
                f"m=audio 9 UDP/TLS/RTP/SAVPF {pt}",
                "c=IN IP4 0.0.0.0",
                "a=mid:" + mids[i],
                "a=" + direction,
                "a=rtcp-mux",
                "a=ice-ufrag:" + user,
                "a=ice-pwd:" + pwd,
                "a=fingerprint:sha-256 " + fingerprint,
                "a=setup:" + role,
                f"a=rtpmap:{pt} opus/48000/2",
                f"a=fmtp:{pt} minptime=10;useinbandfec=1;maxaveragebitrate=64000",
            ]
        )
        if i == 0:
            lines.extend(candidates + ["a=end-of-candidates"])
        offered = set(re.findall(r"^a=extmap:(\d+)(?:/\w+)? (\S+)", m, re.M))
        used = set()
        for ext in audio.get("rtp-hdrexts", []):
            num, uri = str(ext["id"]), str(ext["uri"])
            if (num, uri) in offered and num not in used:
                lines.append("a=extmap:" + num + " " + uri)
                used.add(num)
        if source:
            lines.extend(
                [
                    f"a=msid:remote{source} track{source}",
                    f"a=ssrc:{source} cname:remote{source}",
                    f"a=ssrc:{source} msid:remote{source} track{source}",
                ]
            )
    return "\r\n".join(lines) + "\r\n"
