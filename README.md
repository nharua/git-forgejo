# Git-Forgejo

A secure, containerized, and agent-ready self-hosted **Forgejo** Git hosting platform deployment.

This repository bundles a multi-container Docker Compose setup, an automated Nginx SSL reverse proxy, domain certificate generation, and an automated backup subsystem, all paired with a developer/agent operating **Harness** to streamline the repository lifecycle.

---

## 🚀 Quick Start Guide

Follow these steps to deploy Forgejo on your host machine.

### Step 1: Align User Ownership
Check your active host user's UID and GID by executing:
```bash
id
```
Ensure the `FORGEJO_UID` and `FORGEJO_GID` values inside the root [.env](file:///home/rua/myWork/github/git-forgejo/.env) match your terminal output (default is `1000:1000`). This aligns filesystem permissions for Docker persistent volumes.

### Step 2: Generate SSL Certificates
Before launching Nginx, generate secure local self-signed SSL certificates for `forgejo.vbtechx.com`:
```bash
./script/gen-certs.sh
```
This automatically initializes the private key (`nginx/certs/forgejo.key`) and the certificate (`nginx/certs/forgejo.crt`) with full Subject Alternative Name (SAN) support to satisfy modern browsers.

### Step 3: Boot Services

Before starting the containers, verify that the host's port `22` is free, as it is mapped directly to the Forgejo server container:
```bash
# Check if host port 22 is already in use
lsof -i :22 -sTCP:LISTEN
# Or:
nc -z localhost 22
```

> [!IMPORTANT]
> If port `22` is already in use (typically by the host's SSH server `sshd`), you must free it up to let Forgejo take over port 22, allowing standard Git clone links without custom port suffixes.
> 
> To move your host's SSH service to port `2022`:
> 1. Open the host SSH daemon configuration:
>    ```bash
>    sudo nano /etc/ssh/sshd_config
>    ```
> 2. Change the line `Port 22` or `#Port 22` to:
>    ```text
>    Port 2022
>    ```
> 3. Restart the host's SSH daemon:
>    ```bash
>    sudo systemctl restart sshd
>    # Or on older/Debian-based systems: sudo systemctl restart ssh
>    ```
>    *(⚠️ **Note:** Keep your current terminal connection active and test connecting on the new port `2022` in a new window before logging out, ensuring you aren't locked out!)*

Once the host's port 22 is free, boot the services in detached mode:
```bash
docker compose up -d
```
Docker Compose will download the images, build the bridge network, mount the host storage paths, and orchestrate the service boot order.

### Step 4: Finalize Setup
- Open your browser and navigate to `https://forgejo.vbtechx.com`.
- Complete the initial web installer (specify `db` as the Database Host and input the Postgres credentials from your [.env](file:///home/rua/myWork/github/git-forgejo/.env) file).
- The host port `22` is mapped directly to the Forgejo server container. This allows standard Git clone URLs without needing custom SSH ports in your git clients.

---

## 📦 Container Topology & Ports

The infrastructure is defined in [docker-compose.yml](file:///home/rua/myWork/github/git-forgejo/docker-compose.yml):

- **`nginx` (Nginx reverse proxy):** Listens on host port `80` (redirects strictly to HTTPS) and `443` (SSL termination).
- **`server` (Forgejo core):** Listens on container port `3000` (web app proxied internally) and host port `22` (SSH clone).
- **`db` (Postgres 14 Alpine):** Listens internally on port `5432` only.

---

## 💾 Maintenance & Backups

### Automated Backups
To execute a rolling backup of database state, files, and configurations:
```bash
./script/backup.sh
```
This utility:
1. Performs an internal database dump to `postgres-init/init.sql`.
2. Packages the entire project directory into a single tar archive stored at `/app/forgejo/backups/forgejo_backup_[TIMESTAMP].tar.gz`.
3. Purges all historical backup archives older than **7 days** to save disk space.

### Automated Restore & Recovery
Since `./postgres-init` is mounted directly to `/docker-entrypoint-initdb.d` inside the PostgreSQL container:
- Decompressing any backup archive to `/app/forgejo` and launching `docker compose up -d` will automatically restore your database!
- On a fresh database volume bootstrap, PostgreSQL reads the exported `init.sql` file and recreates all database tables, users, and schemas seamlessly.

---

## 🔄 Syncing Changes from Development

To keep the `main` branch 100% clean and free of Harness/agent metadata files, **never run `git merge dev/forgejo` directly on `main`**. 

Instead, use **Workflow A (Cherry-Pick Files)** to pull only the updated deployment configs from the development branch:

### How to Sync:
```bash
# 1. Switch to your clean production/deployment branch
git checkout main

# 2. Extract only the updated deployment files from the dev branch
git checkout dev/forgejo -- docker-compose.yml nginx/nginx.conf script/backup.sh script/gen-certs.sh .env.example .gitignore README.md docs/ARCHITECTURE.md

# 3. Review the staged files to ensure no Harness files were touched
git status

# 4. Commit the synced configurations directly to main
git commit -m "sync: pull latest deployment configs from dev/forgejo"
```

---

## 🤖 The Agent Operating Harness

This repository is built as an **agent-ready workspace**. If you are pair programming with a coding agent (such as Antigravity, Claude Code, or Codex), the agent has access to a structured operational model.

### Guidelines for Agents
- **Instructions:** Read [AGENTS.md](file:///home/rua/myWork/github/git-forgejo/AGENTS.md) and [docs/HARNESS.md](file:///home/rua/myWork/github/git-forgejo/docs/HARNESS.md) before implementing changes.
- **Intake Gate:** Classify every work request using [docs/FEATURE_INTAKE.md](file:///home/rua/myWork/github/git-forgejo/docs/FEATURE_INTAKE.md) and record the classification with `harness-cli intake`.
- **Durable Layer:** Record traces and verify expectations using the pre-compiled Rust utility:
  ```bash
  scripts/bin/harness-cli query stats
  scripts/bin/harness-cli query decisions
  scripts/bin/harness-cli query matrix
  ```
- **Friction backlog:** If you hit developer friction, record it with `scripts/bin/harness-cli backlog add`.
- **Definition of Done:** A task is only completed once its intake, traces, and decisions have been correctly committed to the durable SQLite database layer (`harness.db`).

---

## 📂 Repository Structure

```text
git-forgejo/
  ├── docker-compose.yml   # Multi-container service topology
  ├── .env                 # Environment config (credentials, UID/GID)
  ├── nginx/
  │    ├── nginx.conf      # Reverse proxy HTTPS redirect & upstream forwarding
  │    └── certs/          # Domain SSL certificates (git-ignored)
  ├── script/
  │    ├── gen-certs.sh    # Self-signed certificate generator script
  │    └── backup.sh       # Postgres DB dump & tar archive utility
  ├── docs/
  │    ├── ARCHITECTURE.md # Concrete network boundaries and storage mounts
  │    ├── HARNESS.md      # Human-agent collaboration guidelines
  │    └── FEATURE_INTAKE.md # Risk lane classifications
  └── scripts/
       ├── bin/harness-cli # Rust Harness CLI database utility
       └── schema/         # Version-controlled SQLite database migrations
```
