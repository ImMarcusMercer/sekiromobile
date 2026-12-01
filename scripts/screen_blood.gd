class_name ScreenBlood
extends Control

# Cosmetic local-view feedback; polls replicated state as well as local signals.
# No screen-texture read, post-processing pass, particles or gameplay mutation.
var actor: Fighter
var pulse := 0.0
var health_ratio := 1.0
var last_hp := 0.0
var last_hearts := 0
var was_staggered := false
var splashes: Array[Dictionary] = []
var stain: ImageTexture

func _ready() -> void:
	name = "ScreenBlood"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if stain==null:
		var pixels := Image.create(128,128,false,Image.FORMAT_RGBA8)
		for y in range(128):
			for x in range(128):
				var point := (Vector2(x,y)-Vector2(63.5,63.5))/62.0
				var angle := atan2(point.y,point.x)
				var edge := 1.0+.11*sin(angle*3.0)+.07*sin(angle*5.0+1.3)+.04*sin(angle*9.0)
				var distance := point.length()/edge
				var opacity := (1.0-smoothstep(.55,1.0,distance))*.82
				pixels.set_pixel(x,y,Color(.29+.025*sin(x*.17+y*.10),.009,.018,opacity))
		stain = ImageTexture.create_from_image(pixels)
	var random := RandomNumberGenerator.new(); random.seed = 48291
	for i in range(18):
		var side := i%3
		var point := Vector2(random.randf_range(.10,.90),random.randf_range(-.02,.045))
		if side<2: point = Vector2(random.randf_range(-.02,.055) if side==0 else random.randf_range(.945,1.02),random.randf_range(.12,.86))
		splashes.append({"point":point,"radius":random.randf_range(.036,.065),"stretch":random.randf_range(1.0,1.7)})
	resized.connect(queue_redraw)

func bind(fighter: Fighter) -> void:
	if is_instance_valid(actor) and actor.damage_received.is_connected(on_damage): actor.damage_received.disconnect(on_damage)
	actor = fighter; pulse = 0
	last_hp = actor.hp; last_hearts = actor.hearts
	was_staggered = actor.stagger_left>0
	health_ratio = clampf(actor.hp/maxf(actor.health_cap(),1),0,1)
	actor.damage_received.connect(on_damage)
	queue_redraw()

func on_damage(amount: float) -> void:
	if amount>0: pulse = maxf(pulse,.78+minf(amount/600.0,.22))

func _process(delta: float) -> void:
	if not is_instance_valid(actor): return
	health_ratio = clampf(actor.hp/maxf(actor.health_cap(),1),0,1)
	if actor.hp<last_hp: on_damage(last_hp-actor.hp)
	if actor.hearts<last_hearts: on_damage(actor.health_cap()*.3)
	var staggered_now := actor.stagger_left>0
	if staggered_now and not was_staggered: pulse = maxf(pulse,.70)
	if staggered_now: pulse = maxf(pulse,.34)
	last_hp = actor.hp; last_hearts = actor.hearts; was_staggered = staggered_now
	var previous := pulse
	pulse = maxf(0,pulse-delta*.58)
	if pulse>0 or previous>0: queue_redraw()

func density() -> int:
	return 12+int(round((1.0-health_ratio)*6.0))

func _draw() -> void:
	if pulse<=0: return
	var scale_ := minf(size.x,size.y)
	var alpha := pulse*(.31+(1.0-health_ratio)*.08)
	for i in range(mini(density(),splashes.size())):
		var entry: Dictionary = splashes[i]
		var center: Vector2 = entry.point*size
		var radius: float = entry.radius*scale_
		var extent := Vector2(radius,radius*entry.stretch)
		draw_texture_rect(stain,Rect2(center-extent,extent*2),false,Color(1,1,1,alpha*1.35))
		if i%3==0:
			draw_line(center,center+Vector2(radius*.18,radius*2.8),Color(.30,.014,.02,alpha*.4),maxf(1,radius*.13),true)
			draw_circle(center+Vector2(radius*.18,radius*2.8),radius*.10,Color(.30,.014,.02,alpha*.45),true,-1,true)
