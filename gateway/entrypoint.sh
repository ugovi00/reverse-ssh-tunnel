#!/usr/bin/env bash
set -Eeuo pipefail
: "${SERVER_PORT:?Pterodactyl must provide SERVER_PORT}"
: "${REVERSE_LISTEN_PORT:?Set the additional reverse allocation port}"
: "${TUNNEL_PUBLIC_KEY:?Set PC SSH public key in the Egg}"
for port in "$SERVER_PORT" "$REVERSE_LISTEN_PORT"; do
  [[ "$port" =~ ^[0-9]+$ ]] && (( port >= 1 && port <= 65535 )) || { echo "[ERROR] Invalid port: $port"; exit 1; }
done
install -d -m 700 /home/container/.ssh-host
if [[ ! -s /home/container/.ssh-host/ssh_host_ed25519_key ]]; then
  ssh-keygen -q -t ed25519 -N '' -f /home/container/.ssh-host/ssh_host_ed25519_key
fi
chmod 600 /home/container/.ssh-host/ssh_host_ed25519_key
if ! id tunel-ssh >/dev/null 2>&1; then
  useradd --create-home --home-dir /home/tunel-ssh --shell /usr/sbin/nologin tunel-ssh
fi
install -d -o tunel-ssh -g tunel-ssh -m 700 /home/tunel-ssh/.ssh
printf '%s\n' "$TUNNEL_PUBLIC_KEY" > /home/tunel-ssh/.ssh/authorized_keys
chown tunel-ssh:tunel-ssh /home/tunel-ssh/.ssh/authorized_keys
chmod 600 /home/tunel-ssh/.ssh/authorized_keys
cat >/etc/ssh/sshd_config <<EOF
Port ${SERVER_PORT}
AddressFamily any
ListenAddress 0.0.0.0
HostKey /home/container/.ssh-host/ssh_host_ed25519_key
PidFile /run/sshd.pid
PermitRootLogin no
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
UsePAM no
AllowUsers tunel-ssh
AllowTcpForwarding remote
GatewayPorts clientspecified
PermitListen 0.0.0.0:${REVERSE_LISTEN_PORT}
PermitTTY no
X11Forwarding no
AllowAgentForwarding no
AllowStreamLocalForwarding no
MaxAuthTries 3
LoginGraceTime 30
ClientAliveInterval 60
ClientAliveCountMax 3
LogLevel VERBOSE
EOF
/usr/sbin/sshd -t
echo "[INFO] Reverse SSH gateway is starting."
echo "[INFO] SSH listener: ${SERVER_PORT}/tcp"
echo "[INFO] Reverse listener: ${REVERSE_LISTEN_PORT}/tcp"
echo "[INFO] SSH account: tunel-ssh"
echo "[INFO] Host public key:"
ssh-keygen -y -f /home/container/.ssh-host/ssh_host_ed25519_key
echo "[INFO] Host fingerprint:"
ssh-keygen -y -f /home/container/.ssh-host/ssh_host_ed25519_key | ssh-keygen -lf -
exec /usr/sbin/sshd -D -e
