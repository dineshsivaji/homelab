# Kokoro TTS

Text-to-speech on the CPU, used by the voice assistant.

- **Live:** `/opt/voice-assistant/kokoro`
- **Container:** `kokoro-tts` (`ghcr.io/remsky/kokoro-fastapi-cpu`), `127.0.0.1:8880`
- **Test page:** `web/index.html`, served by Caddy at `https://tts.home.example.com`

```bash
cd /opt/voice-assistant/kokoro && docker compose up -d
curl -s http://127.0.0.1:8880/v1/audio/voices
```
