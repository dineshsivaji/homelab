# Homepage, Glances and Scrutiny

Dashboard, system monitor and drive health.

- **Repo:** `stacks/homepage`
- **Live:** `/opt/homepage`

## Services

| Container | Image | Access |
|---|---|---|
| `homepage` | `ghcr.io/gethomepage/homepage:latest` | port 3000, `home.example.com` |
| `glances` | `nicolargo/glances:latest-full` | `127.0.0.1:61208`, `monitor.home.example.com` |
| `scrutiny` | `ghcr.io/analogj/scrutiny:master-omnibus` | `127.0.0.1:8086`, `drives.home.example.com` |

## Data

Dashboard YAML in `config/` (tracked here). Drive history in `scrutiny/`.

## Configuration

Real values live in `/opt/homepage/.env` (mode 600), never in git. Names (see `.env.example`):

- `HOMEPAGE_VAR_IMMICH_KEY`

## Deploy

```bash
./deploy.sh diff -v homepage
cp stacks/homepage/docker-compose.yml /opt/homepage/
cp stacks/homepage/config/*.yaml /opt/homepage/config/
cd /opt/homepage && docker compose up -d
```

## Notes

- Add a service: an entry in `config/services.yaml` and a name in `stacks/caddy/Caddyfile`.
- Keys go in `.env` as `HOMEPAGE_VAR_*` and are referenced as `{{HOMEPAGE_VAR_NAME}}`.
- Scrutiny is privileged, and Homepage and Glances can read the Docker socket.
