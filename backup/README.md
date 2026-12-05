# Immich backup

Nightly, versioned, encrypted copy of Immich from the photo SSD to the data drive, using
[restic](https://restic.net).

> **This is a local copy only.** It protects against the photo SSD failing and against accidental
> deletion. It does not protect against theft, fire or a power surge. Keep another copy off-site.

## What is copied

| Folder under the Immich media directory | Why |
|---|---|
| `library`, `upload`, `profile` | Your originals |
| `backups` | Immich's database dumps (albums, faces, metadata) |

`thumbs` and `encoded-video` are left out because Immich can generate them again.

## Not covered

- **External libraries.** Only the Immich media directory is copied. Folders added to Immich as
  external libraries need their own backup, on a different drive from the one holding them.
- **Motion photo clips** that Immich stores under `encoded-video`.

## Setup

```bash
sudo apt install -y restic
./backup/setup.sh
cat ~/.config/immich-backup/password        # save this in your password manager
systemctl --user start --no-block immich-backup
```

Paths are set in `~/.config/immich-backup/env`. Enable Immich's database backup (Administration →
Settings) so there are dumps to copy.

**Without the password the backup cannot be read.** The copy in `~/.config` is lost if the system
disk fails, so keep another.

## How it runs

- A systemd user timer at 03:00; a missed run happens at the next start.
- Keeps 7 daily, 4 weekly and 6 monthly snapshots. On Sundays it also checks 5% of the data.
- Stops if the data drive is not mounted or the library is empty.
- Sends a WhatsApp message through NATS if a step fails, or if the newest dump is over 48 hours old.
  It needs a Python with `nats-py` (the power daemon's by default).
- If the machine stops or loses power during a run, the next run carries on.

## Web view and dashboard status

The script writes `~/.local/state/immich-backup/status.json` after each run. The
[backrest stack](../stacks/backrest/README.md) shows it on the dashboard and lets you browse snapshots.

## Everyday commands

```bash
systemctl --user list-timers immich-backup.timer
journalctl --user -u immich-backup -n 50
immich-backup.sh snapshots
immich-backup.sh stats --mode raw-data
```

## Restore

Always restore into an empty folder, then copy back what you need.

```bash
immich-backup.sh ls latest | grep IMG_1234                       # find a file
immich-backup.sh restore latest --include <full path> --target ~/restore-test
```

For a full recovery, restore everything, then follow Immich's
[backup and restore guide](https://immich.app/docs/administration/backup-and-restore) to load a
database dump. Thumbnails and transcodes are regenerated from Administration → Jobs.

Test a restore now and then. An untested backup is a guess.

## After changing the scripts

Run `./backup/setup.sh` again, then `./deploy.sh diff` to confirm the installed copies match.
