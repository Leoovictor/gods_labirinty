extends Node
## Piloto automático da fase 3D (testes): aperta os mesmos botões do jogador e segue a lista de plataformas.
## --autoplay  ·  --god (saúde infinita)  ·  --at=N começa na plataforma N

var game
var show_t := 0.0
var hold := 0.0
var wait := 0.0
var stuck := 0.0
var back_to := -1


func _ready() -> void:
	process_physics_priority = -20


func _physics_process(delta: float) -> void:
	if "--pausetest" in OS.get_cmdline_user_args() and Engine.get_physics_frames() > 100:      # teste visual: abre a pausa
		if Engine.get_physics_frames() % 8 < 4: Input.action_press("pause")
		else: Input.action_release("pause")
	var pl = game.player
	hold -= delta
	if hold <= 0.0:
		Input.action_release("jump3d")
	if pl == null or pl.frozen or game.busy:
		_steer(Vector3.ZERO)
		return
	if "--god" in OS.get_cmdline_user_args():
		pl.hp = pl.max_hp
	if "--showcase" in OS.get_cmdline_user_args():      # teste visual: anda para os quatro lados, golpeia, dá dash, pula e cai
		show_t += delta
		var way: Array = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
		for a in ["move_up", "move_down", "move_left", "move_right", "attack", "dash", "jump3d"]:
			Input.action_release(a)
		if show_t < 3.2:
			var w: Vector2 = way[int(show_t / 0.4) % 4]
			if w.x != 0.0:
				Input.action_press("move_right" if w.x > 0.0 else "move_left")
			else:
				Input.action_press("move_up" if w.y > 0.0 else "move_down")
		elif show_t < 4.6 and int(show_t * 60.0) % 20 == 0:
			Input.action_press("attack")
		elif show_t > 4.8 and show_t < 4.85:
			Input.action_press("move_right")
			Input.action_press("dash")
		elif show_t > 5.4 and show_t - delta <= 5.4:
			pl.iframes = 0.0
			pl.hurt(999, Vector3.ZERO)
		return
	if "--falltest" in OS.get_cmdline_user_args():
		_steer(Vector3(1, 0, 0.2))        # teste: só anda para fora da ilha
		return
	var i: int = game.cur
	var p: Vector3 = pl.global_position
	if i >= game.route.size() - 1:
		var to: Vector3 = game.portal.position - p
		_steer(to)
		return
	var a: Dictionary = game.route[i]
	var b: Dictionary = game.route[i + 1]
	# --seeds: antes de seguir, busca a semente dourada desta plataforma e volta
	if "--seeds" in OS.get_cmdline_user_args():
		for e in game.extras:
			if int(e["index"]) != i:
				continue
			var left := false
			for o in game.orbs:
				if o["gold"] and Vector2(o["base"].x - e["base"].x, o["base"].z - e["base"].z).length() < 0.5:
					left = true
			var on_it: bool = Vector2(p.x - e["base"].x, p.z - e["base"].z).length() < 2.6
			if left:
				b = e
			elif on_it or back_to == i:
				back_to = i
				b = a
				if pl.is_on_floor() and pl.ground == a["node"]:
					back_to = -1
					b = game.route[i + 1]
	var t: Vector3 = b["node"].position
	var d := Vector3(t.x - p.x, 0, t.z - p.z)
	var dist := d.length()
	if not pl.is_on_floor():
		# no ar: mira o meio da próxima (o cogumelo ganha altura antes de avançar)
		var going: bool = p.y > t.y - 2.0 or pl.velocity.y > 0.0
		var past: float = d.dot(Vector3(pl.velocity.x, 0, pl.velocity.z))
		_steer(d if going and dist > 0.35 else Vector3.ZERO)
		if pl.velocity.y < -4.0 and p.y > t.y and dist > float(b["r"]) + 1.5 and past > 0.0:
			_tap("dash")
		return
	stuck += delta
	# espera o tentáculo da ponte recolher
	for s in game.slams:
		var q: Vector3 = s["node"].to_local(p)
		var ahead: Vector3 = s["node"].to_local(p + d.normalized() * 1.6)
		if absf(q.x) > 1.1 and absf(q.x) < 3.0 and absf(ahead.x) < absf(q.x) and absf(q.y) < 2.0 and absf(q.z) < 6.0 and s["t"] > 0.75 and s["t"] < 3.1:
			_steer(Vector3.ZERO)
			return
	_steer(d)
	var edge := _no_ground(p + d.normalized() * 0.55)
	var gap := dist - float(b["r"])
	if edge:
		var ok := t.y - p.y < 2.7 and gap < 5.2
		if b["kind"] == "bounce":
			ok = gap < 5.0
		if ok:
			hold = 0.5
			stuck = 0.0
			Input.action_press("jump3d")
		elif stuck < 12.0:
			_steer(Vector3.ZERO)
		if a["kind"] == "crumble" and a["state"] == "crack" and a["t"] > 0.5:
			hold = 0.5
			Input.action_press("jump3d")


func _no_ground(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.5, 0), p + Vector3(0, -1.0, 0), 1)
	return game.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _steer(d: Vector3) -> void:
	d.y = 0.0
	d = d.normalized() if d.length() > 0.1 else Vector3.ZERO
	var y: float = game.cam_yaw
	var x := d.dot(Vector3(cos(y), 0, -sin(y)))
	var f := d.dot(Vector3(-sin(y), 0, -cos(y)))
	for k in [["move_right", x], ["move_left", -x], ["move_up", f], ["move_down", -f]]:
		if k[1] > 0.05:
			Input.action_press(k[0], k[1])
		else:
			Input.action_release(k[0])


func _tap(a: String) -> void:
	Input.action_press(a)
	get_tree().create_timer(0.05).timeout.connect(func(): Input.action_release(a))
