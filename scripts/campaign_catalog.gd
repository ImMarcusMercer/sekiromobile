class_name CampaignCatalog
extends RefCounted

# First offline block. Geometry and fighters are still prototype art.
const FIRST_BLOCK := [
	{"id": 1, "title": "Timber Gate", "arena": 0, "enemy": "Gate Swordsman", "style": "novice", "goal": "Defeat the gate swordsman. Practice quick slashes.", "credits": 20, "boss": ""},
	{"id": 2, "title": "Reed Crossing", "arena": 1, "enemy": "Reed Scout", "style": "scout", "goal": "Defeat the scout. Dash and control your distance.", "credits": 25, "boss": ""},
	{"id": 3, "title": "Stillwater Court", "arena": 2, "enemy": "Court Sentinel", "style": "sentinel", "goal": "Defeat the sentinel. Deflect its heavy strikes.", "credits": 30, "boss": ""},
	{"id": 4, "title": "Windworn Lookout", "arena": 1, "enemy": "Thrust Hunter", "style": "hunter", "goal": "Defeat the hunter. Read the thrust warning.", "credits": 35, "boss": ""},
	{"id": 5, "title": "Ember Watch", "arena": 0, "enemy": "Elite Duelist", "style": "elite", "goal": "Defeat the elite. Mix attacks, guard and movement.", "credits": 40, "boss": ""},
	{"id": 6, "title": "Gate Warden", "arena": 0, "enemy": "Gate Warden", "style": "warden", "goal": "Defeat the Gate Warden to unlock its Reflection.", "credits": 60, "boss": "gate_warden"},
]

const CHAPTERS := [
	{"name": "Timber Gate", "boss": "gate_warden", "title": "Gate Warden", "style": "warden", "arena": 0, "lore": "The gate falls silent. A path into the mountain opens."},
	{"name": "Storm Pass", "boss": "storm_heir", "title": "Storm Heir", "style": "storm", "arena": 3, "lore": "A broken oath carries farther than thunder."},
	{"name": "Echo Monastery", "boss": "hall_of_echoes", "title": "Hall of Echoes", "style": "illusion", "arena": 4, "lore": "Follow the lanterns. The true keeper casts one shadow."},
	{"name": "Sunken Marsh", "boss": "marsh_colossus", "title": "Marsh Colossus", "style": "colossus", "arena": 1, "lore": "The marsh remembers every footstep it has swallowed."},
	{"name": "Veiled Sanctuary", "boss": "mist_sentinel", "title": "Mist Sentinel", "style": "mist", "arena": 2, "lore": "Patience parts the veil where strength cannot."},
	{"name": "Dusk Estate", "boss": "dusk_father", "title": "Dusk Father", "style": "father", "arena": 4, "lore": "The last lesson is knowing when to let the blade rest."},
	{"name": "Broken Crossing", "boss": "bridge_guardian", "title": "Bridge Guardian", "style": "guardian", "arena": 3, "lore": "No toll remains but the courage to cross."},
	{"name": "Skyward Steps", "boss": "sky_dragon", "title": "Sky Dragon", "style": "dragon", "arena": 2, "lore": "Watch the ground when the heavens begin to speak."},
	{"name": "Last Dawn", "boss": "last_oath", "title": "The Last Oath", "style": "oath", "arena": 0, "lore": "At dawn, choose which promise deserves to survive."},
]
const OPTIONAL := {
  "veil_dancer": {
    "id": 101,
    "title": "Veil Dancer",
    "enemy": "Veil Dancer",
    "style": "veil",
    "arena": 4,
    "goal": "Defeat the dancer. Punish the retreat before the next turn.",
    "credits": 0,
    "boss": "veil_dancer"
  },
  "twin_beasts": {
    "id": 102,
    "title": "Twin Beasts",
    "enemy": "First Beast",
    "style": "hound",
    "arena": 1,
    "goal": "Defeat both beasts in sequence without replenishing supplies.",
    "credits": 0,
    "boss": "twin_beasts",
    "waves": [
      "hound",
      "hound"
    ]
  },
  "father_memory": {
    "id": 103,
    "title": "Memory of the Father",
    "enemy": "Memory of the Father",
    "style": "memory",
    "arena": 2,
    "goal": "Defeat the memory. Do not heal inside its reach.",
    "credits": 0,
    "boss": "father_memory"
  },
  "ash_demon": {
    "id": 104,
    "title": "Ash Demon",
    "enemy": "Ash Demon",
    "style": "demon",
    "arena": 0,
    "goal": "Defeat the demon. Evade grabs and jump the sweep.",
    "credits": 0,
    "boss": "ash_demon"
  }
}
static var STAGES: Array = build_catalog()

static func build_catalog() -> Array:
	var result: Array = FIRST_BLOCK.duplicate(true)
	for chapter in range(1, 9):
		var region: Dictionary = CHAPTERS[chapter]
		for local_stage in range(1, 7):
			var id := chapter * 6 + local_stage
			var boss_stage := local_stage == 6
			var style: String = ["hound", "rooster", "sentinel", "shinobi", "elite"][mini(local_stage - 1, 4)] if not boss_stage else str(region.style)
			var title := str(region.title) if boss_stage else "%s / %s" % [region.name, ["Hunting Path", "Watch Yard", "Lantern Seal", "Hidden Blade", "Last Watch"][local_stage - 1]]
			var objective := "lanterns" if local_stage == 3 or region.boss == "hall_of_echoes" and boss_stage else "duel"
			var goal := "Touch the three lanterns in order, then defeat the keeper." if objective == "lanterns" else ("Defeat %s. Watch for the final-heart phase." % region.title if boss_stage else "Clear the path. Read the opponent's attacks and preserve your supplies.")
			result.append({"id": id, "title": title, "arena": region.arena if boss_stage else (chapter + local_stage - 1) % 5, "enemy": region.title if boss_stage else {"hound": "Mountain Hound", "rooster": "Watch Rooster", "shinobi": "Violet Shadow"}.get(style, "Road Keeper"), "style": style, "goal": goal, "credits": 60 + chapter * 10 if boss_stage else 20 + chapter * 5 + local_stage * 5, "boss": region.boss if boss_stage else "", "objective": objective, "chapter": chapter + 1, "lore": region.lore})
			var waves: Array[String] = [style]
			if not boss_stage and local_stage >= 4: waves.append("elite" if local_stage == 4 else "shinobi")
			if not boss_stage and local_stage == 5 and chapter >= 5: waves.append("guardian")
			result[-1]["waves"] = waves
			if not boss_stage and local_stage == 4:
				result[-1]["bell"] = true
				result[-1]["goal"] += " Touch the bronze bell once to disrupt enemy posture."
	return result

static func stage(id: int) -> Dictionary:
	for entry in STAGES:
		if entry.id == id: return entry.duplicate(true)
	return {}

static func boss(id: String) -> Dictionary:
	if OPTIONAL.has(id): return OPTIONAL[id].duplicate(true)
	for entry in STAGES:
		if entry.boss == id: return entry.duplicate(true)
	return {}
