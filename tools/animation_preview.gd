extends Node3D

# Visual inspection only: fighter simulation and attack resolution stay disabled.
var actor: Fighter
var camera: Camera3D
var clips: OptionButton
var timeline: HSlider
var readout: Label
var playing := true
var playback_speed := 1.0
var elapsed := 0.0
var selected := "idle"
var partner: Fighter
var paired := false
var markers: Label
var snapshot_index := 0
var recording := false
var subject: OptionButton

func _ready() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, -35, 0)
	light.light_energy = 1.5
	add_child(light)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("303844")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = 0.65
	add_child(environment)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(12, 12)
	floor_mesh.mesh = plane
	add_child(floor_mesh)
	actor = Fighter.new()
	actor.is_player = true
	add_child(actor)
	actor.set_physics_process(false)
	actor.anim_player.pause()
	partner = Fighter.new()
	add_child(partner)
	partner.position = Vector3(0, 0, -1.15)
	partner.visual.rotation.y = PI
	partner.set_physics_process(false)
	partner.anim_player.pause()
	partner.hide()
	actor.opponent = partner
	partner.opponent = actor
	camera = Camera3D.new()
	add_child(camera)
	set_view(0)
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := VBoxContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size.x = 380
	layer.add_child(panel)
	var title := Label.new()
	title.text = "Animation preview - visual playback only"
	panel.add_child(title)
	subject = OptionButton.new()
	subject.add_item("Player")
	subject.add_item("The Last Oath — sword / polearm")
	subject.item_selected.connect(set_subject)
	panel.add_child(subject)
	clips = OptionButton.new()
	for clip in actor.anim_player.get_animation_list(): clips.add_item(clip)
	panel.add_child(clips)
	clips.item_selected.connect(func(index: int): select_clip(clips.get_item_text(index)))
	var pause := Button.new()
	pause.text = "Pause / Resume"
	pause.pressed.connect(func(): playing = not playing)
	panel.add_child(pause)
	var speed := OptionButton.new()
	for value in [0.25, 0.5, 1.0, 1.5]: speed.add_item(str(value) + "x")
	speed.select(2)
	speed.item_selected.connect(func(index: int): playback_speed = [0.25, 0.5, 1.0, 1.5][index])
	panel.add_child(speed)
	timeline = HSlider.new()
	timeline.step = 0.001
	timeline.value_changed.connect(func(value: float):
		elapsed = value
		playing = false
		sample())
	panel.add_child(timeline)
	var view := OptionButton.new()
	for label_ in ["Front", "Side", "Rear", "Three-quarter"]: view.add_item(label_)
	view.item_selected.connect(set_view)
	panel.add_child(view)
	var outfit := OptionButton.new()
	for style in ["Default", "warden", "storm", "illusion", "colossus", "mist", "father", "guardian", "oath", "veil", "memory", "demon"]: outfit.add_item(style)
	outfit.item_selected.connect(func(index: int):
		for child in actor.base_character.skeleton.get_children():
			if child.has_meta("boss_outfit"): child.hide(); child.queue_free()
		actor.base_character.set_coat_tint(Color("#8a583d"))
		actor.ai_style = outfit.get_item_text(index) if index > 0 else "balanced"
		if index > 0: BossWardrobe.apply(actor, outfit.get_item_text(index)))
	panel.add_child(outfit)
	var pair_toggle := CheckBox.new()
	pair_toggle.text = "Paired deathblow"
	pair_toggle.toggled.connect(func(value: bool):
		paired = value
		if value: set_view(1)
		partner.visible = value
		select_clip("deathblow" if value else "idle"))
	panel.add_child(pair_toggle)
	var capture := Button.new()
	capture.text = "Save frame to user://animation_review/"
	capture.pressed.connect(save_frame)
	panel.add_child(capture)
	var record := Button.new()
	record.text = "Export clip (30 FPS frames + HTML player)"
	record.pressed.connect(record_clip)
	panel.add_child(record)
	markers = Label.new()
	panel.add_child(markers)
	readout = Label.new()
	panel.add_child(readout)
	select_clip("idle")

func set_subject(index: int) -> void:
	subject.select(index)
	if index == 1:
		actor.ai_style = "oath"
		actor.visual.scale = Vector3.ONE*1.1
		EnemyAppearance.configure(actor,"oath")
	elif actor.has_node("OathEquipment"):
		actor.queue_free()
		actor = Fighter.new()
		actor.is_player = true
		add_child(actor)
		actor.set_physics_process(false)
		actor.anim_player.pause()
		actor.opponent = partner
		partner.opponent = actor
	clips.clear()
	for clip in actor.anim_player.get_animation_list(): clips.add_item(clip)
	select_clip("oath/oath_oathkeepers_exchange_0" if index == 1 else "idle")
	set_view(0)

func set_view(index: int) -> void:
	camera.position = [Vector3(0, 2, -6), Vector3(6, 2, 0), Vector3(0, 2, 6), Vector3(4, 2.6, -5)][index]
	camera.fov = 75
	if actor.has_node("OathEquipment"):
		camera.position *= 1.4
		camera.fov = 45
	camera.look_at(Vector3(0, 1.45, 0))

func select_clip(clip: String) -> void:
	selected = clip
	elapsed = 0.0
	actor.base_character.pose_driver.reset_blend()
	actor.anim_player.play(clip)
	actor.anim_player.pause()
	if paired:
		partner.base_character.pose_driver.reset_blend()
		partner.anim_player.play("deathblow_victim")
		partner.anim_player.pause()
	timeline.max_value = actor.anim_player.get_animation(clip).length
	for index in range(clips.item_count):
		if clips.get_item_text(index) == clip: clips.select(index)
	sample()

func _process(delta: float) -> void:
	if actor == null or recording: return
	if playing: elapsed = fposmod(elapsed + delta * playback_speed, timeline.max_value)
	sample()

func sample() -> void:
	actor.guarding = selected in ["block", "guard_walk", "deflect", "block_hit", "parry"]
	actor.attack_left = 1.0 if selected in ["light", "light_reverse", "heavy", "thrust", "sweep", "spin", "cross_cut", "double_cut", "overhead_cut", "advancing", "retreat"] or selected.begins_with("art_") else 0.0
	if selected.begins_with("oath/"):
		actor.attack_left = 1.0
		var clip := actor.anim_player.get_animation(selected)
		actor.hearts = 1 if int(clip.get_meta("phase",1)) == 2 else 3
		var weapon: String = clip.get_meta("weapon","sword")
		if elapsed < float(clip.get_meta("sheathed_until",0)): weapon = "sheathed"
		if selected == "oath/equip": weapon = "sword" if elapsed < .35 else ("equip_reach" if elapsed < .8 else "polearm")
		actor.get_node("OathEquipment").select_weapon(weapon)
		actor.get_node("OathEquipment").set_electric("_storm_" in selected)
	actor.healing_left = 1.0 if selected == "heal" else 0.0
	actor.combat_locked = selected in ["deathblow", "deathblow_victim"]
	actor.velocity = Vector3(0, 0, -Fighter.MOVE_SPEED) if selected in ["walk", "guard_walk"] else Vector3.ZERO
	actor.dash_direction = Vector3.FORWARD
	actor.anim_player.seek(elapsed, true)
	if paired:
		partner.combat_locked = true
		partner.anim_player.seek(elapsed, true)
	var attack := selected.trim_prefix("peril_")
	var profile := CombatRules.attack_profile(attack)
	var rate := 0.55 if selected == "peril_thrust" else 1.0
	var impact: float = float(profile.startup) / rate + (CombatRules.peril_windup(attack) if selected.begins_with("peril_") else 0.0)
	if selected.begins_with("oath/"): impact = float(actor.anim_player.get_animation(selected).get_meta("impact_time",0))
	actor.attack_impact_left = impact-elapsed
	markers.text = ""
	if actor.attack_left > 0 or selected.begins_with("peril_"):
		markers.text = "Profile impact: %.3f s | %s\nClip end: %.3f s (preview does not resolve hits)" % [impact, "STARTUP" if elapsed < impact else "FOLLOW-THROUGH", timeline.max_value]
	elif selected == "deathblow":
		markers.text = "Paired visual playback; use arena test for execution timing."
	timeline.set_value_no_signal(elapsed)
	readout.text = "%s  %.3f / %.3f s\nStatic preview: no hits, AI, or controller displacement." % [selected, elapsed, timeline.max_value]

func save_frame() -> void:
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://animation_review")
	var path := "user://animation_review/%s_%04d.png" % [selected, snapshot_index]
	snapshot_index += 1
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved ", ProjectSettings.globalize_path(path))

func record_clip() -> void:
	if recording or DisplayServer.get_name() == "headless": return
	recording = true
	var old_fps := Engine.max_fps
	var was_playing := playing
	playing = false
	Engine.max_fps = 30
	var directory := "user://animation_review/" + selected + ("_paired" if paired else "")
	DirAccess.make_dir_recursive_absolute(directory)
	var count := maxi(2, ceili(timeline.max_value * 30.0) + 1)
	actor.base_character.pose_driver.reset_blend()
	for frame in range(count):
		elapsed = minf(float(frame) / 30.0, timeline.max_value)
		sample()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(directory + "/frame_%04d.png" % frame)
	var file := FileAccess.open(directory + "/index.html", FileAccess.WRITE)
	file.store_string("<!doctype html><meta charset='utf-8'><title>Animation review</title><style>body{background:#20252c;color:white;font:16px sans-serif}img{max-width:100%%}</style><h1>%s</h1><button onclick='playing=!playing'>Pause / Resume</button><p>30 FPS sampled preview; no combat simulation.</p><img id='frame'><script>let i=0,playing=true;setInterval(()=>{document.getElementById('frame').src='frame_'+String(i).padStart(4,'0')+'.png';if(playing)i=(i+1)%%%d;},1000/30);</script>" % [selected, count])
	file.close()
	Engine.max_fps = old_fps
	playing = was_playing
	recording = false
	print("Recorded ", ProjectSettings.globalize_path(directory))
