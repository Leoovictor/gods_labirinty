extends CharacterBody3D
## O HERÓI NA FASE 3D: anda em todas as direções em relação à câmera, pula, dá dash e golpeia em volta.
## Quem tem modelo 3D (assets/<heroi>_3d.glb, hoje Zeus) usa deep_model.gd; os outros usam os sprites do jogo, virados para a câmera.
## Passivos valem aqui também: Zeus plana, Xangô pula duas vezes, Iansã/Curupira têm dois dashes no ar.

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const Model = preload("res://scripts/deep_model.gd")

const JUMP := 15.0
const GRAVITY := 36.0
const MAX_FALL := 24.0
const COYOTE := 0.13
const BUFFER := 0.15
const DASH_SPEED := 18.0
const DASH_TIME := 0.17

var game
var hero: Dictionary
var kit := "zeus"
var color := Color.WHITE
var speed := 7.5
var max_hp := 100
var hp := 100
var frozen := true
var coyote := 0.0
var buffer := 0.0
var dash_t := 0.0
var dash_cd := 0.0
var air_dashes := 0
var doubled := false
var gliding := false
var iframes := 0.0
var stagger := 0.0
var atk_t := 0.0
var atk_hit := false
var atk_n := 0
var face := Vector3(0, 0, -1)
var flip := false
var back := true
var ground = null                 # corpo em que está pisando
var fall_v := 0.0
var anim_t := 0.0
var step_t := 0.0
var glide_t := 0.0
var ghost_t := 0.0
var squash := Vector2.ZERO
var pivot: Node3D
var sprite: Sprite3D
var shadow: MeshInstance3D
var anims := {}
var model: Node3D                # corpo 3D (null = sprite)
var die_t := -1.0


func setup(g, pos: Vector3) -> void:
	game = g
	hero = g.state.hero_data()
	kit = String(hero.get("passive_kit", g.state.hero))
	color = Color(hero["color"])
	speed = clampf(float(hero["speed"]), 7.0, 8.6) * (1.0 + 0.04 * g.state.shop_level("sandalias"))
	max_hp = g.state.max_hp()
	hp = max_hp
	position = pos
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50.0)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.4
	cs.shape = cap
	cs.position.y = 0.7
	add_child(cs)
	pivot = Node3D.new()
	add_child(pivot)
	var pre: String = hero["frames"]
	for k in ["idle", "run", "jump", "attack"]:
		anims[k] = Art.frames(pre + "_" + k)
	for k in ["backidle", "backrun", "backjump", "hit1", "hit2", "cloud", "death"]:
		anims[k] = Art.frames_opt(pre + "_" + k, 8 if k == "death" else 4)
	sprite = Art.sprite(anims["idle"][0], 1.0, false)      # sem sombra própria: o herói lê bem em qualquer luz
	pivot.add_child(sprite)
	if ResourceLoader.exists(Model.path_for(g.state.hero)):
		model = Model.new()
		add_child(model)
		model.setup(g.state.hero)
		pivot.visible = false
	# sombra redonda sempre embaixo do herói: mostra onde ele vai cair
	var q := PlaneMesh.new()
	q.size = Vector2(1.3, 1.3)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial;\nrender_mode unshaded, shadows_disabled, fog_disabled;\nuniform float a = 0.6;\nvoid fragment(){ vec2 u = floor(UV * 18.0) / 18.0 + 1.0 / 36.0; float d = length(u - 0.5) * 2.0; ALBEDO = mix(vec3(0.0, 0.02, 0.05), vec3(0.4, 1.0, 0.9), step(0.74, d)); ALPHA = step(d, 0.95) * a; }"
	q.material = m
	shadow = MeshInstance3D.new()
	shadow.mesh = q
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.top_level = true
	add_child(shadow)
	var l := OmniLight3D.new()
	l.light_color = Color("#ffe9c4")
	l.light_energy = 1.1
	l.omni_range = 6.5
	l.position = Vector3(0, 1.8, 0)
	add_child(l)


func _physics_process(delta: float) -> void:
	anim_t += delta
	iframes -= delta
	stagger -= delta
	dash_cd -= delta
	_place_shadow()
	if frozen:
		_animate(delta, Vector2.ZERO)
		return
	var yaw: float = game.cam_yaw
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var inp := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_down", "move_up"))
	var jy := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	if absf(jy) > 0.25:
		inp.y = -jy
	inp = inp.limit_length(1.0)
	if stagger > 0.0:
		inp = Vector2.ZERO
	var dir := right * inp.x + fwd * inp.y
	if dir.length() > 0.15:
		face = dir.normalized()

	var grounded := is_on_floor()
	if grounded:
		coyote = COYOTE
		air_dashes = 0
		doubled = false
	else:
		coyote -= delta
	buffer = BUFFER if Input.is_action_just_pressed("jump3d") else buffer - delta

	if Input.is_action_just_pressed("dash") and dash_cd <= 0.0 and stagger <= 0.0 and (grounded or air_dashes < (2 if kit == "iansa" else 1)):
		dash_t = DASH_TIME
		dash_cd = 0.45
		if not grounded:
			air_dashes += 1
		iframes = maxf(iframes, DASH_TIME + 0.08)
		Som.play("dash")
		Fx.burst(game, global_position + Vector3(0, 0.5, 0), color, 10, 3.0, 0.35)

	if dash_t > 0.0:
		dash_t -= delta
		velocity = face * DASH_SPEED
		ghost_t -= delta
		if ghost_t <= 0.0:
			ghost_t = 0.035
			_ghost()
		if buffer > 0.0 and coyote > 0.0:       # pulo cancela o dash e leva o embalo
			dash_t = 0.0
	else:
		var hv := Vector3(velocity.x, 0, velocity.z)
		var accel := (75.0 if grounded else 42.0) if stagger <= 0.0 else 8.0
		hv = hv.move_toward(dir * speed * (0.5 if atk_t > 0.0 and grounded else 1.0), accel * delta)
		velocity.x = hv.x
		velocity.z = hv.z
		velocity.y = maxf(velocity.y - GRAVITY * delta, -MAX_FALL)

	if buffer > 0.0 and coyote > 0.0 and stagger <= 0.0:
		_jump(JUMP)
		Som.play("jump", -4.0)
	elif buffer > 0.0 and kit == "xango" and not doubled and not grounded and stagger <= 0.0:
		doubled = true
		_jump(JUMP * 0.9)
		Som.play("double_jump")
		Fx.burst(game, global_position, color, 24, 5.0, 0.4)
	if Input.is_action_just_released("jump3d") and velocity.y > 0.0 and velocity.y < JUMP:
		velocity.y *= 0.5
	gliding = kit == "zeus" and not grounded and velocity.y < 0.0 and Input.is_action_pressed("jump3d") and dash_t <= 0.0
	if gliding:
		velocity.y = maxf(velocity.y, -3.2)
		glide_t -= delta
		if glide_t <= 0.0:
			glide_t = 0.07
			Fx.burst(game, global_position + Vector3(0, -0.05, 0), Color("#c9d4ff"), 3, 1.0, 0.35)

	_attack(delta)

	fall_v = velocity.y
	move_and_slide()
	ground = null
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.6:
			ground = c.get_collider()
	if is_on_floor() and not grounded:
		squash = Vector2(0.22, -0.2) * clampf(-fall_v / 16.0, 0.3, 1.0)
		Som.play("land", -6.0)
		Fx.dust(game, global_position + Vector3(0, 0.1, 0), 8, 2.6, Color("#9fd8c4"), 0.2)
		game.on_land(ground, fall_v)
	if is_on_floor() and inp.length() > 0.2:
		step_t -= delta
		if step_t <= 0.0:
			step_t = 0.27
			Som.play("step", -12.0, 0.15)
	_animate(delta, inp)


func _jump(v: float) -> void:
	velocity.y = v
	buffer = 0.0
	coyote = 0.0
	squash = Vector2(-0.2, 0.25)
	Fx.dust(game, global_position + Vector3(0, 0.08, 0), 8, 2.8, Color("#9fd8c4"), 0.25)


## Cogumelo saltador.
func bounce(v: float) -> void:
	_jump(v)
	dash_t = 0.0
	air_dashes = 0
	doubled = false


func _attack(delta: float) -> void:
	if Input.is_action_just_pressed("attack") and atk_t <= 0.08 and stagger <= 0.0:
		atk_t = 0.28
		atk_hit = false
		atk_n = 1 - atk_n
		Som.play("swing%d" % (atk_n + 1), -2.0)
		var s := MeshInstance3D.new()
		var fa := atan2(face.x, face.z)
		s.mesh = Fx.arc_mesh(0.9, 1.9, -0.5, PI + 0.5, 14)
		s.material_override = Fx.glow_mat(color, 2.6)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.basis = Basis(Vector3.UP, fa) * Basis(Vector3.RIGHT, PI * 0.5)
		if atk_n == 1:
			s.basis = s.basis * Basis(Vector3.UP, PI)
		s.position = Vector3(0, 0.75, 0)
		add_child(s)
		var tw := s.create_tween()
		tw.tween_method(func(f: float): s.material_override.set_shader_parameter("fade", f), 1.0, 0.0, 0.22)
		tw.tween_callback(s.queue_free)
	if atk_t > 0.0:
		atk_t -= delta
		if not atk_hit and atk_t < 0.23:
			atk_hit = true
			game.hero_strike(global_position + face * 0.9 + Vector3(0, 0.7, 0), 1.7)


func hurt(amount: int, push: Vector3) -> void:
	if iframes > 0.0 or frozen:
		return
	iframes = 1.1
	hp -= amount
	stagger = 0.28
	dash_t = 0.0
	velocity = push
	Som.play("hurt")
	Fx.damage_number(game, global_position + Vector3(0, 1.8, 0), str(amount), Color("#ff5a6a"), false)
	Fx.burst(game, global_position + Vector3(0, 0.8, 0), Color("#ff5a6a"), 16, 4.0, 0.4)
	game.shake = maxf(game.shake, 0.6)
	if hp <= 0:
		game.on_hero_down()


func _place_shadow() -> void:
	var from := global_position + Vector3(0, 0.4, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -16, 0), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	shadow.visible = not hit.is_empty()
	if hit:
		var h: float = from.y - hit["position"].y - 0.4
		shadow.global_position = hit["position"] + Vector3(0, 0.03, 0)
		shadow.scale = Vector3.ONE * clampf(1.0 - h * 0.05, 0.55, 1.0)
		(shadow.mesh as PlaneMesh).material.set_shader_parameter("a", 0.62 if h > 0.25 else 0.35)


## Sem saúde: cai e se desfaz em luz (as mesmas 8 artes da fase normal, ou o modelo 3D). Devolve quanto dura.
const DEATH_AT := [0.0, 0.16, 0.32, 0.5, 0.74, 0.92, 1.35, 1.7]

func die() -> float:
	die_t = 0.0
	velocity = Vector3.ZERO
	if model != null:
		model.die_t = 0.0
	var at := global_position
	var tw := create_tween()
	tw.tween_interval(1.25)
	tw.tween_callback(func():
		Som.play("special_ready", -6.0, 0.0, 0.7)
		Fx.light_shaft(game, at, color, 1.5, game.cam_yaw)
		Fx.flash_light(game, at + Vector3(0, 0.8, 0), color, 4.0, 6.0, 0.9)
		Fx.burst(game, at + Vector3(0, 0.4, 0), color, 40, 2.6, 1.0))
	tw.tween_interval(0.75)
	tw.tween_callback(func():
		if model == null:
			Fx.pixel_explode(game, sprite, flip, 1.4, true)
			sprite.visible = false)
	return 2.5


func revive() -> void:
	die_t = -1.0
	if model != null:
		model.revive()


func _animate(delta: float, inp: Vector2) -> void:
	if model != null:
		squash = squash.lerp(Vector2.ZERO, 1.0 - exp(-12.0 * delta))
		model.animate(self, delta, inp)
		return
	if die_t >= 0.0:
		die_t += delta
		pivot.rotation.y = game.cam_yaw
		pivot.scale = Vector3.ONE
		if not (anims["death"] as Array).is_empty() and sprite.visible:
			var n := 0
			while n < 7 and die_t >= float(DEATH_AT[n + 1]):
				n += 1
			sprite.texture = anims["death"][n]
			sprite.flip_h = flip
			sprite.position.y = sprite.texture.get_height() * 0.5 * Art.PX
		return
	pivot.rotation.y = game.cam_yaw
	var has_back: bool = not (anims["backrun"] as Array).is_empty()
	back = back and has_back
	if inp.length() > 0.2:
		# de costas quando anda para longe da câmera; de lado quando anda para os lados ou volta
		var side: float = absf(inp.x) * (0.8 if back else 1.25)
		back = has_back and inp.y > 0.0 and inp.y >= side
		if absf(inp.x) > 0.15:
			flip = inp.x < 0.0
	var tex: Texture2D
	if atk_t > 0.0 and not back:
		var f: Array = anims["hit1"] if not (anims["hit1"] as Array).is_empty() else anims["attack"]
		tex = f[clampi(int((0.28 - atk_t) / 0.07), 0, f.size() - 1)]
	elif not is_on_floor() and not frozen:
		var j: Array = anims["backjump"] if back else anims["jump"]
		tex = j[1 if velocity.y > 5.0 else (2 if velocity.y > -3.0 else 3)]
	elif inp.length() > 0.2:
		var r: Array = anims["backrun"] if back else anims["run"]
		tex = r[int(anim_t * 10.0) % r.size()]
	else:
		var d: Array = anims["backidle"] if back and has_back else anims["idle"]
		tex = d[int(anim_t * 5.0) % d.size()]
	sprite.texture = tex
	sprite.position.y = tex.get_height() * 0.5 * Art.PX
	sprite.flip_h = flip and not back
	squash = squash.lerp(Vector2.ZERO, 1.0 - exp(-12.0 * delta))
	pivot.scale = Vector3(1.0 + squash.x, 1.0 + squash.y, 1.0)
	sprite.visible = iframes <= 0.0 or stagger > 0.0 or dash_t > 0.0 or int(anim_t * 18.0) % 2 == 0
	sprite.modulate = Color(1.0, 0.45, 0.45) if stagger > 0.0 else Color(0.9, 0.93, 0.92)


func _ghost() -> void:
	if model != null:
		model.ghost(game, color)
		return
	var g := Sprite3D.new()
	g.texture = sprite.texture
	g.pixel_size = sprite.pixel_size
	g.flip_h = sprite.flip_h
	g.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	g.modulate = Color(color, 0.5)
	game.add_child(g)
	g.global_transform = sprite.global_transform
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.25)
	tw.tween_callback(g.queue_free)
