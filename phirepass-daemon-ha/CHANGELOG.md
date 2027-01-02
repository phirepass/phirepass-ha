# Changelog

All notable changes to this add-on are documented here.

## 1.3.37-467

- Security: an SSH server that a service points to can no longer fill the agent's memory, or change its host key in the middle of a session.
- When this box changes networks, it is back in the dashboard within seconds.
- Agent 0.1.467.

## 1.3.36-462

- Agent 0.1.462. No change in behaviour on this box: seeing, naming and removing the devices of a VPN works on Linux machines with the .deb or .rpm agent.

## 1.3.35-460

- Agent 0.1.460: dependency updates only, no change in behaviour.
- Versions 1.3.32 to 1.3.34 were never published, so updating to them failed. This version replaces them.

## 1.3.34-460

- Bump version

## 1.3.33-460

- Agent 0.1.460. Dependency updates

## 1.3.31-456

- Agent 0.1.456. No change in behaviour on this box: removing a VPN phone that never connected works on Linux machines with the .deb or .rpm agent.

## 1.3.30-455

- Agent 0.1.455. No change in behaviour on this box: adding a phone to a VPN without a command works on Linux machines with the .deb or .rpm agent.

## 1.3.29-454

- Reach your own WireGuard server through PhirePass, without opening a port on your router. It can be one on your home network, or a WireGuard add-on on this box. Add it with the VPN icon in the PhirePass dashboard.
- Agent 0.1.454.

## 1.3.28-453

- Agent 0.1.453. No change in behaviour: this release changed PhirePass's server and its alerts only.

## 1.3.27-452

- Agent 0.1.452. No change in behaviour: these releases changed PhirePass's server and phone app, and a detail of the agent's own upgrade command, which the add-on does not use.

## 1.3.26-447

- Agent 0.1.447. No change in behaviour: these releases changed PhirePass's server and phone app only.

## 1.3.25-443

- The add-on asks Home Assistant for fewer rights. It no longer gets direct access to the box's memory (`/dev/mem`), or the rights to administer the system, reach the hardware directly and set the clock. PhirePass never used them.
- Terminal, Files, device discovery and waking devices work as before. In Terminal, commands such as `mount` or setting the date no longer have the rights they need.
- Agent 0.1.443, as before.

## 1.3.24-443

- New option `SSH_PASSWORD`: the password that root signs in with over SSH and Files. After you set it, change the password saved in your SSH and Files services in PhirePass too.
- If you leave it empty, a box that already has the add-on keeps the password `root`, and the log warns about it. A new box makes its own password and shows it in the add-on's Log tab on every start.
- Options that contain `$`, a backtick or a backslash now arrive exactly as you typed them.
- The option `APP_MODE` is gone. The add-on always runs in production mode, which was the default.
- Agent 0.1.443, as before.

## 1.3.23-443

- Agent 0.1.443. No change in behaviour: these releases changed how PhirePass is built, tested and packaged.
- The add-on is now called PhireAgent, and has PhireAgent's icon, the same as the phone app. Your box keeps its node and settings.

## 1.3.22-438

- Your box now downloads the add-on's finished image, about 100 MB, instead of building it. Updates are quicker, and every box runs exactly what was tested.
- Agent 0.1.438, as before.

## 1.3.21-438

- No change in behaviour. The add-on's image is now also published on Docker Hub, tested on both kinds of machine. A later version will download it instead of building it on your box.
- Agent 0.1.438, as before.

## 1.3.20-438

- A much smaller download: about 94 MB instead of 816 MB on amd64. The add-on no longer carries PhirePass's build tools (compilers, Rust, Go). The shell keeps btop, htop, curl, vim, less, sudo, git and jq.
- Each box now has its own SSH host key, kept across restarts and updates. Before, every add-on had the same one. SSH and Files services to the add-on itself keep working without a change.
- Agent 0.1.438, as before.

## 1.3.19-438

- Agent 0.1.438. No change in behaviour: these releases changed PhirePass's server and phone app only.

## 1.3.18-436

- Agent 0.1.436. When an SSH host key changes, or a remote desktop does not answer, the message no longer shows the service's address to people you share it with. The agent's log keeps it.

## 1.3.17-433

- Agent 0.1.433. No change in behaviour: that release changed PhirePass's server only.

## 1.3.16-432

- Agent 0.1.432. The dashboard can now show how far this box is from PhirePass, and the box can run Ping monitors: it pings an address, or times a connection to a port.

## 1.3.15-431

- Agent 0.1.431. No change in behaviour. The add-on's name in Home Assistant, its sidebar title and its own page now say PhirePass, the correct spelling.

## 1.3.14-430

- Agent 0.1.430. No change in behaviour: the agent's SSH test image moved to Alpine 3.25.

## 1.3.13-429

- Agent 0.1.429. No change in behaviour: a test layout fix in the agent's source.

## 1.3.12-428

- Agent 0.1.428. The agent reports the result of its upgrades to the dashboard. Upgrades from the dashboard do not apply here: the add-on is upgraded through Home Assistant, and the dashboard says so.

## 1.3.11-426

- Agent 0.1.426. Saving a file in the browser editor no longer risks leaving it empty when the connection drops or the disk fills. Deleting a folder with too many files is refused before anything is deleted. Connecting to an SSH server that never answers gives up after 20 seconds. A folder with thousands of files opens in parts, up to 100,000 entries

## 1.3.10-425

- Agent 0.1.425. A box with no saved identity says so plainly, no longer "stored node_id is nil". When its token is refused as in use by a machine that is really this box with its identity lost, the log says to unbind that machine in the dashboard and restart: it comes back as a new node

## 1.3.9-422

- Agent 0.1.422. `phirepass status` names the token the box signed in with

## 1.3.8-421

- Agent 0.1.421. A token now signs in one machine only. `phirepass logout` signs the box out in PhirePass and frees its token; the log says why a login was refused
- The box's PhirePass identity is now kept in `/data`, so it stays the same node after an update or a rebuild. Before, each new container could sign in as a new node
- A refused `PAT_TOKEN` no longer stops the add-on. The log says why it was refused, and a box that is already signed in starts with the identity it has. This is needed before PhirePass signs each token in on one machine only, and it also keeps an expired token from taking the box offline

## 1.3.7-419

- Agent 0.1.419. The agent logs the frames it sends by their code only, never their contents. The other changes are on the server, so a phone running PhireAgent can be woken when PhirePass runs more than one server. The add-on works as before

## 1.3.6-418

- Agent 0.1.418. What changed in the agent is for phones running PhireAgent: turning Share location off now has the server forget the phone's position. The add-on works as before

## 1.3.5-417

- Agent 0.1.417. The agent now creates its control socket's folder when it is missing, and its own images log at `info`. The add-on already had both, so it works as before

## 1.3.4-415

- Agent 0.1.415. What changed in the agent since 0.1.405 is for phones running PhireAgent. The add-on works as before
- `SERVER_HOST` and `SERVER_PORT` default to `api.phirepass.com` and `443`, so a new install needs only `PAT_TOKEN`. An installed add-on keeps the values it has
- The PhirePass dashboard can now walk you through adding this add-on: Add → Home Assistant gives the repository, a token and the three options to set

## 1.3.3-405

- New `phirepass status` command: run in the add-on's terminal, it shows the agent's version and whether it is connected to the server
- The agent's new `phirepass upgrade` command is for deb and rpm installs. Here it changes nothing and points to Update in Home Assistant, which is still how the add-on is upgraded

## 1.3.2-392

- Apps that keep their sign-in token in the `Authorization` header now work through PhirePass. Vaultwarden, Portainer and most single-page apps used to log in and then fail at once, because the agent dropped that header. A service with a username and password set in PhirePass still sends those instead

## 1.3.1-390

- A local service that accepts a connection but never answers a WebSocket upgrade is given up on after 25 seconds with an "upstream did not answer" error, instead of holding the request for ever
- `STATS_REFRESH_INTERVAL` is kept between 1 and 60 seconds; 0 used to stop the agent at start-up

## 1.3.0-387

- Device discovery: the agent can list the devices on your LAN, with their names, addresses and makers, and whether each is online. Off until you switch it on for this node in PhirePass (node → Features)
- Wake-on-LAN: the agent can wake a sleeping device on your LAN from PhirePass. A separate switch, also off until you turn it on
- Runs on the host's network, which both features need. The add-on's SSH server and nginx page now listen on 127.0.0.1 only, so this exposes nothing new to the LAN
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
