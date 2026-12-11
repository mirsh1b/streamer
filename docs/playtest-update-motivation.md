# PLAYTEST UPDATE — motivation diagnosis

## Observed
The previous 30-day playtest showed motivation reaching 100 early and remaining close to the cap. One career is not a representative balance sample.

## Current rules (source audit)
- `match_controller_rules.gd`: recovery adds 3 (REST) or 4 (SLEEP), up to two credited actions per day. Training adds 0.5 per unit below fatigue 65, otherwise subtracts 1. Match deltas depend on rating and win/loss.
- `dynamic_career.gd`: daily drift is clamped from `1 - penalty + (70 - motivation) * 0.025`. With no penalty, even motivation 100 receives +0.25 before rounding/clamping. Normal sleep alone adds 120 over thirty days before clipping, ignoring matches and other effects.
- Motivation affects training multiplier and match power. NPC and player activity share controller rules; changing the recovery rule is not cosmetic.

## Proposed follow-up (not applied)
Test diminishing positive recovery above 70, reaching zero at 85, and a genuinely mean-reverting daily drift. Keep low-motivation recovery, match rewards, penalties, goals and the 0–100 range meaningful. Do not treat 85 as a global hard cap: earned match/goal rewards can still reach 100. Compare controller parity, existing saves, progression distributions, and fatigue under identical seeds. Inspect normal, overloaded, poor-result and high-result schedules.

No coefficients changed, no simulation or benchmark started as part of this source audit. Approval and measured before/after results are needed before a balance change or any claim about speed, memory or long-term distributions.
