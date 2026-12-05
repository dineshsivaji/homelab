# ESP32 WebREPL

Container that runs `webrepl_cli.py` against the ESP32 at `192.168.1.32`.

- **Live:** `/opt/esp32-webrepl`
- **Container:** `esp32-webrepl-webrepl-1` (built from `Dockerfile`)
- **`.env`:** `WEBREPL_PASSWORD`

```bash
cd /opt/esp32-webrepl && docker compose up -d --build
docker compose logs -f
```

Use a strong password.
