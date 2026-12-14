#!/usr/bin/env bash
set -Eeuo pipefail

# ============================================================
# DAILY LOGGING
# Logs are stored in the persistent Pterodactyl volume.
# Example: /home/container/logs/logs-10.12.2026.log
# ============================================================

LOG_DIR="${LOG_DIR:-/home/container/logs}"

mkdir -p "$LOG_DIR"

LOG_DATE="$(date +'%d.%m.%Y')"
LOG_FILE="${LOG_DIR}/logs-${LOG_DATE}.log"

if ! touch "$LOG_FILE"; then
    echo "[ERROR] Cannot write gateway log file: $LOG_FILE" >&2
    exit 1
fi

# Save complete console output to the daily log file.
# Keep output visible in the Pterodactyl console.
exec > >(tee -a "$LOG_FILE") 2>&1

echo "============================================================"
echo "[INFO] Gateway startup: $(date '+%d.%m.%Y %H:%M:%S')"
echo "[INFO] Log file: $LOG_FILE"
echo "============================================================"

# ============================================================
# ENVIRONMENT VALIDATION
# ============================================================

: "${SERVER_PORT:?Pterodactyl must provide SERVER_PORT}"
: "${REVERSE_LISTEN_PORT:?Set the additional reverse allocation port}"
: "${TUNNEL_PUBLIC_KEY:?Set PC SSH public key in the Egg}"

for port in "$SERVER_PORT" "$REVERSE_LISTEN_PORT"; do
    if ! [[ "$port" =~ ^[0-9]+$ ]] || (( port < 1 || port > 65535 )); then
        echo "[ERROR] Invalid port: $port"
        exit 1
    fi
done

if (( SERVER_PORT == REVERSE_LISTEN_PORT )); then
    echo "[ERROR] SSH port and reverse port must be different."
    exit 1
fi

# ============================================================
# USER INFORMATION
# ============================================================

echo "[INFO] Running as:"
id

# ============================================================
# PERSISTENT SSH DIRECTORIES
# ============================================================

install -d -m 700 /home/container/.ssh
install -d -m 700 /home/container/.ssh-host

# ============================================================
# DROPBEAR HOST KEY
# ============================================================

HOSTKEY=/home/container/.ssh-host/dropbear_ed25519_host_key

if [[ ! -s "$HOSTKEY" ]]; then
    echo "[INFO] Generating persistent Dropbear host key."
    dropbearkey -t ed25519 -f "$HOSTKEY"
fi

chmod 600 "$HOSTKEY"

# ============================================================
# PUBLIC KEY VALIDATION
# ============================================================

read -r KEY_TYPE KEY_DATA KEY_COMMENT <<< "$TUNNEL_PUBLIC_KEY"

if [[ "$KEY_TYPE" != "ssh-ed25519" || -z "${KEY_DATA:-}" ]]; then
    echo "[ERROR] TUNNEL_PUBLIC_KEY must be an Ed25519 public key."
    exit 1
fi

# ============================================================
# AUTHORIZED KEYS
# ============================================================

# Allow only reverse forwarding on the configured port.
# Disable terminal, agent and X11 forwarding.

printf 'no-pty,no-agent-forwarding,no-X11-forwarding,permitlisten="%s" %s %s %s\n' \
    "$REVERSE_LISTEN_PORT" \
    "$KEY_TYPE" \
    "$KEY_DATA" \
    "${KEY_COMMENT:-reverse-ssh-client}" \
    > /home/container/.ssh/authorized_keys

chmod 600 /home/container/.ssh/authorized_keys

# ============================================================
# GATEWAY INFORMATION
# ============================================================

echo "[INFO] Reverse SSH Gateway starting."
echo "[INFO] Dropbear version:"
dropbear -V

echo "[INFO] SSH port: ${SERVER_PORT}"
echo "[INFO] Reverse forwarding port: ${REVERSE_LISTEN_PORT}"
echo "[INFO] SSH account: tunel-ssh"

echo "[INFO] Host public key:"
dropbearkey -y -f "$HOSTKEY"

echo "[INFO] Host fingerprint:"
dropbearkey -y -f "$HOSTKEY" | \
    awk '/^ssh-ed25519 / { print $0 }' | \
    ssh-keygen -lf /dev/stdin 2>/dev/null || true

# ============================================================
# START DROPBEAR
# ============================================================

# -F: foreground
# -E: logging to stderr
# -s: disable password authentication
# -j: disable local TCP forwarding
# -a: allow remote ports on all interfaces
# -p: SSH port
# -r: persistent host key
# -c: forced command, no interactive shell

exec dropbear \
    -F \
    -E \
    -s \
    -j \
    -a \
    -T 3 \
    -K 30 \
    -I 0 \
    -p "0.0.0.0:${SERVER_PORT}" \
    -r "$HOSTKEY" \
    -c /usr/bin/false
