extends Node
## PILOTO AUTOMÁTICO para testes (e modo demonstração).
## Rode com:  godot --path . -- --autoplay   (extras: --boss começa perto do chefe, --god deixa Zeus invencível)
## Ele aperta os mesmos botões que o jogador: anda para a direita, pula buracos e paredes, ataca e dá dash.

var game
var t := 0.0
var attack_t := 0.0
var jump_hold := 0.0
var last_x := 0.0
var stuck_t := 0.0
var long_stuck := 0.0
var back_t := 0.0
var nav                        # caminho pela fase (nav.gd)
var plan: Array = []
var plan_t := 0.0
var rush_x := 0.0
var lost_t := 0.0


func _physics_process(delta: float) -> void:
	_think(delta)
	# Solta o pulo só depois de decidir (soltar e apertar no mesmo quadro cortaria o pulo).
	var gp = game.player if game != null else null
	var gliding_test: bool = "--glide" in OS.get_cmdline_user_args() and gp != null and is_instance_valid(gp) and gp.velocity.y < 0.0
	if jump_hold <= 0.0 and not gliding_test:
		Input.action_release("jump")


func _think(delta: float) -> void:
	if "--pausetest" in OS.get_cmdline_user_args() and Engine.get_physics_frames() > 100:      # teste visual: abre a pausa
		if Engine.get_physics_frames() % 8 < 4: Input.action_press("pause")
		else: Input.action_release("pause")
	if "--debug" in OS.get_cmdline_user_args() and Engine.get_physics_frames() == 30:
		for row in game.grid:
			print("G ", row)
	if game == null or game.player == null or game.player.dead:
		return
	t += delta
	if nav == null:
		nav = preload("res://scripts/nav.gd").new()
		nav.setup(game)
		if "--navtest" in OS.get_cmdline_user_args():
			_nav_test()
			return
	if "--debug" in OS.get_cmdline_user_args() and Engine.get_physics_frames() % 60 == 0:
		print("frame=%d ts=%.2f depth=%d pos=%s hp=%d enemies=%d dead=%s go=%s charge=%.2f stag=%.2f atk=%d sp=%.0f proc=%s" % [Engine.get_physics_frames(), Engine.time_scale, game.hitstop_depth, game.player.global_position, game.player.hp, game.enemies.size(), game.player.dead, game.game_over, game.player.charge_t, game.player.stagger_t, game.player.attack_step, game.player.special, game.player.is_physics_processing()])
	attack_t -= delta
	jump_hold -= delta
	var pl = game.player
	if "--rush" in OS.get_cmdline_user_args():          # teste: só corre, pula e dá dash, sem lutar (não pode chegar ao chefe)
		Input.action_press("move_right")
		for a in ["jump", "dash"]:
			Input.action_release(a)
			if Engine.get_physics_frames() % 24 == (0 if a == "jump" else 10):
				Input.action_press(a)
		rush_x = maxf(rush_x, pl.global_position.x)
		if Engine.get_physics_frames() % 1800 == 0:
			var walls: Array = game.parts.seals.map(func(s): return s["x"]) + game.parts.doors.map(func(d): return d["x"])
			print("CORRIDA chegou a x=%.1f de %d (portas e selos em %s)" % [rush_x, game.final_col, walls])
		return
	if "--showcase" in OS.get_cmdline_user_args():      # teste visual: golpeia parado com a arma do espaço J e bebe do frasco
		for a in ["attack", "potion", "move_right"]:
			Input.action_release(a)
		if t < 0.9:
			Input.action_press("move_right")
		elif t > 6.0 and t < 6.1:
			pl.hp = 40
			Input.action_press("potion")
		elif t < 5.6 and Engine.get_physics_frames() % 8 == 0:
			Input.action_press("attack")
		return
	if "--pit" in OS.get_cmdline_user_args() and fmod(t, 5.0) < delta and t > 1.0:
		pl.global_position.y = -3.5     # teste: força uma queda no abismo a cada 5 s
		print("TESTE queda t=%.1f hp=%d" % [t, pl.hp])
	if "--die" in OS.get_cmdline_user_args() and t > 4.0 and t - delta <= 4.0:
		pl.iframes = 0.0
		pl.take_damage(999, pl.global_position.x + 1.0)   # teste da explosão em pixels
		return
	if "--plattest" in OS.get_cmdline_user_args() and game.arena != null and game.arena.fighting:
		_platform_test(pl)
		return
	if "--tenttest" in OS.get_cmdline_user_args():
		_tentacle_test(pl)
		return
	if "--bossplat" in OS.get_cmdline_user_args() and game.boss != null and is_instance_valid(game.boss):
		# teste: põe o Guardião numa laje alta e o herói parado no chão longe dele
		if t < 0.1:
			game.boss.global_position = Vector3(game.final_col + 24.5, 6.0, 0.0)
			game.boss.aggro = true
		if Engine.get_physics_frames() % 30 == 0:
			print("BOSS y=%.2f x=%.2f | heroi x=%.2f" % [game.boss.global_position.y, game.boss.global_position.x, pl.global_position.x])
		return
	if "--bossunder" in OS.get_cmdline_user_args() and game.boss != null and is_instance_valid(game.boss):
		# teste: herói parado embaixo da laje da esquerda da arena; o Guardião precisa chegar até ele
		if t < 0.1:
			pl.global_position = Vector3(game.final_col + 4.5, 1.5, 0.0)
			game.boss.global_position = Vector3(game.final_col + 12.0, 2.0, 0.0)
			game.boss.aggro = true
			game.boss.state = "chase"
		pl.hp = pl.max_hp
		if Engine.get_physics_frames() % 30 == 0:
			print("BOSS x=%.2f y=%.2f estado=%s | heroi x=%.2f y=%.2f | dist=%.2f" % [game.boss.global_position.x, game.boss.global_position.y,
				game.boss.state, pl.global_position.x, pl.global_position.y, absf(game.boss.global_position.x - pl.global_position.x)])
		return
	if ("--hammertest" in OS.get_cmdline_user_args() or "--hammerhit" in OS.get_cmdline_user_args()) and game.boss != null \
			and is_instance_valid(game.boss) and game.boss.form == 2 and game.boss.reborn_t < 0.0:
		# teste: herói parado longe do Thrym; --hammertest apara o martelo, --hammerhit deixa acertar
		var bs = game.boss
		for a in ["move_left", "move_right", "attack", "jump", "bolt", "special", "dash", "parry"]:
			if Input.is_action_pressed(a) and (a != "parry" or bs.hammer == null or bs.hammer_parried):
				Input.action_release(a)
		pl.hp = pl.max_hp
		if bs.hammer == null and not bs.state.begins_with("x_"):
			pl.global_position.x = bs.arena.x + 2.0
			bs.global_position.x = bs.arena.x + 9.0
			if bs.pinned_t <= 0.0:
				bs.state = "chase"
				bs.attack_cd = 0.0
				bs.move_cd = 0.0
		elif bs.hammer != null and "--hammertest" in OS.get_cmdline_user_args() and not bs.hammer_parried and absf(bs.hammer.position.x - pl.global_position.x) < 1.9 and not Input.is_action_pressed("parry"):
			Input.action_press("parry")
		if Engine.get_physics_frames() % 10 == 0:
			print("MARTELO estado=%s x=%s volta=%s aparado=%s hp=%d" % [bs.state, bs.hammer.position.x if bs.hammer != null else -1.0, bs.hammer_back, bs.hammer_parried, bs.hp])
		return
	if "--hurtlog" in OS.get_cmdline_user_args() and pl.hurt_t > 0.85:
		print("HEROI ATINGIDO frame=%d" % Engine.get_physics_frames())
	if "--god" in OS.get_cmdline_user_args():
		pl.hp = pl.max_hp
	var p: Vector3 = pl.global_position
	if "--fxtest" in OS.get_cmdline_user_args():
		# teste: os cinco efeitos C lado a lado (linha de cima golpes 1-2, linha de baixo golpe 3)
		var fr := Engine.get_physics_frames()
		if fr % 20 == 0:
			var hs := ["zeus", "curupira", "iara", "jaci", "tupa"] if "--ch1" in OS.get_cmdline_user_args() else ["zeus", "xango", "ogum", "iansa", "oxala"]
			for i in hs.size():
				var bx: float = game.cam_focus.x - 6.0 + i * 3.0
				game.spawn_hero_slash(hs[i], Vector3(bx, p.y + 3.4, 0.35), 1, (fr / 20) % 2)
				game.spawn_hero_slash(hs[i], Vector3(bx, p.y + 0.9, 0.35), 1, 2)
		for a2 in ["move_left", "move_right", "attack", "jump"]:
			Input.action_release(a2)
		return
	if "--shottest" in OS.get_cmdline_user_args():
		# teste: um vilão atira uma bolinha no herói a cada 2 s; o bot fica parado e rebate
		if Engine.get_physics_frames() % 60 == 30:
			var shooter = null
			for e in game.enemies:
				if is_instance_valid(e) and not e.dead and absf(e.global_position.x - p.x) < 12.0:
					shooter = e
					break
			var from := p + Vector3(5.0, 1.0, 0.0) if shooter == null else Vector3(shooter.center().x, shooter.center().y, 0.0)
			game.spawn_enemy_shot(from, (p + Vector3(0, 0.9, 0) - from).normalized(), 10, Color("#9b6bff"), 7.0, shooter)
		for a2 in ["move_left", "move_right"]:
			Input.action_release(a2)
	if "--glide" in OS.get_cmdline_user_args() and pl.velocity.y < 0.0 and not pl.is_on_floor():
		Input.action_press("jump")         # teste do Planar: segura o pulo na descida
	if "--gatetest" in OS.get_cmdline_user_args() and game.gate_closed:
		Input.action_press("move_left")
		Input.action_release("move_right")
		if Engine.get_process_frames() % 15 == 0:
			print("GATE x_heroi=%.2f x_portao=%.2f" % [pl.global_position.x, game.gate_body.position.x])
		return
	if "--dashlog" in OS.get_cmdline_user_args() and pl.dash_t > 0.13:
		print("DASH frame=%d ar=%s" % [Engine.get_frames_drawn(), pl.dash_air])
	if game.parts.choosing:
		if Engine.get_process_frames() % 6 == 0:
			Input.action_press("attack" if "--take=1" in OS.get_cmdline_user_args() else "bolt")
		return
	for a in ["move_left", "move_right", "move_up", "attack", "dash", "bolt", "skip", "special", "interact", "parry", "move_down", "potion"]:
		Input.action_release(a)
	# Apara tiros que estão chegando (testa o parry e o reflexo).
	for sh in game.enemy_shots:
		if sh.get("reflected", false):
			continue
		var sn: Node3D = sh["node"]
		var sv: Vector3 = sh["vel"]
		var rel: Vector3 = sn.position - (p + Vector3(0, 0.7, 0))
		if "--swat" in OS.get_cmdline_user_args():
			# teste: rebate a bolinha com o golpe (J) em vez do parry
			if rel.length() < 2.0 and rel.dot(sv) < 0.0:
				pl.facing = 1 if rel.x > 0.0 else -1
				if pl.attack_step < 0 and rel.length() < 1.6:
					pl._start_attack(0, 0.0)          # golpe direto (o toque simulado do bot chega um quadro atrasado)
				break
			continue
		if rel.length() < 2.2 and rel.dot(sv) < 0.0 and pl.parry_cd <= 0.0:
			Input.action_press("parry")
			if "--debug" in OS.get_cmdline_user_args():
				print("BOT parry")
			break
	if "--crouch" in OS.get_cmdline_user_args() and fmod(t, 3.0) < 1.0:
		Input.action_press("move_down")   # teste: abaixa 1 s a cada 3
		if fmod(t, 3.0) < 0.5 and Engine.get_physics_frames() % 10 == 0:
			Input.action_press("attack")
		return
	if game.rescued:
		# Deus libertado: vai até ele e conversa.
		if game.can_interact():
			if Engine.get_physics_frames() % 20 == 0:
				Input.action_press("interact")
		elif game.god_pivot != null:
			Input.action_press("move_right" if game.god_pivot.global_position.x > p.x else "move_left")
		return

	if "--trace" in OS.get_cmdline_user_args():
		print("T x=%.2f y=%.2f v=(%.1f,%.1f) chao=%s jh=%.2f pulo=%s stag=%.1f atk=%d safe=%.1f" % [p.x, p.y, pl.velocity.x, pl.velocity.y, pl.is_on_floor(), jump_hold, Input.is_action_pressed("jump"), pl.stagger_t, pl.attack_step, pl.safe_pos.x])
	# Ganchos: prende no que estiver à frente, solta quando o balanço vai para a frente
	if pl.hook != null:
		Input.action_press("move_right")
		if pl.hook_a > 0.35 and pl.hook_w > 0.5 and jump_hold <= -0.05:
			Input.action_press("jump")
			jump_hold = 0.05
		return
	if not pl.is_on_floor() and pl.coyote_t <= 0.0 and game.in_hook_zone(p.x, 1.0):
		Input.action_press("move_right")
		var hk = game.nearest_hook(pl)
		if hk != null and (hk["node"] as Node3D).position.x > p.x - 1.0 and (pl.velocity.y < 6.0) and jump_hold <= -0.05:
			Input.action_press("jump")
			jump_hold = 0.05
		return
	stuck_t = stuck_t + delta if absf(p.x - last_x) < 0.02 else 0.0
	long_stuck = long_stuck + delta if absf(p.x - last_x) < 0.05 else maxf(0.0, long_stuck - delta * 0.2)
	last_x = p.x
	if pl.ladder != null:
		long_stuck = 0.0
	# Preso há muito tempo: volta um pouco para a esquerda e tenta de novo.
	if long_stuck > 3.0 and pl.ladder == null and pl.attack_step < 0:
		long_stuck = 0.0
		back_t = 0.9
	if back_t > 0.0:
		back_t -= delta
		Input.action_press("move_left")
		if back_t < 0.3 and pl.is_on_floor():
			Input.action_press("jump")
			jump_hold = 0.4
		return
	if stuck_t > 1.2 and pl.is_on_floor() and jump_hold <= 0.0 and plan.is_empty():
		Input.action_press("move_right")
		Input.action_press("jump")
		jump_hold = 0.4
		stuck_t = 0.0
		return
	# no ar sobre um buraco largo: dash para alcançar o outro lado
	if not pl.is_on_floor() and pl.coyote_t <= 0.0 and plan.is_empty() and pl.velocity.y < 2.0 and not game._solid_at(p + Vector3(0, -1.5, 0)) and not game._solid_at(p + Vector3(0, -3.5, 0)) \
			and not game._solid_at(Vector3(p.x + maxf(0.5, (p.y - 2.0) * 0.8), 1.5, 0)):
		Input.action_press("dash")
	if pl.ladder != null:
		_follow(pl, delta)
		return
	var target_dir := 1.0
	var nearest = null
	var best := 999.0
	for e in game.enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		var c: Vector2 = e.center()
		# vilão voando sobre um buraco: inalcançável a pé, ignora e segue (pular o buraco resolve)
		if e.kind != "portal" and not game._solid_at(Vector3(c.x, p.y - 0.5, 0.0)) and not game._solid_at(Vector3(c.x, p.y - 1.5, 0.0)):
			continue
		var d := absf(c.x - p.x)
		if game.parts.blocked_at(Vector3((c.x + p.x) * 0.5, p.y + 0.5, 0)) or not e._sees_player() and e.kind != "portal":
			continue
		if d < best and absf(c.y - p.y - 0.6) < 2.5:
			best = d
			nearest = e
	if "--debug" in OS.get_cmdline_user_args() and Engine.get_physics_frames() % 120 == 0 and nearest != null:
		print("  nearest=%s pos=%s hp=%d state=%s best=%.2f facing=%d atk=%d" % [nearest.kind, nearest.global_position, nearest.hp, nearest.state, best, pl.facing, pl.attack_step])
	var b = game.boss
	if game.plea_played and b != null and is_instance_valid(b) and not b.dead and (nearest == null or best > 2.2):
		nearest = b
		best = absf(b.center().x - p.x)
		if best >= 2.2:
			Input.action_press("move_right" if b.center().x > p.x else "move_left")
	if b != null and is_instance_valid(b) and not b.dead and b.state == "slam" and b.velocity.y < -2.0 and pl.is_on_floor() \
			and absf(b.global_position.x - p.x) < 5.0 and jump_hold <= 0.0:
		Input.action_press("jump")     # pula a onda de choque do salto do Guardião
		jump_hold = 0.5
	if b != null and is_instance_valid(b) and not b.dead and b.hammer != null and not b.hammer_parried:
		var hx: float = b.hammer.position.x - p.x
		if absf(hx) < 1.9 and hx * b.hammer_dir < 0.0 and pl.parry_cd <= 0.0:
			Input.action_press("parry")          # martelo arremessado: apara em cima da hora
			return
	if b != null and is_instance_valid(b) and not b.dead and b.aggro:
		# desvia dos perigos do chefe: colunas do céu, ondas no chão e investida
		for c in b.columns:
			if not c["done"] and float(c["t"]) < 0.5 and absf(float(c["x"]) - p.x) < 1.0:
				Input.action_press("move_right" if p.x > float(c["x"]) else "move_left")
				return
		var threat := false
		for w in b.waves:
			var rx: float = (w["node"] as Node3D).position.x - p.x
			threat = threat or (absf(rx) < 2.2 and rx * float(w["dir"]) < 0.0)
		if b.state == "charge" and (p.x - b.global_position.x) * b.facing > 0.0 and absf(p.x - b.global_position.x) < 4.5:
			threat = true
			Input.action_press("move_left" if b.facing > 0 else "move_right")
			if absf(p.x - b.global_position.x) < 2.8:
				Input.action_press("dash")
		if threat and pl.is_on_floor() and jump_hold <= 0.0:
			Input.action_press("jump")
			jump_hold = 0.4
	if pl.hp < pl.max_hp * 0.4 and game.state.flask > 0:
		Input.action_press("potion")
	if nearest != null and best < 2.2:
		var c2: Vector2 = nearest.center()
		target_dir = signf(c2.x - p.x)
		if best > 1.1:
			Input.action_press("move_right" if target_dir > 0.0 else "move_left")
		if c2.y - (p.y + 0.75) > 0.8 and pl.is_on_floor() and jump_hold <= 0.0:
			Input.action_press("jump")
			jump_hold = 0.4
		if attack_t <= 0.0 and best <= 1.1 or attack_t <= 0.0 and c2.y - p.y > 0.8:
			# vira para o inimigo e ataca
			if (target_dir > 0.0) != (pl.facing > 0):
				Input.action_press("move_right" if target_dir > 0.0 else "move_left")
			Input.action_press("attack")
			attack_t = 0.12
		if pl.special >= pl.SPECIAL_MAX:
			Input.action_press("special")
		if nearest == b and b.state == "windup" and best < 4.2:
			# o padrão do Guardião: apara quando ele brilha vermelho (fim da preparação do golpe)
			if b.state_t < 0.14 and pl.parry_cd <= 0.0:
				Input.action_press("parry")
				if "--bosslog" in OS.get_cmdline_user_args():
					print("BOT apara o Guardião")
		elif nearest.state == "windup" and best < 1.6:
			Input.action_press("dash")
	else:
		_follow(pl, delta)
		if nearest != null and best > 3.0 and best < 8.0:
			Input.action_press("bolt")
		if game.parts.near_jar != null and "--take" in OS.get_cmdline_user_args() and Engine.get_physics_frames() % 40 == 0:
			Input.action_press("interact")
		return
	# lutando na beirada: pula em vez de andar para dentro do buraco
	for d in [["move_right", 1.0], ["move_left", -1.0]]:
		if Input.is_action_pressed(d[0]) and pl.is_on_floor() and jump_hold <= 0.0 \
				and not game._solid_at(p + Vector3(0.7 * float(d[1]), -0.5, 0.0)) and not game._solid_at(p + Vector3(0.7 * float(d[1]), -2.5, 0.0)):
			Input.action_press("jump")
			jump_hold = 0.4
	if int(t * 2.0) % 6 == 0:
		Input.action_press("skip")


# ---------------------------------------------------------------- Caminho

## Para onde ir agora: o vilão mais perto que segura o próximo selo ou, sem selo, a arena do chefe.
func _goal(p: Vector3) -> Vector2i:
	for s in game.parts.seals:
		if s["open"] or float(s["x"]) < p.x:
			continue
		var here: Vector2i = nav.node_at(p)
		var best := Vector2i(-1, -1)
		var bd := 1e9
		for e in s["foes"]:
			if not is_instance_valid(e) or e.dead:
				continue
			var n: Vector2i = nav.node_at(e.global_position)
			var d := absf(e.global_position.x - p.x)
			if n.x >= 0 and d < bd and (n == here or not nav.path(here, n).is_empty()):
				bd = d
				best = n
		if best.x >= 0:
			return best
		return nav.node_at(Vector3(float(s["x"]) - 1.5, 2.2, 0))
	return nav.node_at(Vector3(game.final_col + 4.5, 2.2, 0)) if not game.tutorial else nav.node_at(game.exit_pos)


func _follow(pl, delta: float) -> void:
	var p: Vector3 = pl.global_position
	plan_t -= delta
	if (pl.is_on_floor() and plan_t <= 0.0) or plan.is_empty():
		plan_t = 0.25
		var here: Vector2i = nav.node_at(p)
		var goal := _goal(p)
		if here == goal:              # o alvo está aqui mesmo (voando em cima, por exemplo): pula e bate
			if pl.is_on_floor() and jump_hold <= 0.0 and Engine.get_physics_frames() % 50 == 0:
				Input.action_press("jump")
				jump_hold = 0.4
			elif attack_t <= 0.0:
				Input.action_press("attack")
				attack_t = 0.2
			plan = []
			return
		plan = nav.path(here, goal)
		if plan.is_empty():
			lost_t += 0.25
			if lost_t > 6.0:
				lost_t = -60.0
				print("PRESO sem caminho em x=%.1f y=%.1f alvo=%s" % [p.x, p.y, _goal(p)])
			Input.action_press("move_right")
			return
		lost_t = 0.0
	while plan.size() > 1 and pl.is_on_floor() and int(floor(p.x)) == plan[0][0].x and absf(p.y - plan[0][0].y) < 1.15:
		plan.pop_front()
	var to: Vector2i = plan[0][0]
	if "--plan" in OS.get_cmdline_user_args() and Engine.get_physics_frames() % 20 == 0:
		print("PLANO x=%.1f y=%.1f chao=%s vx=%.1f esc=%s -> %s" % [p.x, p.y, pl.is_on_floor(), pl.velocity.x, pl.ladder != null, plan.slice(0, 4)])
	var kind: String = plan[0][1]
	var dx := to.x + 0.5 - p.x
	var dir := signf(dx) if absf(dx) > 0.15 else 0.0
	if kind == "ladder" or pl.ladder != null:
		var up := float(to.y) > p.y
		if pl.ladder == null and absf(dx) > 0.3:
			Input.action_press("move_right" if dx > 0.0 else "move_left")
			return
		if pl.ladder != null and kind != "ladder":
			up = true
		Input.action_press("move_up" if up else "move_down")
		return
	if dir != 0.0:
		Input.action_press("move_right" if dir > 0.0 else "move_left")
	if game.parts.blocked_at(p + Vector3(dir * 1.2, 0.8, 0)) or game.parts.blocked_at(p + Vector3(dir * 0.7, 0.8, 0)):
		if attack_t <= 0.0:
			Input.action_press("attack")
			attack_t = 0.15
		return
	var edge: bool = pl.is_on_floor() and not nav.ground_near(p + Vector3(dir * 0.75, 0, 0))
	if pl.is_on_floor() and jump_hold <= 0.0 and (kind == "jump" or kind == "hook" and edge or kind == "leap" and edge or stuck_t > 0.6):
		Input.action_press("jump")
		jump_hold = 0.42
	if kind == "leap" and not pl.is_on_floor() and jump_hold <= 0.0 and pl.coyote_t <= 0.0 and absf(dx) > 2.5 and pl.velocity.y < -4.0:
		Input.action_press("dash")


## --navtest: confere se dá para chegar ao chefe e a cada vilão que segura um selo; imprime e sai.
func _nav_test() -> void:
	var start: Vector2i = nav.node_at(game.player.global_position)
	var end: Vector2i = nav.node_at(Vector3(game.final_col + 4.5, 2.2, 0))
	var bad: Array = []
	var way: Array = nav.path(start, end)
	if way.is_empty():
		var far := 0
		for n in nav.feet:
			if n.x > far and not nav.path(start, n).is_empty():
				far = n.x
		bad.append("chefe inalcançável (parou em x=%d)" % far)
	for s in game.parts.seals:
		if s["foes"].is_empty():
			bad.append("selo x=%.0f sem vilões" % s["x"])
		for e in s["foes"]:
			var n: Vector2i = nav.node_at(e.global_position)
			if n.x < 0 or nav.path(start, n).is_empty() or n.x >= int(s["x"]):
				bad.append("%s em %s fora de alcance" % [e.kind, n])
	for j in game.parts.jars:
		if nav.path(start, nav.node_at(j["pos"])).is_empty():
			bad.append("redoma %s fora de alcance" % j["pos"])
	for n in nav.feet:
		if game._cell(n.x, game.H - n.y) == "-" and not nav.feet.has(n + Vector2i(-1, 0)) and nav.path(start, n).is_empty():
			bad.append("passarela %s fora de alcance" % n)
	var kinds := {}
	for w in way:
		kinds[w[1]] = int(kinds.get(w[1], 0)) + 1
	print("NAV fase %d seed %d colunas %d esquinas %d selos %d portas %d: %s %s" % [game.state.phase, game.rng.seed, game.W, game.fold.corners.size(), game.parts.seals.size(), game.parts.doors.size(), "OK" if bad.is_empty() else "FALHA " + str(bad), kinds])
	get_tree().quit()


# ---------------------------------------------------------------- Teste do tentáculo (--tenttest [--parry|--struggle|--cut|--weak])

var tent = null
var tent_state := ""

func _tentacle_test(pl) -> void:
	var args := OS.get_cmdline_user_args()
	if tent_state == "" and tent == null:
		for e in game.enemies.duplicate():
			if e.kind == "tentacle" and tent == null:
				tent = e
			else:
				game.enemies.erase(e)
				e.queue_free()
		if tent == null:
			return
		pl.global_position = Vector3(tent.pit.x - 0.9, 2.1, 0.0)
		if "--weak" in args:
			pl.hp = 9
		return
	if not is_instance_valid(tent):
		if tent_state != "morto":
			tent_state = "morto"
			print("TT morto t=%.2f heroi x=%.2f y=%.2f hp=%d" % [t, pl.global_position.x, pl.global_position.y, pl.hp])
		return
	if tent.state != tent_state:
		tent_state = tent.state
		print("TT %s t=%.2f heroi x=%.2f y=%.2f hp=%d tent=%d preso=%s" % [tent_state, t, pl.global_position.x, pl.global_position.y, pl.hp, tent.hp, pl.grabbed_by != null])
	for a in ["attack", "jump", "move_right"]:
		Input.action_release(a)
	if tent_state != "strike":
		Input.action_release("parry")
	pl.facing = 1
	if tent_state in ["hidden", "patrol", "windup"] and pl.tossed_t <= 0.0 and not pl.dead:
		pl.global_position.x = tent.pit.x - 0.9
	if "--parry" in args and tent_state == "strike" and not Input.is_action_pressed("parry"):
		Input.action_press("parry")
	if "--struggle" in args and tent_state == "hold" and Engine.get_physics_frames() % 4 < 2:
		Input.action_press("attack")
	if "--cut" in args and tent_state != "hold" and Engine.get_physics_frames() % 8 < 2:
		Input.action_press("attack")


# ---------------------------------------------------------------- Teste das miniplataformas (--boss --plattest)

var plat_t := 0.0

## Fica embaixo da 1ª plataforma, pula reto (tem de atravessar por baixo e pousar em cima) e espera rachar.
func _platform_test(pl) -> void:
	for a in ["move_left", "move_right", "attack"]:
		Input.action_release(a)
	pl.hp = pl.max_hp
	pl.iframes = 0.5
	var f: Dictionary = game.arena.plats[0]
	plat_t += get_physics_process_delta_time()
	if absf(pl.global_position.x - float(f["x"])) > 0.3 and pl.is_on_floor():
		Input.action_press("move_right" if pl.global_position.x < float(f["x"]) else "move_left")
	elif pl.is_on_floor() and pl.global_position.y < 3.0 and f["state"] == "ready" and jump_hold <= 0.0:
		Input.action_press("jump")
		jump_hold = 0.5
	if Engine.get_physics_frames() % 20 == 0:
		var b = game.boss
		print("PT t=%.1f y=%.2f chao=%s plat=%s | chefe x=%.1f y=%.2f %s" % [plat_t, pl.global_position.y, pl.is_on_floor(), f["state"], b.global_position.x if is_instance_valid(b) else 0.0, b.global_position.y if is_instance_valid(b) else 0.0, b.state if is_instance_valid(b) else ""])
