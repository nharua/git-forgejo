# Architecture

This document defines the concrete architecture, container topology, networking boundaries, and persistence rules for the **git-forgejo** hosting environment.

---

## 1. System Topology

The system is designed as a containerized, self-hosted deployment of **Forgejo** (a fork of Gitea) behind a secure **Nginx** reverse proxy, with an isolated **PostgreSQL** storage backend.

```mermaid
graph TD
    User([End User / Git Client]) -->|HTTPS :443| Nginx[Nginx reverse proxy]
    User -->|SSH :22| Forgejo[Forgejo Server]
    
    subgraph Docker Compose Network: forgejo
        Nginx -->|HTTP proxy :3000| Forgejo
        Forgejo -->|PostgreSQL :5432| DB[(PostgreSQL Database)]
    end

    subgraph Host Storage Volumes
        ForgejoData[./forgejo-data] <-->|Mount| Forgejo
        DBData[./postgres-data] <-->|Mount| DB
        DBInit[./postgres-init] -->|Read-only Init| DB
    end
```

---

## 2. Technology Stack & Container Specifications

The infrastructure is defined entirely in the root [docker-compose.yml](file:///home/rua/myWork/github/git-forgejo/docker-compose.yml) and configured through [.env](file:///home/rua/myWork/github/git-forgejo/.env).

| Container Service | Docker Image | Network Port | Host Exposure | Primary Purpose |
| :--- | :--- | :---: | :---: | :--- |
| `server` | `codeberg.org/forgejo/forgejo:15` | `3000`, `22` | `22:22` | Core Forgejo Git application. |
| `db` | `postgres:14-alpine` | `5432` | *Internal only* | Storage backend. |
| `nginx` | `nginx:stable-alpine` | `80`, `443` | `80:80`, `443:443` | SSL termination & reverse proxy. |

---

## 3. Boundary & Network Rules

### A. Host Boundary
- **Prism SSH (Port 22):** Exposed directly from the Forgejo container to the host network. This enables clean, default SSH clone URLs (e.g., `git@forgejo.vbtechx.com:username/repo.git`) without requiring custom SSH ports in client setups.
- **Web Ports (80 & 443):** Routed strictly through the Nginx reverse proxy. No direct web requests can bypass the proxy to access the Forgejo server container port `3000` directly.

### B. Internal Network
- All containers share an isolated, internal bridge network named `forgejo`.
- Hostnames within this network are resolved automatically by Docker's built-in DNS (e.g., Forgejo connects to `db:5432` and Nginx passes traffic upstream to `server:3000`).

---

## 4. Reverse Proxy & SSL Configuration

The reverse proxy is configured in [nginx/nginx.conf](file:///home/rua/myWork/github/git-forgejo/nginx/nginx.conf):

- **Domain Binding:** `forgejo.vbtechx.com`
- **HTTP Enforcement:** Traffic on port `80` is automatically redirected using HTTP `301 Permanent Redirect` to `https://forgejo.vbtechx.com`.
- **SSL Termination:**
  - Protocols: Restricted to `TLSv1.2` and `TLSv1.3`.
  - Certificates: Read-only mounts from `./nginx/certs/forgejo.crt` and `./nginx/certs/forgejo.key`.
- **Upstream Forwarding:** Standard headers are injected to preserve user identities:
  - `Host $host`
  - `X-Real-IP $remote_addr`
  - `X-Forwarded-For $proxy_add_x_forwarded_for`
  - `X-Forwarded-Proto $scheme`

---

## 5. Storage & Persistence Layer

All data is persisted in root directories on the host machine to support easy host-level backups, migrations, and disaster recovery.

```text
git-forgejo/
  ├── forgejo-data/      # Mounted to /data in Forgejo container (repos, config, avatars)
  ├── postgres-data/     # Mounted to /var/lib/postgresql/data (PostgreSQL raw data files)
  └── postgres-init/     # Mounted to /docker-entrypoint-initdb.d (database recovery SQL seed)
```

> [!IMPORTANT]
> User UID/GID ownership of file layers is aligned to the host user running Docker by specifying `FORGEJO_UID` and `FORGEJO_GID` in the [.env](file:///home/rua/myWork/github/git-forgejo/.env) configuration (default `1000:1000`).

---

## 6. Backup & Recovery Subsystem

Operational state backup is managed by the shell script at [script/backup.sh](file:///home/rua/myWork/github/git-forgejo/script/backup.sh).

### The Backup Pipeline:
1. **Database Dump:** 
   Executes `pg_dumpall` inside the active database container and dumps it directly into host storage at `postgres-init/init.sql`. This avoids file access locks on hot Postgres system files and creates a standard bootstrap script.
2. **Archival:**
   Compresses the entire workspace directory into `/app/forgejo/backups/forgejo_backup_[TIMESTAMP].tar.gz`.
   - **Exclusion 1:** `./backups` (to prevent recursive backups).
   - **Exclusion 2:** `./postgres-data/*` (as raw files are redundant; the complete data is safely represented in `init.sql`).
3. **Retention Loop:**
   Queries the backups folder and deletes archives older than **7 days** using `find -mtime +7`.

### The Recovery Pipeline:
Due to the mount mapping `./postgres-init:/docker-entrypoint-initdb.d:ro`, recovery is fully automated:
1. Decompress a backup archive to `/app/forgejo`.
2. Run `docker compose up -d`.
3. If the PostgreSQL container initializes with a fresh/empty volume, it automatically reads the exported `./postgres-init/init.sql` and recreates the entire database structure, users, and schemas seamlessly.

---

## 7. The Operational Harness Layer

The development, trace tracking, and decision history of this project are managed by a local SQLite-based database (`harness.db`) and a compiled binary utility.

- **Cli Tool:** [scripts/bin/harness-cli](file:///home/rua/myWork/github/git-forgejo/scripts/bin/harness-cli)
- **Database Schema:** Located in [scripts/schema/001-init.sql](file:///home/rua/myWork/github/git-forgejo/scripts/schema/001-init.sql) and [scripts/schema/002-story-verify.sql](file:///home/rua/myWork/github/git-forgejo/scripts/schema/002-story-verify.sql).
- **Decisions Log:** Located under [docs/decisions/](file:///home/rua/myWork/github/git-forgejo/docs/decisions/).
