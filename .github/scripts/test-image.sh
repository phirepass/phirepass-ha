#!/usr/bin/env bash
# Starts the add-on's image the way Home Assistant does and checks what a box
# relies on.
#   test-image.sh <image>
# No network: the agent has no token here and must not reach the real server.
set -euo pipefail
image=$1
name="ha-test-$$"
cleanup() {
    status=$?
    [ "$status" = 0 ] || docker logs --tail 40 "$name" 2>&1 || true
    docker rm -f "$name" >/dev/null 2>&1 || true
    docker volume rm "$name" >/dev/null 2>&1 || true
}
trap cleanup EXIT
fail() { echo "::error::$1"; exit 1; }
inside() { docker exec "$name" bash -c "$1"; }
# Whether the text on stdin has a match. It reads all of it, where `grep -q` stops
# at the first one: whatever writes to the pipe can then fail, and pipefail makes
# that "no match", now and then.
has() { grep "$@" >/dev/null; }

docker run --rm --entrypoint /bin/sh "$image" -c \
    'phirepass-agent --version && nginx -t && test -x /app/run.sh'
# A key inside a public image is no secret, and every box would share it.
docker run --rm --entrypoint /bin/sh "$image" -c '! ls /etc/ssh/ssh_host_* 2>/dev/null' ||
    fail "The image contains SSH host keys."

docker volume create "$name" >/dev/null
# The box's options: its SSH_PASSWORD, or none.
options() {
    jq -n --arg password "${1:-}" '{SERVER_HOST: "127.0.0.1", SERVER_PORT: 443,
        PAT_TOKEN: "", SSH_PORT: 2222, SSH_PASSWORD: $password}' |
        docker run --rm -i -v "$name:/data" --entrypoint /bin/sh "$image" -c 'cat > /data/options.json'
}

start() {
    docker rm -f "$name" >/dev/null 2>&1 || true
    docker run -d --name "$name" --network none -v "$name:/data" "$image" >/dev/null
    for _ in $(seq 30); do
        inside 'curl -fs -o /dev/null http://127.0.0.1:8081/ && ssh-keyscan -p 2222 127.0.0.1 2>/dev/null | grep -q .' && return
        sleep 1
    done
    fail "SSH or the add-on's page did not answer within 30 seconds."
}
host_key() { inside 'ssh-keyscan -t ed25519 -p 2222 127.0.0.1 2>/dev/null | cut -d" " -f2-'; }

ssh_options='-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o NumberOfPasswordPrompts=1'
login='export SSH_ASKPASS=/tmp/askpass SSH_ASKPASS_REQUIRE=force;'
# Whether root can sign in with this password.
accepts() {
    docker exec -i "$name" sh -c 'cat > /tmp/password; printf "#!/bin/sh\ncat /tmp/password\n" > /tmp/askpass; chmod +x /tmp/askpass' <<< "$1"
    [ "$(inside "$login ssh -n $ssh_options -p 2222 root@127.0.0.1 'whoami; locale charmap'" 2>/dev/null | tr '\n' ' ')" = "root UTF-8 " ]
}

options
start
echo "ok  SSH and the page answer"
password=$(docker logs "$name" 2>&1 | sed -n 's/.*Sign in to Terminal and Files as root with: //p')
[ "${#password}" = 16 ] || fail "A new box did not make a password of its own."
if accepts root; then fail "A new box accepts the password 'root'."; fi
accepts "$password" || fail "Signing in over SSH does not work, or the terminal is not UTF-8."
echo "ok  sign in over SSH with the box's own password, UTF-8"
inside "$login echo hello > /tmp/a; echo 'put /tmp/a /tmp/b' | sftp -q $ssh_options -P 2222 root@127.0.0.1 >/dev/null; grep -q hello /tmp/b" ||
    fail "Files (SFTP) does not work."
echo "ok  Files"
# -q, so that a process ending while grep looks is no error.
inside 'grep -qz "^/app/agent" /proc/[0-9]*/cmdline 2>/dev/null' || fail "The agent is not running."
echo "ok  the agent runs"

# Home Assistant replaces the container on every update; /data stays.
before=$(host_key)
start
[ -n "$before" ] && [ "$before" = "$(host_key)" ] ||
    fail "The box's SSH host key changed when the container was replaced; the agent would refuse Terminal and Files."
echo "ok  same SSH host key in a new container"
accepts "$password" || fail "The box's own password changed when the container was replaced."
docker logs "$name" 2>&1 | has -F "as root with: $password" || fail "The log does not show the box's own password after an update."
echo "ok  same password in a new container, and its log shows it"

# shellcheck disable=SC2016 # the shell must not touch these characters
chosen='a$HOME `id` "b" \c'"'"'d:é#'
options "$chosen"
start
accepts "$chosen" || fail "SSH_PASSWORD with special characters does not work."
if accepts "$password"; then fail "The old password still works after SSH_PASSWORD was set."; fi
if docker logs "$name" 2>&1 | has -F -e "$chosen" -e "$password"; then fail "A password is in the log although SSH_PASSWORD is set."; fi
if inside 'tr "\0" "\n" < /proc/1/environ; cat /proc/[0-9]*/environ 2>/dev/null | tr "\0" "\n"; true' | has '^SSH_PASSWORD='; then
    fail "SSH_PASSWORD is in the environment of a running program."
fi
echo "ok  SSH_PASSWORD, with special characters"

# A box that had the add-on before SSH_PASSWORD existed.
options
docker run --rm -v "$name:/data" --entrypoint /bin/rm "$image" /data/ssh_password
start
accepts root || fail "An existing box without SSH_PASSWORD no longer accepts 'root'."
docker logs "$name" 2>&1 | has "WARNING: root signs in with the password 'root'" || fail "No warning about the password 'root'."
echo "ok  an existing box keeps 'root', with a warning"
