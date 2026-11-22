class_name CombatDialogue
extends CanvasLayer

const LINES := {
  "warden": [
    "This gate opens for no coward.",
    "Then face the weight of my oath."
  ],
  "storm": [
    "Listen. The wind warns you once.",
    "Keep pace with the storm."
  ],
  "illusion": [
    "Which shadow will you trust?",
    "You have only lifted one veil."
  ],
  "colossus": [
    "Turn back. This ground is mine.",
    "I will bury your resolve."
  ],
  "mist": [
    "Be still. Your blade speaks too soon.",
    "Now find me between the cuts."
  ],
  "father": [
    "Show me what you have learned.",
    "No more gentle lessons."
  ],
  "guardian": [
    "One bridge. One survivor.",
    "There is nowhere left to retreat."
  ],
  "dragon": [
    "The mountain has heard your challenge.",
    "The sky answers."
  ],
  "oath": [
    "One promise remains between us.",
    "Let this be our last dawn."
  ]
}
var caption: Label
var voice: AudioStreamPlayer
var remaining := 0.0
var cooldown := 0.0
var match_scene: Node3D

func _ready() -> void:
	layer = 30
	caption = Label.new()
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size", 20)
	caption.add_theme_color_override("font_outline_color", Color.BLACK)
	caption.add_theme_constant_override("outline_size", 6)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	caption.offset_left = -260
	caption.offset_right = 260
	caption.offset_top = -160
	caption.offset_bottom = -100
	caption.set_meta("safe_hud", true)
	voice = AudioStreamPlayer.new()
	voice.bus = "SFX"
	add_child(voice)

func cue(style: String, event: String, force := false) -> void:
	if cooldown > 0 and not force: return
	var words := ""
	if event in ["intro", "phase"] and LINES.has(style):
		words = LINES[style][0 if event == "intro" else 1]
	elif event == "hurt": words = "[Pained grunt]"
	elif event == "effort": words = "[Attack shout]"
	elif event == "defeat": words = "[Final breath]"
	if words.is_empty(): return
	caption.text = words
	caption.visible = bool(GamePreferences.current().data.subtitles)
	remaining = 3.5 if event in ["intro", "phase"] else 1.2
	cooldown = 8.0
	# Missing recordings never delay or block gameplay; subtitles still play.
	var path := "res://assets/sounds/voices/%s_%s.ogg" % [style, event]
	if ResourceLoader.exists(path) and GamePreferences.current().data.enable_sound:
		voice.stream = load(path)
		voice.play()
	ControlLayout.apply_hud(self)

func _process(delta: float) -> void:
	cooldown = maxf(0, cooldown - delta)
	remaining = maxf(0, remaining - delta)
	caption.visible = remaining > 0 and bool(GamePreferences.current().data.subtitles)
