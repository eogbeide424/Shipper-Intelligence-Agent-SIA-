# Local development

Requirements: Node 22+, npm, Docker Compose (or PostgreSQL 17). Copy `.env.example` to `.env`. Run `docker compose up -d`, `npm install`, `npm run db:generate`, `npm run db:migrate`, and `npm run db:seed`. Start API with `npm run dev` and dashboard with `npm run dev:dashboard`. Verification: `npm run lint`, `npm run typecheck`, `npm run test`, `npm run build`, `docker compose config`.

If Docker is unavailable, set `DATABASE_URL` to an accessible PostgreSQL database. No live load-board credentials are required; market rates can be entered or seeded.

For SIA, set a development `API_AUTH_TOKEN` of at least 32 characters. `SIA_RESEARCH_ENABLED=false` keeps the durable worker off; set it to `true` after applying the SIA migration to start pg-boss and the company-research worker. The fixture company provider requires no external credentials.
