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
