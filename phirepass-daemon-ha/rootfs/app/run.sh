#!/bin/bash
set -e

echo "Starting phirepass agent addon..."

if [ -f /data/options.json ]; then
    eval "$(jq -r 'to_entries | .[] | "export \(.key)=\(.value | @json)"' /data/options.json)"
fi

if [ ! -f /etc/ssh/ssh_host_rsa_key ]; then
    echo "Generating SSH host keys..."
    ssh-keygen -A
fi

# Configure SSH for password login
# Reference: https://github.com/hassio-addons/addon-ssh/blob/v22.0.3/ssh/rootfs/etc/ssh/sshd_config
echo "Configuring SSH for root password access..."

sed -i 's/^#PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
sed -i 's/^PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
sed -i 's/^#PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
sed -i 's/^PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
sed -i 's/^#UsePAM.*/UsePAM no/' /etc/ssh/sshd_config
sed -i 's/^UsePAM.*/UsePAM no/' /etc/ssh/sshd_config

# Set root password to 'root'
echo 'root:root' | chpasswd

# The add-on runs on the host's network, so sshd listens on loopback only: the
# agent reaches it locally, and the root login above never faces the LAN.
# SSH_PORT moves it off 22 when another add-on (Terminal & SSH) holds that port.
SSH_PORT="${SSH_PORT:-22}"
echo "Starting SSH server on 127.0.0.1:${SSH_PORT}..."
# As a daemon sshd forks before it binds, so its exit code says nothing about
# the port: run it in the foreground and check a moment later that it lives.
/usr/sbin/sshd -D -o ListenAddress=127.0.0.1 -p "${SSH_PORT}" &
sshd_pid=$!
sleep 1
if ! kill -0 "${sshd_pid}" 2>/dev/null; then
    echo "WARNING: sshd could not listen on 127.0.0.1:${SSH_PORT}; is another add-on using it? Set SSH_PORT to a free port."
fi

echo "Starting nginx on port 8081..."
nginx -g "daemon off;" &

echo "Running phirepass agent..."

if [ -n "${PAT_TOKEN}" ]; then
    echo "${PAT_TOKEN}" | /app/agent login --from-stdin
else
    echo "PAT_TOKEN is empty; please provide a token for agent to login."
fi

exec /app/agent start
