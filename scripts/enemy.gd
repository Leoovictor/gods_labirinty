extends CharacterBody3D
## VILÕES DE OUTRAS MITOLOGIAS, que atravessaram os portais da sombra para as terras dos deuses (Brasil, terras nórdicas, Orixás).
##   brute  → Draugr (morto-vivo nórdico): patrulha, persegue, avisa (pisca vermelho) e ataca.
##   wolf   → Lobo de gelo (nórdico): rápido, morde e recua.
##   flyer  → Obsessor (espírito da sombra): voa (colide com o cenário), paira longe e atira orbes de sombra; às vezes mergulha.
##   (o Draugr às vezes arremessa um machado de gelo; o Guardião solta um leque de orbes a cada 4 ataques)
##   caster → Feiticeira-maldição: flutua e lança bolas de fogo.
##   boss   → um chefe diferente por fase (scripts/boss.gd); aqui ficam a couraça de sombra e a luta base do Jarl Draugr.
##   portal → Portal da sombra: não anda; quando Zeus chega perto, solta ondas de vilões até ser destruído.

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const DataS = preload("res://scripts/data.gd")

const NAMES := {
	"brute": "Draugr", "wolf": "Lobo de gelo", "flyer": "Obsessor",
	"caster": "Feiticeira", "boss": "Guardião da Sombra", "portal": "Portal da sombra", "dummy": "Boneco de treino", "tentacle": "Tentáculo do fosso",
}

var game
var kind := "brute"
var hp := 70
var max_hp := 70
var dead := false
var facing := -1
var half := Vector2(0.4, 0.75)
var scale_f := 1.0
var sprite_scale := -1.0        # chefes: arte própria já no tamanho certo
var dmg_k := 1.0
var damage := 14
var contact_damage := 8
var aggro := true
var state := "patrol"
var state_t := 0.0
var attack_cd := 0.0
var attacks := 0
var stun := 0.0
var flash := 0.0
var retreat_t := 0.0
var t := 0.0
var home := Vector3.ZERO
var tint := Color(1, 1, 1)
var frames: Array = []
var fps := 6.0
var flying := false
var dazed_t := 0.0     # aparado (parry): atordoado e recebendo +50% de dano
## Guardião: COURAÇA DE SOMBRA. Fora das janelas abaixo, os golpes só tiram 20% do dano. O padrão para vencê-lo:
##   1) aparar (F) o golpe da espada → atordoado 2.4 s;  2) pular a onda do salto → fica preso no chão 1.6 s;
##   3) devolver o orbe de sombra nele → atordoado 1.6 s.  Abaixo de metade da vida ele fica mais rápido.
const BOSS_GUARD := 0.2
var pinned_t := 0.0    # Guardião preso no chão depois do salto
var blocked_hits := 0
var burn_t := 0.0      # Brasa da Forja: queimando
var burn_tick := 0.0

# Portal
var waves_left := 3
var wave_t := 1.5
var spawned: Array = []

var pivot: Node3D
var death_frames: Array = []   # vilão caindo e deitado no chão (art_src/enemies); vazio = morte antiga (some)
var corpse := false            # morto e caindo/deitado: fica no cenário
var fall_t := 0.0
var sprite: Sprite3D
var bar_root: Node3D
var bar_fg: MeshInstance3D


func setup(g, k: String, pos: Vector3) -> void:
	game = g
	kind = k
	position = pos
	home = pos
	t = randf() * 10.0
	axis_lock_linear_z = true
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.3
	collision_layer = 4
	collision_mask = 1 if kind == "boss" else 25     # 8 = lajes de mármore (o Guardião passa por baixo delas)
	match kind:
		"flyer":
			hp = 34
			damage = 10
			contact_damage = 10
			half = Vector2(0.45, 0.55)
			flying = true
			frames = Art.frames("obsessor")
		"caster":
			hp = 40
			damage = 12
			contact_damage = 6
			half = Vector2(0.45, 0.8)
			flying = true
			frames = Art.frames("sorceress")
		"wolf":
			hp = 40
			damage = 10
			contact_damage = 8
			half = Vector2(0.75, 0.5)
			fps = 10.0
			frames = Art.frames("frostwolf")
		"boss", "tentacle":
			_setup_boss()
		"dummy":
			# boneco de treino (Fase 0): não anda nem ataca
			hp = 45
			contact_damage = 0
			tint = Color(0.75, 0.7, 0.62)
			frames = Art.frames("draugr")
		"portal":
			hp = 90
			contact_damage = 0
			half = Vector2(1.2, 1.6)
			fps = 10.0
			collision_layer = 0
			collision_mask = 0
			frames = Art.frames("portal_idle", 8)
		_:
			hp = 70
			frames = Art.frames("draugr")
	if kind != "boss" and kind != "dummy" and not game.tutorial:
		# dificuldade da fase
		var lv := clampi(game.state.phase, 1, 4) - 1
		hp = int(hp * float(DataS.FOE_HP[lv]))
		dmg_k = DataS.FOE_DAMAGE[lv]
		damage = int(round(damage * dmg_k))
		contact_damage = int(round(contact_damage * dmg_k))
		waves_left = DataS.PORTAL_WAVES[lv]
	max_hp = hp
	if flying:
		collision_mask = 25     # 16 = passarelas; voadores agora batem nas paredes e no chão (antes atravessavam o cenário)
		home = pos

	if kind != "portal":
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(half.x * 2.0, half.y * 2.0, 0.5)
		shape.shape = box
		shape.position.y = half.y
		add_child(shape)

	pivot = Node3D.new()
	add_child(pivot)
	sprite = Art.sprite(frames[0], sprite_scale if sprite_scale > 0.0 else scale_f, kind == "portal")
	sprite.modulate = tint
	if kind == "portal":
		sprite.position.z = -1.0
	pivot.add_child(sprite)

	var glow := OmniLight3D.new()
	glow.omni_range = 2.8
	glow.position = Vector3(0, half.y + 0.2, 0.8)
	match kind:
		"flyer":
			glow.light_color = Color("#9b7bff")
			glow.light_energy = 0.9
		"caster":
			glow.light_color = Color("#ff7a3d")
			glow.light_energy = 0.9
		"boss":
			glow.light_color = Color("#7956c7")
			glow.light_energy = 1.6
			glow.omni_range = 5.0
			glow.position = Vector3(0, 1.8, 1.4)
		"portal":
			glow.light_color = Color("#6fd8ff")
			glow.light_energy = 2.6
			glow.omni_range = 6.5
			glow.shadow_enabled = true
			glow.position = Vector3(0, 1.6, -0.3)
			var swirl := Fx.embers(Color("#9b7bff"), 24, Vector3(0.7, 1.2, 0.1), 1.2, 0.6, 2.5)
			swirl.position = Vector3(0, 1.6, -0.7)
			add_child(swirl)
		_:
			glow.light_energy = 0.0
	if glow.light_energy > 0.0:
		add_child(glow)
	else:
		glow.free()
	_build_bar()


## Vida, dano e arte própria dos chefes (boss.gd) e do tentáculo do fosso (tentacle.gd).
func _setup_boss() -> void:
	pass


## Chefe furioso: abaixo de metade da vida (ou sempre, na segunda forma).
func enraged() -> bool:
	return hp * 2 < max_hp


## Dica quando os golpes batem na couraça.
func tip() -> String:
	return DataS.BOSSES[game.phase_info["boss"]]["tip"]


## Orbe devolvido acertou o chefe: a couraça abre.
func orb_returned() -> void:
	dazed_t = maxf(dazed_t, 1.6)
	stun = maxf(stun, 1.2)
	_stunned_fx("ATORDOADO!")


func display_name() -> String:
	return NAMES.get(kind, "Vilão")


func center() -> Vector2:
	return Vector2(global_position.x, global_position.y + half.y)


## Barra do vilão: moldura gerada com o ChatGPT (healthbar_enemy, 116×23 px; trilho em x 6..110, y 5..17).
func _build_bar() -> void:
	const BPX := 0.0095
	bar_root = Node3D.new()
	bar_root.position = Vector3(0, half.y * 2.0 + 0.35, 0.4)
	bar_root.visible = false
	add_child(bar_root)
	var frame := Sprite3D.new()
	frame.texture = Art.tex("healthbar_enemy")
	frame.pixel_size = BPX
	frame.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	frame.shaded = false
	frame.no_depth_test = true
	frame.render_priority = 1
	bar_root.add_child(frame)
	var mf := StandardMaterial3D.new()
	mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mf.albedo_color = Color("#6fd8ff") if kind == "portal" else Color("#ff4d6d")
	mf.no_depth_test = true
	mf.render_priority = 2
	bar_fg = MeshInstance3D.new()
	var qf := QuadMesh.new()
	qf.size = Vector2(104 * BPX, 12 * BPX)
	bar_fg.mesh = qf
	bar_fg.material_override = mf
	bar_fg.position = Vector3(0.0, 0.0, 0.01)
	bar_root.add_child(bar_fg)


func _update_bar() -> void:
	var ratio := clampf(float(hp) / float(max_hp), 0.001, 1.0)
	bar_fg.scale.x = ratio
	bar_fg.position.x = -0.494 * (1.0 - ratio)


func _physics_process(delta: float) -> void:
	if corpse:
		_update_corpse(delta)
		return
	if dead or game == null or game.player == null:
		return
	t += delta
	attack_cd -= delta
	stun -= delta
	retreat_t -= delta
	dazed_t -= delta
	pinned_t -= delta
	flash = maxf(0.0, flash - delta * 6.0)
	if burn_t > 0.0:
		burn_t -= delta
		burn_tick -= delta
		if burn_tick <= 0.0:
			burn_tick = 0.5
			Fx.burst(game.level_root, Vector3(global_position.x, global_position.y + half.y, 0.3), Color("#ff9a3c"), 8, 2.0, 0.4)
			take_hit(3, 0.0, false, false, true)
			if dead:
				return
	var p: Vector3 = game.player.global_position
	var dx := p.x - global_position.x
	var dy := p.y - global_position.y
	match kind:
		"portal":
			_portal(delta, dx, dy)
		"flyer":
			_fly(delta, dx, dy)
		"caster":
			_cast(delta, dx, dy)
		"dummy":
			velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
			velocity.y = maxf(velocity.y - 40.0 * delta, -24.0)
			move_and_slide()
		_:
			_walk(delta, dx, dy)
	position.z = 0.0
	if contact_damage > 0:
		_contact()
	_animate()
	if global_position.y < -6.0:
		_die(0.0, false)


# ---------------------------------------------------------------- Portal

func _portal(delta: float, dx: float, dy: float) -> void:
	spawned = spawned.filter(func(e): return is_instance_valid(e) and not e.dead)
	if waves_left <= 0 or absf(dx) > 13.0 or absf(dy) > 6.0:
		return
	if not aggro:
		return
	if state == "patrol":
		state = "open"
		game.on_portal_opened(self)
	wave_t -= delta
	if wave_t <= 0.0 and spawned.size() < 3:
		waves_left -= 1
		wave_t = 4.5
		var pool := ["brute", "wolf", "flyer", "caster"]
		var count := 1 if randf() < 0.5 else 2
		for i in count:
			var k: String = pool[randi() % pool.size()]
			var off := Vector3((i - 0.5 * (count - 1)) * 1.2, 0.0, 0.0)
			var spawn_pos := global_position + off + (Vector3(0, 1.6, 0) if k == "flyer" or k == "caster" else Vector3.ZERO)
			spawned.append(game.spawn_from_portal(k, spawn_pos))
		flash = 1.0


# ---------------------------------------------------------------- Andarilhos (Draugr, Lobo, Guardião)

func _walk(delta: float, dx: float, dy: float) -> void:
	var spd := 1.3 if kind == "boss" else (2.1 if kind == "wolf" else 1.0)
	if stun > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 25.0 * delta)
	else:
		match state:
			"patrol":
				if kind == "boss" and not aggro:
					velocity.x = 0.0
				elif kind == "boss":
					state = "chase"        # acordado, o Guardião sempre persegue o herói
				else:
					velocity.x = facing * 1.5 * spd
					if is_on_wall() or (is_on_floor() and not _floor_ahead()):
						facing = -facing
					if absf(dx) < 8.0 and absf(dy) < 3.0:
						state = "chase"
			"chase":
				if absf(dx) > 0.2:
					facing = 1 if dx > 0.0 else -1
				# herói mais baixo: desce da plataforma em vez de travar na borda (o Guardião ficava preso nas lajes)
				var drop_ok := dy < -1.0 and (absf(dx) < 10.0 or kind == "boss")
				velocity.x = facing * 2.9 * spd if (_floor_ahead() or drop_ok) else 0.0
				if kind == "boss":
					_unstick(delta, dx, dy)
				var reach := (half.x + 0.9) * (1.0 if kind != "boss" else 0.8)
				var furious := kind == "boss" and enraged()
				if absf(dx) < reach and absf(dy) < 2.0 * scale_f and attack_cd <= 0.0:
					attacks += 1
					if kind == "boss" and attacks % (2 if furious else 3) == 0:
						state = "slam"
						state_t = 0.0
						velocity.y = 13.0
						velocity.x = facing * 3.0
					else:
						state = "windup"
						state_t = (0.42 if furious else 0.6) if kind == "boss" else (0.3 if kind == "wolf" else 0.5)
						velocity.x = 0.0
				elif attack_cd <= 0.0 and kind == "boss" and dy > 1.5 and absf(dx) < 9.0 and randf() < 0.03:
					_ranged()          # herói em cima de uma laje: o Guardião atira orbes para cima
				elif attack_cd <= 0.0 and absf(dx) > 3.5 and absf(dx) < 9.0 and absf(dy) < 2.0 and kind != "wolf" and _sees_player() and randf() < 0.02:
					_ranged()
				elif (absf(dx) > 12.0 or absf(dy) > 4.5) and kind != "boss":
					state = "patrol"
			"windup":
				velocity.x = 0.0
				state_t -= delta
				if state_t <= 0.0:
					state = "strike"
					state_t = 0.3
					_strike()
			"strike":
				state_t -= delta
				velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
				if state_t <= 0.0:
					state = "chase"
					attack_cd = 0.7 if kind == "boss" else 1.1
					if kind == "wolf":
						retreat_t = 0.6
			"slam":
				state_t += delta
				if state_t > 0.15 and is_on_floor():
					_shockwave()
					# a espada fica cravada no chão: janela para atacar
					state = "pinned"
					pinned_t = 1.6
					velocity.x = 0.0
					_stunned_fx("PRESO!")
			"pinned":
				velocity.x = 0.0
				if pinned_t <= 0.0:
					state = "chase"
					attack_cd = 0.4
		if kind == "wolf" and retreat_t > 0.0 and state == "chase":
			velocity.x = -facing * 4.0
	velocity.y = maxf(velocity.y - 40.0 * delta, -24.0)
	move_and_slide()


## Ataque à distância: o Draugr arremessa um machado de gelo; o Guardião solta um leque de orbes de sombra.
func _ranged() -> void:
	attacks += 1
	attack_cd = 2.2 if kind == "boss" else 3.0
	flash = 0.8
	var from := global_position + Vector3(facing * (half.x + 0.2), half.y * 1.1, 0.2)
	if kind == "boss":
		for a in [-0.25, 0.0, 0.25]:
			game.spawn_enemy_shot(from, Vector3(facing * cos(a), sin(a) + 0.05, 0.0).normalized(), 14, Color("#9b6bff"), 7.0, self)
	else:
		game.spawn_enemy_shot(from, Vector3(facing, 0.08, 0.0).normalized(), int(12 * dmg_k), Color("#bfe8ff"), 9.0, self)


func _floor_ahead() -> bool:
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(facing * (half.x + 0.25), 0.3, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -1.2, 0), 1 | 16)
	return not space.intersect_ray(q).is_empty()


func _strike() -> void:
	velocity.x = facing * (7.0 if kind == "boss" else (9.0 if kind == "wolf" else 5.5))
	var reach := (half.x + 1.0) * (1.4 if kind == "boss" else 1.0)
	var cx := global_position.x + facing * reach * 0.55
	var cy := global_position.y + half.y
	game.spawn_slash(Vector3(global_position.x + facing * 0.3 * scale_f, cy, 0.35), facing, 0, Color("#ff4d6d"), scale_f)
	var pl = game.player
	var pc: Vector2 = pl.center()
	if absf(pc.x - cx) < reach * 0.55 + pl.half.x and absf(pc.y - cy) < half.y + pl.half.y + 0.2:
		pl.take_damage(damage, global_position.x, self, true, 1.0 if kind == "boss" else 0.25)   # o Guardião atordoa


func _shockwave() -> void:
	game.shake = maxf(game.shake, 0.9)
	Fx.burst(game.level_root, global_position + Vector3(0, 0.2, 0.2), Color("#b89cff"), 60, 8.0, 0.6)
	Fx.flash_light(game.level_root, global_position + Vector3(0, 0.5, 0.8), Color("#9b7bff"), 6.0, 7.0, 0.35)
	game.spawn_slash(global_position + Vector3(0, 0.1, 0.3), 1, 2, Color("#b89cff"), 2.6)
	var pl = game.player
	var ppos: Vector3 = pl.global_position
	if pl.is_on_floor() and absf(ppos.x - global_position.x) < 4.2 and absf(ppos.y - global_position.y) < 1.0:
		pl.take_damage(18, global_position.x, self, false, 1.3)   # onda no chão: não dá para aparar, pule! (atordoa)


# ---------------------------------------------------------------- Voadores

func _fly(delta: float, dx: float, dy: float) -> void:
	var dist := Vector2(dx, dy).length()
	var pp: Vector3 = game.player.global_position
	var target: Vector3
	var speed := 2.8
	if retreat_t > 0.0:
		target = global_position + Vector3(-signf(dx) * 3.0, 1.8, 0.0)
		speed = 3.6
	elif state == "dive":
		state_t -= delta
		target = pp + Vector3(0, 0.6, 0)
		speed = 4.6
		if state_t <= 0.0:
			state = "patrol"
			attack_cd = 1.6
	elif dist < 11.0:
		# paira a uma distância segura, acima e de lado, e atira orbes de sombra
		var side := -1.0 if dx > 0.0 else 1.0
		target = pp + Vector3(side * 3.8, 2.6 + sin(t * 1.7) * 0.4, 0.0)
		if state == "windup":
			speed = 0.6
			state_t -= delta
			if state_t <= 0.0:
				state = "patrol"
				attack_cd = 2.6
				var from := global_position + Vector3(facing * 0.4, half.y, 0.2)
				game.spawn_enemy_shot(from, (pp + Vector3(0, 1.0, 0) - from).normalized(), damage, Color("#9b6bff"), 6.0, self)
		elif attack_cd <= 0.0 and stun <= 0.0 and _sees_player():
			if randf() < 0.3:
				state = "dive"
				state_t = 1.1
			else:
				state = "windup"
				state_t = 0.5
				flash = 0.6
	else:
		target = home + Vector3(sin(t * 0.8) * 2.0, sin(t * 1.3) * 0.6, 0.0)
	_steer(target, speed, delta)
	if absf(dx) > 0.2:
		facing = 1 if dx > 0.0 else -1


## Linha de visão até o herói (as paredes bloqueiam os tiros).
func _sees_player() -> bool:
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0, half.y, 0)
	var to: Vector3 = game.player.global_position + Vector3(0, 0.7, 0)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	return space.intersect_ray(q).is_empty()


func _cast(delta: float, dx: float, dy: float) -> void:
	# Fica perto de onde nasceu, flutuando, e atira quando Zeus está à vista.
	_steer(home + Vector3(sin(t * 0.7) * 1.2, sin(t * 1.6) * 0.4, 0.0), 1.6, delta)
	if absf(dx) > 0.2:
		facing = 1 if dx > 0.0 else -1
	if stun > 0.0:
		return
	if state == "windup":
		state_t -= delta
		if state_t <= 0.0:
			state = "patrol"
			attack_cd = 2.4
			var from := Vector3(global_position.x + facing * 0.6, global_position.y + half.y + 0.2, 0.2)
			var pp: Vector3 = game.player.global_position + Vector3(0, 1.05, 0)   # mira no peito: abaixar desvia
			game.spawn_enemy_shot(from, (pp - from).normalized(), damage, Color("#ff6a2a"), 7.5, self)
	elif attack_cd <= 0.0 and absf(dx) < 10.0 and absf(dy) < 5.0:
		state = "windup"
		state_t = 0.55


func _steer(target: Vector3, speed: float, delta: float) -> void:
	var dir := target - global_position
	dir.z = 0.0
	var desired := Vector3.ZERO
	if dir.length() > 0.1 and stun <= 0.0:
		desired = dir.normalized() * minf(speed, dir.length() * 2.0)
	velocity = velocity.lerp(desired, clampf(3.0 * delta, 0.0, 1.0))
	move_and_slide()
	if is_on_wall() and stun <= 0.0:
		velocity.y += 6.0 * delta * 10.0   # contorna a parede subindo
	if is_on_floor() and velocity.y < 0.5:
		velocity.y = 1.5


# ---------------------------------------------------------------- Dano

func _contact() -> void:
	var pl = game.player
	if pl.dead or stun > 0.0 or pinned_t > 0.0:
		return       # tonto ou preso no chão não machuca quem encosta: é a janela de ataque
	var pc: Vector2 = pl.center()
	var c := center()
	if absf(pc.x - c.x) < half.x * 0.8 + pl.half.x and absf(pc.y - c.y) < half.y * 0.8 + pl.half.y:
		if pl.iframes <= 0.0:
			pl.take_damage(contact_damage, global_position.x, self)
			if kind == "flyer" or kind == "wolf":
				retreat_t = 1.0


func take_hit(dmg: int, dir: float, heavy: bool, crit: bool, soft := false) -> void:
	if dead:
		return
	if dazed_t > 0.0 and not soft:
		dmg = int(dmg * 1.5)
		crit = true
	if kind == "boss" and dazed_t <= 0.0 and pinned_t <= 0.0:
		_blocked(dmg)
		return
	if not soft:
		game.register_hit()
	hp -= dmg
	flash = 1.0
	var c := center()
	var num_color := Color("#ff8fb1") if crit else Color(1, 1, 1)
	Fx.damage_number(game.level_root, Vector3(c.x, c.y + half.y + 0.2, 0.6), str(dmg), num_color, crit or heavy)
	Som.play("crit" if crit else ("hit_heavy" if heavy else "hit"), -1.0 if heavy else -3.0)
	Fx.burst(game.level_root, Vector3(c.x, c.y, 0.3), num_color if crit else Color("#ffd36b"), 22 if heavy else 12, 5.0, 0.35)
	if soft:
		_update_bar()
		if kind != "boss":
			bar_root.visible = true
		if hp <= 0:
			_die(dir, true)
		return
	if kind != "boss" and kind != "portal" or (kind == "boss" and heavy):
		stun = 0.35 if heavy else 0.2
		velocity.x = dir * (6.0 if heavy else 3.0) / (2.5 if kind == "boss" else 1.0)
		if heavy and kind != "boss" and not flying:
			velocity.y = 4.0
		if kind != "boss" and state == "windup":
			state = "chase" if not flying else "patrol"
			attack_cd = 0.5
	if kind != "boss":
		bar_root.visible = true
	_update_bar()
	if hp <= 0:
		_die(dir, true)


## Nome da arte do vilão (draugr, sorceress, frostwolf, obsessor).
func _art_base() -> String:
	match kind:
		"flyer":
			return "obsessor"
		"caster":
			return "sorceress"
		"wolf":
			return "frostwolf"
	return "draugr"


## Queda: quadros 1-3 no ar (recuo, caindo, batendo), quadro 4 deitado; depois fica parado escurecido no cenário.
func _update_corpse(delta: float) -> void:
	fall_t += delta
	velocity.y -= 26.0 * delta
	var grounded := is_on_floor()
	if grounded:
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	move_and_slide()
	position.z = 0.0
	var idx := mini(2, int(fall_t / 0.11))
	if grounded and fall_t > 0.22:
		idx = 3 if fall_t > 0.36 else 2
	if idx == 2 and grounded and sprite.texture != death_frames[2]:
		Fx.dust(game.level_root, global_position + Vector3(0, 0.05, 0.3), 12, 3.0, Color("#bfb3a0"), 0.2)
	sprite.texture = death_frames[idx]
	var base_tint: Color = tint if tint != Color() else Color.WHITE
	sprite.modulate = sprite.modulate.lerp(base_tint * Color(0.72, 0.7, 0.8, 1.0), minf(1.0, delta * 3.0))
	if idx == 3 and grounded and absf(velocity.x) < 0.05 and fall_t > 0.8:
		set_physics_process(false)          # parado: vira parte do cenário
		game.register_corpse(self)


func _die(_dir: float, reward: bool) -> void:
	if dead:
		return
	dead = true
	collision_layer = 0
	collision_mask = 0
	bar_root.visible = false
	Som.play("portal_close" if kind == "portal" else "enemy_die", 0.0 if kind == "portal" or kind == "boss" else -4.0, 0.1, 0.7 if kind == "boss" else 1.0)
	game.on_enemy_killed(self, reward)
	var c := center()
	var big := kind == "boss" or kind == "portal"
	Fx.burst(game.level_root, Vector3(c.x, c.y, 0.2), Color("#b89cff"), 90 if big else 40, 7.0 if big else 6.0, 0.8)
	Fx.flash_light(game.level_root, Vector3(c.x, c.y, 0.8), Color("#9b7bff"), 6.0 if big else 4.0, 6.0, 0.35)
	death_frames = Art.frames_opt(_art_base() + "_death") if kind != "portal" else []
	if not death_frames.is_empty():
		# cai para trás (para longe do golpe) e fica deitado no chão
		corpse = true
		collision_mask = 1 if kind == "boss" else 25   # continua batendo no chão, mas o herói passa por cima
		var away := signf(_dir) if absf(_dir) > 0.01 else float(-facing)
		facing = -int(away) if away != 0.0 else facing      # de frente para quem o derrubou
		velocity = Vector3(away * (2.5 if kind == "boss" else 4.0), 4.0 if not flying else 1.0, 0.0)
		sprite.texture = death_frames[0]
		sprite.flip_h = facing > 0
		sprite.modulate = Color(1.6, 1.6, 1.6, 1.0) * (tint if tint != Color() else Color.WHITE)
		return
	var tw := create_tween()
	tw.set_parallel(true)
	if kind == "portal":
		tw.tween_property(pivot, "scale", Vector3(0.05, 1.2, 1.0), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	else:
		tw.tween_property(pivot, "scale", Vector3(1.5, 0.05, 1.0), 0.35)
	tw.tween_property(sprite, "modulate", Color(0.6, 0.3, 1.0, 0.0), 0.4)
	tw.chain().tween_callback(queue_free)


func _animate() -> void:
	if kind != "portal":
		sprite.flip_h = facing > 0   # a arte dos vilões olha para a esquerda
	var moving := absf(velocity.x) > 0.3 or flying or kind == "portal"
	var speed := fps * (1.6 if state == "windup" else 1.0)
	sprite.texture = frames[int(t * speed) % frames.size()] if moving else frames[int(t * 2.0) % 2]
	var m := tint
	if state == "windup":
		var k := 0.5 + 0.5 * sin(t * 40.0)
		m = tint.lerp(Color(2.2, 0.45, 0.45), k)
		pivot.position.x = sin(t * 60.0) * 0.04
		pivot.scale = Vector3(1.08, 0.94, 1.0)
	else:
		pivot.position.x = 0.0
		pivot.scale = Vector3.ONE
	if burn_t > 0.0:
		m = m.lerp(Color(2.0, 0.9, 0.4), 0.45)
	if kind == "boss" and state == "windup":
		# aviso do golpe: brilho vermelho crescente — é a hora de aparar (F)
		m = m.lerp(Color(2.4, 0.5, 0.5), clampf(1.0 - state_t / 0.6, 0.0, 1.0) * 0.7)
	if dazed_t > 0.0 or pinned_t > 0.0:
		m = m.lerp(Color(1.6, 1.5, 0.5), 0.35 + 0.25 * sin(t * 20.0))
		pivot.rotation.z = sin(t * 18.0) * 0.12
	elif kind != "portal":
		pivot.rotation.z = 0.0
	if flash > 0.0:
		m = m.lerp(Color(3.0, 3.0, 3.0), flash)
	sprite.modulate = m



## Couraça de sombra do Guardião: o golpe mal arranha (20% do dano, faísca roxa, número cinza).
func _blocked(dmg: int) -> void:
	var d := maxi(1, int(round(dmg * BOSS_GUARD)))
	hp -= d
	var c := center()
	Fx.damage_number(game.level_root, Vector3(c.x, c.y + half.y + 0.2, 0.6), str(d), Color("#9a90b8"), false)
	Fx.burst(game.level_root, Vector3(c.x - facing * 0.2, c.y, 0.3), Color("#b89cff"), 8, 4.0, 0.25)
	Som.play("parry", -12.0, 0.1, 0.7)
	blocked_hits += 1
	if blocked_hits == 3 or blocked_hits % 12 == 0:
		game.hud.toast(tip())
	_update_bar()
	if hp <= 0:
		_die(0.0, true)


## Guardião: janela de ataque (atordoado ou preso no chão).
func vulnerable() -> bool:  # (usado pelos testes)
	return kind != "boss" or dazed_t > 0.0 or pinned_t > 0.0


## Aparado pelo herói: perde o golpe, fica tonto e recebe +50% de dano por um tempo.
func parried(duration: float) -> void:
	if dead or kind == "portal" or kind == "dummy":
		return
	var d := 2.4 if kind == "boss" else duration
	if kind == "boss":
		_stunned_fx("ATORDOADO!")
	stun = d
	dazed_t = d + 0.4
	state = "patrol" if flying or kind == "caster" else "chase"
	attack_cd = maxf(attack_cd, d + 0.3)
	retreat_t = 0.0
	velocity.x = signf(global_position.x - game.player.global_position.x) * (2.0 if kind == "boss" else 5.0)
	flash = 1.0


func ignite(duration: float) -> void:
	if kind == "portal":
		return
	if burn_t <= 0.0:
		burn_tick = 0.5
	burn_t = maxf(burn_t, duration)



## Segurança extra para o Guardião: se ficar parado sem alcançar o herói por muito tempo, pula na direção dele.
var stuck_t := 0.0
func _unstick(delta: float, dx: float, dy: float) -> void:
	var blocked := absf(velocity.x) < 0.1 and absf(dx) > 2.5
	stuck_t = stuck_t + delta if blocked or (dy < -1.0 and is_on_floor()) else 0.0
	if stuck_t > 1.6 and is_on_floor():
		stuck_t = 0.0
		facing = 1 if dx > 0.0 else -1
		velocity.y = 9.0
		velocity.x = facing * 5.0
		global_position.x += facing * 0.3


## Guardião atordoado ou preso: aviso grande e estrelas girando sobre a cabeça.
func _stunned_fx(text: String) -> void:
	if "--bosslog" in OS.get_cmdline_user_args():
		print("GUARDIAO %s hp=%d/%d bloqueados=%d frame=%d" % [text, hp, max_hp, blocked_hits, Engine.get_physics_frames()])
	var c := center()
	Fx.damage_number(game.level_root, Vector3(c.x, c.y + half.y + 0.8, 0.7), text, Color("#ffe36b"), true)
	Fx.flash_light(game.level_root, Vector3(c.x, c.y + half.y, 1.0), Color("#ffe36b"), 4.0, 5.0, 0.3)
	Som.play("special_ready", -4.0, 0.0, 0.8)
