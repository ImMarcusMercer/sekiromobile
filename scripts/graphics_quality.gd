class_name GraphicsQuality
extends Node

const DEFAULTS := {"graphics_preset": "high", "render_scale": 1.0, "shadow_quality": 2, "particle_density": 1.0, "fps_limit": 60,"environment_detail":2,"vegetation_density":1.0,"effects_quality":2}
const PRESETS := {
	"low": {"render_scale": 0.6, "shadow_quality": 0, "particle_density": 0.35, "fps_limit": 30,"environment_detail":0,"vegetation_density":.35,"effects_quality":0},
	"medium": {"render_scale": 0.8, "shadow_quality": 1, "particle_density": 0.65, "fps_limit": 60,"environment_detail":1,"vegetation_density":.65,"effects_quality":1},
	"high": {"render_scale": 1.0, "shadow_quality": 2, "particle_density": 1.0, "fps_limit": 60,"environment_detail":2,"vegetation_density":1.0,"effects_quality":2},
}

static func valid_setting(key: String, value: Variant) -> bool:
	match key:
		"graphics_preset": return value is String and value in ["low", "medium", "high", "custom"]
		"fps_limit": return value is int and value in [30, 60]
		"shadow_quality": return value is int and value in [0, 1, 2]
		"environment_detail","effects_quality":return value is int and value in [0,1,2]
		"vegetation_density":return (value is float or value is int) and is_finite(float(value)) and value>=.25 and value<=1.0
		"render_scale", "particle_density":
			return (value is float or value is int) and is_finite(float(value)) and value >= (0.5 if key == "render_scale" else 0.25) and value <= 1.0
	return false

static func environment_level() -> String:
	var prefs:=GamePreferences.current().data
	var selected:String=prefs.get("graphics_preset","high")
	if selected in ["low","medium","high"]:return selected
	return ["low","medium","high"][clampi(int(prefs.get("environment_detail",1)),0,2)]

static func set_preset(id: String) -> Error:
	if not PRESETS.has(id): return ERR_INVALID_PARAMETER
	var prefs := GamePreferences.current()
	var next := prefs.data.duplicate(true)
	next.merge(PRESETS[id], true)
	next.graphics_preset = id
	return prefs.commit(next)

static func particle_count(base: int) -> int:
	return maxi(1, roundi(base * float(GamePreferences.current().data.get("particle_density", 1.0))))

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GamePreferences.current().changed.connect(apply)
	get_tree().node_added.connect(on_node_added)
	apply()

func on_node_added(node: Node) -> void:
	# Defer until scene builders have finished configuring newly created lights.
	if node is DirectionalLight3D: configure_light.call_deferred(node)

func configure_light(light: Variant) -> void:
	if not is_instance_valid(light): return
	if not light.has_meta("quality_shadow_enabled"):
		light.set_meta("quality_shadow_enabled", light.shadow_enabled)
	var quality := int(GamePreferences.current().data.shadow_quality)
	light.shadow_enabled = bool(light.get_meta("quality_shadow_enabled")) and quality > 0

func apply() -> void:
	var prefs := GamePreferences.current().data
	Engine.max_fps = int(prefs.fps_limit)
	get_tree().root.scaling_3d_scale = float(prefs.render_scale)
	RenderingServer.directional_shadow_atlas_set_size(1024 if int(prefs.shadow_quality) < 2 else 2048, true)
	for light in get_tree().root.find_children("*", "DirectionalLight3D", true, false): configure_light(light)
