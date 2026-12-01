extends SceneTree

func _initialize() -> void:
	create_timer(30).timeout.connect(func(): quit(1))
	check.call_deferred()

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("arsenal_network")
	root.get_node("CombatSound").effects_enabled = false
	var authority := CombatAuthority.new(); root.add_child(authority); authority.set_physics_process(false)
	assert(authority.configure("arts","epoch"))
	var floor_body := StaticBody3D.new(); root.add_child(floor_body)
	var floor_collision := CollisionShape3D.new(); var floor_shape := BoxShape3D.new()
	floor_shape.size=Vector3(100,1,100); floor_collision.shape=floor_shape
	floor_body.add_child(floor_collision); floor_body.position.y=-.5
	var actors: Array[Fighter] = []
	for index in range(2):
		var actor := Fighter.new(); actor.is_player = true
		actor.combatant_state = CombatantState.private_practice("arts",index,["one_mind","spear_drive","hammer_quake"],["vitality_flask",""])
		root.add_child(actor); actor.position = Vector3(index*20,5,0)
		actor.focus = 100
		assert(authority.register_fighter(index+11,actor)); actors.append(actor)
	var stream := NetworkInputStream.new()
	stream.action("art",0)
	var packet := stream.next_packet("arts","epoch",0)
	assert(authority.accept_stream_input(11,packet)); authority._physics_process(1.0/60)
	assert(actors[0].art_preparing and actors[0].attack_left == 0)
	assert(not authority.accept_stream_input(11,packet))
	stream.action("art_release",0)
	packet = stream.next_packet("arts","epoch",authority.participants[11].event_ack)
	assert(authority.accept_stream_input(11,packet)); authority._physics_process(1.0/60)
	assert(actors[0].attack_kind == "art_one_mind" and not actors[0].art_preparing)
	assert(not authority.accept_stream_input(11,packet))
	assert(actors[0].journal.events.filter(func(event): return event.action == "art_release").size() == 1)
	# Exercise the optional finisher through authenticated, ordered attack edges.
	# Heartbeats keep the hold alive; redundant packets must not replay it.
	for step in range(270):
		await physics_frame
		if step==210: stream.held("attack",true)
		if step==212: stream.held("attack",false)
		if step%8==0 or step in [210,212]:
			packet=stream.next_packet("arts","epoch",authority.participants[11].event_ack)
			assert(authority.accept_stream_input(11,packet))
			assert(not authority.accept_stream_input(11,packet))
		authority._physics_process(1.0/60)
	assert(actors[0].journal.events.filter(func(event): return event.action=="one_mind_finish_begin").size()==1)
	assert(not actors[0].light_pending,"Buffered finisher input must not leak into a thrust")
	actors[0].reset_for_practice(); actors[0].focus = 100
	stream.action("art",0)
	packet = stream.next_packet("arts","epoch",authority.participants[11].event_ack)
	assert(authority.accept_stream_input(11,packet)); authority._physics_process(1.0/60)
	assert(actors[0].art_preparing)
	for step in range(31): authority._physics_process(1.0/60)
	assert(not actors[0].art_preparing and actors[0].attack_left == 0,"Connection timeout cancels; it must not release the attack")
	stream.action("art_release",0)
	packet = stream.next_packet("arts","epoch",authority.participants[11].event_ack)
	assert(authority.accept_stream_input(11,packet)); authority._physics_process(1.0/60)
	assert(actors[0].attack_left == 0)
	# Round-trip authoritative floor/roll snapshots without auto-standing replicas.
	var view_world := NetworkPracticeWorld.new()
	view_world.config={"id":"arts","epoch":"epoch"}
	view_world.fighters={11:actors[0],12:actors[1]}
	view_world.network=NetworkManager.new()
	actors[0].prone_waiting=true; actors[0].prone_left=0
	actors[0].anim_player.play("arsenal/prone_hold"); actors[0].anim_player.seek(.3,true)
	view_world.authority=authority
	var down_state := view_world.snapshot()
	view_world.authority=null
	actors[0].clear_actions()
	view_world.apply_snapshot(down_state)
	assert(actors[0].prone_waiting and actors[0].prone_left==0)
	assert(actors[0].visual.rotation.x < -1.3,"Zero fall time must not auto-stand a downed replica")
	actors[0].prone_waiting=false; actors[0].roll_recovery_left=.65; actors[0].roll_direction=Vector3.LEFT
	actors[0].anim_player.play("arsenal/prone_roll_left"); actors[0].anim_player.seek(.3,true)
	authority.tick+=3; view_world.authority=authority
	var roll_state := view_world.snapshot(); view_world.authority=null
	actors[0].clear_actions(); view_world.apply_snapshot(roll_state)
	assert(actors[0].roll_recovery_left==.65 and actors[0].roll_direction==Vector3.LEFT)
	assert(actors[0].visual.rotation_order==EULER_ORDER_YZX)
	actors[0].clear_actions(); actors[0].anim_player.play("idle")
	authority.tick+=3; view_world.authority=authority
	var standing_state := view_world.snapshot(); view_world.authority=null
	actors[0].roll_recovery_left=.2; actors[0].visual.rotation.z=1
	view_world.apply_snapshot(standing_state)
	assert(actors[0].roll_recovery_left==0 and absf(actors[0].visual.rotation.z)<.001)
	assert(actors[0].visual.rotation_order==EULER_ORDER_YXZ)
	for direction in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		actors[0].reset_for_practice();actors[0].visual.rotation.y=0
		actors[0].prone_waiting=true;actors[0].prone_left=0
		stream.action("dash",direction)
		packet=stream.next_packet("arts","epoch",authority.participants[11].event_ack)
		assert(authority.accept_stream_input(11,packet));authority._physics_process(1.0/60)
		assert(actors[0].roll_recovery_left>0)
		var expected_clip:=str(actors[0].anim_player.current_animation)
		var expected_direction:=actors[0].roll_direction
		view_world.authority=authority
		var directional_state:=view_world.snapshot();view_world.authority=null
		actors[0].clear_actions();view_world.apply_snapshot(directional_state)
		assert(actors[0].anim_player.current_animation==expected_clip)
		assert(actors[0].roll_direction==expected_direction)
		assert(actors[0].visual.rotation_order==EULER_ORDER_YZX)
	# Directional peril falls and recoveries must survive snapshot correction.
	for fallen in ["front","back","left","right"]:
		actors[0].reset_for_practice(); actors[0].floor_variant = fallen
		actors[0].prone_waiting = true; actors[0].prone_left = .4
		actors[0].anim_player.play("arsenal/peril_fall_"+fallen,0); actors[0].anim_player.advance(.081); actors[0].anim_player.seek(.4,true)
		var expected_basis := actors[0].visual.basis
		authority.tick += 3; view_world.authority = authority
		var fallen_state := view_world.snapshot(); view_world.authority = null
		actors[0].clear_actions(); actors[0].anim_player.play("idle",0)
		view_world.apply_snapshot(fallen_state)
		assert(actors[0].floor_variant == fallen and actors[0].prone_waiting)
		# Snapshot changes deliberately blend for 80 ms. Compare the settled
		# authoritative pose, rather than the first blended entry frame.
		actors[0].anim_player.advance(.081); actors[0].anim_player.seek(fallen_state.actors[11].time,true)
		assert(actors[0].visual.basis.get_rotation_quaternion().angle_to(expected_basis.get_rotation_quaternion())<.001)
		actors[0].prone_left = 0
		assert(actors[0].start_dash(Vector2.RIGHT))
		actors[0].anim_player.advance(.081); actors[0].anim_player.seek(.2,true)
		expected_basis = actors[0].visual.basis
		authority.tick += 3; view_world.authority = authority
		var recovery_state := view_world.snapshot(); view_world.authority = null
		actors[0].clear_actions(); actors[0].anim_player.play("idle",0)
		view_world.apply_snapshot(recovery_state)
		assert(actors[0].floor_variant==fallen and actors[0].roll_recovery_left>0)
		actors[0].anim_player.advance(.081); actors[0].anim_player.seek(recovery_state.actors[11].time,true)
		assert(actors[0].visual.basis.get_rotation_quaternion().angle_to(expected_basis.get_rotation_quaternion())<.001)
	print("PASS directional peril fall/roll clips and orientations round-trip for all four impact sides")
	# New Art goes through the same authenticated command/authority boundary.
	for index in range(actors.size()):
		actors[index].reset_for_practice()
		actors[index].position = Vector3(0,.01,-2.2*index)
		actors[index].visual.rotation.y = PI*index
	actors[0].combatant_state.art_slots[2] = "mortal_draw"
	actors[0].focus = 100
	stream.action("art",2)
	packet = stream.next_packet("arts","epoch",authority.participants[11].event_ack)
	assert(authority.accept_stream_input(11,packet))
	assert(not authority.accept_stream_input(11,packet))
	authority._physics_process(1.0/60)
	assert(actors[0].attack_kind == "art_mortal_draw" and actors[0].focus == 50)
	for step in range(170):
		await physics_frame
		if step%8 == 0:
			packet = stream.next_packet("arts","epoch",authority.participants[11].event_ack)
			assert(authority.accept_stream_input(11,packet))
		authority._physics_process(1.0/60)
		if step == 48:
			view_world.authority = authority
			var draw_state := view_world.snapshot(); view_world.authority = null
			actors[0].clear_actions()
			view_world.apply_snapshot(draw_state)
			assert(actors[0].arsenal.drawn_blade.visible and not actors[0].katana_model.visible)
			# Continue the authority's second-contact clock after this visual check.
			actors[0].arsenal.active_art = "mortal_draw"
			actors[0].arsenal.active_serial = actors[0].attack_serial
			actors[0].arsenal.elapsed = 50.0/60
	var contacts := actors[0].journal.events.filter(func(e): return e.action == "hit_attempt" and e.data.kind == "art_mortal_draw")
	assert(contacts.size() == 2 and actors[1].hp < actors[1].max_hp-130)
	print("PASS Mortal Draw authenticated Art input, duplicate rejection, two authority contacts and drawn-weapon snapshot")
	view_world.network.free(); view_world.free()
	print("PASS authoritative directional dash commands and four recovery clip snapshot round-trips")
	print("PASS down/roll/standing snapshot round-trip and replica orientation reset")
	print("PASS arsenal authoritative network: ordered hold/release, duplicate rejection, exactly-once release and buffered finisher, timeout cancel and late release rejection")
	print("COMPATIBILITY_FINGERPRINT ",NetworkManager.fingerprint())
	authority.stop(); authority.queue_free()
	for actor in actors: actor.queue_free()
	await process_frame
	quit()

