# syntax=docker/dockerfile:1.7

ARG TERRARIA_VERSION=1456
ARG DEBIAN_TAG=stable-slim

FROM debian:${DEBIAN_TAG} AS fetch
ARG TERRARIA_VERSION
RUN apt-get update \
 && apt-get install -y --no-install-recommends curl unzip ca-certificates \
 && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL -o /tmp/terraria.zip \
      "https://terraria.org/api/download/pc-dedicated-server/terraria-server-${TERRARIA_VERSION}.zip" \
 && unzip -q /tmp/terraria.zip -d /tmp/terraria \
 && mv "/tmp/terraria/${TERRARIA_VERSION}/Linux" /opt/terraria \
 && rm -rf /tmp/terraria /tmp/terraria.zip \
 && chmod +x /opt/terraria/TerrariaServer.bin.x86_64 /opt/terraria/TerrariaServer

FROM debian:${DEBIAN_TAG}
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates tini \
 && rm -rf /var/lib/apt/lists/* \
 && groupadd -g 1000 pylon \
 && useradd -u 1000 -g pylon -d /home/pylon -m -s /bin/bash pylon \
 && mkdir -p /data/worlds /data/backups \
 && chown -R pylon:pylon /data

COPY --from=fetch --chown=pylon:pylon /opt/terraria /opt/terraria
COPY entrypoint.sh /usr/local/bin/pylon-entrypoint
RUN chmod 0755 /usr/local/bin/pylon-entrypoint

USER pylon
WORKDIR /opt/terraria
EXPOSE 7777/tcp
VOLUME ["/data"]

ENTRYPOINT ["/usr/bin/tini", "-g", "--", "/usr/local/bin/pylon-entrypoint"]
