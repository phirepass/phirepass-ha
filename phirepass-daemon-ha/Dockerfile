# syntax=docker/dockerfile:1

FROM dimitrmok/phirepass-agent:0.1.460 AS binary

FROM debian:trixie-slim AS base

# The add-on needs nginx, OpenSSH, jq and ca-certificates; locales gives the
# terminal UTF-8. The rest is for people who open a shell in the add-on.
# The SSH host keys the package makes are removed: run.sh gives each box its own.
RUN apt-get update && \
    apt-get upgrade -y --no-install-recommends && \
    apt-get install -y --no-install-recommends \
        nginx openssh-server openssh-sftp-server jq ca-certificates locales \
        btop htop curl vim-tiny less sudo git && \
    rm -rf /var/lib/apt/lists/* && \
    ln -s vim.tiny /usr/bin/vim && \
    mkdir -p /var/run/sshd && \
    sed -i 's/^# *en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen && \
    locale-gen && \
    rm -f /etc/ssh/ssh_host_*

ENV LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8

WORKDIR /app

COPY rootfs /
COPY --from=binary /app/agent /app/agent

RUN chmod +x /app/agent
RUN ln -s /app/agent /usr/local/bin/phirepass
RUN ln -s /app/agent /usr/local/bin/phirepass-agent

RUN chmod +x /app/run.sh

RUN echo "alias btop='btop --utf-force'" >> /root/.bashrc

ENV RUST_LOG=info

EXPOSE 8080
EXPOSE 8081

CMD [ "/app/run.sh" ]
