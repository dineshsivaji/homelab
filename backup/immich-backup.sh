#!/usr/bin/env bash
# Versioned backup of the Immich originals and database dumps with restic.
#   immich-backup.sh            back up, apply retention, check on Sundays
#   immich-backup.sh snapshots  any other arguments are passed to restic
# Settings: ~/.config/immich-backup/env (see backup.env.example). Reads the source only.
set -euo pipefail

CONFIG="${IMMICH_BACKUP_CONFIG:-$HOME/.config/immich-backup/env}"
[ -r "$CONFIG" ] || { echo "missing $CONFIG (run backup/setup.sh)" >&2; exit 1; }
set -a; . "$CONFIG"; set +a
: "${SOURCE:?}" "${DEST_MOUNT:?}" "${RESTIC_REPOSITORY:?}" "${RESTIC_PASSWORD_FILE:?}"
NOTIFY_PYTHON="${NOTIFY_PYTHON:-/opt/power-daemon/.venv/bin/python}"
NATS_URL="${NATS_URL:-nats://127.0.0.1:4222}"
MAX_DUMP_AGE_HOURS="${MAX_DUMP_AGE_HOURS:-48}"
STATUS_FILE="${STATUS_FILE:-$HOME/.local/state/immich-backup/status.json}"

# Small status record for the dashboard. last_success survives later failures.
# $1 = RUNNING | OK | FAILED; with OK, the latest snapshot JSON is read from stdin.
write_status() {
    mkdir -p "$(dirname "$STATUS_FILE")" && chmod 755 "$(dirname "$STATUS_FILE")"
    python3 -c '
import datetime, json, os, sys
path, result = sys.argv[1], sys.argv[2]
try:
    data = json.load(open(path))
except (OSError, ValueError):
    data = {}
now = datetime.datetime.now().astimezone().isoformat(timespec="seconds")
data.update(result=result, updated=now)
if result == "OK":
    summary = json.load(sys.stdin)[-1].get("summary", {})
    data.update(last_success=now, added_bytes=summary.get("data_added_packed", 0),
                new_files=summary.get("files_new", 0), total_files=summary.get("total_files_processed", 0))
with open(path + ".tmp", "w") as f:
    json.dump(data, f)
os.chmod(path + ".tmp", 0o644)
os.replace(path + ".tmp", path)
' "$STATUS_FILE" "$1" || echo "status file not written" >&2
}

# WhatsApp alert through NATS. An empty "to" means the server's default group.
notify() {
    [ -x "$NOTIFY_PYTHON" ] || return 0
    timeout 20 "$NOTIFY_PYTHON" - "$NATS_URL" "$1" <<'PY' || echo "alert could not be sent" >&2
import asyncio, json, sys, nats
async def main():
    nc = await nats.connect(sys.argv[1], connect_timeout=5, allow_reconnect=False)
    await nc.jetstream().publish("notify.whatsapp", json.dumps({"to": "", "text": sys.argv[2]}).encode())
    await nc.close()
asyncio.run(main())
PY
}

# Never write to the system disk because the backup drive is missing.
require_mount() { mountpoint -q "$DEST_MOUNT" || { echo "$DEST_MOUNT is not mounted" >&2; return 1; }; }

if [ $# -gt 0 ]; then require_mount; exec restic "$@"; fi

step="start"
fail() { write_status FAILED </dev/null; notify "Immich backup FAILED on $(hostname) at step: $step. See: journalctl --user -u immich-backup"; }
trap fail ERR
trap 'write_status FAILED </dev/null; exit 143' TERM INT
write_status RUNNING </dev/null

step="check drive";  require_mount
step="check source"
[ -n "$(find "$SOURCE/library" -type f -print -quit)" ] || { echo "no files in $SOURCE/library" >&2; false; }

step="check database dump"
fresh=$(find "$SOURCE/backups" -name '*.sql.gz' -mmin "-$((MAX_DUMP_AGE_HOURS * 60))" -print -quit)
[ -n "$fresh" ] || echo "WARNING: no database dump newer than ${MAX_DUMP_AGE_HOURS}h" >&2

step="backup"
paths=()
for d in library upload profile backups; do [ -d "$SOURCE/$d" ] && paths+=("$SOURCE/$d"); done
restic backup --tag immich "${paths[@]}"

step="retention"
restic forget --tag immich --keep-daily 7 --keep-weekly 4 --keep-monthly 6 --prune

if [ "$(date +%u)" = 7 ]; then step="integrity check"; restic check --read-data-subset=5%; fi

# Reported last, so a stale dump does not stop the photos being copied.
if [ -z "$fresh" ]; then notify "Immich backup ran, but the newest database dump is over ${MAX_DUMP_AGE_HOURS}h old."; fi
restic snapshots latest --tag immich --json | write_status OK
echo "backup finished"
