# Build stage
FROM debian:bookworm-slim AS build

ENV DEBIAN_FRONTEND=noninteractive
ARG DROPBEAR_VERSION=2026.94

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    ca-certificates \
    wget \
    bzip2 \
    zlib1g-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /build

RUN wget -O dropbear.tar.bz2 \
    "https://matt.ucc.asn.au/dropbear/releases/dropbear-${DROPBEAR_VERSION}.tar.bz2" \
    && tar -xjf dropbear.tar.bz2 \
    && mv "dropbear-${DROPBEAR_VERSION}" dropbear

WORKDIR /build/dropbear

COPY gateway/localoptions.h ./localoptions.h

RUN ./configure && make -j"$(nproc)" PROGRAMS="dropbear dropbearkey" \
    && install -D -m 0755 dropbear /out/dropbear \
    && install -D -m 0755 dropbearkey /out/dropbearkey

# Runtime stage
FROM debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive
ENV HOME=/home/container

# Match the Pterodactyl runtime identity observed for this server.
# Override at build time if your Wings node uses a different container GID.
ARG PTERODACTYL_UID=999
ARG PTERODACTYL_GID=987

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    zlib1g \
    bash \
    passwd \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --gid "${PTERODACTYL_GID}" container \
    && useradd --uid "${PTERODACTYL_UID}" --gid "${PTERODACTYL_GID}" --no-create-home \
       --home-dir /home/container --shell /bin/sh tunel-ssh \
    && mkdir -p /home/container /home/container/logs /run/dropbear \
    && chown -R "${PTERODACTYL_UID}:${PTERODACTYL_GID}" /home/container /run/dropbear

COPY --from=build /out/dropbear /usr/local/bin/dropbear
COPY --from=build /out/dropbearkey /usr/local/bin/dropbearkey
COPY gateway/entrypoint.sh /usr/local/bin/entrypoint.sh

RUN chmod 0755 /usr/local/bin/dropbear /usr/local/bin/dropbearkey /usr/local/bin/entrypoint.sh

USER ${PTERODACTYL_UID}:${PTERODACTYL_GID}

WORKDIR /home/container

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
