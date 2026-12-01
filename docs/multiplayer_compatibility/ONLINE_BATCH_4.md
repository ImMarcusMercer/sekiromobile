# Online integration — batch 4: protected gameplay transport

2026-11-23, Asia/Manila. Private Online now requires certificate-verified DTLS
for its ENet gameplay connection. The account, invitation-room, allocation and
ticket flow from batches 1–3 is retained. No public server has been provisioned;
the initial batch did not rebuild the production APK.

Follow-up: **1.7.0 / code 9** is now rebuilt with this contract and release-engine
Dev Mode gating. [APK, installation and actual-phone internet test guide](../ONLINE_PHONE_TESTING.md).
Package/signature/resource checks pass; Android boot and WAN tests remain pending.

## Behavior and trust

- An online dedicated process loads a private key and public certificate from
  external files before opening its game socket. Missing/invalid configuration
  stops startup; failure to enable DTLS closes the socket rather than hosting a
  plaintext online server.
- The authenticated, allowlisted server registration supplies its public
  certificate and expected certificate name. Allocation and ticket responses
  carry those public fields. HTTPS protects that identity distribution in hosted
  use. Explicit debug-only localhost HTTP remains available for local fixtures.
- The client enables DTLS before its first ENet poll or socket flush. It verifies
  the supplied trust chain, certificate name and validity using `TLSOptions.client`.
  `client_unsafe` is never used. An online endpoint without the required protected
  descriptor is rejected before opening a connection, with no plaintext fallback.
- Admission tickets/proofs, reliable control messages, input streams and fighter
  snapshots travel over that protected connection. Existing account-bound ticket
  admission is still required after the transport handshake. Encryption alone
  does not grant a fighter slot.
- The backend freezes host, port, region, rules and certificate metadata for a
  live server generation. Changing an identity requires draining/restarting the
  server. Private keys and backend credentials are never included in public responses.
- Certificate descriptors are bounded to 4 KiB of PEM plus a DNS-style name.
  The client parses the certificate; registration accepts metadata only from an
  authenticated server operator. Backend/server compromise remains outside this
  transport's trust boundary.

Direct-IP LAN hosting remains a separate unencrypted transport. Offline play
still requires no account, backend connection or certificate.

## Dedicated-server identity setup

The existing `backend/server.env.example` now includes:

```text
MB_DTLS_NAME=game.example.com
MB_DTLS_CERT_PATH=C:/MortalBlade/private/game.crt
MB_DTLS_KEY_PATH=C:/MortalBlade/private/game.key
```

`MB_DTLS_NAME` must match the certificate identity. The server still advertises
its public IPv4/UDP port; the certificate name is independently verified. Its
public certificate is trusted through the authenticated HTTPS backend, so a
self-signed game identity can be used without weakening certificate validation.
The HTTPS backend itself still needs a normally trusted HTTPS certificate.

An operator utility creates a fresh RSA-3072, 90-day self-signed identity:

```powershell
godot --headless --path . --script res://tools/create_dtls_identity.gd -- --name game.example.com --output C:/MortalBlade/private
```

It requires an absolute private directory and refuses to overwrite either file.
Keep `game.key` accessible only to the dedicated service account, outside the
client project/export and source control. Only `game.crt` is distributed to
clients. Track certificate expiry; drain existing matches and deploy a new
identity/server generation before expiry. This utility does not provision
hosting, service supervision, HTTPS, firewall rules or automatic renewal.

The server command and remaining environment variables are in the
[backend instructions](../../backend/README.md). Local integration tests generate
a fresh test-only identity in their isolated ignored run directory, omit the
private key path from client environments, and delete the test key on cleanup.

## Engine integration

`OnlineTransport` supplies strict descriptor validation and TLS options.
`NetworkManager` enables DTLS on the server host and on the client host immediately
after `create_client`, before assigning it to `SceneMultiplayer` for polling.
Godot 4.7.2 queues the initial ENet connection command at creation; the real-UDP
regression verifies that the first transmitted datagram is already a DTLS record.
Keep that ordering and retest it when upgrading Godot; moving setup after the first
poll/flush could expose an initial plaintext datagram.

The gameplay contract is **`mortal-blade-online-dtls-13`**, with fingerprint
`b740c2d88e2b0b1cf567d081a0385887214ae76bc69c9154d2d6a5cf451953f5`
on Godot 4.7.2 Windows. Update backend, dedicated servers and clients together.
Older APKs use earlier contracts and cannot join this source build; the rebuilt
1.7.0 / code 9 APK now includes contract 13.

The graphical integration test also exposed a held-touch state mismatch when
focus was lost or the practice menu opened. Releasing controls now clears button
pointer/held state as well as input sources, so the next press emits a fresh edge.
The full online menu check covers focus cancellation and subsequent guard input.

## Validation

```powershell
godot --headless --path . --script res://tests/online_transport_smoke.gd
python tools/test_online_backend.py --godot <godot-console.exe> --online-menu
godot --headless --path . --script res://tests/network_compatibility_smoke.gd
python tools/test_lan_startup.py --godot <godot-console.exe> --dedicated-start --port-base 19910
godot --headless --path . --script res://tests/lan_menu_smoke.gd
godot --headless --path . --script res://tests/offline_features_smoke.gd
```

The real UDP relay checks the first datagram and transmitted application payload,
rejects replayed and corrupted ciphertext (including an unseen forged record
sequence), and verifies that wrong names, wrong trust, expired certificates and
plaintext clients never reach application delivery. The deliberate negative
cases produce expected mbedTLS handshake diagnostics; these are retained in the
evidence log.

The real Nakama 3.42.0/PostgreSQL 17.5 test runs an encrypted dedicated server and
two independent clients through account creation, room allocation, public
certificate delivery, ticket admission, readiness, streamed guard/movement and
disconnect cleanup/recycling. It additionally runs two graphical production-menu
clients with Original Shinobi/Samurai appearances, then exercises late cancellation,
waiting-room restoration and leaving an earlier allocation. Menu input is driven
by widget handlers; this does not certify physical phone touch behavior.

After socket recycling, an in-flight record from the former DTLS session may hit
the new listener. Godot reports mbedTLS `SSL_UNEXPECTED_MESSAGE` (`-0x7700` /
`-30464`) and rejects it before ENet admission. The test runner permits only that
exact expected diagnostic on recycled-server logs; other engine/script errors
and warnings still fail validation. Both clients must prove their controls reached
the server before the graphical test deliberately leaves, avoiding assumptions
that rendering and encryption always complete by a fixed initial tick.

Evidence: [result receipt](online-batch-4-results.json),
[transport checks](logs/online-batch4-transport.txt),
[full local integration](logs/online-batch4-backend.txt).
Actual graphical client captures: [Samurai owner](online-batch-4/combat-owner.png)
and [Original Shinobi guest](online-batch-4/combat-guest.png).

## Remaining work

This completes the local protected-transport implementation, not full online
release or Task 5 Gate E. No hosted HTTPS service, Linux deployment, public UDP
reachability, separate-network duel or physical Android test has been performed.
Certificate operations/renewal and hostile-load testing still need validation.

Authenticated match reconnect and authoritative state/receipt recovery remain
unfinished; connection loss still cancels private practice. Input prediction,
adverse-network measurements, account recovery/deletion, process supervision and
durable results remain. Classic/Ranked, trusted inventory and online rewards remain
disabled. Client-selected cosmetic ownership is not a trusted online economy.

References: [Godot ENet connection/DTLS API](https://docs.godotengine.org/en/stable/classes/class_enetconnection.html),
[verified TLS options](https://docs.godotengine.org/en/stable/classes/class_tlsoptions.html),
[ENetMultiplayerPeer implementation](https://github.com/godotengine/godot/blob/4.7-stable/modules/enet/enet_multiplayer_peer.cpp),
[certificate generation](https://docs.godotengine.org/en/stable/classes/class_crypto.html).
