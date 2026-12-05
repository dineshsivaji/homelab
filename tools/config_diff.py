#!/usr/bin/env python3
"""Read-only: show where the repo and the live configs disagree. Used by `./deploy.sh diff`.

    ./deploy.sh diff            summary of every tracked file
    ./deploy.sh diff -v         also show the differing lines (secrets masked)
    ./deploy.sh diff immich     only entries whose repo path contains "immich"

Exit code: 0 = in sync, 1 = something differs or is missing.
"""
import difflib
import glob
import os
import pathlib
import re
import sys

REPO = pathlib.Path(__file__).resolve().parent.parent
OPT = pathlib.Path(os.environ.get("OPT_DIR", "/opt"))
VOICE = OPT / "voice-assistant"
HA = OPT / "homeassistant"

# repo path -> live path. Folders under stacks/ are added automatically (stacks/x -> /opt/x).
FILES = {
    "backup/immich-backup.sh": pathlib.Path.home() / ".local/bin/immich-backup.sh",
    "backup/immich-backup.service": pathlib.Path.home() / ".config/systemd/user/immich-backup.service",
    "backup/immich-backup.timer": pathlib.Path.home() / ".config/systemd/user/immich-backup.timer",
    "tapo-power-automation/minipc/power_daemon.py": OPT / "power-daemon/power_daemon.py",
    "tapo-power-automation/minipc/power-daemon.service": "/etc/systemd/system/power-daemon.service",
    "homeassistant/quote_lines.yaml": OPT / "power-daemon/quote_lines.yaml",
    "storage-wait/wait-for-mount.sh": "/usr/local/bin/wait-for-mount.sh",
    "storage-wait/wait-for-storage.service": "/etc/systemd/system/wait-for-storage.service",
    "storage-wait/docker-wait-for-storage.conf": "/etc/systemd/system/docker.service.d/wait-for-storage.conf",
    "nats/docker-compose.yml": OPT / "nats/docker-compose.yml",
    "nats/setup-streams.sh": OPT / "nats/setup-streams.sh",
    "homeassistant/docker-compose.yml": HA / "docker-compose.yml",
    "homeassistant/configuration.yaml": HA / "config/configuration.yaml",
    "esp32-webrepl/docker-compose.yml": OPT / "esp32-webrepl/docker-compose.yml",
    "esp32-webrepl/Dockerfile": OPT / "esp32-webrepl/Dockerfile",
    "esp32-webrepl/webrepl_cli.py": OPT / "esp32-webrepl/webrepl_cli.py",
    "stacks/caddy/Caddyfile": OPT / "caddy/Caddyfile",
    "stacks/caddy/Dockerfile": OPT / "caddy/Dockerfile",
    "stacks/voice-assistant/chatgpt_api.py": VOICE / "chatgpt_api.py",
    "stacks/voice-assistant/chatgpt_browser.py": VOICE / "chatgpt_browser.py",
    "stacks/voice-assistant/voice_kokoro.html": VOICE / "voice_kokoro.html",
    "stacks/voice-assistant/voice_handsfree.html": VOICE / "voice_handsfree.html",
    "stacks/voice-assistant/persona.txt": VOICE / "persona.txt",
    "stacks/voice-assistant/requirements.txt": VOICE / "requirements.txt",
    "stacks/voice-assistant/Dockerfile": VOICE / "Dockerfile",
    "stacks/voice-assistant/.dockerignore": VOICE / ".dockerignore",
    "stacks/voice-assistant/docker-entrypoint.sh": VOICE / "docker-entrypoint.sh",
    "stacks/voice-assistant/docker-compose.yml": VOICE / "docker-compose.yml",
    "stacks/voice-assistant/voice-stack/docker-compose.yml": VOICE / "voice-stack/docker-compose.yml",
    "stacks/voice-assistant/kokoro/docker-compose.yml": VOICE / "kokoro/docker-compose.yml",
    "stacks/voice-assistant/kokoro/web/index.html": VOICE / "kokoro/web/index.html",
    "stacks/homepage/config/services.yaml": OPT / "homepage/config/services.yaml",
    "stacks/homepage/config/settings.yaml": OPT / "homepage/config/settings.yaml",
    "stacks/homepage/config/widgets.yaml": OPT / "homepage/config/widgets.yaml",
    "stacks/homepage/config/docker.yaml": OPT / "homepage/config/docker.yaml",
}
for compose in sorted(REPO.glob("stacks/*/docker-compose.yml")):
    FILES[str(compose.relative_to(REPO))] = OPT / compose.parent.name / "docker-compose.yml"
ENV_DIRS = {str(p.parent.relative_to(REPO)): OPT / p.parent.name
            for p in [*REPO.glob("stacks/*/.env.example"), *REPO.glob("esp32-webrepl/.env.example")]}

# Compose settings whose value is a secret: ignored when comparing, never printed.
SECRET_LINE = re.compile(
    r"""^(\s*(?:\#\s*)?(?:-\s*)?["']?(?:[A-Z0-9_]*(?:PASSWORD|DBPASS|PRIVATE_KEY|PRESHARED_KEY|SECRET|TOKEN|API_KEY)
        |PAPERLESS_ADMIN_USER|PAPERLESS_ADMIN_MAIL|WIREGUARD_ADDRESSES)(?:=|:\s*))[^\s\#].*$""", re.X)
# Extra masking for anything printed with -v.
DISPLAY_MASKS = [
    (re.compile(r"(?i)((?:pass(?:word|wd)?|token|secret|key|psk)[\w-]*[\"']?\s*[:=]\s*)\S.*"), r"\1<secret>"),
    (re.compile(r"[\w.+-]+@[\w-]+\.[\w.]+"), "<email>"),
    (re.compile(r"(?<!\d)(?:\+?91)?[6-9]\d{9}(?!\d)"), "<number>"),
    (re.compile(r"(://[^:/@\s]+:)[^@\s]+@"), r"\1<secret>@"),
]


def normalise(path: pathlib.Path) -> list[str]:
    lines = path.read_text(errors="replace").splitlines()
    if path.suffix in (".yml", ".yaml"):
        lines = [SECRET_LINE.sub(r"\1<secret>", ln) for ln in lines]
    return [ln.rstrip() for ln in lines]


def mask(line: str) -> str:
    for pattern, repl in DISPLAY_MASKS:
        line = pattern.sub(repl, line)
    return line


def env_keys(path: pathlib.Path) -> set[str]:
    return set(re.findall(r"(?m)^\s*(?:export\s+)?([A-Za-z_]\w*)=", path.read_text(errors="replace")))


def main() -> int:
    args = sys.argv[1:]
    verbose = "-v" in args
    wanted = [a for a in args if a != "-v"]
    selected = lambda name: not wanted or any(w in name for w in wanted)
    problems = same = 0

    for name, live in FILES.items():
        repo, live = REPO / name, pathlib.Path(live)
        if not selected(name) or (not repo.exists() and not live.exists()):
            continue
        try:
            if not repo.exists():
                status = "NOT IN REPO"
            elif not live.exists():
                status = "NOT LIVE"
            else:
                a, b = normalise(live), normalise(repo)
                status = "same" if a == b else "DIFFERS"
        except PermissionError:
            status = "UNREADABLE"
        if status == "same":
            same += 1
            continue
        problems += 1
        print(f"{status:12} {name}  <->  {live}")
        if verbose and status == "DIFFERS":
            for ln in difflib.unified_diff(a, b, "live", "repo", lineterm="", n=1):
                print("    " + mask(ln))

    for name, live_dir in sorted(ENV_DIRS.items()):
        if not selected(name):
            continue
        env = live_dir / ".env"
        try:
            have = env_keys(env) if env.exists() else set()
        except PermissionError:
            print(f"UNREADABLE   {env}")
            problems += 1
            continue
        missing = sorted(env_keys(REPO / name / ".env.example") - have)
        if missing:
            problems += 1
            print(f"ENV MISSING  {env}: {', '.join(missing)}")

    if not wanted:
        tracked = {pathlib.Path(p).parent for p in FILES.values()}
        other = sorted({pathlib.Path(p).parent.name for p in glob.glob(f"{OPT}/*/docker-compose*.y*ml")
                        if pathlib.Path(p).parent not in tracked})
        if other:
            print(f"\nNot tracked (compose folders in {OPT} with no repo copy): {', '.join(other)}")

    print(f"\n{same} in sync, {problems} need attention. Nothing was changed.")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
