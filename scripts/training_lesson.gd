class_name TrainingLesson
extends Node

var match_scene: Node3D
var step := 0
var attack_clock := 1.0
var move_origin := Vector3.ZERO
const LESSONS := ["MOVE / Walk using WASD, arrows, joystick or left stick.", "JUMP / Press Space or JUMP. You can move in the air.", "SLASH / Tap attack near the bot. Hold attack for a thrust.", "DEFLECT / Tap guard as the ordinary slash lands.", "MIKIRI / Read the thrust cue, then dash without movement just before impact.", "SWEEP COUNTER / Jump over the sweep, then press jump again near the bot.", "COMBAT ART / Focus is filled. Use your first Art.", "ITEM / Vitality is reduced. Use item 1 to drink a temporary flask.", "DEATHBLOW / Attack or press F near the staggered bot."]

func _ready() -> void:
	match_scene.enemy.ai_style = "training"
	match_scene.player.training_invulnerable = true
	match_scene.enemy.training_invulnerable = true
	move_origin = match_scene.player.global_position
	match_scene.player.jumped.connect(func():
		if step == 1: advance()
	)
	match_scene.player.struck.connect(func(_victim: Fighter, _result: String):
		if step == 2: advance()
	)
	match_scene.enemy.struck.connect(func(_victim: Fighter, result: String):
		if step == 3 and result == "DEFLECT" or step == 4 and result == "MIKIRI": advance()
	)
	match_scene.player.item_feedback.connect(func(message: String):
		if step == 5 and message == "JUMP COUNTER" or step == 7 and message == "FLASK ACTIVATED": advance()
	)
	match_scene.player.attack_started.connect(func(_fighter: Fighter, kind: String):
		if step == 6 and kind.begins_with("art_"): advance()
	)
	show_step()

func show_step() -> void:
	match_scene.objective_label.text = "TRAINING %d / %d\n%s" % [step + 1, LESSONS.size(), LESSONS[step]]
	match_scene.objective_label.text = match_scene.objective_label.text.replace("Space", OS.get_keycode_string(GamePreferences.current().key("jump")))
	match_scene.objective_label.size.y = 140

func advance() -> void:
	if step >= LESSONS.size() - 1: complete(); return
	step += 1
	attack_clock = 1.2
	var player: Fighter = match_scene.player
	var enemy: Fighter = match_scene.enemy
	enemy.clear_actions()
	enemy.posture = 0
	enemy.stagger_left = 0
	enemy.reaction_left = 0
	if step in [2, 3, 4, 5, 8]:
		enemy.global_position = player.global_position + Vector3(0, 0, -2)
		enemy.visual.rotation.y = PI
		player.visual.rotation.y = 0
	if step == 6: player.focus = 100
	if step == 7: player.hp = 500
	if step == 8:
		player.clear_actions()
		enemy.begin_stagger()
	show_step()

func _process(delta: float) -> void:
	if match_scene.game_over: return
	var player: Fighter = match_scene.player
	var enemy: Fighter = match_scene.enemy
	if step == 0 and player.global_position.distance_to(move_origin) > 1.2: advance()
	if step == 8:
		if enemy.hearts < 3: complete(); return
		if enemy.stagger_left <= 0: enemy.begin_stagger()
	if step in [3, 4, 5]:
		attack_clock -= delta
		if attack_clock <= 0 and enemy.attack_left <= 0:
			attack_clock = 2.8
			enemy.start_attack({3: "light", 4: "thrust", 5: "sweep"}[step])
	if step < 8: enemy.hp = enemy.health_cap()

func complete() -> void:
	match_scene.game_over = true
	match_scene.player.combat_locked = true
	match_scene.enemy.combat_locked = true
	match_scene.show_results(true)
