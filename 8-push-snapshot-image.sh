#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/common.sh"

guard_dockerhub_user
require_command "$DOCKER"

IMAGE="$(snapshot_image)"

case "$IMAGE" in
  killbill/*) die "Refusing to push to the official killbill namespace: $IMAGE" ;;
esac

"$DOCKER" image inspect "$IMAGE" >/dev/null
"$DOCKER" push "$IMAGE"

printf 'Pushed image: %s\n' "$IMAGE"
