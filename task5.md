# Task 5 - Online and multiplayer integration

**Goal:** Integrate authoritative two-player combat, first over LAN and then over the internet, with accounts, private practice rooms, Classic matchmaking, Ranked matchmaking, persistent inventory, and reliable results.

**Status as of 2026-11-13.** Private LAN practice launches through the menu for host/guest and dedicated-server topologies. Server input, fighter snapshots, deathblows, confirmed impact effects and results are integrated. Bounded client movement interpolation is integrated. Remaining work includes input prediction/responsiveness, complete presentation/state recovery, mobile refinement, phone acceptance, backend and public online modes. Checkmarks describe the scope validated by each batch.

**Sources:** [NETWORKING.md](docs/NETWORKING.md), [CREATION.md](docs/CREATION.md), [CORE.md](docs/CORE.md), [progression.md](progression.md), and the current scripts. The documented backend direction is Nakama + PostgreSQL with Godot dedicated combat servers. Confirm supported versions during implementation; this plan does not pin versions.

## Internet integration scan — 2026-11-23

**Latest implementation:** [online batch 4](docs/multiplayer_compatibility/ONLINE_BATCH_4.md)
adds required certificate-verified DTLS for online gameplay, immutable protected
server endpoints and public certificate delivery through authenticated backend
responses. Local real-backend/dedicated-server/client tests exercise encrypted
combat; adversarial UDP tests reject wrong/expired identities and plaintext.
Source contract is `mortal-blade-online-dtls-13`. APK rebuilt as **1.7.0 / code 9**;
no public hosting. [Actual-phone test guide](docs/ONLINE_PHONE_TESTING.md).
Authenticated reconnect, cross-network Android validation and Gates D–H remain
unfinished. Earlier batch entries below record their historical boundaries.

**Latest UI implementation:** [online batch 3](docs/multiplayer_compatibility/ONLINE_BATCH_3.md)
exposes Multiplayer > Private Online as a configurable preview. Real graphical
clients pass account creation, invitation create/join, allocation/ticket admission,
loadout/Ready, match entry/return, leave/logout and late-response cancellation.
Public connection settings persist; passwords/tokens do not. Existing LAN/menu and
offline features regressions pass. Source contract remains admission-11; no APK
rebuild, public hosting, protected game channel or Android WAN certification yet.

**Latest implementation:** [online batch 2](docs/multiplayer_compatibility/ONLINE_BATCH_2.md)
adds private invitation-room APIs, per-account locks, atomic process allocation,
leases/drain/recycling, signed expiring tickets and connection challenge proof.
Real local Nakama/PostgreSQL + dedicated Godot + two ENet clients pass account-bound
slot admission, gameplay startup/inputs and disconnect cleanup; unauthorized clients
and replay/forgery/race cases are rejected. Source contract is now
`mortal-blade-online-admission-11`. No APK rebuild, public endpoint, protected game
channel, online-room menu or Android WAN certification yet. Gates D–H remain
incomplete; this is not full Task 5 completion.

**Implementation follow-up:** [Online batch 1](docs/multiplayer_compatibility/ONLINE_BATCH_1.md)
now adds streaming movement with redundant acknowledged event IDs, independent
snapshot event ACKs, a persistent dedicated-server option, local Nakama/PostgreSQL
configuration and an in-memory account/session adapter tested against real local
services. Source contract is `mortal-blade-online-stream-10`; the APK is unchanged.
Authentication/profile/refresh/logout interoperability passes locally. Hosted
rooms, allocation/tickets, reconnection, Classic/Ranked and internet/phone
acceptance remain incomplete. The scan below records the preceding baseline.

The owner confirmed there is no online server yet. The current code provides an
authoritative private duel and direct IPv4 ENet connection, including public IPv4
addresses, but no deployed internet service. Sections **7/9** (responsiveness and
diagnostics), **10–17** (backend, trust, online rooms, allocation, settlement,
reconnect, security and deployment), and **19 Gates D–H** remain the online path.
The old checklist and later batch logs must be read together; LAN implementation
and loopback evidence do not certify internet or physical-phone acceptance.

See the [internet compatibility assessment](docs/multiplayer_compatibility/INTERNET_REPORT.md)
for code findings, a reproducible input-delay model, and staged implementation
order. Next: address acknowledgment-blocked movement/action delivery and measure
adverse-network behavior, then validate a hosted private duel across separate
networks. Full Gate E additionally requires authentication, allocation, admission
tickets and reconnect. No backend deployment, public mode enablement or APK change
was made by this scan.

## 0. Current foundation and implementation boundaries

Existing pieces to reuse:

- `scripts/fighter.gd`: sequenced `submit_command()` input boundary and local combat execution. It is not authenticated network authority.
- `scripts/combat_rules.gd` and `scripts/combat_geometry.gd`: shared rules and hit geometry.
- `scripts/combat_journal.gd`: bounded local input/state/RNG event journal; not a complete replay, rollback system, or durable match log.
- `scripts/game_session.gd`: local PvP mode policies, item acknowledgments, attempt snapshots, and offline checkpoints. Its singleton currently represents one local session, not separate inventories for two network players.
- `scripts/player_progress.gd`: local progression and inventory persistence; client files are not trustworthy ranked account data.
- Existing multiplayer menu entries, normalized PvP stats, and locally tested PvP deathblow behavior.
- Task 3 animation libraries, pose blending, and trails can present replicated actions; they must not become network authority. Task 4 moves must use the same protocol and rules version when integrated.

Initial planning found no network transport. Batch 1 adds `scripts/network_manager.gd` and `scripts/lan_lobby.gd`. CombatAuthority and per-player simulation/state extraction remain to be implemented.

Batch 2 introduces `CombatantState` and injects separate private-practice item/art
state into Fighter. This completes the loadout/temporary-stock isolation seam,
not the broader authority, input protocol or replicated match work below.

- [x] Audit current rules and produce a versioned baseline before changing architecture.
- [ ] Resolve stale networking-document values against current code and subsequent user decisions. Do not restore old light-attack timings, block posture intake, or automatic heart loss from outdated tables.
- [ ] Preserve current PvP posture break/stagger/deathblow windows: a PvP deathblow causes damage; only normal HP depletion removes a heart. Single-player execution rules remain separate.
- [ ] Keep offline campaign, practice, saves, settings, and animation work functioning without a login or connection.

## 1. Freeze mode policies and unresolved decisions

| Mode | Authority | Rewards / rank | Item policy |
| --- | --- | --- | --- |
| Offline campaign | Local simulation | Existing offline progression | Existing persistent consumption |
| Practice/private LAN | Phone host or laptop server | No progression rewards or rank changes | Equal temporary allowances; no owned-stock changes |
| Practice/private internet | Dedicated server | No progression rewards or rank changes | Equal temporary allowances; no owned-stock changes |
| Classic public PvP | Dedicated server | Unranked; progression rewards undecided | Must be decided before public enablement |
| Ranked public PvP | Trusted dedicated server | Exactly 5 skill points per verified win; other rewards/rating formula require definition | Server-owned stock, equal per-match use caps, confirmed consumption |
| Reflection / Trials | Offline-capable practice | No economic rewards or rank changes | Free temporary allowances |

- [ ] Define whether Practice PvP includes invitation rooms only or also a public practice queue; map all UI aliases to explicit server mode IDs.
- [ ] Decide Classic rewards, item consumption/allowances, eligibility, and any level filters. Do not infer them from Ranked or private-room rules.
- [ ] Define rating/rank tiers, placements, draws, ties, forfeits, and disconnect outcomes separately from player level.
- [ ] Preserve **exact player-level matching for Ranked**. Never widen to adjacent levels automatically; any rating search expansion must remain within that same level.
- [ ] Define ranked stat normalization, allowed loadouts, item caps, and unlock requirements using current local policies as the starting point.
- [ ] Decide how trusted online account level and inventory relate to offline progress. This is a prerequisite for ranked eligibility and shared stock, not a cosmetic cloud-save feature.
- [ ] Choose initial regions, supported platforms/builds, connection quality targets, reconnect grace periods, and retention policies.
- [x] Record unresolved decisions explicitly and block only the affected public feature, allowing LAN work to proceed.

**My additions / changes:**

- 
- 

## 2. Separate simulation, presentation, and per-player match state

- [ ] Create one shared `CombatAuthority` used by offline/local testing, phone-hosted LAN, laptop LAN, and trusted dedicated servers.
- [ ] Extract authoritative movement, attack progression, collision validation, HP/posture/hearts, Focus, buffs, items, and victory resolution from client-only scene/UI dependencies.
- [ ] Give each combatant separate input, loadout, inventory/allowance, activation-sequence, and acknowledgment state. Remove two-player dependence on one local `GameSession` loadout or inventory singleton.
- [ ] Introduce explicit server match configuration: match ID, mode, arena, rules/content version, participants, normalized stats, allowed items/arts, and policy IDs.
- [ ] Separate human-controlled remote fighters from AI enemies; prevent AI from running on a network participant.
- [ ] Ensure exactly one simulation advances each fighter. Client presentation must not execute duplicate damage, healing, AI, or heart resets.
- [ ] Run the server without menu, camera, touch controls, music, particles, or skeletal rendering; retain required collision geometry.
- [ ] Preserve physics ordering and select the authoritative tick rate deliberately. The docs suggest 30 ticks/s and 15-20 snapshots/s as test baselines, not measured guarantees. Evaluate the 180 ms deflect window before changing the current physics rate.
- [ ] Keep RNG server-owned and record seeds/rolls needed for diagnosis. Do not assume Godot physics is deterministic across devices.
- [ ] Run existing offline combat, item, progression, animation, and all-stage regressions after the extraction.

**Exit check:** Two independently configured fighters can be simulated headlessly through the same rules as offline combat, without accessing a user's local economic save.

## 3. Define the network protocol

- [ ] Add NetworkManager, a common peer/session adapter, a protocol version, and explicit connection/match state machines.
- [ ] Define handshake, lobby, ready, start, input, input acknowledgment, snapshot, combat event, item receipt, reconnect, and result messages.
- [ ] Include match ID, connection/session epoch, entity ID, sequence, and server tick as appropriate; reject stale messages from previous matches or connections.
- [ ] Define movement axes and held-button state plus discrete edges for attack down/up, guard down/up, dash direction, jump, art slot, item use, deathblow activation, and surrender. Keep camera/lock-on presentation local unless it affects validated aim.
- [ ] Recover from lost release messages so attack charging or guard cannot remain stuck. Use acknowledged/retransmitted edges or redundant sequenced input frames with an input timeout.
- [ ] Map peer identity to one combatant; never trust a payload's claimed owner or fighter ID.
- [ ] Bound packet size, batch size, numeric ranges, action frequency, sequence jumps, timestamp skew, and accepted history windows. Reject NaN/Infinity and malformed payloads.
- [ ] Specify unreliable replaceable snapshots/movement and reliable critical control/events on appropriate separate channels. Do not send per-frame movement through an unbounded reliable queue.
- [ ] Make reliable application events idempotent; reliable transport alone does not prevent duplicates across retries/reconnects.
- [ ] Define full snapshots first; add delta compression only with acknowledged baselines and recovery when a baseline is missing.
- [ ] Include all state needed for recovery: positions, velocities, grounded/jump state, attack ID/serial/phase, cooldowns, guard/deflect state, stagger/deathblow state, HP/posture/hearts, Focus, casts, buffs, loadouts, and confirmed item use.
- [ ] Reject incompatible builds/rules/content before match start with an understandable client error.

## 4. Implement Option B: laptop dedicated LAN server first

- [ ] Add a real startup branch for `-- --server` with configurable bind address, UDP port (initially 7777), arena, and diagnostics.
- [x] Create the ENet server and handle actual connection/RPC delivery; `--headless` alone is not server implementation.
- [x] Implement direct IPv4 Join, connection timeout, cancellation, retry, full-room rejection, and explicit failure messages.
- [ ] Map two client peers to two fighter slots; the dedicated server itself must not occupy a combatant slot.
- [ ] Synchronize scene/content readiness, spawn positions, loadouts, countdown, and first full snapshot before accepting gameplay input.
- [ ] Reject extra players and define whether mid-match new joins are disallowed; authenticated reconnect is a separate flow.
- [ ] Implement disconnect cleanup, empty-room shutdown, and a reliable return to the menu.
- [ ] Verify Android export INTERNET permission and document the narrow Private-profile firewall rule needed for LAN testing.
- [ ] Test with two desktop clients, then two actual phones on the same Wi-Fi using the laptop's LAN IP.

**Exit check:** Two clients control only their own fighters and see the same authoritative movement; join, rejection, timeout, and disconnect paths work.

## 5. Implement Option A: phone-hosted LAN

- [x] Add Host/Join UI and show the host's usable LAN address and configured port.
- [ ] Run the same authority on the host phone while also presenting its local fighter.
- [ ] Route host inputs through the same validation and tick scheduling as guest inputs; avoid a separate instant host combat path.
- [ ] Support two phones on Wi-Fi without a laptop or public internet.
- [ ] Handle host pause/backgrounding, host exit, Wi-Fi loss, and guest disconnect explicitly. Do not claim host migration unless implemented and tested.
- [ ] Restrict phone-hosted matches to untrusted private/practice policies; do not submit ranked rewards from them.
- [ ] Repeat tests with each phone hosting and compare against Option B on the same devices and arena.

**Exit check:** The documented two-phone Host/Join lab demonstration works. Manual IP entry is sufficient initially; friendly room codes require separate lobby/discovery work.

## 6. Replicate authoritative combat and match flow

- [ ] Validate attack starts, holds/releases, movement, dash, jump, deflect timing, geometry, facing, cooldowns, Focus, arts, and item casts on the authority.
- [ ] Replicate confirmed attack phases, multi-hit sequence events, cancellation, blocked/deflected hits, counters, damage, buffs, stagger, and recovery.
- [ ] Resolve simultaneous hits and final blows using explicit server tick ordering and a documented draw/tie rule.
- [ ] Replicate posture-break windows and explicit deathblow requests, validating range, state, expiry, and the authoritative PvP policy.
- [ ] Synchronize paired execution start tick, attacker/victim IDs, staging poses, impact event, completion, and reset. Clients must not apply execution damage themselves.
- [ ] Make heart loss, respawn, round/match completion, and result display server-confirmed and idempotent.
- [ ] Handle pause as a local overlay during online play; it must not pause the server or the opponent. Define background/input timeout behavior.
- [ ] Disable campaign wave progression, AI rewards, local victory writes, and offline checkpoints for network matches unless explicitly supported.
- [ ] Preserve equal private temporary item allowances and prove that private matches never touch owned stock or progression.

**Exit check:** Both clients agree with the authority on all combat outcomes, including counters, posture breaks, item interruptions, and final results.

## 7. Add interpolation, prediction, and timing fairness

- [ ] Measure RTT, clock offset, jitter, packet loss, input age, and snapshot age before tuning latency handling.
- [x] Interpolate remote movement with a bounded buffer; handle missing snapshots and cap extrapolation. Batch 11 uses a fixed 100 ms delay and no extrapolation; adaptive tuning remains pending.
- [ ] Predict local movement and permitted presentation; reconcile using the last acknowledged input and replay remaining inputs.
- [ ] Correct physics state authoritatively while smoothing only visual error. Clear prediction history on respawn, teleport, new match, and reconnect.
- [ ] Separate speculative visuals from confirmed HP, deathblows, item effects/consumption, and results; remove rejected speculative effects cleanly.
- [ ] Define a bounded server-approved deflect/hit timing policy. Clamp backdated client timestamps; never accept a client claim that a perfect deflect happened.
- [ ] Decide which geometry and actions are eligible for history rewind. Validate attacks and defenses against a consistent time model rather than independently favoring both players.
- [ ] Start with input reconciliation and bounded history; implement full combat rollback only if measurements justify its complexity and state can be reproduced reliably.
- [ ] Test high-ping versus low-ping fairness, late inputs, reordered packets, fast charging/releasing, repeated deflect taps, and host-versus-guest timing.
- [ ] Define latency limits and graceful poor-connection behavior without silently widening competitive counter windows.

## 8. Integrate animation and audiovisual presentation

- [ ] Replicate semantic actions, animation start ticks, phase, playback rate, facing, and event IDs; do not stream every bone transform.
- [ ] Use Task 3 libraries and pose/cloth systems locally, deriving phase from authoritative action time while keeping local secondary motion cosmetic.
- [ ] Preserve combo pose continuity across snapshots and server corrections; avoid restarting an attack clip with every update.
- [ ] Deduplicate sound, sparks, blood, kanji, weapon flashes, notifications, and trails by confirmed event/attack ID.
- [ ] Remove stale trails and blend history after corrections, reconnect, heart reset, and paired deathblows.
- [ ] Ensure visual smoothing cannot delay or alter authoritative hit/counter timing.
- [ ] Verify free camera, lock-on, controls, button mappings, safe areas, and feedback remain local to the correct player.
- [ ] Keep diagnostics in a development overlay rather than adding technical text to normal game screens.

## 9. Build diagnostics and pass the LAN gate

- [ ] Add a development overlay/log for peer/fighter mapping, match ID, tick, RTT, jitter, packet loss, bandwidth, snapshot gaps, corrections, and rejected inputs.
- [ ] Add repeatable scenarios with injected latency, jitter, loss, duplicates, reordering, throttling, and temporary outages.
- [ ] Compare offline, Option A with each phone hosting, and Option B using the same arena, input sequence, and graphics settings.
- [ ] Measure FPS, 1% lows, server tick cost, input-to-feedback latency, bandwidth, battery drain, and sustained heat.
- [ ] Exercise disconnect during charge, guard, hit, deathblow, item activation, and result acknowledgment.
- [ ] Verify switching back to offline mode leaves no network peer, stuck input, foreign match state, or inventory changes.
- [ ] Record device/build IDs, conditions, logs, and outcomes. Emulator or two-window desktop tests do not replace the two-phone test.

## 10. Set up the backend and account lifecycle

- [ ] Add local Docker service definitions for Nakama and PostgreSQL, with development-only configuration, migrations, health checks, and seeded test accounts.
- [ ] Define service interfaces and account, inventory, progression, match, receipt, rating, and moderation data models.
- [ ] Implement authentication, token refresh, logout, session expiry, and account recovery/linking. Do not make a device ID sufficient proof of a valuable account's ownership.
- [ ] Store client session credentials using platform-appropriate secure storage; never ship administrative or server-signing secrets in the APK.
- [ ] Implement profile fetch, loadout validation, and authoritative level/stock display with explicit loading/offline/error states.
- [ ] Enforce server-side permissions for account data and mutations; clients cannot directly write rating, rewards, stock, or trusted progression.
- [ ] Add rate limits and audit logs for authentication and economic actions; exclude credentials from logs.
- [ ] Provide account deletion/data handling and retention behavior appropriate to the released service.

## 11. Resolve offline progress and online economy trust

The docs request shared offline/ranked inventory, but an editable offline save cannot prove legitimate progress or item ownership. A checksum, client signature, or uploaded combat journal alone does not solve this trust boundary.

- [ ] Choose and document a trust model before exposing ranked inventory or exact-level eligibility: separately trusted online balances, bounded preallocated offline stock, server-validated progression claims, or another reviewed design.
- [ ] Preserve airplane-mode play. Do not silently discard offline progress or force login to existing campaign content.
- [ ] Define guest-to-account migration, account switching, save conflicts, reinstall, multi-device use, and rollback/corruption recovery.
- [ ] If allocating stock for offline use, reserve it server-side so it cannot also be spent online or on another device; define loss/recovery and reconciliation rules.
- [ ] Decide whether and how offline-earned XP/levels, skills, credits, unlocks, and items affect trusted online eligibility. Quarantine unverifiable economic claims rather than automatically minting ranked assets.
- [ ] Add versioned migration and user-visible conflict/error states; test retries without duplicate credits/items/unlocks.
- [ ] Verify private rooms, Reflection, and Trials cannot be used to transfer temporary allowances into owned inventory.

## 12. Add internet lobbies and matchmaking

- [ ] Implement public endpoint configuration, region selection, reachability checks, and appropriate client transport protection. Do not assume ENet UDP is encrypted or authenticated merely because backend HTTPS is secure.
- [ ] Host internet matches on reachable dedicated servers. Avoid requiring ordinary players to port-forward their phones.
- [ ] Implement private-room creation, invitations/codes, expiry, membership, readiness, cancellation, and match start.
- [ ] Implement Classic matchmaking under the policy chosen in step 1, without changing Ranked records.
- [ ] Implement Ranked tickets using backend-verified exact player level, region/latency eligibility, supported rules version, and rating criteria within the level bucket.
- [ ] Handle empty queues honestly: show waiting/cancel choices, never silently widen levels or substitute a bot as a ranked opponent.
- [ ] Prevent duplicate queue tickets, simultaneous matches for one account, joining the same match twice, and cancel/allocation races.
- [ ] Snapshot eligibility and loadouts at match commitment; revalidate level/version changes before admission.

## 13. Implement trusted match allocation and join tickets

- [ ] Build the explicit allocator between Nakama matchmaking and Godot server processes/slots; matchmaking does not automatically launch or authenticate a Godot match.
- [ ] Register server health, region, capacity, build/rules version, and endpoint availability.
- [ ] Allocate a match record and server slot atomically; handle allocation failure, timeout, retries, and released capacity.
- [ ] Issue short-lived tickets bound to account, match, slot, server, rules version, expiry, and a single-use nonce.
- [ ] Verify ticket signature/claims on the trusted server and bind the admitted transport peer to the authorized account/fighter.
- [ ] Reject replayed, expired, forged, wrong-match, and duplicate-slot tickets. Reconnect uses an explicit renewed ticket and connection epoch.
- [ ] Authenticate server-to-backend requests with server-held credentials; rotate secrets and restrict their scope.
- [ ] Reject result/economy submissions from unregistered servers and phone-hosted private games.

## 14. Integrate durable item use, rewards, and rank updates

- [ ] Load trusted owned stock, normalized stats, equipped arts/items, and per-match caps before the server marks players ready.
- [ ] Use a match-scoped reservation/ledger or another transactional design for confirmed item activation; do not perform unbounded database work in the simulation tick.
- [ ] Define exactly when the effect and durable consumption commit. If persistence fails, do not grant free confirmed usage or leave a deduction with no defined recovery path.
- [ ] Keep an idempotency key per match/player/activation and distinguish interrupted casts, rejected requests, confirmed effects, and retransmitted acknowledgments.
- [ ] Enforce `min(owned, remaining match cap)` for Ranked and prohibit simultaneous matches from double-spending the same stock.
- [ ] Restore authoritative activation receipts on reconnect; never refill stock or caps after a heart loss, restart, or reconnect.
- [ ] Persist one final match result with participant IDs, mode, server identity, rules version, outcome, and evidence references.
- [ ] Apply eligible rewards and rating changes transactionally/idempotently; award exactly 5 skill points for a verified ranked win and no private/practice rewards.
- [ ] Retry failed result writes safely and show pending settlement rather than declaring rewards saved before backend acknowledgment.
- [ ] Handle duplicate/late results, server crashes, disputes, draws, abandonment, and inconsistent result claims without double rewards.

## 15. Reconnection, abandonment, and match recovery

- [ ] Define connected, reconnecting, grace period, forfeited, canceled, finished, and settlement-pending states with clear transitions.
- [ ] Authenticate reconnects and transfer ownership to the new peer only after revoking the old connection; reject old-epoch inputs.
- [ ] Send a full authoritative snapshot and receipts, including casts, buffs, cooldowns, attack phases, hearts, allowances, and pending paired execution state.
- [ ] Clear stale held inputs on disconnect and define the fighter's simulation behavior during grace; avoid indefinite invulnerability or paused opponents.
- [ ] Specify fair outcomes for simultaneous disconnect, server failure, repeated reconnect abuse, deliberate app close, and network changes.
- [ ] Distinguish process-crash recovery from peer reconnect. Only resume a crashed match if enough durable authority state exists; otherwise apply the documented cancellation/refund/settlement policy.
- [ ] Test Android background/resume, screen lock, Wi-Fi/mobile-data changes, force-close, and ticket expiry.

## 16. Security and exploit testing

- [ ] Fuzz malformed RPCs, oversized packets, unauthorized fighter IDs, excessive inputs, future/backdated ticks, and replayed commands.
- [ ] Test forged movement, impossible jump/dash rates, altered cooldowns, fake deflect claims, range/hitbox abuse, and client-side stat edits.
- [ ] Test inventory duplication, concurrent sessions, repeated activation/result requests, corrupted offline imports, and interrupted writes.
- [ ] Bound history, packet queues, rooms, logs, and match lifetime to prevent resource exhaustion.
- [ ] Add queue/session abuse controls, AFK handling, and evidence-based moderation/reporting. Do not impose economic penalties from an unverified client accusation.
- [ ] Verify backend access controls, transport protection, ticket expiry, secret rotation, and separation of development/staging/production credentials.

## 17. Deployment and service operation

- [ ] Produce compatible Android client and headless Linux server builds with explicit protocol/rules/content versions.
- [ ] Deploy separate development, staging, and production environments; keep development LAN ports and admin/database endpoints private.
- [ ] Configure secure backend endpoints, restricted game-server UDP access, service supervision, health checks, and restart policy.
- [ ] Add metrics/alerts for tick overruns, latency, active matches, allocation failures, crash rate, database errors, and unsettled rewards.
- [ ] Implement database backups, retention, and a tested restore procedure; backups alone are not proof of recoverability.
- [ ] Load-test matches per process/host and backend operations; choose capacity and scaling from measured results.
- [ ] Implement draining servers for updates, build compatibility gates, schema migrations, maintenance messaging, and rollback procedures.
- [ ] Document service ownership, estimated operating cost, incident response, and recovery steps before public launch.

## 18. Optional server-validated events

This is separate from the required 1v1 release and must not delay working private/Classic/Ranked integration unless explicitly prioritized.

- [ ] Define Seasonal Hunt schedule, eligibility, rewards, and item policy before implementing economic event claims.
- [ ] Use server time and validated event IDs for online reward eligibility; do not trust the phone clock.
- [ ] Keep earned boss rematches permanently unlocked and rewardless after the event ends.
- [ ] Preserve offline campaign and already-unlocked practice modes during backend outages.

## 19. Final acceptance and release gates

- [ ] **Gate A - Shared authority:** headless two-fighter simulation and offline regression suite pass.
- [ ] **Gate B - LAN movement:** Option B and Option A pass real two-phone connection/ownership/disconnect tests.
- [ ] **Gate C - LAN combat:** counters, items, posture/deathblows, match outcomes, and temporary allowances agree on both clients and the authority.
- [ ] **Gate D - Network feel:** documented latency/loss scenarios pass; no invisible hits, stuck held inputs, duplicate effects, or repeated clip resets.
- [ ] **Gate E - Backend/private internet:** authentication, allocation, tickets, private-room join, and reconnect pass across separate networks.
- [ ] **Gate F - Classic:** its explicitly chosen economy/matchmaking policy passes; rank remains unaffected.
- [ ] **Gate G - Ranked:** exact-level matching, trusted stock, idempotent settlement, 5-point wins, rating rules, and exploit tests pass.
- [ ] **Gate H - Operations:** capacity, backups/restores, server drain/update, crash recovery, monitoring, and incident procedures are demonstrated.
- [ ] **Gate I - Offline safety:** airplane-mode campaign, progression, Reflection/Trials, local settings, and existing APK behavior still pass.
- [ ] Publish a test report with actual devices, server hardware, builds, network conditions, results, and known limitations. Do not label a desktop-only or emulator-only test as phone validation.

**Definition of done:** Supported online modes work end to end on actual Android devices over separate networks, with trusted combat/economic outcomes, tested failure recovery, clear UI, measured playability, and preserved offline functionality. Optional events and unresolved mode policies are not silently treated as complete.

## Suggested working files and ownership boundaries

These are proposed additions, not existing implementations. Adapt directories to the current project instead of moving unrelated files solely to match old diagrams.

| Area | Proposed files / responsibility |
| --- | --- |
| Connection lifecycle | `scripts/network/network_manager.gd`, `phone_host_lan.gd`, `dedicated_server_lan.gd` |
| Protocol and synchronization | `protocol.gd`, `input_buffer.gd`, `snapshot_interpolator.gd`, `prediction_reconciler.gd` |
| Shared authority | `scripts/combat_authority.gd`, per-combatant state and server match configuration |
| Presentation adapter | Network action/event adapter feeding existing Fighter visuals, animation libraries, HUD, and effects |
| Diagnostics | `scripts/network/network_diagnostics.gd`, reproducible network test scenarios |
| Backend client | Authentication/session, profile, lobby/matchmaking, allocation ticket, and receipt adapters |
| Trusted services | Backend server modules, allocation service, migrations, economy/result ledger, local Docker configuration |
| Validation and operations | `tests/network/`, headless server tools, deployment configuration, runbooks, device reports |

## My additions / changes

- Priority/order changes:
- Classic rules:
- Account and offline-progress policy:
- Ranked/rating rules:
- Hosting/region/budget preferences:
- Other additions:

## Implementation log

- Planning: Reviewed local networking/creation/core docs, progression status, sequenced fighter inputs, combat journal, and session inventory/snapshot code. Created this ordered checklist. No runtime, server, account, or deployment changes made.


## Implementation log

### Batch 1 - ENet transport and private LAN lobby (2026-11-10)

- Added Network autoload, explicit idle/connecting/lobby lifecycle, reliable handshake/readiness/roster messages, fresh room epochs, protocol/code-contract and runtime rules fingerprint checks. No raw source-file reads are required in Android binary-script exports.
- Added real UDP ENet hosting/direct IPv4 join, port validation, bounded connect/handshake deadlines, incompatible/full-room rejection and peer cleanup. Server derives identity/slots from transport; a client cannot request another player's slot/readiness. All lobby traffic is server-routed; unchanged readiness requests do not spam snapshots.
- Added `-- --server --bind ADDRESS --port PORT` startup that skips the main menu. Dedicated mode reserves both slots for clients. Host-plus-guest mode reserves slot 0 for the local host. Empty CLI lobbies exit after 60 seconds.
- Multiplayer > Practice PvP now opens the LAN lobby. Host addresses/port, membership and readiness are visible, with Leave/Cancel and Back. Classic/Ranked remain unavailable. The UI explicitly states combat is not yet available; Ready does not launch a simulated offline match.
- Backgrounding closes the connection; host disappearance returns clients to idle with an explanation. Leaving/removing the lobby clears transport; lobby code does not mutate the session's economic state.
- Enabled Android INTERNET and ACCESS_NETWORK_STATE in export settings. No new APK, firewall mutation, internet service, account or database deployment was performed.
- Recorded [combat baseline](docs/network_rules_baseline_1.6.0.md), unresolved public-mode policies and [LAN setup/protocol instructions](docs/LAN_SETUP.md).

Validation:

- Real separate-process ENet loopback tests passed for host-plus-guest and dedicated-server-plus-two-clients. Verified two distinct slots, synchronized readiness, mismatch/full-room rejection, unreachable-host timeout, guest departure, actual CLI startup and abrupt host termination cleanup.
- Unit checks passed for address/port validation, timeout cleanup, cancel/rehost with new epochs and unchanged profile data.
- Menu test covers hosting, leaving, back navigation, removal cleanup, Classic unavailability and unchanged profile. Rendered desktop lobby reviewed; scrolling keeps controls within the existing menu space and active connection details replace the host/join fields.
- Fixed two discovered lifecycle bugs: detached UI listening to network updates and attempts to publish to already-disconnecting ENet peers. Disabled peer relay because clients never address each other.
- Updated legacy menu test expectations for the LAN page, existing music/SFX sliders and existing modifier selector and expanded offline menu; those older assertions did not describe the current menu.
- Main-menu/offline-duel navigation, campaign, save/progression and PvP/single-player deathblow regressions passed.
- Desktop logs: `builds/validation/task5/`. Tests inspect script/error output as well as exit codes. Physical Android/two-phone operation, Wi-Fi changes, background lifecycle on devices and network latency fairness remain unverified.

Next: extract shared CombatAuthority and independent per-combatant allowances/loadouts, then replicate validated movement/combat and scene readiness. Keep client presentation from applying damage or saving rewards. Input/snapshot protocol, match IDs/ticks, reconnect and end-to-end lab match evidence remain unchecked above.

## Batch 2 - Independent combatant loadouts and item state (2026-11-10)

- [x] Record user-reported host/guest and dedicated ENet lobby connection plus Ready/Not Ready validation in docs/LAN_SETUP.md. Hardware and performance details were not supplied.
- [x] Add authority-owned CombatantState for each private-practice participant, with separate equipped arts/items, equal temporary stock, activation sequence, confirmation sequence and match/entity receipt namespace.
- [x] Route Fighter item and art execution through injected combatant state. Preserve the existing GameSession adapter for offline persistent inventory and unlock checks.
- [x] Skip local campaign upgrade reads for fighters with injected private state; private fighters retain normalized base stats.
- [x] Reject invalid loadout IDs/slot counts, foreign receipt namespaces, duplicate confirmations, unavailable stock and unequipped items/arts.
- [x] Verify two actual Fighter instances use independent casts and arts, interrupted casts preserve stock, and local profile/session data is unchanged.
- [x] Run special-skills, single-player/PvP deathblow and save/progression regressions. All passed without script errors.

Files: scripts/combatant_state.gd, scripts/fighter.gd, tests/combatant_state_smoke.gd.
Validation logs: builds/validation/task5/combatant-state.log and state-*.log.

This is an injection seam for the upcoming authority, not a connected playable match.
The lobby still has no start/snapshot/combat flow. No APK rebuild in this batch.
Next: shared simulation ownership, independent input queues and bounded server input
validation, then scene readiness and authoritative movement snapshots. Full headless
render-free combat extraction and offline-authority migration remain outstanding.

## Batch 3 - Simulation ownership and bounded input seam (2026-11-10)

- [x] Add CombatAuthority with server-configured match/epoch and two peer-to-fighter registrations; reject duplicate fighters or shared participant state.
- [x] Extract Fighter.simulate_step so offline callbacks and authority use the same combat update. Registered fighters skip automatic advancement and run as humans, preventing duplicate stepping and enemy AI.
- [x] Add validated, bounded per-participant frame queues with monotonic sequence checks, finite movement, held attack/guard state and catalog/equipped action validation.
- [x] Apply both participants' inputs before simulation; acknowledge processed sequences and clear stuck movement/held buttons after a 30-tick timeout.
- [x] Verify real two-fighter movement, guard, dash, once-only command processing, invalid-owner/stale/NaN/sequence rejection, queue bounds and unchanged local save/session data.
- [x] Pass combatant-state, combat authority, general combat, skills and deathblow-mode regressions. Corrected the general combat test's obsolete GUARD selector to the existing DEFLECT label.

Contract: docs/authority_input_contract.md. Logs: builds/validation/task5/authority-*.log.

This batch is a tested local authority service, not yet connected to NetworkManager.
Offline scenes share the simulation function but do not yet instantiate CombatAuthority.
Rendering/audio dependencies, simultaneous-hit/draw policy, deathblow requests,
scene readiness, start flow, input RPCs, snapshots and client presentation remain.
No multiplayer match or APK update is claimed. Next: integrate a server match scene
and scene-readiness barrier, then route input through this seam and replicate state.

## Batch 4 - ENet match startup barrier (2026-11-10)

- [x] Add NetworkMatchFlow with server-generated match ID, arena, private mode, participant mapping, room epoch and compatibility fingerprint.
- [x] Require both participant scene-ready acknowledgments plus server simulation readiness before a server-owned 60-tick countdown and reliable start.
- [x] Reject stale/duplicate readiness transitions; implement loading deadlines and reliable cancellation back to lobby with readiness reset.
- [x] Prevent ready-state mutations during startup/running, reject late joins, and cancel active startup/matches when a participant leaves.
- [x] Exercise actual separate-process ENet in host/guest and dedicated/two-client configurations, including loading timeout and cancellation.

The scene loader is simulated in these tests. No playable scene, first snapshot,
input RPC or gameplay is attached yet; the normal menu still stops at the lobby.
The larger scene-readiness checklist item stays incomplete until those integrations
exist. Code contract bumped to 1.6.0-lan-startup-2; old APKs are incompatible with
current source peers. No APK was rebuilt. Next: actual server/client match scenes,
authority input delivery and replicated state before enabling menu match start.

Batch 4 regression validation: the complete existing ENet transport runner and
LAN menu smoke test also passed, including mismatch/full-room rejection,
unreachable-host timeout, dedicated CLI startup, host disconnect and navigation
cleanup. Startup tests were rerun after the countdown deadline fix and passed.

## Batch 5 - Connected practice world and movement snapshots (2026-11-11)

- [x] Add NetworkPracticeWorld: two normalized human fighters, isolated temporary loadouts, a collision floor, server-only CombatAuthority, and client snapshot-only replicas.
- [x] Connect optional match-flow world creation to real scene initialization and reliable first snapshot. Clients acknowledge loading only after receiving that snapshot.
- [x] Route bounded input byte packets on unreliable-ordered channel 1 using transport-derived identity, match/epoch validation, sequence checks and per-sender rate limits. Host inputs use the same authority route.
- [x] Publish actor movement, facing, HP/posture/hearts/Focus, basic action state, animation phase and processed input acknowledgments at 20 snapshots/second on channel 2.
- [x] Clear worlds and input state on match cancellation, leave and disconnect; replicas never advance Fighter simulation or write progression.

This remains an internal integration path, enabled by match_flow.begin(0, true).
Normal lobby Ready does not launch it yet. The world currently uses a neutral
collision floor, not the selected campaign arena. Full rendered arena/UI, touch
and keyboard adapters, interpolation/prediction, full recovery snapshots, paired
deathblows, results and deduplicated audiovisual events remain pending. Dedicated
fighters still construct visual/animation nodes; render-free extraction is pending.
Input senders currently retry one frame until acknowledged before advancing the
sequence; this favors bounded correctness and needs latency improvement later.
Source contract: 1.6.0-lan-world-3. No APK rebuild.

Batch 5 validation: real separate-process ENet startup plus connected-world
movement passed for host/guest and dedicated/two-client configurations. Both
fighters' movement and acknowledgments reached replicas, replica simulation ticks
stayed zero, and cancellation removed worlds without profile changes. Loading
barrier/timeout tests also passed. Hardware/graphical gameplay remains unverified.

Batch 5 regressions: existing ENet transport runner, LAN menu and combat-authority
smoke tests passed. Authority test cleanup now stops dash audio and allows its
queued resources to release before quitting; an initial concurrent run reported
exit-time audio/resource cleanup warnings, and the corrected rerun was clean.

## Batch 6 - Local network practice presentation and input (2026-11-11)

- [x] Add NetworkPracticeView with a player-relative camera, neutral training floor, lighting, authoritative health/posture bars and Leave control. Graphics are created only for a local participant with a graphical display.
- [x] Add visible joystick, circular Attack/Deflect/Jump/Dash controls, WASD, Space jump, Shift dash, LMB attack/hold, RMB deflect/hold, arts 1-3 and items E/Q.
- [x] Add bounded NetworkInputDriver preserving short press/release edges and discrete actions across acknowledgment/retry. Movement sends through NetworkManager; the view never invokes Fighter gameplay commands.
- [x] Clear held input on focus loss, handle viewport mouse releases over UI, and restore the previous menu/camera on view removal.
- [x] Pass the input-driver smoke test for quick taps, exact retries, actions, releases and queue limits.
- [x] Run real graphical host/guest ENet movement tests and inspect a captured frame. Fixed off-screen control anchoring discovered during visual review; repeated test and frame inspection passed.

Screenshot: user://network_practice_review.png. Runner:
python tools/test_lan_startup.py --graphical --godot <Godot_console.exe>.

The graphical runner supplies scripted movement and disables live controls; it
verifies rendering plus network movement, not physical touch or end-to-end button
interaction. Mobile safe-area/button-mapping integration, touch art/item controls,
selected arena scenery, interpolation, complete combat/paired executions/results
and event presentation remain. The normal lobby launch is still gated; this view
attaches to the internal begin(0, true) world. No APK rebuild in this batch.

## Batch 7 - End-to-end controls and confirmed results (2026-11-11)

- [x] Extend graphical ENet tests to inject actual screen-touch events into the live CombatButton controls with the production input adapter enabled. Verify held guard, release, focus-loss release, same-frame attack tap and jump reach the authority and replica. Client simulation ticks stay zero.
- [x] Resolve elimination on the server into a private match result; reliably send final fighter state before the result on channel 0.
- [x] Stop authority stepping and reject input in finished state. Display Victory/Defeat/Draw locally without rewards or profile writes.
- [x] Make result application idempotent and validate match/epoch/winner identity. Leaving/cancelling cleans finished worlds as well as running ones.
- [x] Test result delivery/final heart state, stopped simulation, rejected input and duplicate-result handling over ENet in both topologies.

Commands: tools/test_lan_startup.py --controls / --results --godot <exe>.
Results tests use server-side elimination fixtures, not a fully played duel.
Control tests inject desktop touch events and explicitly focus each test adapter;
physical phones and simultaneous OS window focus behavior are not validated.

Normal lobby launch remains gated by missing PvP deathblow sequencing, complete
state/effect presentation, selected arena and mobile integration. Draw means both
actors are already eliminated when the authority checks; ordering/history fairness
and competitive draw policy are still unresolved. No rank, rewards or persistent
inventory are awarded. Source compatibility: 1.6.0-lan-results-4; APK not rebuilt.

## Batch 8 - Server-owned PvP deathblows (2026-11-11)

- [x] Validate explicit deathblow input against attacker action state, target life/posture, active stagger window, 3-unit range, vertical separation and line of sight.
- [x] Use 3-second posture-break windows and 75% posture on expiry for private-network human fighters, preserving offline player behavior.
- [x] Lock and stage both fighters on the authority, use existing paired animation clips, and replicate combat locks/clip phase so replicas cannot independently advance damage.
- [x] Apply 35% maximum-health damage once at 0.9 seconds. HP depletion alone removes a heart. Recover at 2.4 seconds, preserving nonlethal HP and resetting a depleted heart as appropriate.
- [x] Delay final match resolution until the paired sequence completes. Clear queued/held inputs on execution transitions and restore surviving poses.
- [x] Add F and a Deathblow touch button to the internal network view.
- [x] Pass authority tests for invalid/expired requests, range, single impact, nonlethal recovery, heart reset, final elimination and 75% expiry recovery without profile changes.
- [x] Pass real ENet remote activation/paired-lock/final-state/result tests in host/guest and dedicated/two-client setups.

ENet fixtures establish the posture opportunity and low HP on the server; the
attacker's request travels through client input transport. These are not complete
naturally played duel or physical-phone acceptance tests. Paired animation phase
uses snapshots; dedicated event IDs/start-tick messages, cinematic camera/marker,
blood/audio deduplication, latency smoothing and staging collision refinement
remain pending. Normal lobby launch remains gated. APK not rebuilt.
Source compatibility: 1.6.0-lan-deathblow-5.

## Batch 9 - Marker, confirmed impact and menu launch (2026-11-13)

- [x] Add a projected red deathblow marker with a remaining-window ring and activation through the production input driver.
- [x] Send authoritative impact events reliably with match/epoch and execution serial. Deduplicate blood/flash/audio presentation per execution.
- [x] Verify one impact per peer and duplicate suppression through both ENet topologies.
- [x] Pass a graphical marker-click test through actual touch delivery, input acknowledgment, server execution and final result. The test now waits for Godot to deliver the queued touch before inspecting the input queue.
- [x] Enable Start practice for ready host/guest rooms and automatic startup for ready dedicated-server rooms.
- [x] Pass graphical Host/Join/Start/menu-restoration testing and the dedicated auto-start readiness branch.

The selected initial arena is the existing neutral practice floor. Full scenery,
interpolation, comprehensive replicated combat effects, mobile art/item buttons,
safe-area/mapping integration and phone validation remain pending. The graphical
marker test uses injected touch with server-created posture/HP opportunities.
Current source contract is 1.6.0-lan-effects-6. Rebuilding the APK is required for
phone testing against this source version.

## Batch 10 - Core combat access and opponent warnings (2026-11-13)

User reports multiplayer Practice PvP tested, validated and passed. Device/build
identifiers and test logs were not supplied with that confirmation.

- [x] Audit CORE.md against the shared Fighter implementation. Current combat timings and 35% held-block posture intake follow subsequent approved gameplay changes rather than the older provisional tables.
- [x] Add server-validated pre-match selection of three Combat Arts and two items. All five implemented arts and four consumables are available in private practice. Equipment changes reset readiness.
- [x] Add touch art/item controls, replicated temporary stock, Focus, art/item cooldowns, buff duration, health-cap changes and healing presentation. Keyboard E/Q follows equipped items and K triggers the existing heavy attack.
- [x] Replicate charge, attack-impact timing, airborne, lunge, Mikiri and reaction state for existing animation/pose presentation.
- [x] Show red category kanji above the opponent during a confirmed special windup, including the held-button thrust and Piercing Gale. Each view reads the opposing actor, so the attacker does not receive their own warning.
- [x] Deliver hit/block/deflect/counter feedback reliably with serial-based duplicate protection and local/opponent positioning. Client hit effects use the confirmed outcome.
- [x] Compress expanded replaceable snapshots using bounded DEFLATE decoding to keep the richer state below the observed ENet fragmentation threshold.
- [x] Verify graphical ENet held-thrust kanji on both peers, touch flask consumption and art cooldown replication. Inspect rendered warning and expanded touch UI.
- [x] Verify alternate art/sugar selections through lobby controls and confirm both spawned fighters use the selected equipment.
- [x] Recheck remote deathblow/result delivery in both topologies and the existing skills and independent-inventory regressions.

Existing shared rules cover attacks/combos, guard/deflect, jump/Mikiri, posture
recovery, heart loss, deathblows, Focus, five arts and four item effects. Remaining
Task 5 work includes interpolation/prediction, comprehensive audiovisual events,
mobile safe areas/button mapping, arena selection, network diagnostics and backend
services. The richer source protocol uses 1.6.0-lan-core-7. The installed code-5 APK
requires a new export to include this batch. Core tests use injected input and
server-set HP/Focus fixtures for resource checks.

## Batch 11 - Client movement interpolation (2026-11-13)

- [x] Add a bounded 16-snapshot movement buffer with a 100 ms presentation delay, shortest-arc facing interpolation and monotonic sampling under jitter.
- [x] Ignore reordered frames and freeze at the latest known pose during packet gaps; do not invent movement beyond received state.
- [x] Keep authoritative fighter positions unchanged while smoothing client presentation through separate transform roots. Replicas still perform no combat simulation.
- [x] Follow displayed positions for camera and projected indicators.
- [x] Clear interpolation offsets on first state, heart changes, large corrections, paired execution transitions and final results. Paired staging bypasses the delay.
- [x] Verify deterministic buffer behavior, graphical controls/held-thrust warnings, graphical marker execution and deathblow/results in host/guest and dedicated topologies.

The fixed delay currently applies to both client actors. Local prediction, adaptive
latency measurement and movement delivery independent of action acknowledgments
remain pending. Animation clips still follow authoritative snapshot phases; this
batch smooths position/facing, not a complete animation-event timeline. No wire
schema change: source contract remains 1.6.0-lan-core-7. APK was not rebuilt.

## Android rebuild - 2026-11-13

Rebuilt `builds/android/SekiroMobile.apk`: version **1.6.0**, Android code **6**,
network contract **1.6.0-lan-core-7**, including Batch 10 combat access/warnings
and Batch 11 movement interpolation. Export completed without script/export errors.
Verified v2/v3 signing, matching code-5 certificate, package/version, network
permissions and new motion script inclusion. Previous code-5 artifacts are preserved
in `builds/android/previous-code5`. Physical-phone validation of code 6 is pending.
SHA-256: `c8ed450507e66c4424d843028eff5f82a18d5ef42c0b4a699e094e50d66bd792`.

## Practice presentation parity - 2026-11-15

- [x] Restore network replica walking/guard gait, airborne and landing poses using replicated grounded state, preserving preview behavior offline.
- [x] Replicate playback speed and allow clips to advance between snapshots; correct significant phase drift instead of seeking every snapshot. Apply received vitality loss to the existing hit-reaction pose layer.
- [x] Use saved single-player button positions, touch size/opacity and safe-area bounds in Practice PvP. Add control/equipment icons, named Arts and held-thrust charge ring.
- [x] Place player health/Focus at top right, opponent health top left, posture bars centered, and show heart dots with readable labels and contextual combat messages.
- [x] Follow the opponent with a smoothed duel camera and camera-relative movement.
- [x] Add Menu/Escape with controls help, Resume and Leave. Opening releases held input and hides combat controls; multiplayer simulation continues.
- [x] Verify graphical controls, saved mapping use, menu release/resume, held-thrust warning, marker execution, offline animation continuity and touch layout regressions. Visually inspect updated HUD.

PvP keeps server-authoritative combat, damage-based deathblows and temporary
supplies. No campaign rewards or global pause are introduced. Local prediction,
latency fairness, free-camera mode and full arena scenery remain separate work.
Source compatibility is `1.6.0-lan-presentation-8`; update all peers and dedicated
servers together. Physical-phone validation of this presentation pass is pending.

APK rebuilt and verified: **1.6.0 / code 7**, 124.7 MiB, same signing key as code 6.
Both ENet deathblow/result topologies passed. Prior APK preserved in
`builds/android/previous-code6`. SHA-256: `b26a3f5b15df0332c0c7b409d760fc57ddb5d2cad14cd4f49a47c32bbe83fc5c`.
