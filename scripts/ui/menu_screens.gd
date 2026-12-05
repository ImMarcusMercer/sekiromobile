extends Control

const CARD = preload("res://scenes/ui/components/MenuCard.tscn")
const GOLD := Color("#cbb78a")
var m: Node
var shell: MarginContainer
var content: VBoxContainer
var actions: HBoxContainer
var title: Label
var profile: Label
var preview: SubViewportContainer
var preview_panel: VBoxContainer
var viewport: SubViewport
var chapter := 0
var selected_boss := ""
var selected_product := {"items":"vitality_flask","arts":"whirlwind","characters":"original"}
var preview_character := ""
var slot_arts := true
var slot_index := 0
var equipment_choice := "__current__"
var history: Array[String] = []
var memories := {}
var built := false
var buying := false
var details: VBoxContainer
var grids: Array[GridContainer] = []
var fade: Tween
var main_spacer: Control
var main_shade: TextureRect

func setup(owner_: Node) -> void:
	m = owner_
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var background := ColorRect.new(); background.color = Color("#080f12")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background); background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell = preload("res://scenes/ui/components/ScreenShell.tscn").instantiate()
	add_child(shell)
	content = shell.get_node("Layout/Body/Content")
	title = shell.get_node("Layout/Header/Title")
	profile = shell.get_node("Layout/Header/Profile")
	actions = shell.get_node("Layout/Footer/Actions")
	m.menu_column = content; m.detail = shell.get_node("Layout/Footer/Context"); m.breadcrumb = title
	shell.get_node("Layout/Footer/Back").pressed.connect(back)
	var progression := Button.new(); progression.text = "Profile"; progression.custom_minimum_size = Vector2(90,46)
	shell.get_node("Layout/Header").add_child(progression)
	progression.pressed.connect(func(): open("progression"))
	preview_panel = VBoxContainer.new(); preview_panel.name = "CharacterPreview"
	preview_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_panel.size_flags_stretch_ratio = 4
	shell.get_node("Layout/Body").add_child(preview_panel)
	main_spacer = Control.new(); main_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL; main_spacer.size_flags_stretch_ratio = 5.7
	shell.get_node("Layout/Body").add_child(main_spacer)
	main_spacer.hide()
	preview = SubViewportContainer.new(); preview.name = "CharacterViewport"
	preview.stretch = true; preview.mouse_filter = Control.MOUSE_FILTER_STOP
	preview.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed: m.begin_showcase_drag(-2); preview.accept_event()
		elif event is InputEventScreenTouch and event.pressed: m.begin_showcase_drag(event.index); preview.accept_event())
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_panel.add_child(preview)
	preview.resized.connect(func(): m.fit_showcase.call_deferred(m.hero))
	viewport = SubViewport.new(); viewport.name = "StudioViewport"
	viewport.gui_disable_input = true
	viewport.size = Vector2i(480,560); viewport.own_world_3d = true
	preview.add_child(viewport)
	m.stage_root = Node3D.new(); viewport.add_child(m.stage_root)
	for node in m.get_children():
		if node is Node3D or node is WorldEnvironment:
			m.remove_child(node); m.stage_root.add_child(node)
	main_shade = TextureRect.new(); main_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0,.38,.66,1])
	ramp.colors = PackedColorArray([Color(.02,.04,.05,.98),Color(.02,.04,.05,.92),Color(.02,.04,.05,.18),Color(.02,.04,.05,0)])
	var texture := GradientTexture2D.new(); texture.gradient = ramp; texture.fill_from = Vector2.ZERO; texture.fill_to = Vector2.RIGHT
	main_shade.texture = texture; main_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(main_shade); move_child(main_shade,1)
	main_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); main_shade.hide()
	for node in [shell,shell.get_node("Layout"),shell.get_node("Layout/Header"),shell.get_node("Layout/Divider"),shell.get_node("Layout/Body"),content,shell.get_node("Layout/Footer"),profile,title,m.detail,actions]:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(layout)

func label(parent: Node, text: String, size_: int = 18, color := Color("#e9e5d9")) -> Label:
	var result := Label.new(); result.text = text
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.add_theme_font_size_override("font_size",size_)
	result.add_theme_color_override("font_color",color)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(result)
	return result

func button(parent: Node, text: String, action: Callable, primary := false) -> Button:
	var result := Button.new(); result.text = text
	result.custom_minimum_size = Vector2(0,48)
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.set_meta("nav_key",text)
	if primary: result.theme_type_variation = "MenuPrimary"
	result.pressed.connect(action)
	parent.add_child(result)
	return result

func panel(parent: Node) -> VBoxContainer:
	var p := PanelContainer.new(); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var box := VBoxContainer.new(); box.add_theme_constant_override("separation",12); p.add_child(box)
	return box

func scroll(parent: Node, key := "ContentScroll") -> VBoxContainer:
	var s := MenuScroll.new(); s.name = key
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(s)
	var box := VBoxContainer.new(); box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation",12); s.add_child(box)
	return box

func grid(parent: Node, columns := 3) -> GridContainer:
	var result := GridContainer.new(); result.columns = columns
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.add_theme_constant_override("h_separation",12); result.add_theme_constant_override("v_separation",12)
	result.set_meta("max_columns",columns)
	parent.add_child(result); grids.append(result)
	result.resized.connect(func(): result.columns = clampi(int(result.size.x/182),1,columns))
	return result

func card(parent: Node, caption: String, status: String, action: Callable, texture: Texture2D = null, image := false, key := "") -> Button:
	var result = CARD.instantiate()
	parent.add_child(result); result.configure(caption,status,texture,image)
	result.set_meta("nav_key",key if not key.is_empty() else caption)
	result.pressed.connect(action)
	result.focus_entered.connect(func(): m.detail.text = result.tooltip_text.replace("\n"," · "))
	result.mouse_entered.connect(func(): m.detail.text = result.tooltip_text.replace("\n"," · "))
	return result

func thumb(arena: int) -> Texture2D:
	var paths := ["ember_rooftop","reed_field","celestial_court","ravine_bridge","echo_monastery"]
	var path: String = "res://assets/ui/thumbnails/"+str(paths[clampi(arena,0,4)])+".png"
	return load(path) if ResourceLoader.exists(path) else UIIcons.get_icon("arena")

func refresh_profile() -> void:
	if is_instance_valid(profile):
		var p := PlayerProgress.current()
		profile.text = "LV %d   ·   %d Credits   ·   %d SP" % [p.player_level(),p.data.credits,p.data.skill_points]

func key() -> String:
	return m.page+":"+str(chapter)+":"+m.store_category

func remember() -> void:
	if not built: return
	var state := {"focus":"","scrolls":{}}
	var focused := get_viewport().gui_get_focus_owner()
	if is_instance_valid(focused): state.focus = focused.get_meta("nav_key","")
	for s in content.find_children("*","ScrollContainer",true,false): state.scrolls[str(s.name)] = s.scroll_vertical
	memories[key()] = state

func restore_focus() -> void:
	if not built or not is_inside_tree(): return
	var state: Dictionary = memories.get(key(),{})
	var selected: Control
	for b in content.find_children("*","BaseButton",true,false):
		if b.disabled or not b.is_visible_in_tree(): continue
		if selected == null: selected = b
		if str(b.get_meta("nav_key","")) == str(state.get("focus","")): selected = b; break
	if is_instance_valid(selected): selected.grab_focus()
	for s in content.find_children("*","ScrollContainer",true,false):
		if state.get("scrolls",{}).has(str(s.name)): s.scroll_vertical = state.scrolls[str(s.name)]

func open(id: String, track := true, save_state := true) -> void:
	if save_state: remember()
	m.stop_art_preview()
	if built and id != m.page and track: history.append(m.page)
	if m.page == "lan" and id != "lan": NetworkManager.current().leave()
	if m.page == "online_private" and id != "online_private": OnlineSessionController.current().leave_room()
	m.showcase_pointer = -1; m.page = id
	for parent in [content,actions]:
		for child in parent.get_children(): parent.remove_child(child); child.queue_free()
	grids.clear(); refresh_profile(); m.detail.text = ""
	shell.get_node("Layout/Footer/Back").visible = id != "main"
	shell.get_node("Layout/Footer").visible = id != "main"
	title.text = str({"main":"","single_player":"Single Player","campaign":"Campaign","chapter":"Campaign · Chapter %02d" % (chapter+1),"stage_preview":"Encounter Details","store":"Store","equipment":"Equipment","reflections":"Reflection of Strength","options":"Options","lan":"LAN Practice","online_private":"Private Online · Preview","progression":"Player Profile","dev_mode":"Dev Mode"}.get(id,id.replace("_"," ").capitalize()))
	preview_character = ""
	set_preview(id in ["main","single_player","stage_preview","boss_preview","art_preview","cosmetics","dev_mode"] or id == "store" and m.store_category == "characters")
	match id:
		"main": main_screen()
		"single_player": single_screen()
		"campaign": campaign_screen()
		"chapter": chapter_screen()
		"stage_preview": stage_screen()
		"boss_preview": boss_preview_screen()
		"art_preview": art_preview_screen()
		"demo": demo_screen()
		"store": store_screen()
		"equipment": equipment_screen()
		"reflections", "optional": bosses_screen(id == "optional")
		"options": options_screen()
		"multiplayer": multiplayer_screen()
		"lan", "online_private": lobby_screen(id)
		"training", "move_practice", "challenges", "offline_duels", "supplies", "progression", "dev_mode", "trials", "records", "cosmetics": extra_screen(id)
		_: label(content,"This online mode is not available yet.")
	m.update_cinematic_pose()
	built = true
	if fade != null and fade.is_valid(): fade.kill()
	content.modulate.a = .35
	fade = create_tween(); fade.tween_property(content,"modulate:a",1.0,.16)
	layout.call_deferred(); restore_focus.call_deferred()

func set_preview(enabled: bool) -> void:
	var backdrop: bool = m.page == "main"
	if backdrop and preview.get_parent() != self:
		preview.reparent(self); move_child(preview,1)
		preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	elif not backdrop and preview.get_parent() != preview_panel:
		preview.reparent(preview_panel)
		preview.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		preview.size = Vector2.ZERO
	preview.visible = enabled
	preview_panel.visible = enabled and not backdrop
	main_spacer.visible = backdrop
	main_shade.visible = backdrop
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_DISABLED
	m.stage_root.process_mode = Node.PROCESS_MODE_INHERIT if enabled else Node.PROCESS_MODE_DISABLED
	content.size_flags_stretch_ratio = 4.3 if m.page == "main" else (6 if m.page == "single_player" else 7)
	preview_panel.size_flags_stretch_ratio = 5.7 if m.page == "main" else (4 if m.page == "single_player" else 3)
	if m.page == "art_preview":
		content.size_flags_stretch_ratio = 2.6; preview_panel.size_flags_stretch_ratio = 7.4
	var characters: bool = m.page == "store" and m.store_category == "characters"
	if enabled and m.page not in ["stage_preview","boss_preview"]:
		if m.showcase_enemy or not characters and m.hero.base_character_model != GameSession.current().base_character_choice:
			m.create_showcase({})
		elif not characters: m.hero.anim_player.play("idle")

func preview_visible() -> bool: return is_instance_valid(preview) and preview.is_visible_in_tree()

func switch_store(category: String) -> void:
	remember()
	m.store_category = category
	open("store",m.page != "store",false)

func layout() -> void:
	if not is_inside_tree() or get_viewport() == null or not is_instance_valid(shell): return
	var bounds := ControlLayout.safe_rect(get_viewport())
	var available := get_viewport().get_visible_rect().size
	shell.offset_left = bounds.position.x; shell.offset_top = bounds.position.y
	shell.offset_right = bounds.end.x-available.x; shell.offset_bottom = bounds.end.y-available.y
	var preferences := GamePreferences.current().data
	m.update_cinematic_pose()
	var low: bool = float(preferences.render_scale) <= .75
	preview.stretch_shrink = 2 if low else 1
	for child in m.stage_root.get_children():
		if child is DirectionalLight3D: child.shadow_enabled = int(preferences.shadow_quality) > 0
		if child is CPUParticles3D: child.emitting = preview_visible() and not low and float(preferences.particle_density) > .5
	for g in grids:
		if is_instance_valid(g): g.columns = clampi(int(g.size.x/182),1,int(g.get_meta("max_columns",3)))

func back() -> void:
	if is_instance_valid(m.stage_confirmation) and m.stage_confirmation.visible:
		m.stage_confirmation.hide(); m.pending_stage_id = 0; restore_focus(); return
	if is_instance_valid(m.character_purchase) and m.character_purchase.visible:
		m.character_purchase.hide(); restore_focus(); return
	if m.page == "options" and is_instance_valid(m.settings_panel) and m.settings_panel.navigate_back(): return
	if m.page == "main":
		quit_confirmation(); return
	if not history.is_empty(): open(history.pop_back(),false)
	else: open("main",false)

func quit_confirmation() -> void:
	var dialog := ConfirmationDialog.new(); dialog.title = "Leave Mortal Blade?"
	dialog.dialog_text = "Your saved progress will be kept."
	dialog.theme = UITheme.dialog(); dialog.theme.merge_with(shell.theme); m.add_child(dialog)
	dialog.confirmed.connect(func(): get_tree().quit())
	dialog.canceled.connect(func(): dialog.queue_free(); restore_focus())
	dialog.popup_centered(Vector2i(400,160))

func main_screen() -> void:
	var brand := Control.new(); brand.custom_minimum_size.y = 82; content.add_child(brand)
	var mark := TextureRect.new(); mark.texture = preload("res://assets/ui/mortal_blade_mark.svg")
	brand.add_child(mark); mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var logo := label(brand,"MORTAL BLADE",48)
	logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	logo.offset_top = 10; logo.autowrap_mode = TextServer.AUTOWRAP_OFF
	logo.add_theme_font_override("font",m.TITLE_FONT)
	label(content,"T H E   L A S T   O A T H",18,GOLD)
	var nav := scroll(content)
	nav.add_theme_constant_override("separation",6)
	for item in [["Single Player","single_player"],["Multiplayer","multiplayer"],["Store","store"],["Reflection of Strength","reflections"],["Options","options"]]:
		main_entry(nav,item[0],func(): open(item[1]))
	if GameSession.demo_mode_available(): main_entry(nav,"Demo Mode",func(): open("demo"))
	if GameSession.dev_mode_available(): main_entry(nav,"Dev Mode",func(): open("dev_mode"))
	if not OS.has_feature("android"): main_entry(nav,"Quit",quit_confirmation)

func main_entry(parent: Node, caption: String, action: Callable) -> void:
	var entry := button(parent,caption,action)
	entry.alignment = HORIZONTAL_ALIGNMENT_LEFT
	entry.icon = UIIcons.for_label(caption); entry.expand_icon = true
	entry.add_theme_font_size_override("font_size",24)
	var style := entry.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
	style.bg_color = Color.TRANSPARENT; style.set_border_width_all(0); style.border_width_bottom = 1
	style.border_color = Color(.65,.56,.36,.2)
	style.content_margin_top = 8; style.content_margin_bottom = 8
	entry.add_theme_stylebox_override("normal",style)
	for state in ["hover","pressed","hover_pressed"]:
		var active := entry.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		active.content_margin_top = 8; active.content_margin_bottom = 8
		entry.add_theme_stylebox_override(state,active)

func demo_screen() -> void:
	if not GameSession.demo_mode_available():
		open.call_deferred("main"); return
	label(content,"PROJECT PRESENTATION",28,GOLD)
	label(content,"Fight Dusk Father and The Last Oath. Available to everyone; no campaign unlocks required. Each fight starts fresh with temporary supplies.",20)
	var g := grid(content,2)
	card(g,"Dusk Father","Direct boss fight",func(): GameSession.current().start_demo("dusk_father"),thumb(int(CampaignCatalog.boss("dusk_father").arena)),true)
	card(g,"The Last Oath","All three combat phases",func(): GameSession.current().start_demo("last_oath"),thumb(int(CampaignCatalog.boss("last_oath").arena)),true)
	button(actions,"Fight Both",func(): GameSession.current().start_demo(),true)

func single_screen() -> void:
	var progress := PlayerProgress.current(); var checkpoint := GameSession.current().read_checkpoint()
	var id: int = int(checkpoint.get("stage_id",progress.next_stage()))
	var entry := CampaignCatalog.stage(id)
	var box := panel(content)
	label(box,"CONTINUE ADVENTURE",16,GOLD)
	label(box,"Chapter %02d · Stage %d" % [(id-1)/6+1,id],23)
	label(box,str(entry.get("title","Adventure")),20)
	label(box,str(entry.get("goal","")),16,Color("#aebbb8"))
	label(box,"Saved encounter checkpoint" if not checkpoint.is_empty() else "Next unlocked encounter",15,GOLD)
	button(box,"Resume saved run" if not checkpoint.is_empty() else "Continue",func():
		if not checkpoint.is_empty(): GameSession.current().resume_checkpoint()
		else: m.preview_stage(id)
	,true)
	var g := grid(content,2)
	for item in [["Campaign","Nine chapters. Fifty-four encounters.","campaign","campaign"],["Equipment","Three Arts. Two supplies. Your approach.","equipment","bag"],["Training","Learn, rehearse and refine.","training","shield"],["Challenges","Optional bosses and offline duels.","challenges","rank"]]:
		card(g,item[0],item[1],func(): open(item[2]),UIIcons.get_icon(item[3]))

func campaign_screen() -> void:
	var p := PlayerProgress.current()
	var g := grid(scroll(content),3)
	for index in CampaignCatalog.CHAPTERS.size():
		var info: Dictionary = CampaignCatalog.CHAPTERS[index]
		var count := 0
		for id in range(index*6+1,index*6+7):
			if p.data.cleared_stages.has(id): count += 1
		var unlocked := p.stage_unlocked(index*6+1)
		var c = card(g,"%02d  %s" % [index+1,info.name],"%d / 6 cleared" % count if unlocked else "Locked",func(): chapter = index; open("chapter"),thumb(info.arena),true,"chapter_"+str(index))
		c.name = "ChapterCard%02d" % (index+1); c.disabled = not unlocked
		if not unlocked: c.modulate = Color(.65,.65,.65,1)
		c.select_card(index == (p.next_stage()-1)/6)
	button(actions,"Equipment",func(): open("equipment"))
	button(actions,"Continue · Stage %d" % p.next_stage(),func(): m.preview_stage(p.next_stage()),true)

func chapter_screen() -> void:
	var region: Dictionary = CampaignCatalog.CHAPTERS[chapter]
	label(content,str(region.name),24,GOLD)
	label(content,str(region.lore),16,Color("#aebbb8"))
	var g := grid(scroll(content),3)
	for id in range(chapter*6+1,chapter*6+7):
		var entry := CampaignCatalog.stage(id)
		var unlocked := PlayerProgress.current().stage_unlocked(id)
		var boss := not str(entry.boss).is_empty()
		var caption := "Stage %d · %s" % [id,entry.title if unlocked or not boss else "Boss encounter"]
		var status := "Cleared" if PlayerProgress.current().data.cleared_stages.has(id) else ("Available" if unlocked else "Locked")
		var c := card(g,caption,("BOSS · " if boss else "")+status,func(): m.preview_stage(id),thumb(entry.arena),true)
		c.disabled = not unlocked
		if unlocked:
			c.status.text += " · "+str(entry.enemy)+"\n"+str(entry.goal)
			c.status.max_lines_visible = 3
		if boss: c.status.add_theme_color_override("font_color",Color("#d6a691"))
		c.tooltip_text += "\n"+str(entry.goal) if unlocked else ""

func stage_screen() -> void:
	var entry := CampaignCatalog.stage(m.selected_stage_id)
	if entry.is_empty(): return
	m.create_showcase(entry)
	var box := panel(content)
	label(box,"CHAPTER %02d · STAGE %d" % [(int(entry.id)-1)/6+1,entry.id],16,GOLD)
	label(box,str(entry.title),28)
	label(box,"Opponent · "+str(entry.enemy),20)
	label(box,str(entry.goal),20)
	var cleared: bool = PlayerProgress.current().data.cleared_stages.has(entry.id)
	label(box,"Previously cleared · replay gives no additional first-clear rewards" if cleared else "First-clear reward · %d–%d credits · 1–3 skill points" % [roundi(entry.credits*.8),roundi(entry.credits*1.2)],17,GOLD)
	var pic := TextureRect.new(); pic.texture = thumb(entry.arena); pic.custom_minimum_size.y = 150
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; box.add_child(pic)
	button(actions,"Replay" if cleared else "Start Match",m.request_stage_confirmation,true)

func store_screen() -> void:
	var tabs := HBoxContainer.new(); content.add_child(tabs)
	var group := ButtonGroup.new()
	for id in ["items","arts","characters"]:
		var b := button(tabs,{"items":"Items","arts":"Combat Arts","characters":"Characters"}[id],func(): switch_store(id))
		b.toggle_mode = true; b.button_group = group; b.set_pressed_no_signal(m.store_category == id)
	var row := HBoxContainer.new(); row.size_flags_vertical = Control.SIZE_EXPAND_FILL; row.add_theme_constant_override("separation",20); content.add_child(row)
	var left := VBoxContainer.new(); left.size_flags_horizontal = Control.SIZE_EXPAND_FILL; left.size_flags_stretch_ratio = 6; row.add_child(left)
	var g := grid(scroll(left,"StoreGrid"),2)
	details = panel(row); details.get_parent().size_flags_stretch_ratio = 4
	var catalog: Dictionary = SkillCatalog.ITEMS if m.store_category == "items" else (SkillCatalog.ARTS if m.store_category == "arts" else StoreCatalog.CHARACTERS)
	for id in catalog:
		var entry: Dictionary = catalog[id]
		var status := "%d credits" % entry.price
		if m.store_category == "items": status += " · Owned %d" % PlayerProgress.current().item_count(id)
		elif m.store_category == "arts": status = "Owned" if PlayerProgress.current().data.owned_arts.has(id) else status; status += " · %d Focus" % entry.focus
		else: status = "Equipped" if PlayerProgress.current().selected_character() == id else ("Owned" if PlayerProgress.current().owns_character(id) else status)
		var texture: Texture2D = UIIcons.get_icon(id)
		if m.store_category == "characters":
			var path: String = "res://assets/ui/thumbnails/"+str(id)+".png"
			if ResourceLoader.exists(path): texture = load(path)
		var c = card(g,str(entry.name).replace(" / "," · "),status,func(): select_product(id),texture,m.store_category == "characters",id)
		if m.store_category == "characters": c.picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		c.set_meta("store_id",id); c.select_card(selected_product[m.store_category] == id)
	select_product(selected_product[m.store_category])
	button(actions,"Equipment",func(): open("equipment"))

func select_product(id: String) -> void:
	selected_product[m.store_category] = id
	for c in content.find_children("*","Button",true,false):
		if c.has_meta("store_id"): c.select_card(c.get_meta("store_id") == id)
	for child in details.get_children(): details.remove_child(child); child.queue_free()
	var p := PlayerProgress.current()
	var entry: Dictionary = (SkillCatalog.ITEMS if m.store_category == "items" else (SkillCatalog.ARTS if m.store_category == "arts" else StoreCatalog.CHARACTERS))[id]
	var pic := TextureRect.new(); pic.texture = UIIcons.get_icon(id); pic.custom_minimum_size.y = 72
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; details.add_child(pic)
	label(details,str(entry.name).replace(" / "," · "),22,GOLD)
	var text_box := scroll(details,"ProductDetails")
	label(text_box,str(entry.description),17)
	if m.store_category == "items":
		label(text_box,"Owned · %d\nUse time · %.1f seconds\nItem cooldown · %.1f seconds" % [p.item_count(id),entry.cast,SkillCatalog.ITEM_COOLDOWN],16)
		var quantity := HBoxContainer.new(); details.add_child(quantity)
		button(quantity,"−",func(): m.store_quantity = maxi(1,m.store_quantity-1); select_product(id); focus_product_action.call_deferred("−"))
		var amount := label(quantity,str(m.store_quantity),22)
		amount.custom_minimum_size.x = 56; amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button(quantity,"+",func(): m.store_quantity = mini(99,m.store_quantity+1); select_product(id); focus_product_action.call_deferred("+"))
		label(details,"Total · %d Credits" % (entry.price*m.store_quantity),20,GOLD)
		var b := button(details,"Purchase",func(): transact(id),true)
		b.disabled = p.data.credits < entry.price*m.store_quantity or p.load_error != OK
	elif m.store_category == "arts":
		var attack := CombatRules.attack_profile(str(entry.attack))
		label(text_box,"Focus · %d\nCooldown · %.1fs\nReach · %.1fm\nDamage per contact · %d–%d" % [entry.focus,entry.cooldown,attack.reach,attack.hp_min,attack.hp_max],17)
		var owned: bool = p.data.owned_arts.has(id)
		label(details,"Owned" if owned else "%d Credits" % entry.price,20,GOLD)
		var b := button(details,"Owned · Equip in Equipment" if owned else "Learn Combat Art",func(): transact(id),true)
		b.disabled = owned or p.data.credits < entry.price or p.load_error != OK
		button(details,"Preview animation",func(): m.start_art_preview(id))
	else:
		preview_character = id
		if m.hero.base_character_model != id or m.showcase_enemy: m.create_showcase({"character":id})
		var owned := p.owns_character(id); var equipped := p.selected_character() == id
		label(details,"Equipped" if equipped else ("Owned" if owned else "%d Credits" % entry.price),20,GOLD)
		var b := button(details,"Equipped" if equipped else ("Equip" if owned else "Purchase Character"),func(): m.choose_store_character(id),true)
		b.disabled = equipped or p.load_error != OK or not owned and p.data.credits < entry.price

func art_preview_screen() -> void:
	var entry: Dictionary = SkillCatalog.ARTS[m.preview_art_id]
	label(content,str(entry.name),28,GOLD)
	label(content,str(entry.description),18)
	label(content,"Uses your equipped character and the in-game action sequence. Saved Focus, inventory and loadout are unchanged.",16)
	if m.preview_art_id == "one_mind": label(content,"Demonstrates hold, release, rapid cuts and the buffered finisher.",16,GOLD)
	if m.preview_art_id == "ash_reversal": label(content,"Shows the reactive stance. Its counter requires a successful deflection in combat.",16,GOLD)
	button(actions,"Replay",func(): m.start_art_preview(m.preview_art_id),true)

func focus_product_action(caption: String) -> void:
	if not is_instance_valid(details) or not is_inside_tree(): return
	for b in details.find_children("*","Button",true,false):
		if b.text == caption: b.grab_focus(); return

func transact(id: String) -> void:
	if buying: return
	buying = true
	var result: Error = PlayerProgress.current().purchase_item(id,m.store_quantity) if m.store_category == "items" else PlayerProgress.current().purchase_art(id)
	open("store",false)
	m.detail.text = "Purchase saved." if result == OK else m.store_error(result)
	await get_tree().process_frame
	buying = false

func equipment_screen() -> void:
	var row := HBoxContainer.new(); row.size_flags_vertical = Control.SIZE_EXPAND_FILL; row.add_theme_constant_override("separation",22); content.add_child(row)
	var left := VBoxContainer.new(); left.size_flags_horizontal = Control.SIZE_EXPAND_FILL; left.size_flags_stretch_ratio = 6; row.add_child(left)
	var p := PlayerProgress.current()
	if equipment_choice == "__current__": equipment_choice = str(p.data.art_slots[0])
	for arts in [true,false]:
		label(left,"COMBAT ARTS" if arts else "CONSUMABLES",16,GOLD)
		var slots: Array = p.data.art_slots if arts else p.data.item_slots
		for index in slots.size():
			var id: String = slots[index]
			var entry: Dictionary = (SkillCatalog.ARTS if arts else SkillCatalog.ITEMS).get(id,{"name":"Empty"})
			var b := button(left,("Art %d" if arts else "Item %d") % (index+1)+"     "+str(entry.name).replace(" / "," · "),func(): slot_arts = arts; slot_index = index; equipment_choice = id; open("equipment",false))
			b.name = ("ArtSlot" if arts else "ItemSlot")+str(index+1)
			b.icon = UIIcons.get_icon("bag" if id.is_empty() else id); b.expand_icon = true
			b.toggle_mode = true; b.set_pressed_no_signal(slot_arts == arts and slot_index == index)
	label(left,"SAVED LOADOUTS",16,GOLD)
	for n in range(1,4):
		var title_ := "Set %d" % n; var controls := HBoxContainer.new(); left.add_child(controls)
		button(controls,"Save "+title_,func():
			var result := p.save_loadout(title_); open("equipment",false)
			m.detail.text = "Loadout saved." if result == OK else "Loadout could not be saved.")
		button(controls,"Use "+title_,func():
			var result := p.use_loadout(title_); open("equipment",false)
			m.detail.text = "Loadout equipped." if result == OK else "Loadout could not be equipped."
		).disabled = not p.data.loadouts.has(title_)
	var right := panel(row); right.get_parent().size_flags_stretch_ratio = 4
	label(right,"Choose Art %d" % (slot_index+1) if slot_arts else "Choose Item %d" % (slot_index+1),22,GOLD)
	var choices := scroll(right,"EquipmentInventory")
	var ids: Array = [""]; ids.append_array(p.data.owned_arts if slot_arts else SkillCatalog.ITEMS.keys())
	for id in ids:
		var entry: Dictionary = (SkillCatalog.ARTS if slot_arts else SkillCatalog.ITEMS).get(id,{"name":"Empty","description":"Clear this slot."})
		var b := button(choices,str(entry.name).replace(" / "," · "),func(): equipment_choice = id; open("equipment",false))
		b.toggle_mode = true; b.set_pressed_no_signal(equipment_choice == id)
	var selected: Dictionary = (SkillCatalog.ARTS if slot_arts else SkillCatalog.ITEMS).get(equipment_choice,{"description":"Clear this slot."})
	label(right,str(selected.description),16)
	button(right,"Equip Selection",func():
		var result := p.equip(slot_arts,slot_index,equipment_choice)
		open("equipment",false); m.detail.text = "Equipment saved." if result == OK else "Equipment could not be saved."
	,true)
	button(actions,"Progression",func(): open("progression"))

func bosses_screen(optional: bool) -> void:
	label(content,"Temporary supplies · No inventory deductions · No progression rewards",16,GOLD)
	var list := grid(scroll(content),3)
	var entries: Array = []
	if optional:
		for id in CampaignCatalog.OPTIONAL: entries.append({"id":id,"name":CampaignCatalog.OPTIONAL[id].title})
	else: entries = GameSession.BOSSES
	for boss in entries:
		var data := CampaignCatalog.boss(boss.id)
		var available: bool = PlayerProgress.current().data.cleared_stages.has(6) if optional else GameSession.current().reflection_available(boss.id)
		var c := card(list,str(boss.name),"Available" if available else ("Clear Stage 6" if optional else "Defeat to unlock"),func():
			selected_boss = str(boss.id)
			open("boss_preview")
		,thumb(int(data.get("arena",0))),true)
		c.disabled = not available
		if not available: c.modulate = Color(.65,.65,.65,1)
	modifier_controls(actions)
	button(actions,"Outfit colors" if optional else "Trials",func(): open("cosmetics" if optional else "trials"))

func boss_preview_screen() -> void:
	var entry := CampaignCatalog.boss(selected_boss)
	if entry.is_empty(): return
	m.create_showcase(entry)
	label(content,str(entry.title),30,GOLD)
	label(content,str(entry.goal),20)
	label(content,"Temporary match-only supplies. No progression rewards or persistent inventory deductions.",18)
	var optional: bool = CampaignCatalog.OPTIONAL.has(selected_boss) and history.back() == "optional"
	button(actions,"Start Challenge" if optional else "Start Reflection",func():
		if optional: GameSession.current().start_optional(selected_boss)
		else: GameSession.current().open_reflection(selected_boss)
	,true)

func modifier_controls(parent: Node) -> void:
	var ids := ["standard","fragile","iron","no_items"]
	var current: int = ids.find(GameSession.current().challenge_modifier)
	button(parent,"Rules · "+str(ids[maxi(current,0)]).replace("_"," ").capitalize(),func():
		GameSession.current().challenge_modifier = ids[(current+1)%ids.size()]; open(m.page,false))

func multiplayer_screen() -> void:
	label(content,"Practice together. Bring your timing, not your inventory.",20,GOLD)
	var g := grid(content,2)
	card(g,"LAN Practice PvP","Host or join on the same network. Temporary supplies.",func(): open("lan"),UIIcons.get_icon("duel"))
	card(g,"Private Online","Private-server accounts and invitation rooms. Preview.",func(): open("online_private"),UIIcons.get_icon("duel"))
	for mode in ["Classic","Ranked"]:
		var c := card(g,mode,"Unavailable · Hosting and matchmaking pending",func(): pass,UIIcons.get_icon("rank")); c.disabled = true

func lobby_screen(id: String) -> void:
	label(content,"Temporary supplies · No progression rewards",16,GOLD)
	var list := scroll(content,"LobbyScroll")
	var lobby: Control = LanLobby.new() if id == "lan" else OnlineLobby.new()
	lobby.name = "LanRoom" if id == "lan" else "OnlineRoom"
	lobby.size_flags_horizontal = Control.SIZE_EXPAND_FILL; list.add_child(lobby)

func options_screen() -> void:
	m.settings_panel = SettingsPanel.new(); m.settings_panel.full_screen = true
	m.settings_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL; content.add_child(m.settings_panel)

func extra_screen(id: String) -> void:
	var list: VBoxContainer = scroll(content)
	var session := GameSession.current(); var p := PlayerProgress.current()
	match id:
		"training":
			button(list,"Guided Training",func(): session.start_tutorial())
			button(list,"Focused Practice",func(): open("move_practice"))
			if GameSession.dev_mode_available(): button(list,"Free Training",func(): session.start_sandbox())
			label(list,"Practice uses temporary supplies and gives no progression rewards.",18,GOLD)
		"move_practice":
			for kind in ["light","cross_cut","double_cut","overhead_cut","thrust","sweep","grab","spin"]:
				button(list,kind.replace("_"," ").capitalize(),func(): session.start_move_practice(kind))
		"challenges":
			button(list,"Optional Challenges",func(): open("optional"))
			button(list,"Offline Duels",func(): open("offline_duels"))
		"offline_duels":
			var g := grid(list,3)
			for i in range(5): card(g,["Ember Rooftop","Windswept Reed Field","Celestial Court","Ravine Bridge","Echo Monastery"][i],"Offline encounter",func(): session.start_duel(i),thumb(i),true)
		"supplies":
			button(list,"Store",func(): open("store")); button(list,"Equipment",func(): open("equipment")); button(list,"Progression",func(): open("progression"))
		"progression":
			label(list,"Level %d" % p.player_level(),32,GOLD)
			var bar := ProgressBar.new(); bar.max_value = 100; bar.value = int(p.data.xp)%100; bar.custom_minimum_size.y = 18; list.add_child(bar)
			label(list,"%d XP total · %d Credits · %d Skill points" % [p.data.xp,p.data.credits,p.data.skill_points],20)
			label(list,"%d / 54 stages cleared" % p.data.cleared_stages.size(),20)
			for stat in ["vitality","posture"]:
				var b := button(list,"Train %s +%d · 1 skill point · %d/10" % [stat,25 if stat=="vitality" else 20,p.data.upgrades[stat]],func():
					var result := p.upgrade(stat); open("progression",false)
					m.detail.text = "Training saved." if result == OK else "Training could not be saved.")
				b.disabled = p.data.skill_points <= 0 or p.data.upgrades[stat] >= 10
		"dev_mode":
			label(list,"Test builds only · Temporary supplies · No saved results",18,GOLD)
			button(list,"Free Training",func(): session.start_sandbox())
			var review := CheckButton.new(); review.text = "Preview unfinished art"; review.button_pressed = session.dev_art_candidates; list.add_child(review)
			review.toggled.connect(func(value): session.dev_art_candidates = value)
			var row := HBoxContainer.new(); list.add_child(row)
			for model in ["original","samurai"]: button(row,"Test "+model.capitalize(),func(): session.base_character_choice = model; m.create_showcase({"character":model}))
			modifier_controls(list)
			var g := grid(list,3)
			for boss in GameSession.BOSSES: card(g,boss.name,"Boss test",func(): session.open_dev_boss(boss.id),thumb(int(CampaignCatalog.boss(boss.id).get("arena",0))),true)
		"trials":
			label(list,"Choose at least two bosses. Resources carry between rounds. Defeat restarts the trial.",18)
			modifier_controls(list)
			var selected: Array[String] = []
			var start := button(actions,"Start Trial",func(): session.start_gauntlet(selected),true)
			for boss in GameSession.BOSSES:
				if not session.reflection_available(boss.id): continue
				selected.append(boss.id)
				var toggle := CheckButton.new(); toggle.text = boss.name; toggle.button_pressed = true; list.add_child(toggle)
				toggle.toggled.connect(func(value):
					if value: selected.append(boss.id)
					else: selected.erase(boss.id)
					start.disabled = selected.size()<2)
			start.disabled = selected.size()<2
			button(actions,"Personal Records",func(): open("records"))
		"records":
			if OfflineRecords.current().records.is_empty(): label(list,"Clear a Reflection or Trial to set your first record.")
			for record in OfflineRecords.current().records:
				var data: Dictionary = OfflineRecords.current().records[record]
				label(list,"%s · Best %.1fs · %d perfect deflects" % [str(record).replace("_"," "),data.best_time,data.deflects],20)
		"cosmetics":
			for outfit in ["default","veil_dancer","twin_beasts","father_memory","ash_demon"]:
				var b := button(list,outfit.replace("_"," ").capitalize(),func(): GamePreferences.current().set_option("outfit",outfit); m.detail.text = "Outfit color saved.")
				b.disabled = outfit != "default" and not session.unlocked_bosses.has(outfit)
