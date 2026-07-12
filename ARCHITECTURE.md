# System architecture

Dispatch Intelligence is an npm/TypeScript monorepo. Express owns HTTP APIs, PostgreSQL and Prisma own state, React/Vite provides the dashboard, and pure workspace packages contain scoring and SIA domain logic.

SIA uses a staged, durable workflow rather than an unconstrained autonomous agent. `POST /api/prospects/research` deduplicates a company, creates an idempotent research job, and submits a singleton pg-boss job. Provider adapters return source metadata and schema-validated observations. The worker saves partial results after each provider and records provider failures without deleting successful observations.

Canonical company fields are query projections. `ResearchObservation` and `SourceRecord` are the evidence system of record. Conflicting observations remain stored and are resolved explicitly. Inference statuses are never rendered as verified facts.

Research is disabled by default. Outreach remains draft-only.
