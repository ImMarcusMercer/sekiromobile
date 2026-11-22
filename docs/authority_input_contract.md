# Private combat authority input seam

Implementation batch: 2026-11-10, project version 1.6.0.

`CombatAuthority` is a local simulation service. No RPC in NetworkManager calls
it yet, and Ready still does not start a match. This document describes the
implemented seam, not a complete network protocol.

## Ownership and stepping

Configure a server-created match ID and room epoch. Register two existing Fighter
instances with distinct CombatantState objects and transport peer IDs. Dedicated
servers must register only their clients; a phone host will register its own peer
through the same API. The adapter must derive sender identity from transport.

Registered fighters become human-controlled and externally simulated. Their
automatic physics callbacks do nothing; authority invokes the same simulate_step
used by offline Fighter physics. Both queued inputs are applied before stepping
either fighter. Existing 60 Hz engine physics is retained. Registration order is
currently stable simulation order; simultaneous-hit and draw policy is pending.

## Frame format

Exactly these seven fields are accepted:

| Field | Contract |
| --- | --- |
| match | Current server-created match ID |
| epoch | Current room epoch |
| seq | Increasing integer, maximum forward jump 120 |
| move | Finite Vector2, length at most 1.001, world X/Z axes |
| attack | Boolean held state |
| guard | Boolean held state |
| actions | At most three dictionaries containing name and value |

Actions: dash (finite unit-length-or-less Vector2), jump/heavy (null), art
(integer slot 0-2), item (equipped catalog item string). Unknown fields, actions,
owners, stale epochs/sequences, invalid numbers and oversized queues are rejected
before changing accepted sequence state. Queue size is bounded to four frames per
participant; one frame is processed per tick. Repeated sequences cannot repeat
actions. Acknowledgment means processed, not that a requested action succeeded.

Held-state transitions use Fighter's normal command boundary. After 30 ticks
without processed input, movement, guarding and charging are cleared once. A
timeout does not create a release attack. Fresh sequenced frames restore input.
Already-started actions retain normal combat behavior.

## Remaining integration

- Scene loading, server match configuration, countdown and readiness barrier.
- Reliable/redundant discrete action delivery and release recovery over ENet.
- Byte-size/rate limits at transport ingress, snapshots, events and client views.
- Deathblow requests, result policy and lifecycle including disconnect outcomes.
- Render-free dedicated simulation: Fighter still constructs animation/visual nodes.
- Full offline scene migration: existing offline scenes share the stepping function,
  but do not yet instantiate CombatAuthority.

No latency fairness, prediction or playable LAN match is claimed by this seam.

Validation: tests/combat_authority_smoke.gd exercises two actual human Fighters,
ownership, single stepping, movement, guarding, input rejection, bounded queues,
timeout cleanup and unchanged offline profile/session data.
