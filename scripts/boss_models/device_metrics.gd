extends CanvasLayer

# Debug phone-test flavor only. Reports measured engine values; no FPS promises.
var scene: Node3D
var label: Label
var frames: Array[float] = []
var elapsed := 0.0
var log_path := "user://boss_device_metrics.jsonl"

func setup(match_scene: Node3D) -> void:
	scene = match_scene
	layer = 60
	label = Label.new()
	label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	label.offset_left = -230
	label.offset_right = 230
	label.offset_top = 60
	label.offset_bottom = 102
	label.custom_minimum_size = Vector2(460,42)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",14)
	label.add_theme_color_override("font_color",Color("#c7f4d4"))
	label.add_theme_color_override("font_shadow_color",Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x",1)
	label.add_theme_constant_override("shadow_offset_y",1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)

func _process(delta: float) -> void:
	if not is_instance_valid(scene) or not is_instance_valid(scene.enemy) or delta <= 0: return
	frames.append(delta*1000)
	if frames.size() > 300: frames.pop_front()
	elapsed += delta
	if elapsed < 1.0: return
	elapsed = 0
	var sorted := frames.duplicate()
	sorted.sort()
	var p95: float = sorted[clampi(int(ceil(sorted.size()*.95))-1,0,sorted.size()-1)]
	var role: String = scene.enemy.get_meta("imported_model_role","previous model")
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	var memory := Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0
	label.text = "%s | %.0f FPS | p95 %.1f ms\nGodot allocation %.0f MB | %s" % [role,fps,p95,memory,GamePreferences.current().data.graphics_preset]
	if not GamePreferences.current().data.show_hints: label.text = "%.0f FPS" % fps
	var row := {"unix_time":Time.get_unix_time_from_system(),"model":role,"fps":fps,"frame_p95_last_300_ms":p95,"godot_static_allocation_mb":memory,"process_ms":Performance.get_monitor(Performance.TIME_PROCESS)*1000,"physics_ms":Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000,"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"preset":GamePreferences.current().data.graphics_preset,"boss_hearts":scene.enemy.hearts}
	var path := log_path
	var file := FileAccess.open(path,FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file != null: file.seek_end(); file.store_line(JSON.stringify(row)); file.close()
