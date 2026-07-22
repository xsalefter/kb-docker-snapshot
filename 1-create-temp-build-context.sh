#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/common.sh"

guard_dockerhub_user
download_war
require_file "$WAR"
require_file "$KB_REPO/LICENSE"
require_file "$KB_CLOUD_REPO/docker/templates/killbill/tagged/killbill.sh"

require_safe_temp_path "$CONTEXT_DIR"
rm -rf "$CONTEXT_DIR"
mkdir -p "$CONTEXT_DIR"

cp "$WAR" "$CONTEXT_DIR/killbill.war"
cp "$KB_REPO/LICENSE" "$CONTEXT_DIR/LICENSE.killbill"
cp "$KB_CLOUD_REPO/docker/templates/killbill/tagged/killbill.sh" "$CONTEXT_DIR/killbill.sh"

cat > "$CONTEXT_DIR/Dockerfile" <<'DOCKERFILE'
ARG PARENT_IMAGE=killbill/killbill:latest
FROM ${PARENT_IMAGE}

ARG JDK_VERSION=21
ARG TOMCAT_MAJOR_VERSION=10
ARG TOMCAT_VERSION=10.1.54
USER root
RUN apt-get update && \
    apt-get install --no-install-recommends -y ca-certificates curl openjdk-${JDK_VERSION}-jdk-headless && \
    rm -rf /var/lib/apt/lists/* && \
    rm -f /usr/lib/jvm/default-java && \
    ln -s java-${JDK_VERSION}-openjdk-$(dpkg --print-architecture) /usr/lib/jvm/default-java && \
    curl -fsSL "https://archive.apache.org/dist/tomcat/tomcat-${TOMCAT_MAJOR_VERSION}/v${TOMCAT_VERSION}/bin/apache-tomcat-${TOMCAT_VERSION}.tar.gz" -o /tmp/apache-tomcat.tar.gz && \
    tar -xzf /tmp/apache-tomcat.tar.gz -C /opt && \
    rm -f /tmp/apache-tomcat.tar.gz && \
    chown -R tomcat:tomcat "/opt/apache-tomcat-${TOMCAT_VERSION}" && \
    rm -f /usr/share/tomcat && \
    ln -s "/opt/apache-tomcat-${TOMCAT_VERSION}" /usr/share/tomcat && \
    mkdir -p /var/lib/killbill /var/lib/tomcat/conf/Catalina/localhost && \
    touch /var/lib/killbill/killbill.properties /var/lib/tomcat/conf/Catalina/localhost/rewrite.config && \
    chown tomcat:tomcat /var/lib/killbill/killbill.properties /var/lib/tomcat/conf/Catalina/localhost/rewrite.config && \
    chmod 0644 /var/lib/killbill/killbill.properties /var/lib/tomcat/conf/Catalina/localhost/rewrite.config
ENV JAVA_HOME=/usr/lib/jvm/default-java
ENV JSSE_HOME=${JAVA_HOME}
ENV TOMCAT_VERSION=${TOMCAT_VERSION}
USER tomcat

ARG KB_VERSION
ARG KB_GIT_SHA

ENV KILLBILL_VERSION=${KB_VERSION}

LABEL org.opencontainers.image.title="Unofficial Kill Bill snapshot"
LABEL org.opencontainers.image.description="Unofficial Kill Bill snapshot image built from a local WAR"
LABEL org.opencontainers.image.version="${KB_VERSION}"
LABEL org.opencontainers.image.revision="${KB_GIT_SHA}"
LABEL org.opencontainers.image.source="https://github.com/killbill/killbill"
LABEL org.opencontainers.image.licenses="Apache-2.0"

COPY --chown=tomcat:tomcat killbill.war /var/lib/tomcat/webapps/ROOT.war
COPY --chown=tomcat:tomcat killbill.sh /var/lib/killbill/killbill.sh
COPY --chown=tomcat:tomcat LICENSE.killbill /var/lib/killbill/LICENSE.killbill

RUN chmod 0755 /var/lib/killbill/killbill.sh

CMD ["/var/lib/killbill/killbill.sh"]
DOCKERFILE

print_config
printf '\nCreated temporary Docker build context: %s\n' "$CONTEXT_DIR"
