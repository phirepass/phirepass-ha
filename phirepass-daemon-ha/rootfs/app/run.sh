#!/bin/bash
set -e

echo "Starting PhireAgent..."

if [ -f /data/options.json ]; then
    # @sh quotes for the shell: in a password, $ and ` are ordinary characters.
    eval "$(jq -r 'to_entries | .[] | "export \(.key)=\(.value | tostring | @sh)"' /data/options.json)"
fi

# The password for root, the only account Terminal and Files can sign in with.
# Decided before anything else is written to /data, which is how a new box is
# told from one that had the add-on before SSH_PASSWORD existed.
own_password=/data/ssh_password
if [ -n "${SSH_PASSWORD}" ]; then
    root_password="${SSH_PASSWORD}"
    echo "SSH: root signs in with the password from SSH_PASSWORD."
elif [ -f "${own_password}" ]; then
    root_password="$(cat "${own_password}")"
elif [ -d /data/ssh ] || [ -d /data/agent ]; then
    root_password=root
    echo "WARNING: root signs in with the password 'root', which everyone knows. Set SSH_PASSWORD in the add-on's Configuration tab, and update the password saved in your SSH and Files services in PhirePass."
else
    # No letters or digits that look alike: people type this one.
    root_password="$(tr -dc 'A-HJ-NP-Za-km-z2-9' < /dev/urandom | head -c 16)"
    (umask 077 && printf '%s' "${root_password}" > "${own_password}")
fi
# On every start, because the log starts empty after an update and this is the
# only place to find it. Only Home Assistant's administrators see the log.
if [ -z "${SSH_PASSWORD}" ] && [ -f "${own_password}" ]; then
    echo "SSH: this box made its own password. Sign in to Terminal and Files as root with: ${root_password}"
    echo "SSH: to choose your own, set SSH_PASSWORD in the add-on's Configuration tab."
fi
# Not for the agent, which starts from here.
unset SSH_PASSWORD

# This box's SSH host keys. The agent pins them and refuses SSH and Files when
# they change, so they are made once and kept in /data, like the node's identity.
host_keys=/data/ssh
if [ -f "${host_keys}/ssh_host_ed25519_key" ]; then
    cp -p "${host_keys}"/ssh_host_* /etc/ssh/
else
    echo "Generating SSH host keys..."
    ssh-keygen -A
    mkdir -p "${host_keys}"
    chmod 700 "${host_keys}"
    # The ed25519 key last: its presence says that the set is complete.
    cp -p /etc/ssh/ssh_host_rsa_key* /etc/ssh/ssh_host_ecdsa_key* "${host_keys}/"
    cp -p /etc/ssh/ssh_host_ed25519_key* "${host_keys}/"

    # Up to 1.3.19 every add-on had the same keys, from its public base image.
    # Forget the pins of those keys only, so the services that reach this sshd
    # trust the new one on their next connection.
    pins=/data/agent/known_hosts.json
    if [ -f "${pins}" ]; then
        if jq 'with_entries(select(.value.fingerprint | IN(
            "SHA256:FzsshGgf7pe9sJjEluKDwY5d0aIDJFvPQHUPvog/dtk",
            "SHA256:/u3553USHab/SFmNoUFShSdVNBMGXujv/ZGX3nDJF1I",
            "SHA256:P0LrX2W0hOVTPmgELTA66h4bmfrC1yDQmrArhrmbJek") | not))' "${pins}" > "${pins}.new"; then
            cat "${pins}.new" > "${pins}"
        else
            echo "WARNING: could not read ${pins}. If SSH or Files says the host key changed, edit and save that service."
        fi
        rm -f "${pins}.new"
    fi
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

printf 'root:%s\n' "${root_password}" | chpasswd
unset root_password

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

echo "Running PhireAgent..."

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
