# Scoring model

All currency uses Decimal.js. `totalMiles = originDeadhead + loadedMiles + estimatedReloadDeadhead`; loaded/all-mile RPM divide rate by loaded/total miles. Fuel is `(totalMiles / MPG) × diesel`; fees are rate percentages; maintenance is total miles × reserve; net subtracts fuel, MC fee, factoring, driver pay, tolls, maintenance, and other costs. Profit/hour is net divided by drive, loading, unloading, and waiting hours.

Weight and space scores are `100 × (1 − utilization)`. Their 45/55 blend is multiplied by stackability: 1 verified, .65 likely with dimensions, .25 unknown, 0 prohibited/non-stackable. Market premium bands are penalized below .90, normal at 1–1.09, positive at 1.10–1.24, strong at 1.25–1.49, and capped exceptional at 1.50+. Distance efficiency is `100 × (1 − clamp(loadedMiles/1200))`; short premium multiplies distance, market premium, and profit/hour scores.

Synergy is the geometric mean of light-weight, space, distance, and market-premium scores, multiplied by `.12 × stackability`, capped at 12. Missing weight/dimensions, unknown stackability, or prohibited partials cap it at 4.

Base weights: net 24%, all-mile RPM 13%, market premium 10%, profit/hour 10%, reload 10%, origin deadhead 8%, broker 7%, remaining capacity 6%, driver fit 5%, schedule 4%, completeness 3%. Final is base + synergy + dedicated-lane bonus − individually visible penalties, clamped 0–100. Bands: 90 PRIME, 80 STRONG, 70 CONSIDER/NEGOTIATE, 60 WEAK, below 60 PASS. Incomplete critical data forces REVIEW and can never produce BOOK_RECOMMENDED.

Defaults: fuel $3.50, 8 MPG, MC 8%, factoring 3%, maintenance $0.18/all-mile, driver pay 25%, minimum net $250, fallback market RPM $2.65. Historical validation is required before changing business decisions or tuning weights and thresholds.
