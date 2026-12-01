class_name CombatAudio
extends Node

# Only short effects are referenced here. Theme/music banks are never loaded.
signal cue_played(cue: String, stream: AudioStream)

const VOICE_LIMIT := 12
const CLIPS := {
	"oath_gunshot": [preload("res://assets/sounds/sfx/oath_sidearm.wav")],
	"slash": [preload("res://assets/sounds/sfx/slash_01.wav"), preload("res://assets/sounds/sfx/slash_02.wav"), preload("res://assets/sounds/sfx/slash_03.wav")],
	"thrust": [preload("res://assets/sounds/sfx/thrust_01.wav"), preload("res://assets/sounds/sfx/thrust_02.wav")],
	"dash": [preload("res://assets/sounds/sfx/dash.wav")],
	"block": [preload("res://assets/sounds/sfx/block_01.wav"), preload("res://assets/sounds/sfx/block_02.wav"), preload("res://assets/sounds/sfx/block_03.wav")],
	"deflect": [preload("res://assets/sounds/sfx/deflect_01.wav"), preload("res://assets/sounds/sfx/deflect_02.wav"), preload("res://assets/sounds/sfx/deflect_03.wav"), preload("res://assets/sounds/sfx/deflect_04.wav")],
	"hit": [preload("res://assets/sounds/sfx/hit_01.wav"), preload("res://assets/sounds/sfx/hit_02.wav")],
	"thrust_hit": [preload("res://assets/sounds/sfx/thrust_hit.wav")],
	"mikiri": [preload("res://assets/sounds/sfx/mikiri_01.wav"), preload("res://assets/sounds/sfx/mikiri_02.wav")],
	"stagger": [preload("res://assets/sounds/sfx/stagger.wav")],
	"perilous_warning": [preload("res://assets/sounds/sfx/perilous_warning.wav")],
	"deathblow": [preload("res://assets/sounds/sfx/deathblow.wav")],
	"player_death": [preload("res://assets/sounds/sfx/player_death.wav")],
}
const PRIORITY := {"slash": 0, "thrust": 0, "dash": 0, "hit": 1, "thrust_hit": 1, "block": 2, "deflect": 3, "mikiri": 4, "stagger": 4, "perilous_warning": 4, "deathblow": 5, "player_death": 5}
const GAIN_DB := {"slash": -4.0, "thrust": -4.0, "dash": -1.0, "hit": -5.0, "thrust_hit": -3.0, "block": -4.0, "deflect": -2.0, "mikiri": -2.0, "stagger": -3.0, "perilous_warning": -6.0, "deathblow": -3.0, "player_death": -5.0}

var voices: Array[AudioStreamPlayer] = []
var last_variant := {}
var last_played := {}
var effects_enabled := true

static func play(cue: String, gain_db: float = 0.0, pitch: float = 1.0) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var audio: Node = tree.root.get_node("CombatSound")
	audio.play_sfx(cue, gain_db, pitch)

static func stop_effects() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var audio: Node = tree.root.get_node("CombatSound")
	audio.stop_all()

func _ready() -> void:
	if AudioServer.get_bus_index("SFX") < 0:
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, "SFX")
		AudioServer.set_bus_send(index, "Master")
		AudioServer.set_bus_volume_db(index, -5.0)
		var limiter: AudioEffect
		if ClassDB.class_exists("AudioEffectHardLimiter"):
			limiter = ClassDB.instantiate("AudioEffectHardLimiter")
			limiter.set("ceiling_db", -1.0)
		else:
			var legacy_limiter := AudioEffectLimiter.new()
			legacy_limiter.ceiling_db = -1.0
			legacy_limiter.threshold_db = -3.0
			limiter = legacy_limiter
		AudioServer.add_bus_effect(index, limiter)
	for i in range(VOICE_LIMIT):
		var voice := AudioStreamPlayer.new()
		voice.name = "EffectVoice%d" % i
		voice.bus = "SFX"
		add_child(voice)
		voices.append(voice)

func play_sfx(cue: String, gain_db: float = 0.0, pitch: float = 1.0) -> void:
	if not effects_enabled or not CLIPS.has(cue): return
	var now := Time.get_ticks_msec()
	# Suppress duplicate event callbacks without suppressing distinct combat cues.
	if last_played.has(cue) and now - int(last_played[cue]) < 45: return
	var voice: AudioStreamPlayer
	for candidate in voices:
		if not candidate.playing:
			voice = candidate
			break
	if voice == null:
		# Prefer the oldest low-priority sound; never steal a finisher for a whoosh.
		for candidate in voices:
			if int(candidate.get_meta("priority", 0)) > int(PRIORITY.get(cue,2)): continue
			if voice == null:
				voice = candidate
				continue
			var candidate_priority := int(candidate.get_meta("priority", 0))
			var current_priority := int(voice.get_meta("priority", 0))
			var older := int(candidate.get_meta("started", 0)) < int(voice.get_meta("started", 0))
			if candidate_priority < current_priority or (candidate_priority == current_priority and older):
				voice = candidate
	if voice == null: return
	var clips: Array = CLIPS[cue]
	var variant: int = (int(last_variant.get(cue, -1)) + 1) % clips.size()
	last_variant[cue] = variant
	last_played[cue] = now
	voice.stop()
	voice.stream = clips[variant]
	voice.volume_db = float(GAIN_DB.get(cue,-4.0)) + gain_db
	voice.pitch_scale = pitch
	voice.set_meta("priority", PRIORITY.get(cue,2))
	voice.set_meta("started", now)
	voice.set_meta("cue", cue)
	voice.play()
	cue_played.emit(cue, voice.stream)

func stop_all() -> void:
	for voice in voices:
		voice.stop()
		voice.stream = null
	last_played.clear()

func _exit_tree() -> void:
	stop_all()
