class_name OnlineLobby
extends VBoxContainer

var session: OnlineSessionController
var feedback: Label
var connection_toggle: Button
var connection_form: VBoxContainer
var endpoint: LineEdit
var client_key: LineEdit
var region: LineEdit
var local_test: CheckButton
var save_connection: Button
var account_form: VBoxContainer
var email: LineEdit
var password: LineEdit
var username: LineEdit
var confirmation: LineEdit
var register_mode: CheckButton
var login_button: Button
var account_label: Label
var room_form: VBoxContainer
var create_button: Button
var join_code: LineEdit
var join_button: Button
var room_label: Label
var copy_button: Button
var start_button: Button
var ready_button: Button
var leave_button: Button
var logout_button: Button
var loadout_controls: Array[OptionButton] = []

func _ready() -> void:
	session = OnlineSessionController.current()
	add_theme_constant_override("separation",10)
	feedback = label(self,session.notice)
	connection_toggle = button(self,"Connection settings",func(): connection_form.visible = not connection_form.visible)
	connection_form = VBoxContainer.new()
	connection_form.add_theme_constant_override("separation",8)
	add_child(connection_form)
	endpoint = field(connection_form,"Server address","https://your-private-server.example")
	endpoint.text = session.backend.endpoint
	client_key = field(connection_form,"Public client key","Provided by your server operator")
	client_key.text = session.backend.client_key if not session.backend.client_key.is_empty() else "mortal-blade-dev-client"
	region = field(connection_form,"Region","local")
	region.text = session.region
	local_test = CheckButton.new()
	local_test.text = "Local development server"
	local_test.button_pressed = session.local_development
	local_test.visible = OS.is_debug_build()
	connection_form.add_child(local_test)
	save_connection = button(connection_form,"Save connection",save_settings)
	connection_form.visible = session.backend.endpoint.is_empty()
	account_form = VBoxContainer.new()
	account_form.add_theme_constant_override("separation",8)
	add_child(account_form)
	email = field(account_form,"","Email")
	email.tooltip_text = "Email"
	email.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	email.max_length = 254
	password = field(account_form,"","Password")
	password.tooltip_text = "Password"
	password.secret = true
	password.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	register_mode = CheckButton.new()
	register_mode.text = "Create a new account"
	account_form.add_child(register_mode)
	register_mode.toggled.connect(func(_enabled): refresh())
	username = field(account_form,"Display name (optional)","")
	username.max_length = 32
	confirmation = field(account_form,"Confirm password","")
	confirmation.secret = true
	confirmation.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	login_button = button(account_form,"Sign in",authenticate)
	password.text_submitted.connect(func(_text): authenticate())
	confirmation.text_submitted.connect(func(_text): authenticate())
	label(account_form,"Accounts stay signed in only for this app session. Recovery is not available in this preview.")
	account_label = label(self,"")
	room_form = VBoxContainer.new()
	room_form.add_theme_constant_override("separation",8)
	add_child(room_form)
	create_button = button(room_form,"Create private room",session.create_room)
	join_code = field(room_form,"Invitation code","12-character code")
	join_code.max_length = 12
	join_button = button(room_form,"Join private room",func(): session.join_room(join_code.text))
	room_label = label(self,"")
	copy_button = button(self,"Copy invitation code",func(): DisplayServer.clipboard_set(str(session.room.get("code",""))))
	start_button = button(self,"Enter match",session.start_room)
	for slot in range(5):
		var picker := OptionButton.new()
		picker.custom_minimum_size.y = 48
		var catalog: Dictionary = SkillCatalog.ARTS if slot < 3 else SkillCatalog.ITEMS
		var prefix := "Art %d" % (slot+1) if slot < 3 else "Item %d" % (slot-2)
		picker.add_item(prefix+": Empty")
		picker.set_item_metadata(0,"")
		for id in catalog:
			picker.add_item(prefix+": "+str(catalog[id].name))
			picker.set_item_metadata(picker.item_count-1,id)
		add_child(picker)
		loadout_controls.append(picker)
		picker.item_selected.connect(func(_index): submit_loadout())
	ready_button = button(self,"Ready",toggle_ready)
	leave_button = button(self,"Leave room",func(): session.leave_room())
	logout_button = button(self,"Sign out",session.sign_out)
	session.changed.connect(refresh)
	refresh()

func label(parent: Node, caption: String) -> Label:
	var result := Label.new()
	result.text = caption
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(result)
	return result

func field(parent: Node, caption: String, placeholder: String) -> LineEdit:
	if not caption.is_empty(): label(parent,caption)
	var result := LineEdit.new()
	result.placeholder_text = placeholder
	result.custom_minimum_size.y = 48
	result.max_length = 512
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(result)
	return result

func button(parent: Node, caption: String, action: Callable) -> Button:
	var result := Button.new()
	result.text = caption
	result.custom_minimum_size.y = 48
	result.pressed.connect(action)
	parent.add_child(result)
	return result

func authenticate() -> void:
	if session.busy or session.closing: return
	if email.text.strip_edges().is_empty() or password.text.is_empty():
		session.notice = "Enter your email and password."
		session.changed.emit()
		return
	if register_mode.button_pressed and password.text != confirmation.text:
		session.notice = "Passwords do not match."
		session.changed.emit()
		return
	var credential := password.text
	password.text = ""
	confirmation.text = ""
	session.sign_in(email.text,credential,register_mode.button_pressed,username.text)
	credential = ""

func save_settings() -> void:
	if session.configure_connection(endpoint.text,client_key.text,region.text.strip_edges().to_lower(),local_test.button_pressed):
		connection_form.hide()
		email.grab_focus()

func refresh() -> void:
	if not is_inside_tree(): return
	var signed_in := not session.account.is_empty()
	var has_room := not session.room.is_empty()
	var blocked := session.busy or session.closing
	feedback.text = session.notice
	account_form.visible = not signed_in
	account_label.visible = signed_in
	account_label.text = "Signed in as %s" % str(session.account.get("username",""))
	login_button.disabled = blocked or session.backend.endpoint.is_empty()
	login_button.text = "Create account" if register_mode.button_pressed else "Sign in"
	# Keep normal sign-in above registration details on compact mobile screens.
	if register_mode.button_pressed:
		account_form.move_child(login_button,account_form.get_child_count()-2)
	elif login_button.get_index() > register_mode.get_index():
		account_form.move_child(login_button,register_mode.get_index())
	for control in [email,password,username,confirmation]: control.editable = not blocked
	register_mode.disabled = blocked
	username.visible = register_mode.button_pressed
	# The field label immediately precedes its input in this fixed form.
	account_form.get_child(username.get_index()-1).visible = username.visible
	confirmation.visible = register_mode.button_pressed
	account_form.get_child(confirmation.get_index()-1).visible = confirmation.visible
	connection_toggle.disabled = blocked or signed_in or has_room
	if signed_in: connection_form.hide()
	save_connection.disabled = blocked or signed_in or has_room
	for control in [endpoint,client_key,region]: control.editable = not blocked and not signed_in and not has_room
	local_test.disabled = blocked or signed_in or has_room
	room_form.visible = signed_in and not has_room
	create_button.disabled = blocked
	join_button.disabled = blocked
	join_code.editable = not blocked
	room_label.visible = has_room
	room_label.text = "Invitation: %s\nPlayers: %d/2" % [str(session.room.get("code","")).to_upper(),session.room.get("users",[]).size()]
	copy_button.visible = has_room
	copy_button.disabled = blocked
	var network := NetworkManager.current()
	var own: Dictionary = network.members.get(multiplayer.get_unique_id(),{}) if session.linked else {}
	start_button.visible = has_room and not session.linked and session.room.get("owner","") == session.account.get("id","")
	start_button.disabled = blocked or session.previous_allocation or session.room.get("users",[]).size() != 2
	start_button.text = "Enter match" if session.room.get("status","") == "allocated" else "Start private match"
	ready_button.visible = session.linked and network.state == "lobby"
	ready_button.disabled = blocked or own.is_empty()
	ready_button.text = "Not ready" if own.get("ready",false) else "Ready"
	for slot in range(loadout_controls.size()):
		var picker := loadout_controls[slot]
		picker.visible = session.linked and not own.is_empty() and network.state == "lobby"
		picker.disabled = blocked or network.state != "lobby"
		if own.is_empty(): continue
		var selected: String = own.arts[slot] if slot < 3 else own.items[slot-3]
		for index in range(picker.item_count):
			if picker.get_item_metadata(index) == selected: picker.select(index)
	leave_button.visible = has_room or session.linked or session.closing
	leave_button.disabled = session.closing
	logout_button.visible = signed_in
	logout_button.disabled = blocked

func toggle_ready() -> void:
	var network := NetworkManager.current()
	var own: Dictionary = network.members.get(multiplayer.get_unique_id(),{})
	if session.linked and network.state == "lobby" and not own.is_empty(): network.set_ready(not own.ready)

func submit_loadout() -> void:
	var arts: Array = []
	var items: Array = []
	for slot in range(loadout_controls.size()):
		var value: String = loadout_controls[slot].get_selected_metadata()
		if slot < 3: arts.append(value)
		else: items.append(value)
	if session.linked: NetworkManager.current().set_loadout(arts,items)

func _exit_tree() -> void:
	if is_instance_valid(session) and session.changed.is_connected(refresh): session.changed.disconnect(refresh)
	if password != null: password.text = ""
	if confirmation != null: confirmation.text = ""
