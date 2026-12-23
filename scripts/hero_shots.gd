extends Node3D
## TIROS DO HERÓI: raio, flecha e o machado que volta (weapons.gd diz qual arma usa qual).

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")

var game
var list: Array = []           # {"node", "kind", "vel", "life", "dmg", "from", "hit", "slot", "back"}


func setup(g) -> void:
	game = g


func axe_flying() -> bool:
	for s in list:
		if s["kind"] == "axe":
			return true
	return false


func bolt(pos: Vector3, dir: int, dmg: int) -> void:
	Som.play("bolt", -3.0)
	var n := _node(pos)
	var core := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.1, 0.1, 0.1)
	core.mesh = bm
	core.material_override = Fx.glow_mat(Color("#7ff8f0"), 6.0)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(core)
	var halo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.8, 0.7)
	halo.mesh = q
	halo.material_override = Fx.glow_mat(Color("#44e6de"), 1.6, true)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(halo)
	_light(n, Color("#44e6de"), 3.0)
	_add(n, "bolt", dir * 24.0, 0.9, dmg)
	Fx.flash_light(game.level_root, pos, Color("#44e6de"), 4.0, 4.0, 0.15)
	game.shake = maxf(game.shake, 0.2)


func arrow(pos: Vector3, dir: int, dmg: int) -> void:
	Som.play("swing1", -4.0, 0.05, 1.6)
	var n := _node(pos)
	var s := Art.sprite(Art.tex("weapon_flecha"), 1.0, false)
	s.position.y = 0.0
	s.flip_h = dir < 0
	n.add_child(s)
	_light(n, Color("#c9b8ff"), 1.6)
	_add(n, "arrow", dir * 32.0, 0.75, dmg)


func axe(pos: Vector3, dir: int, dmg: int) -> void:
	Som.play("swing3", -3.0, 0.05, 1.2)
	var n := _node(pos)
	var s := Art.sprite(Art.tex("weapon_machado"), 1.1, false)
	s.position.y = 0.0
	s.flip_h = dir < 0
	n.add_child(s)
	_light(n, Color("#ffb26b"), 1.6)
	_add(n, "axe", dir * 19.0, 3.0, dmg)


func _node(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	return n


func _light(n: Node3D, col: Color, e: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = e
	l.omni_range = 5.0 if e > 2.0 else 2.6
	n.add_child(l)


func _add(n: Node3D, kind: String, vx: float, life: float, dmg: int) -> void:
	list.append({"node": n, "kind": kind, "vel": vx, "life": life, "dmg": dmg, "from": n.position.x, "hit": [], "back": false})


func _physics_process(delta: float) -> void:
	for s in list.duplicate():
		var n: Node3D = s["node"]
		s["life"] = float(s["life"]) - delta
		if s["kind"] == "axe":
			_fly_axe(s, n, delta)
		else:
			n.position.x += float(s["vel"]) * delta
			if s["kind"] == "bolt":
				n.rotation.z = game.rng.randf_range(-0.12, 0.12)
		if s["life"] <= 0.0 or _strike(s, n):
			_end(s, n)


func _fly_axe(s: Dictionary, n: Node3D, delta: float) -> void:
	n.rotation.z -= signf(s["vel"] if not s["back"] else -float(s["vel"])) * 22.0 * delta
	if not s["back"]:
		s["vel"] = move_toward(s["vel"], 0.0, 36.0 * delta)
		n.position.x += float(s["vel"]) * delta
		if absf(s["vel"]) < 1.0 or game._solid_at(n.position):
			s["back"] = true
			s["hit"] = []
			s["speed"] = 4.0
		return
	var pl = game.player
	var to: Vector3 = pl.global_position + Vector3(0, 0.8, 0.1) - n.position
	s["speed"] = minf(26.0, float(s["speed"]) + 50.0 * delta)
	s["vel"] = signf(to.x) * float(s["speed"])
	n.position += to.normalized() * float(s["speed"]) * delta
	if to.length() < 0.9 or pl.dead:
		s["life"] = 0.0
		Som.play("ui_confirm", -8.0, 0.0, 0.8)


## Acertou alguém? Devolve true se o tiro acaba aqui.
func _strike(s: Dictionary, n: Node3D) -> bool:
	var pierce: bool = s["kind"] == "axe"
	var dir := signf(s["vel"])
	for e in game.enemies.duplicate():
		if not is_instance_valid(e) or e.dead or e in s["hit"]:
			continue
		var c: Vector2 = e.center()
		if absf(c.x - n.position.x) < e.half.x + 0.5 and absf(c.y - n.position.y) < e.half.y + 0.35:
			s["hit"].append(e)
			var far: bool = s["kind"] == "arrow" and absf(n.position.x - float(s["from"])) > 5.5
			var crit: bool = far or game.rng.randf() < 0.12
			var dmg := int(float(s["dmg"]) * (1.6 if crit else 1.0) * game.rng.randf_range(0.9, 1.1))
			e.take_hit(dmg, dir, false, crit)
			if s["kind"] != "bolt":
				game.player.weapon_landed(e, false)
			elif game.state.has_relic("corrente"):
				game._chain_lightning(e, dmg)
			game.shake = maxf(game.shake, 0.4)
			game.hitstop(0.05)
			if not pierce:
				return true
	if not "obj" in s["hit"] and game.hit_breakables(n.position.x, n.position.y, 0.4, 0.3):
		s["hit"].append("obj")
		game.shake = maxf(game.shake, 0.3)
		if not pierce:
			return true
	return not pierce and game._solid_at(n.position)


func _end(s: Dictionary, n: Node3D) -> void:
	var col := Color("#44e6de") if s["kind"] == "bolt" else (Color("#c9b8ff") if s["kind"] == "arrow" else Color("#ffd2a0"))
	Fx.burst(game.level_root, n.position, col, 24 if s["kind"] == "bolt" else 8, 6.0 if s["kind"] == "bolt" else 3.0, 0.4)
	if s["kind"] == "bolt":
		Fx.flash_light(game.level_root, n.position, col, 5.0, 5.0, 0.25)
	n.queue_free()
	list.erase(s)
