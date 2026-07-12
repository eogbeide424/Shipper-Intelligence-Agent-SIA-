# Research providers

Providers implement `ResearchProvider` and return sources, observations, and warnings. Adapters declare a provider name and cache duration. Orchestration records request time, duration, cache key, response metadata, and structured failures.

Provider rules:

- Use official APIs or authorized public access.
- Respect authentication, robots policies, terms, rate limits, and timeouts.
- Never bypass CAPTCHAs, paywalls, or access controls.
- Return observations that validate against the SIA domain schema.
- Mark inference and explain its method.
- Never fabricate contact methods or facilities.
- Use fixtures or mocks in automated tests.
