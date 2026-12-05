#!/usr/bin/env bash
# setup-streams.sh — Create/update the NOTIFY stream and its two WhatsApp
# consumers. Idempotent: run as many times as you want; converges to the
# definition below.
#
# The nats:alpine server image does NOT include the `nats` management CLI.
# That CLI lives in the separate `natsio/nats-box` image. We pull a tiny
# one-shot box container and point it at the host's 127.0.0.1:4222 (which
# the nats compose maps locally).

set -euo pipefail

NATS_URL="${NATS_URL:-nats://127.0.0.1:4222}"
NATS_BOX_IMAGE="${NATS_BOX_IMAGE:-natsio/nats-box:latest}"
NATS_HEALTH_URL="${NATS_HEALTH_URL:-http://127.0.0.1:8222/healthz}"

# Wait for the server to be reachable on the host.
for i in $(seq 1 30); do
    if curl -fsS "$NATS_HEALTH_URL" >/dev/null 2>&1; then
        break
    fi
    [ "$i" -eq 30 ] && { echo "NATS not ready after 30s ($NATS_HEALTH_URL)" >&2; exit 1; }
    sleep 1
done

# Run the nats CLI inside a throwaway nats-box container on the host
# network so it reaches 127.0.0.1:4222.
nats_cli() {
    docker run --rm --network host "$NATS_BOX_IMAGE" \
        nats --server "$NATS_URL" "$@"
}

# --- Stream ---------------------------------------------------------------
#
# `add` and `edit` accept different options: storage and retention are fixed
# once the stream exists, so they are only passed to `add`.

stream_settings=(
    --subjects "notify.>"
    --max-age 24h
    --max-msgs 10000
    --max-msg-size 8388608
    --max-bytes=-1
    --max-consumers=-1
    --discard old
    --dupe-window 2m
)

if ! nats_cli stream info NOTIFY >/dev/null 2>&1; then
    nats_cli stream add NOTIFY "${stream_settings[@]}" \
        --storage file --retention work --replicas 1 --defaults
else
    nats_cli stream edit NOTIFY "${stream_settings[@]}" --force
fi

# --- Consumers ------------------------------------------------------------
#
# Durable pull consumers. The WhatsApp server's in-process subscriber binds
# to both, so messages persist across server restarts:
#   whatsapp-bridge  notify.whatsapp        text
#   whatsapp-media   notify.whatsapp.media  files
#
# Note: the server's max_payload (1 MB by default) also limits message size.

ensure_consumer() {
    local name="$1" subject="$2"
    local settings=(--filter "$subject" --max-deliver 10 --wait 30s)
    if ! nats_cli consumer info NOTIFY "$name" >/dev/null 2>&1; then
        nats_cli consumer add NOTIFY "$name" "${settings[@]}" \
            --pull --deliver all --ack explicit --replay instant --defaults
    else
        nats_cli consumer edit NOTIFY "$name" "${settings[@]}" --force
    fi
}

ensure_consumer whatsapp-bridge notify.whatsapp
ensure_consumer whatsapp-media  notify.whatsapp.media

echo "NOTIFY stream + whatsapp-bridge and whatsapp-media consumers ready."
nats_cli stream info NOTIFY
