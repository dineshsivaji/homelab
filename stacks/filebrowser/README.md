# FileBrowser Quantum

Web file manager.

- **Repo:** `stacks/filebrowser`
- **Live:** `/opt/filebrowser`

## Services

| Container | Image | Access |
|---|---|---|
| `filebrowser-quantum` | `gtstef/filebrowser:stable` | port 8080, `files.home.example.com` |

## Data

Settings in `data/`.

## Configuration

Real values live in `/opt/filebrowser/.env` (mode 600), never in git. Names (see `.env.example`):

- `FILEBROWSER_ADMIN_PASSWORD`

## Deploy

```bash
./deploy.sh diff -v stacks/filebrowser     # review first
sudo cp stacks/filebrowser/docker-compose.yml /opt/filebrowser/
cd /opt/filebrowser && docker compose config -q && docker compose up -d
```

## Notes

- Mount only the folders you need to browse, read-only where possible. The compose file here mounts broad paths; narrow them for your setup.
