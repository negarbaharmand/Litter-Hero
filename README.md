<p align="center">
  <img src="./docs/logo-readme-dark.svg" alt="Litter Hero logo" width="140" />
</p>

# Litter Hero

Litter Hero is a community-driven web application for reporting litter and verifying cleanups. Users photograph trash, pin it on a map, and earn points for reporting and cleaning up. Cleanup proof is validated through **community voting**.

---

## Links

| Resource                   | URL                                                                          |
| -------------------------- | ---------------------------------------------------------------------------- |
| **Live demo**              | https://YOUR-DOMAIN _(replace after deploying, see [Deployment](#deployment))_ |
| **Swagger UI**             | https://YOUR-DOMAIN/api-docs                                                 |
| **GitHub repository**      | [github.com/negarbaharmand/Litter-Hero](https://github.com/negarbaharmand/Litter-Hero) |
| **Demo video (repo file)** | [`demo/litter-hero-demo.mp4`](./demo/litter-hero-demo.mp4)                   |

> The app was first built and hosted by a team of students on the CHAS Academy Kubernetes cluster for CHAS Challenge 2026. That cluster has been shut down. The app now runs on a self-hosted server with Docker Compose.

---

## Project summary

Most environmental apps reward you for saying you did something. LitterHero only rewards what other users verify. Users report litter, upload cleanup evidence, and vote on each other's efforts - the same object is tracked from report to confirmed cleanup. Peer verification makes cheating pointless and engagement visible. Gamification on top means people do not clean up once, they keep going. Tech for good is about incentives - we have built the right loop.

---

## Tech for Good

**CHAS Challenge 2026 theme:** _Tech for Good_

| How we address the theme    | What it means in practice                                                         |
| --------------------------- | --------------------------------------------------------------------------------- |
| **Environmental impact**    | Makes litter visible on a map and tracks it from report to verified cleanup       |
| **Community empowerment**   | Peer voting verifies cleanups without top-down moderation                         |
| **Accessibility of action** | Mobile-first UI, camera capture, automatic location, and low friction reporting   |
| **Transparency**            | Open lifecycle states, vote outcomes, and points linked to verified actions       |
| **Sustainable engineering** | Containerized, reproducible deployment that runs on a single low-cost server      |

---

## Table of contents

- [Features](#features)
- [Demo video](#demo-video)
- [Tech stack](#tech-stack)
- [Architecture](#architecture)
- [Getting started](#getting-started)
- [Deployment](#deployment)
- [Previous deployment: Kubernetes](#previous-deployment-kubernetes)
- [API documentation](#api-documentation)
- [Testing](#testing)
- [Accessibility and performance](#accessibility-and-performance)
- [Project structure](#project-structure)
- [Team](#team)

---

## Demo video

[![Litter Hero demo](./demo/litter-hero-demo.gif)](./demo/litter-hero-demo.mp4)

---

## Features

### Report litter

- Capture a photo via camera or file upload.
- Location from EXIF GPS, browser geolocation, or manual map picker.
- Categorize litter and estimate size (Small / Medium / Large).
- Anti-abuse safeguards: minimum image size checks, rate limiting, and nearby duplicate detection.

### Explore reports

- **Map view** with marker clustering, status filtering, and user location.
- **Reports list** with status badges, thumbnails, and detail links.
- **Report detail** page with cleanup submissions and voting state.

### Community cleanup verification

Users submit after-photos as cleanup proof. Submissions enter community voting:

| Rule             | Detail                                                     |
| ---------------- | ---------------------------------------------------------- |
| Vote threshold   | 3 votes per submission                                     |
| Outcome          | Majority **clean** approves cleanup; otherwise rejected    |
| Restrictions     | Reporter and submitter cannot vote on their own submission |
| Report lifecycle | `open` -> `cleanup_pending_vote` -> `cleaned`              |

Approved submissions mark reports as cleaned, expire competing pending submissions, and award points.

### Points and gamification

| Action           | Small | Medium | Large |
| ---------------- | ----: | -----: | ----: |
| Report litter    |   +10 |    +15 |   +20 |
| Approved cleanup |   +20 |    +30 |   +40 |

- Leaderboard with time-period filters.
- Profile stats for activity, points, reports, cleanups, and votes.
- Badge progression and streak-focused engagement features.

### Authentication and UX

- Email/password and Google OAuth sign-in (JWT-based sessions).
- Auth-gated reporting, cleanup submission, and voting.
- Mobile-first navigation and responsive desktop layout.
- Light/dark theme support.

---

## Tech stack

| Layer              | Technologies                                                                                  |
| ------------------ | --------------------------------------------------------------------------------------------- |
| **Frontend**       | React 19, TypeScript, Vite, React Router, TanStack Query, Tailwind CSS, Leaflet               |
| **Backend**        | Node.js, Express 5, TypeScript, Zod                                                           |
| **Database**       | PostgreSQL + PostGIS, Drizzle ORM, Drizzle Kit                                                |
| **Storage**        | MinIO (S3-compatible object storage, AWS SDK v3); previously Garage                           |
| **Auth**           | JWT, bcrypt, Google OAuth, email verification via Resend                                      |
| **API docs**       | Swagger UI at `/api-docs`                                                                     |
| **Observability**  | Prometheus metrics (`express-prom-bundle`), ServiceMonitor, PrometheusRule, Grafana dashboard |
| **Hosting (now)**  | Linux VPS, Docker Compose, Caddy (reverse proxy + automatic HTTPS via Let's Encrypt)          |
| **Hosting (team)** | Kubernetes (k3s), Traefik, GitLab CI/CD, Trivy image scanning                                 |

---

## Architecture

```text
                          ┌──────────────────────── VPS (Docker Compose) ───────────────────────────┐
┌─────────────┐  HTTPS    │  ┌──────────────┐   /            ┌──────────────┐                       │
│   Browser   │ ─────────▶│  │    Caddy     │ ──────────────▶│   Frontend   │  React build (Nginx)  │
│ (React SPA) │  :443     │  │ reverse proxy│                └──────────────┘                       │
└─────────────┘           │  │ + Let's      │   /api/*       ┌──────────────┐     ┌──────────────┐  │
                          │  │   Encrypt    │ ──────────────▶│   Backend    │────▶│  PostGIS DB  │  │
                          │  │              │   /api-docs    │  (Express)   │     └──────────────┘  │
                          │  │              │                └──────┬───────┘                       │
                          │  │              │   /storage/*          │ S3 API (PutObject)            │
                          │  │              │ ──────────────▶┌──────▼───────┐                       │
                          │  └──────────────┘                │ MinIO (S3)   │  photo bucket         │
                          │                                  └──────────────┘                       │
                          └─────────────────────────────────────────────────────────────────────────┘
```

- **Caddy** is the only entry point into the stack and routes requests by path. In the live demo, Coolify's proxy sits in front of it and handles TLS. In the plain VPS setup, Caddy handles TLS itself.
- **Nginx** serves the static React build. Unknown paths fall back to `index.html` for client-side routing.
- **Express** stores business data in PostgreSQL/PostGIS and uploads photos to MinIO through the S3 API.
- Photos are served to the browser through Caddy at `/storage/...`, so the storage server is never exposed directly.
- The database, backend and MinIO stay on a private Docker network.

---

## Getting started

### Prerequisites

- Docker and Docker Compose
- Copy [`.env.example`](./.env.example) to `.env` and configure needed values

### Run locally (recommended)

```bash
docker compose -f docker-compose.local.yml up -d --build
docker compose logs -f
```

| Service        | URL                                                     |
| -------------- | ------------------------------------------------------- |
| Frontend       | http://localhost:5173                                   |
| Backend API    | http://localhost:3000                                   |
| Swagger docs   | http://localhost:3000/api-docs                          |
| Drizzle Studio | http://localhost:4983                                   |
| MinIO console  | http://localhost:9001 (`litterhero` / `litterherosecret`) |

Locally, MinIO stores the uploaded photos, and the `minio-init` container creates the `reports` bucket on startup. Without `RESEND_API_KEY`, the email verification link is printed in the backend logs (`docker compose -f docker-compose.local.yml logs backend`).

### Run without Docker

```bash
# Backend
cd backend && cp .env.example .env && npm install && npm run db:migrate && npm run dev

# Frontend (separate terminal)
cd frontend && cp .env.example .env && npm install && npm run dev
```

Set `VITE_API_URL=http://localhost:3000` in `frontend/.env` when not using the Nginx proxy.

---

## Deployment

Litter Hero runs in production on **one Linux server (VPS)** as a **Docker Compose** stack. There are two ways to deploy it:

| | Option A: Coolify (used for the live demo) | Option B: Plain Docker Compose |
| --- | --- | --- |
| What it is | A self-hosted PaaS that deploys from GitHub, handles HTTPS, and can host several apps on one server | Just Docker Compose and SSH |
| Compose file | [`docker-compose.coolify.yml`](./docker-compose.coolify.yml) | [`docker-compose.prod.yml`](./docker-compose.prod.yml) |
| HTTPS | Coolify's proxy | The stack's own Caddy |
| Secrets | Coolify dashboard | `.env` file on the server |
| Updates | Push to GitHub → Coolify redeploys | `./scripts/deploy.sh` over SSH |

Both options run the same six containers on a private Docker network:

| Container    | Role                                                                                     | Public?                    |
| ------------ | ---------------------------------------------------------------------------------------- | -------------------------- |
| `caddy`      | Routes requests by path ([`deploy/caddy/Caddyfile`](./deploy/caddy/Caddyfile)). In Option B it also handles HTTPS. | The only entry point       |
| `frontend`   | Nginx serving the production React build ([`frontend/nginx.conf`](./frontend/nginx.conf)) | Through Caddy              |
| `backend`    | Express API. Runs database migrations on every start.                                     | Through Caddy              |
| `db`         | PostgreSQL 18 + PostGIS, data in the `db_data` volume                                     | No                         |
| `minio`      | S3-compatible photo storage, data in the `minio_data` volume                              | Photos only, at `/storage` |
| `minio-init` | One-shot job that creates the `reports` bucket and makes its photos public                | No                         |

**Approximate cost:** VPS about €4–6/month, domain about €10/year. Coolify, Let's Encrypt, Resend (free tier) and Google OAuth cost nothing.

### Option A: Deploy with Coolify

[Coolify](https://coolify.io) is an open-source, self-hosted **PaaS** (Platform as a Service), similar to running your own Heroku or Vercel. It clones the repository from GitHub, builds the Compose stack on your server, gets HTTPS certificates and redeploys on every push. Coolify's proxy already uses ports 80/443, so the Litter Hero stack publishes no ports of its own:

```text
Internet ──HTTPS──▶ coolify-proxy ──HTTP──▶ caddy (router) ──▶ frontend / backend / minio
                    (TLS, Let's Encrypt)
```

#### A1. Prerequisites

- A VPS (Ubuntu 24.04, ≥ 4 GB RAM) with **Coolify v4** installed. See [Coolify's install guide](https://coolify.io/docs/get-started/installation).
- A **domain name**, a **Google OAuth client** ([Step 6](#step-6-set-up-google-sign-in)) and a **Resend** account ([Step 7](#step-7-set-up-verification-emails-resend)).
- SSH access to the server. If SSH runs on a non-default port, add `-p <port>` to every `ssh`/`scp` command, e.g. `ssh -p <port> user@SERVER_IP`.

#### A2. DNS records

At your registrar, point these names at the server's IP (`A` records):

| Name          | Used for                                        |
| ------------- | ----------------------------------------------- |
| `litterhero`  | The app: `https://litterhero.your-domain`       |
| `coolify`     | The Coolify dashboard: `https://coolify.your-domain` |

A wildcard record (`*` → `SERVER_IP`) covers these and any future apps on the server.

#### A3. Secure the Coolify dashboard

Until it has a domain, the dashboard runs on `http://SERVER_IP:8000` (plain HTTP). Docker publishes ports 8000, 6001 and 6002 itself, so **`ufw` does not block them**: Docker's own network rules apply before ufw's.

1. In Coolify, go to **Settings** and set the instance **Domain** to `https://coolify.your-domain`. Save, then open the dashboard at that address. It now uses HTTPS.
2. In the **Hetzner Console → Firewalls**, create a firewall with these inbound rules, then apply it to the server:
   - TCP: your SSH port, 80, 443
   - UDP: 443

   Hetzner's firewall filters traffic before it reaches the server, so Docker can't bypass it. Once a domain is set, the dashboard no longer needs ports 8000/6001/6002.

> ⚠️ Double-check that your SSH port is in the firewall rules before you apply it. Otherwise you lock yourself out. The Hetzner Console's web terminal still works if that happens.

#### A4. Create the resource

1. In Coolify: **Projects → (your project) → + New → Public Repository**. Use the **GitHub App** source instead if you want automatic deploys on every push.
2. Repository URL: `https://github.com/negarbaharmand/Litter-Hero`, and the branch you deploy from (e.g. `main`).
3. **Build pack:** `Docker Compose`. **Base directory:** `/`. **Docker Compose location:** `/docker-compose.coolify.yml`.

#### A5. Environment variables

Coolify reads the variables from the Compose file and lists them on the resource's **Environment Variables** tab. Fill them in. Make each secret with `openssl rand -hex 32` on your own computer:

| Variable                                     | Value                                                   |
| -------------------------------------------- | ------------------------------------------------------- |
| `DOMAIN`                                     | `litterhero.your-domain` (without `https://`)           |
| `POSTGRES_USER`, `POSTGRES_DB`               | e.g. `litterhero`                                       |
| `POSTGRES_PASSWORD`, `JWT_SECRET`, `MINIO_ROOT_PASSWORD` | random hex secrets                          |
| `MINIO_ROOT_USER`                            | e.g. `litterhero`                                       |
| `GOOGLE_CLIENT_ID`                           | from [Step 6](#step-6-set-up-google-sign-in)            |
| `RESEND_API_KEY`, `EMAIL_FROM`               | from [Step 7](#step-7-set-up-verification-emails-resend) |

#### A6. Domain

On the resource's configuration page, Coolify lists every service in the stack. Set a domain **only on the `caddy` service**: `https://litterhero.your-domain`. Leave all the other services without a domain, so they stay private.

#### A7. Deploy

Click **Deploy** and follow the deployment log. The first build takes several minutes. When it's done, every service shows as running, except `minio-init`, which exits after creating the bucket. It is excluded from the health status (`exclude_from_hc`).

#### A8. Verify

Use the checklist in [Step 10](#step-10-verify-the-live-site).

#### Updates and operations (Coolify)

- **Deploy updates:** push to GitHub. With the GitHub App source and *Automatic Deployment* on, Coolify redeploys by itself. Otherwise, click **Redeploy**.
- **Logs and shell:** on the resource, the **Logs** tab shows each container's output, and the **Terminal** tab opens a shell inside a container.
- **Memory:** `docker stats --no-stream` over SSH. If builds get killed or the server is slow, resize the server in Hetzner (**Rescale**) to the next plan size. It keeps its data and IP address.
- **Backups:** Coolify adds a random suffix to container names. Find the database container, then dump it:

  ```bash
  DB=$(docker ps --format '{{.Names}}' | grep '^db-' | head -n1)
  docker exec "$DB" sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB"' | gzip > ~/db-$(date +%F).sql.gz
  ```

| Symptom (Coolify)                           | Likely cause and fix                                                                       |
| ------------------------------------------- | ------------------------------------------------------------------------------------------ |
| Domain shows a 404 or a certificate error   | The domain is not set on the `caddy` service, or DNS has not propagated yet (`dig +short`). |
| `502 Bad Gateway`                           | Caddy is up but the backend or frontend is not. Check their logs in Coolify.               |
| Resource shows **Degraded**                 | One container is unhealthy or crashing. Usually the backend: check its logs for a missing variable. |
| Build fails with `exit code 137`            | Out of memory during the build. Resize the server or stop other apps while building.        |

### Option B: Plain Docker Compose on a VPS

Use this option when the server does **not** run Coolify (or any other service on ports 80/443).

#### What you need

- A **VPS** running Ubuntu 24.04 LTS with **at least 4 GB RAM** (building the frontend needs memory). Examples: Hetzner Cloud, DigitalOcean, Linode.
- A **domain name** from any registrar (Namecheap, Cloudflare, Porkbun, …).
- Accounts on **Google Cloud** (for Google sign-in) and **Resend** (for verification emails).
- An **SSH key** on your own computer.

Commands marked **(local)** run on your own computer. Commands marked **(server)** run on the VPS.

#### Step 1: Create an SSH key (local)

Skip this step if `~/.ssh/id_ed25519.pub` already exists.

```bash
ssh-keygen -t ed25519 -C "litterhero-vps"
cat ~/.ssh/id_ed25519.pub   # copy this public key
```

#### Step 2: Create the server

1. In your VPS provider, create a server: **Ubuntu 24.04**, ≥ 4 GB RAM, in a region close to your users.
2. Paste your **public** SSH key when it asks for one.
3. Copy the server's **public IPv4 address**. The steps below call it `SERVER_IP`.

<details>
<summary><b>On Hetzner Cloud: what to pick in the "Create server" form</b></summary>

| Field                | Choice                                                                                  |
| -------------------- | --------------------------------------------------------------------------------------- |
| Location             | Helsinki (closest to Sweden) or Falkenstein / Nuremberg (Germany)                         |
| Image                | Ubuntu 24.04                                                                            |
| Type                 | **Shared vCPU, x86 (Intel/AMD)**, the cheapest plan with ≥ 4 GB RAM. Use x86 rather than Arm, so every Docker image in the stack is sure to run. |
| Networking           | Public IPv4 ✅ and IPv6 ✅                                                                 |
| SSH keys             | Add your `~/.ssh/id_ed25519.pub`                                                        |
| Volumes              | None. Docker volumes on the server disk are enough.                                     |
| Firewalls            | Optional: create one that allows inbound TCP 22, 80, 443 and UDP 443                     |
| Backups              | Recommended: daily snapshots of the whole server for about 20% of the server price        |
| Placement groups, Labels, Cloud config | Skip                                                                  |
| Name                 | `litter-hero`                                                                           |

</details>

#### Step 3: Point your domain at the server (DNS)

At your domain registrar, add a DNS record:

| Type | Name                                 | Value       |
| ---- | ------------------------------------ | ----------- |
| `A`  | `@` (root domain) or a subdomain like `litterhero` | `SERVER_IP` |

Check that it has propagated. This can take anywhere from a few minutes to an hour.

```bash
# (local)
dig +short litterhero.example.com   # must print SERVER_IP
```

#### Step 4: First login and basic server hardening (server)

```bash
# (local) log in as root the first time
ssh root@SERVER_IP

# (server) update the system and turn on automatic security updates
apt update && apt upgrade -y
apt install -y ufw fail2ban unattended-upgrades git
dpkg-reconfigure -plow unattended-upgrades

# create a normal user with sudo rights and copy your SSH key to it
adduser deploy
usermod -aG sudo deploy
rsync --archive --chown=deploy:deploy ~/.ssh /home/deploy

# firewall: only SSH and web traffic
ufw allow OpenSSH
ufw allow 80/tcp
ufw allow 443/tcp
ufw allow 443/udp
ufw enable
```

Open a **second terminal** and check that `ssh deploy@SERVER_IP` works. Then turn off root and password logins:

```bash
# (server, as deploy)
sudo sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/; s/^#\?PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
sudo systemctl restart ssh
```

> Docker bypasses `ufw` for any port it publishes. That is why `docker-compose.prod.yml` publishes only Caddy's ports 80/443, plus the MinIO console bound to `127.0.0.1`.

#### Step 5: Install Docker (server)

```bash
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker deploy
exit                      # log out and back in so the group change applies
ssh deploy@SERVER_IP
docker run --rm hello-world
docker compose version
```

#### Step 6: Set up Google sign-in

1. Go to [Google Cloud Console](https://console.cloud.google.com/) and create a project.
2. **APIs & Services → OAuth consent screen**: choose *External* and fill in the app name and support email. Publish the app so anyone can sign in.
3. **APIs & Services → Credentials → Create credentials → OAuth client ID → Web application**.
4. Under **Authorized JavaScript origins**, add `https://litterhero.example.com`. For local development, also add `http://localhost:5173`.
5. Copy the **Client ID**. It goes in `GOOGLE_CLIENT_ID`.

#### Step 7: Set up verification emails (Resend)

Password sign-ups must verify their email before they can log in.

1. Create an account at [resend.com](https://resend.com).
2. **Domains → Add domain**: enter your domain, then add the DNS records Resend shows (SPF/DKIM `TXT` and `MX`) at your registrar. Wait until the domain shows **Verified**.
3. **API Keys → Create API key**. Copy it into `RESEND_API_KEY`.
4. Set `EMAIL_FROM` to an address on the verified domain, such as `noreply@litterhero.example.com`.

Without a verified domain, Resend only delivers to your own account email. Other visitors would then have to use Google sign-in.

#### Step 8: Get the code and configure secrets (server)

```bash
git clone https://github.com/negarbaharmand/Litter-Hero.git
cd Litter-Hero
cp .env.production.example .env
openssl rand -hex 32      # run 3 times: POSTGRES_PASSWORD, JWT_SECRET, MINIO_ROOT_PASSWORD
nano .env                 # fill in DOMAIN, the secrets, GOOGLE_CLIENT_ID, RESEND_API_KEY, EMAIL_FROM
chmod 600 .env            # only your user can read the secrets
```

Use **hex** secrets (from `openssl rand -hex`). Characters like `@` or `/` would break the `DATABASE_URL` connection string.

#### Step 9: Build and start (server)

```bash
docker compose -f docker-compose.prod.yml up -d --build
docker compose -f docker-compose.prod.yml ps
docker compose -f docker-compose.prod.yml logs -f backend caddy   # Ctrl+C to stop following
```

The first build takes a few minutes. What should happen:

1. `db` and `minio` start and become **healthy**.
2. `minio-init` creates the bucket and exits with code `0`.
3. `backend` runs migrations (`Migrations complete`), then `Server is running`.
4. `caddy` logs `certificate obtained successfully` for your domain.

#### Step 10: Verify the live site

```bash
# (local)
curl -I https://litterhero.example.com             # 200, served over HTTPS
curl https://litterhero.example.com/api/reports    # JSON list (may be [])
```

In the browser:

- [ ] Home page and map load, and the padlock shows a valid certificate.
- [ ] Refreshing `/reports` or `/leaderboard` still works (SPA fallback).
- [ ] Register with email: the verification email arrives and login works.
- [ ] Google sign-in works.
- [ ] Upload a report photo: the image shows and its URL starts with `https://YOUR-DOMAIN/storage/`.
- [ ] `https://YOUR-DOMAIN/api-docs` shows Swagger UI.

Then put `https://YOUR-DOMAIN` in the [Links](#links) table and on your portfolio. 🎉

#### Deploying updates

After pushing new commits to GitHub:

```bash
# (server)
cd ~/Litter-Hero
./scripts/deploy.sh
```

The script runs `git pull`, rebuilds the images, recreates only the containers that changed, and removes old images. Database migrations run automatically when the backend starts.

#### Day-to-day operations (server)

```bash
cd ~/Litter-Hero
alias dc='docker compose -f docker-compose.prod.yml'   # optional shortcut

dc ps                          # container status and health
dc logs -f --tail=100 backend  # follow backend logs
dc restart backend             # restart one service
dc down                        # stop everything (data volumes are kept)
dc up -d                       # start again without rebuilding
docker stats                   # live CPU / memory per container
```

**MinIO web console.** It is not public. Open an SSH tunnel, then browse to http://localhost:9001 and log in with `MINIO_ROOT_USER` / `MINIO_ROOT_PASSWORD`:

```bash
# (local)
ssh -L 9001:localhost:9001 deploy@SERVER_IP
```

#### Backups

```bash
# (server) database dump, compressed and dated
mkdir -p ~/backups
docker compose -f docker-compose.prod.yml exec -T db \
  sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB"' | gzip > ~/backups/db-$(date +%F).sql.gz

# (server) photos: copy the MinIO volume to a tar file
docker run --rm -v litter-hero_minio_data:/data -v ~/backups:/backup alpine \
  tar czf /backup/minio-$(date +%F).tar.gz -C /data .

# (local) download the backups to your own computer
scp 'deploy@SERVER_IP:~/backups/*' ./backups/
```

To run the database backup every night at 03:00, add it to `crontab -e`. Use the full path to the repo, and escape `%` as `\%` inside crontab.

**Restore the database** (this overwrites existing data):

```bash
gunzip -c ~/backups/db-2026-12-10.sql.gz | \
  docker compose -f docker-compose.prod.yml exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"'
```

#### Troubleshooting

| Symptom                                       | Likely cause and fix                                                                                         |
| --------------------------------------------- | ------------------------------------------------------------------------------------------------------------ |
| Browser shows a certificate error             | DNS does not point at the server yet, or ports 80/443 are blocked. Check `dig +short DOMAIN` and `dc logs caddy`. |
| `required variable ... is missing a value`    | A value in `.env` is empty. Fill it in and run the command again.                                             |
| Backend keeps restarting                      | Run `dc logs backend`. Usually a missing `GOOGLE_CLIENT_ID`/`JWT_SECRET`, or a wrong database password.       |
| `password authentication failed` after changing `POSTGRES_PASSWORD` | Postgres only reads the password when the volume is first created. Put the old password back, or (this deletes all data) `dc down -v`. |
| Uploaded photos do not show                   | Check `dc logs minio-init` (it must exit with code 0) and that the image URL contains `/storage/`.           |
| "Google sign-in failed" / `origin_mismatch`   | Add `https://DOMAIN` to **Authorized JavaScript origins**, then rebuild the frontend: `dc up -d --build frontend`. |
| Verification email never arrives              | Domain not verified in Resend, or `EMAIL_FROM` is not on that domain. See `dc logs backend`.                 |
| Build is killed / runs out of memory          | The server has less than 4 GB RAM. Add swap or pick a bigger server.                                         |

---

## Previous deployment: Kubernetes

During CHAS Challenge 2026, the team deployed Litter Hero to the CHAS **k3s** Kubernetes cluster. That cluster is shut down now. The configuration is kept for reference.

### GitLab CI/CD pipeline

Defined in [`.gitlab-ci.yml`](./.gitlab-ci.yml):

| Stage       | What it does                                                                        |
| ----------- | ----------------------------------------------------------------------------------- |
| **Build**   | Builds frontend/backend/deploy images and pushes to GitLab Container Registry       |
| **Scan**    | Runs Trivy checks for HIGH/CRITICAL vulnerabilities and stores reports as artifacts |
| **Deploy**  | Deploys to CHAS k3s (review apps for branches, production for `main`)               |
| **Cleanup** | Manual cleanup for review environments                                              |

### Kubernetes

Manifests in [`k8s/`](./k8s/) include frontend/backend deployments, PostGIS resources, migration jobs, ingress, and monitoring objects.

### Monitoring snapshot

![Grafana monitoring overview](./docs/monitoring/grafna-overview.png)

- Read full technical documentation in [`k8s/DEVOPS-README.md`](./k8s/DEVOPS-README.md).

---

## API documentation

Swagger UI:

- Production: `https://YOUR-DOMAIN/api-docs`
- Local: [http://localhost:3000/api-docs](http://localhost:3000/api-docs)

| Group   | Base path      | Description                         |
| ------- | -------------- | ----------------------------------- |
| Auth    | `/api/auth`    | Register, login, Google OAuth       |
| Users   | `/api/users`   | Profile and leaderboard             |
| Reports | `/api/reports` | Reports, cleanup submissions, votes |
| Upload  | `/api/upload`  | Image upload to S3 storage (MinIO)  |

---

## Testing

### Backend unit tests

Core workflow logic (voting thresholds, size-based points, aggregation):

```bash
cd backend
npm test
```

See [`backend/src/controllers/reportWorkflow.test.ts`](./backend/src/controllers/reportWorkflow.test.ts).

---

## Accessibility and performance

- Accessibility audit and Lighthouse notes: [`Accessibility.md`](./Accessibility.md)
- Backend runtime metrics available at `/metrics`
- Monitoring and alerting configured via ServiceMonitor and PrometheusRule resources

---

## Project structure

```text
grupp-2/
├── frontend/                # React SPA (+ nginx.conf for the production image)
├── backend/                 # Express API + Drizzle schema/migrations
├── k8s/                     # Kubernetes manifests from the team deployment (reference)
├── scripts/                 # deploy.sh (VPS) + k8s deploy/cleanup scripts
├── docker-compose.local.yml # Local development stack
├── docker-compose.coolify.yml # Production stack for Coolify (used for the live demo)
├── docker-compose.prod.yml  # Production stack for a plain VPS (own HTTPS)
├── deploy/caddy/            # Caddyfile (request routing) + its Dockerfile
├── .env.production.example  # Production environment template
├── .gitlab-ci.yml
├── Accessibility.md
└── CLEANUP_FLOW_SUMMARY.md  # Cleanup verification technical details
```

---

## Team

Contributors are visible in the repository commit history.
