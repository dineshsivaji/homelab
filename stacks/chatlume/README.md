# Chatlume

Viewer for exported WhatsApp and Instagram chats.

- **Repo:** `stacks/chatlume`
- **Live:** `/opt/chatlume`

## Services

| Container | Image | Access |
|---|---|---|
| `chatlume` | `nginx:alpine` | port 6060, `chat.home.example.com` |
| `chatlume-api` | `python:3.12-alpine` | internal, port 8000 |

## Data

Exported chats in `chats/`, mounted read-only.

## Configuration

No `.env` file is needed.

## Deploy

```bash
./deploy.sh diff -v stacks/chatlume     # review first
sudo cp stacks/chatlume/docker-compose.yml /opt/chatlume/
cd /opt/chatlume && docker compose config -q && docker compose up -d
```

## Notes

- The app files, `server.py` and `nginx.conf` live only in `/opt/chatlume`; only the compose file is tracked.
