# Dockhand

Docker management web UI.

- **Repo:** `stacks/dockhand`
- **Live:** `/opt/dockhand`

## Services

| Container | Image | Access |
|---|---|---|
| `dockhand` | `fnsys/dockhand:latest` | `127.0.0.1:3003`, `docker.home.example.com` |

## Data

Docker volume `dockhand_data`.

## Configuration

No `.env` file is needed.

## Deploy

```bash
./deploy.sh diff -v stacks/dockhand     # review first
sudo cp stacks/dockhand/docker-compose.yml /opt/dockhand/
cd /opt/dockhand && docker compose config -q && docker compose up -d
```

## Notes

- Has write access to the Docker socket, which is effectively root. Authentication is off on a new install:
  enable it under Settings before using it.
