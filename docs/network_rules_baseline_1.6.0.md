# Network rules baseline — 1.6.0, 2026-11-10

This records the current combat contract before authority extraction. It does
not claim these rules are already simulated over the network. Current values
come from CombatRules, Fighter, GameSession and Main, not historical design tables.

| Rule | Baseline to preserve |
| --- | --- |
| Base vitality / posture / starting hearts | 1000 / 800 / 3 |
| Deflect / Mikiri window | 0.180 s / 0.32 s |
| Held thrust threshold | 0.30 s |
| Dash duration / cooldown | 0.22 s / 0.55 s |
| Heavy speed multiplier | 1.08 |
| Held-block posture multiplier | 0.35 |
| Posture break | Stagger, never automatic heart loss |
| Enemy deathblow opportunity | 3 s; expired window leaves 75% posture |
| Local PvP execution policy | 35% maximum-vitality damage at impact; no immediate single-player heart deduction |
| Single-player execution policy | One heart deducted on activation; idempotent impact handling |
| Landed sweep lock | 0.20 s |
| Generic special-hit lock | 0.30 s |
| Landed thrust posture multiplier | 1.15; preserve counter/dodge exceptions |
| Private LAN rewards | None; never call ranked/campaign reward mutation paths |
| Private LAN items | Future equal per-combatant temporary allowances; no owned-stock mutations |
| Current physics rate | Existing project rate; no networking-driven tick-rate change in this batch |

The present Fighter uses the local GameSession singleton for Arts and consumable
activation. Before combat replication, replace that dependency with independent
per-combatant match state and a shared authority. Do not activate remote fighters
through the current local inventory APIs or accept client HP/hit/result claims.

Initial Practice PvP means direct-IP private LAN rooms. Public practice queues,
Classic rewards/stock rules, trusted online level/stock migration, Ranked rating,
eligibility and disconnect penalties remain unresolved. Their unresolved policies
do not block LAN transport work; they do block exposing those public modes.

The lobby reserves slots and validates compatibility only. It has no authority
for movement, attack inputs, hit resolution, deathblows, item receipts or winners.
Those remain the next Task 5 implementation boundary.
