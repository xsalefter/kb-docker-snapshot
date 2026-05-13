#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/common.sh"

guard_dockerhub_user
require_command "$DOCKER"
require_file "$CONTEXT_DIR/Dockerfile"
require_file "$CONTEXT_DIR/killbill.war"

IMAGE="$(snapshot_image)"
SHA="${KB_GIT_SHA:-$(kb_git_sha)}"

case "$IMAGE" in
  killbill/*) die "Refusing to build an image in the official killbill namespace: $IMAGE" ;;
esac

"$DOCKER" build \
  --build-arg JDK_VERSION="$JDK_VERSION" \
  --build-arg TOMCAT_MAJOR_VERSION="$TOMCAT_MAJOR_VERSION" \
  --build-arg TOMCAT_VERSION="$TOMCAT_VERSION" \
  --build-arg KB_VERSION="$KB_VERSION" \
  --build-arg KB_GIT_SHA="$SHA" \
  -t "$IMAGE" \
  "$CONTEXT_DIR"

printf 'Built image: %s\n' "$IMAGE"
