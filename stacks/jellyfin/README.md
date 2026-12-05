# Jellyfin

Movies, TV and music server.

- **Repo:** `stacks/jellyfin`
- **Live:** `/opt/jellyfin`

## Services

| Container | Image | Access |
|---|---|---|
| `jellyfin` | `jellyfin/jellyfin:latest` | host network, port 8096, `media.home.example.com` |

## Data

`config/` and `cache/` in the live folder. Media is mounted read-only from `/data/media`.

## Configuration

No `.env` file is needed.

## Deploy

```bash
./deploy.sh diff -v stacks/jellyfin     # review first
sudo cp stacks/jellyfin/docker-compose.yml /opt/jellyfin/
cd /opt/jellyfin && docker compose config -q && docker compose up -d
```

## Notes

- Uses `/dev/dri` for hardware acceleration.
