extends SceneTree

var menu: Node

func _initialize() -> void:
	create_timer(60).timeout.connect(func(): quit(1))
	run.call_deferred()

func wait_frames(count := 28) -> void:
	for frame in range(count): await process_frame

func choice(caption: String) -> Button:
	for b in menu.find_children("*","Button",true,false):
		if b.text == caption or b.get_meta("nav_key","") == caption: return b
	return null

func tap(b: Button) -> void:
	assert(is_instance_valid(b) and not b.disabled)
	b.grab_focus()
	var point := b.get_global_rect().get_center()
	var touch := InputEventScreenTouch.new(); touch.index = 6; touch.position = point; touch.pressed = true
	Input.parse_input_event(touch); await process_frame
	touch.pressed = false; Input.parse_input_event(touch)
	await wait_frames()

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("menu_recording")
	root.get_node("CombatSound").effects_enabled = false
	var progress := PlayerProgress.current()
	progress.data.credits = 700; progress.data.xp = 525; progress.data.cleared_stages = range(1,17)
	progress.data.owned_arts.append("spear_pierce")
	GameSession.current().unlocked_bosses.assign(["gate_warden","storm_heir"])
	menu = load(GameSession.MENU_SCENE).instantiate(); root.add_child(menu); current_scene = menu
	root.grab_focus()
	await wait_frames(45)
	# A real gamepad accept activates the focused navigation entry.
	choice("Single Player").grab_focus()
	var accept := InputEventJoypadButton.new(); accept.button_index = JOY_BUTTON_A; accept.pressed = true
	Input.parse_input_event(accept); Input.flush_buffered_events(); await process_frame
	accept = InputEventJoypadButton.new(); accept.button_index = JOY_BUTTON_A; accept.pressed = false
	Input.parse_input_event(accept); Input.flush_buffered_events()
	await wait_frames(); assert(menu.page == "single_player")
	await tap(choice("Campaign")); assert(menu.page == "campaign")
	await tap(menu.find_child("ChapterCard03",true,false)); assert(menu.page == "chapter")
	var stage_button: Button
	for b in menu.find_children("*","Button",true,false):
		if str(b.get_meta("nav_key","")).begins_with("Stage 17"): stage_button = b
	await tap(stage_button); assert(menu.page == "stage_preview" and not menu.stage_confirmation.visible)
	await tap(choice("Start Match")); assert(menu.stage_confirmation.visible)
	await wait_frames(); menu.navigate_back(); await wait_frames()
	menu.show_main(); await wait_frames()
	await tap(choice("Store")); assert(menu.page == "store")
	await tap(choice("steadfast_charm")); assert(progress.data.credits == 700)
	await tap(choice("+")); await tap(choice("Purchase"))
	assert(progress.item_count("steadfast_charm") == 2)
	await tap(choice("Equipment"))
	await tap(menu.find_child("ArtSlot2",true,false)); await tap(choice("Spear · Needle Pierce"))
	await tap(choice("Equip Selection")); assert(progress.data.art_slots[1] == "spear_pierce")
	menu.show_store("characters"); await wait_frames()
	await tap(choice("samurai")); await wait_frames(40)
	var touch := InputEventScreenTouch.new(); touch.index = 8; touch.pressed = true; touch.position = menu.screens.preview.get_global_rect().get_center()
	Input.parse_input_event(touch); await process_frame
	for frame in range(25):
		var drag := InputEventScreenDrag.new(); drag.index = 8; drag.position = touch.position+Vector2(frame*5,0); drag.relative = Vector2(5,0)
		Input.parse_input_event(drag); await process_frame
	touch.pressed = false; Input.parse_input_event(touch); await wait_frames()
	menu.show_options(); await wait_frames(); await tap(choice("Graphics"))
	await tap(choice("Low")); await wait_frames()
	menu.show_multiplayer(); await wait_frames(35)
	print("PASS recorded real gamepad accept, touch chapter/stage selection, modal cancel, item quantity/purchase, loadout equip, unowned Samurai preview/drag and graphics preset controls; no gameplay launch")
	quit()
