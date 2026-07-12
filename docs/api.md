# API

Swagger is served at `/docs`. Required routes: health/readiness; load create/list/detail/patch/evaluate; batch scoring and score history; ranked recommendations; driver, vehicle, and driver-state creation; broker/lane/settings reads; settings updates. `POST /api/loads` is idempotent by source and external ID. Evaluation needs a seeded/default driver state or a `driverStateId` body field.

SIA Milestones 0–2 add `POST /api/prospects/research`, `GET /api/prospects`, `GET /api/prospects/:id`, `GET /api/research-jobs/:id`, and `POST /api/research-jobs/:id/cancel`. Prospect submission accepts an `Idempotency-Key` header and returns HTTP 202. SIA routes require bearer authentication when `API_AUTH_TOKEN` is set and fail closed in production when it is absent.
