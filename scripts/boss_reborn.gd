extends "res://scripts/boss.gd"
## SEGUNDA FORMA: ao perder a vida, o chefe cai, a sala silencia e a sombra o levanta de novo, com arte, nome, vida e
## golpes novos (Data.BOSSES[id]["second"], arte em art_src/bosses: boss_<id>2_sheet e _extra). Só então ele morre de vez.
## Na segunda forma ele já luta furioso, as janelas são mais curtas e, além dos golpes de antes:
##   jarl   três espadadas seguidas (aparar as três) · afunda na névoa e surge atrás do herói · o salto solta duas ondas
##   volva  divide-se em três: a verdadeira tem luz no chão, as falsas estouram com um golpe · cortina de gelo com uma brecha
##   hati   três investidas que deixam gelo no chão · salto em cima do herói; se errar, fica tonto
##   thrym  pancada dupla · arremessa o martelo, que vai e volta: aparar o martelo o derruba
## Teste: --form2 deixa a primeira forma com 1 de vida.

const CloneScript = preload("res://scripts/boss_clone.gd")

const FALL := 1.5              # tempo caído, em silêncio
const RISE := 2.6              # tempo se levantando (a barra de vida enche)
const WINDOW := 0.75           # as janelas de ataque duram menos na segunda forma

static var seen := {}          # renascimentos já vistos nesta sessão (cena mais curta)

var form := 1
var reborn_t := -1.0           # -1 = lutando; senão, tempo da cena de renascer
var reborn_k := 1.0            # velocidade da cena
var beats := 0
var move_cd := 2.0             # até o próximo golpe novo
var move_i := 0
var prev_state := ""
var smash_left := 0
var leaps := 0
var target_x := 0.0
var mist: MeshInstance3D
var clones: Array = []
var halo: OmniLight3D
var halo_disc: MeshInstance3D
var hammer: Sprite3D
var hammer_dir := 0.0
var hammer_back := false
var hammer_parried := false
var hammer_hit := false
var frost: Array = []          # gelo no chão: {"x", "t", "node", "mat"}
var frost_x := 0.0
var curtains := 0


func setup(g, k: String, pos: Vector3) -> void:
	super.setup(g, k, pos)
	if "--form2" in OS.get_cmdline_user_args():
		hp = 1


## Caiu: na primeira vez, só parece que morreu.
func _die(dir: float, reward: bool) -> void:
	if form == 1 and reward and art_ready():
		_fall()
		return
	_clear_moves()
	super._die(dir, reward)


func enraged() -> bool:
	return form == 2 or super.enraged()


func tip() -> String:
	return info["tip"]


func art_ready() -> bool:
	return info.has("second") and ResourceLoader.exists("res://assets/boss_%s2_walk_01.png" % bid)


func _fall() -> void:
	form = 2
	hp = 0
	reborn_t = 0.0
	beats = 0
	reborn_k = 1.6 if seen.has(bid) else 1.0
	seen[bid] = true
	_clear_moves()
	for h in columns + waves:
		(h["node"] as Node3D).queue_free()
	columns.clear()
	waves.clear()
	state = "chase"
	stun = 0.0
	dazed_t = 0.0
	pinned_t = 0.0
	burn_t = 0.0
	combo_left = 0
	charges_left = 0
	velocity = Vector3(-facing * 2.5, 4.0, 0.0)
	death_frames = Art.frames("boss_%s_death" % bid)
	game.drop_enemy_shots()
	game.hitstop(0.16)
	Som.play("enemy_die", 0.0, 0.0, 0.6)
	Som.music("", 0.4)
	Fx.burst(game.level_root, global_position + Vector3(0, half.y, 0.3), Color(info["color"]), 70, 7.0, 0.8)
	if game.arena != null:
		game.arena.boss_fell()
	if "--bosslog" in OS.get_cmdline_user_args():
		print("FORMA 1 caiu: %s frame=%d" % [bid, Engine.get_physics_frames()])


func _physics_process(delta: float) -> void:
	if reborn_t < 0.0:
		if form == 2 and not dead:
			_update_frost(delta)
			_update_hammer(delta)
			_update_halo()
		super._physics_process(delta)
		return
	# cena: deitado e quieto → a sombra o puxa para cima → ruge com o corpo novo
	t += delta
	flash = maxf(0.0, flash - delta * 6.0)
	reborn_t += delta * reborn_k
	velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
	velocity.y = maxf(velocity.y - 30.0 * delta, -24.0)
	move_and_slide()
	position.z = 0.0
	var col := Color(info["second"]["color"])
	var at := global_position + Vector3(0, 0.3, 0.3)
	var k := reborn_t - FALL
	if beats == 0 and reborn_t > FALL * 0.55:
		beats = 1
		Som.play("special_ready", -8.0, 0.0, 0.4)
	elif beats == 1 and k > 0.0:
		beats = 2
		info = info.duplicate()
		info.merge(info["second"], true)
		for pose in ["walk", "attack", "special", "down"]:
			art[pose] = Art.frames("boss_%s2_%s" % [bid, pose])
		art["rise"] = Art.frames("boss_%s2_rise" % bid)
		art["move"] = Art.frames("boss_%s2_move" % bid)
		max_hp = info["hp"]
		damage = info["damage"]
		raged = true
		Som.play("thunder", -4.0, 0.0, 0.5)
		Som.music("boss", 0.8)
		Fx.light_shaft(game.level_root, global_position, col, 2.6 / reborn_k)
		game.shake = maxf(game.shake, 0.5)
	elif beats == 2 and k > RISE * 0.62:
		beats = 3
		Som.play("boss_roar", 2.0, 0.0, 0.8)
		game.quake(0.9, 1.0)
		game.hud.boss_card(String(info["name"]).to_upper(), info["title"], col)
		Fx.burst(game.level_root, global_position + Vector3(0, half.y, 0.4), col, 90, 9.0, 0.9)
		Fx.flash_light(game.level_root, global_position + Vector3(0, half.y, 1.2), col, 9.0, 10.0, 0.6)
		if game.arena != null:
			game.arena.boss_reborn(col)
		# o rugido empurra quem está colado
		var pl = game.player
		var dx: float = pl.global_position.x - global_position.x
		if absf(dx) < 4.5 and not pl.dead:
			pl.velocity.x = (signf(dx) if dx != 0.0 else -facing) * 14.0
	if beats >= 2:
		hp = clampi(int(max_hp * clampf(k / (RISE * 0.75), 0.0, 1.0)), 1, max_hp)
		game.shake = maxf(game.shake, 0.12)
		if Engine.get_physics_frames() % 5 == 0:
			Fx.burst(game.level_root, at + Vector3(randf_range(-1.2, 1.2), 0, 0), col, 7, 4.0, 0.6)
	_animate()
	if k >= RISE:
		reborn_t = -1.0
		aggro = true
		attack_cd = 0.5
		move_cd = 1.2
		blocked_hits = 0
		game.hud.boss_card_out()
		if bid == "volva":
			_make_halo()
		if "--bosslog" in OS.get_cmdline_user_args():
			print("FORMA 2 luta: %s hp=%d frame=%d" % [bid, max_hp, Engine.get_physics_frames()])


func untouchable() -> bool:
	return reborn_t >= 0.0 or state in ["x_sink", "x_lurk", "x_split"]


func take_hit(dmg: int, dir: float, heavy: bool, crit: bool, soft := false) -> void:
	if not untouchable():
		super.take_hit(dmg, dir, heavy, crit, soft)


func _contact() -> void:
	if not untouchable():
		super._contact()


func ignite(duration: float) -> void:
	if not untouchable():
		super.ignite(duration)


func orb_returned() -> void:
	if untouchable():
		return
	super.orb_returned()
	if form == 2:
		_shorten()
		_pop_clones()


## Aparado. Jarl e Thrym: na sequência de golpes é preciso aparar todos.
func parried(duration: float) -> void:
	if untouchable():
		return
	if form == 2 and bid == "jarl" and combo_left > 0 and not dead:
		combo_left -= 1
		flash = 1.0
		state = "windup"
		state_t = 0.45
		prev_state = "windup"
		Fx.damage_number(game.level_root, global_position + Vector3(0, half.y * 2.0 + 0.6, 0.7),
			"MAIS UM!" if combo_left == 0 else "MAIS DOIS!", Color("#ffe36b"), true)
		return
	super.parried(duration)
	if form == 2:
		_shorten()


func _open(text: String, time: float) -> void:
	super._open(text, time * (WINDOW if form == 2 else 1.0))


func _shorten() -> void:
	stun *= WINDOW
	dazed_t *= WINDOW
	pinned_t *= WINDOW
	attack_cd = minf(attack_cd, maxf(stun, pinned_t) + 0.3)


# ---------------------------------------------------------------- Golpes novos

func _walk(delta: float, dx: float, dy: float) -> void:
	if form == 1:
		super._walk(delta, dx, dy)
		return
	if stun > 0.0 or dazed_t > 0.0 or pinned_t > 0.0:
		if state.begins_with("x_"):
			_leave_move()
	elif state.begins_with("x_"):
		state_t -= delta
		_move(delta, dx)
		prev_state = state
		return
	else:
		move_cd -= delta
		if move_cd <= 0.0 and attack_cd <= 0.0 and state == "chase" and is_on_floor_or_floats():
			move_cd = 5.5
			move_i += 1
			if _start_move(dx):
				prev_state = state
				return
	super._walk(delta, dx, dy)
	_after_walk(dx)
	prev_state = state


func is_on_floor_or_floats() -> bool:
	return bid == "volva" or is_on_floor()


## Muda os golpes de antes: sequências maiores e ondas a mais.
func _after_walk(dx: float) -> void:
	match bid:
		"jarl":
			if state == "windup" and prev_state == "chase":
				combo_left = 2
			elif prev_state == "strike" and state == "chase" and combo_left > 0 and stun <= 0.0:
				combo_left -= 1
				_face(dx)
				state = "windup"
				state_t = 0.36
				velocity.x = facing * 5.0
			elif state == "pinned" and prev_state == "slam":
				pinned_t *= WINDOW
				for dir in [-1.0, 1.0]:
					_add_wave(global_position.x + dir * half.x, dir)
		"hati":
			if state == "scrape" and prev_state == "chase":
				charges_left = 3
			elif state == "charge":
				if prev_state != "charge":
					frost_x = global_position.x
				if absf(global_position.x - frost_x) > 3.2:
					frost_x = global_position.x
					_add_frost(frost_x - facing * half.x)
		"thrym":
			if state == "smash" and prev_state == "chase":
				smash_left = 1


func _smash() -> void:
	if form == 1 or smash_left <= 0:
		super._smash()
		return
	# primeira pancada da dupla: ondas, mas o martelo não prende
	smash_left -= 1
	state_t = 0.75
	game.quake(0.8, 0.6)
	Som.play("hit_heavy")
	var at := global_position + Vector3(facing * (half.x + 0.8), 0.1, 0.3)
	Fx.burst(game.level_root, at, Color(info["color"]), 50, 8.0, 0.5)
	for dir in [-1.0, 1.0]:
		_add_wave(at.x, dir)


func _start_move(dx: float) -> bool:
	_face(dx)
	velocity.x = 0.0
	match bid:
		"jarl":
			state = "x_sink"
			state_t = 0.6
			Som.play("special_ready", -5.0, 0.0, 0.5)
		"volva":
			if move_i % 2 == 1:
				state = "x_split"
				state_t = 0.7
				Som.play("special_ready", -3.0, 0.0, 1.3)
			else:
				state = "x_curtain"
				curtains = 2
				state_t = 0.35
		"hati":
			state = "x_crouch"
			state_t = 0.55
			leaps = 2
		"thrym":
			if hammer != null or absf(dx) < 2.0:
				move_cd = 1.0
				return false
			state = "x_aim"
			state_t = 0.65
			Som.play("boss_roar", -9.0, 0.0, 1.4)
	return true


func _move(delta: float, dx: float) -> void:
	var pp: Vector3 = game.player.global_position
	match state:
		# Jarl: afunda na névoa → a poça corre até as costas do herói → sobe golpeando
		"x_sink":
			velocity.x = 0.0
			if state_t <= 0.0:
				state = "x_lurk"
				state_t = 0.62
				target_x = clampf(pp.x - game.player.facing * (half.x + 0.9), arena.x, arena.y)
				global_position.x = target_x
				_show_mist(target_x)
		"x_lurk":
			velocity.x = 0.0
			if state_t <= 0.0:
				_hide_mist()
				_face(pp.x - global_position.x)
				Fx.burst(game.level_root, global_position + Vector3(0, 0.4, 0.4), Color(info["color"]), 40, 7.0, 0.5)
				Som.play("boss_roar", -8.0, 0.0, 1.4)
				state = "windup"            # dá para aparar: brilha vermelho como os outros golpes
				state_t = 0.42
				combo_left = 1
		# Völva: divide-se
		"x_split":
			velocity = Vector3.ZERO
			if state_t <= 0.0:
				_split()
				state = "chase"
				attack_cd = 1.0
		"x_curtain":
			velocity = velocity.lerp(Vector3.ZERO, 6.0 * delta)
			if state_t <= 0.0:
				if curtains > 0:
					curtains -= 1
					_curtain()
					state_t = 1.45
				else:
					_open("EXAUSTA!", 2.2)
		# Hati: agacha → salta para onde o herói está → cai com ondas
		"x_crouch":
			velocity.x = 0.0
			_face(dx)
			if state_t <= 0.0:
				state = "x_leap"
				state_t = 0.0
				charge_hit = false
				target_x = clampf(pp.x, arena.x, arena.y)
				_show_mist(target_x)
				velocity = Vector3((target_x - global_position.x) / 0.8, 16.0, 0.0)
				Som.play("boss_roar", -8.0, 0.0, 1.6)
		"x_leap":
			if state_t < -0.25 and is_on_floor():
				_hide_mist()
				velocity.x = 0.0
				game.quake(0.7, 0.5)
				Fx.dust(game.level_root, global_position + Vector3(0, 0.1, 0.3), 24, 6.0, Color("#cfe0ff"), 0.25)
				for dir in [-1.0, 1.0]:
					_add_wave(global_position.x + dir * half.x, dir)
				state = "x_land"
				state_t = 0.45
				leaps -= 1
		"x_land":
			velocity.x = 0.0
			if state_t <= 0.0:
				if leaps > 0:
					state = "x_crouch"
					state_t = 0.35
				elif charge_hit:
					state = "chase"
					attack_cd = 0.6
				else:
					_open("TONTO!", 1.9)
		# Thrym: gira → arremessa → espera de mãos vazias
		"x_aim":
			velocity.x = 0.0
			_face(dx)
			if state_t <= 0.0:
				_throw_hammer()
				state = "x_wait"
				state_t = 5.0
		"x_wait":
			velocity.x = 0.0
			if hammer == null and state_t < 4.5 or state_t <= 0.0:
				state = "chase"
				attack_cd = 0.5
	if bid != "volva":
		if state == "x_leap":
			velocity.y -= 40.0 * delta
			move_and_slide()
		else:
			_ground_move(delta)
	else:
		move_and_slide()


## Interrompido (aparado, derrubado): larga o golpe no meio.
func _leave_move() -> void:
	_hide_mist()
	state = "chase"
	leaps = 0
	curtains = 0


func _clear_moves() -> void:
	_hide_mist()
	_pop_clones()
	for f in frost:
		(f["node"] as Node3D).queue_free()
	frost.clear()
	if hammer != null:
		hammer.queue_free()
		hammer = null
	for n in [halo, halo_disc]:
		if n != null:
			n.queue_free()
	halo = null
	halo_disc = null


# ---- poça de névoa / alvo no chão

func _show_mist(x: float) -> void:
	_hide_mist()
	mist = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(half.x * 2.0 + 0.8, 0.35)
	mist.mesh = q
	mist.material_override = Fx.glow_mat(Color(info["color"]), 2.2)
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.position = Vector3(x, floor_y + 0.14, 0.5)
	mist.add_child(Fx.embers(Color(info["color"]), 36, Vector3(half.x, 0.1, 0.2), 0.7, 0.9, 2.5))
	game.level_root.add_child(mist)


func _hide_mist() -> void:
	if mist != null:
		mist.queue_free()
		mist = null


# ---- Völva: as três

func _split() -> void:
	_pop_clones()
	var px: float = game.player.global_position.x
	var spots: Array = []
	for off in [-6.5, 0.0, 6.5]:
		spots.append(clampf(clampf(px, arena.x + 6.5, arena.y - 6.5) + off, arena.x, arena.y))
	spots.shuffle()
	global_position = Vector3(spots[0], floor_y + (3.4 if absf(float(spots[0]) - px) < 2.0 else 1.6), 0.0)
	for i in 2:
		var c = CloneScript.new()
		game.add_child(c)
		c.of = self
		var x: float = spots[i + 1]
		c.setup(game, "caster", Vector3(x, floor_y + (3.4 if absf(x - px) < 2.0 else 1.6), 0.0))
		game.fold.adopt(c)
		game.enemies.append(c)
		clones.append(c)
	for c in clones + [self]:
		Fx.burst(game.level_root, c.global_position + Vector3(0, half.y, 0.3), Color(info["color"]), 30, 6.0, 0.5)
	game.hud.toast("Três Völvas, uma só verdadeira: procure a luz no chão.")


func _pop_clones() -> void:
	for c in clones:
		if is_instance_valid(c) and not c.dead:
			c.pop()
	clones.clear()


## A verdadeira ilumina o chão embaixo dela.
func _make_halo() -> void:
	halo = OmniLight3D.new()
	halo.light_color = Color(info["color"])
	halo.light_energy = 3.0
	halo.omni_range = 3.0
	game.level_root.add_child(halo)
	halo_disc = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.7, 0.16)
	halo_disc.mesh = q
	halo_disc.material_override = Fx.glow_mat(Color(info["color"]), 1.6)
	halo_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.level_root.add_child(halo_disc)


func _update_halo() -> void:
	if halo != null:
		halo.position = Vector3(global_position.x, floor_y + 0.5, 0.9)
		halo_disc.position = Vector3(global_position.x, floor_y + 0.12, 0.5)


## Gelo na arena inteira, menos numa brecha: corra para ela.
func _curtain() -> void:
	var px: float = game.player.global_position.x
	var gap: float = px + (4.0 if randf() < 0.5 else -4.0)
	if gap < arena.x + 1.0:
		gap = px + 4.0
	elif gap > arena.y - 1.0:
		gap = px - 4.0
	Som.play("special_ready", -4.0, 0.0, 0.6)
	var x := arena.x - half.x + 0.5
	while x <= arena.y + half.x:
		if absf(x - gap) > 1.7:
			_add_column(x, 1.25, 1.1, 0.42)
		x += 1.35


# ---- Hati: gelo deixado pela investida

func _add_frost(x: float) -> void:
	# tufo de cristais de gelo em 3D (três pontas tortas)
	var m := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(info["color"]).lerp(Color.WHITE, 0.25)
	mat.roughness = 0.25
	mat.emission_enabled = true
	mat.emission = Color(info["color"])
	mat.emission_energy_multiplier = 0.15
	for s in [[-0.24, 0.55, 0.32], [0.02, 0.95, 0.0], [0.27, 0.65, -0.28]]:
		var spike := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.15
		cone.height = s[1]
		cone.radial_segments = 5
		cone.rings = 0
		spike.mesh = cone
		spike.material_override = mat
		spike.position = Vector3(s[0], float(s[1]) * 0.42, 0.0)
		spike.rotation.z = s[2]
		m.add_child(spike)
	m.position = Vector3(x, floor_y, 0.35)
	m.scale.y = 0.15
	game.level_root.add_child(m)
	frost.append({"x": x, "t": 0.0, "node": m, "mat": mat})


func _update_frost(delta: float) -> void:
	var pl = game.player
	for f in frost.duplicate():
		f["t"] = float(f["t"]) + delta
		var ft: float = f["t"]
		var n: Node3D = f["node"]
		if ft > 0.5:                      # primeiro avisa, depois sobe
			var up := clampf((ft - 0.5) * 8.0, 0.0, 1.0) * clampf((2.4 - ft) * 5.0, 0.0, 1.0)
			n.scale.y = lerpf(0.15, 1.0, up)
			(f["mat"] as StandardMaterial3D).emission_energy_multiplier = lerpf(0.15, 0.6, up)
			if up > 0.8 and absf(pl.global_position.x - float(f["x"])) < 0.3 + pl.half.x and pl.global_position.y - floor_y < 0.6:
				pl.take_damage(int(damage * 0.5), f["x"], self, false, 0.2)
		if ft > 2.4:
			n.queue_free()
			frost.erase(f)


# ---- Thrym: martelo que vai e volta

func _throw_hammer() -> void:
	hammer = Art.sprite(Art.tex("boss_martelo"), 1.0, false)
	hammer.modulate = Color(1.5, 1.45, 1.3)
	hammer.position = global_position + Vector3(facing * (half.x + 0.6), 1.3, 0.35)
	game.level_root.add_child(hammer)
	var l := OmniLight3D.new()
	l.light_color = Color(info["color"])
	l.light_energy = 3.0
	l.omni_range = 4.5
	l.position.z = 0.6
	hammer.add_child(l)
	hammer.add_child(Fx.embers(Color(info["color"]), 30, Vector3(0.4, 0.4, 0.1), 0.5, 0.6, 3.0))
	hammer_dir = float(facing)
	hammer_back = false
	hammer_parried = false
	hammer_hit = false
	Som.play("hit_heavy", -2.0, 0.0, 0.7)


func _update_hammer(delta: float) -> void:
	if hammer == null:
		return
	hammer.rotation.z -= hammer_dir * 16.0 * delta
	var speed := 20.0 if hammer_parried else (11.0 if hammer_back else 13.0)
	hammer.position.x += hammer_dir * speed * delta
	var pl = game.player
	var c: Vector2 = pl.center()
	var near := absf(c.x - hammer.position.x)
	if not hammer_parried and not pl.dead:
		if pl.parry_t > 0.0 and near < 1.5 and c.y - floor_y < 2.4:
			# aparou o martelo: ele volta voando contra o dono
			hammer_parried = true
			hammer_dir = signf(global_position.x - hammer.position.x)
			pl.parry_success(null, hammer.position.x)
			return
		if not hammer_hit and near < 0.55 + pl.half.x and absf(c.y - floor_y - 1.0) < 0.6 + pl.half.y:
			hammer_hit = pl.iframes <= 0.0
			pl.take_damage(damage, hammer.position.x, self, false, 0.7)
	if hammer_parried or hammer_back:
		if absf(hammer.position.x - global_position.x) < half.x + 0.5 or signf(global_position.x - hammer.position.x) != hammer_dir:
			var hit := hammer_parried
			hammer.queue_free()
			hammer = null
			if hit:
				_open("ATORDOADO!", 3.0)
				super.take_hit(40, hammer_dir, true, true)
			else:
				Som.play("parry", -8.0, 0.0, 0.6)
	elif hammer.position.x < arena.x - half.x + 0.3 or hammer.position.x > arena.y + half.x - 0.3:
		hammer_back = true
		hammer_hit = false
		hammer_dir = -hammer_dir
		Fx.burst(game.level_root, hammer.position, Color(info["color"]), 24, 6.0, 0.4)
		Som.play("hit_heavy", -6.0)


# ---------------------------------------------------------------- Animação

func _frame() -> Texture2D:
	if reborn_t >= 0.0:
		if reborn_t < FALL:
			return death_frames[mini(3, int(reborn_t / 0.13))]
		return art["rise"][clampi(int((reborn_t - FALL) / RISE * 4.8), 0, 3)]
	if form == 2 and dazed_t <= 0.0 and pinned_t <= 0.0:
		match state:
			"x_sink":
				return art["move"][0 if state_t > 0.3 else 1]
			"x_lurk":
				return art["move"][1]
			"x_split":
				return art["move"][0 if state_t > 0.35 else 1]
			"x_curtain":
				return art["special"][0 if state_t > 1.0 else 1]
			"x_crouch":
				return art["move"][0]
			"x_leap":
				return art["move"][1 if velocity.y > 0.0 else 2]
			"x_land":
				return art["move"][3]
			"x_aim":
				return art["move"][0]
			"x_wait":
				return art["move"][1 if state_t > 4.75 else 2]
	return super._frame()


func _animate() -> void:
	super._animate()
	pivot.visible = state != "x_lurk"
	if reborn_t >= 0.0:
		pivot.rotation.z = 0.0
		var dark := clampf(reborn_t / FALL, 0.0, 1.0) * 0.45 if reborn_t < FALL else 0.0
		sprite.modulate = Color.WHITE.lerp(Color(0.2, 0.18, 0.35), dark).lerp(Color(3, 3, 3), flash)
		if reborn_t >= FALL:
			pivot.position.x = sin(t * 55.0) * 0.05
	elif form == 2 and state in ["x_crouch", "x_aim"]:
		sprite.modulate = sprite.modulate.lerp(Color(2.4, 0.5, 0.5), clampf(1.0 - state_t / 0.6, 0.0, 1.0) * 0.6)


func _art_base() -> String:
	return "boss_%s2" % bid if form == 2 else super._art_base()
