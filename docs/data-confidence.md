# Data confidence

Every claim is stored as a `ResearchObservation` linked to a `SourceRecord`. Confidence is 0–100 and verification uses the required statuses from primary verification through unknown.

General bands are 90–100 for current primary-source verification, 75–89 for multiple credible sources, 55–74 for strong indirect inference, 30–54 for weak inference, and 0–29 for unknown or unsupported information.

Inference requires an inference method. Conflicting values remain present; the canonical resolver flags close competing claims rather than silently selecting one. Outdated observations remain traceable and are excluded from automatic canonical selection.
