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

docker run --rm --entrypoint /bin/sh "$image" -c \
    'phirepass-agent --version && nginx -t && test -x /app/run.sh'
# A key inside a public image is no secret, and every box would share it.
docker run --rm --entrypoint /bin/sh "$image" -c '! ls /etc/ssh/ssh_host_* 2>/dev/null' ||
    fail "The image contains SSH host keys."

docker volume create "$name" >/dev/null
docker run --rm -i -v "$name:/data" --entrypoint /bin/sh "$image" -c 'cat > /data/options.json' \
    <<<'{"APP_MODE":"production","SERVER_HOST":"127.0.0.1","SERVER_PORT":443,"PAT_TOKEN":"","SSH_PORT":2222}'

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

start
echo "ok  SSH and the page answer"
ssh_options='-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR'
inside 'printf "#!/bin/sh\necho root\n" > /tmp/askpass; chmod +x /tmp/askpass'
login='export SSH_ASKPASS=/tmp/askpass SSH_ASKPASS_REQUIRE=force;'
[ "$(inside "$login ssh -n $ssh_options -p 2222 root@127.0.0.1 'whoami; locale charmap'" | tr '\n' ' ')" = "root UTF-8 " ] ||
    fail "Signing in over SSH does not work, or the terminal is not UTF-8."
echo "ok  sign in over SSH, UTF-8"
inside "$login echo hello > /tmp/a; echo 'put /tmp/a /tmp/b' | sftp -q $ssh_options -P 2222 root@127.0.0.1 >/dev/null; grep -q hello /tmp/b" ||
    fail "Files (SFTP) does not work."
echo "ok  Files"
inside 'grep -lz "^/app/agent" /proc/[0-9]*/cmdline >/dev/null 2>&1' || fail "The agent is not running."
echo "ok  the agent runs"

# Home Assistant replaces the container on every update; /data stays.
before=$(host_key)
start
[ -n "$before" ] && [ "$before" = "$(host_key)" ] ||
    fail "The box's SSH host key changed when the container was replaced; the agent would refuse Terminal and Files."
echo "ok  same SSH host key in a new container"
