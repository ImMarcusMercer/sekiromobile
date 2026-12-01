# Online integration — batch 3: account and private-room menus

2026-11-23, Asia/Manila. The source now exposes **Multiplayer > Private Online**
as a development preview. It uses the real account, room, allocation and admission
services from batches 1–2. No public service has been provisioned, and the APK
has not been rebuilt.

## Player flow

1. Open **Multiplayer > Private Online** and expand **Connection settings**.
   Enter the private backend's HTTPS origin, public client key and region.
   Save the connection. Debug localhost tests have an explicit local-server switch.
2. Sign in or choose **Create a new account**. Registration has password
   confirmation and an optional display name. Password fields clear on submission
   and when their widgets leave the tree.
   Sign-in also looks up an existing account-owned room: a waiting room is
   restored; an older allocation exposes Leave and blocks automatic reconnection.
3. Create a private room and share/copy its invitation code, or join with a code.
   The screen polls waiting rooms and displays membership. The owner can start
   once both accounts have joined.
4. Both clients obtain their own tickets and enter the allocated server. Choose
   three arts/two items and mark **Ready**; the dedicated server starts the match.
5. **Menu > Leave practice**, Back, cancellation or opponent departure closes the
   private room and returns to the menu. Sign-in remains in memory so another
   room can be created. **Sign out** clears the local account session and requests
   backend revocation.

Private practice keeps temporary supplies and gives no progression/ranked rewards.
Classic/Ranked remain unavailable. There is no login requirement for offline play.

## Implementation

- `OnlineSessionController` is a persistent autoload, separate from campaign
  `GameSession`. It owns account/session and room state while menu widgets are
  replaced or temporarily disabled during the match.
- `OnlineLobby` provides connection, account, invitation, loadout, Ready, leave
  and logout controls using the existing scroll/focus and responsive menu system.
  Normal sign-in controls are ordered above registration details. Requests disable
  conflicting actions; Back remains usable for cancellation.
- The public server URL/client key/region and explicit debug-local setting are
  saved to `user://online_connection.cfg`. Email, passwords, access tokens and
  refresh tokens are not saved. Sessions remain in memory only.
- HTTPS is required for remote account requests. Debug-only HTTP is restricted to
  localhost/127.0.0.1. No HTTP requests run merely because the app starts or enters
  offline gameplay; waiting-room polling stops when the page is left.
- Request revisions protect against late results. If create/join/allocation
  commits after Back, the controller closes that backend room before completing
  cancellation. It does not restore removed widgets or silently retain an active
  account lock. A pending sign-in cannot undo cancellation.
- An authenticated current-room lookup prevents a restart from hiding the room
  behind an active-account lock. It returns only the caller's public room data.
  Previously allocated rooms can be closed from the menu; this is not active-match
  reconnect or transfer of ownership from another connection.
- Only connections started by the controller are cleaned up through this path;
  the existing direct-IP LAN route remains separate. The match view restores its
  previous menu/camera and the controller cleans up the backend room afterward.
- Connection, session-expiry, full-room and unavailable-capacity responses receive
  bounded player-facing messages. Failed cleanup is reported as unconfirmed rather
  than falsely claiming a successful backend cancellation.

No wire-format or combat-rule change: source contract remains
`mortal-blade-online-admission-11`, fingerprint
`02fdaaedf448abb28865fb313f3d86c18273da4a2f9c2255d734800273601c0c`
with Godot 4.7.2 on Windows. All clients and servers still need matching builds.

## Validation

```powershell
python tools/test_online_backend.py --godot <godot-console.exe> --online-menu
godot --path . --script res://tests/online_menu_smoke.gd
godot --headless --path . --script res://tests/lan_menu_smoke.gd
godot --headless --path . --script res://tests/menu_smoke.gd
godot --headless --path . --script res://tests/offline_features_smoke.gd
```

The native backend runner starts/stops isolated Nakama 3.42.0 and PostgreSQL 17.5
services and real Godot processes. Its menu test uses two **graphical** instances
of the actual main menu; account creation, room actions, loadouts and readiness go
through the widget handlers. It then checks live streamed guard/movement,
authoritative ownership, return to the menu, room cleanup and logout. Existing
account, room-security/race and ENet admission tests also pass in this run.

Additional real-backend cancellation tests press Back during login, create and
join before their responses arrive. They prove that no session/room is restored,
the cancelled account can immediately create another room, and the invitation's
owner sees the late-joined room close. Callback completion after widget removal
does not emit freed-object errors.
The same test simulates lost app memory, restores a real waiting room on sign-in,
then restores and leaves a real backend allocation without opening an ENet peer.

Local UI checks cover HTTPS configuration, registration mismatch, password
clearing, stable control order across refreshes and public-only settings. Existing
LAN/menu and offline features tests pass, including saved settings, campaign
progression, rewardless replay/gauntlet behavior and records. The menu regression's
expected entry list was updated for the new Private Online button.

Tests trigger Godot control signals and inject game-control state. They do not
certify physical Android touch/keyboard behavior, internet latency or sustained
phone performance. Screenshots were visually reviewed at 1280×720. Tests use an
isolated baseline appearance/profile; the official default character is unchanged.

- [Sign-in validation screen](online-batch-3/sign-in.png)
- [Real backend room, owner waiting](online-batch-3/online-room-owner.png)
- [Actual network combat frame](online-batch-3/online-combat-owner.png)
- [Returned online menu](online-batch-3/online-return-owner.png)
- [Machine-readable evidence](online-batch-3-results.json)

## Remaining release gates

This is a configurable private-server preview, not a globally available service.
There is no default public endpoint, protected ENet game channel, hosted Linux
server validation or two-phone cross-network acceptance yet. Physical virtual
keyboard/safe-area/aspect-ratio testing remains. Account recovery/linking, deletion
UX and secure platform token persistence remain incomplete; the preview states
that accounts stay signed in only for the app session and recovery is unavailable.

Local prediction, latency diagnostics/fairness, authenticated reconnect, API abuse
controls/retention, cloud process supervision and full operations tests remain.
Classic/Ranked economy, trusted progression and durable rewards/results remain
separate work. Task 5 Gate E and production online release are not complete.

See [backend setup](../../backend/README.md) and [Task 5](../../task5.md).
