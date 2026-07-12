# Outreach approval

The only supported configuration is `OUTREACH_MODE=DRAFT_ONLY`. Milestones 0–2 do not send email or place calls.

Future sending must implement the full approval state machine, transactional suppression checks, duplicate prevention, daily limits, bounce handling, opt-out preservation, and audit events. Inferred unverified addresses must remain unsendable unless verified or individually approved under the final policy.
