# Current project state

Audit date: 2026-07-10

## Workspace

The trucking workspace primarily contains operational artifacts: rate confirmations, BOL/POD files, load-board screenshots, spreadsheets, training material, and archived dispatch experiments. It did not contain a repository-local Git history or a production application at its root. Git previously resolved to `C:/Users/(DJC) BeatBando`, an unrelated, empty parent repository; V1 therefore initializes an isolated repository in this folder.

## Existing software

An archived prototype exists at `dat-dispatch/projects/Ai dispatcher/truckstop-dispatch-api`. It is a small CommonJS Express 4 proxy for Truckstop Rate Insights with no TypeScript, database, validation, tests, scoring engine, dashboard, migrations, rate limiting, or OpenAPI contract. It includes a local `.env` and credential-oriented material, so it is treated as reference only and is excluded from this application's Git scope. No credentials are copied into V1.

Other archived JavaScript and Python experiments are similarly reference material rather than an integrated application. No existing scoring implementation satisfies the assignment.

## Toolchain and dependencies

- Node.js: v24.14.1 (satisfies Node 22+)
- npm: 11.12.1
- Docker/Compose: not installed or not on PATH
- PostgreSQL: no repository-local database or migration history
- Package manager selected for V1: npm workspaces

## Conflicts and risks

- Docker cannot be executed locally until Docker Desktop/Compose is installed. The Compose definition can still be syntax-reviewed, and migrations/tests can use a supplied PostgreSQL `DATABASE_URL`.
- Live Truckstop/DAT access requires operator credentials and is deliberately optional. V1 uses historical/manual market snapshots and a configured fallback.
- Operational documents may contain sensitive information and credentials. The root `.gitignore` allow-lists application source and documentation only.
- V1 remains advisory: no autonomous booking and no autonomous broker messaging.

## Implementation plan

1. Establish an npm/TypeScript workspace, PostgreSQL Compose service, Prisma schema/migration, seed, and validated environment.
2. Build a pure, decimal-safe scoring package with hard eligibility, economics, capacity, premium, synergy, penalties, explanations, and required tests.
3. Build an Express API with validated CRUD/evaluation/recommendations/settings routes, structured errors/logging, rate limiting, idempotent ingestion, Swagger, and integration tests.
4. Build a React/Vite dashboard for recommendations, auditable load detail, and settings.
5. complete lint, typecheck, tests, builds, migration/seed verification where PostgreSQL is available, and document operation/deployment.
