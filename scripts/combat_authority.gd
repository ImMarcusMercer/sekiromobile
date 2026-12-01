class_name CombatAuthority
extends Node
signal execution_impact(serial: int, victim: Fighter)

# Local simulation service, not an RPC receiver. The transport adapter must pass
# its authenticated sender ID, never an owner ID supplied in a packet.
# Retain Godot's existing 60 Hz physics baseline; no client timestamps drive time.
const INPUT_TIMEOUT_TICKS := 30
const MAX_SEQUENCE_ADVANCE := 120
const MAX_QUEUE := 4
const MAX_ACTIONS := 3
var match_id := ""
var epoch := ""
var tick := 0
var participants: Dictionary = {}
var rejected_inputs := 0
var execution: Dictionary = {}
var execution_serial := 0
const EXECUTION_DURATION := 2.4
const EXECUTION_IMPACT := 0.9

func configure(id: String, room_epoch: String) -> bool:
	if not participants.is_empty() or id.is_empty() or room_epoch.is_empty(): return false
	match_id = id
	epoch = room_epoch
	tick = 0
	return true

func register_fighter(peer_id: int, fighter: Fighter) -> bool:
	if match_id.is_empty() or peer_id <= 0 or participants.has(peer_id) or participants.size() >= 2: return false
	if not is_instance_valid(fighter) or not fighter.is_inside_tree() or fighter.combatant_state == null or fighter.externally_simulated: return false
	for entry in participants.values():
		if entry.fighter == fighter or entry.fighter.combatant_state == fighter.combatant_state: return false
	fighter.is_player = true # Remote human, never EnemyBrain.
	fighter.externally_simulated = true
	participants[peer_id] = {"fighter": fighter, "queue": [], "received": 0,
		"ack": 0, "last_tick": tick, "attack": false, "guard": false,
		"stream":false,"packet_seq":0,"event_received":0,"event_ack":0,
		"events":[],"stream_move":Vector2.ZERO}
	if participants.size() == 2:
		var entries := participants.values()
		entries[0].fighter.opponent = entries[1].fighter
		entries[1].fighter.opponent = entries[0].fighter
	return true

func reject_input() -> bool:
	rejected_inputs += 1
	return false

func valid_event(fighter: Fighter, name: Variant, value: Variant) -> bool:
	if not name is String: return false
	match name:
		"attack", "guard": return value is bool
		"dash": return value is Vector2 and value.is_finite() and value.length() <= 1.001
		"jump", "heavy", "deathblow", "art_cancel": return value == null
		"art", "art_release": return value is int and value >= 0 and value < SkillCatalog.ART_SLOTS
		"item": return value is String and fighter.combatant_state.item_slots.has(value) and SkillCatalog.ITEMS.has(value)
	return false

# Internet stream: replaceable movement plus bounded redundant action history.
# Validate the whole packet before committing any state; duplicate event IDs never
# execute twice. The ordinary frame API below remains for local regression fixtures.
func accept_stream_input(sender: int, packet: Dictionary) -> bool:
	if not participants.has(sender) or packet.size() != 6: return reject_input()
	for key in ["match","epoch","seq","move","head","events"]:
		if not packet.has(key): return reject_input()
	if packet.match != match_id or packet.epoch != epoch: return reject_input()
	var entry: Dictionary = participants[sender]
	if not is_instance_valid(entry.fighter): return reject_input()
	if not packet.seq is int or packet.seq <= entry.packet_seq or packet.seq > entry.packet_seq + MAX_SEQUENCE_ADVANCE: return reject_input()
	if not packet.move is Vector2 or not packet.move.is_finite() or packet.move.length() > 1.001: return reject_input()
	if not packet.head is int or packet.head < entry.event_received or packet.head > entry.event_ack + NetworkInputStream.MAX_PENDING: return reject_input()
	if not packet.events is Array or packet.events.size() > NetworkInputStream.EVENTS_PER_PACKET: return reject_input()
	var received: int = entry.event_received
	var previous := -1
	var additions: Array[Dictionary] = []
	for event in packet.events:
		if not event is Dictionary or event.size() != 3: return reject_input()
		for key in ["id","name","value"]:
			if not event.has(key): return reject_input()
		if not event.id is int or event.id <= 0 or event.id > packet.head: return reject_input()
		if previous >= 0 and event.id != previous + 1: return reject_input()
		previous = event.id
		if not valid_event(entry.fighter,event.name,event.value): return reject_input()
		if event.id <= received: continue
		if event.id != received + 1: return reject_input()
		additions.append(event.duplicate(true))
		received = event.id
	if received < packet.head and packet.events.is_empty(): return reject_input()
	if entry.events.size() + additions.size() > NetworkInputStream.MAX_PENDING: return reject_input()
	if not entry.stream and not entry.queue.is_empty(): return reject_input()
	entry.stream = true
	entry.packet_seq = packet.seq
	entry.stream_move = packet.move
	entry.event_received = received
	entry.events.append_array(additions)
	entry.last_tick = tick
	return true

# Full held state is redundant in every frame: lost releases cannot stick forever.
# Discrete actions are sequenced and processed once, not reconstructed from held state.
func accept_input(sender: int, frame: Dictionary) -> bool:
	if not participants.has(sender) or frame.size() != 7: return reject_input()
	for key in ["match", "epoch", "seq", "move", "attack", "guard", "actions"]:
		if not frame.has(key): return reject_input()
	if frame.match != match_id or frame.epoch != epoch or not frame.seq is int: return reject_input()
	var entry: Dictionary = participants[sender]
	if entry.stream: return reject_input() # Do not mix protocols for one fighter.
	if not is_instance_valid(entry.fighter): return reject_input()
	if frame.seq <= entry.received or frame.seq > entry.received + MAX_SEQUENCE_ADVANCE: return reject_input()
	if not frame.move is Vector2 or not frame.move.is_finite() or frame.move.length() > 1.001: return reject_input()
	if not frame.attack is bool or not frame.guard is bool or not frame.actions is Array: return reject_input()
	if frame.actions.size() > MAX_ACTIONS or entry.queue.size() >= MAX_QUEUE: return reject_input()
	for action in frame.actions:
		if not action is Dictionary or action.size() != 2 or not action.has("name") or not action.has("value"): return reject_input()
		if not action.name is String: return reject_input()
		match action.name:
			"dash":
				if not action.value is Vector2 or not action.value.is_finite() or action.value.length() > 1.001: return reject_input()
			"jump", "heavy", "deathblow":
				if action.value != null: return reject_input()
			"art":
				if not action.value is int or action.value < 0 or action.value >= SkillCatalog.ART_SLOTS: return reject_input()
			"item":
				if not action.value is String or not entry.fighter.combatant_state.item_slots.has(action.value) or not SkillCatalog.ITEMS.has(action.value): return reject_input()
			_: return reject_input()
	entry.received = frame.seq
	entry.queue.append(frame.duplicate(true))
	return true

func clear_input(entry: Dictionary) -> void:
	var fighter: Fighter = entry.fighter
	fighter.move_axis = Vector2.ZERO
	fighter.cancel_light_input() # Timeout must not turn a held charge into an attack.
	if fighter.art_preparing: fighter.arsenal.cancel()
	fighter.end_guard()
	entry.attack = false
	entry.guard = false

func apply_frame(entry: Dictionary, frame: Dictionary) -> void:
	var fighter: Fighter = entry.fighter
	fighter.move_axis = frame.move
	if frame.attack != entry.attack:
		fighter.command("light_down" if frame.attack else "light_up")
	if frame.guard != entry.guard:
		fighter.command("guard_down" if frame.guard else "guard_up")
	entry.attack = frame.attack
	entry.guard = frame.guard
	for action in frame.actions:
		if action.name == "deathblow":
			try_execution(fighter)
			continue
		var payload := {}
		match action.name:
			"dash": payload = {"direction": action.value}
			"art", "art_release": payload = {"slot": action.value}
			"item": payload = {"id": action.value}
		fighter.command(action.name, payload)
	entry.ack = frame.seq # Processed, not a claim that each requested action succeeded.
	entry.last_tick = tick

func apply_stream_event(entry: Dictionary, event: Dictionary) -> void:
	var fighter: Fighter = entry.fighter
	match event.name:
		"attack":
			if entry.attack != event.value: fighter.command("light_down" if event.value else "light_up")
			entry.attack = event.value
		"guard":
			if entry.guard != event.value: fighter.command("guard_down" if event.value else "guard_up")
			entry.guard = event.value
		"deathblow": try_execution(fighter)
		_:
			var payload := {}
			match event.name:
				"dash": payload = {"direction":event.value}
				"art", "art_release": payload = {"slot":event.value}
				"item": payload = {"id":event.value}
			fighter.command(event.name,payload)
	entry.event_ack = maxi(entry.event_ack,int(event.id))

func discard_stream_events(entry: Dictionary) -> void:
	entry.events.clear()
	entry.event_ack = entry.event_received
	entry.stream_move = Vector2.ZERO

func _physics_process(delta: float) -> void:
	if participants.size() != 2: return
	for entry in participants.values():
		if not is_instance_valid(entry.fighter) or not entry.fighter.is_inside_tree():
			stop()
			return
	tick += 1
	# Both inputs are applied before either actor advances. Stable registration
	# order is the current simulation ordering, not yet a simultaneous-hit policy.
	for entry in participants.values():
		if entry.stream:
			if tick - int(entry.last_tick) >= INPUT_TIMEOUT_TICKS:
				discard_stream_events(entry)
				clear_input(entry)
			else:
				entry.fighter.move_axis = entry.stream_move
				if not entry.events.is_empty():
					# Keep press/release on separate simulation ticks, without a
					# round trip between them. Discard actions during paired locks.
					var event: Dictionary = entry.events.pop_front()
					if execution.is_empty(): apply_stream_event(entry,event)
					else: entry.event_ack = event.id
			entry.ack = entry.packet_seq
		elif not entry.queue.is_empty(): apply_frame(entry, entry.queue.pop_front())
		elif tick - int(entry.last_tick) == INPUT_TIMEOUT_TICKS: clear_input(entry)
	for entry in participants.values():
		# Held guard resumes after attacks, hit recovery, healing and stagger,
		# matching offline input. begin_guard enforces every physical action lock.
		if entry.guard: entry.fighter.begin_guard()
		entry.fighter.simulate_step(delta)
	advance_execution(delta)

func try_execution(attacker: Fighter) -> bool:
	if not execution.is_empty() or not attacker.journal.can_act(attacker): return false
	var victim := attacker.opponent
	if victim == null or victim.hearts <= 0 or victim.hp <= 0 or victim.combat_locked or victim.stagger_left <= 0 or victim.posture < victim.max_posture: return false
	var offset := victim.global_position - attacker.global_position
	if offset.length() > 3.0 or absf(offset.y) > 1.0: return false
	var ray := PhysicsRayQueryParameters3D.create(attacker.global_position + Vector3.UP, victim.global_position + Vector3.UP, 1)
	ray.exclude = [attacker.get_rid(), victim.get_rid()]
	if not attacker.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): return false
	offset.y = 0
	if offset.length_squared() < 0.001: offset = Vector3.FORWARD
	var forward := offset.normalized()
	execution_serial += 1
	execution = {"serial": execution_serial, "start_tick": tick, "elapsed": 0.0,
		"attacker": attacker, "victim": victim, "impact": false, "heart": false,
		"start": attacker.global_position, "target": victim.global_position - forward * 1.15}
	for entry in participants.values():
		entry.queue.clear()
		discard_stream_events(entry)
		clear_input(entry)
	attacker.lock_for_deathblow(false)
	victim.lock_for_deathblow(true)
	attacker.visual.rotation.y = atan2(-forward.x, -forward.z)
	victim.visual.rotation.y = atan2(forward.x, forward.z)
	return true

func advance_execution(delta: float) -> void:
	if execution.is_empty(): return
	execution.elapsed += delta
	var attacker: Fighter = execution.attacker
	var victim: Fighter = execution.victim
	attacker.global_position = execution.start.lerp(execution.target, smoothstep(0.0, 0.28, execution.elapsed))
	if execution.elapsed >= EXECUTION_IMPACT and not execution.impact:
		execution.impact = true
		victim.hp = maxf(0, victim.hp - victim.health_cap() * 0.35)
		if victim.hp <= 0:
			execution.heart = true
			victim.hearts = maxi(0, victim.hearts - 1)
			victim.lost_heart.emit(victim)
			if victim.hearts == 0: victim.eliminated.emit(victim)
		execution_impact.emit(execution.serial, victim)
	if execution.elapsed < EXECUTION_DURATION: return
	for actor in [attacker, victim]:
		actor.combat_locked = actor.hearts <= 0
		actor.clear_actions()
		if actor.hearts > 0: actor.restore_standing_pose()
	if victim.hearts > 0:
		if execution.heart:
			victim.buff_id = ""
			victim.buff_left = 0
			victim.hp = victim.health_cap()
		victim.posture = 0
		victim.recovery_wait = CombatRules.POSTURE_DELAY
	for entry in participants.values():
		entry.queue.clear()
		discard_stream_events(entry)
		clear_input(entry)
	execution.clear()

func stop() -> void:
	execution.clear()
	for entry in participants.values():
		if is_instance_valid(entry.fighter):
			clear_input(entry)
			# Keep detached fighters frozen; explicit reset/rebind is required.
			entry.fighter.set_physics_process(false)
	participants.clear()
	match_id = ""
	epoch = ""

func _exit_tree() -> void:
	stop()
