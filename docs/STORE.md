# Mortal Blade — Store and player characters

Implemented 2026-11-23. References: [CORE inventory rules](CORE.md),
[CREATION economy direction](CREATION.md), and [progression](../progression.md).

## Access and catalogue

Open **Main Menu > Store**. Campaign > Supplies remains available and links to
Store / Characters. Equipment / Training still handles items, Arts, loadouts and
skill-point upgrades.

| Category | Product | Earned-credit price |
| --- | --- | ---: |
| Items | Vitality Flask | 10 each |
| Items | Steadfast Charm | 12 each |
| Items | Crimson Sugar | 18 each |
| Items | Blood Oath Sugar | 20 each |
| Combat Arts | Whirlwind Cut | Starter-owned; catalogue price 60 |
| Combat Arts | Piercing Gale | 80 |
| Combat Arts | Iron Descent | 100 |
| Combat Arts | Flowing Edge / Ash Reversal | 90 each |
| Characters | Original Shinobi | Included, initially equipped |
| Characters | Samurai | **300**, permanent cosmetic unlock |

Item/Art prices retain the documented economy. No character price was specified
in the docs: **300 credits is provisional**, adjustable in `scripts/store_catalog.gd`.
There is no real-money billing or character stat advantage.

Items support quantities 1–99, with total prices and owned stock. Quantity edits
update existing rows without destroying input focus. Arts cannot be purchased
twice. Character purchase requires confirmation, then unlocks and equips Samurai
in one transaction. Owned characters can be equipped free. The portrait updates
immediately; new encounters use the selected character.

## Default and save migration

**Original is the default; Samurai is no longer granted by a graphics preference.**
Graphics settings now direct players to the Store. Existing models, animations,
native Samurai skin adapter and supplied katana are retained. Attribution remains
under Asset Credits. No character-art rebuild was performed.

Profile schema 2 adds `owned_characters: ["original"]` and
`equipped_character: "original"`. Schema-1 saves migrate in memory while preserving
credits, XP, clears, skills, items, Arts, upgrades, loadouts and receipts. They start
with Original; old free Samurai preferences do not grant ownership. There are no
retroactive charges. The next successful write saves schema 2. Purchased ownership
and selection persist across restart.

Purchases reuse validated temporary-file/backup saves. Credits, stock/unlocks and
character equipment commit together. Failed saves change none of them. Unknown or
unowned selections, duplicates, invalid quantities, insufficient credits and
corrupt saves cannot spend currency or grant goods.

Dev Mode character inspection remains temporary and grants no ownership. One-run
model command-line overrides are debug-only. Production Dev Mode gating is unchanged.

## Multiplayer boundary

Private participants advertise a whitelisted cosmetic appearance. Both replicas
use that participant's choice independently, so an Original opponent is not replaced
by the local player's Samurai. Shared combat values and hit rules do not change.

This shop uses the **local earned-credit profile**, not a trusted Nakama wallet.
Local ownership is not proof of an online purchase. Private matches still use
temporary supplies and grant no economic rewards. Ranked inventory, trusted
progression and online settlement remain Task 5 work.

Current source contract: `mortal-blade-store-characters-12`.
Godot 4.7.2 Windows fingerprint:
`48f6e8ac323b32992d7e9db792d84617eff10c354ed9fe2cb353433e076b08f9`.
All peers/backend modules must update together. **APK not rebuilt in this batch.**

## Verification

- `tests/store_smoke.gd`: actual legacy-file migration, Original default, old-setting
  bypass rejection, bulk/Art purchases, duplicates, insufficient credit, failed-save
  rollback, invalid ownership, confirmation, persistent equipment, live native
  Samurai/katana portrait swap and quantity focus.
- `tests/samurai_base_smoke.gd`: purchased Samurai, supplied weapon, 96-bone
  presentation compatibility; 111 pose samples with existing combat behavior.
- Skills/store/equipment, menu, offline progression and networking regressions pass.
- Real isolated Nakama/PostgreSQL and two graphical Godot clients pass private
  admission and gameplay. The owner buys Samurai through the Store; the guest keeps
  Original. Both clients verify both fighter appearances and normal input/cleanup.

Desktop/loopback evidence does not certify Android FPS or internet play. Test
credits use isolated profiles and do not alter the user's save.

Screenshots: [Original default](store/original-default.png),
[item shop](store/item-shop.png), [Samurai locked](store/samurai-locked.png),
[Samurai equipped](store/samurai-owned.png). [Test receipt](store/results.json).
