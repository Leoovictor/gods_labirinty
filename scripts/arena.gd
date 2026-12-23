extends Node3D
## ARENA DO CHEFE: cena de chegada (câmera), ambientação por chefe e miniplataformas.
##   Cena: portão fecha → câmera corre até o chefe, que ruge → mostra o deus preso → volta para o herói e a luta começa.
##         J, Espaço ou Enter pulam. Ao tentar de novo o mesmo chefe, a cena é curta.
##   Luta: a câmera enquadra herói e chefe e se afasta quando eles se separam.
##   Miniplataformas: dá para subir por baixo; o chefe passa por elas (camada 8). Racham com o herói parado em cima e voltam.

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const Data = preload("res://scripts/data.gd")

const WIDTH := 30.0
## Luz e clima de cada chefe: ambiente, névoa, luar e partículas.
const THEMES := {
	"jarl": {"ambient": "#6a58a8", "fog": "#2c1a4a", "moon": "#a890ff", "weather": "mist"},
	"volva": {"ambient": "#4f8fa8", "fog": "#123646", "moon": "#9ff0ff", "weather": "snow"},
	"hati": {"ambient": "#6f82b8", "fog": "#1c2748", "moon": "#dfe8ff", "weather": "dust"},
	"thrym": {"ambient": "#6a6a86", "fog": "#30281c", "moon": "#ffe7a0", "weather": "storm"},
}
## Miniplataformas: uma em cada canto da arena, longe do caminho do chefe (x a partir da entrada, altura acima do chão;
## o pulo simples sobe ~3.3).
const PLATFORMS := [Vector2(2.3, 2.4), Vector2(29.0, 2.4)]
const PLAT_W := 1.4
const STAND_MAX := 1.8         # tempo parado em cima até rachar
const RESPAWN := 4.0

static var seen := {}          # chefes já apresentados nesta sessão (cena curta na próxima vez)

var game
var bid := ""
var color := Color.WHITE
var theme: Dictionary
var x0 := 0.0
var floor_y := 2.0
var intro := false
var fighting := false
var intro_t := 0.0
var short := false
var roared := false
var pleaded := false
var plats: Array = []          # {"node", "body", "mat", "x", "top", "state", "t"}
var weather: GPUParticles3D
var base := {}                 # luz do labirinto antes da arena
var bolt_t := 3.0
var raged := false
var hush := false              # chefe caído: escuridão e silêncio até a segunda forma


func setup(g) -> void:
	game = g
	process_physics_priority = -50       # liga/desliga as plataformas antes de o herói se mover
	bid = g.phase_info["boss"]
	color = Color(Data.BOSSES[bid]["color"])
	theme = THEMES[bid]
	x0 = float(g.final_col)
	floor_y = g._floor_below(g.final_col + 2, g.H - 3)
	_build_backdrop()
	for p in PLATFORMS:
		_make_platform(x0 + p.x, floor_y + p.y)


# ---------------------------------------------------------------- Cenário

func _build_backdrop() -> void:
	var tex := "arena_" + bid
	if ResourceLoader.exists("res://assets/%s.png" % tex):
		var t := Art.tex(tex)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_texture = t
		m.albedo_color = Color(0.8, 0.8, 0.85)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		var q := QuadMesh.new()
		var w := WIDTH + 3.0
		q.size = Vector2(w, w * t.get_height() / t.get_width())
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(x0 + WIDTH * 0.5 + 0.5, 1.7 - q.size.y * 0.2 + q.size.y * 0.5, -4.62)      # o quinto de baixo é muro
		add_child(mi)
	# friso de runas aceso na beirada do piso
	for i in 10:
		var r := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(1.1, 0.05, 0.05)
		r.mesh = b
		r.material_override = Fx.glow_mat(color, 1.3)
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.position = Vector3(x0 + 2.0 + i * 3.0, floor_y - 0.28, 1.53)
		add_child(r)
	weather = _make_weather()
	weather.emitting = false
	add_child(weather)


func _make_weather() -> GPUParticles3D:
	var center := Vector3(x0 + WIDTH * 0.5, floor_y + 4.0, 0.0)
	var ext := Vector3(WIDTH * 0.5, 4.5, 2.5)
	var p: GPUParticles3D
	match String(theme["weather"]):
		"snow":
			p = Fx.embers(Color("#dff8ff"), 220, Vector3(ext.x, 0.5, ext.z), 6.0, 1.6, 1.6)
			var pm: ParticleProcessMaterial = p.process_material
			pm.direction = Vector3(-0.35, -1.0, 0.0)
			pm.spread = 18.0
			pm.gravity = Vector3(-0.1, -0.15, 0.0)
			center.y = floor_y + 8.5
		"storm":
			p = Fx.embers(color, 130, ext, 2.2, 2.4, 2.6)
			(p.process_material as ParticleProcessMaterial).direction = Vector3(-1.0, 0.25, 0.0)
		"dust":
			p = Fx.embers(Color("#e8efff"), 120, ext, 7.0, 0.35, 1.5)
		_:
			p = Fx.embers(color, 150, Vector3(ext.x, 1.5, ext.z), 5.0, 0.8, 1.7)
			center.y = floor_y + 1.0
	p.position = center
	p.visibility_aabb = AABB(Vector3(-ext.x - 6.0, -12.0, -6.0), Vector3(WIDTH + 12.0, 24.0, 12.0))
	return p


## A luz do labirinto dá lugar à do chefe (ou volta, dourada, quando ele cai).
func _tint(ambient: Color, energy: float, fog: Color, density: float, moon: Color, moon_e: float, torch: Color, time: float) -> void:
	var env: Environment = game.env
	var tw := create_tween().set_parallel(true)
	tw.tween_property(env, "ambient_light_color", ambient, time)
	tw.tween_property(env, "ambient_light_energy", energy, time)
	tw.tween_property(env, "fog_light_color", fog, time)
	tw.tween_property(env, "fog_density", density, time)
	tw.tween_property(game.moon, "light_color", moon, time)
	tw.tween_property(game.moon, "light_energy", moon_e, time)
	for t in game.torches:
		var l: OmniLight3D = t["light"]
		if l.global_position.x > x0:
			tw.tween_property(l, "light_color", torch, time)
			(t["flame"] as MeshInstance3D).material_override = Fx.glow_mat(torch, 3.0, true)


# ---------------------------------------------------------------- Cena de chegada

func begin() -> void:
	intro = true
	intro_t = 0.0
	short = seen.has(bid)
	seen[bid] = true
	weather.emitting = true
	_tint(Color(theme["ambient"]), 0.52, Color(theme["fog"]), 0.02, Color(theme["moon"]), 0.55, color, 1.4)
	for i in plats.size():
		_raise(plats[i], 0.5 + i * 0.25)
	Som.music("boss", 0.6)
	game.hud.cinema(true)
	if "--bosslog" in OS.get_cmdline_user_args():
		print("ARENA cena %s %s" % [bid, "curta" if short else "completa"])


func _times() -> Array:           # [começa o chefe, começa o deus, volta, fim]
	return [0.25, 1.7, 1.7, 2.1] if short else [0.55, 2.9, 4.3, 4.9]


func _process(delta: float) -> void:
	if intro:
		_run_intro(delta)
	if fighting and game.boss != null and is_instance_valid(game.boss) and not game.boss.dead:
		if game.boss.raged and not raged and not hush:
			raged = true
			_tint(Color(theme["ambient"]).lerp(Color("#ff4a4a"), 0.3), 0.7, Color(theme["fog"]).lerp(Color("#5a1020"), 0.45), 0.026,
				Color(theme["moon"]).lerp(Color("#ff8080"), 0.35), 0.7, color.lerp(Color("#ff5a3a"), 0.4), 0.8)
			weather.speed_scale = 1.8
	elif fighting:
		fighting = false                 # chefe caiu: amanhece dentro da arena
		weather.speed_scale = 0.6
		_tint(Color("#a08a68"), 0.65, Color("#3a2c30"), 0.012, Color("#ffe2b0"), 0.6, Color("#ffc46b"), 2.0)
	if theme["weather"] == "storm" and (intro or fighting):
		bolt_t -= delta
		if bolt_t <= 0.0:
			bolt_t = randf_range(2.5, 6.0) * (0.6 if raged else 1.0)
			var at := Vector3(x0 + randf_range(4.0, WIDTH - 3.0), floor_y + 7.0, -3.4)
			Fx.flash_light(self, at, Color("#fff0b0"), 7.0, 16.0, 0.35)
			Som.play("bolt", -18.0, 0.1, 0.45)


func _run_intro(delta: float) -> void:
	intro_t += delta
	var tm := _times()
	var b = game.boss
	var auto: bool = "--autoplay" in OS.get_cmdline_user_args() and not "--skipintro" in OS.get_cmdline_user_args()
	if intro_t > 0.4 and not auto:
		for a in ["attack", "jump", "skip"]:
			if Input.is_action_just_pressed(a):
				intro_t = maxf(intro_t, float(tm[3]))
	if not roared and intro_t >= float(tm[0]) + 0.5:
		roared = true
		var info: Dictionary = Data.BOSSES[bid]
		Som.play("boss_roar")
		game.shake = maxf(game.shake, 0.8)
		game.hud.boss_card(String(info["name"]).to_upper(), info["title"], color)
		if b != null and is_instance_valid(b):
			b.roar_t = 0.9
			var at: Vector3 = b.global_position + Vector3(0, b.half.y * 1.2, 0.4)
			Fx.burst(game.level_root, at, color, 50, 7.0, 0.7)
			Fx.flash_light(game.level_root, at + Vector3(0, 0, 1.0), color, 6.0, 7.0, 0.5)
	if not pleaded and (intro_t >= float(tm[1]) or intro_t >= float(tm[3])):
		pleaded = true
		game.hud.boss_card_out()
		game.hud.say_lines(game._lines(Data.GODS[game.god_id]["plea"]))
	if intro_t >= float(tm[3]):
		_end_intro()


func _end_intro() -> void:
	intro = false
	fighting = true
	game.hud.cinema(false)
	game.boss_visible = true
	if game.boss != null and is_instance_valid(game.boss):
		game.boss.aggro = true
	if "--bosslog" in OS.get_cmdline_user_args():
		print("ARENA luta começou t=%.2f" % intro_t)


## Para onde a câmera olha: {x, y, dist, yaw, rate}. Vazio = câmera normal.
func shot() -> Dictionary:
	var p: Vector3 = game.player.global_position
	var b = game.boss
	var alive: bool = b != null and is_instance_valid(b) and not b.dead
	if intro:
		var tm := _times()
		if intro_t < float(tm[0]) or not alive:
			return {"x": p.x + 1.0, "y": p.y + 1.7, "dist": 11.0, "yaw": 0.0, "rate": 4.0}
		if intro_t < float(tm[1]):
			# chega perto e gira devagar em volta do chefe
			var k: float = (intro_t - float(tm[0])) / (float(tm[1]) - float(tm[0]))
			return {"x": b.global_position.x, "y": b.global_position.y + b.half.y * 1.05, "dist": 6.3 + b.half.y * 2.0,
				"yaw": lerpf(-0.32, 0.22, k), "rate": 5.5}
		if intro_t < float(tm[2]):
			var g: Vector3 = game.god_pivot.global_position
			return {"x": g.x, "y": g.y + 1.2, "dist": 8.5, "yaw": 0.18, "rate": 5.0}
		return _duel(p, b.global_position, 4.5)
	if fighting and alive and b.reborn_t >= 0.0:
		return {"x": lerpf(b.global_position.x, p.x, 0.25), "y": floor_y + b.half.y * 1.1 + 0.4, "dist": 8.5 + b.half.y * 1.6, "yaw": 0.0, "rate": 2.6}
	if fighting and alive:
		return _duel(p, b.global_position, 3.5)
	return {}


func _duel(p: Vector3, b: Vector3, rate: float) -> Dictionary:
	var dx := b.x - p.x
	return {"x": p.x + clampf(dx, -22.0, 22.0) * 0.35, "y": maxf(p.y * 0.4 + floor_y * 0.6, floor_y) + 2.3,
		"dist": 14.0 + clampf((absf(dx) - 7.0) * 0.32, 0.0, 3.8), "yaw": 0.0, "rate": rate}


## O chefe caiu... a luz some da arena.
func boss_fell() -> void:
	hush = true
	raged = true
	weather.speed_scale = 0.15
	_tint(Color("#1c1a30"), 0.35, Color("#05040c"), 0.045, Color("#404060"), 0.2, Color("#30284a"), 0.7)


## ...e volta na cor da segunda forma.
func boss_reborn(col: Color) -> void:
	hush = false
	color = col
	weather.speed_scale = 2.6
	_tint(col.lerp(Color("#5a2050"), 0.45), 0.72, col.lerp(Color("#180818"), 0.75), 0.026, col.lerp(Color.WHITE, 0.3), 0.85, col, 0.35)


# ---------------------------------------------------------------- Miniplataformas

func _make_platform(x: float, top: float) -> void:
	var n := Node3D.new()
	n.position = Vector3(x, top, 0.0)
	n.visible = false
	add_child(n)
	var slab := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(PLAT_W, 0.24, 1.0)      # desenhada atrás do plano da luta: nunca tapa o chefe
	slab.mesh = bm
	slab.material_override = game.mat_marble
	slab.position = Vector3(0, -0.12, -0.56)
	n.add_child(slab)
	var rim := MeshInstance3D.new()
	var rb := BoxMesh.new()
	rb.size = Vector3(PLAT_W * 0.7, 0.1, 0.7)
	rim.mesh = rb
	rim.material_override = game.mat_bronze
	rim.position = Vector3(0, -0.29, -0.56)
	n.add_child(rim)
	var glow := MeshInstance3D.new()
	var gb := BoxMesh.new()
	gb.size = Vector3(PLAT_W * 0.86, 0.07, 0.04)
	glow.mesh = gb
	var mat := Fx.glow_mat(color, 2.0)
	glow.material_override = mat
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.position = Vector3(0, -0.12, -0.05)
	n.add_child(glow)
	var body := StaticBody3D.new()
	body.collision_layer = 0
	body.position = Vector3(x, top - 0.13, 0.0)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(PLAT_W, 0.26, 1.5)
	cs.shape = bs
	body.add_child(cs)
	add_child(body)
	plats.append({"node": n, "body": body, "mat": mat, "x": x, "top": top, "state": "off", "t": 0.0})


func _raise(pl: Dictionary, delay: float) -> void:
	pl["state"] = "rising"
	pl["t"] = 0.0
	var n: Node3D = pl["node"]
	var tw := n.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func():
		n.visible = true
		n.position = Vector3(pl["x"], float(pl["top"]) - 1.6, 0.0)
		n.scale = Vector3(0.05, 1.0, 1.0)
		Fx.burst(game.level_root, Vector3(pl["x"], float(pl["top"]) - 0.4, 0.5), color, 16, 3.0, 0.5))
	tw.tween_property(n, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(n, "position:y", float(pl["top"]), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): pl["state"] = "ready")


func _physics_process(delta: float) -> void:
	var p = game.player
	if p == null:
		return
	var pos: Vector3 = p.global_position
	for pl in plats:
		var body: StaticBody3D = pl["body"]
		var top: float = pl["top"]
		var n: Node3D = pl["node"]
		match String(pl["state"]):
			"ready":
				# só é sólida para quem está acima e descendo: dá para subir por baixo
				body.collision_layer = 8 if pos.y >= top - 0.06 and p.velocity.y <= 0.1 else 0
				var on: bool = p.is_on_floor() and absf(pos.x - float(pl["x"])) < PLAT_W * 0.5 + p.half.x and absf(pos.y - top) < 0.12
				pl["t"] = float(pl["t"]) + delta if on else maxf(0.0, float(pl["t"]) - delta * 1.5)
				var k := clampf((float(pl["t"]) - STAND_MAX * 0.45) / (STAND_MAX * 0.55), 0.0, 1.0)
				n.position.x = float(pl["x"]) + sin(game.time * 55.0) * 0.05 * k
				(pl["mat"] as ShaderMaterial).set_shader_parameter("energy", 2.0 + k * 3.0 * absf(sin(game.time * 14.0)))
				if float(pl["t"]) >= STAND_MAX and fighting:
					_crumble(pl)
			"gone":
				body.collision_layer = 0
				pl["t"] = float(pl["t"]) - delta
				if float(pl["t"]) <= 0.0:
					_raise(pl, 0.0)
			_:
				body.collision_layer = 0


func _crumble(pl: Dictionary) -> void:
	pl["state"] = "gone"
	pl["t"] = RESPAWN
	(pl["body"] as StaticBody3D).collision_layer = 0
	var n: Node3D = pl["node"]
	Som.play("break", -4.0, 0.1, 0.8)
	Fx.dust(game.level_root, n.position + Vector3(0, -0.1, 0.4), 18, 4.0, Color("#d9d2c0"), 0.2)
	Fx.burst(game.level_root, n.position, color, 20, 4.0, 0.4)
	var tw := n.create_tween()
	tw.tween_property(n, "position:y", floor_y - 0.4, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(n, "scale", Vector3(0.6, 1.0, 1.0), 0.35)
	tw.tween_callback(func(): n.visible = false)
	if "--bosslog" in OS.get_cmdline_user_args():
		print("ARENA plataforma rachou x=%.1f" % float(pl["x"]))
