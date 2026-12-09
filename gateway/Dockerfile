FROM debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive

# Instalacja SSH
RUN apt-get update && apt-get install -y --no-install-recommends openssh-server ca-certificates bash && rm -rf /var/lib/apt/lists/* && mkdir -p /run/sshd

# Użytkownik wymagany przez Pterodactyl
RUN groupadd --gid 999 container && useradd --uid 999 --gid 999 --create-home --home-dir /home/container --shell /bin/bash container

# Skrypt uruchomieniowy
COPY gateway/entrypoint.sh /usr/local/bin/entrypoint.sh

RUN chmod 0755 /usr/local/bin/entrypoint.sh

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
