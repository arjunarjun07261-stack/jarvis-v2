# JARVIS v2.0.0 — Aurora Neural Core (Flutter + Kotlin)

Upgraded v2.0.0 inspired by `jarvis-release.apk` (`com.privateagent.private_agent` v1.0.0), redesigned with:

- **Aurora Neural Hologram HUD (v2)**: Holographic AI interface with live `NEURAL INTERFACE` (`DATA STREAM` waveform) and `AI CORE SYSTEMS` telemetry panels, plus classic Arc Reactor (`cyan`/`gold`) and 3D Hologram Suit (`cyan`/`gold`/`purple`) styles.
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
