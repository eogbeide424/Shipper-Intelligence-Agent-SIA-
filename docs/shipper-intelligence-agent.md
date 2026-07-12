# Shipper Intelligence Agent

SIA discovers and researches prospective direct shippers for box-truck and related transportation services. Milestones 0–2 provide the evidence model, provider contracts, research jobs, API routes, and durable queue.

Submit research:

```bash
curl -X POST http://localhost:3000/api/prospects/research \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: example-company-2026-07-11" \
  -H "Authorization: Bearer $API_AUTH_TOKEN" \
  -d '{"companyName":"Example Company","websiteUrl":"https://example.com"}'
```

Enable background processing with `SIA_RESEARCH_ENABLED=true`. The current fixture provider makes the workflow testable without external services. Real search, website, news, facility, and contact adapters are subsequent provider implementations.

Read a job with `GET /api/research-jobs/:id` and a prospect with `GET /api/prospects/:id`. Cancel queued work with `POST /api/research-jobs/:id/cancel`.
