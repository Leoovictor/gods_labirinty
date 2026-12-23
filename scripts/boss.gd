extends "res://scripts/enemy.gd"
## CHEFES: um por fase, cada um com seu padrão (dados em Data.BOSSES, arte em art_src/bosses). Todos têm a COURAÇA DE
## SOMBRA (enemy.gd): fora das janelas os golpes só tiram 20%. Abaixo de metade da vida ficam furiosos.
## Quando caem, voltam numa SEGUNDA FORMA (scripts/boss_reborn.gd).
##   jarl   Jarl Draugr        aparar a espada · pular a onda do salto (fica preso) · devolver o orbe
##   volva  Völva do Gelo      flutua e atira orbes: devolver um derruba · depois da chuva de gelo ela desce, exausta
##   hati   Hati, lobo da lua  aparar a mordida · desviar da investida: ele bate na parede e fica tonto (furioso: 2 investidas)
##   thrym  Thrym, o gigante   aparar o martelo (furioso: 2 golpes seguidos) · pular as ondas da pancada (martelo preso) · raios

const Data = preload("res://scripts/data.gd")

var bid := "jarl"
var info: Dictionary = {}
var art := {}                  # pose → 4 quadros
var arena := Vector2.ZERO      # limites x da arena
var floor_y := 0.0
var step_i := 0                # posição no ciclo de golpes
var raged := false
var combo_left := 0
var charges_left := 0
var charge_hit := false
var columns: Array = []        # perigos que caem do céu: {"x", "t", "node", "mat", "dmg"}
var roar_t := 0.0              # rugido da cena de chegada (arena.gd)
var waves: Array = []          # ondas no chão: {"node", "dir", "life"}


func _setup_boss() -> void:
	info = Data.BOSSES[bid]
	hp = info["hp"]
	damage = info["damage"]
	contact_damage = info["contact"]
	scale_f = 2.0
	sprite_scale = 1.0
	half = info["half"]
	aggro = false
	for pose in ["walk", "attack", "special", "down"]:
		art[pose] = Art.frames("boss_%s_%s" % [bid, pose])
	frames = art["walk"]
	fps = info["fps"]


func setup(g, k: String, pos: Vector3) -> void:
	super.setup(g, k, pos)
	floor_y = pos.y
	arena = Vector2(g.final_col + 1.2 + half.x, g.W - 1.2 - half.x)


func display_name() -> String:
	return info["name"]


func _art_base() -> String:
	return "boss_" + bid


func _physics_process(delta: float) -> void:
	roar_t -= delta
	_update_hazards(delta)
	if aggro and not raged and not dead and enraged() and max_hp > 0:
		raged = true
		_rage()
	super._physics_process(delta)


## Metade da vida: ruge e muda o ritmo.
func _rage() -> void:
	Som.play("boss_roar")
	game.shake = maxf(game.shake, 0.9)
	game.hud.toast("%s ficou furioso!" % info["name"])
	Fx.burst(game.level_root, global_position + Vector3(0, half.y, 0.4), Color(info["color"]), 60, 8.0, 0.7)
	Fx.flash_light(game.level_root, global_position + Vector3(0, half.y, 1.0), Color(info["color"]), 7.0, 8.0, 0.5)
	if bid == "hati":
		# a matilha responde ao uivo
		for side in [-1.0, 1.0]:
			var x := clampf(global_position.x + side * 5.0, arena.x, arena.y)
			game.spawn_from_portal("wolf", Vector3(x, floor_y + 0.2, 0.0))


func _walk(delta: float, dx: float, dy: float) -> void:
	match bid:
		"volva":
			_ai_volva(delta, dx)
		"hati":
			_ai_hati(delta, dx, dy)
		"thrym":
			_ai_thrym(delta, dx, dy)
		_:
			super._walk(delta, dx, dy)


## Gravidade e colisão dos chefes de chão.
func _ground_move(delta: float) -> void:
	velocity.y = maxf(velocity.y - 40.0 * delta, -24.0)
	move_and_slide()


func _face(dx: float) -> void:
	if absf(dx) > 0.2:
		facing = 1 if dx > 0.0 else -1


## Abre a janela de ataque: fica tonto/preso no chão por `time` segundos.
func _open(text: String, time: float) -> void:
	pinned_t = time
	state = "pinned"
	state_t = 0.0
	combo_left = 0
	charges_left = 0
	_stunned_fx(text)


# ---------------------------------------------------------------- Fase 2 · Völva do Gelo

func _ai_volva(delta: float, dx: float) -> void:
	if not aggro:
		return
	state_t -= delta
	var pp: Vector3 = game.player.global_position
	if pinned_t > 0.0 or dazed_t > 0.0:
		# derrubada ou exausta: cai no chão, ao alcance da espada
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		_ground_move(delta)
		return
	if state == "pinned":
		state = "chase"
		attack_cd = 0.6
	_face(dx)
	var side := -1.0 if dx > 0.0 else 1.0
	var want := pp.x + side * 6.5
	if want < arena.x or want > arena.y:
		want = pp.x - side * 6.5            # sem espaço na parede: passa por cima do herói
	want = clampf(want, arena.x, arena.y)
	var goal := Vector3(want, floor_y + 1.5 + sin(t * 1.8) * 0.35, 0.0)
	match state:
		"windup":
			goal.x = global_position.x
			if state_t <= 0.0:
				state = "strike"
				state_t = 0.35
				_orb_fan(5 if raged else 3, 8.0 if raged else 7.0)
		"rain":
			goal.x = global_position.x
			goal.y += 0.8
			if state_t <= 0.0:
				_open("EXAUSTA!", 1.9 if raged else 2.3)
		"strike":
			if state_t <= 0.0:
				state = "chase"
				attack_cd = 0.9 if raged else 1.4
		_:
			if attack_cd <= 0.0:
				step_i += 1
				if step_i % 3 == 0:
					state = "rain"
					state_t = 2.0
					_drop_columns(7 if raged else 5, 2.2, 0.9 if raged else 1.1)
					Som.play("special_ready", -4.0, 0.0, 0.6)
				else:
					state = "windup"
					state_t = 0.55 if raged else 0.75
	var to := goal - global_position
	velocity = velocity.lerp(Vector3(clampf(to.x * 2.0, -5.0, 5.0), clampf(to.y * 3.0, -4.0, 4.0), 0.0), clampf(4.0 * delta, 0.0, 1.0))
	move_and_slide()


func _orb_fan(n: int, speed: float) -> void:
	flash = 0.6
	var from := global_position + Vector3(facing * (half.x + 0.6), half.y * 1.1, 0.2)
	var aim: Vector3 = (game.player.global_position + Vector3(0, 0.9, 0.2) - from).normalized()
	for i in n:
		game.spawn_enemy_shot(from, aim.rotated(Vector3.BACK, (i - (n - 1) * 0.5) * 0.24), damage, Color(info["color"]), speed, self)


# ---------------------------------------------------------------- Fase 3 · Hati

func _ai_hati(delta: float, dx: float, dy: float) -> void:
	state_t -= delta
	if not aggro or stun > 0.0 or pinned_t > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 25.0 * delta)
		_ground_move(delta)
		return
	match state:
		"windup":
			velocity.x = 0.0
			if state_t <= 0.0:
				state = "strike"
				state_t = 0.3
				_strike()
		"strike":
			velocity.x = move_toward(velocity.x, 0.0, 25.0 * delta)
			if state_t <= 0.0:
				state = "chase"
				attack_cd = 0.5 if raged else 0.8
		"scrape":
			velocity.x = -facing * 0.6
			if state_t <= 0.0:
				state = "charge"
				charge_hit = false
				state_t = 3.0
				Som.play("boss_roar", -8.0, 0.0, 1.5)
		"charge":
			velocity.x = facing * (17.0 if raged else 14.0)
			if Engine.get_physics_frames() % 4 == 0:
				Fx.dust(game.level_root, global_position + Vector3(-facing * half.x, 0.1, 0.3), 5, 2.5, Color("#cfe0ff"), 0.3)
			var x := global_position.x
			if (facing > 0 and x >= arena.y - 0.1) or (facing < 0 and x <= arena.x + 0.1) or is_on_wall() or state_t <= 0.0:
				velocity.x = 0.0
				charges_left -= 1
				game.shake = maxf(game.shake, 0.8)
				Som.play("hit_heavy")
				Fx.burst(game.level_root, Vector3(x + facing * half.x, floor_y + 1.0, 0.3), Color(info["color"]), 40, 6.0, 0.5)
				if charge_hit:
					state = "chase"           # acertou o herói: não se machuca na parede
					charges_left = 0
					attack_cd = 1.0
				elif charges_left > 0:
					facing = -facing
					state = "scrape"
					state_t = 0.4
				else:
					_open("TONTO!", 2.0)
		_:
			if state != "chase":
				state = "chase"
			_face(dx)
			velocity.x = facing * 5.5
			if absf(dx) < half.x + 0.9:
				velocity.x = 0.0
			if attack_cd <= 0.0:
				if step_i % 2 == 1 and absf(dx) > 0.5:
					step_i += 1
					state = "scrape"
					state_t = 0.6 if raged else 0.85
					charges_left = 2 if raged else 1
				elif absf(dx) < half.x + 1.2 and absf(dy) < 2.5:
					step_i += 1
					state = "windup"
					state_t = 0.38 if raged else 0.5
	_ground_move(delta)


func _contact() -> void:
	if state == "charge":
		var pl = game.player
		var pc: Vector2 = pl.center()
		var c := center()
		if not pl.dead and pl.iframes <= 0.0 and absf(pc.x - c.x) < half.x * 0.9 + pl.half.x and absf(pc.y - c.y) < half.y * 0.8 + pl.half.y:
			charge_hit = true
			pl.take_damage(damage, global_position.x, self, true, 0.8)
		return
	super._contact()


# ---------------------------------------------------------------- Fase 4 · Thrym

func _ai_thrym(delta: float, dx: float, dy: float) -> void:
	state_t -= delta
	if not aggro or stun > 0.0 or pinned_t > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 25.0 * delta)
		_ground_move(delta)
		return
	match state:
		"windup":
			velocity.x = 0.0
			if state_t <= 0.0:
				state = "strike"
				state_t = 0.35
				combo_left -= 1
				_strike()
		"strike":
			velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
			if state_t <= 0.0:
				if combo_left > 0:
					_face(dx)
					state = "windup"
					state_t = 0.45
				else:
					state = "chase"
					attack_cd = 0.6 if raged else 0.9
		"smash":
			velocity.x = 0.0
			if state_t <= 0.0:
				_smash()
		"thunder":
			velocity.x = 0.0
			if state_t <= 0.0:
				state = "chase"
				attack_cd = 0.4
		_:
			if state != "chase":
				state = "chase"
			_face(dx)
			velocity.x = facing * (3.6 if raged else 2.8) if absf(dx) > half.x + 0.8 else 0.0
			if attack_cd <= 0.0:
				var k := step_i % 4
				if k == 1:
					step_i += 1
					state = "smash"
					state_t = 0.65 if raged else 0.85
				elif k == 3:
					step_i += 1
					state = "thunder"
					state_t = 1.7
					_drop_columns(8 if raged else 6, 2.0, 0.85 if raged else 1.05)
					Som.play("boss_roar", -5.0, 0.0, 1.2)
				elif absf(dx) < half.x + 1.8 and absf(dy) < 3.5:
					step_i += 1
					state = "windup"
					state_t = 0.5 if raged else 0.65
					combo_left = 2 if raged else 1
	_ground_move(delta)


## Pancada no chão: duas ondas correm pela arena e o martelo fica preso.
func _smash() -> void:
	game.quake(1.0, 0.9)
	Som.play("hit_heavy")
	var at := global_position + Vector3(facing * (half.x + 0.8), 0.1, 0.3)
	Fx.burst(game.level_root, at, Color(info["color"]), 60, 8.0, 0.6)
	Fx.flash_light(game.level_root, at + Vector3(0, 0.6, 0.6), Color(info["color"]), 7.0, 7.0, 0.35)
	Fx.dust(game.level_root, at, 24, 6.0, Color("#bfb3a0"), 0.25)
	for dir in [-1.0, 1.0]:
		_add_wave(at.x, dir)
	_open("PRESO!", 1.5 if raged else 1.9)


## Aparado: os chefes ficam atordoados; Thrym furioso só depois de aparar os DOIS golpes seguidos.
func parried(duration: float) -> void:
	if bid == "thrym" and combo_left > 0 and not dead:
		flash = 1.0
		state = "windup"
		state_t = 0.55
		Fx.damage_number(game.level_root, global_position + Vector3(0, half.y * 2.0 + 0.6, 0.7), "MAIS UM!", Color("#ffe36b"), true)
		return
	super.parried(duration)
	combo_left = 0
	charges_left = 0


## Orbe devolvido acertou o chefe.
func orb_returned() -> void:
	if bid == "volva":
		if pinned_t <= 0.0:
			_open("DERRUBADA!", 2.4)
		return
	super.orb_returned()


# ---------------------------------------------------------------- Perigos: colunas do céu e ondas no chão

## Colunas marcadas no chão (uma sempre em cima do herói); depois de `delay` cai gelo ou raio.
func _drop_columns(n: int, gap: float, delay: float) -> void:
	var px: float = game.player.global_position.x
	for i in n:
		var off := (i + 1) / 2 * (1 if i % 2 == 1 else -1)
		var x := px + off * gap
		if x >= arena.x - half.x and x <= arena.y + half.x:
			_add_column(x, delay + absi(off) * 0.09)


## power: brilho do raio (muitos lado a lado precisam de menos, para não cegar); wide: largura.
func _add_column(x: float, delay: float, power := 5.0, wide := 0.9) -> void:
	var mark := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.1, 1.0)
	mark.mesh = q
	var mat := Fx.glow_mat(Color(info["color"]), 0.8)
	mark.material_override = mat
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.position = Vector3(x, floor_y + 0.12, 0.5)
	mark.scale.y = 0.25
	game.level_root.add_child(mark)
	columns.append({"x": x, "t": delay, "node": mark, "mat": mat, "done": false, "power": power, "wide": wide})


func _add_wave(x: float, dir: float) -> void:
	var n := Node3D.new()
	n.position = Vector3(x, floor_y, 0.3)
	game.level_root.add_child(n)
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.1)
	m.mesh = q
	m.material_override = Fx.glow_mat(Color(info["color"]), 3.5, true)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position.y = 0.45
	n.add_child(m)
	n.add_child(Fx.embers(Color(info["color"]), 18, Vector3(0.3, 0.3, 0.1), 0.5, 0.8, 3.0))
	waves.append({"node": n, "dir": dir})


func _update_hazards(delta: float) -> void:
	if columns.is_empty() and waves.is_empty():
		return
	var pl = game.player
	var pp: Vector3 = pl.global_position
	for c in columns.duplicate():
		c["t"] = float(c["t"]) - delta
		var n: MeshInstance3D = c["node"]
		if not c["done"]:
			(c["mat"] as ShaderMaterial).set_shader_parameter("energy", 1.0 + 1.0 * absf(sin(t * 12.0)))
			if float(c["t"]) <= 0.0:
				c["done"] = true
				c["t"] = 0.22
				n.scale = Vector3(c["wide"], 9.0, 1.0)
				n.position.y = floor_y + 4.4
				(c["mat"] as ShaderMaterial).set_shader_parameter("energy", c["power"])
				Fx.burst(game.level_root, Vector3(c["x"], floor_y + 0.2, 0.4), Color(info["color"]), 14, 5.0, 0.4)
				Som.play("bolt", -9.0, 0.1, 0.8)
				game.shake = maxf(game.shake, 0.3)
				if not dead and absf(pp.x - float(c["x"])) < 0.5 + pl.half.x:
					pl.take_damage(damage, c["x"], self, false, 0.4)      # vem do céu: não dá para aparar
		elif float(c["t"]) <= 0.0:
			n.queue_free()
			columns.erase(c)
	for w in waves.duplicate():
		var n: Node3D = w["node"]
		n.position.x += float(w["dir"]) * 9.0 * delta
		if not dead and absf(pp.x - n.position.x) < 0.35 + pl.half.x and pp.y - floor_y < 0.7:
			pl.take_damage(int(damage * 0.8), n.position.x, self, false, 0.8)
		if n.position.x < arena.x - half.x or n.position.x > arena.y + half.x:
			n.queue_free()
			waves.erase(w)


func _die(dir: float, reward: bool) -> void:
	for h in columns + waves:
		(h["node"] as Node3D).queue_free()
	columns.clear()
	waves.clear()
	super._die(dir, reward)


# ---------------------------------------------------------------- Animação

func _frame() -> Texture2D:
	var slow := int(t * 3.0) % 2
	if roar_t > 0.0:
		return art["special"][0]
	if (dazed_t > 0.0 or pinned_t > 0.0) and not (state == "pinned" and bid in ["jarl", "thrym"]):
		return art["down"][slow]
	match state:
		"windup":
			return art["attack"][0 if state_t > 0.3 else 1]
		"strike":
			return art["attack"][2 if state_t > 0.12 else 3]
		"slam":
			return art["special"][1]
		"smash":
			return art["special"][0]
		"pinned":
			return art["special"][2 + (slow if bid == "jarl" else 0)]
		"rain":
			return art["special"][0 if state_t > 1.7 else (1 if state_t > 0.9 else 2)]
		"thunder":
			return art["special"][3] if state_t > 1.1 else art["attack"][1]
		"scrape":
			return art["special"][0]
		"charge":
			return art["special"][1 if int(t * 10.0) % 2 == 0 else 2]
	if not aggro:
		return art["walk"][slow]       # respira enquanto espera
	if absf(velocity.x) > 0.3 or bid == "volva":
		return art["walk"][int(t * fps) % 4]
	return art["walk"][0]


func _animate() -> void:
	sprite.flip_h = facing > 0
	sprite.texture = _frame()
	var m := Color(1.15, 0.92, 0.92) if raged else Color.WHITE
	pivot.position.x = 0.0
	pivot.rotation.z = 0.0
	var tell := state in ["windup", "scrape", "smash"]
	if tell:
		# aviso: brilho vermelho crescente (a hora de aparar, ou de sair da frente)
		m = m.lerp(Color(2.4, 0.5, 0.5), clampf(1.0 - state_t / 0.6, 0.0, 1.0) * 0.75)
		pivot.position.x = sin(t * 60.0) * 0.04
	if burn_t > 0.0:
		m = m.lerp(Color(2.0, 0.9, 0.4), 0.35)
	if dazed_t > 0.0 or pinned_t > 0.0:
		m = m.lerp(Color(1.6, 1.5, 0.5), 0.3 + 0.2 * sin(t * 20.0))
		pivot.rotation.z = sin(t * 14.0) * 0.04
	if flash > 0.0:
		m = m.lerp(Color(3.0, 3.0, 3.0), flash)
	sprite.modulate = m
