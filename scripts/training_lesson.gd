class_name TrainingLesson
extends Node

const DEATHBLOW_STEP := 5
const LESSONS := [
 "BASIC ATTACKS / Tap Attack to slash. Hold Attack for a thrust. Land two basic hits.",
 "BLOCK / Hold Deflect to block the incoming slash.",
 "DEFLECT / Release the button, then tap Deflect just as the slash lands.",
 "MIKIRI / Read the thrust cue. Release the joystick and tap Dash into the thrust.",
 "JUMP COUNTER / Jump over the sweep. Move above the partner and tap Jump again for a head stomp.",
 "DEATHBLOW / Tap the red marker or Attack near the staggered partner.",
 "LIGHTNING COUNTER / Jump as lightning lands. Catch it in the air, then tap Attack before landing."
]
var match_scene: Node3D
var step := 0
var basic_hits := 0
var attack_clock := 1.2
var pending := false
var finished := false
var deathblow_hearts := 3
var successful_steps: Array[int] = []

func _ready() -> void:
 var enemy: Fighter = match_scene.enemy
 enemy.ai_style = "training"; enemy.set_meta("guided_training",true); enemy.enemy_ai = null
 enemy.training_invulnerable = true; match_scene.player.training_invulnerable = true
 match_scene.player.struck.connect(on_player_struck)
 enemy.struck.connect(on_partner_struck)
 match_scene.player.item_feedback.connect(func(message: String):
  if step == 4 and message == "HEAD STOMP": advance())
 prepare_step()

func on_player_struck(victim: Fighter, result: String) -> void:
 if victim != match_scene.enemy or pending or finished: return
 if step == 0 and result == "HIT" and not match_scene.player.attack_kind.begins_with("art_"):
  basic_hits += 1
  if basic_hits >= 2: advance()
  else: show_step()
 elif step == 6 and result == "LIGHTNING RETURN": advance()

func on_partner_struck(victim: Fighter, result: String) -> void:
 if victim != match_scene.player: return
 if step == 1 and result == "BLOCK" or step == 2 and result == "DEFLECT" or step == 3 and result == "MIKIRI": advance()

func allows_deathblow() -> bool: return step == DEATHBLOW_STEP and not pending

func advance() -> void:
 if pending or finished: return
 pending = true
 apply_advance.call_deferred()

func apply_advance() -> void:
 successful_steps.append(step)
 if step == LESSONS.size()-1:
  complete(); return
 step += 1; pending = false
 prepare_step()

func prepare_step() -> void:
 var player: Fighter = match_scene.player; var enemy: Fighter = match_scene.enemy
 for actor in [player,enemy]:
  actor.clear_actions(); actor.combat_locked = false; actor.stagger_left = 0; actor.reaction_left = 0
  actor.end_guard(); actor.deflect_left = 0
  actor.posture = 0; actor.posture_reset_pending = false; actor.hp = actor.health_cap()
  actor.velocity = Vector3.ZERO; actor.move_axis = Vector2.ZERO
  actor.lightning.reset(); actor.restore_standing_pose()
 player.global_position = Vector3(0,.2,2)
 enemy.global_position = Vector3(0,.2,0 if step < 6 else -2)
 player.visual.rotation.y = 0; enemy.visual.rotation.y = PI
 attack_clock = 1.2
 if step == DEATHBLOW_STEP:
  deathblow_hearts = enemy.hearts; enemy.begin_stagger()
 if step == 6:
  enemy.ai_style = "oath"; enemy.hearts = 1
 show_step()

func show_step() -> void:
 match_scene.objective_label.text = "TUTORIAL %d / 7\n%s" % [step+1,LESSONS[step]]
 if step == 0: match_scene.objective_label.text += "\nHits: %d / 2" % basic_hits
 match_scene.objective_label.size.y = 160

func _process(delta: float) -> void:
 if finished or pending or match_scene.game_over: return
 var player: Fighter = match_scene.player; var enemy: Fighter = match_scene.enemy
 player.hp = player.health_cap()
 if step == DEATHBLOW_STEP:
  if enemy.hearts < deathblow_hearts and not match_scene.deathblow_active:
   advance(); return
  if enemy.stagger_left <= 0 and not enemy.combat_locked: enemy.begin_stagger()
  return
 enemy.hp = enemy.health_cap()
 if player.prone_waiting or player.prone_left > 0 or player.roll_recovery_left > 0:
  match_scene.objective_label.text = "TUTORIAL %d / 7\nMove the joystick and tap Roll to stand, then try again." % (step+1)
  return
 show_step()
 if step not in [1,2,3,4,6]: return
 attack_clock -= delta
 if attack_clock > 0 or enemy.attack_left > 0 or enemy.reaction_left > 0 or player.reaction_left > 0: return
 attack_clock = 2.8 if step < 6 else 4.5
 if step < 6: enemy.start_attack({1:"light",2:"light",3:"thrust",4:"sweep"}[step])
 else:
  var move := "oath_storm_spear_verdict"
  enemy.ai_attack_step += 1; enemy.move_sequence.special_ticket = enemy.ai_attack_step
  enemy.move_sequence.cooldowns.erase(move)
  enemy.move_sequence.begin(move)

func complete() -> void:
 finished = true; pending = false; match_scene.game_over = true
 match_scene.player.combat_locked = true; match_scene.enemy.clear_actions(); match_scene.enemy.combat_locked = true
 match_scene.show_results(true)
