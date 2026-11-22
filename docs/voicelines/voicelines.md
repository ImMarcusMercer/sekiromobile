# Voice lines and vocal performance script

Original dialogue proposals for the project's nine story bosses, four planned optional bosses, and current enemy archetypes. These are writing and recording candidates; creating this document does not add recorded speech to the game. Character histories implied by a line are provisional until the narrative is finalized.

The aim is to make opponents sound present, tired, frightened, proud, or determined. Leave room for breath, footsteps, blades, and silence. Most combat vocalizations should sound involuntary rather than performed for the player.

## Reading and recording this script

- Words in quotation marks are spoken. Bracketed descriptions are performance directions or nonverbal sounds, not spoken text.
- Each section gives a speaker ID and cue IDs. Name new source recordings `vo_<speaker>_<cue_id>_take01.<original extension>`, for example `vo_gate_warden_intro_01_take01.m4a`. Use `_take02`, `_take03`, and so on for additional takes of the same cue. Keep the cue ID unchanged: `intro_02` is a different scripted cue, not take two of `intro_01`. Existing recordings named without a take suffix can be retained.
- Record clean, dry mono masters, preferably 48 kHz / 24-bit WAV. Keep source takes separate from any later compressed game assets. Provide light, medium, and strong versions where requested.
- Record effort sounds on a real exhale. Separate attack effort, guarded impact, pain, exhaustion, and defeat; they should not all be the same grunt pitched differently.
- Keep attack calls under about one second, ordinary efforts around 0.15–0.6 seconds, and introductions around 2–5 seconds. Long dialogue belongs before combat or after a clear.
- Every human boss should record the shared human vocal bank below in their own character voice, in addition to their signature lines. Shared cue names do not mean sharing one recording across all characters.
- The current enemy special has a 0.3-second added preparation phase, and a posture break gives a three-second deathblow window. Fit vocals to those timings; never delay a hit, warning, or deathblow opportunity to finish a sentence.

## Where to record, rename, and save files

A phone is enough. Use its voice recorder, a computer microphone, a handheld recorder, or any other recorder that produces a clear recording. Professional equipment is not required to start.

### 1. Record the line

1. Choose the speaker and cue from this script. Speak only the dialogue; use bracketed notes as performance directions.
2. Record in a quiet room with curtains, bedding, or clothes to reduce echo. Avoid fans, traffic, wind, and background music.
3. With a phone, keep the microphone about 15-25 cm from your mouth and slightly off to one side to reduce pops. Keep the distance consistent. Move farther away for loud shouts; re-record anything that crackles or distorts. Do not strain your voice to imitate painful sounds.
4. Choose the highest recording quality available. Clean mono WAV at 48 kHz / 24-bit is preferred if your recorder supports it, but M4A, AAC, MP3, or another recorder's original audio format is acceptable. Do not rename an extension to pretend a file is WAV or OGG; that does not convert the audio.
5. Record one cue per file when practical, with about one second of silence before and after it. Make two or three takes. If your recorder only makes a long session file, keep it intact and note the cue timestamps for later splitting.
6. Keep recordings dry: no music, reverb, voice filters, pitch effects, or aggressive noise reduction. Preserve the untouched original before editing or converting anything.

### 2. Rename the original recording

Use the speaker ID in the section heading, the complete cue ID in its table, and a separate take number. Use lowercase letters and underscores.

| Recording | Source filename example |
| --- | --- |
| Gate Warden, `intro_01`, first take | `vo_gate_warden_intro_01_take01.m4a` |
| Same cue, second take | `vo_gate_warden_intro_01_take02.m4a` |
| Gate Warden's different `intro_02` cue | `vo_gate_warden_intro_02_take01.m4a` |
| Last Oath, `effort_heavy_01`, WAV recording | `vo_last_oath_effort_heavy_01_take01.wav` |

Keep the actual extension supplied by the recorder. These are original/master filenames, not the filenames the current game automatically loads.

### 3. Save originals in the source folder

After recording on a phone, transfer the original audio files to the computer by USB, file sharing, or a cloud-drive download. Prefer sending the actual file instead of a messaging-app voice message that may recompress it.

Save them under **`art_source/voicelines/<speaker_id>/`**, relative to the project root. The recording folders have been created for every speaker in this script. For example:

```text
Sekiro Mobile/
  art_source/
    voicelines/
      gate_warden/
        vo_gate_warden_intro_01_take01.m4a
        vo_gate_warden_intro_01_take02.m4a
      last_oath/
        vo_last_oath_effort_heavy_01_take01.wav
```

A `.gdignore` in `art_source/voicelines/` keeps original takes out of Godot imports and game builds. Leave that file in place. Do not store raw sessions, rejected takes, or recording masters in the runtime audio folder.

### 4. Put approved game-ready files in the runtime folder

The game-ready folder is **`assets/sounds/voices/`**. It has also been created. After selecting a take, cleaning/trimming a copy, and actually converting that copy to OGG, use the current loader's **AI style + event** filename:

```text
assets/sounds/voices/warden_intro.ogg
assets/sounds/voices/storm_effort.ogg
assets/sounds/voices/oath_phase.ogg
```

Current events are `intro`, `phase`, `hurt`, `effort`, and `defeat`. For story bosses, the style IDs are `warden`, `storm`, `illusion`, `colossus`, `mist`, `father`, `guardian`, `dragon`, and `oath`; see the integrated cue table at the end of this document. These differ from full speaker IDs: `gate_warden` becomes `warden`, and `last_oath` becomes `oath` in current runtime filenames.

For immediate playback with matching subtitles, record the lines in the **Integrated offline cue script** table. The longer character scripts above it are candidates for later integration and can have different wording. The current loader does not automatically discover numbered takes or connect every detailed cue in this script. Adding files alone does not implement new triggers or update subtitles. Keep all original takes in the source folder; integration will choose and map the appropriate recordings. Missing recordings never block combat.

## Shared human vocal bank

Record these for human enemies and human bosses. Phonetic examples suggest breath shape, not exact compulsory syllables.

| Cue ID | Sound / example | Performance and variants |
| --- | --- | --- |
| `breath_idle_01` | [Quiet nasal inhale, controlled exhale.] | Three relaxed variants; almost inaudible at distance. |
| `breath_guard_01` | [Held breath released through the nose.] | Three variants of concentration while guarding. |
| `effort_light_01` | “Hnh!” / “Tch!” | Four short, economical slash efforts. |
| `effort_reverse_01` | “Hup!” | Three sharper returning-cut efforts. |
| `effort_heavy_01` | “Hrr—yah!” | Three takes: gather breath, then release on the committed strike. |
| `effort_thrust_01` | “Hah!” | Three narrow, forward-driving exhalations. |
| `effort_spin_01` | [Breath through a turn, ending in a clipped shout.] | Three takes; avoid a theatrical sustained scream. |
| `effort_sweep_01` | “Hyah!” | Three low, forceful efforts. |
| `effort_grab_01` | [Short inhale, strained grunt.] | Two reaching efforts and two exertion sounds on contact. |
| `effort_dash_01` | [Quick displaced breath.] | Three subtle movement efforts; no dialogue on every dash. |
| `block_impact_01` | “Ngh.” | Four bracing reactions; effort, not injury. |
| `deflect_success_01` | “Hmph.” / [Sharp exhale.] | Three restrained acknowledgments, with mostly silent variants. |
| `deflected_01` | “Kh!” | Three startled catches of breath when their attack is turned aside. |
| `pain_light_01` | “Ah!” / “Ngh!” | Four brief involuntary reactions. |
| `pain_heavy_01` | [Deep grunt, breath knocked out.] | Three stronger reactions; do not lengthen the gameplay stun. |
| `special_impact_01` | [Clipped gasp followed by a strained breath.] | Three reactions for the 0.3-second movement lock. |
| `mikiri_received_01` | [Surprised grunt, sharp intake.] | Three reactions to the stopped thrust; distinct from a normal block. |
| `posture_break_01` | [Breath collapses; one knee drops.] | Three takes, 0.4–0.8 seconds. |
| `kneel_breath_01` | [Unsteady inhale and short, trembling exhale.] | Three quiet, separated breaths for the deathblow window. |
| `posture_recover_01` | [Gathers breath, pushes up with a grunt.] | Two takes; determined and shaken. |
| `heart_lost_01` | [Heavy gasp, then a stubborn breath.] | Three surviving-heart reactions. |
| `deathblow_receive_01` | [Abrupt breath cut short, fading exhale.] | Three restrained takes; avoid an extended scream over the finisher. |
| `defeat_final_01` | [Last exhale.] | Two quiet takes and one stronger effort that trails away. |

## Story bosses

### Gate Warden — `gate_warden`

**Voice:** grounded, weathered, practical. A soldier who has repeated an order for too many years. Authority comes from certainty, not constant shouting.

| Cue ID | Trigger | Line / sound and delivery |
| --- | --- | --- |
| `intro_01` | First encounter | “I have orders. You have a blade. Let us settle which carries farther.” [Measured, tired.] |
| `intro_02` | Alternate entrance | “The mountain road begins here. So does your answer.” |
| `rematch_01` | Reflection entrance | “Then we measure your resolve again.” [No surprise or hostility.] |
| `heavy_01` | Heavy commitment | “Stand!” [Single, hard bark.] |
| `thrust_01` | Thrust preparation | “Through!” [Clipped, driving breath.] |
| `grab_01` | Grab preparation | “Here!” [Sudden authority.] |
| `deflect_01` | Rare successful deflect | “Too wide.” [Quiet correction.] |
| `mikiri_received_01` | Player counters thrust | “Well read.” [Forced out between breaths.] |
| `posture_break_01` | Kneels | [A deep “Ngh!”; armor-weighted breath, then silence.] |
| `posture_recover_01` | Window expires | “Still on duty.” [Strained, almost to himself.] |
| `phase_01` | Final-heart phase | “The order stands. So do I.” |
| `player_defeat_01` | Player defeated | “A road is not taken by wanting it.” [Regret rather than celebration.] |
| `defeat_final_01` | Boss defeated | “The gate… is yours.” [Let the last word go with the breath.] |

### Storm Heir — `storm_heir`

**Voice:** young but controlled, carrying grief behind formal discipline. During the final phase, composure frays into short, breathless calls.

| Cue ID | Trigger | Line / sound and delivery |
| --- | --- | --- |
| `intro_01` | First encounter | “They left me the pass, the name, and every debt beneath it.” |
| `intro_02` | Alternate entrance | “If you mean to cross, look at me when you draw.” |
| `rematch_01` | Reflection entrance | “Let us hear what the storm remembers.” |
| `wind_bolt_01` | Ranged attack | “Break!” [Sharp breath; leave the projectile sound clear.] |
| `thrust_01` | Thrust preparation | “Now!” [Urgent, not triumphant.] |
| `deflect_01` | Successful deflect | “Again.” [An impatient whisper.] |
| `pain_heavy_01` | Heavy damage | [A surprised, swallowed cry; tries to regain control.] |
| `mikiri_received_01` | Thrust countered | “You saw it…” [Disbelief.] |
| `posture_break_01` | Kneels | [Breath catches twice; a frustrated exhale.] |
| `posture_recover_01` | Window expires | “I am not finished speaking.” |
| `phase_01` | Final-heart phase | “No name left to protect. Only this.” |
| `player_defeat_01` | Player defeated | “The pass keeps its silence.” [Hollow relief.] |
| `defeat_final_01` | Boss defeated | “Perhaps the debt… ends here.” |

### Hall of Echoes / the Keeper — `hall_of_echoes`

**Voice:** one calm keeper, close and precise. Any echoes are added later; record a clear single voice first. The keeper enjoys misdirection but never becomes a comic trickster.

| Cue ID | Trigger | Line / sound and delivery |
| --- | --- | --- |
| `intro_01` | Enter sealed encounter | “Three lights. One path. Attend to what remains.” |
| `lantern_first_01` | First correct lantern | “A beginning.” [Soft, approving.] |
| `lantern_second_01` | Second correct lantern | “Now leave the echo behind.” |
| `seal_broken_01` | Third lantern; duel begins | “There. You have found someone who can bleed.” |
| `rematch_01` | Reflection entrance | “A remembered path can still mislead.” |
| `spin_01` | Spinning attack | “Turn.” [Low and close.] |
| `deflect_01` | Successful deflect | “That was the echo.” |
| `pain_light_01` | Light damage | [Small startled breath, abruptly controlled.] |
| `posture_break_01` | Kneels | [Breath becomes uncomfortably human and uneven.] |
| `posture_recover_01` | Window expires | “You listened too long.” |
| `phase_01` | Final-heart phase | “No more borrowed shadows.” [Remove the amused tone.] |
| `player_defeat_01` | Player defeated | “Rest. The hall will keep your footsteps.” |
| `defeat_final_01` | Boss defeated | “At last… one voice.” [Barely voiced.] |

### Marsh Colossus — `marsh_colossus`

**Voice:** mostly breath, low exertion and effortful fragments. Retain a trace of a person under the bulk. Words are rare and costly; animalistic sounds should not resemble spoken sentences.

| Cue ID | Trigger | Line / sound and delivery |
| --- | --- | --- |
| `intro_01` | First encounter | “Heavy… road.” [Long breath between words.] |
| `rematch_01` | Reflection entrance | [Recognition rumble, followed by one slow inhale.] |
| `heavy_01` | Heavy windup | [Low gathering groan, then an explosive “HRAH!”] |
| `grab_01` | Grab preparation | “Stay.” [Short, rough and final.] |
| `grab_contact_01` | Grab connects | [Chest-driven exertion; two short pulses.] |
| `deflected_01` | Heavy attack deflected | [A low, startled grunt rather than a roar.] |
| `pain_light_01` | Small hit | [Irritated snort.] |
| `pain_heavy_01` | Large hit | [Deep breath breaks into a short cry.] |
| `posture_break_01` | Kneels | [Air spills out; one strained, sustained breath.] |
| `posture_recover_01` | Window expires | “Up… again.” |
| `phase_01` | Final-heart phase | [Three labored breaths, then a forceful challenge bellow.] |
| `player_defeat_01` | Player defeated | [A long settling exhale; no celebration.] |
| `defeat_final_01` | Boss defeated | “Light… now.” [Almost peaceful.] |

### Mist Sentinel — `mist_sentinel`

**Voice:** clear, quiet, ritual discipline. Use exact consonants and long pauses outside combat. Combat efforts remain brief and physical.

| Cue ID | Trigger | Line / sound and delivery |
| --- | --- | --- |
| `intro_01` | First encounter | “The sanctuary asks for silence. Your blade has interrupted it.” |
| `rematch_01` | Reflection entrance | “Return your attention to the present cut.” |
| `sweep_01` | Sweep preparation | “Low.” [An understated warning, not a tutorial announcement.] |
| `heavy_01` | Heavy commitment | [One clean “Hah!” with no extra breath.] |
| `deflect_01` | Successful deflect | “Settle.” |
| `player_heal_01` | Rare reaction to healing | “Take your breath. Then answer.” [Only in an actual lull.] |
| `pain_light_01` | Hit | [A small involuntary intake, quickly steadied.] |
| `jump_counter_received_01` | Sweep jump-countered | [A sharp broken exhale.] |
| `posture_break_01` | Kneels | [Controlled breathing fails for a moment.] |
| `posture_recover_01` | Window expires | “My watch remains.” |
| `phase_01` | Final-heart phase | “The veil has parted. Look carefully.” |
| `player_defeat_01` | Player defeated | “The sanctuary is quiet again.” [No satisfaction.] |
| `defeat_final_01` | Boss defeated | “Pass… without anger.” |

### Dusk Father — `dusk_father`

**Voice:** intimate, stern and observant. Someone accustomed to correcting another person's mistakes. He becomes quieter when dangerous, not louder. The parental role is a draft characterization, not a finalized relationship to the player.

| Cue ID | Trigger | Line / sound and delivery |
| --- | --- | --- |
| `intro_01` | First encounter | “You kept the stance. I wondered what else you would keep.” |
| `rematch_01` | Reflection entrance | “We have time for one more lesson.” |
| `advancing_01` | Closing attack | “There.” [Recognizes an opening.] |
| `thrust_01` | Thrust preparation | “Answer.” [Firm, low.] |
| `player_heal_01` | Commits to punish a heal | “You looked away.” [Do not play just because the player opens an item menu.] |
| `deflect_01` | Successful deflect | “You warned me with your shoulder.” |
| `mikiri_received_01` | Countered | “Better.” [Reluctant pride.] |
| `pain_heavy_01` | Strong hit | [A breathless grunt, followed by a small disbelieving laugh.] |
| `posture_break_01` | Kneels | [Catches his breath; tries unsuccessfully to hide the strain.] |
| `posture_recover_01` | Window expires | “You still wait for permission.” |
| `phase_01` | Final-heart phase | “Enough instruction. Show me your choice.” |
| `player_defeat_01` | Player defeated | “You were listening to my words, not my blade.” |
| `defeat_final_01` | Boss defeated | “Your next step… is yours.” |

### Bridge Guardian — `bridge_guardian`

**Voice:** steady, direct, neither cruel nor mystical. Short phrases carry across open air. Breath and weight should make the narrow crossing feel physically dangerous.

| Cue ID | Trigger | Line / sound and delivery |
| --- | --- | --- |
| `intro_01` | First encounter | “There is room for one of us to pass.” |
| `rematch_01` | Reflection entrance | “Find your footing.” |
| `thrust_01` | Thrust preparation | “Straight!” [Driving effort.] |
| `sweep_01` | Sweep preparation | “Down!” [Low, forceful.] |
| `block_01` | Rare guarded impact | “Not yet.” |
| `deflect_01` | Successful deflect | [A short, confident exhale.] |
| `mikiri_received_01` | Thrust countered | “Good footing.” [Pained but respectful.] |
| `pain_heavy_01` | Heavy damage | [Bracing grunt; boots scrape before breath returns.] |
| `posture_break_01` | Kneels | [Breath drops out; a quiet “Ah…”] |
| `posture_recover_01` | Window expires | “The crossing holds.” |
| `phase_01` | Final-heart phase | “Then we finish in the space we have.” |
| `player_defeat_01` | Player defeated | “The far bank must wait.” |
| `defeat_final_01` | Boss defeated | “Keep walking.” [Simple and sincere.] |

### Sky Dragon — `sky_dragon`

**Voice:** primarily nonhuman: resonant breath, distant calls and sudden focused cries. Optional spoken lines are a translated voice or narrative layer, not an assumption that the current humanoid proxy is the final design. Record voice and creature layers separately.

| Cue ID | Trigger | Line / sound and delivery |
| --- | --- | --- |
| `intro_call_01` | First appearance | [Low breath grows into a clear, distant ascending call.] |
| `intro_words_01` | Optional translated introduction | “Small bearer. What weight have you brought into the sky?” |
| `rematch_01` | Reflection entrance | [Two answering notes, the second warmer and lower.] |
| `lightning_mark_01` | Lightning area marked | [A short rising whistle; stop before the lightning impact.] |
| `lightning_release_01` | Lightning strikes | [Brief chest resonance under the thunder, not over it.] |
| `spin_01` | Large close attack | [Air pulled inward, then a sharp open-throated call.] |
| `deflected_01` | Attack turned aside | [A surprised, descending harmonic.] |
| `pain_heavy_01` | Strong hit | [Short cry that breaks into an uneven breath.] |
| `posture_break_01` | Vulnerable posture | [Resonance falters; the breath becomes low and close.] |
| `posture_recover_01` | Window expires | [A rebuilding inhalation, followed by one firm note.] |
| `phase_01` | Final-heart phase | “The ground remembers. Will you?” [Optional words; use a challenge call instead if speech is omitted.] |
| `player_defeat_01` | Player defeated | [A distant call that fades into wind.] |
| `defeat_final_01` | Boss defeated | [Long, soft release of breath; no triumphant monster scream.] |

### The Last Oath — `last_oath`

**Voice:** composed, worn down by conviction. This opponent is not enjoying the duel. The final phase should reveal urgency without losing precision.

| Cue ID | Trigger | Line / sound and delivery |
| --- | --- | --- |
| `intro_01` | First encounter | “I kept the promise until it kept me.” |
| `intro_02` | Alternate entrance | “You have crossed every watch before mine. Draw without excuses.” |
| `rematch_01` | Reflection entrance | “No promises this time. Only the cut.” |
| `heavy_01` | Heavy commitment | “Enough.” [Short and decisive.] |
| `thrust_01` | Thrust preparation | [A close, sharp “Hah!”] |
| `sweep_01` | Sweep preparation | “Yield!” [One breath.] |
| `deflect_01` | Successful deflect | “Still certain?” [Use sparingly.] |
| `mikiri_received_01` | Countered thrust | “Then you understand.” [Breathless.] |
| `posture_break_01` | Kneels | [One involuntary gasp; refuses to plead.] |
| `posture_recover_01` | Window expires | “I have not released it.” |
| `phase_01` | Final-heart phase | “Let the last answer be honest.” |
| `player_defeat_01` | Player defeated | “I would have preferred another ending.” |
| `defeat_final_01` | Boss defeated | “Leave the promise… here.” [A small, relieved breath.] |

## Planned optional bosses

These four characters are future encounter candidates. Their lines do not imply that Seasonal Hunts or their rewards are currently implemented.

### Veil Dancer — `veil_dancer`

**Voice:** graceful and attentive, with a lightly amused surface. The amusement falls away after a successful counter. Avoid a constant mocking laugh.

| Cue ID | Trigger | Line / sound and delivery |
| --- | --- | --- |
| `intro_01` | Encounter entrance | “You watched the veil. I was watching your feet.” |
| `rematch_01` | Reflection entrance | “Shall we begin with the step you missed?” |
| `movement_01` | Rare evasive flourish | [A soft, breathy laugh, less than half a second.] |
| `special_01` | Special commitment | “Follow.” [Light, then abruptly focused.] |
| `deflect_01` | Successful deflect | “Too eager.” |
| `counter_received_01` | Player counters | “Ah. There you are.” [Genuine recognition.] |
| `pain_light_01` | Hit | [A small surprised gasp.] |
| `posture_break_01` | Vulnerable posture | [The breath loses its rhythm; no laugh.] |
| `posture_recover_01` | Window expires | “A pause is still a step.” |
| `phase_01` | Escalation | “You have earned my attention.” [Drop the smile.] |
| `player_defeat_01` | Player defeated | “You followed the wrong movement.” |
| `defeat_final_01` | Boss defeated | “So that… is where you were looking.” |

### Twin Beasts — `twin_beasts`

**Voices:** two distinct animals. **A** has a low, rough chest voice; **B** is higher, quicker and more breath-driven. No human dialogue. Their relationship should be audible through calls, answers and distress.

| Cue ID | Trigger | Vocal direction |
| --- | --- | --- |
| `a_intro_01` | First beast appears | [Low territorial rumble that ends in a short bark.] |
| `b_intro_01` | Second beast answers | [Two quick answering calls, from a separate position.] |
| `a_attack_01` | Heavy attack | [Weighty grunt into a short bellow.] |
| `b_attack_01` | Fast attack | [Sharp double exhale and clipped snarl.] |
| `a_guard_01` | Braces or evades | [Deep snort; steady breathing.] |
| `b_guard_01` | Braces or evades | [Short warning chatter.] |
| `a_pain_01` | A hit | [A low, involuntary bark; three strengths.] |
| `b_pain_01` | B hit | [A brief yelp, quickly caught; three strengths.] |
| `a_posture_01` | A vulnerable | [Low groan, then an uneven breath.] |
| `b_posture_01` | B vulnerable | [Short distressed call followed by panting.] |
| `partner_call_01` | Partner falls | [One searching call, wait, then a strained answer or silence.] |
| `survivor_phase_01` | Survivor escalates | [Distress hardens into a challenge cry; no celebratory roar.] |
| `recover_01` | Vulnerability ends | [A forceful breath through the nose; separate A/B takes.] |
| `defeat_final_01` | Last beast falls | [Soft, tiring exhale; separate A/B takes.] |

### Memory of the Father — `father_memory`

**Voice:** warmer and less guarded than Dusk Father, but still demanding. A remembered teacher rather than the living opponent's resentment. This relationship is a narrative proposal.

| Cue ID | Trigger | Line / sound and delivery |
| --- | --- | --- |
| `intro_01` | Encounter entrance | “Set down what happened afterward. Meet me as you are.” |
| `rematch_01` | Reflection entrance | “Some lessons are worth returning to.” |
| `heavy_01` | Heavy commitment | “Commit.” [A clear command, not a lecture.] |
| `thrust_01` | Thrust preparation | [Short, steady exhale.] |
| `deflect_01` | Successful deflect | “Your breath arrived before your blade.” |
| `counter_received_01` | Player counters | “Yes. Keep that.” [Unhidden approval.] |
| `pain_heavy_01` | Heavy damage | [A strong grunt, then an almost pleased breath.] |
| `posture_break_01` | Vulnerable posture | “Good…” [Only if it fits; otherwise a breathless grunt.] |
| `posture_recover_01` | Window expires | “Do not soften the ending for me.” |
| `phase_01` | Escalation | “Now make the lesson your own.” |
| `player_defeat_01` | Player defeated | “Begin again. Remember what moved first.” |
| `defeat_final_01` | Boss defeated | “There is nothing more… I need to give you.” |

### Ash Demon — `ash_demon`

**Voice:** breath, grief and effort, with occasional recognizable fragments. Record the human fragment and the large creature layer separately. Let quiet moments carry the tragedy.

| Cue ID | Trigger | Line / sound and delivery |
| --- | --- | --- |
| `intro_01` | Encounter entrance | “Don't… come nearer.” [A warning, not a threat.] |
| `idle_01` | Distant lull | [Ash-dry breathing, then a tired low groan.] |
| `attack_light_01` | Fast strike | [A sudden cry, quickly cut off.] |
| `attack_heavy_01` | Large attack | [A deep effort builds, breaks, then releases.] |
| `special_01` | Large hazard preparation | “Away!” [Human voice briefly surfaces.] |
| `pain_light_01` | Small hit | [Irritated, breathy grunt.] |
| `pain_heavy_01` | Strong hit | [A clear human cry under the larger resonance.] |
| `posture_break_01` | Vulnerable posture | [Breath shudders; the creature layer falls quiet.] |
| `posture_recover_01` | Window expires | “The smoke… won't leave.” |
| `phase_01` | Escalation | [A strained scream that collapses into exhausted breathing.] |
| `player_defeat_01` | Player defeated | “I warned you.” [Small and devastated.] |
| `defeat_final_01` | Boss defeated | “I can… breathe.” [Unforced, relieved.] |

## Regular enemies

For recurring enemies, use at least two voice variations where possible. Regional Road Keepers and reinforcements should inherit the appropriate archetype voice rather than a boss's personal dialogue.

### Gate Swordsman — `gate_swordsman` / AI `novice`

**Voice:** nervous discipline. Tries to sound more certain than they feel.

| Cue ID | Trigger | Line / sound |
| --- | --- | --- |
| `notice_01` | Sees player | “Stop there. I mean it.” |
| `notice_02` | Alternate | “That road is closed.” |
| `attack_01` | Occasional commitment | “Back!” |
| `block_01` | Guarded impact | [Startled “Ngh!”; relief that the block held.] |
| `deflected_01` | Attack parried | “What—?” [Cut short.] |
| `posture_break_01` | Kneels | “Wait—” [Use rarely; alternate with a gasp.] |
| `recover_01` | Stands | “I can still stand.” |
| `defeat_01` | Defeated | [One short cry, then a tiring breath.] |

### Reed Scout — `reed_scout` / AI `scout`

**Voice:** alert, light-footed, practical. Wants to survive and report back.

| Cue ID | Trigger | Line / sound |
| --- | --- | --- |
| `notice_01` | Sees player | “Movement on the path!” |
| `notice_02` | Alternate | “I saw you before the reeds moved.” |
| `advance_01` | Closing attack | “Here!” |
| `retreat_01` | Rare defensive retreat | “Keep your distance.” |
| `block_01` | Guarded impact | [Quick bracing exhale.] |
| `pain_01` | Hit | [Brief, high startled grunt.] |
| `posture_break_01` | Kneels | [A sharp gasp, then rushed breathing.] |
| `recover_01` | Stands | “Still watching.” |
| `defeat_01` | Defeated | “The path…” [Fades without finishing.] |

### Court Sentinel — `court_sentinel` / AI `sentinel`

**Voice:** formal, calm, drilled. Makes few unnecessary sounds.

| Cue ID | Trigger | Line / sound |
| --- | --- | --- |
| `notice_01` | Sees player | “Your passage has not been granted.” |
| `notice_02` | Alternate | “Leave your weapon, or use it.” |
| `heavy_01` | Heavy commitment | [One disciplined “Hah!”] |
| `deflect_01` | Successful parry | “Poor measure.” |
| `block_01` | Guarded impact | [Low, controlled grunt.] |
| `posture_break_01` | Kneels | [An involuntary breath interrupts the otherwise steady rhythm.] |
| `recover_01` | Stands | “I resume my watch.” |
| `defeat_01` | Defeated | “The court… is open.” |

### Thrust Hunter — `thrust_hunter` / AI `hunter`

**Voice:** economical and predatory, focused on distance and timing. No exaggerated snarling.

| Cue ID | Trigger | Line / sound |
| --- | --- | --- |
| `notice_01` | Sees player | “Just one step closer.” |
| `notice_02` | Alternate | “I have your distance.” |
| `thrust_01` | Thrust preparation | “There!” |
| `thrust_02` | Alternate effort | [A narrow, sharp exhale.] |
| `mikiri_received_01` | Countered | “Too close—” [Breath forced out.] |
| `pain_01` | Hit | [Clipped irritated grunt.] |
| `posture_break_01` | Kneels | [A surprised gasp; tries to keep looking up.] |
| `recover_01` | Stands | “Measure again.” |
| `defeat_01` | Defeated | [Short exhale, followed by silence.] |

### Elite Duelist — `elite_duelist` / AI `elite`

**Voice:** practiced confidence. Respect appears only after the player earns it.

| Cue ID | Trigger | Line / sound |
| --- | --- | --- |
| `notice_01` | Sees player | “Keep your eyes on the blade.” |
| `notice_02` | Alternate | “Let us see what the road has taught you.” |
| `deflect_01` | Successful parry | “Predictable.” |
| `sweep_01` | Sweep preparation | [A low, hard exertion.] |
| `grab_01` | Grab preparation | “Caught!” [The call expresses intent, not guaranteed contact.] |
| `counter_received_01` | Player counters | “Good.” [Unexpectedly sincere.] |
| `posture_break_01` | Kneels | [A frustrated exhale through clenched teeth.] |
| `recover_01` | Stands | “You had your opening.” |
| `defeat_01` | Defeated | “A clean answer.” |

### Violet Shadow — `violet_shadow` / AI `shinobi`

**Voice:** low and close. Effort is audible; words are scarce. Avoid a whisper so airy that it disappears under combat sounds.

| Cue ID | Trigger | Line / sound |
| --- | --- | --- |
| `notice_01` | Reveals presence | “Wrong path.” |
| `notice_02` | Alternate | “You were followed.” |
| `advance_01` | Closing attack | [Short nasal exhale.] |
| `spin_01` | Spinning special | [A quick inhale and a tight “Hah!”] |
| `deflect_01` | Successful parry | [One dismissive exhale.] |
| `pain_01` | Hit | [Suppressed grunt, almost caught in the throat.] |
| `posture_break_01` | Kneels | [Breath escapes despite an effort to stay silent.] |
| `recover_01` | Stands | “Not yet.” |
| `defeat_01` | Defeated | [Small, final breath; no speech.] |

### Road Keepers and reinforcements — `road_keeper`

**Coverage:** later regional Road Keepers using `sentinel` or `elite`, generic reinforcements, and non-boss `guardian` opponents. Use the matching combat efforts above; reserve Bridge Guardian's personal lines for the actual boss.

| Cue ID | Trigger | Line / sound |
| --- | --- | --- |
| `notice_01` | Notices player | “Someone's on the road.” |
| `notice_02` | Guards a route | “You've come far enough.” |
| `reinforcement_01` | Enters next wave | “You haven't cleared this road.” |
| `reinforcement_02` | Alternate wave entrance | “I'll take the watch.” |
| `reinforcement_03` | Sees a previous opponent fall | “Then it falls to me.” |
| `deflect_01` | Successful parry | “Try another way.” |
| `posture_break_01` | Kneels | [A rough gasp, followed by two short breaths.] |
| `recover_01` | Stands | “Still here.” |
| `player_defeat_01` | Player defeated | “That is far enough.” [Wary relief.] |
| `defeat_01` | Defeated | [One restrained grunt and a long exhale.] |

### Practice Swordsman and training bot — `practice_swordsman`

**Coverage:** Test/offline `balanced` opponents and the guided `training` bot. A patient sparring-partner voice, clearly separated from story enemies. Tutorial instructions remain readable even if dialogue is muted.

| Cue ID | Trigger | Line / sound |
| --- | --- | --- |
| `intro_01` | Practice starts | “Take your stance. We begin when you're ready.” |
| `slash_lesson_01` | Slash lesson begins | “A short cut. Then return to guard.” |
| `deflect_lesson_01` | Deflect lesson begins | “Watch the commitment. Meet the blade.” |
| `mikiri_lesson_01` | Thrust lesson begins | “Wait for the point to come forward.” |
| `sweep_lesson_01` | Sweep lesson begins | “Clear the sweep. Then come down with purpose.” |
| `success_01` | Lesson completed | “That is the timing.” |
| `success_02` | Alternate | “Keep that feeling.” |
| `mistake_01` | Failed attempt, after a lull | “Again. There is room to learn.” |
| `posture_break_01` | Kneels | [A controlled grunt; leaves the finish prompt clear.] |
| `recover_01` | Window expires | “An opening must be used.” |
| `complete_01` | Training complete | “Carry the lesson with you.” |

## Creature enemies

### Mountain Hound — `mountain_hound` / AI `hound`

No human dialogue. Use a grounded animal performance; not every sound is an angry bark. Creature work can be recorded or assembled from suitable original/licensed recordings later.

| Cue ID | Trigger | Vocal direction |
| --- | --- | --- |
| `idle_01` | Quiet idle | [Soft pant, sniff, short exhale.] Three separated variations. |
| `notice_01` | Detects player | [One short warning bark, then a low growl.] |
| `approach_01` | Closes distance | [Controlled growl on the breath.] |
| `bite_01` | Bite commitment | [Short bark or snarl timed to the lunge.] Four variants. |
| `evade_01` | Defensive movement | [Quick huff through the nose.] |
| `pain_01` | Hit | [Brief yelp.] Three strengths, without an extended distress loop. |
| `posture_break_01` | Crouches vulnerable | [Sharp exhale, then uneven panting.] |
| `recover_01` | Recovers | [Low warning growl, breath steadies.] |
| `defeat_01` | Defeated | [Short falling whine and exhale.] Keep restrained. |

### Watch Rooster — `watch_rooster` / AI `rooster`

No human dialogue. Alert and territorial; avoid turning every encounter into a loud repeated crow.

| Cue ID | Trigger | Vocal direction |
| --- | --- | --- |
| `idle_01` | Quiet idle | [Soft clucks and low throat notes.] Three variants. |
| `notice_01` | Detects player | [Short warning cackle, clipped before it becomes a full crow.] |
| `challenge_01` | Rare encounter entrance | [One territorial crow.] Once per encounter at most. |
| `peck_01` | Peck commitment | [Sharp cluck and a quick hiss of breath.] Four variants. |
| `evade_01` | Defensive movement | [Two short, unsettled clucks.] |
| `pain_01` | Hit | [Brief startled squawk.] Three strengths. |
| `posture_break_01` | Crouches vulnerable | [Low fluttering throat sound, then quick breathing.] |
| `recover_01` | Recovers | [One stubborn, abrupt cluck.] |
| `defeat_01` | Defeated | [Short descending squawk, then breath.] |

Wingbeats, feet, feathers, jaw snaps, armor, cloth and weapon impacts belong in separate effects layers, not baked into the voice recording.

## Optional player vocal bank — `player`

Use sparingly so the player has a physical presence without narrating every action. Record variants that fit the chosen player voice; these lines do not establish a named protagonist or a fixed gender.

| Cue ID | Trigger | Line / sound |
| --- | --- | --- |
| `effort_light_01` | Slash | [Short “Hnh!”] Four variants. |
| `effort_thrust_01` | Charged thrust release | [Held breath releases into “Hah!”] Three variants. |
| `effort_jump_01` | Jump | [Brief exertion.] Three variants; do not play on every small landing. |
| `block_01` | Guarded impact | [Bracing grunt.] Four variants. |
| `pain_special_01` | Special connects | [Clipped gasp.] Fit the initial 0.3-second lock. |
| `posture_break_01` | Player stagger | [Breath knocked out, strained attempt to recover.] |
| `heal_01` | Successful flask use | [Drink and recovering exhale as separate takes.] |
| `deathblow_01` | Finisher commitment | [One focused effort on the cut, then controlled breathing.] |
| `victory_01` | Quiet post-fight moment | “The road is still there.” [Optional; rare.] |
| `defeat_01` | Player defeated | [Tiring breath, restrained vocal reaction.] |

## Ambient exchanges and encounter texture

These are optional future ambient/scripted moments. Only use a conversation when both speakers are actually present. Current sequential reinforcement waves should use the entrance barks above, not pretend that an absent squad is talking.

| Situation | Speaker A | Speaker B / response |
| --- | --- | --- |
| Two guards before detection | “Anything from the upper pass?” | “Only wind. Keep watching.” |
| Tired road watch | “Your turn to check the lanterns.” | “I checked them. They haven't learned to walk.” |
| Uncertain distant noise | “Was that on the path?” | “Listen before you call it.” |
| A quiet court | “You keep counting the steps.” | “It gives the silence an end.” |
| Before a difficult watch | “How long do we hold?” | “Until someone brings another order.” |
| A respectful post-fight reaction | “They read that cut.” | “Then change the cut.” |

Other useful texture: a guard adjusts a breath before raising their weapon; a wounded enemy tries to steady their breathing; a confident duelist goes quiet after being countered; a creature sniffs before it sees the player. Silence after a defeat should be allowed to last.

## Playback direction for future integration

These are proposed audio rules, not implemented behavior in this document.

- **Priorities:** danger warnings and important impact cues stay audible. Limit ordinary barks to one nearby speaker at a time. A posture-break gasp may interrupt an idle line; a long taunt must never cover the deathblow opportunity.
- **Density:** use nonverbal effort on roughly 25–40% of ordinary attacks; a spoken combat bark no more often than about every 8–12 seconds. Start conservatively and listen during real fights.
- **Variation:** avoid the immediately previous take. Use several light-effort and pain variants before adding more elaborate dialogue.
- **Context:** play a counter reaction only after the counter actually succeeds; play a heal-punish line only when the enemy commits to that response. Attack calls signal intent, not a guaranteed hit.
- **State changes:** stop queued attack speech when a posture break, heart loss, deathblow or final defeat makes it inappropriate. A still-active armored special may continue its effort sound through an ordinary hit.
- **Deathblow window:** prefer one short gasp and quiet breathing during the three-second kneel. Do not play a full recovery line unless the window really expires. Do not automatically play a surviving-heart line after a final defeat.
- **Replay modes:** use the shorter rematch introduction. Skip or shorten long first-encounter speeches after a retry, and avoid story-clear dialogue on every Reflection/Trial victory.
- **Mix:** route speech/vocals separately from effects and themes when integrated. Lower music modestly during important dialogue, while preserving readable warning and blade sounds.
- **Access:** subtitle spoken dialogue and important translated creature speech. Do not rely on a shout alone to communicate a thrust, sweep, grab, or deathblow opportunity.
- **Initial recording pass:** prioritize the shared combat efforts, each boss's introduction/phase/defeat, posture-break/recovery vocals, regular-enemy detection barks, and creature calls. Add optional ambient exchanges after combat readability is confirmed.

## Integrated offline cue script

The following lines now have gameplay subtitle triggers. Recordings are optional: missing files never pause combat. Put optional OGG recordings at `assets/sounds/voices/<style>_<event>.ogg`. Events are `intro`, `phase`, `hurt`, `effort`, `defeat`. General vocal captions use an eight-second cooldown; introductions, phase changes and defeat take priority.

| Style | Intro | Phase |
| --- | --- | --- |
| warden | This gate opens for no coward. | Then face the weight of my oath. |
| storm | Listen. The wind warns you once. | Keep pace with the storm. |
| illusion | Which shadow will you trust? | You have only lifted one veil. |
| colossus | Turn back. This ground is mine. | I will bury your resolve. |
| mist | Be still. Your blade speaks too soon. | Now find me between the cuts. |
| father | Show me what you have learned. | No more gentle lessons. |
| guardian | One bridge. One survivor. | There is nowhere left to retreat. |
| dragon | The mountain has heard your challenge. | The sky answers. |
| oath | One promise remains between us. | Let this be our last dawn. |
