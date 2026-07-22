#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

DOCKER="${DOCKER:-docker}"
DOCKERHUB_USER="${DOCKERHUB_USER:-xsalefter}"
KB_REPO="${KB_REPO:-/mnt/data/vcs/git/github/killbill/killbill}"
KB_CLOUD_REPO="${KB_CLOUD_REPO:-/mnt/data/vcs/git/github/killbill/killbill-cloud}"
CATALOG_PLUGIN_TEST_REPO="${CATALOG_PLUGIN_TEST_REPO:-/mnt/data/vcs/git/github/killbill/killbill-catalog-plugin-test}"
KB_VERSION="${KB_VERSION:-0.26.0-SNAPSHOT}"
JDK_VERSION="${JDK_VERSION:-21}"
TOMCAT_MAJOR_VERSION="${TOMCAT_MAJOR_VERSION:-10}"
TOMCAT_VERSION="${TOMCAT_VERSION:-10.1.54}"
WORK_DIR="${WORK_DIR:-$ROOT_DIR/.tmp}"
CONTEXT_DIR="${CONTEXT_DIR:-$WORK_DIR/context}"
COMPOSE_OVERRIDE="${COMPOSE_OVERRIDE:-$WORK_DIR/docker-compose.snapshot.override.yml}"
COMPOSE_PROJECT_NAME="${COMPOSE_PROJECT_NAME:-kb-docker-snapshot}"

MYSQL_COMPOSE="${MYSQL_COMPOSE:-$CATALOG_PLUGIN_TEST_REPO/docker/docker-compose.ci.mysql.yml}"
POSTGRESQL_COMPOSE="${POSTGRESQL_COMPOSE:-$CATALOG_PLUGIN_TEST_REPO/docker/docker-compose.ci.postgresql.yml}"

# WAR_URL lets the WAR be fetched from a remote location (e.g. Maven Central)
# instead of a local Kill Bill build. When set, WAR defaults to a cached path
# under WORK_DIR; otherwise WAR defaults to the local build output.
WAR_URL="${WAR_URL:-}"
if [[ -n "$WAR_URL" ]]; then
  WAR="${WAR:-$WORK_DIR/downloaded-killbill-$KB_VERSION.war}"
else
  WAR="${WAR:-$KB_REPO/profiles/killbill/target/killbill-profiles-killbill-$KB_VERSION.war}"
fi

die() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

require_command() {
  command -v "$1" >/dev/null 2>&1 || die "Missing required command: $1"
}

require_file() {
  [[ -f "$1" ]] || die "Missing required file: $1"
}

require_dir() {
  [[ -d "$1" ]] || die "Missing required directory: $1"
}

guard_dockerhub_user() {
  [[ -n "$DOCKERHUB_USER" ]] || die "DOCKERHUB_USER must not be empty"
  [[ "$DOCKERHUB_USER" != "killbill" ]] || die "Refusing to use the official Docker Hub namespace: killbill"
}

kb_git_sha() {
  if [[ -n "${KB_GIT_SHA:-}" ]]; then
    printf '%s\n' "$KB_GIT_SHA"
    return
  fi
  if [[ -n "$WAR_URL" ]]; then
    # No local Kill Bill checkout to derive a SHA from; use a short digest of
    # the WAR_URL so distinct remote WARs still get distinct tags.
    require_command sha256sum
    printf '%s' "$WAR_URL" | sha256sum | cut -c1-12
    return
  fi
  require_command git
  git -C "$KB_REPO" rev-parse --short=12 HEAD
}

snapshot_image() {
  printf '%s/killbill:%s-%s\n' "$DOCKERHUB_USER" "$KB_VERSION" "$(kb_git_sha)"
}

download_war() {
  [[ -n "$WAR_URL" ]] || return 0
  if [[ -f "$WAR" ]]; then
    printf 'Using cached WAR: %s\n' "$WAR"
    return 0
  fi
  require_command curl
  mkdir -p "$(dirname -- "$WAR")"
  printf 'Downloading WAR from %s\n' "$WAR_URL"
  curl -fsSL "$WAR_URL" -o "$WAR.part"
  mv "$WAR.part" "$WAR"
  printf 'Saved WAR to %s\n' "$WAR"
}

require_safe_temp_path() {
  case "$1" in
    "$ROOT_DIR"/.tmp/*|"$ROOT_DIR"/.tmp) ;;
    *) die "Refusing to remove non-temp path: $1" ;;
  esac
}

print_config() {
  printf 'Docker Hub user: %s\n' "$DOCKERHUB_USER"
  printf 'Kill Bill repo:  %s\n' "$KB_REPO"
  printf 'Kill Bill cloud: %s\n' "$KB_CLOUD_REPO"
  printf 'Version:         %s\n' "$KB_VERSION"
  printf 'JDK version:     %s\n' "$JDK_VERSION"
  printf 'Tomcat version:  %s\n' "$TOMCAT_VERSION"
  printf 'WAR:             %s\n' "$WAR"
  if [[ -n "$WAR_URL" ]]; then
    printf 'WAR URL:         %s\n' "$WAR_URL"
  fi
  printf 'Image:           %s\n' "$(snapshot_image)"
}
