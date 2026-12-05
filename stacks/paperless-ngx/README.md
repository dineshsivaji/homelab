# Paperless-ngx

Document scanning, OCR and search.

- **Repo:** `stacks/paperless-ngx`
- **Live:** `/opt/paperless-ngx`

## Services

| Container | Image | Access |
|---|---|---|
| `paperless-webserver` | `ghcr.io/paperless-ngx/paperless-ngx:latest` | port 8000, `docs.home.example.com` |
| `paperless-db` | `postgres:16-alpine` | internal |
| `paperless-redis` | `redis:7-alpine` | internal |

## Data

Documents under `/mnt/storage/corex-mini-pc-data/paperless-ngx/`. The database is the Docker volume `paperless-ngx_pgdata`. Back up both together.

## Configuration

Real values live in `/opt/paperless-ngx/.env` (mode 600), never in git. Names (see `.env.example`):

- `POSTGRES_PASSWORD`
- `PAPERLESS_DBPASS`
- `PAPERLESS_ADMIN_USER`
- `PAPERLESS_ADMIN_PASSWORD`

## Deploy

```bash
./deploy.sh diff -v stacks/paperless-ngx     # review first
sudo cp stacks/paperless-ngx/docker-compose.yml /opt/paperless-ngx/
cd /opt/paperless-ngx && docker compose config -q && docker compose up -d
```

## Notes

- `POSTGRES_PASSWORD` and `PAPERLESS_DBPASS` must match. Changing them does not change an existing database.
- `PAPERLESS_CSRF_TRUSTED_ORIGINS` allows logins through the HTTPS name.
