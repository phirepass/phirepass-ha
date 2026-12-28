# PhirePass Home Assistant Addon

[![Open your Home Assistant instance and show the add add-on repository dialog with a specific repository URL pre-filled.](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2Fdimitrmo%2Fphirepass-ha)

PhirePass addon for Home Assistant integration.

## Installation

1. Add this repository to Home Assistant
2. Navigate to Settings → Add-ons → Add-on Store
3. Install PhireAgent
4. Set `PAT_TOKEN` to a token from your PhirePass dashboard
5. Start the addon

## Configuration

| Option | Default | Description |
|---|---|---|
| `PAT_TOKEN` | empty | Token the agent signs in with on first start. |
| `SERVER_HOST`, `SERVER_PORT` | `api.phirepass.com`, `443` | The PhirePass server the agent connects to. |
| `SSH_PORT` | `22` | Port of the add-on's own SSH server, on `127.0.0.1`. Change it if another add-on, such as Terminal & SSH, already uses 22, and point the node's SSH service in PhirePass at the new port. |

## Network

The add-on runs on the host's network (`host_network: true`), so its agent sees your LAN: device discovery lists the devices on it, and Wake-on-LAN can wake them. Both are off until you switch them on in the node's Features tab in PhirePass.

Nothing new is reachable from the LAN. The add-on's SSH server and its nginx page listen on `127.0.0.1` only, and the agent only dials out to the server.

## Usage

Once the agent has signed in, the Home Assistant host appears as a node in your PhirePass dashboard, where you can open its services.

## Support

For issues or questions, please visit the project repository.
