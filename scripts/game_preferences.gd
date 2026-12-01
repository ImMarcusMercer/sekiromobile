class_name GamePreferences
extends Node

signal changed
signal binding_finished
var save_path := "user://preferences.cfg"
var capture_action := ""
var data := {}
const TOUCH_RANGES := {"music_volume": [0.0, 1.0],"touch_scale": [0.75, 1.4], "touch_opacity": [0.3, 1.0], "joystick_deadzone": [0.0, 0.4], "safe_margin": [0.0, 48.0]}
const KEYS := {"move_left": KEY_A, "move_right": KEY_D, "move_forward": KEY_W, "move_back": KEY_S, "attack": KEY_J, "heavy": KEY_K, "guard": KEY_L, "jump": KEY_SPACE, "dash": KEY_SHIFT, "item_1": KEY_E, "item_2": KEY_Q, "art_1": KEY_1, "art_2": KEY_2, "art_3": KEY_3, "deathblow": KEY_F, "lock_on": KEY_TAB}

static func current() -> GamePreferences:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Preferences") as GamePreferences

func defaults() -> Dictionary:
	return {"ai_debug": false, "advanced_enemy_ai": true, "expanded_boss_weapons": true, "downloaded_boss_models": true, "warden_model": "orc", "base_character_model": "original", "outfit": "default", "practice_feedback": true, "subtitles": true, "music_volume": 1.0, "touch_scale": 1.0, "touch_opacity": 1.0, "joystick_deadzone": 0.12, "safe_margin": 16.0, "environment_detail": 2, "vegetation_density": 1.0, "effects_quality": 2, "graphics_preset": "high", "render_scale": 1.0, "shadow_quality": 2, "particle_density": 1.0, "fps_limit": 60, "enable_sound": true, "sfx_volume": 1.0, "muted": false, "camera_distance": 5.2, "reduced_motion": false, "high_contrast": false, "show_hints": false, "controls_tutorial_dismissed": false, "button_layout": {}, "button_scales": {}, "camera_sensitivity": 1.0, "invert_camera_y": false, "pause_unfocused": true, "bindings": KEYS.duplicate()}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.title = "Mortal Blade"
	load_settings()

func load_settings() -> void:
	data = defaults()
	var file := ConfigFile.new()
	if file.load(save_path) == OK:
		for key in data:
			var value: Variant = file.get_value("settings", key, data[key])
			if key == "base_character_model":
				if value is String and value in ["samurai", "original"]: data[key] = value
			elif key == "warden_model":
				if value is String and value in ["orc", "giant"]: data[key] = value
			elif key == "outfit":
				if value is String and value in ["default", "veil_dancer", "twin_beasts", "father_memory", "ash_demon"]: data[key] = value
			elif key in TOUCH_RANGES:
				if valid_touch_setting(key, value): data[key] = value
			elif key in GraphicsQuality.DEFAULTS:
				if GraphicsQuality.valid_setting(key, value): data[key] = value
			elif key == "bindings":
				if value is Dictionary:
					var seen := []
					var migrated := {}
					var valid := true
					for action in KEYS:
						var code: Variant = value.get(action, KEYS[action])
						if not value.has(action) and seen.has(code):
							for candidate in [KEY_TAB, KEY_V, KEY_B]:
								if not seen.has(candidate): code = candidate; break
						if not code is int or code <= 0 or code in [KEY_ESCAPE, KEY_R, KEY_T] or seen.has(code): valid = false; break
						seen.append(code)
						migrated[action] = code
					if valid: data.bindings = migrated
			elif key == "button_scales":
				if value is Dictionary:
					for id in value:
						if ControlLayout.BUTTONS.has(id) and valid_button_scale(value[id]): data.button_scales[id] = float(value[id])
			elif key == "button_layout":
				if value is Dictionary:
					for id in value:
						var position: Variant = value[id]
						if id is String and position is Vector2 and position.is_finite() and position.x >= 0 and position.x <= 1 and position.y >= 0 and position.y <= 1: data.button_layout[id] = position
			elif key == "camera_sensitivity":
				if (value is float or value is int) and is_finite(value): data[key] = clampf(value, 0.3, 2.0)
			elif key in ["sfx_volume", "camera_distance"]:
				if (value is int or value is float) and is_finite(value): data[key] = clampf(value, 0, 1) if key == "sfx_volume" else clampf(value, 3.5, 8)
			elif value is bool: data[key] = value
	# Migrate newly introduced detail fields consistently with a named preset.
	# Old Custom profiles get a safe Medium environment instead of implicit High.
	var detail_defaults:Dictionary=GraphicsQuality.PRESETS.get(data.graphics_preset,{"environment_detail":1,"vegetation_density":.65,"effects_quality":1})
	for detail_key in ["environment_detail","vegetation_density","effects_quality"]:
		if not file.has_section_key("settings",detail_key):data[detail_key]=detail_defaults[detail_key]
	apply_audio()

func set_option(key: String, value: Variant) -> Error:
	if not data.has(key): return ERR_INVALID_PARAMETER
	if key == "base_character_model" and value not in ["samurai", "original"]: return ERR_INVALID_PARAMETER
	if key == "base_character_model": return PlayerProgress.current().equip_character(str(value))
	if key == "warden_model" and value not in ["orc", "giant"]: return ERR_INVALID_PARAMETER
	if key == "downloaded_boss_models" and not value is bool: return ERR_INVALID_PARAMETER
	if key == "button_scales":
		if not value is Dictionary: return ERR_INVALID_PARAMETER
		for id in value:
			if not ControlLayout.BUTTONS.has(id) or not valid_button_scale(value[id]): return ERR_INVALID_PARAMETER
	if key in TOUCH_RANGES and not valid_touch_setting(key, value): return ERR_INVALID_PARAMETER
	if key in GraphicsQuality.DEFAULTS and not GraphicsQuality.valid_setting(key, value): return ERR_INVALID_PARAMETER
	var next := data.duplicate(true)
	next[key] = value
	if key in GraphicsQuality.DEFAULTS and key != "graphics_preset": next.graphics_preset = "custom"
	return commit(next)

func commit(next: Dictionary) -> Error:
	var file := ConfigFile.new()
	for key in next: file.set_value("settings", key, next[key])
	var error := file.save(save_path + ".tmp")
	if error == OK: error = DirAccess.rename_absolute(ProjectSettings.globalize_path(save_path + ".tmp"), ProjectSettings.globalize_path(save_path))
	if error == OK:
		data = next.duplicate(true)
		apply_audio()
		changed.emit()
	return error

func apply_audio() -> void:
	var bus := AudioServer.get_bus_index("SFX")
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, -5.0 + linear_to_db(maxf(0.0001, float(data.sfx_volume))))
		AudioServer.set_bus_mute(bus, data.muted or not data.enable_sound)

func key(action: String) -> int:
	return int(data.bindings.get(action, 0))

func rebind(action: String, code: int) -> Error:
	if not KEYS.has(action) or code <= 0 or code in [KEY_ESCAPE, KEY_R, KEY_T]: return ERR_INVALID_PARAMETER
	var next := data.duplicate(true)
	var previous := int(next.bindings[action])
	for other in KEYS:
		if other != action and next.bindings[other] == code: next.bindings[other] = previous
	next.bindings[action] = code
	return commit(next)

func _input(event: InputEvent) -> void:
	if capture_action.is_empty() or not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode != KEY_ESCAPE: rebind(capture_action, event.keycode)
	capture_action = ""
	get_viewport().set_input_as_handled()
	binding_finished.emit()

static func valid_touch_setting(key: String, value: Variant) -> bool:
	var limits: Array = TOUCH_RANGES[key]
	return (value is float or value is int) and is_finite(float(value)) and value >= limits[0] and value <= limits[1]

static func valid_button_scale(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and value >= 0.6 and value <= 1.8
