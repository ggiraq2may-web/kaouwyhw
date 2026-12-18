# Verification record

The project was prepared on Linux. No Apple SDK, signing team, physical iPhone, personal account, or Discord partner binary was used. The checks below are local.

| Area | Verified |
|---|---|
| DSP | C++17, 15 rooms at 8, 16, 32, 44.1, 48 and 96 kHz, impulse response, resetting, bypass, non-finite samples, output ceiling, full-chain stress and block-size invariance |
| Capture | Silent startup, interleaved sample processing and clearing pre-mute tails |
| Telegram | Five tests with Telethon 1.46.0 types and a simulated peer. Checks phone and 2FA state transitions, room filtering, participant changes, mute restrictions, signed SSRC, leave, RTMP rejection and invalid transport data |
| Real local transport | Two aiortc peers on loopback using the SDP adapter. Each decoded 12 synthetic 48 kHz audio frames over DTLS/SRTP. Both peers use full ICE, so the ICE-lite marker is removed for that test |
| SDP compatibility | Chromium accepted three negotiations including speaker changes across 24 receive slots |
| UI | Browser at 375×667, 375×812, 390×844, 393×852, 402×874, 414×896 and 430×932 with simulated insets. The standalone HTML used synthetic microphone input. A simulated iOS message bridge exercised the call controls |
| Build inputs | Parsed the project, checked target and resources, both runtime slices, expected Python extension modules, icon and microphone usage description. Native syntax checked using temporary platform declarations, the bundled WebRTC headers and SDK declaration checks. Apple compilation and linking remain unverified |

## XP 1.1 verification

The new suite runs the same C++ engine linked by the capture path. Tests/Reference contains numeric observations taken in a memory-isolated instruction emulator from selected audio math functions with standard math equivalents. It contains no executable reference code. These observations do not represent the Windows plug-in host, entire plug-ins, or a live mobile call. Tests/measured.cpp replays the checks. The maximum errors below are absolute differences before shared compression and output limiting on the Linux test build.

| Stage | Scope | Observations | Largest difference |
|---|---|---:|---:|
| Silver | 48 kHz mono wet impulse, first 300 ms for all 15 presets | 216,000 | 7.46 × 10⁻⁹ or less |
| AMPER | Neutral tone, unit gain at both stages, fixed test waveform across ten rates | 12,000 | 2.34 × 10⁻¹¹ or less |
| BuzzCut | Clipping loop, 0.75 ceiling and unity gain without oversampling | 1,025 | 0 |
| ClipShifter | Fixed threshold path at 1× with selected gains, symmetry and amounts | 3,510 | 0 |
| Clipmax | Three curves with auto compensation on and off, four pre gains and three ceilings | 4,680 | 0 |
| Boogex and CRTIV | Direct impulses against the 61 cabinet and 8 tape response arrays at their original rates. This checks FIR playback only | 69 full responses | 2.99 × 10⁻⁸ or less |

- Tests/spillover.cpp switches a send to maximum for 96 samples and back to zero, including cases before the earliest reflection. A reference keeps the send high. It checks the old tail, a new dry sound, and the absence of hidden playback on re-opening. All 45 combinations passed. Separate delay has a maximum send of 80%.
- Tests/chain.cpp runs ten switches, simultaneous AMP and Silver, the whole chain across 8–96 kHz, arbitrary 173-frame blocks, maximum gain, bypass and privacy on mute. The chain test also passed AddressSanitizer and UndefinedBehaviorSanitizer in the Linux environment.
- Tests/interface.py checks the momentary press and release outside the control, input gain, all six module toggles and saving a mix. The sample player continues to render while moving the reverb send. The test also covers two mic mode readings, mock app lobby actions, sharing the invitation, listening level, Discord channel link and restoring 13-value legacy settings.
- The private Discord SDK framework and developer ID must be supplied for a real connection. Both compile-time branches were parsed with temporary platform declarations. This is a syntax check only. Live Telegram acceptance, Discord media callbacks, system microphone modes and audio performance on a physical phone still require a signed device build.
- Tools/tail_demo.cpp renders seven seconds of float PCM at 48 kHz. The first note is dry, the second is sent at 100% for 200 ms, the third arrives after the send has returned to zero. The old tail continues.

### Reproduce locally

With a C++17 compiler and Python 3.12 or newer, run these commands from the project root. The test environment is separate from the runtime included in the app.

```sh
python3 -m venv .venv
source .venv/bin/activate
python3 -m pip install -r Tests/requirements.txt
python3 -m playwright install chromium
bash Tools/test.sh
```

Set CHROME to a Chromium executable if needed. The interface test never uses a real microphone. The preview builder writes KroSecret-XP-Preview.html one directory above the project. The included Web/engine.js is prebuilt. After editing Core/Rack.hpp, use Tools/wasm.sh with clang++ and wasm-ld or set ZIG to a Zig 0.14.1 executable. Run Tools/tables.py after editing the presets, then rebuild WebAssembly.

### Device acceptance checks still required

Build with Xcode. Test a private room with two consenting accounts. Compare original audio, a short reverb and Concert Hall from the listener’s device. Test first join muted, permission denial, muted-by-admin state, later speakers, Bluetooth routing, screen lock, interruptions, reconnecting manually, and logout. Repeat with two Discord SDK clients using the same lobby secret if approved. Do not assume callback behavior, background stability, achievable latency, or Apple distribution approval from the local checks.
