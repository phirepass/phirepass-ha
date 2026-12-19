# Changelog

All notable changes to this add-on are documented here.

## Unreleased

- Runs on the host's network, so the agent can find the devices on your LAN and wake them with Wake-on-LAN once you switch these on for the node in PhirePass (needs agent 0.1.387)
- The add-on's SSH server and nginx page listen on 127.0.0.1 only, so running on the host's network exposes nothing new to the LAN
- New `SSH_PORT` option (default 22) for when another add-on already uses port 22; the add-on log says so when the port is taken

## 1.2.7-377

- Serves several HTTP services per node: a request for a named service reaches that service or fails, and never falls back to the first one
- Sends small frames to the server without waiting (`TCP_NODELAY`), removing a delay of up to ~40ms on responses and keystrokes
- Reconnects within about 2 seconds for the first 30 seconds after losing the server, then backs off as before
- Adding, editing or removing a service no longer pauses the connection while the service is checked; changes are applied one at a time, in order
- Sign-in errors and RDP handshake replies are no longer dropped when the connection is busy
- Proxied requests are logged at debug level, without their query string and with credential headers masked, so tokens such as Plex's no longer reach the logs
- A local HTTP service that does not answer times out after 25 seconds with an "upstream did not respond" error
- Dependency updates: russh 0.66.2, rustls 0.23.49, tokio 1.54.2

## 1.0.93-283

- WebSocket support for http proxy
