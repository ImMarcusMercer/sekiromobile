extends RefCounted

# Scope controller UI bindings to menu lifetime. Combat input mappings are untouched.
var added: Array[Dictionary] = []
const BUTTONS := {"ui_accept":JOY_BUTTON_A,"ui_cancel":JOY_BUTTON_B,"ui_up":JOY_BUTTON_DPAD_UP,"ui_down":JOY_BUTTON_DPAD_DOWN,"ui_left":JOY_BUTTON_DPAD_LEFT,"ui_right":JOY_BUTTON_DPAD_RIGHT,"ui_focus_next":JOY_BUTTON_RIGHT_SHOULDER,"ui_focus_prev":JOY_BUTTON_LEFT_SHOULDER}

func apply() -> void:
	for action in BUTTONS:
		var event := InputEventJoypadButton.new()
		event.button_index = BUTTONS[action]
		add(action,event)
	for spec in [["ui_left",JOY_AXIS_LEFT_X,-1.0],["ui_right",JOY_AXIS_LEFT_X,1.0],["ui_up",JOY_AXIS_LEFT_Y,-1.0],["ui_down",JOY_AXIS_LEFT_Y,1.0]]:
		var event := InputEventJoypadMotion.new(); event.axis = spec[1]; event.axis_value = spec[2]
		add(spec[0],event)

func add(action: String, event: InputEvent) -> void:
	if InputMap.has_action(action) and not InputMap.action_has_event(action,event):
		InputMap.action_add_event(action,event); added.append({"action":action,"event":event})

func release() -> void:
	for entry in added: InputMap.action_erase_event(entry.action,entry.event)
	added.clear()
