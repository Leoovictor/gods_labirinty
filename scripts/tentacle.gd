extends "res://scripts/enemy.gd"
## TENTÁCULO DO FOSSO (filhote de kraken): mora no fundo de alguns buracos.
## Escondido, só borbulha. Quando o herói chega perto, sobe, avisa (brilho vermelho) e dá o bote: se pega, aperta por
## ~1.3 s tirando saúde aos poucos e joga o herói de volta na beirada. Bater botões (J, Espaço, L) solta mais rápido.
## Dá para aparar (F), atravessar com o dash, cortar da beirada ou esperar o bote e pular.

const DOWN_Y := -5.4
const UP_Y := -0.2
const REACH_UP := 6.0          # altura máxima (peito do herói) que o bote alcança
const HOLD_TIME := 1.35
const SQUEEZES := 3

var ledges := Vector2.ZERO     # beiradas com chão (num abismo largo, longe da zona de ataque)
var pit := Vector2.ZERO        # beiradas esquerda e direita do fosso (x)
var rise := 0.0                # 0 escondido .. 1 em pé
var art := {}
var hold_t := 0.0
var ticks := 0
var tick_t := 0.0
var bubble_t := 0.0


func _setup_boss() -> void:      # (gancho de enemy.gd para vilões com arte própria)
	hp = 55
	damage = 8
	contact_damage = 0
	half = Vector2(clampf((pit.y - pit.x) * 0.5 - 0.6, 0.9, 1.6), 2.3)      # a espada alcança da beirada
	for pose in ["idle", "attack", "down"]:
		art[pose] = Art.frames_opt("tentacle_" + pose)
		if art[pose].is_empty():
			art[pose] = Art.frames("obsessor")
	frames = art["idle"]
	state = "hidden"


func setup(g, k: String, pos: Vector3) -> void:
	super.setup(g, k, pos)
	collision_layer = 0
	collision_mask = 0
	position.y = DOWN_Y
	sprite.position.z = 0.35
	bar_root.position.y = half.y * 2.0 + 0.9


func display_name() -> String:
	return "Tentáculo do fosso"


func _physics_process(delta: float) -> void:
	if dead or game == null or game.player == null:
		return
	t += delta
	attack_cd -= delta
	stun -= delta
	dazed_t -= delta
	state_t -= delta
	flash = maxf(0.0, flash - delta * 6.0)
	if burn_t > 0.0:
		burn_t -= delta
		burn_tick -= delta
		if burn_tick <= 0.0:
			burn_tick = 0.5
			take_hit(3, 0.0, false, false, true)
			if dead:
				return
	_think(delta)
	var up := state != "hidden"
	rise = move_toward(rise, 1.0 if up else 0.0, delta * (2.6 if up else 1.8))
	global_position = Vector3(home.x, lerpf(DOWN_Y, UP_Y, smoothstep(0.0, 1.0, rise)), 0.0)
	_animate()


func _near(pl, margin: float) -> bool:
	var x: float = pl.global_position.x
	return x > pit.x - margin and x < pit.y + margin and pl.global_position.y < 7.5


func _think(delta: float) -> void:
	var pl = game.player
	if state == "hold":
		_hold(delta, pl)
		return
	if stun > 0.0:
		return
	var dx: float = pl.global_position.x - home.x
	match state:
		"hidden":
			bubble_t -= delta
			if bubble_t <= 0.0 and absf(dx) < 14.0:
				bubble_t = randf_range(0.25, 0.6)
				Fx.burst(game.level_root, Vector3(home.x + randf_range(-0.8, 0.8), 0.9, 0.4), Color("#7fe8ff"), 5, 1.8, 0.6)
			if attack_cd <= 0.0 and not pl.dead and _near(pl, 6.0):
				state = "patrol"
				attack_cd = 0.35
				Som.play("portal_open", -10.0, 0.05, 0.6)
				Fx.burst(game.level_root, Vector3(home.x, 1.2, 0.4), Color("#9b7bff"), 30, 5.0, 0.6)
				game.on_tentacle_seen()
		"patrol":
			if absf(dx) > 0.2:
				facing = 1 if dx > 0.0 else -1
			if not _near(pl, 9.0) or pl.dead:
				state = "hidden"
				attack_cd = 0.6
			elif attack_cd <= 0.0 and _near(pl, 2.5):
				state = "windup"
				state_t = 0.4
		"windup":
			if state_t <= 0.0:
				state = "strike"
				state_t = 0.28
				Som.play("dash", -2.0, 0.05, 0.7)
		"strike":
			if state_t < 0.2 and _can_reach(pl):
				_catch(pl)
			elif state_t <= 0.0:
				state = "patrol"          # errou: fica esticado, bom momento para cortar
				attack_cd = 1.5


func _can_reach(pl) -> bool:
	var x: float = pl.global_position.x
	var y: float = pl.center().y
	return _near(pl, 1.3) and y < REACH_UP and (x - home.x) * facing > -0.7


func _catch(pl) -> void:
	var before: int = pl.hp
	pl.take_damage(int(damage * 0.5), home.x, self, true, 0.1)      # aparar e a Bênção de Atena funcionam aqui
	if state != "strike":
		return                                                       # foi aparado
	if pl.dead or pl.hp >= before:
		if pl.iframes <= 0.3:
			return
		state = "patrol"
		attack_cd = 1.5
		return
	state = "hold"
	hold_t = HOLD_TIME
	ticks = 0
	tick_t = 0.0
	pl.grab(self)
	Som.play("hit_heavy", -2.0, 0.05, 0.7)
	game.hud.toast("Agarrado! Bata J, Espaço ou L para se soltar!")
	if "--hooklog" in OS.get_cmdline_user_args():
		print("TENTACULO agarrou x=%.1f vida=%d frame=%d" % [home.x, pl.hp, Engine.get_frames_drawn()])


## Onde o herói fica preso (dentro da ponta enrolada).
func grip() -> Vector3:
	return Vector3(home.x + facing * 0.67 + sin(t * 22.0) * 0.05, global_position.y + 3.6 + sin(t * 5.0) * 0.15, 0.0)


func _hold(delta: float, pl) -> void:
	if pl.dead or pl.grabbed_by != self:
		_let_go(pl)
		return
	hold_t -= delta
	tick_t += delta                 # os apertos seguem o relógio: soltar antes = menos dano
	if tick_t >= HOLD_TIME / SQUEEZES * 0.95 and ticks < SQUEEZES:
		tick_t = 0.0
		ticks += 1
		pl.squeeze(damage)
	if hold_t <= 0.0 or pl.dead:
		_let_go(pl)


## Cada botão batido encurta o aperto (chamado pelo herói).
func struggle() -> void:
	hold_t -= 0.13
	flash = 0.5


func _let_go(pl) -> void:
	if pl.grabbed_by == self and not pl.dead:
		# joga na beirada de onde o herói veio
		var left: bool = pl.safe_pos.x < home.x
		var x := ledges.x - 1.3 if left else ledges.y + 1.3
		pl.throw_to(Vector3(x, game._floor_below(int(floor(x)), game.H - 6), 0.0))
		if "--hooklog" in OS.get_cmdline_user_args():
			print("TENTACULO soltou em x=%.1f vida=%d" % [x, pl.hp])
	state = "hidden"
	attack_cd = 3.5


func take_hit(dmg: int, dir: float, heavy: bool, crit: bool, soft := false) -> void:
	if rise < 0.5:
		return                    # escondido: não dá para acertar
	var held := state == "hold"
	super.take_hit(dmg, dir, heavy, crit, soft)
	velocity = Vector3.ZERO
	if held and not dead:
		state = "hold"
	elif not dead and state == "chase":
		state = "patrol"


func parried(_duration: float) -> void:
	stun = 1.6
	dazed_t = 2.0
	flash = 1.0
	state = "patrol"
	attack_cd = 2.0


func _die(_dir: float, reward: bool) -> void:
	if dead:
		return
	if state == "hold":
		_let_go(game.player)
	dead = true
	bar_root.visible = false
	Som.play("enemy_die", -2.0, 0.1, 0.7)
	game.on_enemy_killed(self, reward)
	Fx.burst(game.level_root, Vector3(home.x, 2.4, 0.3), Color("#9b7bff"), 50, 6.0, 0.7)
	sprite.texture = art["down"][1]
	var tw := create_tween()
	tw.tween_property(self, "position:y", UP_Y - 0.6, 0.25)
	tw.tween_callback(func(): sprite.texture = art["down"][2])
	tw.tween_property(self, "position:y", DOWN_Y - 1.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


func _animate() -> void:
	sprite.flip_h = facing > 0
	visible = rise > 0.02
	var tex: Texture2D = art["idle"][int(t * 6.0) % 4]
	var m := Color.WHITE
	pivot.position.x = 0.0
	# no bote ele se estica até a altura do herói
	var stretch := clampf((game.player.center().y - 3.2) * 0.13, 0.0, 0.32) if state == "strike" else 0.0
	pivot.scale.y = move_toward(pivot.scale.y, 1.0 + stretch, 0.08)
	match state:
		"windup":
			tex = art["attack"][0 if state_t > 0.22 else 1]
			m = m.lerp(Color(2.4, 0.5, 0.5), clampf(1.0 - state_t / 0.4, 0.0, 1.0) * 0.7)
			pivot.position.x = sin(t * 60.0) * 0.04
		"strike":
			tex = art["attack"][2]
		"hold":
			tex = art["attack"][3]
			pivot.position.x = sin(t * 40.0) * 0.05
	if stun > 0.0 and state != "hold":
		tex = art["down"][0 if dazed_t <= 0.0 else 1]
	if burn_t > 0.0:
		m = m.lerp(Color(2.0, 0.9, 0.4), 0.45)
	if dazed_t > 0.0:
		m = m.lerp(Color(1.6, 1.5, 0.5), 0.35 + 0.25 * sin(t * 20.0))
	if flash > 0.0:
		m = m.lerp(Color(3.0, 3.0, 3.0), flash)
	sprite.texture = tex
	sprite.modulate = m
