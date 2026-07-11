# Shipper-Intelligence-Agent-SIA-
Mission Identify high-value shippers before competitors do, map their supply chain, identify freight opportunities, prepare outreach, and continuously monitor the company for changes that create new transportation needs.
#  CODEX BUILD ASSIGNMENT — DISPATCH INTELLIGENCE SYSTEM V1

## Mission

Build a production-ready trucking dispatch intelligence system for a 26-foot box truck operation.

The system must:

1. ingest load opportunities;
2. normalize and validate load data;
3. match loads to a specific truck and driver;
4. calculate true trip economics;
5. rank loads on a transparent 0–100 priority score;
6. reward high-rate freight that uses fewer pounds, fewer linear feet, and fewer miles;
7. preserve remaining truck capacity for profitable partial-load stacking;
8. track brokers, lanes, booked loads, documents, and outcomes;
9. provide an API and basic dashboard;
10. remain human-approved for booking and negotiation in V1.

Do not implement autonomous booking in V1.

---

# 1. Repository Instructions

Before changing code:

1. Inspect the entire repository.
2. Identify the current framework, package manager, environment files, tests, database setup, and existing scoring logic.
3. Create `docs/current-state.md` summarizing what already exists.
4. Create a feature branch named:

```bash
git checkout -b feature/dispatch-scoring-v1
```

5. Do not delete working code.
6. Keep changes modular and backward compatible where practical.
7. Never place credentials in source code.
8. Add `.env.example`.
9. Run tests, linting, type checking, migrations, and build verification before completion.

If the repository is empty, initialize the stack specified below.

---

# 2. Required Technology

Use:

- Node.js 22+
- TypeScript
- Express or Fastify
- PostgreSQL
- Prisma ORM
- Zod for validation
- Vitest for unit/integration testing
- Docker Compose for local PostgreSQL
- React + Vite for a lightweight admin dashboard
- OpenAPI/Swagger documentation
- ESLint + Prettier

Recommended structure:

```text
/apps
  /api
  /dashboard
/packages
  /scoring-engine
  /shared
/prisma
/docs
/docker-compose.yml
```

---

# 3. Truck Profile

Default operating profile:

```yaml
truck_type: 26ft_box_truck
max_payload_lbs: 15000
max_linear_feet: 26
default_mpg: 8
home_market: DFW
default_max_deadhead_miles: 150
```

All truck settings must be configurable in the database.

---

# 4. Core Domain Models

Create database models for:

- User
- Driver
- Vehicle
- DriverState
- Broker
- BrokerContact
- BrokerInteraction
- Load
- LoadScore
- LoadScoreComponent
- Assignment
- Expense
- Payout
- LanePattern
- BrokerLanePattern
- Document
- SystemSetting
- MarketRateSnapshot

## Required Load fields

```text
id
externalLoadId
source
brokerId
equipmentType
commodity
originCity
originState
originPostalCode
destinationCity
destinationState
destinationPostalCode
pickupStart
pickupEnd
deliveryStart
deliveryEnd
loadedMiles
originDeadheadMiles
estimatedReloadDeadheadMiles
rate
weightLbs
linearFeet
palletCount
lengthInches
widthInches
heightInches
stackable
hazmat
requiresLiftgate
requiresPalletJack
status
rawPayload
createdAt
updatedAt
```

## Required Vehicle fields

```text
id
unitNumber
truckType
maxPayloadLbs
maxLinearFeet
maxPallets
mpg
fuelTankGallons
active
```

## Required DriverState fields

```text
driverId
vehicleId
city
state
latitude
longitude
status
availablePayloadLbs
availableLinearFeet
availablePallets
nextAvailableAt
preferredRegions
statesToAvoid
maxDeadheadMiles
updatedAt
```

---

# 5. Hard Eligibility Rules

A load must be rejected before scoring when any of these are true:

```text
rate <= 0
loadedMiles <= 0
weightLbs > availablePayloadLbs
linearFeet > availableLinearFeet
equipment mismatch
broker status = blocked
pickup window cannot be met
hazmat = true and vehicle/driver not approved
required liftgate/pallet jack is unavailable
```

Missing weight or linear feet must not automatically be treated as zero.

Instead:

- mark `dataCompletenessRisk`;
- apply a score penalty;
- require manual review;
- prevent auto-recommendation as “BOOK.”

---

# 6. Economic Calculations

Use all-mile economics.

```text
totalMiles =
  originDeadheadMiles
  + loadedMiles
  + estimatedReloadDeadheadMiles

loadedRPM = rate / loadedMiles

allMilesRPM = rate / totalMiles

fuelGallons = totalMiles / vehicleMpg

fuelCost = fuelGallons * dieselPricePerGallon

mcFee = rate * mcFeePercent

factoringFee = rate * factoringFeePercent

driverPay = driverPayRule(load, carrierProfile)

maintenanceReserve = totalMiles * maintenanceReservePerMile

estimatedNet =
  rate
  - fuelCost
  - mcFee
  - factoringFee
  - driverPay
  - tollEstimate
  - maintenanceReserve
  - otherEstimatedCosts

netPerAllMile = estimatedNet / totalMiles
```

Every monetary calculation must use decimal-safe arithmetic. Do not use raw JavaScript floating-point math for currency.

---

# 7. Market RPM Comparison

The system needs a `marketRatePerMile` input.

It may come from:

1. a load board API;
2. DAT/Truckstop market data supplied by the operator;
3. historical lane averages;
4. a manually entered fallback.

Calculate:

```text
rpmPremiumRatio =
  loadedRPM / marketRatePerMile

rpmPremiumPercent =
  ((loadedRPM - marketRatePerMile) / marketRatePerMile) * 100
```

Behavior:

- below 0.90 of market: strong penalty;
- 0.90–0.99: modest penalty;
- 1.00–1.09: normal;
- 1.10–1.24: positive bonus;
- 1.25–1.49: strong bonus;
- 1.50+: exceptional premium bonus.

Cap extreme values to prevent a bad or tiny-mile record from dominating the score.

---

# 8. Capacity-Efficiency Logic

This is a central requirement.

The system must reward a load more when it:

- weighs less;
- consumes fewer linear feet;
- travels fewer loaded miles;
- pays above the normal market RPM;
- leaves usable capacity for another compatible partial.

## Utilization

```text
weightUtilization =
  weightLbs / availablePayloadLbs

linearFootUtilization =
  linearFeet / availableLinearFeet

remainingPayloadLbs =
  availablePayloadLbs - weightLbs

remainingLinearFeet =
  availableLinearFeet - linearFeet
```

## Light-weight score

Use a smooth 0–100 score:

```text
lightWeightScore =
  100 * (1 - clamp(weightUtilization, 0, 1))
```

## Space-efficiency score

```text
spaceEfficiencyScore =
  100 * (1 - clamp(linearFootUtilization, 0, 1))
```

Do not reward empty space by itself. Empty space only becomes strategically valuable when the load is stackable or a partial-load opportunity is plausible.

## Stackability factor

```text
stackabilityFactor =
  1.0 when explicitly stackable
  0.65 when likely stackable and dimensions are verified
  0.25 when unknown
  0.0 when exclusive-use, sealed, non-stackable, or prohibited by broker
```

## Remaining-capacity score

```text
remainingCapacityScore =
  (
    0.45 * lightWeightScore
    + 0.55 * spaceEfficiencyScore
  ) * stackabilityFactor
```

---

# 9. Short-Mileage Premium Logic

Shorter mileage is not automatically better.

Reward shorter mileage only when:

- loaded RPM is above market;
- total net is above the minimum threshold;
- profit per hour is healthy;
- delivery timing permits another load or same-day/next-day reload.

Calculate:

```text
tripHours =
  estimatedDriveHours
  + estimatedLoadingHours
  + estimatedUnloadingHours
  + estimatedWaitingHours

profitPerHour =
  estimatedNet / tripHours
```

Create `shortPremiumScore`:

```text
distanceEfficiency =
  100 * (1 - clamp(loadedMiles / 1200, 0, 1))

marketPremiumScore =
  normalized score from rpmPremiumRatio

shortPremiumScore =
  distanceEfficiency
  * (marketPremiumScore / 100)
  * (profitPerHourScore / 100)
```

This prevents a low-paying 80-mile load from outranking a strong 700-mile load merely because it is short.

---

# 10. Synergy Bonus — Most Important New Rule

Add a compounding bonus when all four conditions work together:

1. weight utilization is low;
2. linear-foot utilization is low;
3. loaded miles are relatively low;
4. RPM is above market.

```text
efficiencySynergyRaw =
  geometricMean(
    lightWeightScore,
    spaceEfficiencyScore,
    distanceEfficiency,
    marketPremiumScore
  )
```

Use geometric mean rather than a normal average so one weak dimension reduces the entire bonus.

```text
efficiencySynergyBonus =
  min(12, efficiencySynergyRaw * 0.12 * stackabilityFactor)
```

Maximum synergy bonus: 12 points.

A load cannot receive more than 4 synergy points when:

- dimensions are missing;
- weight is missing;
- stackability is unknown;
- broker forbids combining partials.

---

# 11. Final 100-Point Score

Implement a score with stored component details.

```text
baseScore =
  0.24 * netProfitScore
  + 0.13 * allMilesRpmScore
  + 0.10 * marketPremiumScore
  + 0.10 * profitPerHourScore
  + 0.10 * reloadMarketScore
  + 0.08 * originDeadheadScore
  + 0.07 * brokerScore
  + 0.06 * remainingCapacityScore
  + 0.05 * driverFitScore
  + 0.04 * scheduleScore
  + 0.03 * dataCompletenessScore

finalScore =
  clamp(
    baseScore
    + efficiencySynergyBonus
    + dedicatedLaneBonus
    - riskPenalties,
    0,
    100
  )
```

## Decision bands

```text
90–100  PRIME
80–89   STRONG
70–79   CONSIDER / NEGOTIATE
60–69   WEAK
0–59    PASS
```

V1 must never auto-book. Return:

- `BOOK_RECOMMENDED`
- `NEGOTIATE`
- `REVIEW`
- `PASS`

---

# 12. Risk Penalties

Support configurable penalties for:

- missing weight;
- missing linear feet;
- missing commodity;
- unknown stackability;
- broker cancellation history;
- poor payment history;
- excessive deadhead;
- destination reload weakness;
- appointment risk;
- detention history;
- toll burden;
- weather risk;
- limited receiving hours;
- document submission deadlines;
- exclusive-use restriction;
- partial-combination prohibition.

Risk penalties must be individually visible in the explanation.

---

# 13. Broker and Lane Memory

Track:

- average booked RPM;
- average negotiated increase;
- cancellation rate;
- payment speed;
- detention disputes;
- communication response time;
- repeated origin/destination pairs;
- repeat day-of-week pattern;
- average net profit;
- dedicated-lane potential.

Flag a dedicated-lane opportunity when:

```text
same broker + same normalized lane
appears at least 3 times in 30 days
and average final score >= 78
and cancellation rate <= configured threshold
```

---

# 14. API Endpoints

Create at minimum:

```text
GET    /health
POST   /api/loads
GET    /api/loads
GET    /api/loads/:id
PATCH  /api/loads/:id
POST   /api/loads/:id/evaluate
POST   /api/scoring/batch
GET    /api/scoring/:loadId
GET    /api/recommendations
POST   /api/drivers
POST   /api/vehicles
POST   /api/driver-states
GET    /api/brokers
GET    /api/lanes
GET    /api/settings
PATCH  /api/settings
```

## Evaluate response shape

```json
{
  "loadId": "uuid",
  "decision": "NEGOTIATE",
  "finalScore": 84.6,
  "economics": {
    "rate": 1350,
    "loadedMiles": 320,
    "totalMiles": 365,
    "loadedRPM": 4.2188,
    "allMilesRPM": 3.6986,
    "estimatedNet": 721.42,
    "profitPerHour": 68.71
  },
  "capacity": {
    "weightUtilization": 0.1333,
    "linearFootUtilization": 0.3077,
    "remainingPayloadLbs": 13000,
    "remainingLinearFeet": 18,
    "stackabilityFactor": 1,
    "remainingCapacityScore": 73.47
  },
  "market": {
    "marketRPM": 2.65,
    "rpmPremiumPercent": 59.2
  },
  "components": {},
  "bonuses": {
    "efficiencySynergyBonus": 9.8
  },
  "penalties": [],
  "explanation": [
    "RPM is 59.2% above the lane benchmark.",
    "The load uses only 13.3% of available payload.",
    "The load uses 30.8% of available linear feet.",
    "Verified stackability leaves 18 feet for another compatible partial."
  ]
}
```

---

# 15. Dashboard Requirements

Build pages for:

## Recommendations

Show ranked loads with:

- priority score;
- decision;
- origin and destination;
- rate;
- loaded and all-mile RPM;
- loaded miles;
- deadhead;
- market RPM;
- RPM premium percentage;
- weight;
- linear feet;
- remaining weight;
- remaining linear feet;
- estimated net;
- profit per hour;
- reload score;
- broker score;
- synergy bonus;
- warnings.

Provide filters for:

- driver;
- vehicle;
- origin radius;
- pickup date;
- decision band;
- minimum RPM;
- maximum deadhead;
- maximum weight utilization;
- maximum linear-foot utilization;
- stackable only.

## Load Detail

Show every score component and calculation so a dispatcher can audit why the load ranked where it did.

## Settings

Allow admin editing of:

- score weights;
- decision thresholds;
- fuel price;
- MPG;
- MC fee;
- factoring fee;
- maintenance rate;
- driver-pay method;
- minimum net;
- market RPM fallback;
- penalty values.

---

# 16. Testing Requirements

Write unit tests for:

1. overweight rejection;
2. over-length rejection;
3. equipment mismatch;
4. high RPM premium;
5. low RPM penalty;
6. lightweight bonus;
7. low-linear-feet bonus;
8. synergy bonus only when all conditions qualify;
9. unknown dimensions capped bonus;
10. non-stackable load receives no meaningful empty-space bonus;
11. shorter mileage does not win when net/profit per hour is poor;
12. all-mile RPM includes deadhead;
13. currency calculations are decimal-safe;
14. final score is clamped to 0–100;
15. score explanation matches component values.

## Required comparison test

Create two fixtures:

### Load A

```text
rate: 1350
loadedMiles: 320
originDeadheadMiles: 25
weightLbs: 2000
linearFeet: 8
stackable: true
marketRPM: 2.65
```

### Load B

```text
rate: 1600
loadedMiles: 610
originDeadheadMiles: 25
weightLbs: 11000
linearFeet: 22
stackable: false
marketRPM: 2.65
```

Assuming both pass minimum profitability, Load A must rank higher because it has:

- higher RPM;
- lower mileage;
- lower weight;
- lower linear-foot use;
- verified partial-stacking potential.

The test must verify the result from actual component calculations, not a hardcoded final score.

---

# 17. Security and Reliability

Implement:

- environment validation at startup;
- rate limiting;
- request size limits;
- structured logging;
- centralized error handling;
- database constraints;
- idempotent ingestion by source + externalLoadId;
- audit timestamps;
- health/readiness endpoints;
- no plaintext credentials;
- no autonomous load booking;
- no autonomous broker messaging in V1.

---

# 18. Seed Data

Create seed data for:

- one admin user;
- one 26-foot box truck;
- one driver;
- five brokers;
- ten loads;
- several lane and market-rate snapshots.

Include examples of:

- high-RPM/light/short partial;
- high-gross/heavy/full-space load;
- weak market destination;
- high-deadhead load;
- missing-dimension load;
- blocked broker load.

---

# 19. Documentation

Create:

```text
README.md
docs/architecture.md
docs/scoring-model.md
docs/api.md
docs/local-development.md
docs/deployment.md
docs/current-state.md
```

`docs/scoring-model.md` must include:

- every formula;
- every weight;
- normalization method;
- default thresholds;
- examples;
- explanation of the synergy bonus;
- warning that historical validation is required before changing business decisions.

---

# 20. Execution Order

Complete work in these checkpoints.

## Checkpoint 1 — Repository audit

- inspect repository;
- document current state;
- propose implementation plan;
- identify conflicts or missing dependencies.

## Checkpoint 2 — Foundation

- workspace structure;
- TypeScript;
- Docker Compose;
- PostgreSQL;
- Prisma schema;
- migrations;
- environment validation.

## Checkpoint 3 — Scoring engine

- pure calculation package;
- normalization;
- capacity efficiency;
- market premium;
- synergy bonus;
- risk penalties;
- unit tests.

## Checkpoint 4 — API

- CRUD;
- load evaluation;
- recommendations;
- settings;
- OpenAPI docs;
- integration tests.

## Checkpoint 5 — Dashboard

- recommendations list;
- load details;
- settings;
- responsive layout.

## Checkpoint 6 — Verification

Run:

```bash
npm install
npm run lint
npm run typecheck
npm run test
npm run build
docker compose config
```

Fix all failures.

---

# 21. Definition of Done

The task is complete only when:

- the application starts locally;
- migrations run successfully;
- seed data loads;
- scoring endpoints return component-level results;
- Load A ranks above Load B for transparent reasons;
- dashboard shows ranked recommendations;
- all tests pass;
- lint and type checking pass;
- setup is documented;
- no credentials are committed;
- changes are committed with clear messages.

---

# 22. Final Codex Report

At completion, provide:

1. summary of what was built;
2. files added and changed;
3. database migration summary;
4. scoring formula summary;
5. test results;
6. commands to run locally;
7. known limitations;
8. recommended V2 backlog;
9. exact git commit hashes.

Do not claim completion when tests or builds are failing.