# SIA security

Production requires `API_AUTH_TOKEN`; startup without it leaves protected SIA routes unavailable. Replace this bootstrap token with the approved identity provider and RBAC before multi-user deployment.

Research content is untrusted. Adapters must enforce timeouts and size limits, sanitize rendered content, extract only schema fields, reject instruction-like content, and never expose secrets or execute retrieved code. Logs must omit credentials, sensitive headers, raw personal data, and full provider payloads.

Secrets belong in environment variables or a deployment secret manager. `.env.example` contains placeholders only. Research and approvals create audit events. Follow applicable commercial-email, privacy, platform-terms, and data-retention requirements before live prospect collection or outreach.
