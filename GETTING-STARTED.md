# Getting started

How to set this up on a new machine. Follow the steps in order; skip the parts you don't need.

> Written from the files in this repo. It has **not** been tested end to end on a fresh machine,
> so correct it as you go.

## 1. What you need

**Hardware**

- A 64-bit x86 Linux machine with an SSD for the system. This setup uses a mini PC with 30 GB RAM.
- Optional: extra data disks (this setup mounts `/mnt/storage` and `/mnt/micron_ssd`).
- For power-cut handling: a Tapo P110 smart plug, an ESP32 on mains power, a UPS for the router.
- For voice: a Google Cast speaker.

**Software** (tested versions: Ubuntu 26.04, Docker 29, Compose v5, Python 3.14)

```bash
sudo apt update && sudo apt install -y git curl python3-venv hdparm ufw
# Docker Engine and the Compose plugin: https://docs.docker.com/engine/install/ubuntu/
sudo usermod -aG docker "$USER"      # log out and back in; this group is root-equivalent
```

**Accounts and secrets to have ready**

| Item | Used by |
|---|---|
| A domain on Cloudflare and a *Zone DNS edit* API token | Caddy |
| Tapo account email and password | power daemon, ESP32 |
| Home Assistant long-lived access token | voice assistant |
| A WhatsApp account to pair, and the recipient number or group id | notifications |
| A ChatGPT login or anonymous access in the browser profile | voice assistant |

## 2. Base system

```bash
git clone https://github.com/dineshsivaji/homelab.git ~/projects/homelab
cd ~/projects/homelab
```

- Reserve fixed IP addresses in the router for this machine, the ESP32 and the smart plug.
  The examples use `192.168.1.50` for this machine.
- Add data disks to `/etc/fstab` with `nofail`, so a missing disk doesn't stop the boot:
  ```
  UUID=<uuid> /mnt/storage ext4 defaults,noatime,nofail,x-systemd.device-timeout=60s 0 2
  ```
- In the BIOS, set **Restore on AC power loss → Power On**.
- Firewall: allow SSH first, then only what you use, from your LAN only.
  ```bash
  sudo ufw allow from 192.168.1.0/24 to any port 22 proto tcp
  for p in 80 443 8123 8090; do sudo ufw allow from 192.168.1.0/24 to any port $p proto tcp; done
  sudo ufw enable
  ```
  Ports published by Docker bypass `ufw`. Bind to `127.0.0.1` anything the LAN shouldn't reach.

### Replace the machine-specific values

```bash
git grep -nE '192\.168\.|youruser|example\.com|/mnt/'
```

Check each match: IP addresses, the user name (the power daemon's service file and FileBrowser mounts
use it), the domain, disk paths, and drive ids in the dashboard config.

## 3. Secrets

Every folder with a `.env.example` needs a `.env` beside the **live** copy:

```bash
cp .env.example .env && chmod 600 .env      # then fill in the values
```

Never commit `.env` files. Keep a copy of the values in a password manager.

## 4. Notifications and power handling

Order matters: storage wait, message queue, WhatsApp, then the daemon.

```bash
docker network create mini-net                # shared by NATS and the WhatsApp server
sudo ./deploy.sh storage-wait                 # only if you have /mnt/storage
sudo ./deploy.sh nats                         # starts NATS and creates the stream and consumers
```

**WhatsApp server** (its own repo):

```bash
git clone https://github.com/dineshsivaji/whatsapp-server-api.git ~/projects/whatsapp-server-api
cd ~/projects/whatsapp-server-api
cp env.example .env && chmod 600 .env         # set the values
docker compose up -d --build
docker logs -f whatsapp-server-api            # scan the QR code with WhatsApp
```

The `auth/` folder holds the login. Treat it like a password.

**Power daemon**

```bash
cd ~/projects/homelab
sudo mkdir -p /opt/power-daemon
sudo python3 -m venv /opt/power-daemon/.venv
sudo /opt/power-daemon/.venv/bin/pip install -r tapo-power-automation/minipc/requirements.txt
sudo install -m 600 tapo-power-automation/minipc/power-daemon.env.example /etc/default/power-daemon
sudo nano /etc/default/power-daemon           # Tapo login, IPs, WhatsApp recipient, disk
```

Let the service user run the shutdown commands without a password
(`sudo visudo -f /etc/sudoers.d/power-daemon`, replacing `youruser`):

```
youruser ALL=(ALL) NOPASSWD: /usr/sbin/shutdown
youruser ALL=(ALL) NOPASSWD: /usr/sbin/hdparm
youruser ALL=(ALL) NOPASSWD: /usr/bin/systemctl stop docker
youruser ALL=(ALL) NOPASSWD: /usr/bin/umount /mnt/storage
youruser ALL=(ALL) NOPASSWD: /usr/bin/docker stop -t 20 whatsapp-server-api
```

Check `User=` in `tapo-power-automation/minipc/power-daemon.service`, then:

```bash
sudo ./deploy.sh daemon
journalctl -u power-daemon -f
```

**ESP32 beacon:** flash MicroPython, set the constants at the top of
`tapo-power-automation/esp32/main.py` (don't commit your values) and upload it. Steps are in
[SETUP.md](tapo-power-automation/SETUP.md#esp32-setup).

## 5. Home Assistant

```bash
sudo mkdir -p /opt/homeassistant/config
sudo cp homeassistant/docker-compose.yml /opt/homeassistant/
cd /opt/homeassistant && docker compose up -d
```

1. Finish onboarding at `http://<host>:8123` and create a long-lived access token.
2. Add `whatsapp_phone` to `/opt/homeassistant/config/secrets.yaml`.
3. From the repo: `sudo ./deploy.sh ha`. This replaces `configuration.yaml`.
4. Copy the reminder automations and voice scripts you want from `homeassistant/` through the editor.
5. Add Whisper and Piper (step 6) with the *Wyoming Protocol* integration.

## 6. Voice assistant

```bash
sudo install -d -o "$USER" -g "$USER" /opt/voice-assistant
cp -r stacks/voice-assistant/. /opt/voice-assistant/
cd /opt/voice-assistant && mkdir -p data
(cd voice-stack && docker compose up -d)
(cd kokoro && docker compose up -d)
cp .env.example .env && chmod 600 .env        # HA_TOKEN, speaker and voice overrides
docker compose up -d --build
curl -s http://127.0.0.1:8090/health
```

`data/` must belong to user id 1000. Models download on first start, which takes a while.

## 7. HTTPS names

Follow [Caddy setup](stacks/caddy/README.md#setup): Cloudflare token, a DNS-only record
`*.home.example.com` pointing to this machine, then:

```bash
sudo install -d -o "$USER" -g "$USER" /opt/caddy
cp -r stacks/caddy/. /opt/caddy/
cd /opt/caddy && cp .env.example .env && chmod 600 .env
docker compose up -d --build && docker logs -f caddy
```

If names don't resolve at home, your router is probably blocking private addresses in public DNS.

## 8. Other stacks

For each one you want (dockhand, homepage, jellyfin, filebrowser, paperless-ngx, chatlume):

```bash
N=homepage                                    # the stack name
sudo install -d -o "$USER" -g "$USER" /opt/$N
cp -r stacks/$N/. /opt/$N/
cd /opt/$N
[ -f .env.example ] && cp .env.example .env && chmod 600 .env
docker compose config -q && docker compose up -d
```

| Stack | Before you start it |
|---|---|
| `homepage` | Edit `config/*.yaml`; the Immich API key goes in `.env` |
| `jellyfin` | Check the media paths; needs `/dev/dri` for hardware acceleration |
| `filebrowser` | Narrow the mounted folders to what you need |
| `paperless-ngx` | Create its folders on the data disk; set `PAPERLESS_CSRF_TRUSTED_ORIGINS` to your name |
| `chatlume` | Needs the app files, `server.py`, `nginx.conf` and `chats/`, which are **not in this repo** |

Each has its own README under `stacks/`.

Immich appears on the dashboard but is installed separately, following its
[official Compose instructions](https://immich.app/docs/install/docker-compose).

### Photo backup

Once Immich is running, follow [backup/README.md](backup/README.md): a nightly versioned copy to the
data drive. It is local only; keep an off-site copy too.

## 9. Verify

```bash
docker ps --format 'table {{.Names}}\t{{.Status}}'
systemctl is-active docker power-daemon
curl -s http://127.0.0.1:8222/healthz         # NATS
./deploy.sh diff                              # repo compared with the live files
```

Reboot once and check that everything returns by itself. Then test a power cut deliberately, while
you are at home.

## 10. Restoring onto a replacement machine

**This repo is not a backup.** It rebuilds configuration, not data. Back these up separately:

| What | Where |
|---|---|
| Secrets | every `/opt/*/.env`, `/etc/default/power-daemon`, `/opt/homeassistant/config/secrets.yaml` |
| Home Assistant | `/opt/homeassistant/config` |
| WhatsApp login | `~/projects/whatsapp-server-api/auth` |
| Photos and documents | Immich library and database, Paperless folders and its database volume |
| App settings | `data/` and `config/` folders under `/opt`, and Docker named volumes |
