# homeassistant

Launcher for OpenCode in its own Docker container, for working with Home Assistant systems.

Keep project configuration in this folder. `opencode.json` contains the Home Assistant MCP connections. OpenCode stores logins, sessions and runtime state separately in `~/.config/opencode-docker-ha/` on the Mac.

## Requirements

- Docker
- The `opencode-docker` image (built by running `bin/opencode-docker.sh` in the backend repo once), or set `HA_IMAGE`

## Usage

```
./ha-docker.sh login openai          # or: claude-agent
./ha-docker.sh shell                 # optional: add another server from this folder
  opencode mcp add ha-home --url http://host.docker.internal:8123/api/mcp/assist
  exit
./ha-docker.sh                       # start the TUI; /mcps shows the servers
./ha-docker.sh stop
```

Enable Model Context Protocol in each Home Assistant (Settings > System > AI). In OpenCode, use `/mcps` to sign in with a restricted, non-admin HA account. The summerhouse server is configured as `ha-sommerhus`.

## Secrets

Keep tokens and credentials out of this repository. Use OpenCode's OAuth sign-in for Home Assistant.
