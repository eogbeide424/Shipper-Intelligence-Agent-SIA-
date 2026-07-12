# Architecture

The npm workspace separates the Express/Prisma API, Vite/React dashboard, pure scoring engine, and shared Zod contracts. PostgreSQL owns operational state and immutable score snapshots. Ingestion is idempotent on `(source, externalLoadId)`. The scoring package has no database dependency; the API assembles a load, vehicle, driver state, broker memory, market benchmark, and settings before persisting every component, bonus, penalty, and explanation.

Security controls include startup environment validation, Helmet, CORS, 1 MB JSON limits, rate limiting, structured request logging, centralized errors, database constraints, and ignored secrets. Booking and outbound broker communication are intentionally absent.

SIA extends this architecture with pure domain/provider/scoring packages, source-backed observations, idempotent research jobs, and pg-boss running in PostgreSQL. Provider failures are isolated so successful partial observations remain available. See the repository-level `ARCHITECTURE.md` for the SIA workflow.
