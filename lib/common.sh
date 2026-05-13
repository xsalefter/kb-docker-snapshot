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
WAR="${WAR:-$KB_REPO/profiles/killbill/target/killbill-profiles-killbill-$KB_VERSION.war}"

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
  require_command git
  git -C "$KB_REPO" rev-parse --short=12 HEAD
}

snapshot_image() {
  local sha
  sha="${KB_GIT_SHA:-$(kb_git_sha)}"
  printf '%s/killbill:%s-%s\n' "$DOCKERHUB_USER" "$KB_VERSION" "$sha"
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
  printf 'Image:           %s\n' "$(snapshot_image)"
}
