#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/common.sh"

require_safe_temp_path "$COMPOSE_OVERRIDE"
rm -f "$COMPOSE_OVERRIDE"

printf 'Removed temporary compose override: %s\n' "$COMPOSE_OVERRIDE"
