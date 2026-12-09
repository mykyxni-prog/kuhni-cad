# Offline AI voice prototype

This is an isolated experiment. The production `main` branch is not changed.

## What this prototype does
- The experimental page is a copy of the current furniture CAD page.
- The browser records microphone audio and sends it only to `127.0.0.1`.
- Local faster-whisper transcribes Russian speech.
- A local Ollama model interprets the request using the current scene snapshot.
- A narrow JavaScript adapter executes only explicitly supported CAD actions.

## First-time setup (per computer)
Requirements: Windows 10/11 x64, Python 3.11 x64, Ollama, microphone.
1. Install Ollama: https://ollama.com/download
2. Run `install.ps1` in this folder. It installs the Python environment and downloads `qwen2.5:3b`.
3. First startup downloads the Whisper `small` model automatically. This requires internet once.
4. Run `start.ps1`. Keep its window open (this starts local Whisper and the API bridge).
5. In a second PowerShell window run `serve-page.ps1`, then open `http://127.0.0.1:8000/voice-preview.html`. Allow microphone access.

After all models and packages have been downloaded, speech recognition and AI interpretation run locally and do not send audio or project data to cloud services. Each PC needs its own one-time setup and model downloads. Note: this first prototype still loads Three.js and a few existing CAD libraries from public CDNs, so the 3D page itself needs internet; making the entire CAD app fully offline is a separate next step. The 3B model is a baseline; a stronger PC can later use a larger local model.

## Current safe action set
Create common modules, select a part, resize a selected module or part, duplicate, rotate, add a shelf, add a facade. Complex repositioning, hinge logic, full parametric cabinet redesign, and deletion are deliberately not exposed yet.

## Notes
- This is a prototype, not a finished production feature.
- No audio is sent to a cloud API by this code.
- The local bridge listens only on 127.0.0.1.
- The preview is served from localhost so microphone access and local bridge permissions are simpler.
