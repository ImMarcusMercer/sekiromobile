class_name AICombatProfile
extends Resource

@export_range(0.10, 0.5) var reaction_delay := 0.20
@export_range(0.10, 0.5) var decision_interval := 0.18
@export_range(0, 1) var recognition := 0.65
@export_range(0, 1) var combo_continuation := 0.35
@export_range(0, 1) var counter_frequency := 0.40
@export_range(0, 1) var discipline := 0.70
@export_range(0, 1) var aggression := 0.45
@export_range(0, 1) var prediction := 0.20
@export_range(0, 1) var deflect_accuracy := 0.45
@export_range(0, 1) var evasion := 0.25
@export var pressure_interval := 2.4
@export var spacing := 2.3
@export var max_combo := 2

static func for_actor(actor: Fighter) -> AICombatProfile:
	var group := "ordinary"
	if actor.ai_style in ["sentinel", "hunter", "scout"]: group = "advanced"
	if actor.ai_style in ["shinobi", "illusion", "mist", "veil"]: group = "ninja"
	if actor.ai_style in ["colossus", "demon", "warden"]: group = "heavy"
	if actor.ai_style in EnemyBrain.BOSSES and group == "ordinary": group = "boss"
	var path := "res://assets/ai/profiles/%s.tres" % actor.ai_style
	if not ResourceLoader.exists(path): path = "res://assets/ai/profiles/%s.tres" % group
	var profile := (load(path) as AICombatProfile).duplicate() as AICombatProfile
	if GameSession.current().mode == "campaign":
		var progress := clampf(float(GameSession.current().stage_id-1)/53.0,0,1)
		profile.reaction_delay *= lerpf(1.15,.95,progress)
		profile.recognition = clampf(profile.recognition+lerpf(-.08,.03,progress),0,1)
		profile.prediction = clampf(profile.prediction+lerpf(-.06,.05,progress),0,1)
	# Profile edits alter decisions, never shared attack startup/damage/speed.
	if actor.ai_style in EnemyBrain.BOSSES and BossMovesets.phase(actor) == 2:
		profile.aggression = minf(0.9, profile.aggression + 0.1)
		profile.pressure_interval *= 0.85
	return profile
