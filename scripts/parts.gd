extends Node3D
## PEÇAS DA FASE: rampas, passarelas, escadas, portas de quebrar, selos da sombra, redomas de arma e fontes de néctar.
## As letras de cada peça estão explicadas em rooms.gd. main.gd chama build() e, nos golpes, hit().

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const Weapons = preload("res://scripts/weapons.gd")

const WALKWAY := 16            # camada das passarelas para vilões (sempre firmes)
const WALKWAY_HERO := 32       # camada das passarelas para o herói (só quando ele está em cima)
const DOOR_H := 3.0
const SEAL_H := 4.0

var game
var planks: Array = []         # {"x0", "x1", "y", "body"}
var ladders: Array = []        # {"x", "y0", "y1"}
var doors: Array = []          # {"x", "y", "hp", "body", "node", "mat"}
var seals: Array = []          # {"x", "y", "foes", "body", "node", "mat", "label", "open", "wait"}
var jars: Array = []           # {"pos", "id", "sprite"}
var fountains: Array = []      # {"pos", "used", "sprite", "light"}
var mat_wood: StandardMaterial3D
var near_jar = null
var choosing := false          # escolhendo em qual espaço guardar a arma


func setup(g) -> void:
	game = g
	process_physics_priority = -50       # as passarelas ligam/desligam antes de o herói se mover
	mat_wood = _wood("level_wood", 0.42)


func _wood(tex: String, scale: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = Art.tex(tex)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 0.9
	m.uv1_triplanar = true
	m.uv1_world_triplanar = false
	m.uv1_scale = Vector3.ONE * scale
	m.albedo_color = Color(1.7, 1.55, 1.4)      # a madeira precisa se destacar no escuro: é por ela que se sobe
	m.emission_enabled = true
	m.emission = Color("#5a3a22")
	m.emission_energy_multiplier = 0.35
	return m


# ---------------------------------------------------------------- Montagem

func build() -> void:
	var H: int = game.H
	for r in H:
		var c := 0
		while c < game.W:
			var ch: String = game._cell(c, r)
			var start := c
			if ch == "/" or ch == "%":
				while game._cell(c, r) == ch:
					c += 1
				_ramp(start, c, r, ch == "/")
			elif ch == "-" or ch == "+":
				while game._cell(c, r) in ["-", "+"]:
					c += 1
				_plank(start, c, float(H - r))
			else:
				c += 1
	for c in game.W:
		var r := 0
		while r < H:
			if game._cell(c, r) in ["|", "+"]:
				var r0 := r
				while r < H and game._cell(c, r) in ["|", "+"]:
					r += 1
				_ladder(c + 0.5, float(H - r), float(H - r0))
			else:
				r += 1
	for r in H:
		for c in game.W:
			var base := Vector3(c + 0.5, H - r - 1, 0.0)
			match game._cell(c, r):
				"p":
					_door(base)
				"S":
					_seal(base)
				"J":
					_jar(base)
				"H":
					_fountain(base)


## Depois que os vilões nasceram: cada selo vigia os da própria sala.
func bind_seals(rooms: Array) -> void:
	for s in seals:
		for room in rooms:
			if s["x"] >= room[1] and s["x"] < room[2]:
				for e in game.enemies:
					if e.kind != "tentacle" and e.home.x >= room[1] and e.home.x < s["x"]:
						s["foes"].append(e)


func _static(center: Vector3, shape: Shape3D, layer: int) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = layer
	sb.position = center
	var cs := CollisionShape3D.new()
	cs.shape = shape
	sb.add_child(cs)
	game.level_root.add_child(sb)
	return sb


static func _boxshape(size: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = size
	return b


func _ramp(c0: int, c1: int, r: int, rises: bool) -> void:
	var w := float(c1 - c0)
	var y0 := float(game.H - r - 1)
	var x0 := float(c0)
	var hi := x0 + w if rises else x0
	var lo := x0 if rises else x0 + w
	var shape := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for z in [-2.5, 1.5]:
		pts.append(Vector3(lo, y0, z))
		pts.append(Vector3(hi, y0, z))
		pts.append(Vector3(hi, y0 + 1.0, z))
	shape.points = pts
	_static(Vector3.ZERO, shape, 1)
	# cunha de pedra e laje clara por cima
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(w, 1.0, 4.0)
	pm.left_to_right = 1.0 if rises else 0.0
	mi.mesh = pm
	mi.material_override = game.mat_stone
	mi.position = Vector3(x0 + w * 0.5, y0 + 0.5, -0.5)
	game.level_root.add_child(mi)
	var cap: MeshInstance3D = game._box(Vector3(x0 + w * 0.5, y0 + 0.46, -0.5), Vector3(sqrt(w * w + 1.0) + 0.04, 0.12, 4.04), game.mat_cap, false)
	cap.rotation.z = atan2(1.0, w) * (1.0 if rises else -1.0)


func _plank(c0: int, c1: int, top: float) -> void:
	var w := float(c1 - c0)
	var cx := c0 + w * 0.5
	var body := _static(Vector3(cx, top - 0.1, -0.4), _boxshape(Vector3(w, 0.2, 2.4)), WALKWAY)
	planks.append({"x0": float(c0), "x1": float(c1), "y": top, "body": body})
	for i in 3:      # tábuas ao comprido, com uma fresta entre elas
		game._box(Vector3(cx, top - 0.09, -1.1 + i * 0.76), Vector3(w - 0.04, 0.16, 0.7), mat_wood, false)
	var x := c0 + 0.35
	while x < c1:
		game._box(Vector3(x, top - 0.24, -0.35), Vector3(0.18, 0.14, 2.5), mat_wood, false)
		if game._cell(int(x), game.H - int(top) - 1) != "|" and not game._is_solid_char(game._cell(int(x), game.H - int(top) + 1)):
			var rope: MeshInstance3D = game._box(Vector3(x, top + 3.4, -1.45), Vector3(0.05, 7.0, 0.05), game.mat_bronze, false)
			rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		x += maxf(1.0, w - 0.7)


func _ladder(x: float, y0: float, y1: float) -> void:
	ladders.append({"x": x, "y0": y0, "y1": y1})
	for side in [-0.34, 0.34]:
		game._box(Vector3(x + side, (y0 + y1) * 0.5 + 0.35, -0.42), Vector3(0.1, y1 - y0 + 0.7, 0.1), mat_wood, false)
	var y := y0 + 0.3
	while y < y1 + 0.3:
		game._box(Vector3(x, y, -0.4), Vector3(0.62, 0.09, 0.09), mat_wood, false)
		y += 0.42


func _door(base: Vector3) -> void:
	var body := _static(base + Vector3(0, DOOR_H * 0.5, -0.5), _boxshape(Vector3(0.5, DOOR_H, 4.0)), 1)
	var node := Node3D.new()
	node.position = base
	game.level_root.add_child(node)
	# folha grossa de madeira, meio aberta para a câmera ver a frente dela
	var leaf := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.2, DOOR_H, 0.34)
	leaf.mesh = bm
	leaf.material_override = mat_wood
	var hinge := Node3D.new()
	hinge.rotation.y = -1.05
	hinge.position = Vector3(0.0, DOOR_H * 0.5, -0.3)
	node.add_child(hinge)
	hinge.add_child(leaf)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = Art.tex("level_door")
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.8
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for z in [-0.18, 0.18]:
		var face := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(3.2, DOOR_H)
		face.mesh = q
		face.material_override = mat
		face.position.z = z
		hinge.add_child(face)
	for z in [-2.3, 1.42]:
		game._box(base + Vector3(0, DOOR_H * 0.5, z), Vector3(0.7, DOOR_H, 0.3), game.mat_marble, false)
	doors.append({"x": base.x, "y": base.y, "hp": 3, "body": body, "node": node, "hinge": hinge, "mat": mat})


func _seal(base: Vector3) -> void:
	var body := _static(base + Vector3(0, SEAL_H * 0.5, -0.5), _boxshape(Vector3(0.5, SEAL_H, 4.0)), 1)
	var node := Node3D.new()
	node.position = base
	game.level_root.add_child(node)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, blend_add, depth_draw_never;\nuniform float fade = 1.0; uniform float hurt = 0.0;\n" \
		+ "float h(vec2 p){ return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }\n" \
		+ "void fragment(){ vec2 g = floor(UV * vec2(24.0, 32.0)); float t = floor(TIME * 9.0);\n" \
		+ "float w = 0.5 + 0.5 * sin(g.y * 0.55 + TIME * 3.0 + sin(g.x * 0.7 + TIME * 2.0) * 1.6);\n" \
		+ "float n = h(g + t * 0.13); vec3 c = mix(vec3(0.22, 0.06, 0.5), vec3(0.75, 0.42, 1.0), w * n);\n" \
		+ "ALBEDO = (c + hurt) * 1.5; ALPHA = fade * (0.35 + 0.5 * w * n) * step(h(g), fade); }"
	for z in [-1.7, -0.6, 0.5]:
		var veil := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.5, SEAL_H)
		veil.mesh = q
		veil.material_override = mat
		veil.rotation.y = -0.75
		veil.position = Vector3(0, SEAL_H * 0.5, z)
		veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(veil)
	var l := OmniLight3D.new()
	l.light_color = Color("#a86bff")
	l.light_energy = 2.4
	l.omni_range = 5.0
	l.position = Vector3(-0.8, 2.0, 1.2)
	node.add_child(l)
	var em := Fx.embers(Color("#b88cff"), 16, Vector3(0.2, 1.8, 1.0), 1.4, 0.7, 1.8)
	em.position = Vector3(0, 2.0, 0)
	node.add_child(em)
	var label := Label3D.new()
	label.font_size = 72
	label.outline_size = 22
	label.pixel_size = 0.008
	label.modulate = Color("#e6d2ff")
	label.outline_modulate = Color(0.06, 0.02, 0.14)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = Vector3(-0.4, 2.3, 1.7)
	node.add_child(label)
	seals.append({"x": base.x, "y": base.y, "foes": [], "body": body, "node": node, "mat": mat, "label": label, "open": false, "wait": 0.0, "told": false})


func _jar(base: Vector3) -> void:
	var id: String = game.state.roll_weapon(game.rng, jars.map(func(j): return j["id"]))
	if id == "":
		return
	var root := Node3D.new()
	root.position = base
	game.level_root.add_child(root)
	var w := Art.sprite(Art.tex("icon_w_" + id), 0.4, false)
	w.position = Vector3(0, 1.62, -0.36)
	w.rotation.z = 0.7
	root.add_child(w)
	var glass := Art.sprite(Art.tex("weapon_jar"), 1.0, true)
	glass.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	glass.position.z = -0.3
	root.add_child(glass)
	var l := OmniLight3D.new()
	l.light_color = Color(Weapons.DATA[id]["color"])
	l.light_energy = 1.3
	l.omni_range = 3.0
	l.position = Vector3(0, 1.6, 0.8)
	root.add_child(l)
	jars.append({"pos": base, "id": id, "sprite": w, "light": l})


func _fountain(base: Vector3) -> void:
	var s := Art.sprite(Art.tex("fountain"), 0.9, true)
	s.position = base + Vector3(0, s.position.y, -0.5)
	game.level_root.add_child(s)
	var l := OmniLight3D.new()
	l.light_color = Color("#ffc84a")
	l.light_energy = 1.6
	l.omni_range = 3.5
	l.position = base + Vector3(0, 1.4, 0.8)
	game.level_root.add_child(l)
	fountains.append({"pos": base, "used": false, "sprite": s, "light": l})


# ---------------------------------------------------------------- Consultas

## Altura da rampa na célula c/r no ponto x, ou -1 se não for rampa.
func ramp_y(x: float, r: int) -> float:
	var c := int(floor(x))
	var ch: String = game._cell(c, r)
	if ch != "/" and ch != "%":
		return -1.0
	var a := c
	while game._cell(a - 1, r) == ch:
		a -= 1
	var b := c + 1
	while game._cell(b, r) == ch:
		b += 1
	var k := (x - a) / float(b - a)
	return float(game.H - r - 1) + (k if ch == "/" else 1.0 - k)


## Porta ou selo fechado neste ponto?
func blocked_at(p: Vector3) -> bool:
	for d in doors:
		if absf(p.x - d["x"]) < 0.4 and p.y > d["y"] and p.y < d["y"] + DOOR_H:
			return true
	for s in seals:
		if not s["open"] and absf(p.x - s["x"]) < 0.4 and p.y > s["y"] and p.y < s["y"] + SEAL_H:
			return true
	return false


func plank_at(p: Vector3) -> bool:
	for k in planks:
		if p.x > k["x0"] and p.x < k["x1"] and p.y <= k["y"] and p.y > k["y"] - 0.4:
			return true
	return false


func ladder_at(p: Vector3):
	for l in ladders:
		if absf(p.x - l["x"]) < 0.55 and p.y > l["y0"] - 0.15 and p.y < l["y1"] + 0.1:
			return l
	return null


# ---------------------------------------------------------------- Golpes

## Golpe do herói na área (cx±rx, cy±ry). Devolve true se acertou alguma peça.
func hit(cx: float, cy: float, rx: float, ry: float, power := 1) -> bool:
	var any := false
	for d in doors.duplicate():
		if absf(d["x"] - cx) < rx + 0.35 and absf(d["y"] + DOOR_H * 0.5 - cy) < ry + DOOR_H * 0.5:
			any = true
			_hit_door(d, power)
	for s in seals:
		if not s["open"] and absf(s["x"] - cx) < rx + 0.3 and cy > s["y"] - 0.5 and cy < s["y"] + SEAL_H:
			any = true
			_refuse(s)
	return any


func _hit_door(d: Dictionary, power: int) -> void:
	d["hp"] = int(d["hp"]) - power
	var at := Vector3(d["x"], d["y"] + 1.4, 0.8)
	var dir := signf(d["x"] - game.player.global_position.x)
	Fx.burst(game.level_root, at, Color("#c98a4a"), 14, 4.0, 0.4)
	Som.play("break", -4.0, 0.08, 0.7)
	if int(d["hp"]) > 0:
		(d["mat"] as StandardMaterial3D).albedo_texture = Art.tex("level_door_cracked")
		var h: Node3D = d["hinge"]
		var tw := h.create_tween()
		tw.tween_property(h, "position:x", dir * 0.16, 0.04)
		tw.tween_property(h, "position:x", 0.0, 0.14)
		return
	doors.erase(d)
	(d["body"] as Node).queue_free()
	(d["node"] as Node).queue_free()
	Som.play("break", 2.0, 0.05, 0.55)
	Som.play("hit_heavy", -4.0)
	game.shake = maxf(game.shake, 0.7)
	game.add_score(40)
	Fx.dust(game.level_root, Vector3(d["x"], d["y"] + 0.2, 0.6), 24, 5.0, Color("#bfa080"), 0.3)
	for i in 9:      # tábuas voando
		var p: MeshInstance3D = game._box(Vector3(d["x"], d["y"] + 0.4 + (i % 3) * 1.0, -1.4 + (i / 3) * 1.1), Vector3(0.16, 0.95, 0.34), mat_wood, false)
		var to := p.position + Vector3(dir * randf_range(2.0, 6.0), -p.position.y + d["y"] + 0.1, randf_range(-0.6, 0.6))
		var tw := p.create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "position:x", to.x, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(p, "position:y", to.y, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		tw.tween_property(p, "rotation", Vector3(randf() * 6.0, randf() * 6.0, PI * 0.5), 0.55)
		tw.chain().tween_property(p, "scale", Vector3.ONE * 0.01, 0.4).set_delay(2.0)
		tw.chain().tween_callback(p.queue_free)
	# quem estava atrás leva a porta na cara
	for e in game.enemies.duplicate():
		if is_instance_valid(e) and not e.dead and e.kind != "portal" and (e.global_position.x - d["x"]) * dir > 0.0 \
				and absf(e.global_position.x - d["x"]) < 3.5 and absf(e.global_position.y - d["y"]) < 2.5:
			e.take_hit(12, dir, true, false)
			if is_instance_valid(e) and not e.dead:
				e.parried(1.0)
	if "--autoplay" in OS.get_cmdline_user_args():
		print("PORTA quebrada x=%.1f" % d["x"])


func _left(s: Dictionary) -> int:
	var n := 0
	for e in s["foes"]:
		if is_instance_valid(e) and not e.dead:
			n += 1
	return n


func _refuse(s: Dictionary) -> void:
	(s["mat"] as ShaderMaterial).set_shader_parameter("hurt", 0.5)
	create_tween().tween_method(func(v: float): (s["mat"] as ShaderMaterial).set_shader_parameter("hurt", v), 0.5, 0.0, 0.3)
	if not s["told"]:
		s["told"] = true
		var n := _left(s)
		game.hud.toast("Selo da sombra: vença %s desta sala para passar." % ("o último vilão" if n == 1 else "os %d vilões" % n))


func _open(s: Dictionary) -> void:
	s["open"] = true
	(s["body"] as StaticBody3D).collision_layer = 0
	(s["label"] as Label3D).visible = false
	Som.play("portal_close", 0.0, 0.0, 1.2)
	game.shake = maxf(game.shake, 0.5)
	game.add_score(150)
	var node: Node3D = s["node"]
	Fx.burst(game.level_root, node.position + Vector3(0, 2.0, 0.6), Color("#b88cff"), 60, 6.0, 0.7)
	Fx.flash_light(game.level_root, node.position + Vector3(0, 2.0, 1.5), Color("#c9a8ff"), 7.0, 8.0, 0.4)
	var tw := node.create_tween()
	tw.tween_method(func(v: float): (s["mat"] as ShaderMaterial).set_shader_parameter("fade", v), 1.0, 0.0, 0.7)
	tw.tween_callback(node.queue_free)
	if "--autoplay" in OS.get_cmdline_user_args():
		print("SELO aberto x=%.1f" % s["x"])


# ---------------------------------------------------------------- A cada quadro

func _physics_process(delta: float) -> void:
	var pl = game.player
	if pl == null:
		return
	var feet: Vector3 = pl.global_position
	for k in planks:
		var on: bool = feet.y >= float(k["y"]) - 0.06 and pl.drop_t <= 0.0 and pl.ladder == null
		(k["body"] as StaticBody3D).collision_layer = WALKWAY | (WALKWAY_HERO if on else 0)
	for s in seals:
		if s["open"]:
			continue
		var n := _left(s)
		(s["label"] as Label3D).text = str(n)
		if n == 0:
			_open(s)
			continue
		var near := absf(feet.x - s["x"]) < 5.0
		if near and absf(feet.x - s["x"]) < 1.2:
			_refuse(s)
		# vilão que se perdeu longe da sala volta para onde nasceu: o selo nunca tranca a fase
		s["wait"] = float(s["wait"]) + delta if near else 0.0
		if float(s["wait"]) > 6.0:
			s["wait"] = 0.0
			for e in s["foes"]:
				if is_instance_valid(e) and not e.dead and (absf(e.global_position.x - s["x"]) > 20.0 or absf(e.global_position.y - e.home.y) > 5.0):
					e.global_position = e.home
	for f in fountains:
		if not f["used"] and absf(feet.x - f["pos"].x) < 0.9 and absf(feet.y - f["pos"].y) < 1.5 and game.state.flask < game.state.flask_max():
			f["used"] = true
			game.state.flask = game.state.flask_max()
			(f["sprite"] as Sprite3D).modulate = Color(0.5, 0.5, 0.62)
			(f["light"] as OmniLight3D).light_energy = 0.0
			Som.play("heal", -2.0)
			Fx.burst(game.level_root, f["pos"] + Vector3(0, 1.0, 0.4), Color("#ffd36b"), 40, 4.0, 0.7)
			game.hud.toast("Frasco cheio! Beba com R quando precisar.")


func _process(_delta: float) -> void:
	var pl = game.player
	if pl == null or pl.dead or game.game_over:
		_close_choice()
		return
	if choosing:
		_choose()
		return
	near_jar = null
	for j in jars:
		if j["id"] != "" and absf(pl.global_position.x - j["pos"].x) < 1.3 and absf(pl.global_position.y - j["pos"].y) < 1.6:
			near_jar = j
	game.hud.weapon_card(near_jar["id"] if near_jar != null else "")
	if near_jar != null and Input.is_action_just_pressed("interact") and not game.in_intro():
		choosing = true
		Engine.time_scale = 0.05
		Som.play("ui_confirm")
		game.hud.weapon_choice(near_jar["id"])


func _choose() -> void:
	Engine.time_scale = 0.05
	var slot := -1
	if Input.is_action_just_pressed("attack"):
		slot = 0
	elif Input.is_action_just_pressed("bolt"):
		slot = 1
	elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("move_down"):
		Som.play("ui_back")
		_close_choice()
		return
	if slot >= 0:
		take(near_jar, slot)
		_close_choice()


func _close_choice() -> void:
	if choosing:
		choosing = false
		Engine.time_scale = 1.0
		game.player.input_lock = 0.15
		game.hud.weapon_choice("")
	game.hud.weapon_card("")


## Guarda a arma da redoma no espaço `slot`; a que estava lá fica na redoma.
func take(j: Dictionary, slot: int) -> void:
	var new_id: String = j["id"]
	var old: String = game.state.set_weapon(slot, new_id)
	j["id"] = old
	(j["sprite"] as Sprite3D).texture = Art.tex("icon_w_" + old)
	(j["light"] as OmniLight3D).light_color = Color(Weapons.DATA[old]["color"])
	Som.play("relic")
	Fx.burst(game.level_root, j["pos"] + Vector3(0, 1.6, 0.4), Color(Weapons.DATA[new_id]["color"]), 40, 5.0, 0.6)
	game.hud.toast("%s na tecla %s" % [Weapons.DATA[new_id]["name"], ["J", "K"][slot]])
	game.hud.refresh_weapons()
	if "--autoplay" in OS.get_cmdline_user_args():
		print("ARMA q=%d %s no espaço %d (saiu %s)" % [Engine.get_frames_drawn(), new_id, slot + 1, old])
