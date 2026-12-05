# Voice stack (Wyoming)

Speech-to-text and text-to-speech for Home Assistant and the voice assistant.

- **Live:** `/opt/voice-assistant/voice-stack`

| Container | Port | Use |
|---|---|---|
| `wyoming-whisper` | 10300 | main speech-to-text (`base-int8`) |
| `wyoming-whisper-small` | 127.0.0.1:10301 | second check for the wake phrase (`small-int8`) |
| `wyoming-piper` | 10200 | text-to-speech |

Models are cached in `whisper-data/` and `piper-data/` (not in git).

```bash
cd /opt/voice-assistant/voice-stack && docker compose up -d
```

In Home Assistant, add each through the Wyoming Protocol integration.
