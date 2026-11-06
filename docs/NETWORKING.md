# NETWORKING.md — Sekiro-Mobile Networking Architecture

**Document package version: v1.3** (future revisions increment by 0.1).  
**Campaign reference:** Expanded Return / Dragon's Homecoming route; boss ordering is defined in `CREATION.md` and `CORE.md` and does not change networking authority.  
**Status:** Approved development direction; numerical settings and implementation details are initial testing baselines.  
**Scope:** LAN Option A (phone-hosted) and Option B (laptop dedicated server), with a future path to internet PvP.  
**Related documents:** `CREATION.md` (roadmap), `CORE.md` (combat rules), `SETUP.md` (environment setup, if available).

## 1. Goals and game modes

Sekiro-Mobile is an original 3D mobile sword-combat game inspired by timing-based attack, deflection and posture combat.

| Mode | Network model | Rewards | Actual item inventory |
|---|---|---|---|
| Offline single-player | No network required | Normal progression rewards | Confirmed item uses subtract from persistent inventory |
| Online ranked matchmaking (future) | Trusted dedicated server + matchmaking service | Win grants 5 skill points; other rewards per progression design | Confirmed item uses subtract from persistent inventory |
| Private room / casual PvP | LAN initially; internet later | **No rewards**; no ranked results | **No inventory deductions**; temporary match allowances |
| Echoes of Battle / Trials of the Fallen | Offline-capable boss practice | **No rewards**; optional personal records only | **No inventory deductions**; free temporary allowances |
| Seasonal Hunts (event quests) | Offline prototype; server-validated events later | Event rewards possible; policy TBD | Event-quest consumption policy TBD; practice rematches always free |

Private rooms are purely for entertainment and practice. They should not award skill points, credits, drops, XP, or affect ranked statistics. For private rooms, give both participants the same configurable match-only item allowances; these are independent of owned inventory and are discarded after the match. Keep the three Combat Art slots and Combat Focus system consistent with `CORE.md`.

**Lab acceptance priority:** Implement LAN Host & Join (Option A) because the ITSD 85 activity specifically requires a two-phone same-Wi-Fi Host & Join demonstration. **Current networking implementation experiment:** Option B laptop dedicated server first; also implement Option A for the lab and direct performance comparison. Full internet matchmaking is not required for the first lab milestone.

### Boss Memories and seasonal events — mode boundaries
- **Echoes of Battle** is a permanent, unlimited individual rematch of any boss previously defeated in the campaign or a Seasonal Hunt.
- **Trials of the Fallen** is a permanent, unlimited multi-boss challenge using unlocked bosses.
- Both are practice/nostalgia modes: **no entry cost, no XP, skill points, credits, drops, ranked records or actual inventory changes**. Use temporary challenge allowances that reset per attempt; optional personal records are non-economic.
- **Seasonal Hunts** are rotating optional-boss side quests, not mandatory campaign stages. Once an event boss is defeated, its Echoes rematch stays available after the event closes. Event rewards and event-quest item consumption are separate, still undecided policies.
- The long-term permanent campaign now has **9 required boss stages / 54 total stages**, following five normal stages per boss. Lab MVP remains five offline levels plus the required two-phone LAN test.
- Offline replay unlocks should be saved locally. A device-clock-based event calendar is not secure for valuable time-limited rewards; authoritative scheduling and validation are future backend work.

## 2. Common architectural principle

**One shared combat simulation, two server deployment locations.** Do not duplicate hit detection, attack logic, posture rules or match outcomes across networking options.

```text
                           NetworkManager.gd
                          /                 \
              PhoneHostLAN.gd         DedicatedServerLAN.gd
                 Option A                  Option B
                          \                 /
                     CombatAuthority.gd
             (server-only validated simulation)
               /         |         |         \
         Attack      Deflection   Posture    Items
               \         |         |         /
                  Authoritative snapshots
                           |
                     Client rendering
```

The server authority receives input requests, validates them, advances combat simulation, and distributes state. Clients render the scene, gather touch input, and later predict/interpolate movement. Clients must never authoritatively assign HP, posture, hearts, winners, or ranked rewards.

## 3. Option A — Phone-hosted LAN (required lab path)

```text
Phone A: player + ENet server (authority) <-- same Wi-Fi --> Phone B: client
                         UDP 7777
```

- Phone A taps **Host**; Phone B taps **Join** and enters the host's local IPv4 address.
- Both phones run the same Android APK; host and guest use the same arena and combat code.
- Host computes authoritative movement, attack outcomes, deflection, HP, posture, hearts, item allowances and match winner.
- Guest sends inputs and receives snapshots/events.
- No laptop or public internet connection is needed during the match.
- Host phone has additional CPU and network responsibilities, potentially reducing FPS or increasing heat; actual impact must be measured.
- The host controls the authoritative device, so this is acceptable for **casual LAN/private matches**, not secure ranked competition.
- For the lab, provide a visible Host/Join interface, clear connection error, and disconnect handling.

**LAN room address:** Start with local IP entry, not a globally unique room code. Friendly codes require discovery/lobby infrastructure later.

## 4. Option B — Laptop dedicated Godot server (comparison path)

```text
Phone A: client  ----\
                      >---- same Wi-Fi ---- Laptop: Godot headless server
Phone B: client  ----/                       UDP 7777
```

- Laptop starts the Godot project in headless server mode.
- Both phones connect to the laptop's Wi-Fi IPv4 address; neither phone hosts the authoritative simulation.
- The laptop simulates both fighters and sends authoritative snapshots to both clients.
- Phone workloads are more symmetrical, but the laptop must stay running and reachable.
- No Nakama, Docker, internet access or cloud hosting is necessary for this LAN prototype.
- Use the same combat authority and message schema as Option A.

**Example startup (Windows terminal, project directory):**

```powershell
godot --headless --path . -- --server
```

`--headless` disables rendering; `--server` is **our own command-line flag** and only works if our Godot startup script checks it and calls `ENetMultiplayerPeer.create_server()`. Godot does not automatically become a game server merely because `--headless` was passed.

For Android clients, set the export preset's **INTERNET** permission (and network-state permission if needed). Permit inbound **UDP 7777** on the laptop's **Private** Windows Firewall profile. Do not port-forward this development service to the internet. A phone must connect to the laptop's LAN IP, **not** `127.0.0.1`.

## 5. Recommended project layout

```text
res://
├── autoload/
│   ├── NetworkManager.gd          # mode selection, connections, signals
│   └── GameState.gd               # offline progression and local saves
├── scenes/
│   ├── ui/
│   │   ├── ModeSelect.tscn
│   │   ├── NetworkTestMenu.tscn
│   │   ├── LANLobby.tscn
│   │   └── MatchResult.tscn
│   ├── arena/
│   │   └── Arena.tscn
│   └── actors/
│       └── NetworkFighter.tscn
└── scripts/
    ├── network/
    │   ├── PhoneHostLAN.gd
    │   ├── DedicatedServerLAN.gd
    │   ├── NetworkDiagnostics.gd
    │   └── SnapshotInterpolator.gd
    ├── combat/
    │   ├── CombatAuthority.gd
    │   ├── AttackSystem.gd
    │   ├── DeflectionSystem.gd
    │   ├── PostureSystem.gd
    │   ├── CombatArtsSystem.gd
    │   ├── CombatFocusSystem.gd
    │   └── ItemUseSystem.gd
    └── actors/
        └── NetworkFighter.gd
```

The network scripts should manage session creation and peer transport, **not** maintain separate combat rules. For example, both should call the same server-side `CombatAuthority` methods.

## 6. Transport, authority and synchronization

- **Engine:** Godot 4, GDScript, Android client.
- **LAN transport:** `ENetMultiplayerPeer` over UDP using Godot's high-level multiplayer API.
- **Initial port:** UDP `7777` (configurable).
- **Players per duel:** Exactly 2, excluding the dedicated server itself in Option B.
- **Server peer ID:** Godot's high-level server peer is generally ID `1`; never assume the laptop server is one of the two combatants.
- **Inputs:** Movement direction, attack request, block/deflect press/release, Combat Art activation, item activation. Add sequence numbers and client timestamps when latency handling is introduced.
- **Authority:** Server validates sender identity, cooldowns, range, hitboxes, deflect windows, resource availability and outcomes.
- **State:** Server sends fighter transforms, animation/combat state, HP, posture, hearts, Focus, and confirmed item-use events.
- **Delivery:** Use unreliable packets for frequent, replaceable movement inputs/snapshots; reliable delivery for critical match events and inventory/reward acknowledgments. Do not flood reliable channels with per-frame movement.
- **Ownership:** Map each authenticated/connected peer ID to exactly one fighter; reject commands for another fighter.
- **Disconnects:** Show a clear message and end or safely abandon the match; do not crash or freeze.
- **Session rules:** Use a server-side match configuration (`PRIVATE`, `LAN_TEST`, `ECHOES`, `TRIALS`, `SEASONAL_EVENT`, later `RANKED`) that controls rewards and inventory behavior, not a client-only toggle.

**Starting performance targets (not measured guarantees):** 30 authoritative simulation ticks/s and 15–20 snapshots/s; target 30 FPS on lower-end phones, with 60 FPS as a stretch goal. Keep rendering FPS separate from network tick rate. Tune using device measurements. Godot physics tick configuration must match the chosen simulation design.

### Important prototype limitation

The first Option B code discussed in chat was a **starter sketch**, not a complete drop-in game. In particular, implement actual RPC delivery, snapshot application, scene-ready synchronization, late-join state, disconnect cleanup, touch input mapping, and a proper connection timeout before claiming the two-phone test passes. A `receive_snapshot()` RPC stub with `pass` does not update clients. The first version does **not** yet include attack/deflection networking, interpolation, prediction or lag compensation.

## 7. Combat values shared across both options

Networking must preserve the same values defined in `CORE.md`; these are provisional playtest baselines.

| Attack | HP damage | Posture damage | Startup |
|---|---:|---:|---:|
| Light | 20–28 | 30–42 | 300 ms |
| Heavy | 40–56 | 54–74 | 650 ms |
| Sprint | 25–35 | 36–52 | 400 ms |
| Charged heavy | 60–84 | 74–102 | 1,000 ms |

- Baseline HP: **1,000**; maximum posture: **800**; hearts: **3**.
- Perfect deflect: **0 HP damage**, defender gains **10–20%** of incoming posture, attacker gains **120–140%** of incoming posture.
- Normal block: **0 HP damage**, defender gains **90–110%** of incoming posture.
- Failed defense: full rolled HP and posture damage.
- Initial perfect-deflect timing window: **180 ms** (subject to mobile and network tests).
- Damage values are rolled **by the authoritative simulation**; use a coherent roll for HP/posture if desired, not a separate client roll.
- Posture recovery depends on remaining HP: **76–100%: 32–40/s; 51–75%: 24–32/s; 26–50%: 16–24/s; 0–25%: 8–16/s**.
- Neutral recovery starts after **1.5 s** without interruption. Guard recovery starts after **0.5 s** and runs at **150%** normal rate. Combat actions and hit reactions interrupt recovery.
- A posture break creates a deathblow opportunity; confirmed deathblow or HP depletion removes one heart under the current combat proposal.

**Online deflection fairness:** A raw client claim of “perfect deflect” must never be trusted. Implement bounded server-side timing validation and later latency compensation; LAN testing alone does not prove internet responsiveness.

## 8. Item and reward policy by mode

**Offline single-player:** Five normal levels precede each boss stage, with increasing enemy difficulty (early dogs/roosters/basic swordsmen, later elite swordsmen/ninja-style enemies). Bosses follow a still-to-be-selected Sekiro-inspired reference route, using original identities. Persist level unlocks on-device so airplane-mode play and force-close/reopen work. Confirmed item activations reduce actual inventory. Reconcile later with online accounts carefully so offline saves cannot be used to mint ranked rewards.

**Private LAN or internet room:** Casual, consequence-free play, with no skill points, credits, drops, XP or ranked record. No actual item inventory deductions, even if owned stock is zero. Match-only item charges are equal and temporary, with limits still subject to testing. A rejected activation must not consume a temporary charge.

**Boss Memories:** Echoes of Battle and Trials of the Fallen are offline-capable and rewardless. No persistent item deductions; free per-attempt allowances only. Event-quest rules must not be accidentally inherited by practice rematches.

**Seasonal Hunts:** Rotating optional side quests; once beaten, their boss rematches remain permanently unlocked. Event reward and item policies are still to be decided.

**Future ranked:** Exact player-level matchmaking (Level 3 matches Level 3 only), server-verified results, 5 skill points per win, and persistent deduction of confirmed item uses. Server must prevent duplicated item requests and reward claims.

## 9. Network diagnostics and comparison test

Use the **same two phones**, arena, meshes, combat rules, and Wi-Fi for both options. Swap which phone hosts Option A to account for hardware differences.

| Metric | Why |
|---|---|
| Average FPS and 1% low FPS | Smoothness and stutters |
| CPU/frame-time spikes | Host overhead |
| RTT/ping, jitter, packet loss | Network quality |
| Server tick duration | Simulation stability |
| Deflection registration/response | Timing-sensitive combat quality |
| Battery drain and device heat | Sustained mobile usability |
| Disconnect and reconnection behavior | Reliability |

**Test sequence:**
1. Offline arena baseline on both phones.
2. Option A: Phone A hosts, Phone B joins.
3. Option A: swap host to Phone B.
4. Option B: laptop headless server, both phones join.
5. Repeat identical movement and attack sequences, ideally with automated scripted inputs.
6. Record metrics and compare, especially host FPS and deflect consistency.
7. Test airplane mode for offline play, Wi-Fi disabled during online join, peer disconnect mid-match, and app force-close.

**Pass criteria for initial networking prototype:** Two phones connect; each controls only its own fighter; both see the same authoritative positions; joining/disconnecting produces clear UI feedback; no crash; server logs both peer IDs. Combat correctness and responsive deflection are separate later acceptance criteria.

## 10. Implementation order

1. Build offline fighter and shared authoritative combat components.
2. Build `NetworkManager.gd` and one common peer-to-fighter/session interface.
3. Prototype **Option B** headless laptop server first, as currently selected for testing.
4. Implement **Option A** Host/Join using the same interface; this remains mandatory for the lab demonstration.
5. Add diagnostics and compare both topologies.
6. Add authoritative attack, hitbox, deflect, posture, hearts and match result replication.
7. Add private-room match-only item charges and no-reward/no-inventory rules.
8. Add interpolation, prediction/reconciliation and timing compensation as needed.
9. Add offline Boss Memories unlock persistence and temporary item allowances; keep rotating Seasonal Hunts separate from practice rewards.
10. Later integrate Nakama + PostgreSQL for login, exact-level matchmaking, progression and server allocation, with a trusted Godot dedicated combat server.

Nakama and the Godot combat server are **complementary**, not interchangeable. Matchmaking-to-server allocation, join authentication, and validated match-result reporting must be implemented explicitly.

## 11. Lab compliance notes

The ITSD 85 lab requires five progressively different offline levels, local save persistence, airplane-mode functionality, a real Android build with touch controls, and two phones playing the same online match. Its baseline networking task is same-Wi-Fi phone Host & Join; internet matchmaking is an advanced option. Keep Option A demonstrable even if Option B performs better.

**Design rule:** Networking topology can change, but combat behavior, match configuration and fairness rules must not silently change between options.


## v1.4 implementation note — low-poly combat vertical slice

The v1.4 package includes an original Godot 4 offline prototype (`project.godot`, `scenes/Main.tscn`, `scripts/`) with procedural low-poly player/enemy/sword/courtyard, rudimentary AnimationPlayer sword poses, keyboard and touch inputs, basic AI, and a combat rules baseline. This is a **prototype implementation**, not a full realization of the mechanics or networking described in these specifications. In particular, networking Options A/B, ranked, progression, boss modes, item persistence, skeletal animation and finished Android build are **not implemented**. See `README.md` for testing and limitations. This package uses version **1.4**; the next documentation/resource package should be **1.5**.


## v1.5 visual prototype implementation note
Three original inspiration-based arenas (Ember Rooftop, Windswept Reed Field, Celestial Court) and enhanced procedural low-poly character visuals are included in the Godot prototype. Arena cycling is a practice/demo feature. Visual quality 5/10 is a design aspiration, not a validated result. Combat rules remain unchanged; Android FPS and Godot runtime validation remain outstanding.
