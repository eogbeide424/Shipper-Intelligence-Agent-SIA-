# Deployment

Build with `npm ci && npm run db:generate && npm run build`. Supply `DATABASE_URL`, `NODE_ENV=production`, `PORT`, `DASHBOARD_ORIGIN`, and `LOG_LEVEL` through a secret manager. Apply `npm run db:migrate` before API rollout. Serve `apps/dashboard/dist` from a static host and proxy `/api` to the API. Use managed PostgreSQL backups, TLS, restricted network access, log retention, uptime probes on `/health`, and database probes on `/ready`.

SIA production deployments also require `API_AUTH_TOKEN` and explicit `SIA_RESEARCH_ENABLED=true`. pg-boss creates its own PostgreSQL schema on first worker start; the database role therefore needs schema-creation and migration permissions during deployment. Run only the intended number of workers, monitor queue failures, and keep `OUTREACH_MODE=DRAFT_ONLY`.
