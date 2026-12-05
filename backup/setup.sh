#!/usr/bin/env bash
# Install the nightly Immich backup for the current user. Safe to run again.
# Needs: sudo apt install -y restic
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONF_DIR="$HOME/.config/immich-backup"
command -v restic >/dev/null || { echo "install restic first: sudo apt install -y restic" >&2; exit 1; }

umask 077
mkdir -p "$CONF_DIR"
[ -f "$CONF_DIR/env" ] || cp "$HERE/backup.env.example" "$CONF_DIR/env"
set -a; . "$CONF_DIR/env"; set +a
mountpoint -q "$DEST_MOUNT" || { echo "$DEST_MOUNT is not mounted; edit $CONF_DIR/env" >&2; exit 1; }
[ -d "$SOURCE/library" ] || { echo "$SOURCE/library not found; edit $CONF_DIR/env" >&2; exit 1; }

new_password=0
if [ ! -f "$RESTIC_PASSWORD_FILE" ]; then
    [ ! -f "$RESTIC_REPOSITORY/config" ] || {
        echo "A repository exists but $RESTIC_PASSWORD_FILE is missing. Restore the saved password into it." >&2; exit 1; }
    head -c 32 /dev/urandom | base64 > "$RESTIC_PASSWORD_FILE"
    new_password=1
fi
[ -f "$RESTIC_REPOSITORY/config" ] || { mkdir -p "$RESTIC_REPOSITORY"; restic init; }

umask 022
install -D -m 755 "$HERE/immich-backup.sh" "$HOME/.local/bin/immich-backup.sh"
install -D -m 644 "$HERE/immich-backup.service" "$HOME/.config/systemd/user/immich-backup.service"
install -D -m 644 "$HERE/immich-backup.timer" "$HOME/.config/systemd/user/immich-backup.timer"
loginctl enable-linger "$USER" 2>/dev/null || echo "run: sudo loginctl enable-linger $USER"
systemctl --user daemon-reload
systemctl --user enable --now immich-backup.timer

echo "installed. First backup: systemctl --user start --no-block immich-backup"
[ "$new_password" = 0 ] || echo "SAVE THE PASSWORD NOW (password manager): cat $RESTIC_PASSWORD_FILE"
