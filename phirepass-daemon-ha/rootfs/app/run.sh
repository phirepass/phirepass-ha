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

# The node's identity (its key and node id) lives in /data, which Home Assistant
# keeps across restarts, updates and rebuilds. In the container's own layer it
# was lost with each new container, and the box then came back as a new node.
export XDG_DATA_HOME=/data
identity=/data/agent/state.json
old_identity=/root/.local/share/agent/state.json
if [ ! -f "${identity}" ] && [ -f "${old_identity}" ]; then
    mkdir -p /data/agent
    cp -p "${old_identity}" "${identity}"
    echo "Moved the node's identity to /data."
fi

# A refused login must not stop the add-on. PhirePass signs a token in on one
# machine only, so a token in use elsewhere, an expired one or a typo is refused;
# a box that is already signed in carries on with the identity it has.
if [ -n "${PAT_TOKEN}" ]; then
    if ! echo "${PAT_TOKEN}" | /app/agent login --from-stdin; then
        if [ -f "${identity}" ]; then
            echo "WARNING: could not sign in with PAT_TOKEN (the reason is above). Starting with this box's saved identity."
        else
            echo "WARNING: could not sign in with PAT_TOKEN (the reason is above), and this box has never signed in. It stays offline until PAT_TOKEN holds a token that no other machine uses."
        fi
    fi
elif [ -f "${identity}" ]; then
    echo "PAT_TOKEN is empty; starting with this box's saved identity."
else
    echo "PAT_TOKEN is empty and this box has never signed in; please provide a token for the agent to log in."
fi

exec /app/agent start
