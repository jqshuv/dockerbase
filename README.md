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
# dockerbase

A lightweight, production-ready Docker setup for [PocketBase](https://pocketbase.io) built on Alpine Linux—featuring automated multi-architecture builds (`linux/amd64` & `linux/arm64`), built-in support for custom migrations/hooks, and runtime encryption.

---

## Features

- **Minimal & Secure:** Based on Alpine Linux (`3.21`) and runs as an unprivileged user (`pocketbase`, UID `1000`).
- **Multi-Architecture:** Natively supports `linux/amd64` (x86_64 servers) and `linux/arm64` (Apple Silicon, Raspberry Pi, ARM servers).
- **Automated Releases:** Automatically fetches the latest PocketBase release and pushes multi-arch images to GitHub Container Registry (`ghcr.io`) via GitHub Actions.
- **Extensible:** Bundles your custom database migrations (`./migrations`) and JavaScript hooks (`./hooks`) directly into the image.
- **Built-in Healthcheck:** Monitors the `/api/health` endpoint on port `8080`.

---

## Quick Start with Docker Compose

### 1. Prepare Directory & `.env`

Create a directory for your instance and generate a **32-character encryption key** used to encrypt sensitive app settings (such as SMTP passwords and S3 credentials):

```bash
mkdir dockerbase && cd dockerbase
echo "PB_ENCRYPTION_KEY=$(openssl rand -hex 16)" > .env
```

> ⚠️ **Important:** Store your `PB_ENCRYPTION_KEY` securely (e.g., in a password manager) and never commit your `.env` file to version control. Without this key, encrypted settings cannot be decrypted after restoring a backup or migrating servers.

### 2. Create `docker-compose.yml`

```yaml
services:
  pocketbase:
    image: ghcr.io/jqshuv/dockerbase:latest
    container_name: dockerbase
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

### 3. Start the Container

```bash
docker compose up -d
```

Your PocketBase instance is now running at:
- **API:** `http://localhost:8080/api/`
- **Admin Dashboard:** `http://localhost:8080/_/`

---

## Repository Structure

```text
.
├── .github/
│   └── workflows/
│       └── ci.yml          # Automated multi-arch build & push to GHCR
├── hooks/                  # Custom JS hooks (copied to /app/pb_hooks)
├── migrations/             # Database migrations (copied to /app/pb_migrations)
├── Dockerfile              # Multi-arch Alpine + PocketBase image definition
└── README.md
```

---

## Configuration & Environment Variables

| Variable | Required | Description |
| :--- | :---: | :--- |
| `PB_ENCRYPTION_KEY` | Yes | A **32-character** secret key used by PocketBase to encrypt sensitive settings in the database. |

---

## Building Locally

You can build the image locally—either automatically fetching the latest PocketBase release or pinning a specific version:

```bash
# Automatically fetch the latest PocketBase version
docker build -t dockerbase:local .

# Pin a specific PocketBase version
docker build --build-arg PB_VERSION=0.43.1 -t dockerbase:local .
```

### Multi-Architecture Build (Local)

```bash
docker buildx build \
  --platform linux/amd64,linux/arm64 \
  -t ghcr.io/jqshuv/dockerbase:latest \
  --push .
```

---

## Production & Reverse Proxy

In production, run **dockerbase** behind a reverse proxy (such as **Caddy**, **Nginx**, or **Traefik**) for automatic HTTPS and bind the container port strictly to `127.0.0.1`:

```yaml
ports:
  - "127.0.0.1:8080:8080"
```

### Caddy Example (`Caddyfile`)

```caddyfile
https://yourdomain.com {
    reverse_proxy 127.0.0.1:8080
}
```