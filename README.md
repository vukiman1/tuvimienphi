<div align="center">

# Tử Vi Miễn Phí

Free Vietnamese astrology (tử vi) web app — **NestJS backend** + **React frontend** on an **Nx monorepo**.

[![Nx](https://img.shields.io/badge/Nx-23.1-143055?logo=nx&logoColor=white)](https://nx.dev)
[![NestJS](https://img.shields.io/badge/NestJS-11-E0234E?logo=nestjs&logoColor=white)](https://nestjs.com)
[![React](https://img.shields.io/badge/React-19-61DAFB?logo=react&logoColor=black)](https://react.dev)
[![Vite](https://img.shields.io/badge/Vite-8-646CFF?logo=vite&logoColor=white)](https://vitejs.dev)
[![TypeScript](https://img.shields.io/badge/TypeScript-5.9-3178C6?logo=typescript&logoColor=white)](https://www.typescriptlang.org)
[![pnpm](https://img.shields.io/badge/pnpm-10-F69220?logo=pnpm&logoColor=white)](https://pnpm.io)
[![Docker](https://img.shields.io/badge/Docker-ready-2496ED?logo=docker&logoColor=white)](https://www.docker.com)

</div>

---

## ✨ Highlights

- **Nx monorepo** — incremental build, computation caching, task graph, affected commands.
- **NestJS 11** backend with TypeORM (Postgres), Redis, JWT auth, Swagger/OpenAPI.
- **React 19** frontend with Vite, TanStack Router, Tailwind 4, shadcn/radix UI.
- **Full auth flow** — password + Google One Tap, email verification by code, password reset, optional TOTP two-factor with recovery codes, per-device session list and revocation.
- **Shared packages** — `@org/backend-*` for reusable infrastructure, `@org/shared-contracts` for DTOs used by both sides.
- **Hardened by default** — helmet, CORS allow-list, rate limiting, health probes, Sentry on both ends.
- **Docker compose** — Postgres + Redis + backend + frontend, with profiles separating dev and prod.
- **CI/CD** — GitHub Actions (pull-request + push-dev), Nx Cloud remote cache.
- **Husky hooks** — pre-commit (lint-staged), commit-msg (commitlint), pre-push (`nx affected -t lint typecheck`).
- **GitHub repo config-as-code** — Probot Settings for labels, branch protection, release note grouping.
- **Auto PR labels** — derived from the PR title (`feat(backend): ...`) into `type/*` + `scope/*`.

## 📦 Stack

### Backend (`apps/backend`)

- **NestJS 11** with a module-based architecture
- **TypeORM** + **PostgreSQL 16** — migration-driven
- **ioredis** + **Redis 7** — cache, sessions, queue-ready
- **JWT** auth (access + refresh token) + Passport
- **Swagger** auto docs at `/docs`
- **Webpack** build, multi-stage **Docker** image

### Frontend (`apps/frontend`)

- **React 19** + **Vite 8**
- **TanStack Router** — file-based, type-safe routing
- **TanStack Query** + **Zustand** — server and client state
- **Tailwind CSS 4** + **shadcn/ui** + **Radix UI**
- **Zod** runtime validation
- **Nginx** static serving for the production image

### Shared (`packages/`)

- `@org/backend-*` — base, config, constants, crypto, database, decorators, enum, filters, helpers, interceptors, interfaces, jwt, redis
- `@org/shared-contracts` — DTOs and types shared by both apps

## 🚀 Quick Start

### Prerequisites

| Tool   | Version | Install                             |
| ------ | ------- | ----------------------------------- |
| Node   | 26.x    | https://nodejs.org / nvm            |
| pnpm   | 10.x    | `npm install -g pnpm@10`            |
| Docker | 20+     | https://docs.docker.com/get-docker/ |
| Git    | 2.40+   | `brew install git` / system package |

CI and both Dockerfiles run Node 26. `engines` allows `>=24`, but 26 is what everything is
built and tested against. Node 26 no longer ships corepack, which is why pnpm is installed
as a global rather than activated through it.

### Install

```bash
git clone https://github.com/vukiman1/tuvimienphi.git
cd tuvimienphi
pnpm install                              # installs deps + sets up husky
pnpm bootstrap                            # copies .env files, boots Postgres + Redis, runs migrations
```

`pnpm bootstrap` is idempotent — it never overwrites an existing `.env`. The manual equivalent:

```bash
cp apps/backend/.env.example apps/backend/.env
cp apps/frontend/.env.example apps/frontend/.env
pnpm infra:up                             # docker compose up -d db redis
pnpm db:migration:run                     # apply latest migrations
```

### Run both apps in dev

```bash
pnpm dev                                  # backend :3000 + frontend :4200, parallel
```

Or one at a time:

```bash
pnpm dev:backend                          # http://localhost:3000/api
pnpm dev:frontend                         # http://localhost:4200
```

Swagger API docs: http://localhost:3000/docs

Routes are served under the `api` prefix; the health probes and the Swagger UI sit outside it.

There is no seed account — sign up through the UI and confirm the emailed code. `RESEND_API_KEY`
is optional for this: with it empty the send is skipped, but the code is part of the subject line
the backend logs, so registration, password reset and two-factor recovery all still complete
locally. Read the code off the backend output.

## 🧰 Common Commands

| Task               | Command                                |
| ------------------ | -------------------------------------- |
| Format check       | `pnpm format:check`                    |
| Format write       | `pnpm format`                          |
| Lint               | `pnpm lint`                            |
| Typecheck          | `pnpm typecheck`                       |
| Unit tests         | `pnpm test`                            |
| E2E (Playwright)   | `pnpm e2e`                             |
| Build all          | `pnpm build`                           |
| Affected only      | `pnpm affected -t lint typecheck test` |
| Docker backend up  | `pnpm docker:backend:up`               |
| Infra logs         | `pnpm infra:logs`                      |
| Migration create   | `pnpm db:migration:create <Name>`      |
| Migration generate | `pnpm db:migration:generate <Name>`    |
| Migration revert   | `pnpm db:migration:revert`             |

Nx directly: `pnpm nx <target> <project>`. Project graph: `pnpm nx graph`.

## 🏗️ Project Structure

```
.
├── apps/
│   ├── backend/             NestJS app
│   ├── backend-e2e/         Jest + axios e2e against a real Postgres and Redis
│   ├── frontend/            React SPA (Vite)
│   └── frontend-e2e/        Playwright e2e
├── packages/
│   ├── backend/             Reusable backend modules (jwt, redis, crypto, ...)
│   └── shared/contracts     DTOs + types shared FE ⇄ BE
├── tools/                   Helper scripts (migrations, seed, ...)
├── docs/                    Setup roadmap + architecture notes
├── .github/
│   ├── workflows/           pull-request.yml, push-dev.yml, pr-auto-label.yml
│   ├── settings.yml         Probot Settings (labels, repo config)
│   └── release.yml          Release note grouping by label
├── .husky/                  Git hooks
├── docker-compose.yml       Postgres + Redis (+ optional backend/frontend profiles)
└── nx.json                  Nx workspace config
```

## 🔧 Git Workflow

- **Default branch**: `dev`
- **Commit convention**: `type(scope): description` — Conventional Commits, enforced by commitlint.
- Type: `feat`, `fix`, `chore`, `docs`, `refactor`, `perf`, `test`, `ci`, `build`.
- Scope (suggested): `backend`, `frontend`, `ci`, `deps`, `infra`.
- PR titles follow the same format, and the auto-label workflow turns them into `type/*` + `scope/*`.

### Pre-commit hook

- `lint-staged`: prettier + eslint over staged files, auto-fixing.

### Commit-msg hook

- `commitlint` against `@commitlint/config-conventional`.

### Pre-push hook

- `pnpm nx affected -t lint typecheck` — only the projects affected relative to `origin/dev`. A failure blocks the push.

Emergency bypass: `git commit --no-verify` (same flag for push). Use sparingly.

## 🐳 Docker

### Local infrastructure only

```bash
docker compose up -d db redis
```

### Full stack (backend + frontend behind nginx)

```bash
docker compose --profile backend --profile frontend up --build
# backend  :3000
# frontend :4200 (nginx serving the SPA)
```

### Build images

```bash
pnpm nx run-many -t docker-build         # Nx prep pipeline for both
docker build -f apps/backend/Dockerfile -t tuvimienphi-backend .
docker build -f apps/frontend/Dockerfile -t tuvimienphi-frontend .
```

## 🌐 Production (VPS)

[`docker-compose.prod.yml`](docker-compose.prod.yml) runs the backend, Postgres and Redis on a single
small VPS. It is a separate file from `docker-compose.yml`, which stays dev-only: different project
name, memory limits sized for a 2 GB box, no secret has a default, and nothing is published past
loopback.

| Service       | Notes                                                                                               |
| ------------- | --------------------------------------------------------------------------------------------------- |
| `db`          | Postgres 17, tuned for its 384 MB limit, named volume                                               |
| `redis`       | password + AOF persistence; `maxmemory` with `noeviction`, so BullMQ never has a queued job evicted |
| `migrate`     | one-shot `typeorm migration:run`; `backend` will not start until it exits 0                         |
| `backend`     | pulled from GHCR, loopback port only                                                                |
| `cloudflared` | profile `tunnel` — public ingress without an inbound port                                           |
| `db-backup`   | profile `backup` — periodic `pg_dump` to Cloudflare R2                                              |

### First deploy

A 2 GB VPS ships with no swap, and Postgres plus Node will not fit without it:

```bash
sudo fallocate -l 2G /swapfile && sudo chmod 600 /swapfile
sudo mkswap /swapfile && sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
```

Every service runs from a published image, so the box needs two files and no checkout:

```bash
mkdir -p /opt/tuvimienphi && cd /opt/tuvimienphi
curl -O https://raw.githubusercontent.com/vukiman1/tuvimienphi/dev/docker-compose.prod.yml
curl -o .env https://raw.githubusercontent.com/vukiman1/tuvimienphi/dev/.env.prod.example
chmod 600 .env
```

Fill `.env` in. It sets `COMPOSE_FILE`, so no command below needs `-f` or `--env-file`:

```bash
docker compose pull
docker compose up -d
curl -s localhost:3000/health/readiness
```

**Do not build on the VPS.** A workspace build peaks well above what 2 GB holds. Both images come
from [`publish-image.yml`](.github/workflows/publish-image.yml), which runs on every push to `dev`
and can also be dispatched by hand. It pushes `latest` and a `sha-` tag for each and prints them in
its run summary.

### Deploying

A push to `dev` that touches the backend deploys it. `publish-image.yml` builds both images, then
calls [`deploy-backend.yml`](.github/workflows/deploy-backend.yml), which connects to the VPS over SSH
and runs [`tools/vps/deploy-backend.sh`](tools/vps/deploy-backend.sh). The script:

1. fetches `docker-compose.prod.yml` at the commit being deployed,
2. pins `BACKEND_IMAGE` in `.env` to that commit's `sha-` tag,
3. pulls the backend image, plus `db-backup` when the `backup` profile is on,
4. runs `docker compose up -d` and waits up to three minutes for the backend healthcheck,
5. removes this repository's images that no container uses any more.

Postgres, Redis and cloudflared are never pulled, so a merge does not restart them. A deploy that
does not turn healthy fails the workflow with the backend's last 100 log lines. Because `.env` holds
a `sha-` tag rather than `latest`, a later `docker compose up -d` by hand keeps running what was
deployed.

By hand, which also pulls every other image:

```bash
curl -O https://raw.githubusercontent.com/vukiman1/tuvimienphi/dev/docker-compose.prod.yml
docker compose pull
docker compose up -d
```

Compose recreates only the services whose configuration actually changed — editing Redis settings
leaves the backend container untouched, and a new image recreates `migrate` and `backend` while
Postgres and Redis keep running. Two things to keep straight:

- `docker compose restart` re-runs the **existing** container. It ignores a new image entirely, so a
  deploy done with `restart` silently ships the old build. Always `up -d`.
- Naming a service (`up -d backend`) restricts the update to it. After changing anything else, run
  plain `up -d` or the change will not be applied.

A failed migration aborts the deploy and leaves the previous backend serving, which is the intent.
Compose reports it as `service "migrate" didn't complete successfully`; the `dependency db failed to
start` lines that follow are misleading — Postgres is fine.

### Rollback

Run **Deploy Backend** from the Actions tab with an earlier commit from `dev`, or:

```bash
gh workflow run deploy-backend.yml -f commit=1a2b3c4
```

It refuses a commit that is not on `dev` or has no image on GHCR. Leaving the commit empty redeploys
the newest commit on `dev` that has an image, skipping commits that never published one (a
frontend-only change, say). Without GitHub, point
`BACKEND_IMAGE` at a `sha-` tag from a publish run summary and redeploy on the server:

```bash
sed -i 's|^BACKEND_IMAGE=.*|BACKEND_IMAGE=ghcr.io/vukiman1/tuvimienphi-backend:sha-1a2b3c4|' .env
docker compose up -d
```

### Deploy access

The workflow logs in as a dedicated user that can run Docker and owns the deploy directory. On the
VPS:

```bash
sudo adduser --disabled-password --gecos '' deploy
sudo usermod -aG docker deploy
sudo chown -R deploy:deploy /opt/tuvimienphi
sudo install -d -m 700 -o deploy -g deploy /home/deploy/.ssh
```

Membership of the `docker` group is root-equivalent, so the key below is as sensitive as a root key.
Create it on your own machine, along with the server's host keys:

```bash
ssh-keygen -t ed25519 -N '' -C tuvimienphi-deploy -f tuvimienphi-deploy
ssh-keyscan -p 22 <host> > known_hosts
```

`deploy` has no password to log in with, so authorize the key from your usual session on the VPS,
pasting the contents of `tuvimienphi-deploy.pub`:

```bash
echo '<contents of tuvimienphi-deploy.pub>' | sudo -u deploy tee -a /home/deploy/.ssh/authorized_keys
sudo chmod 600 /home/deploy/.ssh/authorized_keys
```

Check the `known_hosts` fingerprints against `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub` run
on the server before trusting them. Then store everything in the `vps-sieu-toc-production`
environment.

```bash
gh api -X PUT repos/vukiman1/tuvimienphi/environments/vps-sieu-toc-production
gh secret set VPS_HOST --env vps-sieu-toc-production --body '<host>'
gh secret set VPS_SSH_KEY --env vps-sieu-toc-production < tuvimienphi-deploy
gh secret set VPS_SSH_KNOWN_HOSTS --env vps-sieu-toc-production < known_hosts
gh variable set VPS_USER --env vps-sieu-toc-production --body deploy
```

`VPS_USER` is a variable rather than a secret on purpose. GitHub masks every occurrence of a secret's
value in the logs, and with the value `deploy` that turned step names and the script's output into
`***`.

Two more optional variables cover a non-default setup: `VPS_SSH_PORT` (default `22`) and
`VPS_DEPLOY_PATH` (default `/opt/tuvimienphi`). A deploy with any required secret or `VPS_USER`
missing fails before it connects and names what to add.

### Optional profiles

```bash
docker compose --profile tunnel up -d     # Cloudflare Tunnel
docker compose --profile backup up -d     # pg_dump to R2 on an interval
```

The tunnel is remotely managed: `TUNNEL_TOKEN` is all the container needs, and the routing lives in
Zero Trust › Networks › Tunnels › Public Hostname. Set **Type** to `HTTP` and **URL** to
`backend:3000` — not `localhost:3000`, which inside the cloudflared container resolves to itself. The
domain's nameservers must already be on Cloudflare.

### Secrets

Runtime secrets live only in `.env` on the server. They are not baked into the image, and no
workflow needs them: GitHub holds only the SSH access in the `vps-sieu-toc-production` environment, and both
workflows authenticate to GHCR with the automatic `GITHUB_TOKEN`.
`SECRET_KEY` encrypts TOTP secrets at rest, so on a database with real users, changing it locks every
enrolled account out permanently.

## 🤖 CI / CD

| Workflow             | Trigger                   | Jobs                                                                                                                                                                                                                                 |
| -------------------- | ------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `pull-request.yml`   | PR → `dev`                | preflight (branch freshness, workflow secrets, change detection), verify (format, codegen, lint, typecheck, test, build), docker, security-scan; backend-e2e, frontend-e2e, dashboard-e2e only when the `RUN_E2E` variable is `true` |
| `push-dev.yml`       | push → `dev`              | verify (format, then lint, typecheck, test, build for the projects affected since the last green run), security-scan                                                                                                                 |
| `publish-image.yml`  | push → `dev`, manual      | publish — builds the backend and pg-backup images and pushes `latest` + `sha-` to GHCR; then deploy backend (on `dev` only)                                                                                                          |
| `deploy-backend.yml` | called by publish, manual | deploy — SSH to the VPS and roll the backend to a commit's image                                                                                                                                                                     |
| `pr-auto-label.yml`  | PR opened/edited          | derive `type/*` + `scope/*` labels from the PR title                                                                                                                                                                                 |

Nx Cloud remote cache is wired up (`nxCloudId` in `nx.json`).

## 📐 Repository Configuration

Managed through [Probot Settings](https://github.com/apps/settings) — [`.github/settings.yml`](.github/settings.yml) syncs to GitHub on merge into `dev`. It covers:

- Label taxonomy (`type/*`, `scope/*`, `priority/*`, `status/*`)
- Branch protection rules
- Squash merge format (PR title → commit title)
- Security flags (vulnerability alerts, secret scanning)

Release notes are grouped by label via [`.github/release.yml`](.github/release.yml).

## 🗺️ Roadmap

See [`docs/setup-roadmap.md`](docs/setup-roadmap.md) for what is done and what is left, in priority
order. The infrastructure items it opened with — commitlint, health probes, throttler, helmet,
Sentry — have since landed.

## 📝 License

MIT.

---

<div align="center">

Built with ❤️ on top of [Nx](https://nx.dev) · [NestJS](https://nestjs.com) · [React](https://react.dev)

</div>
