# JARVIS v2.1.0 — Aurora Live HUD & Neural Core (Flutter + Kotlin)

Upgraded v2.1.0 inspired by `jarvis-release.apk` (`com.privateagent.private_agent`) with full-screen reference holographic UI:

- **Aurora Live HUD Portrait (v2.1)**: Full-screen 9:16 dark cyan futuristic AI assistant stage with floating translucent cyan glass telemetry cards (`JARVIS` spectrum/area wave, dual wave + 3 mini ring dials, `AI CORE` rotating radar, oscilloscope) and full-width bottom `JARVIS` audio-reactive equalizer waveform, plus classic v2.0 Hologram, Arc Reactor, and 3D Suit styles.
- **Bilingual Telugu & English Voice + UI**:
  - Full Telugu UI (`తెలుగు`) & English switcher
  - Speech-to-Text in `te-IN`, `en-IN`, `en-US`, `en-GB`, `hi-IN`
  - Microsoft Edge Neural TTS with **`te-IN-ShrutiNeural`** (Female), **`te-IN-MohanNeural`** (Male), `en-IN-NeerjaNeural`, `en-GB-RyanNeural`, `en-IE-EmilyNeural`, `hi-IN-SwaraNeural`, and offline `flutter_tts` fallback.
- **Multi-Provider Streaming AI + Hermes Self-Evolution**: Gemini, OpenAI, DeepSeek, OpenRouter, NVIDIA NIM, Local Ollama (`127.0.0.1:11434/v1`), and Custom OpenAI-compatible endpoints with editable `SOUL.md`, `USER.md`, `AGENT.md`.
- **Android Native Automation & Cyber Defense**:
  - `AgentAccessibilityService` (`dumpScreen`, `tap`, `swipe`, `inputText`, `takeScreenshot`, Macro Recorder)
  - `JarvisVoiceService` foreground wake-word listener
  - `InboxNotificationListenerService`, `Shizuku` bridge, Floating Copilot overlay (`flutter_overlay_window`)
  - **Sentry Watchdog** (motion detection + alarm + front-camera photo to Telegram), **Code Black** deceptive lockout (`Override Alpha` / PIN), Airspace & ISS Radar, Network Audit, Polyglot Diplomat, Optical HUD Solver.

## Build APK Automatically via GitHub Actions

1. Create a GitHub repository and push this folder (`jarvis-v2`) to `main` (or `master`).
2. Open the **Actions** tab → **Build JARVIS v2 APK** (auto-runs on push or click **Run workflow**).
3. Download **`jarvis-v2-release-apk`** from workflow artifacts (`app-release.apk` or `app-arm64-v8a-release.apk`).
