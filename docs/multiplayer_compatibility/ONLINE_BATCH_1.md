# Online integration — batch 1

2026-11-23, Asia/Manila. Source implementation and local integration evidence.
**No internet server is deployed and no public online mode is enabled.**

## Implemented

1. `NetworkInputStream` now drives the live network view. Every packet carries
   current movement, an independent packet sequence, and up to eight redundant
   action events. Up to 24 unacknowledged events are retained. Overflow closes the
   connection with an explanation instead of silently losing an action.
2. `CombatAuthority.accept_stream_input()` validates identity, match/epoch,
   packet order, finite movement, contiguous event IDs, event values and bounds
   before committing a packet. Duplicate events do not execute twice. It applies
   one action edge per simulation tick, preserving short press/release timing
   without a round trip between edges. Latest movement is independent of this
   action queue. Input timeout clears movement/holds and discards queued actions.
3. Snapshots carry a separate processed-event acknowledgment. Paired execution
   transitions discard/ack queued actions, retaining server-owned damage and
   existing action locks. The older validated frame API remains for regression
   clients; a fighter cannot switch back to it after entering stream mode.
4. `OnlineBackendClient` adds in-memory Nakama email sessions, profile reads,
   refresh/expiry handling, authenticated feature status and logout. Revision
   checks prevent late login responses from undoing local logout/configuration.
   Remote credentials require HTTPS; HTTP is explicitly limited to debug
   localhost tests. No offline save/progression is uploaded or imported.
5. Added local Nakama/PostgreSQL Compose configuration, migrations on startup,
   health checks and authenticated feature-status runtime module. All published
   development ports bind loopback; database/admin/signing credentials are not
   placed in the game. `backend/.gdignore` and both Android export exclusions
   keep backend files out of the app.
6. Added `--persistent` for a dedicated lobby that must stay available when
   empty. The default 60-second idle shutdown remains for existing test clients.

Current source contract: **`mortal-blade-online-stream-10`**.
Godot 4.7.2 Windows fingerprint:
`73ff0317ac84f71f2858d9dfe3e7e2762e53ebaf71e46e857c207f4e283095cb`.
The production 1.6.1 APK still contains the previous contract; no APK was rebuilt
by this batch. All participants must use matching source/builds for tests.

## Verification

| Check | Result / scope |
| --- | --- |
| Actual stream + authority under modeled impairment | PASS: 25% outgoing packet loss, variable delay, reordering, duplicates and delayed/lost ACKs; ordered exactly-once actions, fresh movement before ACK, direction changes, bounded history, malformed batch atomicity and timeout. Deterministic in-process impairment, not live WAN |
| Real ENet transport | PASS: separate loopback processes, both host/guest and dedicated/two-client topologies; mismatch/full room, unreachable server and disconnect |
| Graphical live controls | PASS: actual network view uses new stream over ENet; guard, attack, thrust warning, items/arts and mapped/mixed controls |
| Deathblow/results | PASS in both ENet topologies; paired lock, impact, result and cleanup |
| Menu and dedicated auto-start | PASS, including return to the menu and two ready guests starting a dedicated match |
| Persistent CLI | PASS: empty server survives simulated 120 seconds idle without occupying a fighter slot |
| Shared combat and compatibility | PASS: authority and rules-fingerprint regressions; gameplay tuning retained |
| Real backend | PASS: Nakama 3.42.0 + isolated PostgreSQL **17.5**; two accounts, bad-login rejection, profile, refresh/expiry, authenticated-only RPC, logout/revocation, late-response cancellation and offline-save isolation |
| Compose | YAML syntax and loopback-publication checks pass. Docker is absent; container execution and PostgreSQL 17.7 container compatibility **not tested** |
| Code hygiene | Godot import, Python compile, JavaScript syntax and `git diff --check` pass |

The native backend runner downloads a pinned official Nakama Windows archive,
verifies its SHA-256 and starts its own new database cluster. It stops its owned
services afterward. Existing PostgreSQL service/databases are not used. Only
sanitized Godot test output and the receipt are copied into research evidence;
private database/service directories remain in ignored `builds/online`.

### Input-delay model

Both probes model symmetric tick-rounded RTT and 20 Hz snapshot acknowledgments,
with no packet loss or rendering delay. Scenario: attack press, then attack
release and guard queued on the next tick.

| Modeled RTT | Earlier driver: guard server arrival | New stream: guard server application |
| --- | --- | --- |
| 33.3 ms | 116.7 ms | 33.3 ms |
| 66.7 ms | 200.0 ms | 50.0 ms |
| 100.0 ms | 233.3 ms | 66.7 ms |
| 166.7 ms | 450.0 ms | 100.0 ms |
| 200.0 ms | 483.3 ms | 116.7 ms |

This isolates acknowledgment-related blocking. It is **not measured internet
latency, input-to-screen latency or a deflect-success guarantee**. Gameplay locks
and the existing 180 ms server deflect window still apply. Local prediction,
the fixed 100 ms presentation buffer, jitter policy, clock alignment and
competitive lag compensation remain to be addressed. After a prolonged input
timeout, held actions require a fresh physical edge; timeout never invents an
attack release that could activate a charged move.

## Next integration work

- Live RTT/jitter/input-age diagnostics, repeatable socket-level impairment,
  local prediction/reconciliation and a bounded server timing/fairness policy.
- Player-facing account lifecycle, recovery/linking and secure platform token
  storage. The account adapter is currently tested directly, not exposed in a menu.
- Backend private rooms, process registry/allocator, signed short-lived join
  tickets and account-to-fighter admission; reconnect and rematch/recycling.
- A validated headless Linux build and hosted endpoint, then actual Android
  clients on separate networks. No server/budget/region is configured yet.
- Classic economy/eligibility decisions; trusted offline/online progression,
  exact-level Ranked matching, transactional inventory/results, rating and
  five-point verified-win rewards; service operations and security tests.

These additions do not pass Task 5 Gate E by themselves. See
[backend setup and commands](../../backend/README.md),
[Task 5](../../task5.md), and [batch evidence](online-batch-1-results.json).
