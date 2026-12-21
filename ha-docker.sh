#!/usr/bin/env bash
# Run OpenCode in a container that is isolated from bin/opencode-docker.sh.
# Everything (providers, MCP servers for your Home Assistant systems, sessions)
# is configured inside OpenCode and persists in ~/.config/opencode-docker-ha on
# the Mac. Nothing from the Mac's own OpenCode, AWS, GitHub or StrongDM is shared.
#
# Mounted: ~/.config/opencode-docker-ha/{config,data,state,claude} and this git
# repository (the directory of this script) as the working directory, and the
# Mac's $TMPDIR read-only so pasted screenshots can be opened. Nothing else.
#
# Reuses the image built by bin/opencode-docker.sh (run that once first).
#
# Usage:
#   ha-docker.sh [opencode args...]   start the TUI (starts the server if needed)
#   ha-docker.sh login <provider>     connect a provider (openai, claude-agent)
#   ha-docker.sh shell                bash in the container, e.g. to run
#                                     `opencode mcp add --global ...`
#   ha-docker.sh stop                 stop the container
#
# Environment overrides: HA_WORKDIR, HA_STATE_ROOT, HA_IMAGE.
set -euo pipefail

NAME="opencode-docker-ha"
PORT=4096
SERVER_URL="http://127.0.0.1:$PORT"
STATE_ROOT="${HA_STATE_ROOT:-$HOME/.config/opencode-docker-ha}"
WORK_MOUNT="/home/node/homeassistant"

script_path="${BASH_SOURCE[0]}"
while [[ -L "$script_path" ]]; do
  link="$(readlink "$script_path")"
  [[ "$link" == /* ]] && script_path="$link" || script_path="$(dirname "$script_path")/$link"
done
# The working directory is this git repository.
WORKDIR="${HA_WORKDIR:-$(cd "$(dirname "$script_path")" && pwd -P)}"

container_running() { [[ -n "$(docker ps -q --filter "name=^${NAME}\$")" ]]; }

if [[ "${1:-}" == stop ]]; then
  docker stop "$NAME" >/dev/null 2>&1 && echo "Stopped $NAME." || echo "$NAME is not running."
  exit 0
fi

IMAGE="${HA_IMAGE:-$(docker image ls --format '{{.Repository}}:{{.Tag}}' opencode-docker | head -n 1)}"
[[ -n "$IMAGE" ]] || { echo "No opencode-docker image found. Run bin/opencode-docker.sh once to build it, or set HA_IMAGE." >&2; exit 1; }

mkdir -p "$STATE_ROOT"/{config,data,state,claude}
chmod 700 "$STATE_ROOT"

HASH="$( { cat "$script_path"; printf '%s' "$IMAGE" "$WORKDIR"; } | cksum | cut -d' ' -f1)"

start_server() {
  OPENCODE_PASSWORD="$(openssl rand -hex 24)"
  export OPENCODE_PASSWORD

  # Pasted images land in $TMPDIR; mount it read-only at its resolved path
  # (/var is a symlink to /private/var) so their paths work in the container.
  local tmp_args=() d
  if [[ -n "${TMPDIR:-}" && -d "$TMPDIR" ]]; then
    d="$(cd "$TMPDIR" && pwd -P)"
    tmp_args=(-v "$d":"$d":ro)
  fi

  docker run -d --rm --init --name "$NAME" \
    -v "$WORKDIR":"$WORK_MOUNT" \
    ${tmp_args[@]+"${tmp_args[@]}"} \
    -v "$STATE_ROOT/config":/home/node/.config/opencode \
    -v "$STATE_ROOT/data":/home/node/.local/share/opencode \
    -v "$STATE_ROOT/state":/home/node/.local/state/opencode \
    -v "$STATE_ROOT/claude":/home/node/.claude \
    --add-host host.docker.internal:host-gateway \
    --label "opencode-docker-ha.hash=$HASH" \
    -e CLAUDE_CONFIG_DIR=/home/node/.claude \
    -e OPENCODE_CLAUDE_PATH=/usr/local/bin/claude \
    -e OPENCODE_PASSWORD \
    -w "$WORK_MOUNT" \
    "$IMAGE" serve --hostname 127.0.0.1 --port "$PORT" >/dev/null

  local i
  for ((i = 0; i < 120; i++)); do
    docker exec "$NAME" bash -c "echo >/dev/tcp/127.0.0.1/$PORT" 2>/dev/null && return 0
    container_running || break
    sleep 0.5
  done
  echo "The OpenCode server did not start. Container log:" >&2
  docker logs "$NAME" 2>&1 | tail -n 30 >&2 || true
  docker stop -t 2 "$NAME" >/dev/null 2>&1 || true
  return 1
}

if container_running; then
  running_hash="$(docker inspect -f '{{index .Config.Labels "opencode-docker-ha.hash"}}' "$NAME" 2>/dev/null || true)"
  if [[ "$running_hash" != "$HASH" ]]; then
    echo "The script or image changed; restarting $NAME (ends running sessions) ..." >&2
    docker stop -t 10 "$NAME" >/dev/null
    for ((i = 0; i < 40 && $(docker ps -aq --filter "name=^${NAME}\$" | wc -l) > 0; i++)); do sleep 0.5; done
  fi
fi

if ! container_running; then
  echo "Starting $NAME ..." >&2
  start_server
fi

OPENCODE_PASSWORD="$(docker exec "$NAME" printenv OPENCODE_PASSWORD)"
export OPENCODE_PASSWORD

case "${1:-}" in
  shell)
    exec docker exec -it -e OPENCODE_PASSWORD -w "$WORK_MOUNT" "$NAME" bash ;;
  login)
    provider="${2:-}"
    [[ -n "$provider" ]] || { echo "Usage: $0 login <provider>   (e.g. openai, claude-agent)" >&2; exit 2; }
    [[ "$provider" == claude-agent ]] && { docker exec -it "$NAME" claude auth login || true; }
    exec docker exec -it -e OPENCODE_PASSWORD "$NAME" opencode auth login "$provider" --server "$SERVER_URL" ;;
esac

exec docker exec -it -e OPENCODE_PASSWORD -w "$WORK_MOUNT" "$NAME" opencode --server "$SERVER_URL" "$@"
