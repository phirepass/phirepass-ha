# Changelog

All notable changes to this add-on are documented here.

## 1.2.7-377

Agent 0.1.373 → 0.1.377.

- Reconnects within about 2 seconds for the first 30 seconds after losing the server (e.g. during a server restart), then backs off as before
- Adding, editing or removing a service no longer pauses the connection while the service is checked
- Sign-in errors and RDP handshake replies are no longer lost when the connection is busy
- Proxied request URLs are logged without their query string, and credential headers are masked, so tokens such as Plex's no longer land in the logs
- A local service that does not answer now times out after 25 seconds with a clear "upstream did not respond" error
- Dependency updates

## 1.0.93-283

- WebSocket support for http proxy
