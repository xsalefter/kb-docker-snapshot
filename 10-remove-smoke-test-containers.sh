#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/common.sh"

require_command "$DOCKER"

if [[ -f "$COMPOSE_OVERRIDE" ]]; then
  SNAPSHOT_IMAGE="$(snapshot_image)" "$DOCKER" compose \
    -p "$COMPOSE_PROJECT_NAME-mysql" \
    -f "$MYSQL_COMPOSE" \
    -f "$COMPOSE_OVERRIDE" \
    down || true

  SNAPSHOT_IMAGE="$(snapshot_image)" "$DOCKER" compose \
    -p "$COMPOSE_PROJECT_NAME-postgresql" \
    -f "$POSTGRESQL_COMPOSE" \
    -f "$COMPOSE_OVERRIDE" \
    down || true
else
  printf 'No compose override found at %s\n' "$COMPOSE_OVERRIDE"
fi
