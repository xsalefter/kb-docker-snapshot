#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/common.sh"

guard_dockerhub_user
require_command "$DOCKER"

SOURCE_IMAGE="$(snapshot_image)"

case "$SOURCE_IMAGE" in
  killbill/*) die "Refusing to push to the official killbill namespace: $SOURCE_IMAGE" ;;
esac

"$DOCKER" image inspect "$SOURCE_IMAGE" >/dev/null

DEFAULT_PUBLISH_TAG="$KB_VERSION-SNAPSHOT"
PUBLISH_TAG="${PUBLISH_TAG:-}"

if [[ -z "$PUBLISH_TAG" && -t 0 ]]; then
  read -r -p "Tag to publish as [$DEFAULT_PUBLISH_TAG]: " PUBLISH_TAG
fi

PUBLISH_TAG="${PUBLISH_TAG:-$DEFAULT_PUBLISH_TAG}"

TARGET_IMAGE="$DOCKERHUB_USER/killbill:$PUBLISH_TAG"

case "$TARGET_IMAGE" in
  killbill/*) die "Refusing to push to the official killbill namespace: $TARGET_IMAGE" ;;
esac

if [[ "$TARGET_IMAGE" != "$SOURCE_IMAGE" ]]; then
  "$DOCKER" tag "$SOURCE_IMAGE" "$TARGET_IMAGE"
fi

"$DOCKER" push "$TARGET_IMAGE"

printf 'Built from:    %s\n' "$SOURCE_IMAGE"
printf 'Pushed image:  %s\n' "$TARGET_IMAGE"
