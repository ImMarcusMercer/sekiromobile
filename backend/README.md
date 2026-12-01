# Online integration — development backend

Latest: [batch 4 — protected game transport](../docs/multiplayer_compatibility/ONLINE_BATCH_4.md),
2026-11-23. Account/room menus, allocation/tickets and certificate-verified DTLS
gameplay pass local integration tests.
Hosted internet play, Classic and Ranked are not enabled. No public server or
hosting account has been provisioned.

## What is working

- Godot `OnlineBackendClient`: email account creation/login, profile fetch,
  session refresh/expiry handling, authenticated `mb_status` RPC, logout and local
  cancellation. Tokens stay in memory; campaign saves are not uploaded or edited.
- Nakama 3.42.0 with PostgreSQL and Nakama's own schema migrations.
- Server-owned feature status: accounts available; private internet, Classic and
  Ranked unavailable until their required services exist.
- Backend-owned invitation rooms, one-room account locks, atomic server-slot
  allocation, signed short-lived tickets, connection proof and account/slot
  admission, process leases/recycling and drain.
- **Multiplayer > Private Online** preview: configuration, account creation/sign-in,
  invitation rooms, waiting-room restoration, allocation/admission, loadouts, Ready,
  leave/logout and menu return. Older allocations can be left without reconnecting.
- The gameplay input stream sends current movement independently of action ACKs,
  with bounded redundant event history and server-side exactly-once processing.
- Online dedicated servers require a DTLS private key/certificate. Clients verify
  the public identity supplied through the authenticated HTTPS backend; online
  connections never fall back to plaintext. Direct-IP LAN remains separate.

The preview requires a configured private backend; no default public server exists.
Only public connection settings persist. Account recovery/linking and platform
secure token persistence remain later work; sessions stay in memory.

## Docker development stack

Docker is not installed on the current workstation; this Compose definition has
not been started here. The native test below exercises the actual Nakama runtime,
module and account adapter with an isolated installed PostgreSQL 17.5 cluster.
The container definition pins PostgreSQL 17.7 and Nakama 3.42.0; container execution
and upgrade compatibility still require validation.

1. Copy `.env.example` to `.env` in this directory.
2. Replace each placeholder with an independent random development value. Use
   hexadecimal for the DB password, as it is included in a connection address.
3. Run from this directory:

```powershell
docker compose --env-file .env config --quiet
docker compose --env-file .env up -d --wait
docker compose logs --tail 60 nakama
```

HTTP API: `http://127.0.0.1:17350`; console: `http://127.0.0.1:17351`.
Database is internal to the Compose network, without a published port. API and
console ports publish only on loopback. The client key `mortal-blade-dev-client`
is a public API identifier, not an administrative secret. This configuration is
for local development; it is not a production deployment or transport-security
configuration. Session signing keys and database credentials stay server-side.

To stop while retaining the database:

```powershell
docker compose down
```

Test accounts can be seeded through `OnlineBackendClient.authenticate_email`;
the automated native test creates two uniquely named accounts in its own cluster.
There are no hardcoded reusable test-account passwords in the repository.

## Tested Windows native path

```powershell
python tools/test_online_backend.py --godot <godot-console.exe>
python tools/test_online_backend.py --godot <godot-console.exe> --rooms
python tools/test_online_backend.py --godot <godot-console.exe> --online-menu
```

Run from the project root. It uses installed PostgreSQL 17 binaries (override with
`--postgres-bin`) and downloads the pinned official Windows Nakama archive from
Heroic Labs' GitHub release. Its SHA-256 is pinned in the runner and verified
before execution, including checking the cached executable against that archive.
The original archive/license remain under ignored `builds/online/tools`.

Each run initializes a new cluster under ignored `builds/online/run-*`, using
random credentials and loopback ports 15432 / 17350 / 17351 (gRPC 17349).
It does not modify the installed PostgreSQL service or access its databases.
The runner stops its Nakama and PostgreSQL processes in `finally`; it keeps the
isolated data and local logs for diagnosis and deletes the temporary password
file. A machine-readable receipt is written to `builds/online/backend-result.json`.
Do not publish private service/data directories or service logs as game assets.

The base Godot test verifies two distinct accounts, rejected bad credentials, profile
identity, refresh including expiry, authenticated-only status, logout/revocation,
and unchanged offline progress. This proves local service interoperability,
**not** internet reachability, production security, or multiplayer matchmaking.
`--rooms` additionally tests real backend room/CAS/ticket failures and races, then
starts a dedicated Godot server and two clients through actual account/ticket/ENet
admission, authoritative inputs and recycling. Privileged test credentials are
removed from client process environments.
`--online-menu` also tests the actual graphical account/room widgets on two clients,
match entry/return/logout and Back during real login/create/join requests. It captures
Godot screenshots in the isolated run directory. Desktop UI injection is not phone
touch or internet certification.

## Dedicated combat process

The current project can be run with a matching Godot executable:

```powershell
godot --headless --path . -- --server --persistent --bind 127.0.0.1 --port 7777
```

`--persistent` keeps an empty dedicated lobby alive; without it the existing
60-second empty-room shutdown remains. Two ready guests trigger automatic match
startup. One process still owns one two-player room. This command uses the
existing direct-IP practice path; online admission uses the additional flag below.
The persistent option alone does not grant authentication or ranked authority.

For authenticated private-room service, load the settings in `server.env.example`
into the dedicated process environment, then run:

```powershell
godot --headless --path . -- --server --online-server --bind 127.0.0.1 --port 7777
```

Use a server ID in backend `MB_SERVER_IDS`, the same region as the room, a reachable
advertised IPv4/UDP port, and the backend runtime key (not the public client key).
`--online-server` implies persistent service and fails closed on missing setup or
registration failure. Do not load server runtime credentials into client devices.
Local HTTP requires `MB_LOCAL_DEVELOPMENT=1` and a debug Godot build; hosted backend
access requires HTTPS. The signing key stays only in Nakama's environment.

The server registers one room of capacity, renews its lease every five seconds
and stops serving after twenty seconds without successful renewal. Room leave or
expiry recycles the process. A privileged `mb_server_drain` RPC stops new allocations;
an existing room finishes/recycles before shutdown. The Windows test calls drain
before stopping the idle process. Hard-crash and production supervisor behavior
still require additional validation.

Keep this development server private. A later hosted test needs a validated Linux
server build and reachable UDP endpoint, operational certificate management and validated
admission across separate networks before enabling the public service. Nakama does
not automatically launch this Godot process.

## Client use

Online servers additionally require `MB_DTLS_NAME`, `MB_DTLS_CERT_PATH` and
`MB_DTLS_KEY_PATH`. See the [identity setup and rotation procedure](../docs/multiplayer_compatibility/ONLINE_BATCH_4.md#dedicated-server-identity-setup).
The public certificate is distributed through backend responses; private keys
remain external files on the dedicated server. Identity changes require a drain
and restart, with matching updated clients/backend.

Instantiate `OnlineBackendClient` as a scene child, configure an HTTPS origin and
public client key, then call its async methods. In debug builds only, explicit
local-development configuration permits HTTP on `localhost` / `127.0.0.1` for the
test backend. Remote HTTP, embedded URL credentials, paths, queries and redirects
are rejected. Do not place console, database or session-signing secrets in client
configuration. There is no automatic login requirement for offline play.

Current source contract: `mortal-blade-online-dtls-13`. The **1.7.0 / code 9**
production APK now includes this contract. Older 1.6.1 APKs use an earlier contract;
update both clients and dedicated server together. See the
[actual-phone test guide](../docs/ONLINE_PHONE_TESTING.md) for install, server setup
and separate-network acceptance steps. No public service has been deployed.

## References

- [Heroic Labs Docker configuration](https://heroiclabs.com/docs/nakama/getting-started/configuration/docker-configuration/)
- [Official Nakama 3.42.0 release](https://github.com/heroiclabs/nakama/releases/tag/v3.42.0)
- [Pinned Nakama REST schema](https://github.com/heroiclabs/nakama/blob/v3.42.0/apigrpc/apigrpc.swagger.json)
- [Task 5](../task5.md) and [internet assessment](../docs/multiplayer_compatibility/INTERNET_REPORT.md)
