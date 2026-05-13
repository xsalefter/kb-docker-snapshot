#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/common.sh"

guard_dockerhub_user
require_command "$DOCKER"
require_file "$POSTGRESQL_COMPOSE"
require_file "$COMPOSE_OVERRIDE"

IMAGE="$(snapshot_image)"
"$DOCKER" image inspect "$IMAGE" >/dev/null

SNAPSHOT_IMAGE="$IMAGE" "$DOCKER" compose \
  -p "$COMPOSE_PROJECT_NAME-postgresql" \
  -f "$POSTGRESQL_COMPOSE" \
  -f "$COMPOSE_OVERRIDE" \
  up
