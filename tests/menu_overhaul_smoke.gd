extends SceneTree

func _initialize() -> void:
	create_timer(120).timeout.connect(func(): quit(1))
	run.call_deferred()

func settle() -> void:
	for frame in range(4): await process_frame

func find_button(parent: Node, title: String) -> Button:
	for node in parent.find_children("*","Button",true,false):
		if node.text == title: return node
	return null

func product(menu: Node, id: String) -> Button:
	for node in menu.find_children("*","Button",true,false):
		if node.get_meta("store_id","") == id: return node
	return null

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("menu_overhaul_"+str(OS.get_process_id()))
	root.get_node("CombatSound").effects_enabled = false
	root.size = Vector2i(1280,720); root.content_scale_size = Vector2i(1280,720)
	var p := PlayerProgress.current(); p.load_error = OK
	var original_accept_bindings := InputMap.action_get_events("ui_accept").size()
	var fresh := p.defaults(); fresh.credits = 1000; fresh.skill_points = 3
	assert(p.commit(fresh) == OK)
	var menu = load(GameSession.MENU_SCENE).instantiate(); root.add_child(menu); current_scene = menu
	await settle()
	assert(menu.page == "main" and menu.screens.preview_visible())
	assert(menu.hero.rotation.y > 2 and not menu.hero.is_physics_processing())
	menu.show_campaign(); await settle()
	assert(CampaignCatalog.STAGES.size() == 54 and CampaignCatalog.CHAPTERS.size() == 9)
	var chapters: Array[Node] = menu.find_children("ChapterCard*","Button",true,false)
	assert(chapters.size() == 9 and not chapters[0].disabled and chapters[1].disabled)
	chapters[0].pressed.emit(); await settle(); assert(menu.page == "chapter")
	menu.preview_stage(1); await settle()
	assert(menu.page == "stage_preview" and not menu.stage_confirmation.visible)
	find_button(menu,"Start Match").pressed.emit(); assert(menu.stage_confirmation.visible)
	menu.navigate_back(); assert(not menu.stage_confirmation.visible and menu.pending_stage_id == 0)
	menu.show_store("items"); await settle()
	assert(not menu.screens.preview_visible())
	product(menu,"steadfast_charm").pressed.emit(); assert(p.data.credits == 1000)
	product(menu,"vitality_flask").pressed.emit(); menu.store_quantity = 2; menu.screens.select_product("vitality_flask")
	var purchase := find_button(menu,"Purchase")
	purchase.pressed.emit(); purchase.pressed.emit(); await settle()
	assert(p.item_count("vitality_flask") == 2 and p.data.credits == 980,"Duplicate same-frame purchase must be ignored")
	menu.show_store("arts"); await settle()
	product(menu,"spear_pierce").pressed.emit(); assert(p.data.credits == 980)
	find_button(menu,"Learn Combat Art").pressed.emit(); await settle()
	assert(p.data.owned_arts.has("spear_pierce") and p.data.credits == 890)
	product(menu,"mortal_draw").grab_focus(); await settle()
	var store_scroll: ScrollContainer = menu.find_child("StoreGrid",true,false)
	assert(store_scroll.scroll_vertical > 0)
	menu.show_equipment(); await settle(); menu.navigate_back(); await settle()
	assert(menu.page == "store" and menu.store_category == "arts")
	assert(root.gui_get_focus_owner().get_meta("store_id","") == "mortal_draw")
	assert(menu.find_child("StoreGrid",true,false).scroll_vertical > 0,"Returning restores the focused Art and scroll position")
	menu.show_store("characters"); await settle()
	product(menu,"samurai").pressed.emit(); await settle()
	assert(menu.hero.base_character_model == "samurai" and not p.owns_character("samurai"))
	menu.show_main(); await settle()
	assert(menu.hero.base_character_model == "original","An unowned preview must never replace the equipped main-menu model")
	menu.show_store("characters"); product(menu,"samurai").pressed.emit(); await settle()
	find_button(menu,"Purchase Character").pressed.emit(); assert(menu.character_purchase.visible)
	menu.navigate_back(); assert(not menu.character_purchase.visible and p.data.credits == 890)
	find_button(menu,"Purchase Character").pressed.emit(); menu.character_purchase.confirmed.emit(); menu.character_purchase.hide(); await settle()
	assert(p.owns_character("samurai") and p.selected_character() == "samurai" and p.data.credits == 590)
	menu.show_equipment(); await settle()
	assert(menu.find_children("ArtSlot*","Button",true,false).size() == 3 and menu.find_children("ItemSlot*","Button",true,false).size() == 2)
	assert(menu.menu_column.find_children("*","OptionButton",true,false).is_empty())
	menu.screens.equipment_choice = "spear_pierce"
	find_button(menu,"Equip Selection").pressed.emit(); await settle()
	assert(p.data.art_slots[0] == "spear_pierce")
	find_button(menu,"Save Set 1").pressed.emit(); await settle()
	assert(p.data.loadouts.has("Set 1") and not find_button(menu,"Use Set 1").disabled)
	menu.show_options(); await settle()
	assert(not menu.screens.preview_visible() and menu.screens.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED)
	menu.settings_panel.open_section("graphics"); await settle()
	assert(menu.settings_panel.find_children("*","OptionButton",true,false).is_empty())
	var graphics_before: int = GamePreferences.current().data.environment_detail
	assert(GamePreferences.current().set_option("render_scale",.75) == OK)
	assert(GamePreferences.current().data.environment_detail == graphics_before,"Custom scale cannot force environment High")
	menu.show_multiplayer(); await settle()
	assert(find_button(menu,"Classic") == null) # Cards have structured captions, not launch buttons.
	var stock: Dictionary = p.data.inventory.duplicate(true)
	menu.show_online_mode("practice"); await settle()
	assert(menu.find_child("LanRoom",true,false) is LanLobby)
	menu.navigate_back(); await settle(); assert(menu.page == "multiplayer" and p.data.inventory == stock)
	menu.show_private_online(); await settle(); assert(menu.find_child("OnlineRoom",true,false) is OnlineLobby)
	menu.navigate_back(); await settle()
	menu.show_main(); await settle()
	var before_rotation: float = menu.hero.rotation.y
	var touch := InputEventScreenTouch.new(); touch.index = 7; touch.pressed = true
	touch.position = menu.screens.preview.get_global_rect().get_center(); Input.parse_input_event(touch)
	await process_frame
	var drag := InputEventScreenDrag.new(); drag.index = 7; drag.relative = Vector2(90,0); drag.position = touch.position+drag.relative; Input.parse_input_event(drag)
	await process_frame
	touch.pressed = false; Input.parse_input_event(touch); await process_frame
	assert(not is_equal_approx(before_rotation,menu.hero.rotation.y),"Real touch drag must rotate the bounded preview")
	menu.screens.restore_focus(); await settle()
	var single: Button = find_button(menu,"Single Player"); single.grab_focus()
	var down := InputEventJoypadButton.new(); down.button_index = JOY_BUTTON_DPAD_DOWN; down.pressed = true
	root.push_input(down); await process_frame
	var released := InputEventJoypadButton.new(); released.button_index = JOY_BUTTON_DPAD_DOWN; root.push_input(released)
	await settle(); assert(root.gui_get_focus_owner().get_meta("nav_key","") == "Multiplayer")
	var accept := InputEventJoypadButton.new(); accept.button_index = JOY_BUTTON_A; accept.pressed = true; root.push_input(accept); await process_frame
	accept = InputEventJoypadButton.new(); accept.button_index = JOY_BUTTON_A; root.push_input(accept); await settle()
	assert(menu.page == "multiplayer")
	var escape := InputEventKey.new(); escape.keycode = KEY_ESCAPE; escape.pressed = true
	root.push_input(escape); await settle(); assert(menu.page == "main")
	menu.process_mode = Node.PROCESS_MODE_DISABLED
	assert(menu.controller_bindings.added.is_empty(),"Hidden multiplayer lobby must not add combat bindings")
	menu.process_mode = Node.PROCESS_MODE_INHERIT
	assert(not menu.controller_bindings.added.is_empty())
	var snapshot := p.data.duplicate(true); p.load_profile(); assert(p.data == snapshot)
	print("PASS menu overhaul: chapter gates, explicit stage confirmation, inspect-before-buy, duplicate purchase guard, character confirmation/preview/ownership, 3+2 equipment slots, loadouts, full-width settings, no forced High, unchanged lobby adapters/inventory, real touch rotation and save reload")
	menu.queue_free(); await settle()
	assert(InputMap.action_get_events("ui_accept").size() == original_accept_bindings,"Menu gamepad mappings must be removed before gameplay")
	quit()
