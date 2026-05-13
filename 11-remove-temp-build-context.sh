#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/common.sh"

require_safe_temp_path "$CONTEXT_DIR"
rm -rf "$CONTEXT_DIR"

printf 'Removed temporary Docker build context: %s\n' "$CONTEXT_DIR"
