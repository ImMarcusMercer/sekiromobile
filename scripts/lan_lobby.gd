class_name LanLobby
extends VBoxContainer

var address: LineEdit
var port_input: SpinBox
var feedback: Label
var roster: Label
var host_button: Button
var join_button: Button
var ready_button: Button
var start_button: Button
var leave_button: Button
var host_addresses: OptionButton
var loadout_controls: Array[OptionButton] = []

func _ready() -> void:
	add_theme_constant_override("separation", 10)
	address = LineEdit.new()
	address.placeholder_text = "Host IPv4 address (e.g. 192.168.1.10)"
	address.max_length = 15
	address.custom_minimum_size.y = 48
	add_child(address)
	port_input = SpinBox.new()
	port_input.min_value = 1024
	port_input.max_value = 65535
	port_input.value = NetworkManager.DEFAULT_PORT
	port_input.prefix = "UDP port "
	add_child(port_input)
	host_button = button("Host private room", func(): NetworkManager.current().host(int(port_input.value)))
	join_button = button("Join room", func(): NetworkManager.current().join(address.text, int(port_input.value)))
	feedback = Label.new()
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(feedback)
	host_addresses = OptionButton.new()
	host_addresses.tooltip_text = "Choose the address of the adapter connected to your guest's Wi-Fi/LAN."
	add_child(host_addresses)
	roster = Label.new()
	roster.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(roster)
	for slot in range(5):
		var picker := OptionButton.new()
		var catalog: Dictionary = SkillCatalog.ARTS if slot < 3 else SkillCatalog.ITEMS
		var prefix := "Art %d" % (slot + 1) if slot < 3 else "Item %d" % (slot - 2)
		picker.add_item(prefix + ": Empty")
		picker.set_item_metadata(0, "")
		for id in catalog:
			picker.add_item(prefix + ": " + str(catalog[id].name))
			picker.set_item_metadata(picker.item_count - 1, id)
		add_child(picker)
		loadout_controls.append(picker)
		picker.item_selected.connect(func(_index): submit_loadout())
	ready_button = button("Ready", toggle_ready)
	start_button = button("Start practice", func(): NetworkManager.current().match_flow.begin(0, true))
	leave_button = button("Leave / Cancel connection", func(): NetworkManager.current().leave())
	NetworkManager.current().changed.connect(refresh)
	refresh()

func button(title: String, action: Callable) -> Button:
	var result := Button.new()
	result.text = title
	result.custom_minimum_size.y = 48
	result.pressed.connect(action)
	add_child(result)
	return result

func toggle_ready() -> void:
	var network := NetworkManager.current()
	var id := multiplayer.get_unique_id()
	if network.members.has(id): network.set_ready(not network.members[id].ready)

func refresh() -> void:
	if not is_inside_tree(): return
	var network := NetworkManager.current()
	var idle := network.state == "idle"
	host_button.disabled = not idle
	join_button.disabled = not idle
	host_button.visible = idle
	join_button.visible = idle
	address.visible = idle
	port_input.visible = idle
	address.editable = idle
	port_input.editable = idle
	leave_button.disabled = idle
	feedback.text = network.status
	host_addresses.visible = not idle and multiplayer.is_server()
	if host_addresses.visible and host_addresses.item_count == 0:
		for candidate in network.lan_addresses().split(", "): host_addresses.add_item("Host: " + candidate)
	if idle: host_addresses.clear()
	roster.text = ""
	for id in network.members:
		roster.text += "Player %d%s: %s\n" % [int(network.members[id].slot)+1, " (you)" if id == multiplayer.get_unique_id() else "", "Ready" if network.members[id].ready else "Not ready"]
	var own: Dictionary = network.members.get(multiplayer.get_unique_id(), {})
	for slot in range(loadout_controls.size()):
		var picker := loadout_controls[slot]
		picker.visible = not own.is_empty()
		picker.disabled = network.state != "lobby"
		if own.is_empty(): continue
		var selected: String = own.arts[slot] if slot < 3 else own.items[slot - 3]
		for index in range(picker.item_count):
			if picker.get_item_metadata(index) == selected: picker.select(index)
	ready_button.disabled = own.is_empty() or network.state != "lobby"
	start_button.visible = not idle and multiplayer.is_server()
	start_button.disabled = network.state != "lobby" or not network.all_ready()
	ready_button.text = "Not ready" if own.get("ready", false) else "Ready"

func submit_loadout() -> void:
	var arts: Array = []
	var items: Array = []
	for slot in range(loadout_controls.size()):
		var picker := loadout_controls[slot]
		if slot < 3: arts.append(picker.get_selected_metadata())
		else: items.append(picker.get_selected_metadata())
	NetworkManager.current().set_loadout(arts, items)
