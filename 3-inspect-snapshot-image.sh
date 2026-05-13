#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/common.sh"

guard_dockerhub_user
require_command "$DOCKER"

IMAGE="$(snapshot_image)"

"$DOCKER" image inspect "$IMAGE" >/dev/null
"$DOCKER" run --rm "$IMAGE" test -f /var/lib/tomcat/webapps/ROOT.war
"$DOCKER" run --rm "$IMAGE" test -f /var/lib/killbill/killbill.properties
"$DOCKER" run --rm "$IMAGE" test -f /var/lib/tomcat/conf/Catalina/localhost/rewrite.config
"$DOCKER" run --rm "$IMAGE" /usr/share/tomcat/bin/version.sh | grep -F "Apache Tomcat/$TOMCAT_VERSION"

printf 'Image exists and contains /var/lib/tomcat/webapps/ROOT.war: %s\n' "$IMAGE"
printf 'Image contains placeholder /var/lib/killbill/killbill.properties\n'
printf 'Image contains empty Tomcat rewrite.config placeholder\n'
printf 'Image reports Apache Tomcat/%s\n' "$TOMCAT_VERSION"
