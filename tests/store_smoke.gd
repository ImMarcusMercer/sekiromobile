extends SceneTree

func _initialize() -> void:
	create_timer(50).timeout.connect(func(): quit(1))
	check.call_deferred()

func store_button(menu: Node, id: String) -> Button:
	for child in menu.store_entries.get_children():
		if child is Button and child.get_meta("store_id","") == id: return child
	return null

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("store_"+str(OS.get_process_id()))
	root.get_node("CombatSound").effects_enabled = false
	var progress := PlayerProgress.current()
	progress.load_error = OK
	var session := GameSession.current()
	assert(progress.defaults().equipped_character == "original")
	assert(GamePreferences.current().defaults().base_character_model == "original")
	var legacy := {"version":1,"cleared_stages":[1],"credits":1000,"skill_points":3,"xp":25,"inventory":{"vitality_flask":7}}
	var file := FileAccess.open(progress.save_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	progress.load_profile()
	assert(progress.load_error == OK and progress.data.version == 2 and progress.data.credits == 1000)
	assert(progress.data.cleared_stages == [1] and progress.data.skill_points == 3 and progress.item_count("vitality_flask") == 7)
	assert(progress.data.owned_characters == ["original"] and session.base_character_choice == "original")
	GamePreferences.current().data.base_character_model = "samurai"
	GamePreferences.current().changed.emit()
	assert(session.base_character_choice == "original","Old free Samurai preferences cannot bypass store ownership")
	assert(GamePreferences.current().set_option("base_character_model","samurai") == ERR_UNAUTHORIZED)
	for quantity in [0,-1,100,2.5,NAN]: assert(progress.purchase_item("vitality_flask",quantity) == ERR_INVALID_PARAMETER)
	assert(progress.purchase_item("unknown") == ERR_INVALID_PARAMETER)
	assert(progress.purchase_item("vitality_flask",3) == OK)
	assert(progress.data.credits == 970 and progress.item_count("vitality_flask") == 10)
	assert(progress.purchase_art("piercing_gale") == OK)
	var balance: int = progress.data.credits
	assert(progress.purchase_art("piercing_gale") != OK and progress.data.credits == balance)
	assert(progress.purchase_character("samurai") == OK and progress.data.credits == balance-300)
	assert(session.base_character_choice == "samurai" and progress.owns_character("samurai"))
	assert(progress.purchase_character("samurai") == ERR_ALREADY_EXISTS)
	progress.load_profile()
	assert(progress.selected_character() == "samurai" and session.base_character_choice == "samurai")
	assert(progress.equip_character("original") == OK and session.base_character_choice == "original")
	var invalid := progress.data.duplicate(true)
	invalid.owned_characters = ["original"]
	invalid.equipped_character = "samurai"
	assert(progress.validated(invalid).is_empty())
	var fresh := progress.defaults()
	fresh.credits = 1000
	assert(progress.commit(fresh) == OK)
	var poor := fresh.duplicate(true)
	poor.credits = 0
	assert(progress.commit(poor) == OK)
	var poor_snapshot := progress.data.duplicate(true)
	assert(progress.purchase_character("samurai") == ERR_UNAVAILABLE and progress.data == poor_snapshot)
	assert(progress.purchase_item("vitality_flask",2) == ERR_UNAVAILABLE and progress.data == poor_snapshot)
	assert(progress.commit(fresh) == OK)
	var valid_path := progress.save_path
	var before := progress.data.duplicate(true)
	progress.save_path = "user://store_missing_"+str(OS.get_process_id())+"/profile.json"
	assert(progress.purchase_character("samurai") != OK and progress.data == before)
	assert(progress.purchase_item("vitality_flask",2) != OK and progress.data == before)
	progress.save_path = valid_path
	progress.load_error = ERR_FILE_CORRUPT
	assert(progress.purchase_character("samurai") != OK and progress.data == before)
	progress.load_error = OK
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var menu = load(GameSession.MENU_SCENE).instantiate()
	root.add_child(menu)
	current_scene = menu
	assert(menu.hero.base_character_model == "original")
	if DisplayServer.get_name() != "headless":
		await create_timer(.2).timeout
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute("res://builds/validation/store")
		root.get_texture().get_image().save_png("res://builds/validation/store/original-default.png")
	menu.show_store("items")
	var quantity: SpinBox = menu.menu_column.find_child("StoreQuantity",true,false)
	quantity.value = 5
	assert(is_instance_valid(quantity) and menu.store_quantity == 5,"Quantity editing must keep its control alive")
	assert(store_button(menu,"vitality_flask").text.contains("50 credits"))
	if DisplayServer.get_name() != "headless":
		await create_timer(.2).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://builds/validation/store/item-shop.png")
	store_button(menu,"vitality_flask").pressed.emit()
	assert(progress.item_count("vitality_flask") == 5 and progress.data.credits == 950)
	menu.show_store("characters")
	assert(menu.breadcrumb.text.contains("STORE"))
	if DisplayServer.get_name() != "headless":
		await create_timer(.2).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://builds/validation/store/samurai-locked.png")
	store_button(menu,"samurai").pressed.emit()
	assert(menu.character_purchase.visible)
	menu.character_purchase.hide()
	assert(progress.data.credits == 950 and not progress.owns_character("samurai"))
	store_button(menu,"samurai").pressed.emit()
	menu.character_purchase.confirmed.emit()
	menu.character_purchase.hide()
	assert(progress.data.credits == 650 and progress.owns_character("samurai"))
	assert(menu.hero.base_character_model == "samurai" and session.base_character_choice == "samurai")
	assert(menu.hero.base_character.get_node("SamuraiSecondBase").supplied_katana.get_parent() == menu.hero.katana_model)
	if DisplayServer.get_name() != "headless":
		await create_timer(.3).timeout
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute("res://builds/validation/store")
		root.get_texture().get_image().save_png("res://builds/validation/store/samurai-owned.png")
	store_button(menu,"original").pressed.emit()
	assert(progress.data.credits == 650 and menu.hero.base_character_model == "original")
	progress.load_profile()
	assert(progress.selected_character() == "original" and progress.owns_character("samurai"))
	menu.navigate_back()
	assert(menu.page == "main")
	menu.queue_free()
	await process_frame
	await process_frame
	print("PASS store: legacy-save migration, original default, ownership gate, bulk items/arts, duplicate/insufficient-safe transactions, failed-save rollback, persistent cosmetic equip, real Samurai/katana menu swap, confirmation and quantity focus")
	quit()
