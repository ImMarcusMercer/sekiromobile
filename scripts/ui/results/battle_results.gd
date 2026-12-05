class_name BattleResults
extends Control

signal action_requested(id: String)
const GOLD := Color("cbb78a")
const IVORY := Color("eee7d7")
var snapshot: Dictionary = {}
var title_label: Label
var detail_label: Label # Compatibility adapter; never rendered as a text dump.
var next_button: Button
var retry_save: Button
var retry_button: Button
var replay_button: Button
var menu_button: Button
var selection_button: Button
var details_button: Button
var card: PanelContainer
var column: VBoxContainer
var identity: Label
var subtitle: Label
var stats: GridContainer
var middle: VBoxContainer
var expanded: VBoxContainer
var notice: Label
var actions: VBoxContainer
var secondary: HBoxContainer
var scroll: ScrollContainer
var dim: ColorRect
var reveal: Tween
var ready_actions := false
var navigating := false
var bindings = preload("res://scripts/ui/menu_input_bindings.gd").new()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = preload("res://assets/ui/themes/menu_theme.tres")
	bindings.apply()
	dim = ColorRect.new(); dim.color = Color(0.015,0.022,0.028,.76)
	add_child(dim); dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card = PanelContainer.new(); card.name = "ResultsCard"; add_child(card)
	card.minimum_size_changed.connect(func(): layout.call_deferred())
	var skin := StyleBoxFlat.new(); skin.bg_color = Color("10191cee"); skin.set_corner_radius_all(12); skin.set_content_margin_all(24)
	card.add_theme_stylebox_override("panel",skin)
	column = VBoxContainer.new(); column.add_theme_constant_override("separation",12); card.add_child(column)
	var brand := label(column,"M O R T A L   B L A D E",13,GOLD); brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label = label(column,"",38,GOLD); title_label.add_theme_font_override("font",preload("res://assets/fonts/Cinzel.ttf")); title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle = label(column,"",17,GOLD); subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	identity = label(column,"",16); identity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(HSeparator.new())
	stats = GridContainer.new(); stats.columns = 4; stats.add_theme_constant_override("h_separation",10); column.add_child(stats)
	scroll = ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; column.add_child(scroll)
	middle = VBoxContainer.new(); middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL; middle.add_theme_constant_override("separation",10); scroll.add_child(middle)
	notice = label(column,"",15,GOLD); notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	actions = VBoxContainer.new(); actions.add_theme_constant_override("separation",8); column.add_child(actions)
	next_button = button(actions,"Next Stage","next",true)
	retry_button = button(actions,"Retry Battle","retry",true)
	retry_save = button(actions,"Retry Save","save",true)
	secondary = HBoxContainer.new(); secondary.add_theme_constant_override("separation",8); actions.add_child(secondary)
	details_button = button(secondary,"Battle Details","details")
	replay_button = button(secondary,"Replay","retry")
	selection_button = button(secondary,"Encounter Selection","selection")
	menu_button = button(secondary,"Main Menu","menu")
	detail_label = Label.new(); add_child(detail_label); detail_label.hide()
	get_viewport().size_changed.connect(layout)
	layout(); hide()

func label(parent: Node, text: String, pixels := 18, color := IVORY) -> Label:
	var item := Label.new(); item.text = text; item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.add_theme_font_size_override("font_size",pixels); item.add_theme_color_override("font_color",color); parent.add_child(item); return item

func button(parent: Node, caption: String, id: String, primary := false) -> Button:
	var item := Button.new(); item.text = caption; item.custom_minimum_size.y = 48; item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if primary:
		item.add_theme_stylebox_override("normal",theme.get_stylebox("normal","MenuPrimary")); item.add_theme_color_override("font_color",Color("101719")); item.add_theme_color_override("font_focus_color",Color("101719"))
	parent.add_child(item); item.pressed.connect(func(): activate(id)); return item

static func duration(seconds: float) -> String:
	var tenths := maxi(0,roundi(seconds*10)); return "%02d:%02d.%d" % [tenths/600,(tenths/10)%60,tenths%10]

func metric(parent: Node, value: String, caption: String, icon := "", count_up := false) -> void:
	var panel := PanelContainer.new(); panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var skin := StyleBoxFlat.new(); skin.bg_color = Color("202a2b"); skin.set_corner_radius_all(6); skin.set_content_margin_all(12); panel.add_theme_stylebox_override("panel",skin); parent.add_child(panel)
	var box := VBoxContainer.new(); panel.add_child(box)
	if not icon.is_empty():
		var glyph := TextureRect.new(); glyph.texture = UIIcons.get_icon(icon); glyph.custom_minimum_size = Vector2(24,24); glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; box.add_child(glyph)
	var number := label(box,value,24,GOLD); number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if count_up and not GamePreferences.current().data.reduced_motion and DisplayServer.get_name() != "headless":
		var amount := int(value.trim_prefix("+"))
		number.create_tween().tween_method(func(current: float): number.text = "+%d" % roundi(current),0.0,float(amount),.65).set_delay(.4)
	var name_label := label(box,caption,15); name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func present(data: Dictionary, animate := true) -> void:
	snapshot = data.duplicate(true); navigating = false; ready_actions = false
	for node in stats.get_children(): stats.remove_child(node); node.queue_free()
	for node in middle.get_children(): middle.remove_child(node); node.queue_free()
	var won := bool(data.get("won",false))
	title_label.text = str(data.get("title","VICTORY" if won else "DEFEATED"))
	title_label.add_theme_color_override("font_color",GOLD if won else Color("d3544c"))
	subtitle.text = "Your resolve has prevailed." if won else "The battle is lost, but your journey continues."
	if title_label.text == "DRAW": subtitle.text = "The duel ends in balance."
	identity.text = str(data.get("identity",""))
	for entry in data.get("stats",[]): metric(stats,str(entry.value),str(entry.label))
	var rewards: Array = data.get("rewards",[])
	if not rewards.is_empty():
		label(middle,"REWARDS EARNED",15,GOLD)
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation",10); middle.add_child(row)
		for reward in rewards: metric(row,str(reward.value),str(reward.label),str(reward.get("icon","")),true)
	if not str(data.get("analysis","")).is_empty():
		label(middle,"BATTLE ANALYSIS",14,GOLD); label(middle,str(data.analysis),19); label(middle,str(data.get("coaching","")),16,Color("b7c2c3"))
	if data.has("notice") and not str(data.get("progress","")).is_empty(): label(middle,str(data.progress),16,GOLD)
	expanded = VBoxContainer.new(); middle.add_child(expanded); expanded.hide()
	label(expanded,"BATTLE DETAILS",15,GOLD)
	for entry in data.get("details",[]): label(expanded,str(entry),16)
	notice.text = str(data.get("notice",data.get("progress",""))); notice.visible = not notice.text.is_empty()
	next_button.visible = bool(data.get("next",false)); next_button.text = str(data.get("next_label","Next Stage"))
	retry_button.text = str(data.get("retry_label","Replay" if won else "Retry Battle"))
	retry_button.visible = not next_button.visible and not bool(data.get("save_failed",false))
	replay_button.visible = next_button.visible
	retry_save.visible = bool(data.get("save_failed",false))
	selection_button.visible = data.has("selection"); selection_button.text = str(data.get("selection",""))
	details_button.text = "Battle Details"; details_button.disabled = false
	show(); layout(); card.modulate.a = 1; dim.modulate.a = 1
	if reveal != null and reveal.is_valid(): reveal.kill()
	if animate and DisplayServer.get_name() != "headless" and not GamePreferences.current().data.reduced_motion:
		card.modulate.a = 0; dim.modulate.a = 0; reveal = create_tween()
		reveal.tween_property(dim,"modulate:a",1,.35)
		reveal.tween_property(card,"modulate:a",1,.55)
		reveal.tween_callback(enable_actions)
	else: enable_actions()

func enable_actions() -> void:
	ready_actions = true
	for child in actions.find_children("*","Button",true,false): child.disabled = false
	var focus: Button = next_button if next_button.visible else (retry_save if retry_save.visible else retry_button)
	focus.grab_focus()

func activate(id: String) -> void:
	if not ready_actions or navigating: return
	if id == "details":
		expanded.visible = not expanded.visible
		details_button.text = "Hide Details" if expanded.visible else "Battle Details"
		if expanded.visible: scroll_to_details.call_deferred()
		else: scroll.scroll_vertical = 0
		return
	navigating = true
	for child in actions.find_children("*","Button",true,false): child.disabled = true
	action_requested.emit(id)

func scroll_to_details() -> void:
	if not is_inside_tree(): return
	await get_tree().process_frame
	if is_inside_tree() and expanded.visible: scroll.scroll_vertical = roundi(expanded.position.y)

func layout() -> void:
	if card == null or not is_inside_tree(): return
	var bounds := ControlLayout.safe_rect(get_viewport()).grow(-16)
	var width := minf(bounds.size.x,1120); card.position = Vector2(bounds.get_center().x-width*.5,bounds.position.y)
	card.size = Vector2(width,bounds.size.y)
	stats.columns = mini(4 if width >= 720 else 2,maxi(1,stats.get_child_count()))
	column.add_theme_constant_override("separation",8 if bounds.size.y < 620 else 12)
	title_label.add_theme_font_size_override("font_size",30 if bounds.size.y < 620 else 38)

func _process(_delta: float) -> void:
	if visible and is_instance_valid(card):
		var bounds := ControlLayout.safe_rect(get_viewport()).grow(-16)
		if absf(card.size.y-bounds.size.y)>1: layout()

func _input(event: InputEvent) -> void:
	if not visible: return
	if not ready_actions and ((event is InputEventScreenTouch and event.pressed) or event.is_action_pressed("ui_accept")):
		if reveal != null: reveal.kill()
		card.modulate.a = 1; dim.modulate.a = 1; enable_actions(); get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		if is_instance_valid(expanded) and expanded.visible: expanded.hide(); details_button.text = "Battle Details"
		else: activate("menu")
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible: activate("menu")

func _exit_tree() -> void: bindings.release()
