#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/common.sh"

guard_dockerhub_user
require_file "$MYSQL_COMPOSE"
require_file "$POSTGRESQL_COMPOSE"

mkdir -p "$(dirname -- "$COMPOSE_OVERRIDE")"

cat > "$COMPOSE_OVERRIDE" <<'YAML'
services:
  killbill:
    image: ${SNAPSHOT_IMAGE}
YAML

printf 'Created temporary compose override: %s\n' "$COMPOSE_OVERRIDE"
printf 'It points the killbill service to: %s\n' "$(snapshot_image)"
