# Mortal Blade — internet multiplayer assessment

Reviewed 2026-11-23 (Asia/Manila), against `task5.md` and the current working tree.
The owner confirmed there is no online game server yet. No routed internet match,
remote deployment, Android WAN test, or public endpoint availability is claimed.

**Follow-up:** [Online batch 1](ONLINE_BATCH_1.md) implements a new input stream
and locally tested Nakama/account foundations. Findings below describe the
pre-integration baseline; deployed service and WAN acceptance are still pending.

**Batch 2:** [Online batch 2](ONLINE_BATCH_2.md) connects private-room allocation,
signed tickets and account-bound Godot admission in real local service/ENet tests.
The online-room menu, hosted/protected transport and Android WAN gate remain pending.

**Latest:** [Online batch 3](ONLINE_BATCH_3.md) now exposes and locally tests
the account/private-room menu through real backend admission and match return.
Hosted/protected transport and Android WAN acceptance are still pending.

## Verdict

The existing Godot authoritative duel is a reusable foundation for internet
dedicated servers. It is **not an implemented online service**. Direct public-IPv4
joining is possible in the code, conditional on a reachable compatible UDP server;
this has not been tested across the internet. Accounts, online private-room
invitations, Classic/Ranked queues, allocation, join tickets, durable settlement,
and authenticated reconnect are absent.

`task5.md` already specifies the required online architecture: Nakama + PostgreSQL
with separate Godot dedicated combat servers. Its main checklist predates later
implementation batches: unchecked entries in sections 2–8 do not always mean no
code exists. Conversely, the completed LAN batches do not satisfy internet gates.

## Code findings mapped to Task 5

| Task area | Verified current implementation | Remaining online work |
| --- | --- | --- |
| 2–6: shared combat and protocol | Server-owned two-fighter simulation, private combatant state, match/epoch/sequence checks, bounded inputs, snapshots, readiness, results and effects | Online identity/admission and mode policies; broader failure/fairness validation. Offline gameplay still uses Fighter directly; a single CombatAuthority for every offline path is not proven |
| 7, 9: network feel | 60 Hz authority, 20 Hz snapshots, acknowledged input edges, fixed 100 ms movement presentation buffer | Independent movement delivery, acknowledged action history, local prediction/reconciliation, measured RTT/jitter/loss, explicit competitive timing policy and adverse-network tests |
| 10–11: backend/trust | Local saves and private temporary stock exist | Nakama/PostgreSQL configuration, authentication/session lifecycle, trusted account level/inventory and offline-to-online trust policy |
| 12: internet access and rooms | `join()` accepts literal public IPv4, using ENet UDP; Android network permissions enabled | Deployed endpoint/region configuration, domain/IPv6 support if desired, room codes/invitations and public queues. Existing UI calls it LAN; Classic/Ranked show unavailable |
| 13: allocation/admission | One room, two participant slots per NetworkManager/process; fingerprint handshake | Server registry/health/capacity, allocator, signed short-lived single-use tickets, account-to-slot binding. The fingerprint and echoed epoch are compatibility/session checks, not account authentication |
| 14: economy/results | Reliable final private result; no private economic rewards | Transactional reservations/receipts, durable idempotent results/rewards/rating. Keep private temporary supplies separate |
| 15: reconnect | Disconnect cancels match; app background closes transport | Ticket renewal, ownership transfer, grace/forfeit policy, full recovery snapshot and receipts |
| 16–17: security/operations | Packet/rate/sequence/action validation and server authority are useful foundations | Service authentication and transport protection, abuse testing, Linux server build validation, supervision, metrics, backups/restore, load tests and update/drain strategy |

### Server lifecycle issues

- `NetworkManager.start_cli()` supports `--server --bind 0.0.0.0 --port 7777`.
  It automatically starts when both admitted clients are ready; the dedicated
  server does not occupy a fighter slot.
- The CLI process exits after **60 seconds with no members or pending handshakes**.
  A permanent public endpoint needs a deliberate lifecycle/supervisor policy;
  an on-demand allocated process needs explicit allocation and shutdown ownership.
- A completed match remains in `finished` until clients leave/flow is reset.
  This is not a multi-room fleet or automatic rematch service.
- There is no implemented admission ticket check, account verification, or
  configured encrypted game transport in this network path. Securing backend HTTPS
  alone would not add those protections to ENet.

## Input latency evidence

New reproducible probe: `tests/internet_input_latency_probe.gd`.

This runs the **actual NetworkInputDriver**, with a deterministic model of symmetric
link delay, 60 Hz input calls and 20 Hz snapshot acknowledgments. It is **not an
ENet/WAN benchmark**. No loss/jitter, server processing cost or phone frame cost is
included. RTT is rounded up to whole one-way simulation ticks.

Scenario: send attack press at tick 0; enqueue attack release then guard press at
tick 1. The driver sends one queued edge per newly acknowledged frame. Until the
previous frame is acknowledged, even new movement returns the old pending frame.

| Modeled RTT | Guard waits in client queue | Guard reaches modeled server after request |
| --- | --- | --- |
| 33.3 ms | 100.0 ms | 116.7 ms |
| 66.7 ms | 166.7 ms | 200.0 ms |
| 100.0 ms | 183.3 ms | 233.3 ms |
| 166.7 ms | 366.7 ms | 450.0 ms |
| 200.0 ms | 383.3 ms | 483.3 ms |

These are scenario-specific model results, not measured player ping or general
input-latency guarantees. They demonstrate head-of-line input blocking before any
gameplay action lock. The 180 ms perfect-deflect window still starts according to
server rules; this probe does not prove a particular deflect succeeds or fails.
However, delayed defensive requests and delayed presentation are material risks
for timing-sensitive combat. Simply deploying the current process will not fix
them. Do not widen counter windows silently or call LAN responsiveness WAN proof.

Reproduce:

```powershell
godot --headless --path . --script res://tests/internet_input_latency_probe.gd
```

Captured output: [internet-input-latency.txt](logs/internet-input-latency.txt).

## Recommended implementation order

1. **Task 5 sections 7/9 — responsiveness and evidence.** Replace stop-and-wait
   movement with current sequenced held-state delivery; carry bounded redundant,
   individually acknowledged action edges so loss/reordering cannot duplicate or
   erase actions. Add RTT/input-age diagnostics and a repeatable latency/loss/jitter
   harness. Then implement local movement prediction/reconciliation and define the
   server-approved timing policy. Version the changed contract for both peers.
2. **Sections 12/17 — hosted private-duel engineering test.** Produce and test a
   matching headless Linux build, provision a reachable UDP endpoint, configure
   supervision/logs and deliberate idle/match cleanup. Connect two clients over
   separate networks (for example Wi-Fi and mobile data). A manually entered server
   IP is sufficient for this controlled test; accounts/ranking are not required
   merely to prove routed transport. This step alone does **not** pass Gate E.
3. **Sections 10/12/13/15 — Gate E private internet service.** Add local development
   Nakama/PostgreSQL, account/session handling, room membership/codes, allocation,
   authenticated tickets, transport protection and reconnect. Keep private rooms
   rewardless with temporary stock. Validate tickets, disconnects and recovery on
   actual Android clients across separate networks.
4. **Section 1, then 12/14 — Classic.** Decide its item/reward/eligibility policy,
   then implement the queue and persistence that policy needs. Do not inherit
   Ranked rules implicitly.
5. **Sections 1/11/14/16 — Ranked.** Resolve trusted offline/online progression,
   rating/draw/forfeit rules and stock policy first. Preserve exact-level matching
   and exactly five skill points per verified win. Add transactional/idempotent
   settlement and exploit tests before enabling rewards.
6. **Sections 17/19 — release evidence.** Capacity/load tests, monitoring, backups
   and restore, draining/update/rollback, device identifiers and sustained Android
   measurements. Continue offline regression/airplane-mode testing throughout.

No provider, hosting budget, region or operating capacity has been selected. The
report therefore makes no hosting-cost or matches-per-server claim. No gameplay,
save, menu or APK changes were made for this internet assessment.

## Official transport reference

Godot documents ENet/high-level multiplayer over UDP and the need to make the
server's UDP port reachable for internet clients. A directly reachable dedicated
server avoids requiring each player to host an inbound server. Relay/NAT traversal
is not a prerequisite for that topology, though blocked UDP paths would need a
separately designed fallback. See [Godot high-level multiplayer — hosting
considerations](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html#hosting-considerations)
and [ENetMultiplayerPeer](https://docs.godotengine.org/en/stable/classes/class_enetmultiplayerpeer.html).
