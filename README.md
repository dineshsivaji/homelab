# homelab

A self-hosted home server on a single mini PC: power-cut-safe shutdown, a local-speech voice
assistant, and Docker stacks behind LAN-only HTTPS.

```mermaid
flowchart LR
  subgraph Power
    ESP[ESP32 beacon on mains] -. ping .-> D[power daemon]
    D --> T[Smart plug countdown]
    D --> N[(NATS JetStream)] --> W[WhatsApp alert]
  end
  subgraph Voice
    P[Phone / ESP32 board] --> A[voice API] --> STT[Whisper]
    A --> LLM[ChatGPT in a browser]
    A --> TTS[Kokoro / Piper] --> S[Speaker]
  end
  B[Browser on the LAN] --> C[Caddy HTTPS] --> Apps[Dashboard and apps]
```

**Setting up a new machine?** Start with [GETTING-STARTED.md](GETTING-STARTED.md).

## Highlights

- **[Power-cut handling](tapo-power-automation/README.md):** detects a grid failure, sends an alert, then shuts down cleanly.
- **[Voice assistant](stacks/voice-assistant/README.md):** speech recognition and speech output run locally.
  Answers come from the ChatGPT website through browser automation; check the provider's terms before using this.
- **[LAN-only HTTPS](stacks/caddy/README.md):** real certificates through DNS validation, no inbound ports.
- **Config management:** `./deploy.sh diff` shows where the repo and the live files differ.

## Layout

| Folder | Contents |
|---|---|
| `stacks/` | One folder per Docker Compose stack, mirroring `/opt/<name>` |
| `tapo-power-automation/` | Power daemon, ESP32 firmware and tests |
| `homeassistant/` | Home Assistant configuration and automations |
| `nats/` | Notification queue; its WhatsApp consumer is in [whatsapp-server-api](https://github.com/dineshsivaji/whatsapp-server-api) |
| `backup/` | Nightly versioned photo backup with restic |
| `storage-wait/` | Start Docker only after the data disk is mounted |
| `hdd-auto-turn-on/`, `esp32-webrepl/` | ESP32 helpers |
| `tools/` | Drift check |

## Using it

This is one person's setup, shared as a reference. Replace `example.com`, `youruser`, the
`192.168.x.x` addresses and the drive IDs with your own. Copy each `.env.example` to `.env`, fill it
in and never commit it.

## Licence

MIT, see [LICENSE](LICENSE).
