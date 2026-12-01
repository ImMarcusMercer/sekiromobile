class_name BossMoveCatalog
extends RefCounted

# Named phrases reuse the existing authoritative attack profiles. Perilous
# branches require an unused special-choice reservation from EnemyBrain.
const BASE_MOVES := {
  "warden_gatebreaker": {
    "name": "Gatebreaker Cadence",
    "style": "warden",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 8.0,
    "recovery": 0.75,
    "orbit": 0.0,
    "steps": [
      {
        "attack": "overhead_cut",
        "delay": 0.0
      },
      {
        "attack": "cross_cut",
        "delay": 0.0
      },
      {
        "attack": "heavy",
        "delay": 0.22
      }
    ]
  },
  "warden_iron_circuit": {
    "name": "Iron Circuit",
    "style": "warden",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 6.0,
    "recovery": 0.5,
    "orbit": -0.25,
    "steps": [
      {
        "attack": "cross_cut",
        "delay": 0.0
      },
      {
        "attack": "rising_cut",
        "delay": 0.08
      }
    ]
  },
  "warden_last_gate_heavy": {
    "name": "Last-Gate Advance",
    "style": "warden",
    "phase": 2,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 1.0,
    "orbit": 0.0,
    "steps": [
      {
        "attack": "advancing",
        "delay": 0.0
      },
      {
        "attack": "advancing",
        "delay": 0.12
      },
      {
        "attack": "heavy",
        "delay": 0.22
      }
    ]
  },
  "warden_gate_line_charge": {
    "name": "Gate-Line Charge",
    "style": "warden",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.9,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "thrust",
        "delay": 0,
        "tell": 0.85
      }
    ]
  },
  "warden_low_barricade": {
    "name": "Low Barricade",
    "style": "warden",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.65,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "sweep",
        "delay": 0,
        "tell": 0.7
      }
    ]
  },
  "warden_broken_parry_retort": {
    "name": "Broken-Parry Retort",
    "style": "warden",
    "phase": 2,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 0.65,
    "orbit": 0,
    "condition": "deflected",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "overhead_cut",
        "delay": 0.22,
        "tell": 0.48
      }
    ]
  },
  "warden_last_gate_thrust": {
    "name": "Warden Last Gate Thrust",
    "style": "warden",
    "phase": 2,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 1.0,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "advancing",
        "delay": 0,
        "tell": 0.55
      },
      {
        "attack": "advancing",
        "delay": 0.12,
        "tell": 0.55
      },
      {
        "attack": "thrust",
        "delay": 0.22,
        "tell": 0.85
      }
    ]
  },
  "storm_heirs_seven_beats": {
    "name": "Heir\u2019s Seven Beats",
    "style": "storm",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 0.55,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "double_cut",
        "delay": 0
      },
      {
        "attack": "cross_cut",
        "delay": 0
      },
      {
        "attack": "rising_cut",
        "delay": 0
      },
      {
        "attack": "light",
        "delay": 0
      },
      {
        "attack": "light_reverse",
        "delay": 0.3
      }
    ]
  },
  "storm_storm_piercer": {
    "name": "Storm-Piercer",
    "style": "storm",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.75,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "thrust",
        "delay": 0,
        "tell": 0.7
      }
    ]
  },
  "storm_falling_crest": {
    "name": "Falling Crest",
    "style": "storm",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.7,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "aerial",
        "delay": 0,
        "tell": 0.58
      },
      {
        "attack": "sweep",
        "delay": 0.15,
        "tell": 0.52
      }
    ]
  },
  "colossus_reed_cage_grasp": {
    "name": "Reed-Cage Grasp",
    "style": "colossus",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 1.1,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "grab",
        "delay": 0,
        "tell": 0.85
      }
    ]
  },
  "colossus_mire_roller": {
    "name": "Mire-Roller",
    "style": "colossus",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 1,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "sweep",
        "delay": 0,
        "tell": 0.9
      }
    ]
  },
  "colossus_sunken_blade_dirge": {
    "name": "Sunken Blade Dirge",
    "style": "colossus",
    "phase": 2,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 1.3,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "cross_cut",
        "delay": 0,
        "tell": 0.78
      },
      {
        "attack": "rising_cut",
        "delay": 0
      },
      {
        "attack": "overhead_cut",
        "delay": 0.35,
        "tell": 0.65
      }
    ]
  },
  "mist_veiled_measure": {
    "name": "Veiled Measure",
    "style": "mist",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 0.55,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "light",
        "delay": 0,
        "tell": 0.65
      },
      {
        "attack": "light_reverse",
        "delay": 0
      },
      {
        "attack": "cross_cut",
        "delay": 0
      },
      {
        "attack": "light_reverse",
        "delay": 0.28,
        "tell": 0.45
      }
    ]
  },
  "mist_low_moon_passage": {
    "name": "Low-Moon Passage",
    "style": "mist",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.7,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "sweep",
        "delay": 0,
        "tell": 0.76
      }
    ]
  },
  "mist_needle_through_fog": {
    "name": "Needle Through Fog",
    "style": "mist",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.8,
    "orbit": 0.2,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "thrust",
        "delay": 0,
        "tell": 0.9
      }
    ]
  },
  "mist_processional_retreat": {
    "name": "Processional Retreat",
    "style": "mist",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 0.7,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "rising_cut",
        "delay": 0,
        "tell": 0.55
      },
      {
        "attack": "retreat",
        "delay": 0
      },
      {
        "attack": "cross_cut",
        "delay": 0.2,
        "tell": 0.65
      }
    ]
  },
  "mist_grieving_circle": {
    "name": "Grieving Circle",
    "style": "mist",
    "phase": 2,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.85,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "sweep",
        "delay": 0,
        "tell": 0.8
      },
      {
        "attack": "overhead_cut",
        "delay": 0.2,
        "tell": 0.5
      }
    ]
  },
  "father_dragon_flash": {
    "name": "Dragon Flash", "style": "father", "phase": 1,
    "category": "ordinary", "cooldown": 12.0, "recovery": 0.85,
    "orbit": 0, "range": Vector2(1.0,10.0), "steps": [
      {"attack":"father_dragon_slash", "pose":"dragon_slash", "delay":0},
      {"effect":"projectiles", "tell":0.01, "count":2, "interval":0.32,
       "same_lane":true, "speed":9.0, "life":1.40, "pose":"dragon_release",
       "vfx":"dragon_flash", "warning":"", "delay":0}
    ]
  },
  "father_veterans_test": {
    "name": "Veteran\u2019s Test",
    "style": "father",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 0.55,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "light",
        "delay": 0,
        "tell": 0.55
      },
      {
        "attack": "light_reverse",
        "delay": 0.25
      }
    ]
  },
  "father_oathbreaker_point": {
    "name": "Oathbreaker Point",
    "style": "father",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.8,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "thrust",
        "delay": 0,
        "tell": 0.8
      }
    ]
  },
  "father_mercy_trap": {
    "name": "Mercy Trap",
    "style": "father",
    "phase": 2,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.9,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "sweep",
        "delay": 0,
        "tell": 0.85
      }
    ]
  },
  "guardian_bridge_lantern_dance": {
    "name": "Bridge-Lantern Dance",
    "style": "guardian",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 0.65,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "cross_cut",
        "delay": 0,
        "tell": 0.63
      },
      {
        "attack": "light_reverse",
        "delay": 0
      },
      {
        "attack": "cross_cut",
        "delay": 0
      },
      {
        "attack": "rising_cut",
        "delay": 0
      },
      {
        "attack": "overhead_cut",
        "delay": 0.28,
        "tell": 0.5
      }
    ]
  },
  "guardian_railing_spear": {
    "name": "Railing Spear",
    "style": "guardian",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.8,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "thrust",
        "delay": 0,
        "tell": 0.95
      }
    ]
  },
  "guardian_river_moon_sweep": {
    "name": "River-Moon Sweep",
    "style": "guardian",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.65,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "sweep",
        "delay": 0,
        "tell": 0.75
      }
    ]
  },
  "guardian_ferrying_reversal": {
    "name": "Ferrying Reversal",
    "style": "guardian",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 0.6,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "retreat",
        "delay": 0
      },
      {
        "attack": "rising_cut",
        "delay": 0.2,
        "tell": 0.6
      }
    ]
  },
  "dragon_crane_line_pierce": {
    "name": "Crane-Line Pierce",
    "style": "dragon",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.9,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "thrust",
        "delay": 0,
        "tell": 0.95
      }
    ]
  },
  "oath_oathkeepers_exchange": {
    "name": "Oathkeeper\u2019s Exchange",
    "style": "oath",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 0.65,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "light",
        "delay": 0,
        "tell": 0.52
      },
      {
        "attack": "light_reverse",
        "delay": 0
      },
      {
        "attack": "cross_cut",
        "delay": 0
      },
      {
        "attack": "overhead_cut",
        "delay": 0.3,
        "tell": 0.55
      }
    ]
  },
  "oath_silent_draw": {
    "name": "Silent Draw",
    "style": "oath",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 0.75,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "cross_cut",
        "delay": 0,
        "tell": 0.85
      }
    ]
  },
  "oath_vow_piercer": {
    "name": "Vow-Piercer",
    "style": "oath",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.7,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "thrust",
        "delay": 0,
        "tell": 0.75
      }
    ]
  },
  "oath_standard_of_ruin": {
    "name": "Standard of Ruin",
    "style": "oath",
    "phase": 2,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 0.8,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "cross_cut",
        "delay": 0,
        "tell": 0.75
      },
      {
        "attack": "rising_cut",
        "delay": 0
      },
      {
        "attack": "overhead_cut",
        "delay": 0.32,
        "tell": 0.65
      }
    ]
  },
  "oath_last_breath_reprise": {
    "name": "Last Breath Reprise",
    "style": "oath",
    "phase": 2,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 1.2,
    "orbit": 0,
    "condition": "once",
    "hp_below": 0.35,
    "steps": [
      {
        "attack": "light",
        "delay": 0
      },
      {
        "attack": "cross_cut",
        "delay": 0
      },
      {
        "attack": "overhead_cut",
        "delay": 0.45,
        "tell": 0.75
      }
    ]
  },
  "veil_silkstep_waltz": {
    "name": "Silkstep Waltz",
    "style": "veil",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 0.6,
    "orbit": 0.3,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "light",
        "delay": 0,
        "tell": 0.48
      },
      {
        "attack": "light_reverse",
        "delay": 0
      },
      {
        "attack": "cross_cut",
        "delay": 0
      }
    ]
  },
  "veil_falling_veil": {
    "name": "Falling Veil",
    "style": "veil",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.9,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "grab",
        "delay": 0,
        "tell": 1.0
      }
    ]
  },
  "veil_moon_thread_sweep": {
    "name": "Moon-Thread Sweep",
    "style": "veil",
    "phase": 2,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.8,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "light",
        "delay": 0
      },
      {
        "attack": "light_reverse",
        "delay": 0
      },
      {
        "attack": "sweep",
        "delay": 0.1,
        "tell": 0.75
      }
    ]
  },
  "memory_reversal_lesson": {
    "name": "Reversal Lesson",
    "style": "memory",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 0.7,
    "orbit": 0,
    "condition": "counter_deflect",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "cross_cut",
        "delay": 0,
        "tell": 0.5
      },
      {
        "attack": "light",
        "delay": 0
      },
      {
        "attack": "light_reverse",
        "delay": 0
      }
    ]
  },
  "memory_lost_son_thrust": {
    "name": "Lost-Son Thrust",
    "style": "memory",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.8,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "retreat",
        "delay": 0
      },
      {
        "attack": "thrust",
        "delay": 0.2,
        "tell": 0.85
      }
    ]
  },
  "memory_phoenix_lantern_sweep": {
    "name": "Phoenix-Lantern Sweep",
    "style": "memory",
    "phase": 2,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.9,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "sweep",
        "delay": 0,
        "tell": 0.95
      }
    ]
  },
  "demon_cinder_fist": {
    "name": "Cinder Fist",
    "style": "demon",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 1.0,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "heavy",
        "delay": 0,
        "tell": 0.85
      },
      {
        "attack": "heavy",
        "delay": 0
      },
      {
        "attack": "overhead_cut",
        "delay": 0.15,
        "tell": 0.95
      }
    ]
  },
  "demon_singe_stampede": {
    "name": "Singe Stampede",
    "style": "demon",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 1.1,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "sweep",
        "delay": 0,
        "tell": 1.05
      }
    ]
  },
  "novice_training_phrase": {
    "name": "Novice Training Phrase",
    "style": "novice",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 0.7,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "light",
        "delay": 0,
        "tell": 0.75
      },
      {
        "attack": "light_reverse",
        "delay": 0
      }
    ]
  },
  "scout_training_phrase": {
    "name": "Scout Training Phrase",
    "style": "scout",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 0.7,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "advancing",
        "delay": 0,
        "tell": 0.6
      },
      {
        "attack": "retreat",
        "delay": 0
      }
    ]
  },
  "sentinel_training_phrase": {
    "name": "Sentinel Training Phrase",
    "style": "sentinel",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 0.7,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "cross_cut",
        "delay": 0,
        "tell": 0.7
      }
    ]
  },
  "elite_training_phrase": {
    "name": "Elite Training Phrase",
    "style": "elite",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 0.7,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "light",
        "delay": 0
      },
      {
        "attack": "light_reverse",
        "delay": 0
      },
      {
        "attack": "overhead_cut",
        "delay": 0.3,
        "tell": 0.5
      }
    ]
  },
  "hound_training_phrase": {
    "name": "Hound Training Phrase",
    "style": "hound",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 0.7,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "bite",
        "delay": 0,
        "tell": 0.65
      }
    ]
  },
  "rooster_training_phrase": {
    "name": "Rooster Training Phrase",
    "style": "rooster",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 7.0,
    "recovery": 0.7,
    "orbit": 0,
    "condition": "",
    "hp_below": 1.0,
    "steps": [
      {
        "attack": "peck",
        "delay": 0,
        "tell": 0.6
      }
    ]
  },
  "storm_gale_thread": {
    "name": "Gale Thread",
    "style": "storm",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 0.7,
    "orbit": 0,
    "steps": [
      {
        "attack": "retreat",
        "tell": 0,
        "delay": 0
      },
      {
        "effect": "projectiles",
        "tell": 0.65,
        "count": 2,
        "warning": "",
        "delay": 0
      }
    ]
  },
  "storm_crosswind_return": {
    "name": "Crosswind Return",
    "style": "storm",
    "phase": 2,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 0.6,
    "orbit": 0,
    "steps": [
      {
        "effect": "relocate",
        "tell": 0.75,
        "count": 1,
        "warning": "",
        "delay": 0
      },
      {
        "effect": "projectiles",
        "tell": 0.75,
        "count": 1,
        "warning": "",
        "delay": 0
      },
      {
        "attack": "advancing",
        "tell": 0,
        "delay": 0
      },
      {
        "attack": "light_reverse",
        "tell": 0,
        "delay": 0
      }
    ]
  },
  "storm_charged_tempest": {
    "name": "Charged Tempest",
    "style": "storm",
    "phase": 2,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 1.0,
    "orbit": 0,
    "steps": [
      {
        "effect": "lanes",
        "tell": 1.1,
        "count": 2,
        "warning": "lightning",
        "delay": 0
      }
    ]
  },
  "illusion_echo_step_cut": {
    "name": "Echo-Step Cut",
    "style": "illusion",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 0.6,
    "orbit": 0,
    "steps": [
      {
        "attack": "retreat",
        "tell": 0,
        "delay": 0
      },
      {
        "effect": "relocate",
        "tell": 0.65,
        "count": 1,
        "warning": "",
        "delay": 0
      },
      {
        "attack": "light_reverse",
        "tell": 0,
        "delay": 0
      },
      {
        "attack": "double_cut",
        "tell": 0,
        "delay": 0
      }
    ]
  },
  "illusion_resonance_needle": {
    "name": "Resonance Needle",
    "style": "illusion",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.75,
    "orbit": 0,
    "steps": [
      {
        "attack": "thrust",
        "tell": 0.85,
        "delay": 0
      }
    ]
  },
  "illusion_bell_ring_spin": {
    "name": "Bell-Ring Spin",
    "style": "illusion",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 0.9,
    "orbit": 0,
    "steps": [
      {
        "effect": "ring",
        "tell": 0.95,
        "count": 1,
        "warning": "spin",
        "delay": 0
      }
    ]
  },
  "illusion_false_procession": {
    "name": "False Procession",
    "style": "illusion",
    "phase": 2,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 0.6,
    "orbit": 0,
    "steps": [
      {
        "effect": "decoys",
        "tell": 0.85,
        "count": 2,
        "warning": "",
        "delay": 0
      },
      {
        "attack": "cross_cut",
        "tell": 0,
        "delay": 0
      }
    ]
  },
  "illusion_keepers_refrain": {
    "name": "Keeper\u2019s Refrain",
    "style": "illusion",
    "phase": 2,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 0.7,
    "orbit": 0,
    "steps": [
      {
        "attack": "double_cut",
        "tell": 0,
        "delay": 0
      },
      {
        "attack": "rising_cut",
        "tell": 0,
        "delay": 0.35
      },
      {
        "attack": "retreat",
        "tell": 0,
        "delay": 0
      }
    ]
  },
  "colossus_boghand_slam": {
    "name": "Boghand Slam",
    "style": "colossus",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 1.2,
    "orbit": 0,
    "steps": [
      {
        "attack": "heavy",
        "tell": 0.95,
        "delay": 0
      }
    ]
  },
  "colossus_mudburst_heave": {
    "name": "Mudburst Heave",
    "style": "colossus",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 1.2,
    "orbit": 0,
    "steps": [
      {
        "effect": "patches",
        "tell": 1.2,
        "count": 1,
        "warning": "",
        "delay": 0
      }
    ]
  },
  "colossus_hollow_marsh_cry": {
    "name": "Hollow Marsh Cry",
    "style": "colossus",
    "phase": 2,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 1.2,
    "orbit": 0,
    "steps": [
      {
        "effect": "ring",
        "tell": 1.15,
        "count": 1,
        "warning": "",
        "delay": 0
      }
    ]
  },
  "mist_mist_mirror_cross": {
    "name": "Mist-Mirror Cross",
    "style": "mist",
    "phase": 2,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 0.8,
    "orbit": 0,
    "steps": [
      {
        "effect": "decoys",
        "tell": 1.0,
        "count": 2,
        "warning": "",
        "delay": 0
      },
      {
        "attack": "cross_cut",
        "tell": 0,
        "delay": 0
      }
    ]
  },
  "father_ashmark_toss": {
    "name": "Ashmark Toss",
    "style": "father",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 0.8,
    "orbit": 0,
    "steps": [
      {
        "effect": "projectiles",
        "tell": 0.8,
        "count": 1,
        "warning": "",
        "delay": 0
      },
      {
        "attack": "advancing",
        "tell": 0.5,
        "delay": 0
      }
    ]
  },
  "father_stolen_footing": {
    "name": "Stolen Footing",
    "style": "father",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 0.85,
    "orbit": 0,
    "steps": [
      {
        "attack": "advancing",
        "tell": 0.75,
        "delay": 0
      },
      {
        "attack": "heavy",
        "tell": 0,
        "delay": 0
      }
    ],
    "condition": "healing"
  },
  "father_raven_dust_veil": {
    "name": "Raven-Dust Veil",
    "style": "father",
    "phase": 2,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 0.6,
    "orbit": 0,
    "steps": [
      {
        "effect": "smoke",
        "tell": 1.0,
        "count": 1,
        "warning": "",
        "delay": 0
      },
      {
        "effect": "relocate",
        "tell": 0.8,
        "count": 1,
        "warning": "",
        "delay": 0
      },
      {
        "attack": "cross_cut",
        "tell": 0,
        "delay": 0
      }
    ]
  },
  "guardian_shade_of_the_span": {
    "name": "Shade of the Span",
    "style": "guardian",
    "phase": 2,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 0.8,
    "orbit": 0,
    "steps": [
      {
        "effect": "decoys",
        "tell": 1.0,
        "count": 2,
        "warning": "",
        "delay": 0
      },
      {
        "attack": "advancing",
        "tell": 0,
        "delay": 0
      }
    ]
  },
  "guardian_rotten_current": {
    "name": "Rotten Current",
    "style": "guardian",
    "phase": 2,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 1.0,
    "orbit": 0,
    "steps": [
      {
        "effect": "lanes",
        "tell": 1.1,
        "count": 1,
        "warning": "",
        "delay": 0
      }
    ]
  },
  "dragon_celestial_windcut": {
    "name": "Celestial Windcut",
    "style": "dragon",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 1.0,
    "orbit": 0,
    "steps": [
      {
        "effect": "projectiles",
        "tell": 1.0,
        "count": 3,
        "warning": "",
        "delay": 0
      }
    ]
  },
  "dragon_halo_sweep": {
    "name": "Halo Sweep",
    "style": "dragon",
    "phase": 1,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 1.1,
    "orbit": 0,
    "steps": [
      {
        "effect": "ring",
        "tell": 1.2,
        "count": 1,
        "warning": "spin",
        "delay": 0
      }
    ]
  },
  "dragon_cloudfall_pattern": {
    "name": "Cloudfall Pattern",
    "style": "dragon",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 1.0,
    "orbit": 0,
    "steps": [
      {
        "effect": "patches",
        "tell": 0.9,
        "count": 3,
        "warning": "",
        "delay": 0
      }
    ]
  },
  "dragon_thunder_root": {
    "name": "Thunder Root",
    "style": "dragon",
    "phase": 2,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 1.2,
    "orbit": 0,
    "steps": [
      {
        "effect": "lanes",
        "tell": 1.2,
        "count": 2,
        "warning": "lightning",
        "delay": 0
      }
    ]
  },
  "dragon_heavens_answer": {
    "name": "Heaven\u2019s Answer",
    "style": "dragon",
    "phase": 2,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 1.2,
    "orbit": 0,
    "steps": [
      {
        "effect": "patches",
        "tell": 1.5,
        "count": 1,
        "warning": "lightning",
        "delay": 0
      }
    ]
  },
  "oath_wind_cleaving_oath": {
    "name": "Wind-Cleaving Oath",
    "style": "oath",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 0.95,
    "orbit": 0,
    "steps": [
      {
        "effect": "projectiles",
        "tell": 1.1,
        "count": 1,
        "warning": "",
        "delay": 0
      }
    ]
  },
  "oath_fivefold_gale": {
    "name": "Fivefold Gale",
    "style": "oath",
    "phase": 2,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 1.0,
    "orbit": 0,
    "steps": [
      {
        "effect": "projectiles",
        "tell": 1.0,
        "count": 5,
        "warning": "",
        "delay": 0
      }
    ]
  },
  "oath_storm_spear_verdict": {
    "name": "Storm-Spear Verdict",
    "style": "oath",
    "phase": 2,
    "category": "special",
    "cooldown": 10.0,
    "recovery": 1.1,
    "orbit": 0,
    "steps": [
      {
        "effect": "lanes",
        "tell": 1.15,
        "count": 1,
        "warning": "lightning",
        "delay": 0
      }
    ]
  },
  "veil_ribbon_kunai": {
    "name": "Ribbon Kunai",
    "style": "veil",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 0.8,
    "orbit": 0,
    "steps": [
      {
        "effect": "projectiles",
        "tell": 0.75,
        "count": 3,
        "warning": "",
        "delay": 0
      }
    ]
  },
  "veil_curtain_call": {
    "name": "Curtain Call",
    "style": "veil",
    "phase": 2,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 0.7,
    "orbit": 0,
    "steps": [
      {
        "effect": "decoys",
        "tell": 1.1,
        "count": 2,
        "warning": "",
        "delay": 0
      },
      {
        "attack": "advancing",
        "tell": 0,
        "delay": 0
      }
    ]
  },
  "memory_cinder_powder": {
    "name": "Cinder Powder",
    "style": "memory",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 0.8,
    "orbit": 0,
    "steps": [
      {
        "effect": "smoke",
        "tell": 0.9,
        "count": 1,
        "warning": "",
        "delay": 0
      },
      {
        "attack": "overhead_cut",
        "tell": 0.65,
        "delay": 0
      }
    ]
  },
  "memory_kite_shadow": {
    "name": "Kite Shadow",
    "style": "memory",
    "phase": 2,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 0.8,
    "orbit": 0,
    "steps": [
      {
        "effect": "relocate",
        "tell": 1.0,
        "count": 1,
        "warning": "",
        "delay": 0
      },
      {
        "attack": "cross_cut",
        "tell": 0,
        "delay": 0
      }
    ]
  },
  "demon_ashfall_bombardment": {
    "name": "Ashfall Bombardment",
    "style": "demon",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 1.2,
    "orbit": 0,
    "steps": [
      {
        "effect": "patches",
        "tell": 1.0,
        "count": 3,
        "warning": "",
        "delay": 0
      }
    ]
  },
  "demon_cremation_leap": {
    "name": "Cremation Leap",
    "style": "demon",
    "phase": 2,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 1.0,
    "orbit": 0,
    "steps": [
      {
        "attack": "aerial",
        "tell": 1.3,
        "delay": 0
      },
      {
        "effect": "patches",
        "tell": 0.6,
        "count": 1,
        "warning": "",
        "delay": 0
      }
    ]
  },
  "demon_sootfire_corridor": {
    "name": "Sootfire Corridor",
    "style": "demon",
    "phase": 2,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 1.0,
    "orbit": 0,
    "steps": [
      {
        "effect": "lanes",
        "tell": 1.1,
        "count": 1,
        "warning": "",
        "delay": 0
      }
    ]
  },
  "hunter_training_phrase": {
    "name": "Hunter Training Phrase",
    "style": "hunter",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 0.8,
    "orbit": 0,
    "steps": [
      {
        "effect": "projectiles",
        "tell": 0.9,
        "count": 1,
        "warning": "",
        "delay": 0
      }
    ]
  },
  "shinobi_training_phrase": {
    "name": "Shinobi Training Phrase",
    "style": "shinobi",
    "phase": 1,
    "category": "ordinary",
    "cooldown": 10.0,
    "recovery": 0.8,
    "orbit": 0,
    "steps": [
      {
        "attack": "retreat",
        "tell": 0,
        "delay": 0
      },
      {
        "attack": "advancing",
        "tell": 0.6,
        "delay": 0
      }
    ]
  },
  "twins_first_beast_fang_rush": {
    "name": "First Beast \u2014 Fang Rush",
    "style": "twins",
    "phase": 1,
    "wave": 0,
    "category": "ordinary",
    "cooldown": 9.0,
    "recovery": 1.0,
    "orbit": 0,
    "steps": [
      {
        "attack": "bite",
        "tell": 0.72,
        "delay": 0
      },
      {
        "attack": "bite",
        "tell": 0,
        "delay": 0
      },
      {
        "attack": "bite",
        "tell": 0,
        "delay": 0
      },
      {
        "attack": "advancing",
        "tell": 0.72,
        "delay": 0
      }
    ]
  },
  "twins_first_beast_cornered_grab": {
    "name": "First Beast \u2014 Cornered Grab",
    "style": "twins",
    "phase": 1,
    "wave": 0,
    "category": "special",
    "cooldown": 9.0,
    "recovery": 1.0,
    "orbit": 0,
    "steps": [
      {
        "attack": "grab",
        "tell": 0.82,
        "delay": 0
      }
    ]
  },
  "twins_second_beast_mirror_pounce": {
    "name": "Second Beast \u2014 Mirror Pounce",
    "style": "twins",
    "phase": 1,
    "wave": 1,
    "category": "ordinary",
    "cooldown": 9.0,
    "recovery": 1.0,
    "orbit": 0,
    "steps": [
      {
        "effect": "relocate",
        "tell": 0.7,
        "warning": "",
        "delay": 0
      },
      {
        "attack": "advancing",
        "tell": 0.7,
        "delay": 0
      }
    ]
  },
  "twins_second_beast_howling_sweep": {
    "name": "Second Beast \u2014 Howling Sweep",
    "style": "twins",
    "phase": 1,
    "wave": 1,
    "category": "special",
    "cooldown": 9.0,
    "recovery": 1.0,
    "orbit": 0,
    "steps": [
      {
        "attack": "sweep",
        "tell": 0.76,
        "delay": 0
      },
      {
        "attack": "bite",
        "tell": 0,
        "delay": 0
      }
    ]
  },
  "twins_second_beast_desperate_leap": {
    "name": "Second Beast \u2014 Desperate Leap",
    "style": "twins",
    "phase": 1,
    "wave": 1,
    "category": "ordinary",
    "cooldown": 9.0,
    "recovery": 1.0,
    "orbit": 0,
    "steps": [
      {
        "attack": "aerial",
        "tell": 1.0,
        "delay": 0
      },
      {
        "effect": "patches",
        "tell": 0.8,
        "warning": "",
        "delay": 0
      }
    ]
  },
  "demon_final_ember_ring": {
    "name": "Final Ember Ring",
    "style": "demon",
    "phase": 2,
    "category": "special",
    "cooldown": 15.0,
    "recovery": 1.2,
    "orbit": 0,
    "hp_below": 0.4,
    "condition": "once",
    "steps": [
      {
        "effect": "ring",
        "tell": 1.4,
        "warning": "spin",
        "delay": 0,
        "gaps": true
      }
    ]
  }
}
const ORDINARY_ATTACKS := ["father_dragon_slash","light", "light_reverse", "heavy", "overhead_cut", "cross_cut", "rising_cut", "advancing", "retreat", "double_cut", "aerial", "bite", "peck"]

static var MOVES: Dictionary = build_moves()

static func build_moves() -> Dictionary:
	var moves: Dictionary = BASE_MOVES.duplicate(true)
	moves.merge(OathMoveData.definitions(), true)
	return moves

static func special_count(id: String) -> int:
	if not MOVES.has(id): return 0
	var count := 0
	for step in MOVES[id].steps:
		if not CombatRules.warning_type(str(step.get("attack", step.get("warning", "")))).is_empty(): count += 1
	if MOVES[id].has("branch"):
		var branch_count := 0
		for step in MOVES[id].branch.steps:
			if not CombatRules.warning_type(str(step.get("attack", ""))).is_empty(): branch_count += 1
		count = maxi(count, branch_count)
	return count

static func valid(id: String) -> bool:
	if not MOVES.has(id): return false
	var move: Dictionary = MOVES[id]
	if move.steps.is_empty() or special_count(id) > 1: return false
	if (move.category == "special") != (special_count(id) == 1 or move.get("special_choice", false)): return false
	for step in move.steps:
		if step.has("effect"):
			if step.effect not in ["projectiles", "lanes", "patches", "ring", "relocate", "decoys", "smoke"]: return false
		elif step.attack not in ORDINARY_ATTACKS + ["thrust", "sweep", "spin", "grab", "art_gale"]: return false
	return true

static func choose(actor: Fighter, base_attack: String) -> String:
	if actor.is_player or actor.move_sequence == null: return ""
	var special := not CombatRules.warning_type(base_attack).is_empty()
	var choices: Array[String] = []
	for id in MOVES:
		if (MOVES[id].category == "special") != special: continue
		if actor.move_sequence.available(id):
			if actor.ai_style == "oath" and MOVES[id].has("range") and is_instance_valid(actor.opponent):
				var distance := actor.global_position.distance_to(actor.opponent.global_position)
				if distance < MOVES[id].range.x or distance > MOVES[id].range.y: continue
			choices.append(id)
	if choices.is_empty(): return ""
	if actor.ai_style=="father":
		var distance := actor.global_position.distance_to(actor.opponent.global_position)
		var seen: Dictionary = actor.enemy_ai.observed if actor.enemy_ai!=null else {}
		if not special:
			if bool(seen.get("heal",false)) and "father_stolen_footing" in choices: return "father_stolen_footing"
			if distance>=3.5 and "father_ashmark_toss" in choices: return "father_ashmark_toss"
			if distance<2.8 and "father_veterans_test" in choices: return "father_veterans_test"
	if actor.ai_style == "oath":
		# Context changes preference, never the special ticket allocated by the
		# existing ten-choice rhythm. The once-only finisher has ordinary priority.
		if special and "oath_storm_spear_verdict" in choices:
			actor.move_sequence.special_ticket = actor.ai_attack_step
			return "oath_storm_spear_verdict"
		var preferred: Array[String] = []
		var distance := actor.global_position.distance_to(actor.opponent.global_position)
		var offset := actor.opponent.global_position-actor.global_position
		offset.y = 0
		var flanking := offset.length_squared()>.01 and absf(actor.visual.global_basis.x.normalized().dot(offset.normalized()))>.65
		for id in choices:
			if id == "oath_last_breath_reprise": return id
			if actor.opponent.healing_left > 0 and id == "oath_leaping_standard": preferred.append(id)
			elif (flanking or actor.posture > actor.max_posture*.7) and id == "oath_retreating_standard": preferred.append(id)
			elif distance > 3.5 and id in ["oath_wind_cleaving_oath","oath_fivefold_gale","oath_storm_spear_verdict","oath_vow_piercer"]: preferred.append(id)
			elif distance <= 3.5 and id not in ["oath_wind_cleaving_oath","oath_fivefold_gale","oath_leaping_standard"]: preferred.append(id)
		if not preferred.is_empty(): choices = preferred
	var previous: String = actor.get_meta("last_named_move", "")
	if choices.size() > 1: choices.erase(previous)
	var id := choices[actor.rng.randi_range(0, choices.size() - 1)]
	if special: actor.move_sequence.special_ticket = actor.ai_attack_step
	return id

static func step_duration(step: Dictionary, enemy := true) -> Vector2:
	if step.has("at"):
		return Vector2(float(step.impact)-float(step.at), float(step.get("strike_recovery",0.0)))
	if step.has("effect"):
		return Vector2(float(step.get("tell",0.8)) + (int(step.get("count",1))-1)*float(step.get("interval",.25)) + (float(step.get("life",1.8)) if step.effect == "projectiles" else 0.25),0)
	var profile := CombatRules.attack_profile(step.attack)
	var special := enemy and not CombatRules.warning_type(step.attack).is_empty()
	var rate := 0.55 if enemy and step.attack == "thrust" else 1.0
	return Vector2(maxf(float(profile.startup) / rate + (CombatRules.peril_windup(step.attack) if special else 0.0), float(step.get("tell", 0.0))), float(profile.recovery) / rate)

static func duration(id: String) -> float:
	if not valid(id): return 0.0
	var move: Dictionary = MOVES[id]
	if move.get("timeline", false): return float(move.duration)
	var total := 0.0
	for step in move.steps:
		var timing := step_duration(step)
		total += timing.x + timing.y + float(step.delay)
	return total + maxf(0.0, float(move.recovery) - step_duration(move.steps.back()).y)

static func step_reach(step: Dictionary) -> float:
	return 12.0 if step.has("effect") else float(CombatRules.attack_profile(step.attack).reach)

static func reach(id: String, fallback: String) -> float:
	if valid(id) and MOVES[id].has("range"): return MOVES[id].range.y
	return step_reach(MOVES[id].steps[0]) if valid(id) else float(CombatRules.attack_profile(fallback).reach)
