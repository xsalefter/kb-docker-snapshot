# Kill Bill Docker Snapshot Context

This file is the current handoff for the unofficial Kill Bill snapshot Docker
work. It replaces the older planning notes.

## Repositories

- Catalog plugin test repo:
  `/mnt/data/vcs/git/github/killbill/killbill-catalog-plugin-test`
- Kill Bill app repo:
  `/mnt/data/vcs/git/github/killbill/killbill`
- Kill Bill Cloud repo:
  `/mnt/data/vcs/git/github/killbill/killbill-cloud`
- Snapshot script repo:
  `/mnt/data/vcs/git/github/xsalefter/kb-docker-snapshot`

## Current Snapshot

- Docker Hub namespace: `xsalefter`
- Kill Bill version: `0.26.0-SNAPSHOT`
- Current Kill Bill source SHA: `52c018651cf7`
- Current image tag used by compose:
  `xsalefter/killbill:0.26.0-SNAPSHOT-52c018651cf7`
- WAR path:
  `/mnt/data/vcs/git/github/killbill/killbill/profiles/killbill/target/killbill-profiles-killbill-0.26.0-SNAPSHOT.war`

The snapshot scripts compute the image tag from the current Kill Bill git SHA.
If the Kill Bill source changes, rebuild and update the compose image tag.

## Compose Files

These files now use the unofficial snapshot image:

- `docker/docker-compose.ci.mysql.yml`
- `docker/docker-compose.ci.postgresql.yml`

Both currently set:

```yaml
image: xsalefter/killbill:0.26.0-SNAPSHOT-52c018651cf7
```

The database images remain the existing Kill Bill images:

- `killbill/mariadb:0.24`
- `killbill/postgresql:0.24`

## Snapshot Scripts

Scripts live in:

```text
/mnt/data/vcs/git/github/xsalefter/kb-docker-snapshot
```

Normal flow:

```sh
./1-create-temp-build-context.sh
./2-build-snapshot-image.sh
./3-inspect-snapshot-image.sh
./4-create-temp-compose-override.sh
./5-smoke-test-mysql.sh
./7-login-docker-hub.sh
./8-push-snapshot-image.sh
./9-logout-docker-hub.sh
```

Optional PostgreSQL smoke test:

```sh
./6-smoke-test-postgresql.sh
```

Cleanup:

```sh
./10-remove-smoke-test-containers.sh
./11-remove-temp-build-context.sh
./12-remove-temp-compose-override.sh
```

Defaults are in `lib/common.sh`:

```sh
DOCKERHUB_USER=xsalefter
KB_VERSION=0.26.0-SNAPSHOT
JDK_VERSION=21
TOMCAT_MAJOR_VERSION=10
TOMCAT_VERSION=10.1.54
```

The scripts refuse `DOCKERHUB_USER=killbill` to avoid pushing to the official
Docker Hub namespace.

### Using a remote WAR instead of a local build

By default `WAR` points at the local Kill Bill build output
(`$KB_REPO/profiles/killbill/target/killbill-profiles-killbill-$KB_VERSION.war`).
To build from a WAR published elsewhere (e.g. Maven Central) instead, set
`WAR_URL`:

```sh
WAR_URL="https://repo1.maven.org/maven2/org/kill-bill/billing/killbill-profiles-killbill/0.25.1/killbill-profiles-killbill-0.25.1.war" \
KB_VERSION=0.25.1 \
./1-create-temp-build-context.sh
```

`1-create-temp-build-context.sh` downloads `WAR_URL` into `.tmp/` (caching it
for reruns) and uses it as the build context WAR. `KB_REPO`'s `LICENSE` and
`KB_CLOUD_REPO`'s `killbill.sh` template are still required from the local
checkouts.

When `WAR_URL` is set, the image tag's SHA suffix is derived from a digest of
`WAR_URL` instead of `KB_REPO`'s git HEAD (since the WAR isn't necessarily
built from that checkout). Set `KB_GIT_SHA` explicitly to control the suffix,
e.g. `KB_GIT_SHA=maven`.

### Choosing the published tag

`2-build-snapshot-image.sh` always builds and tags the image locally as
`<DOCKERHUB_USER>/killbill:<KB_VERSION>-<sha>` (the "source" tag).
`8-push-snapshot-image.sh` re-tags that source image under a separate
"publish" tag before pushing, so you don't accumulate a new SHA-suffixed tag
on Docker Hub every build:

- Set `PUBLISH_TAG` to push under an explicit tag, e.g.
  `PUBLISH_TAG=0.25.1 ./8-push-snapshot-image.sh`.
- If `PUBLISH_TAG` is unset and the script is run interactively, it prompts
  for a tag (press Enter to accept the default).
- If `PUBLISH_TAG` is unset and there's no interactive terminal (e.g. CI), it
  defaults to `<KB_VERSION>-SNAPSHOT`, e.g.
  `xsalefter/killbill:0.25.1-SNAPSHOT`.

Re-running the push with the same `PUBLISH_TAG` overwrites/replaces that tag
on Docker Hub rather than creating a new one.

## Generated Image Behavior

The generated Dockerfile:

- Uses `killbill/killbill:latest` as the parent image.
- Installs OpenJDK 21 and points `/usr/lib/jvm/default-java` at it.
- Downloads and installs Apache Tomcat `10.1.54` under `/opt`.
- Relinks `/usr/share/tomcat` to that Tomcat installation.
- Copies the local Kill Bill snapshot WAR to `/var/lib/tomcat/webapps/ROOT.war`.
- Copies `killbill-cloud/docker/templates/killbill/tagged/killbill.sh`.
- Copies the Kill Bill `LICENSE` into the image.
- Creates empty placeholders:
  `/var/lib/killbill/killbill.properties`
  `/var/lib/tomcat/conf/Catalina/localhost/rewrite.config`

The placeholders are intentional:

- `killbill-cloud/docker/README.adoc:80` says Docker configuration should come
  from env vars or a bind-mounted `/var/lib/killbill/killbill.properties`.
- `killbill-cloud/ansible/roles/killbill/tasks/main.yml:15-28` creates a
  placeholder `killbill.properties` during the official KPM install flow.
  The snapshot image bypasses that KPM install flow, so the script creates the
  placeholder directly.
- `killbill-cloud/ansible/templates/tomcat/conf/server.xml.j2:40` enables
  Tomcat `RewriteValve`; an empty `rewrite.config` prevents a startup
  `FileNotFoundException` when no rewrite rules are needed.

## What Not To Do

- Do not push to `killbill/killbill`.
- Do not use `../killbill-cloud/docker/Makefile` unchanged. It hardcodes
  `killbill/$(TARGET)` as the image name.
- Do not assume a bare `xsalefter/killbill` image exists; use the explicit tag.
- Do not claim Docker build, smoke tests, or push succeeded unless they were
  actually run in the current session.

## Notes

Publishing under `xsalefter/killbill` is intended to be an unofficial snapshot
distribution. The Kill Bill app repo is Apache License 2.0, but the image should
not be represented as an official Kill Bill Docker image.
