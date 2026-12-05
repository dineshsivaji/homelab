# Backrest

Web view of the [Immich backup](../../backup/README.md): browse snapshots and restore files.
The dashboard's *Immich Backup* tile shows the result of the last nightly run.

- **Repo:** `stacks/backrest`
- **Live:** `/opt/backrest`

| Container | Access | Use |
|---|---|---|
| `backrest` | `127.0.0.1:9898`, `backup.home.example.com` | web interface |
| `backup-status` | dashboard network only | serves `status.json` |

## Deploy

Run the backup setup first, then:

```bash
sudo install -d -o "$USER" -g "$USER" /opt/backrest
cp stacks/backrest/docker-compose.yml /opt/backrest/
cd /opt/backrest && mkdir -p data config cache restore
printf 'PASSWORD_FILE=%s\nSTATUS_DIR=%s\n' "$HOME/.config/immich-backup/password" "$HOME/.local/state/immich-backup" > .env
docker compose up -d
```

The dashboard (`homepage`) must be running, as this joins its network.

## First visit

1. Create the instance ID and an admin user. Keep authentication on.
2. **Add Repo**, as an existing repository:
   - Repository URI: `/repos/immich`
   - Environment variable: `RESTIC_PASSWORD_FILE=/secrets/restic-password` (leave the password field empty)
   - Turn **off** its prune and check schedules.
3. Add no backup plans. The systemd timer does the backups.

## Notes

- Backrest's own history lists only what Backrest does. Nightly runs appear as snapshots;
  their log is `journalctl --user -u immich-backup`.
- It can read, restore and delete backups. Treat its login like the backup password.
