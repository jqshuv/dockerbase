<!--
 Copyright 2026 Joshua Schmitt
 
 Licensed under the Apache License, Version 2.0 (the "License");
 you may not use this file except in compliance with the License.
 You may obtain a copy of the License at
 
     https://www.apache.org/licenses/LICENSE-2.0
 
 Unless required by applicable law or agreed to in writing, software
 distributed under the License is distributed on an "AS IS" BASIS,
 WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 See the License for the specific language governing permissions and
 limitations under the License.
-->

# PocketBase Docker Setup

Ein leichtgewichtiges, produktionsreifes Docker-Image für [PocketBase](https://pocketbase.io) auf Basis von Alpine Linux – inklusive automatischer Multi-Architecture-Builds (`linux/amd64` & `linux/arm64`), integrierten Migrations/Hooks und Verschlüsselungs-Support.

---

## Features

- **Minimalistisch & Sicher:** Basiert auf Alpine Linux und läuft als unprivilegierter Benutzer (`pocketbase`, UID `1000`).
- **Multi-Architecture:** Unterstützt nativ `linux/amd64` (x86_64 Server) und `linux/arm64` (Apple Silicon, Raspberry Pi, ARM-Server).
- **Automatisierte Builds:** Baut und veröffentlicht neue Images automatisch über GitHub Actions in der GitHub Container Registry (`ghcr.io`).
- **Erweiterbar:** Bindet eigene Datenbank-Migrationen (`./migrations`) und JavaScript-Hooks (`./hooks`) direkt mit ein.
- **Healthcheck integriert:** Überwacht automatisch den `/api/health`-Endpunkt auf Port `8080`.

---

## Schnellstart mit Docker Compose

### 1. Projektverzeichnis & `.env` vorbereiten

Erstelle einen neuen Ordner für deine Instanz und generiere einen **32 Zeichen langen Encryption Key** für deine App-Einstellungen (z. B. SMTP-Passwörter, S3-Zugangsdaten):

```bash
mkdir pocketbase && cd pocketbase
echo "PB_ENCRYPTION_KEY=$(openssl rand -hex 16)" > .env
```

> ⚠️ **Wichtig:** Bewahre den `PB_ENCRYPTION_KEY` sicher auf (z. B. in einem Passwort-Manager) und committe die `.env`-Datei niemals in dein Git-Repository. Ohne diesen Key können verschlüsselte Einstellungen nach einem Umzug oder Backup-Restore nicht mehr entschlüsselt werden.

### 2. `docker-compose.yml` anlegen

```yaml
services:
  pocketbase:
    image: ghcr.io/jqshuv/pocketbase:latest
    container_name: pocketbase
    restart: unless-stopped
    ports:
      - "8080:8080"
    volumes:
      - pb_data:/app/pb_data
    env_file:
      - .env
    logging:
      driver: "json-file"
      options:
        max-size: "10m"
        max-file: "3"

volumes:
  pb_data:
```

### 3. Container starten

```bash
docker compose up -d
```

Danach ist PocketBase erreichbar unter:
- **API:** `http://localhost:8080/api/`
- **Admin Dashboard:** `http://localhost:8080/_/`

---

## Ordnerstruktur (Repository)

```text
.
├── .github/
│   └── workflows/
│       └── ci.yml          # Automatischer Multi-Arch Build & Push zu GHCR
├── hooks/                  # Eigene JS-Hooks (werden nach /app/pb_hooks kopiert)
├── migrations/             # Datenbank-Migrationen (werden nach /app/pb_migrations kopiert)
├── Dockerfile              # Image-Definition (Alpine + PocketBase)
└── README.md
```

---

## Konfiguration & Umgebungsvariablen

| Variable | Pflicht | Beschreibung |
| :--- | :---: | :--- |
| `PB_ENCRYPTION_KEY` | Ja | Genau **32 Zeichen** langer Schlüssel zur Verschlüsselung sensibler Einstellungen in der Datenbank. |

---

## Eigenes Image lokal bauen

Falls du das Image selbst bauen möchtest (optional mit spezifischer PocketBase-Version):

```bash
# Aktuellste Version automatisch laden
docker build -t pocketbase:local .

# Oder eine bestimmte Version festlegen
docker build --build-arg PB_VERSION=0.43.1 -t pocketbase:local .
```

---

## Produktion & Reverse Proxy

Für den Produktiveinsatz empfiehlt es sich, PocketBase hinter einem Reverse Proxy (z. B. **Caddy**, **Nginx** oder **Traefik**) mit HTTPS zu betreiben und den Port in der `docker-compose.yml` nur lokal an den Host zu binden:

```yaml
ports:
  - "127.0.0.1:8080:8080"
```

### Beispiel für Caddy (`Caddyfile`)

```caddyfile
pb.deinedomain.de {
    reverse_proxy 127.0.0.1:8080
}
```