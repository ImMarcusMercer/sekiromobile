class_name ThemeAudio
extends Node

var fading: AudioStreamPlayer
var transition: Tween
var player: AudioStreamPlayer
var enabled := true
var context := "menu"
var current_path := ""
const TRACKS := {"menu": "res://assets/sounds/music/main_theme.ogg", "duel": "res://assets/sounds/music/battle_theme.ogg", "boss": "res://assets/sounds/music/castle_theme.ogg"}

static func current() -> ThemeAudio:
	return (Engine.get_main_loop() as SceneTree).root.get_node("ThemeSound") as ThemeAudio

func _ready() -> void:
	enabled = DisplayServer.get_name() != "headless"
	if AudioServer.get_bus_index("Music") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), -12.0)
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter: AudioEffect
		if ClassDB.class_exists("AudioEffectHardLimiter"):
			limiter = ClassDB.instantiate("AudioEffectHardLimiter")
			limiter.set("ceiling_db", -0.5)
		else:
			var legacy := AudioEffectLimiter.new()
			legacy.ceiling_db = -0.5
			limiter = legacy
		AudioServer.add_bus_effect(0, limiter)
	player = AudioStreamPlayer.new()
	player.bus = "Music"
	add_child(player)
	player.finished.connect(func():
		if enabled and GamePreferences.current().data.enable_sound: player.play()
	)
	GamePreferences.current().changed.connect(apply_settings)
	apply_settings()

func set_context(value: String) -> void:
	context = value if TRACKS.has(value) else "duel"
	apply_settings()

func apply_settings() -> void:
	if not is_instance_valid(player): return
	var prefs := GamePreferences.current()
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), -12.0 + linear_to_db(maxf(0.0001, float(prefs.data.music_volume))))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), not prefs.data.enable_sound)
	if not enabled or not prefs.data.enable_sound:
		player.stop()
		if is_instance_valid(fading): fading.stop()
		if transition: transition.kill()
		player.volume_db = 0
		return
	var path: String = TRACKS[context]
	if path != current_path:
		if transition: transition.kill()
		if is_instance_valid(fading): fading.queue_free()
		if player.playing:
			fading = AudioStreamPlayer.new()
			fading.bus = "Music"
			fading.stream = player.stream
			fading.volume_db = player.volume_db
			add_child(fading)
			fading.play(player.get_playback_position())
			player.volume_db = -45
			transition = create_tween().set_parallel(true)
			transition.tween_property(fading, "volume_db", -45.0, 0.8)
			transition.tween_property(player, "volume_db", 0.0, 0.8)
			transition.chain().tween_callback(fading.queue_free)
		current_path = path
		player.stream = load(path) as AudioStream
	if not player.playing: player.play()

func _exit_tree() -> void:
	if is_instance_valid(player):
		player.stop()
		player.stream = null
