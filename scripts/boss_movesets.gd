class_name BossMovesets
extends RefCounted

# Separate editable phase phrases; use existing validated combat animations.
const PROFILES := {
  "warden": {
    "phase1": [
      "overhead_cut",
      "cross_cut",
      "heavy",
      "light_reverse",
      "rising_cut",
      "double_cut"
    ],
    "phase2": [
      "heavy",
      "advancing",
      "overhead_cut",
      "double_cut",
      "cross_cut",
      "rising_cut"
    ],
    "special1": [
      "thrust",
      "grab"
    ],
    "special2": [
      "sweep",
      "grab"
    ],
    "defense2": 0.6
  },
  "storm": {
    "phase1": [
      "advancing",
      "light_reverse",
      "rising_cut",
      "cross_cut",
      "retreat",
      "double_cut"
    ],
    "phase2": [
      "double_cut",
      "advancing",
      "cross_cut",
      "overhead_cut",
      "retreat",
      "light_reverse"
    ],
    "special1": [
      "thrust",
      "sweep"
    ],
    "special2": [
      "thrust",
      "spin"
    ],
    "defense2": 0.45
  },
  "illusion": {
    "phase1": [
      "retreat",
      "cross_cut",
      "rising_cut",
      "light",
      "advancing",
      "double_cut"
    ],
    "phase2": [
      "retreat",
      "double_cut",
      "advancing",
      "light_reverse",
      "rising_cut",
      "cross_cut"
    ],
    "special1": [
      "spin",
      "thrust"
    ],
    "special2": [
      "sweep",
      "spin"
    ],
    "defense2": 0.65
  },
  "colossus": {
    "phase1": [
      "heavy",
      "overhead_cut",
      "cross_cut",
      "light_reverse",
      "rising_cut",
      "double_cut"
    ],
    "phase2": [
      "heavy",
      "advancing",
      "overhead_cut",
      "cross_cut",
      "double_cut",
      "light_reverse"
    ],
    "special1": [
      "grab",
      "sweep"
    ],
    "special2": [
      "grab",
      "sweep"
    ],
    "defense2": 0.4
  },
  "mist": {
    "phase1": [
      "light_reverse",
      "cross_cut",
      "retreat",
      "rising_cut",
      "double_cut",
      "light"
    ],
    "phase2": [
      "retreat",
      "double_cut",
      "rising_cut",
      "advancing",
      "cross_cut",
      "overhead_cut"
    ],
    "special1": [
      "sweep",
      "thrust"
    ],
    "special2": [
      "sweep",
      "spin"
    ],
    "defense2": 0.7
  },
  "father": {
    "phase1": [
      "cross_cut",
      "retreat",
      "overhead_cut",
      "double_cut",
      "rising_cut",
      "advancing"
    ],
    "phase2": [
      "advancing",
      "double_cut",
      "retreat",
      "heavy",
      "cross_cut",
      "overhead_cut"
    ],
    "special1": [
      "thrust",
      "sweep"
    ],
    "special2": [
      "thrust",
      "grab"
    ],
    "defense2": 0.6
  },
  "guardian": {
    "phase1": [
      "overhead_cut",
      "light_reverse",
      "heavy",
      "cross_cut",
      "rising_cut",
      "retreat"
    ],
    "phase2": [
      "advancing",
      "heavy",
      "double_cut",
      "cross_cut",
      "retreat",
      "overhead_cut"
    ],
    "special1": [
      "sweep",
      "thrust"
    ],
    "special2": [
      "thrust",
      "sweep"
    ],
    "defense2": 0.65
  },
  "dragon": {
    "phase1": [
      "rising_cut",
      "retreat",
      "overhead_cut",
      "cross_cut",
      "advancing",
      "light_reverse"
    ],
    "phase2": [
      "advancing",
      "double_cut",
      "overhead_cut",
      "retreat",
      "cross_cut",
      "rising_cut"
    ],
    "special1": [
      "spin",
      "thrust"
    ],
    "special2": [
      "sweep",
      "spin"
    ],
    "defense2": 0.4
  },
  "oath": {
    "phase1": [
      "cross_cut",
      "double_cut",
      "overhead_cut",
      "retreat",
      "rising_cut",
      "advancing"
    ],
    "phase2": [
      "double_cut",
      "heavy",
      "advancing",
      "light_reverse",
      "cross_cut",
      "retreat"
    ],
    "special1": [
      "thrust",
      "sweep"
    ],
    "special2": [
      "grab",
      "spin"
    ],
    "defense2": 0.55
  },
  "veil": {
    "phase1": [
      "overhead_cut",
      "cross_cut",
      "advancing",
      "rising_cut",
      "double_cut",
      "retreat"
    ],
    "phase2": [
      "retreat",
      "rising_cut",
      "double_cut",
      "light",
      "light_reverse",
      "cross_cut"
    ],
    "special1": [
      "sweep",
      "thrust"
    ],
    "special2": [
      "sweep",
      "spin"
    ],
    "defense2": 0.7
  },
  "memory": {
    "phase1": [
      "overhead_cut",
      "cross_cut",
      "heavy",
      "retreat",
      "double_cut",
      "advancing"
    ],
    "phase2": [
      "overhead_cut",
      "double_cut",
      "rising_cut",
      "advancing",
      "cross_cut",
      "retreat"
    ],
    "special1": [
      "thrust",
      "sweep"
    ],
    "special2": [
      "thrust",
      "grab"
    ],
    "defense2": 0.6
  },
  "demon": {
    "phase1": [
      "light_reverse",
      "double_cut",
      "cross_cut",
      "overhead_cut",
      "advancing",
      "heavy"
    ],
    "phase2": [
      "cross_cut",
      "light_reverse",
      "rising_cut",
      "double_cut",
      "heavy",
      "overhead_cut"
    ],
    "special1": [
      "grab",
      "sweep"
    ],
    "special2": [
      "grab",
      "sweep"
    ],
    "defense2": 0.4
  }
}

static func phase(actor: Fighter) -> int:
	# Keep two weapon-pool indices; Last Oath enters polearm on its second life.
	if actor.ai_style == "oath": return 2 if actor.hearts <= 2 else 1
	return 2 if actor.hearts <= 1 else 1

static func encounter_phase(actor: Fighter) -> int:
	return clampi(4-actor.hearts,1,3) if actor.ai_style=="oath" else phase(actor)
