# Reverse SSH Tunnel – Pterodactyl Egg

Repozytorium `ugovi00/reverse-ssh-tunnel` publikuje obraz `ghcr.io/ugovi00/reverse-ssh-gateway:latest` i zawiera Egg JSON.

## Publikacja
1. Utwórz publiczne repozytorium GitHub `ugovi00/reverse-ssh-tunnel`.
2. Wgraj zawartość repozytorium i wypchnij do gałęzi `main`.
3. W zakładce Actions sprawdź workflow `Build and publish gateway`.
4. Po pierwszej publikacji ustaw pakiet `reverse-ssh-gateway` w GitHub Packages jako Public.

## Pterodactyl
1. Zaimportuj `pterodactyl/egg-reverse-ssh-gateway.json`.
2. Utwórz serwer i przypisz dwie alokacje TCP: główną SSH (np. 60030) oraz dodatkową reverse (np. 40030).
3. W `REVERSE_LISTEN_PORT` wpisz port dodatkowej alokacji.
4. W `TUNNEL_PUBLIC_KEY` wklej publiczny klucz wygenerowany przez klienta Buildera. Nigdy nie wklejaj klucza prywatnego.
5. Uruchom serwer i zapisz fingerprint host key z logów.

## Ważne
Obie alokacje muszą być przypisane do serwera i dostępne przez firewall. Port `REVERSE_LISTEN_PORT` musi odpowiadać dodatkowej alokacji.


## Persistent console logs

The gateway mirrors its complete startup and Dropbear stdout/stderr stream to:

```text
/home/container/logs/latest.log
```

The output continues to appear live in the Pterodactyl console. The `logs`
directory is inside the persistent Pterodactyl server volume, and the Egg
configures `logs/latest.log` as its log file.

## Pterodactyl UID/GID compatibility

Dropbear's public-key authentication checks the account's primary group while
reading `authorized_keys`. The runtime UID/GID must therefore match the
`tunel-ssh` account recorded in the image's `/etc/passwd`.

The supplied image defaults to UID `999` and GID `987`, matching the runtime
identity shown in the Gateway logs used for this release. If your Wings node
runs the server with another GID, build the image with the matching value:

```bash
docker build \\
  --build-arg PTERODACTYL_UID=999 \\
  --build-arg PTERODACTYL_GID=YOUR_RUNTIME_GID \\
  -t ghcr.io/ugovi00/reverse-ssh-gateway:latest .
```

Use the actual GID reported by `id` inside the running Pterodactyl container.
Do not change the global Wings configuration just to match this image.
