# Online integration — batch 2: private rooms and server admission

2026-11-23, Asia/Manila. This batch connects real Nakama/PostgreSQL services to
real Godot ENet clients and a dedicated combat process on the local workstation.
**No public server, Android WAN acceptance or production online mode is claimed.**

## Implemented flow

```mermaid
sequenceDiagram
    participant A as Authenticated players
    participant B as Nakama + PostgreSQL
    participant S as Godot dedicated server
    S->>B: Register endpoint, boot generation, rules and region
    S->>B: Renew 30-second lease every 5 seconds
    A->>B: Create / join private room by invitation code
    A->>B: Owner requests allocation
    B->>B: Atomically reserve room, accounts and one server
    A->>B: Request account-bound signed ticket and proof secret
    A->>S: Connect over ENet
    S->>A: Unique connection challenge
    A->>S: Ticket + HMAC connection proof
    S->>B: Verify and consume ticket for this connection
    B-->>S: Authorized account, fighter slot and match ID
    S-->>A: Admitted lobby / ready / authoritative match
```

The proof secret and backend login tokens are not sent over ENet. The dedicated
process uses server-only HTTP Basic credentials to call Nakama's runtime RPC API;
they are loaded from its environment. Remote backend requests require HTTPS.
Debug loopback HTTP is used in the local integration test.

### Backend ownership and concurrency

- Twelve-character hexadecimal invitation codes; one active private room per
  account; two members per room; ten-minute room lifetime.
- Room creation/join, per-account locks and server allocation use system-owned,
  permission-zero storage objects and transactional compare-and-swap writes.
  Conflicts reload state and retry at most four times.
- Only the owner allocates, after both accounts have joined. Region, live lease
  and exact combat fingerprint must match. Empty capacity returns an explicit
  unavailable response; it does not substitute a bot or change regions/rules.
- One registered process owns one room. Allowlisted server IDs and random boot
  generations prevent an old process from consuming a new process's tickets.
- Leaving closes private practice and clears member locks. Capacity remains
  reserved until the process acknowledges recycling, or lease recovery closes
  the abandoned allocation. There are no rewards, forfeits or owned-stock writes.
- Server drain stops new allocations, lets the current private room recycle and
  then requests process shutdown. Empty drained generations can be replaced.

### Admission contract

Tickets are HMAC-SHA256 signed and expire after 45 seconds by default. Claims bind
account, slot, room/match, server ID, boot generation, private mode, fingerprint,
expiry and nonce. Backend verification also checks the current stored allocation,
membership, nonce and expiry; a signature alone does not grant admission.

Each transport connection gets a fresh random challenge. The client proves
possession of its HTTPS-delivered secret with an HMAC over challenge, peer ID and
ticket nonce. Consuming a nonce is atomic. The same connection can retry a claim
idempotently; another binding is rejected. A consumed ticket cannot be renewed
for reconnect: authenticated reconnect is still separate work.

The Godot server derives account and fighter slot from the verified response,
rejects duplicate accounts/slots, binds the world to the backend match ID and
checks connection/epoch again after asynchronous verification. It does not admit
a late response into a disconnected peer or recycled room. During recycling,
the socket is ready before capacity is republished, while the retired room stays
blocked locally. Backend lease loss stops service before normal lease expiry.

## Verification

Reproduce:

```powershell
python tools/test_online_backend.py --godot <godot-console.exe> --rooms
```

The runner creates a fresh isolated PostgreSQL 17.5 cluster and Nakama 3.42.0
instance. It uses generated test accounts/secrets, a real runtime module and real
Godot processes; owned services stop afterward. Docker is absent on this machine,
so the updated Compose file has only structural/YAML checks here.

Passed checks:

- Account/session regression: creation, rejected password, profile identity,
  refresh/expiry, logout/revocation, late-response cancellation and offline-save
  isolation.
- Room ownership, active-account locks, repeated joins and allocation, full and
  incompatible rooms, nonmember access, no-capacity handling.
- Two concurrent guests racing for one slot and two concurrent room allocations
  racing for one server. Exactly one succeeds in each race.
- Client storage API cannot read private system-owned room data. A client-owned
  object using the same collection/key cannot replace the authoritative record.
- Server allowlist, generation collision, invalid IPv4 endpoint and client calls
  to privileged server RPCs are rejected.
- Tampered signature, validly signed expired/wrong-match/wrong-slot/wrong-mode/
  wrong-rules test claims, bad proof and replay on a new peer binding rejected.
  Expired claims are minted by the privileged test fixture; this is not a claim
  that a phone waited out and renewed a live ticket.
- Identical unconsumed ticket bytes across database rereads; same-binding claim
  retries are idempotent; consumed-ticket renewal is rejected.
- Cancellation/release and drain/shutdown signals.
- **Actual ENet path:** a compatible client without a ticket is rejected; two
  clients log in, obtain room tickets, answer challenges, receive separate
  account-owned slots, ready up and start the backend-assigned match. Streamed
  guard/movement reaches authority and replicas without client simulation.
  Deliberate participant departure cancels the opponent's match and recycles the
  dedicated process; the test drains it before shutdown.
- Existing graphical LAN controls and deathblow/result topologies, dedicated
  auto-start, input-stream impairment and compatibility regressions pass.

An initial concurrent dedicated LAN deathblow run returned to the lobby before
the startup fixture observed `running`. The isolated rerun passed both topologies;
the original failure's cause was not established. The fixture now includes the
actual lobby status in that assertion for future diagnosis. No combat timing or
network timeout was relaxed to make it pass.

## Findings fixed during integration

PostgreSQL JSONB changes object-key order, so ticket serialization now uses a fixed
claim order to keep retries byte-identical. Godot JSON parses numeric slots as
floats; admission validates an exact integral 0/1 and converts it before array
membership checks. These were found through real service/transport tests.

## Delivery and remaining gates

Current source contract: **`mortal-blade-online-admission-11`**.
Godot 4.7.2 Windows fingerprint:
`02fdaaedf448abb28865fb313f3d86c18273da4a2f9c2255d734800273601c0c`.
All clients/server must update together. **No APK was rebuilt or replaced.**

The online account/room menu is not yet exposed. `OnlineBackendClient` has room
create/join/get/leave/allocate/ticket methods; `NetworkManager.join_authorized()`
connects the returned admission bundle. Backend/server files remain excluded from
both Android exports, and local server environment files are ignored by Git.

Next work remains: player-facing account/room flow, protected game transport,
headless Linux export and a hosted endpoint, real Android clients on separate
networks, local prediction/latency diagnostics and fairness policy, authenticated
reconnect, scoped service credentials, API abuse limits/retention cleanup and
failure/load/operations tests. ENet gameplay is not encrypted by this batch;
challenge proof does not provide packet confidentiality or full channel security.
The 30-second registry lease is not an active UDP health probe or cloud process
launcher. Hard crashes rely on lease expiry and need broader recovery testing.

Classic/Ranked policies, trusted progression/inventory, durable result settlement
and rewards remain unimplemented. Task 5 Gate E and public release are incomplete.

See [setup](../../backend/README.md) and [evidence receipt](online-batch-2-results.json).
