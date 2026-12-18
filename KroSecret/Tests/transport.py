"""Have Chromium validate a 25-section answer, then replace a speaker."""

import os

from media import answer, offer_data
from playwright.sync_api import sync_playwright
from test_telegram import TRANSPORT

with sync_playwright() as p:
    kwargs = {"executable_path": os.environ["CHROME"]} if os.getenv("CHROME") else {}
    b = p.chromium.launch(**kwargs)
    w = b.new_page()
    w.set_default_timeout(10000)
    offer = w.evaluate("""async()=>{
      const pc=window.pc=new RTCPeerConnection({iceServers:[],bundlePolicy:'max-bundle'});
      const ctx=window.ctx=new AudioContext();await ctx.resume();
      const osc=ctx.createOscillator(),d=ctx.createMediaStreamDestination();
      osc.connect(d);osc.start();
      pc.addTransceiver(d.stream.getTracks()[0],{direction:'sendonly'});
      for(let i=0;i<24;i++)pc.addTransceiver('audio',{direction:'recvonly'});
      await pc.setLocalDescription();
      return pc.localDescription.sdp;
    }""")
    assert offer_data(offer)["ssrc"]
    original = offer_data(offer)
    for rev, sources in enumerate(([321], [321, 456], [-555, 456]), 1):
        assert offer_data(offer)["ssrc"] == original["ssrc"]
        result = answer(offer, dict(transport=TRANSPORT), sources, rev)
        info = w.evaluate(
            """async sdp=>{
          await pc.setRemoteDescription({type:'answer',sdp});
          const count=pc.getTransceivers().filter(t=>t.currentDirection==='recvonly').length;
          const state=pc.signalingState;
          await pc.setLocalDescription();
          return [state,count,pc.localDescription.sdp];
        }""",
            result,
        )
        assert info[:2] == ["stable", len(sources)]
        offer = info[-1]
    b.close()
    print("3 Chromium WebRTC negotiations with 24 receive slots passed.")
