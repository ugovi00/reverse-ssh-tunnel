#!/usr/bin/env bash
set -Eeuo pipefail

# Persist the complete console stream while keeping it visible in Pterodactyl.
# /home/container is the server's persistent Pterodactyl volume.
LOG_DIR="${LOG_DIR:-/home/container/logs}"
LOG_FILE="${LOG_FILE:-${LOG_DIR}/latest.log}"

mkdir -p "$LOG_DIR"
if ! touch "$LOG_FILE"; then
    echo "[ERROR] Cannot write gateway log file: $LOG_FILE" >&2
    exit 1
fi

exec > >(tee -a "$LOG_FILE") 2>&1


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

echo "[INFO] Running as:"
id

# Katalogi znajdują się na trwałym wolumenie Pterodactyl.
install -d -m 700 /home/container/.ssh
install -d -m 700 /home/container/.ssh-host

# Klucz hosta Dropbear jest osobny od dotychczasowego klucza OpenSSH.
HOSTKEY=/home/container/.ssh-host/dropbear_ed25519_host_key

if [[ ! -s "$HOSTKEY" ]]; then
    echo "[INFO] Generating persistent Dropbear host key."
    dropbearkey -t ed25519 -f "$HOSTKEY"
fi

chmod 600 "$HOSTKEY"

# Walidacja klucza publicznego.
read -r KEY_TYPE KEY_DATA KEY_COMMENT <<< "$TUNNEL_PUBLIC_KEY"

if [[ "$KEY_TYPE" != "ssh-ed25519" || -z "${KEY_DATA:-}" ]]; then
    echo "[ERROR] TUNNEL_PUBLIC_KEY must be an Ed25519 public key."
    exit 1
fi

# Klucz może otworzyć wyłącznie reverse listener na wskazanym porcie.
# Nie zezwalamy na terminal, X11 ani agent forwarding.
printf 'no-pty,no-agent-forwarding,no-X11-forwarding,permitlisten="%s" %s %s %s\n' \
    "$REVERSE_LISTEN_PORT" \
    "$KEY_TYPE" \
    "$KEY_DATA" \
    "${KEY_COMMENT:-reverse-ssh-client}" \
    > /home/container/.ssh/authorized_keys

chmod 600 /home/container/.ssh/authorized_keys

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

# -F: foreground
# -E: logowanie na stderr
# -s: wyłączenie haseł
# -j: wyłączenie lokalnego TCP forwarding
# -a: udostępnianie zdalnych portów na wszystkich interfejsach
# -p: port SSH
# -r: trwały klucz hosta
# -c: wymuszona komenda, brak interaktywnej powłoki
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
