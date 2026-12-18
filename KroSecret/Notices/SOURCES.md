# Bundled components

KroSecret application code and interface credit — Dev @krofullpower. Third-party components remain subject to their respective licenses.

| Component | Origin |
|---|---|
| Telethon 1.46.0, pyaes 1.6.1, rsa 4.9.1 and pyasn1 0.6.5 | PyPI pure Python packages, with corresponding notices in this directory |
| CPython 3.14.11 | [BeeWare Python-Apple-support 3.14-b15](https://github.com/beeware/Python-Apple-support/releases/tag/3.14-b15). Original iOS support archive SHA-256 543c275cf92687e6a89d11e30ffe864ce2cddfd66329103d692dc7aec2fb1a47. Omitted the testbed, CPython test package and redundant development symlinks. Normalized the digit pattern in the bundled build helper for portable grep |
| LiveKitWebRTC 150.7871.10 | [Release](https://github.com/livekit/webrtc-xcframework/releases/tag/150.7871.10). Original archive SHA-256 8a521ec9ce843b143310c92260077717d3ddb4df82c21f3d99da92c455b7dd60. Only iOS device and simulator framework slices retained, unmodified binaries. Removed symbol archives and other platforms from the XCFramework manifest |
| Preset data | Owner-provided KroSecret console, unpacked Windows executable SHA-256 89cb926e1689d87202324949d4743b2da93d551ff8972ec323649334974b46cc. No Windows executable, publisher certificate or protection mechanism is included |
| Discord | Optional developer-provided Social SDK. No Discord SDK binary or implementation is redistributed |

The development tools and test-only browser or aiortc dependencies are not linked into the iPhone application.
