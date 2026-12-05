# Battle Results UI

Implemented 5 December 2026. [Screenshots, recordings and test receipts](docs/battle_results_evidence/index.html).

## Architecture

`scenes/ui/results/BattleResults.tscn` and `scripts/ui/results/battle_results.gd` provide the reusable results overlay. It copies a result snapshot, renders outcome/encounter identity, separate performance cards, reward cards, event-based coaching and expandable Battle Details. Primary actions stay outside the details scroll area. Existing menu fonts, icon assets, colors, focus styles and Android safe-area calculations are reused.

`scripts/main.gd` retains ownership of campaign awards, save retries, reflection unlocks, records, trial carry and navigation. The UI never grants rewards or writes inventory. The old labels/buttons remain adapter references for existing callers; the former paragraph dump is not displayed. `append_combat_summary()` assembles the display snapshot from authoritative local results and accumulated combat events.

The existing final deathblow finishes before results are requested. Combat input is released, both actors are locked, encounter hazards/AI stop, the HUD fades out, and inexpensive arena dimming precedes the card reveal. Background simulation stops while the last pose remains visible. Boss subtitles and voice playback stop to prevent overlap. Presentation takes 0.9 seconds, respects reduced motion, and can be skipped by a touch or confirm press; that press is consumed rather than activating navigation. Navigation accepts one action only. Touch, mouse, keyboard/controller focus and Android Back are supported without displaying PC instructions.

## Supported modes and actions

| Mode | Presentation and navigation |
| --- | --- |
| Campaign victory | Actual first-clear credits, XP, skill points; awarded art in details; confirmed save status; Next Stage, Replay, Campaign Menu, Main Menu |
| Final campaign victory | Campaign completion confirmation; Replay/Main Menu; no nonexistent next stage |
| Campaign defeat | Retry Battle, details, Campaign Menu/Main Menu; owned supplies remain consumed |
| Reflection | Victory/Defeated, Rematch, Boss Selection, Main Menu; preserves existing personal-record rules; no progression awards or owned supply consumption |
| Dev boss practice | Same result components, no rewards/unlocks/records |
| Trials | Current round, completed boss count and aggregate duration in details; Next Boss or Restart Trial; existing carry and record rules retained |
| Demo | Victory/Defeated as the heading, Presentation Fight as the mode; Rematch/next boss, Demo Selection, Main Menu; no permanent changes |
| Guided training | Training Complete; existing seven-lesson completion and temporary supply rules |
| Seasonal challenge | Existing unlock/save rules retained, no invented currency rewards |
| Ordinary local duel | Practice results and retry; existing supply rules retained |
| LAN/private online practice | Server-confirmed victory/defeat/draw, authoritative tick duration and final hearts; Return to Lobby/Main Menu exit through the existing connection teardown |

No ranked reward/rating UI is exposed: the current network result protocol supplies no ranked settlement data. Disconnections/invalidated matches continue through the existing cancellation/menu flow. There is no direct network rematch handshake; Return to Lobby allows players to create/join a new room. The UI does not invent a rematch protocol or expand the four-field authoritative result packet.

## Data and economy

- Duration uses the stopped encounter clock, formatted `mm:ss.t`; private PvP uses the server-confirmed result tick and the negotiated physics rate.
- Perfect deflects and defensive counters come from actual strike feedback. Counters count Mikiri, successful evasions, second-jump head stomps and lightning returns separately from perfect deflects. First-jump sweep evasion grants no stomp credit.
- Damage dealt/received and category totals use existing damage signals. Largest Damage Source and the single coaching sentence use those categories; no unsupported claims about missed deflections or attack spam are made.
- Details include recorded normal blocks, Mikiri, head stomps, lightning returns, hearts, category damage and confirmed item usage. Unrecorded accuracy, combo records and art-use totals are omitted.
- Rewards consume `record_campaign_win()` output. Count-up animations only change labels. Reopening results cannot grant another first-clear reward. Save failure hides progression confirmation and exposes Retry Save; a successful retry uses the existing transaction path.
- Presentation data is a deep copy. Tests verify failure/retry, duplicate display, real lethal damage behavior, stopped post-result damage and unchanged practice/demo saves.

## Build variants

Version **1.10.0**, code **15**:

- `MortalBlade-BossTest.apk`, package `org.sekiromobile.bosstest`: existing debug signing key, `boss_asset_testing` feature; Demo, Dev Mode and Free Training enabled.
- `MortalBlade-1.10.0.aab`, package `com.marcus.mortalblade`: existing upload key and release engine, no testing feature; Demo/Dev/Free Training hidden and unavailable. Demo entry points also enforce the feature gate. Campaign tutorial remains available.

Existing signing identities, package identities, combat balance and multiplayer contract are preserved. This work does not upload to Google Play.

## Verification and evidence

- **20 regression suites passed**, including campaign/save/economy, combat authority, network transport, menu/store, seven-step tutorial, posture/recovery and dedicated results tests. Three affected suites were rerun after final presentation fixes.
- **17 graphical captures** passed panel/action containment checks, covering campaign victory/defeat/completion, reflection victory/defeat, demo, details, trials, six resolutions and Low/Medium/High settings. Graphics captures use Godot GL Compatibility on the desktop GPU.
- Two actual ENet clients completed a practice match and verified the same server-confirmed result, immutable final outcome, stopped input, reward-free result overlay and safe exit. Their screenshots/receipts are included.
- The 1280×720, 30 FPS transition recording shows a real scripted vitality elimination, existing final execution, result reveal, and a real scripted player defeat. Fixed-step playback is normal-speed evidence, **not** a real-time Android performance benchmark.
- Before/after layout screenshots use explicitly seeded test statistics to exercise the UI and coaching cases; they are **test fixtures**, not claimed player performance. Runtime results use the recorded events described above.
- Signature, package, archive, release-engine and content checks are recorded beside the Android artifacts after export.

Physical-phone boot, touch usability and performance testing remain pending. No new combat grading rules, balance changes or ranked rewards were added.
