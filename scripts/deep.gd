extends Node3D
## RAÍZES DO MUNDO · fase toda em 3D. Depois do chefe da Mata dos Ecos, um tentáculo puxa o herói por um portal até a
## floresta subterrânea (main.gd, _abduct). Aqui quase não há vilões: o desafio são os pulos.
## O percurso é uma lista de plataformas (_build_route): cada uma nasce a partir da anterior, com vão, altura e curva.
## Para mudar a fase, mexa só em _build_route().
##   _add(tipo, raio, vão, altura, curva em graus, opções)
## Testar: godot --path . deep.tscn -- --deep     (com --autoplay o piloto automático joga)

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const Data = preload("res://scripts/data.gd")
const Ui = preload("res://scripts/ui.gd")
const DM = preload("res://scripts/deep_mesh.gd")
const Hero = preload("res://scripts/deep_hero.gd")
const Hud = preload("res://scripts/deep_hud.gd")
const Tentacle3D = preload("res://scripts/tentacle3d.gd")

const FALL_COST := 0.15            # cair tira 15% da saúde e volta ao último totem
const SLAM_CYCLE := 3.8
const CAM_DIST := 9.0
const CAM_UP := 4.6
const REWARD := 60

var state
var player
var hud
var camera: Camera3D
var cam_yaw := 0.0
var cam_user := 0.0                # giro que o jogador soma à câmera (Q/E ou alavanca direita)
var cam_user_t := 0.0
var cam_focus := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var time := 0.0
var play_time := 0.0
var shake := 0.0

var route: Array = []              # plataformas do caminho, na ordem
var extras: Array = []             # plataformas fora do caminho (sementes douradas)
var heading := 0.0
var cur := 0                       # plataforma do caminho em que o herói pisou por último
var best := 0
var checkpoint := 0
var orbs: Array = []
var orb_count := 0
var orb_total := 0
var seeds := 0
var foes: Array = []
var spikes: Array = []             # estalactites que caem
var slams: Array = []              # tentáculos das pontes
var portal: Node3D
var portal_sprite: Sprite3D
var portal_frames: Array
var backdrop: MeshInstance3D
var mist: MeshInstance3D
var motes: GPUParticles3D
var busy := false                  # caindo/entrando/saindo: ignora novos eventos
var finished := false
var falls := 0
var section := ""
var lights := 0


func _ready() -> void:
	state = get_node("/root/RunState")
	if state.pending_deep.is_empty():
		state.pending_deep = {"god": "curupira"}      # aberta direto, para testar
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hero=") and Data.HEROES.has(a.substr(7)):
			state.hero = a.substr(7)
	state.lives = state.max_lives()
	rng.seed = 21
	Engine.time_scale = 1.0
	_build_env()
	_build_route()
	_build_scenery()
	player = Hero.new()
	add_child(player)
	player.setup(self, route[0]["base"] + Vector3(0, 9.0, 0))
	cam_yaw = 0.0
	cam_focus = route[0]["base"] + Vector3(0, 3.0, 0)
	hud = Hud.new()
	add_child(hud)
	hud.setup(self)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			checkpoint = clampi(int(a.substr(5)), 0, route.size() - 1)
			cur = checkpoint
			best = cur
			player.position = _top(checkpoint) + Vector3(0, 1.0, 0)
			cam_yaw = _yaw_for(player.position)
			cam_focus = player.position
	if "--autoplay" in OS.get_cmdline_user_args():
		var bot = load("res://scripts/deep_bot.gd").new()
		bot.game = self
		add_child(bot)
	Som.music("deep", 1.5)
	_arrive()


func _arrive() -> void:
	busy = true
	Som.play("portal_close")
	var p: Vector3 = player.position + Vector3(0, 1.0, 0)
	Fx.flash_light(self, p, Color("#9a6bff"), 6.0, 12.0, 0.8)
	Fx.burst(self, p, Color("#9a6bff"), 60, 6.0, 0.9)
	player.frozen = false
	hud.banner("RAÍZES DO MUNDO", "A floresta debaixo da floresta")
	await get_tree().create_timer(1.2).timeout
	busy = false
	hud.tip("WASD ou setas: andar   ·   Espaço: pular   ·   L: dash   ·   Q / E: girar a câmera", 7.0)
	hud.say("narrador", "O poço quase não alcança este lugar. São as raízes que seguram o mundo. Suba: a saída fica no topo da árvore mais velha.")


# ================================================================ Ambiente

func _build_env() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0c4a52")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#5fb0b4")
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.95
	env.ssao_enabled = true
	env.ssao_intensity = 1.5
	env.fog_enabled = true
	env.fog_light_color = Color("#11626a")
	env.fog_density = 0.011
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#bff5e6")
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	sun.rotation_degrees = Vector3(-68, -30, 0)
	add_child(sun)
	camera = Camera3D.new()
	camera.fov = 52.0
	camera.near = 0.1
	camera.far = 260.0
	var at := CameraAttributesPractical.new()
	at.dof_blur_far_enabled = true
	at.dof_blur_far_distance = 38.0
	at.dof_blur_far_transition = 25.0
	at.dof_blur_amount = 0.02
	camera.attributes = at
	add_child(camera)
	camera.current = true

	# Paisagem distante: um cilindro com a pintura espelhada, que acompanha o herói (parece infinita).
	var cyl := CylinderMesh.new()
	cyl.top_radius = 120.0
	cyl.bottom_radius = 120.0
	cyl.height = 141.0
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.radial_segments = 48
	var bm := ShaderMaterial.new()
	bm.shader = Shader.new()
	bm.shader.code = "shader_type spatial;\nrender_mode unshaded, cull_front, fog_disabled, shadows_disabled;\nuniform sampler2D tex : source_color, filter_nearest;\nvoid fragment(){ float u = abs(fract(UV.x * 1.5) * 2.0 - 1.0); vec3 c = texture(tex, vec2(u, UV.y)).rgb; ALBEDO = c * 0.72; }"
	bm.set_shader_parameter("tex", Art.tex("deep_backdrop"))
	backdrop = DM.instance(cyl, bm, false)
	backdrop.extra_cull_margin = 200.0
	add_child(backdrop)
	# Névoa do abismo
	var pl := PlaneMesh.new()
	pl.size = Vector2(300, 300)
	var mm := ShaderMaterial.new()
	mm.shader = Shader.new()
	mm.shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
varying vec3 w;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float n(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	vec2 p = floor(w.xz * 3.0) / 3.0;
	float v = n(p * 0.16 + TIME * 0.05) * 0.6 + n(p * 0.45 - TIME * 0.08) * 0.4;
	v = floor(v * 6.0) / 6.0;
	ALBEDO = mix(vec3(0.006, 0.05, 0.075), vec3(0.02, 0.17, 0.2), v);
	ALPHA = 0.93;
}"""
	pl.material = mm
	mist = MeshInstance3D.new()
	mist.mesh = pl
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mist)
	motes = Fx.embers(Color("#8dffe0"), 110, Vector3(16, 8, 16), 6.0, 0.5, 2.0)
	motes.local_coords = false
	add_child(motes)


# ================================================================ Percurso

func _dir(h: float) -> Vector3:
	return Vector3(-sin(h), 0, -cos(h))


func _top(i: int) -> Vector3:
	return route[i]["node"].position


func _add(kind: String, r: float, gap: float, dy: float, turn := 0.0, o := {}) -> Dictionary:
	heading += deg_to_rad(turn)
	var pos := Vector3.ZERO
	if not route.is_empty():
		var prev: Dictionary = route.back()
		pos = prev["base"] + _dir(heading) * (float(prev["r"]) + gap + r) + Vector3(0, dy, 0)
	var p := _platform(kind, r, pos, heading, o)
	p["index"] = route.size()
	p["node"].set_meta("route", route.size())
	# frutos de luz mostram o arco do pulo
	if not route.is_empty() and not o.get("bare", false):
		var a: Dictionary = route.back()
		for k in ([0.5] if gap < 2.6 else [0.35, 0.65]):
			var q: Vector3 = (a["base"] as Vector3).lerp(pos, k)
			q.y = maxf(a["base"].y, pos.y) + 1.3 + (3.0 if a["kind"] == "bounce" else 0.0)
			_orb(q)
	route.append(p)
	return p


## Cria uma plataforma. Tipos: isle (rocha com musgo), root (madeira), slab (ponte de pedra), move (vai e vem),
## crumble (racha e cai), bounce (cogumelo que lança para cima).
func _platform(kind: String, r: float, pos: Vector3, h: float, o: Dictionary) -> Dictionary:
	var moving: bool = kind == "move"
	var node: PhysicsBody3D = AnimatableBody3D.new() if moving else StaticBody3D.new()
	node.collision_layer = 1
	node.collision_mask = 0
	node.position = pos
	add_child(node)
	var vis := Node3D.new()
	node.add_child(vis)
	var seed_n := route.size() * 7 + extras.size() * 131 + 3
	var off := Vector3(pos.x, pos.y, pos.z) + Vector3(100, 100, 100)
	var cs := CollisionShape3D.new()
	var mats: Array = []
	if kind == "bounce":
		var cap := DM.lathe([Vector2(0, 0.0), Vector2(r * 0.7, -0.05), Vector2(r, -0.35), Vector2(r * 1.02, -0.6), Vector2(r * 0.5, -0.5), Vector2(0.4, -0.45)], 14)
		var cm := DM.mat("deep_cap", "deep_cap", 0.0, 0.0, off)
		cm.set_shader_parameter("glow", 0.55)
		vis.add_child(DM.instance(cap["mesh"], cm))
		mats.append(cm)
		var stalk := DM.lathe([Vector2(0.45, -0.4), Vector2(0.55, -2.0), Vector2(0.8, -5.0), Vector2(1.2, -16.0)], 8, 0.05, seed_n)
		var sm := DM.mat("deep_cap", "deep_cap", 0.0, 0.0, off)
		sm.set_shader_parameter("tint", Color(0.9, 1.0, 0.95))
		vis.add_child(DM.instance(stalk["mesh"], sm))
		var cyl := CylinderShape3D.new()
		cyl.radius = r
		cyl.height = 0.5
		cs.shape = cyl
		cs.position.y = -0.25
		_light(vis, Vector3(0, 1.0, 0), Color("#4fe8e0"), 1.6, 6.0)
	elif kind == "slab" or kind == "crumble" or kind == "move":
		# laje de pedra entalhada (r = metade do comprimento; "w" = metade da largura)
		var w: float = o.get("w", r)
		var th := 0.5 if kind != "slab" else 0.8
		var box := BoxMesh.new()
		box.size = Vector3(w * 2.0, th, r * 2.0)
		var m := DM.mat("deep_slab", "deep_bark" if kind == "move" else "deep_rock", th * 0.5, 0.28 if kind == "slab" else 0.0, off)
		if kind == "move":
			m = DM.mat("deep_slab", "deep_bark", th * 0.5, 0.0, off)
			m.set_shader_parameter("tint", Color(1.15, 1.1, 0.95))
		elif kind == "crumble":
			m.set_shader_parameter("tint", Color(1.25, 1.0, 0.85))
		var mi := DM.instance(box, m)
		mi.position.y = -th * 0.5
		vis.add_child(mi)
		mats.append(m)
		var bs := BoxShape3D.new()
		bs.size = box.size
		cs.shape = bs
		cs.position.y = -th * 0.5
		node.rotation.y = h
		if kind == "move":
			# asas de luz embaixo: esta se mexe
			for s in [-1.0, 1.0]:
				var gl := BoxMesh.new()
				gl.size = Vector3(0.12, 0.12, r * 1.7)
				var gi := DM.instance(gl, Fx.glow_mat(Color("#ffd36b"), 1.6), false)
				gi.position = Vector3(s * w * 0.8, -th - 0.05, 0)
				vis.add_child(gi)
	else:
		var depth: float = o.get("depth", r * 1.5 + 1.0)
		var isle := DM.lathe([Vector2(0, 0), Vector2(r, 0), Vector2(r * 1.03, -0.35), Vector2(r * 0.82, -depth * 0.4), Vector2(r * 0.45, -depth * 0.75), Vector2(0.15, -depth)],
			clampi(int(8 + r * 2), 10, 20), 0.09, seed_n)
		var im := DM.mat("deep_moss", "deep_rock" if kind == "isle" else "deep_bark", 0.0, 0.6, off)
		vis.add_child(DM.instance(isle["mesh"], im))
		mats.append(im)
		var pts := PackedVector3Array()
		for k in [1, 2, 3]:
			pts.append_array(isle["rings"][k])
		var cv := ConvexPolygonShape3D.new()
		cv.points = pts
		cs.shape = cv
		_decorate(vis, r, o)
	node.add_child(cs)
	return {"kind": kind, "r": r, "node": node, "vis": vis, "shape": cs, "mats": mats, "base": pos, "h": h, "index": -1,
		"axis": o.get("axis", Vector3.ZERO), "amp": o.get("amp", 0.0), "rate": o.get("rate", 1.1), "ph": o.get("ph", 0.0),
		"power": o.get("power", 22.0), "t": 0.0, "state": "ready", "cp": o.get("cp", false), "section": o.get("section", ""), "tip": o.get("tip", "")}


func _light(parent: Node3D, pos: Vector3, c: Color, e: float, rad: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = e
	l.omni_range = rad
	l.position = pos
	l.distance_fade_enabled = true
	l.distance_fade_begin = 40.0
	l.distance_fade_length = 12.0
	parent.add_child(l)


## Planta que gira para a câmera (só no eixo vertical).
func _plant(parent: Node3D, what: String, pos: Vector3, s := 1.0, glow := 0.0) -> Sprite3D:
	var sp := Art.sprite(Art.tex("deep_" + what), s, glow <= 0.0)
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.position += pos
	sp.flip_h = rng.randf() < 0.5
	if glow > 0.0:
		sp.modulate = Color(glow, glow, glow)
	parent.add_child(sp)
	return sp


## Plantas na beirada das ilhas, deixando livre o meio e os lados por onde se passa.
func _decorate(vis: Node3D, r: float, o: Dictionary) -> void:
	if o.get("cp", false):
		var side := _dir(heading + PI * 0.5) * (r * 0.62)
		var tot := _plant(vis, "totem", side, 0.62)
		vis.set_meta("totem", tot)
		var l := OmniLight3D.new()
		l.light_color = Color("#6ff0e0")
		l.light_energy = 0.6
		l.omni_range = 5.0
		l.position = side + Vector3(0, 1.6, 0) + _dir(heading) * -0.6
		vis.add_child(l)
		vis.set_meta("light", l)
	if r < 2.0:
		return
	var n := int(r * 2.2)
	for i in n:
		var a := heading + PI * 0.5 + rng.randf_range(-0.75, 0.75) + (PI if i % 2 == 0 else 0.0)
		var p := _dir(a) * r * rng.randf_range(0.82, 0.93)
		var what: String = ["fern", "leaves", "shroom_blue", "sprouts", "shroom_green", "crystal", "fern", "bromelia"][rng.randi() % 8]
		var lit: bool = what in ["shroom_blue", "sprouts", "shroom_green", "crystal", "bromelia"]
		_plant(vis, what, p, rng.randf_range(0.35, 0.6), 0.95 if lit else 0.0)
		if lit and lights < 34 and rng.randf() < 0.6:
			lights += 1
			_light(vis, p * 0.9 + Vector3(0, 1.0, 0), {"shroom_blue": Color("#4f9dff"), "bromelia": Color("#ff9a5a"), "shroom_green": Color("#a6ff5a")}.get(what, Color("#5ff0dc")), 1.3, 5.0)


func _build_route() -> void:
	var z := Vector3(0, 0, 1)
	var x := Vector3(1, 0, 0)
	# 1 · Chegada: pulos simples
	_add("isle", 5.5, 0, 0, 0, {"cp": true, "section": "Jardim das Raízes"})
	_add("isle", 1.9, 2.2, 0.3)
	_add("isle", 1.7, 2.7, 0.6, 14)
	_add("root", 1.7, 3.0, 0.7, -24)
	_add("isle", 1.6, 3.0, 0.5, -10)
	_add("isle", 4.0, 3.0, 0.2, 10, {"cp": true, "section": "Troncos Vivos", "tip": "As lajes com luz dourada se mexem: espere a hora e pule."})
	_foe(route.back(), 1.7)
	_seed_isle(1, 95.0, 3.0, 1.2)
	# 2 · Lajes que se mexem
	_add("move", 1.8, 3.0, 0.2, 0, {"axis": x, "amp": 2.2, "rate": 1.0})
	_add("root", 1.6, 3.0, 0.3)
	_add("move", 1.8, 3.6, 0.4, 25, {"axis": z, "amp": 1.7, "rate": 1.1})
	_add("move", 1.8, 3.8, 1.0, 12, {"axis": Vector3.UP, "amp": 1.5, "rate": 1.2})
	_add("move", 1.7, 2.8, 1.0, 0, {"axis": x, "amp": 2.4, "rate": 1.25, "ph": 1.5})
	_add("isle", 4.2, 3.0, 0.4, 10, {"cp": true, "section": "Salão dos Cogumelos", "tip": "Caia em cima dos cogumelos turquesa: eles lançam você bem alto."})
	_foe(route.back(), 2.0)
	# 3 · Cogumelos saltadores
	_add("bounce", 1.7, 2.0, -0.6)
	_add("root", 2.1, 1.8, 4.8)
	_add("bounce", 1.6, 2.2, -0.4, 35)
	_add("bounce", 1.6, 2.6, 2.6, 10)
	_seed_isle(1, -80.0, 2.4, 3.6)
	_add("root", 2.0, 1.8, 4.8, 20)
	_add("isle", 4.0, 2.8, -1.2, 0, {"cp": true, "section": "Túnel das Lajes Partidas", "tip": "As lajes rosadas racham quando você pisa. Não pare! E olho na sombra das estalactites."})
	# 4 · Túnel subterrâneo: lajes que caem e estalactites
	_add("crumble", 1.6, 2.4, -0.6)
	_add("crumble", 1.5, 2.5, -0.7, 10)
	_add("isle", 2.4, 2.6, -0.5, 10)
	_spike(route.back(), 0.0)
	_add("crumble", 1.5, 2.6, -0.6, 14)
	_add("crumble", 1.5, 2.7, 0.4, 8)
	_add("crumble", 1.5, 2.7, 0.5)
	_add("isle", 2.4, 2.6, 0.2, -12)
	_spike(route.back(), 1.2)
	_add("isle", 4.2, 2.8, 0.3, 0, {"cp": true, "section": "Pontes da Sombra", "tip": "O tentáculo se ergue e a ponte brilha vermelho: espere ele bater e passe."})
	_foe(route.back(), 2.0)
	# 5 · Pontes com tentáculos
	_add("slab", 4.2, 2.0, 0.2, 0, {"w": 1.7})
	_slam(route.back(), 0.0, 1.0, 0.0)
	_add("slab", 4.2, 2.6, 0.5, 18, {"w": 1.7})
	_slam(route.back(), -1.7, -1.0, 0.6)
	_slam(route.back(), 1.9, 1.0, 2.3)
	_add("slab", 4.2, 2.6, 0.5, -14, {"w": 1.6})
	_slam(route.back(), 1.5, -1.0, 1.2)
	_add("isle", 4.0, 2.8, 0.3, 0, {"cp": true, "section": "A Árvore Mais Velha", "tip": "Suba em volta do tronco até a copa."})
	_seed_isle(1, 100.0, 3.2, 0.8)
	# 6 · Subida em espiral em volta do tronco gigante
	var e: Dictionary = route.back()
	var rad := 9.5
	var c: Vector3 = e["base"] + _dir(heading) * (rad + 7.6)
	var a0 := atan2(e["base"].x - c.x, e["base"].z - c.z)
	var steps := ["root", "root", "crumble", "crumble", "root", "move", "root", "bounce", "root", "crumble", "crumble", "root"]
	var y: float = e["base"].y
	for i in steps.size():
		var k: String = steps[i]
		var a := a0 + deg_to_rad(36.0) * i
		y += 0.5 if i == 0 else (4.6 if i == 8 else (0.4 if k == "bounce" else 1.35))
		var pos := Vector3(c.x + sin(a) * rad, y, c.z + cos(a) * rad)
		var prev: Vector3 = route.back()["base"]
		var d := pos - prev
		heading = atan2(-d.x, -d.z)
		var flat := Vector2(d.x, d.z).length()
		var r := 1.6 if k != "crumble" else 1.45
		var o := {"cp": i == 4 or i == 8}
		if k == "move":
			o = {"axis": Vector3.UP, "amp": 1.0, "rate": 1.3}
		elif k == "root":
			r = 1.75
		_add(k, r, flat - float(route.back()["r"]) - r, pos.y - prev.y, 0, o)
		if k == "root":
			# galho que segura a plataforma no tronco
			var m := DM.instance(DM.tube(DM.smooth([Vector3(c.x + sin(a) * 3.5, y - 3.2, c.z + cos(a) * 3.5), Vector3(c.x + sin(a) * 6.5, y - 2.4, c.z + cos(a) * 6.5), pos + Vector3(0, -1.1, 0)], 7), [1.1, 1.0, 0.9, 0.8, 0.75, 0.7, 0.8], 7), DM.mat("deep_moss", "deep_bark", 0.0, 0.0))
			add_child(m)
	var last: Vector3 = route.back()["base"]
	var to := c - last
	heading = atan2(-to.x, -to.z)
	var flat2 := Vector2(to.x, to.z).length()
	_add("isle", 5.0, flat2 - float(route.back()["r"]) - 5.0, 1.5, 0, {"cp": true, "section": "Copa do Mundo", "depth": 5.0})
	_trunk(c, y + 0.4)
	_exit_portal(route.back())


## Tronco da árvore mais velha, com raízes que descem para o abismo.
func _trunk(c: Vector3, top: float) -> void:
	var bark := DM.mat("deep_moss", "deep_bark", 0.0, 0.0)
	var prof: Array = [Vector2(4.4, top - 0.8), Vector2(4.0, top - 4.0), Vector2(4.2, top - 10.0), Vector2(4.6, top - 18.0), Vector2(6.5, top - 30.0), Vector2(10.0, top - 42.0)]
	var t := DM.instance(DM.lathe(prof, 16, 0.08, 5)["mesh"], bark)
	t.position = Vector3(c.x, 0, c.z)
	add_child(t)
	for i in 7:
		var a := TAU * i / 7.0 + 0.3
		var pts := [Vector3(c.x + sin(a) * 3.6, top - 9.0, c.z + cos(a) * 3.6), Vector3(c.x + sin(a + 0.2) * 5.4, top - 17.0, c.z + cos(a + 0.2) * 5.4),
			Vector3(c.x + sin(a + 0.4) * 6.2, top - 26.0, c.z + cos(a + 0.4) * 6.2), Vector3(c.x + sin(a + 0.6) * 14.0, top - 40.0, c.z + cos(a + 0.6) * 14.0)]
		add_child(DM.instance(DM.tube(DM.smooth(pts, 10), [0.7, 0.8, 0.9, 1.0, 1.1, 1.2, 1.3, 1.4, 1.5, 1.6], 7), bark))


## Ilha fora do caminho com uma semente dourada (opcional).
func _seed_isle(back_n: int, angle: float, gap: float, dy: float) -> void:
	var p: Dictionary = route[route.size() - back_n]
	var d := _dir(heading + deg_to_rad(angle))
	var pos: Vector3 = p["base"] + d * (float(p["r"]) + gap + 1.5) + Vector3(0, dy, 0)
	var q := _platform("isle", 1.5, pos, heading, {})
	q["index"] = int(p["index"])
	q["node"].set_meta("route", int(p["index"]))
	extras.append(q)
	_orb(pos + Vector3(0, 1.1, 0), true)


func _orb(pos: Vector3, gold := false) -> void:
	var s := Art.sprite(Art.tex("deep_seed" if gold else "energy_orb"), 0.8 if gold else 0.42, false)
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.position = pos
	if gold:
		s.modulate = Color(1.35, 1.3, 1.2)
		_light(s, Vector3.ZERO, Color("#ffd36b"), 2.0, 5.0)
	else:
		s.modulate = Color(1.3, 1.3, 1.3)
		orb_total += 1
	add_child(s)
	orbs.append({"node": s, "base": pos, "gold": gold, "ph": rng.randf() * TAU})


func _foe(p: Dictionary, orbit: float) -> void:
	var n := Node3D.new()
	add_child(n)
	var s := Art.sprite(Art.tex("obsessor_01"), 0.8, false)
	s.position.y = 0.1
	n.add_child(s)
	foes.append({"node": n, "sprite": s, "p": p, "orbit": orbit, "a": rng.randf() * TAU, "hp": 2, "dead": false, "hurt": 0.0})


func _spike(p: Dictionary, ph: float) -> void:
	var m := DM.lathe([Vector2(0, 0), Vector2(0.7, 0), Vector2(0.55, -1.0), Vector2(0.28, -2.2), Vector2(0.02, -3.2)], 7, 0.12, int(ph * 10) + 9)
	var n := DM.instance(m["mesh"], DM.mat("deep_rock", "deep_rock", 0.0, 0.0))
	(n.material_override as ShaderMaterial).set_shader_parameter("tint", Color(1.3, 1.9, 2.0))
	add_child(n)
	var disc := PlaneMesh.new()
	disc.size = Vector2(2.4, 2.4)
	var dm := ShaderMaterial.new()
	dm.shader = Shader.new()
	dm.shader.code = "shader_type spatial;\nrender_mode unshaded, shadows_disabled;\nuniform float k = 0.0;\nvoid fragment(){ vec2 u = floor(UV * 20.0) / 20.0 + 0.025; float d = length(u - 0.5) * 2.0; ALBEDO = vec3(1.0, 0.2, 0.25); ALPHA = (step(d, k) * 0.45 + step(0.85, d) * step(d, 1.0) * 0.8) * step(0.01, k); }"
	disc.material = dm
	var di := DM.instance(disc, dm, false)
	add_child(di)
	spikes.append({"node": n, "disc": di, "p": p, "t": ph, "at": Vector3.ZERO, "state": "wait"})


## Tentáculo que bate atravessado na ponte. `along`: posição no comprimento; `side`: de que lado ele sai.
func _slam(p: Dictionary, along: float, side: float, ph: float) -> void:
	var tn = Tentacle3D.new()
	var h: float = p["h"]
	var fwd := _dir(h)
	var right := Vector3(cos(h), 0, -sin(h))
	add_child(tn)
	tn.position = p["base"] + fwd * along + right * side * 2.0
	tn.rotation.y = atan2((-right * side).x, (-right * side).z)       # +z local = para dentro da ponte
	var strip := BoxMesh.new()
	strip.size = Vector3(1.5, 0.05, 3.6)
	var sm := Fx.glow_mat(Color("#ff3a5a"), 1.2)
	sm.set_shader_parameter("fade", 0.0)
	var si := DM.instance(strip, sm, false)
	si.position = Vector3(0, 0.04, 2.0)
	tn.add_child(si)
	slams.append({"node": tn, "strip": sm, "t": ph, "hit": false, "boom": false})


func _exit_portal(p: Dictionary) -> void:
	portal = Node3D.new()
	add_child(portal)
	portal.position = p["base"] + _dir(heading) * 2.6
	portal_frames = Art.frames("portal_idle", 8)
	portal_sprite = Art.sprite(portal_frames[0], 1.15, false)
	portal_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	portal_sprite.modulate = Color(1.5, 1.35, 0.8)
	portal.add_child(portal_sprite)
	_light(portal, Vector3(0, 2, 0), Color("#ffd98a"), 3.0, 9.0)
	var em := Fx.embers(Color("#ffd36b"), 40, Vector3(1.6, 0.4, 1.6), 2.2, 1.6)
	portal.add_child(em)


# ================================================================ Cenário em volta

func _clear_of_route(p: Vector3, d: float) -> bool:
	for r in route:
		if Vector2(r["base"].x - p.x, r["base"].z - p.z).length() < d + float(r["r"]):
			return false
	return true


func _build_scenery() -> void:
	var rock := DM.mat("deep_moss", "deep_rock", 0.0, 0.0)
	var bark := DM.mat("deep_moss", "deep_bark", 0.0, 0.0)
	bark.set_shader_parameter("tint", Color(0.75, 0.85, 0.85))
	for i in range(0, route.size(), 2):
		var b: Vector3 = route[i]["base"]
		for side in [-1.0, 1.0]:
			var d := _dir(float(route[i]["h"]) + side * PI * 0.5 + rng.randf_range(-0.4, 0.4))
			var p := b + d * rng.randf_range(17.0, 34.0)
			if not _clear_of_route(p, 11.0):
				continue
			if rng.randf() < 0.55:
				# pilar de rocha com uma clareira no topo
				var h := rng.randf_range(-6.0, 5.0)
				var r := rng.randf_range(2.0, 4.5)
				var pil := DM.lathe([Vector2(0, 0), Vector2(r, 0), Vector2(r * 1.05, -0.5), Vector2(r * 0.7, -5.0), Vector2(r * 0.8, -14.0), Vector2(r * 1.3, -34.0)], 11, 0.14, i * 3 + int(side))
				var m := DM.mat("deep_moss", "deep_rock", 0.0, 1.2, p)
				var n := DM.instance(pil["mesh"], m)
				n.position = p + Vector3(0, h, 0)
				add_child(n)
				for k in 4:
					var a := rng.randf() * TAU
					_plant(n, ["shroom_big", "fern", "column", "crystal", "leaves", "shroom_blue"][rng.randi() % 6], Vector3(cos(a), 0, sin(a)) * r * 0.55, rng.randf_range(0.7, 1.3), 0.85 if k % 2 == 0 else 0.0)
			else:
				# raiz gigante que desce do teto até o abismo
				var s := rng.randf_range(0.9, 2.2)
				var w := Vector3(rng.randf_range(-7, 7), 0, rng.randf_range(-7, 7))
				var pts := DM.smooth([p + Vector3(0, 34, 0) - w, p + Vector3(0, 14, 0), p + w * 0.5 + Vector3(0, -4, 0), p + w + Vector3(0, -28, 0)], 12)
				if not _clear_of_route(pts[6], 9.0) or not _clear_of_route(pts[8], 7.0):
					continue
				var rr: Array = []
				for k in 12:
					rr.append(s * (0.8 + 0.06 * k))
				add_child(DM.instance(DM.tube(pts, rr, 9), bark))
	# arcos de raiz e pedra sobre o túnel das lajes
	for i in route.size():
		if route[i]["kind"] == "crumble" and i < 30:
			var b: Vector3 = route[i]["base"]
			var rt := Vector3(cos(route[i]["h"]), 0, -sin(route[i]["h"]))
			var pts2: Array = []
			var rad2: Array = []
			for k in 13:
				var a := lerpf(-0.45, PI + 0.45, k / 12.0)
				pts2.append(b + rt * cos(a) * 9.5 + Vector3(0, sin(a) * 9.0 + 1.5, 0))
				rad2.append(1.3 + 0.35 * sin(k * 2.1 + i))
			add_child(DM.instance(DM.tube(pts2, rad2, 8), rock if i % 2 == 0 else bark))
			for k in 3:
				_hang(b + rt * rng.randf_range(-4.5, 4.5) + Vector3(0, 9.6, 0), ["stalactite", "vines"][k % 2])
	# cipós soltos no alto
	for i in range(2, route.size() - 1, 3):
		_hang(route[i]["base"] + Vector3(rng.randf_range(-7, 7), 12.0, rng.randf_range(-7, 7)), "vines")
	# feixes de luz que descem do teto
	for i in range(0, route.size(), 5):
		var q := QuadMesh.new()
		q.size = Vector2(4.5, 34)
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;\nvoid vertex(){ vec3 to = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz; to.y = 0.0; to = normalize(to); vec3 r = vec3(to.z, 0.0, -to.x); MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(r, 0.0), vec4(0.18, 1.0, 0.0, 0.0), vec4(to, 0.0), MODEL_MATRIX[3]); }\nvoid fragment(){ float x = 1.0 - abs(UV.x - 0.5) * 2.0; float y = sin(UV.y * 3.14); ALBEDO = vec3(0.45, 0.95, 0.85); ALPHA = x * x * y * 0.10 * (0.8 + 0.2 * sin(TIME * 0.7 + UV.x * 9.0)); }"
		q.material = m
		var n := DM.instance(q, m, false)
		n.position = route[i]["base"] + Vector3(rng.randf_range(-6, 6), 12, rng.randf_range(-6, 6))
		add_child(n)


func _hang(top: Vector3, what: String) -> void:
	var s := _plant(self, what, Vector3.ZERO, 0.9, 0.7)
	s.position = top - Vector3(0, s.texture.get_height() * 0.5 * s.pixel_size, 0)


# ================================================================ A cada quadro

func _physics_process(delta: float) -> void:
	time += delta
	if player == null:
		return
	if not finished and not busy:
		play_time += delta
	_update_platforms(delta)
	_update_slams(delta)
	_update_spikes(delta)
	_update_foes(delta)
	_update_orbs()
	var p: Vector3 = player.global_position
	if not busy and not finished:
		var low: float = minf(route[cur]["base"].y, route[mini(cur + 1, route.size() - 1)]["base"].y)
		if p.y < low - 8.0:
			_fall()
		elif cur == route.size() - 1 and p.distance_to(portal.position) < 1.5:
			_win()


func _update_platforms(delta: float) -> void:
	for p in route + extras:
		p["t"] += delta
		var node: Node3D = p["node"]
		match p["kind"]:
			"move":
				var ax: Vector3 = (p["axis"] as Vector3).rotated(Vector3.UP, p["h"])
				node.position = p["base"] + ax * sin(time * float(p["rate"]) + float(p["ph"])) * float(p["amp"])
			"bounce":
				var k: float = maxf(0.0, 1.0 - p["t"] * 2.2)
				var s := sin(p["t"] * 22.0) * k * 0.3
				p["vis"].scale = Vector3(1.0 + s, 1.0 - s * 1.2, 1.0 + s)
			"crumble":
				var vis: Node3D = p["vis"]
				if p["state"] == "crack":
					vis.position = Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.05, 0.05))
					p["mats"][0].set_shader_parameter("alert", Color(1.0, 0.25, 0.1, 0.12 + 0.12 * sin(time * 30.0)))
					if p["t"] > 0.75:
						p["state"] = "gone"
						p["t"] = 0.0
						p["shape"].disabled = true
						Som.play("break", -4.0)
						Fx.dust(self, node.position, 14, 3.0, Color("#8f8798"), 0.0)
				elif p["state"] == "gone":
					vis.position.y -= (2.0 + 16.0 * p["t"]) * delta
					vis.rotation.z += 0.7 * delta
					vis.visible = p["t"] < 1.4
					if p["t"] > 3.0:
						_restore(p)


func _restore(p: Dictionary) -> void:
	p["state"] = "ready"
	p["shape"].disabled = false
	p["vis"].position = Vector3.ZERO
	p["vis"].rotation = Vector3.ZERO
	p["vis"].visible = true
	p["mats"][0].set_shader_parameter("alert", Color(0, 0, 0, 0))
	Fx.burst(self, p["base"], Color("#ffb98a"), 10, 2.5, 0.4)


## O herói encostou os pés em uma plataforma (chamado por deep_hero.gd).
func on_land(body, fall_v: float) -> void:
	if body == null or not body.has_meta("route"):
		return
	var i: int = body.get_meta("route")
	cur = i
	var p: Dictionary = route[i]
	if p["node"] != body:
		return
	if p["kind"] == "bounce":
		p["t"] = 0.0
		player.bounce(p["power"])
		Som.play("double_jump", 0.0, 0.05, 0.7)
		Fx.burst(self, player.global_position, Color("#6ff0e0"), 26, 5.0, 0.6)
	elif p["kind"] == "crumble" and p["state"] == "ready":
		p["state"] = "crack"
		p["t"] = 0.0
	if i > best:
		best = i
		if "--autoplay" in OS.get_cmdline_user_args():
			print("FASE3D plataforma %d/%d (%s) t=%.1f hp=%d quedas=%d" % [i, route.size() - 1, p["kind"], play_time, player.hp, falls])
	if p["cp"] and i >= checkpoint and p["vis"].has_meta("totem") and not p["vis"].has_meta("on"):
		p["vis"].set_meta("on", true)
		checkpoint = i
		(p["vis"].get_meta("totem") as Sprite3D).modulate = Color(1.7, 1.7, 1.7)
		(p["vis"].get_meta("light") as OmniLight3D).light_energy = 3.0
		if i > 0:
			Som.play("relic", -4.0)
			player.hp = mini(player.max_hp, player.hp + int(player.max_hp * 0.25))
			Fx.burst(self, p["vis"].get_meta("light").global_position, Color("#6ff0e0"), 40, 5.0, 0.8)
			hud.tip("Totem da onça aceso: +25% de saúde, e você volta aqui se cair.", 3.0)
	if p["section"] != "" and p["section"] != section:
		section = p["section"]
		if i > 0:
			hud.banner(section, "")
		if p["tip"] != "":
			hud.tip(p["tip"], 6.0)


func _update_slams(delta: float) -> void:
	for s in slams:
		var n = s["node"]
		if n.position.distance_to(player.global_position) > 45.0:
			n.visible = false
			continue
		n.visible = true
		s["t"] = fmod(s["t"] + delta, SLAM_CYCLE)
		var t: float = s["t"]
		var sway := sin(time * 3.0 + n.position.x) * 0.35
		var low := [Vector3(0, -9, -1), Vector3(0, -8, -1), Vector3(0, -7, -1), Vector3(sway, -5.6, -1), Vector3(sway, -4.4, -0.7)]
		var up := [Vector3(0, -9, -1), Vector3(0, -2, -1.2), Vector3(sway * 0.5, 2.2, -1.5), Vector3(sway, 4.6, -1.1), Vector3(sway, 5.8, 0.4)]
		var hit := [Vector3(0, -9, -1), Vector3(0, -1.6, -1.0), Vector3(0, 0.75, 0.1), Vector3(0, 0.5, 2.0), Vector3(0, 0.35, 3.9)]
		var pose: Array = []
		var warn := 0.0
		if t < 1.0:                     # escondido
			pose = low
		elif t < 1.5:                   # sobe
			pose = _mix(low, up, smoothstep(0.0, 1.0, (t - 1.0) / 0.5))
			warn = (t - 1.0) * 1.2
			s["hit"] = false
			s["boom"] = false
		elif t < 2.25:                  # avisa
			pose = up
			warn = 0.6 + 0.4 * sin(time * 24.0)
		elif t < 2.42:                  # bate
			pose = _mix(up, hit, pow((t - 2.25) / 0.17, 2.0))
			warn = 1.0
		elif t < 3.1:                   # fica estendido
			pose = hit
			if not s["boom"]:
				s["boom"] = true
				if n.position.distance_to(player.global_position) < 22.0:
					Som.play("hit_heavy", -5.0)
					shake = maxf(shake, 0.45)
				Fx.dust(self, n.to_global(Vector3(0, 0.2, 2.0)), 14, 4.0, Color("#9fd8c4"), 0.3)
		else:                           # recolhe
			pose = _mix(hit, low, smoothstep(0.0, 1.0, (t - 3.1) / 0.7))
		n.bend(pose, Vector3(0, -0.3, 1) if t < 2.3 else Vector3.DOWN)
		n.alert(0.35 * warn)
		s["strip"].set_shader_parameter("fade", clampf(warn, 0.0, 1.0) * 0.8)
		if t > 2.36 and t < 2.75 and not s["hit"]:
			var q: Vector3 = n.to_local(player.global_position)
			if absf(q.x) < 0.95 and q.z > -0.6 and q.z < 4.3 and q.y > -1.0 and q.y < 1.0:
				s["hit"] = true
				var away: Vector3 = n.global_transform.basis.x * (1.0 if q.x >= 0.0 else -1.0)
				player.hurt(14, away * 5.0 + Vector3(0, 6.0, 0))


func _mix(a: Array, b: Array, k: float) -> Array:
	var out: Array = []
	for i in a.size():
		out.append((a[i] as Vector3).lerp(b[i], k))
	return out


func _update_spikes(delta: float) -> void:
	for s in spikes:
		var n: Node3D = s["node"]
		var c: Vector3 = s["p"]["base"]
		s["t"] += delta
		var dm: ShaderMaterial = s["disc"].material_override
		match s["state"]:
			"wait":
				n.position = Vector3(s["at"].x if s["at"] != Vector3.ZERO else c.x, c.y + 10.5, s["at"].z if s["at"] != Vector3.ZERO else c.z)
				n.scale = Vector3.ONE * clampf(s["t"], 0.05, 1.0)
				if s["t"] > 1.4 and c.distance_to(player.global_position) < 14.0:
					# mira onde o herói está, sem sair da ilha
					var to: Vector3 = player.global_position - c
					to.y = 0.0
					s["at"] = c + to.limit_length(float(s["p"]["r"]) - 0.7)
					s["state"] = "warn"
					s["t"] = 0.0
					s["disc"].position = s["at"] + Vector3(0, 0.05, 0)
			"warn":
				n.position = s["at"] + Vector3(rng.randf_range(-0.07, 0.07), 10.5, rng.randf_range(-0.07, 0.07))
				dm.set_shader_parameter("k", clampf(s["t"] / 0.9, 0.05, 1.0))
				if s["t"] > 0.9:
					s["state"] = "fall"
					s["t"] = 0.0
			"fall":
				n.position.y -= (6.0 + 46.0 * s["t"]) * delta
				if n.position.y - 3.2 <= c.y:
					var pp: Vector3 = player.global_position
					if Vector2(pp.x - s["at"].x, pp.z - s["at"].z).length() < 1.25 and absf(pp.y - c.y) < 1.6:
						var away: Vector3 = pp - s["at"]
						away.y = 0.0
						player.hurt(12, away.normalized() * 4.0 + Vector3(0, 5.0, 0))
					Som.play("break", -3.0)
					shake = maxf(shake, 0.35)
					Fx.burst(self, s["at"] + Vector3(0, 0.4, 0), Color("#8fe8ff"), 30, 5.0, 0.6)
					dm.set_shader_parameter("k", 0.0)
					s["state"] = "wait"
					s["t"] = 0.0
					n.scale = Vector3.ONE * 0.05


func _update_foes(delta: float) -> void:
	for f in foes:
		if f["dead"]:
			continue
		var n: Node3D = f["node"]
		f["hurt"] -= delta
		if f["hurt"] <= 0.0:
			f["a"] += delta * 1.1
		n.position = f["p"]["base"] + Vector3(cos(f["a"]), 0, sin(f["a"])) * float(f["orbit"]) + Vector3(0, 0.25 + 0.15 * sin(time * 3.0), 0)
		n.rotation.y = cam_yaw
		var s: Sprite3D = f["sprite"]
		s.texture = Art.tex("obsessor_%02d" % (int(time * 6.0) % 4 + 1))
		s.modulate = Color(3, 3, 3) if f["hurt"] > 0.15 else Color.WHITE
		var d: Vector3 = player.global_position - n.position
		if Vector2(d.x, d.z).length() < 0.85 and d.y > -1.2 and d.y < 1.7:
			if player.velocity.y < -2.0 and d.y > 0.7:
				player.bounce(12.0)
				_hit_foe(f, 2)
			else:
				var away := Vector3(d.x, 0, d.z).normalized()
				player.hurt(8, away * 6.0 + Vector3(0, 4.0, 0))


func hero_strike(at: Vector3, radius: float) -> void:
	for f in foes:
		if not f["dead"] and (f["node"].position + Vector3(0, 0.8, 0)).distance_to(at) < radius:
			_hit_foe(f, 1)
	for s in slams:
		if s["t"] > 2.42 and s["t"] < 3.1 and s["node"].to_global(Vector3(0, 0.5, 2)).distance_to(at) < radius + 1.0:
			s["t"] = 3.1             # golpear o tentáculo estendido faz ele recolher
			Som.play("hit")
			Fx.burst(self, at, Color("#b89cff"), 24, 5.0, 0.5)


func _hit_foe(f: Dictionary, dmg: int) -> void:
	f["hp"] -= dmg
	f["hurt"] = 0.3
	shake = maxf(shake, 0.25)
	Som.play("hit")
	Fx.burst(self, f["node"].position + Vector3(0, 0.9, 0), Color("#b89cff"), 18, 4.0, 0.4)
	if f["hp"] <= 0:
		f["dead"] = true
		Som.play("enemy_die")
		Fx.pixel_explode(self, f["sprite"], false)
		f["node"].queue_free()
		orb_count += 5
		hud.pop_orbs()


func _update_orbs() -> void:
	var c: Vector3 = player.global_position + Vector3(0, 0.8, 0)
	for o in orbs.duplicate():
		var n: Sprite3D = o["node"]
		n.position.y = o["base"].y + 0.15 * sin(time * 2.4 + o["ph"])
		if n.position.distance_to(c) < (1.5 if not o["gold"] else 1.2):
			orbs.erase(o)
			n.queue_free()
			if o["gold"]:
				seeds += 1
				Som.play("relic")
				Fx.burst(self, n.position, Color("#ffd36b"), 50, 6.0, 0.9)
				hud.tip("Semente dourada %d de 3!" % seeds, 3.0)
			else:
				orb_count += 1
				Som.play("coin", -6.0, 0.02, 1.0 + 0.04 * (orb_count % 10))
				Fx.burst(self, n.position, Color("#6ff0e0"), 8, 3.0, 0.35)
			hud.pop_orbs()


## Direção da câmera: aponta para um pouco adiante no caminho.
func _yaw_for(p: Vector3) -> float:
	var a: Vector3 = route[mini(cur + 1, route.size() - 1)]["base"]
	var b: Vector3 = route[mini(cur + 2, route.size() - 1)]["base"]
	var d := a.lerp(b, 0.35) - p
	d.y = 0.0
	if cur >= route.size() - 1 or d.length() < 1.5:
		return cam_yaw
	return atan2(-d.x, -d.z)


func _process(delta: float) -> void:
	if player == null:
		return
	shake = maxf(0.0, shake - delta * 2.2)
	var turn := Input.get_axis("cam_left", "cam_right")
	if absf(turn) > 0.1:
		cam_user -= turn * 2.4 * delta
		cam_user_t = 1.6
	else:
		cam_user_t -= delta
		if cam_user_t <= 0.0:
			cam_user = lerpf(cam_user, 0.0, 1.0 - exp(-1.5 * delta))
	cam_user = wrapf(cam_user, -PI, PI)
	var p: Vector3 = player.global_position
	var want := _yaw_for(p) + cam_user
	cam_yaw = lerp_angle(cam_yaw, want, 1.0 - exp(-(5.0 if cam_user_t > 0.0 else 1.7) * delta))
	var gy: float = p.y if player.is_on_floor() or p.y < cam_focus.y - 1.2 else maxf(cam_focus.y - 1.2, p.y - 2.2)
	cam_focus.x = lerpf(cam_focus.x, p.x, 1.0 - exp(-9.0 * delta))
	cam_focus.z = lerpf(cam_focus.z, p.z, 1.0 - exp(-9.0 * delta))
	if not busy or finished or play_time <= 0.0:
		cam_focus.y = lerpf(cam_focus.y, gy + 1.2, 1.0 - exp(-4.5 * delta))
	var back := Vector3(sin(cam_yaw), 0, cos(cam_yaw))
	var off := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0) * shake * shake * 0.4
	camera.position = cam_focus + back * CAM_DIST + Vector3(0, CAM_UP, 0) + off
	camera.look_at(cam_focus - back * 2.5 + off * 0.5, Vector3.UP)
	backdrop.position = Vector3(camera.position.x, cam_focus.y + 14.0, camera.position.z)
	mist.position = Vector3(p.x, lerpf(mist.position.y, route[cur]["base"].y - 13.0, 1.0 - exp(-1.0 * delta)), p.z)
	motes.position = cam_focus
	portal_sprite.texture = portal_frames[int(time * 9.0) % 8]


# ================================================================ Cair, vencer, desistir

func _fall() -> void:
	busy = true
	falls += 1
	Som.play("fall_pit")
	if "--autoplay" in OS.get_cmdline_user_args():
		print("FASE3D QUEDA depois da plataforma %d" % cur)
	player.hp -= int(player.max_hp * FALL_COST)
	if "--god" in OS.get_cmdline_user_args():
		player.hp = player.max_hp
	await _respawn(player.hp <= 0)


func on_hero_down() -> void:
	if busy or finished:
		return
	busy = true
	Fx.pixel_explode(self, player.sprite, player.sprite.flip_h)
	Som.play("player_die")
	player.sprite.visible = false
	player.frozen = true
	await get_tree().create_timer(1.1).timeout
	await _respawn(true)


func _respawn(lost: bool) -> void:
	player.frozen = true
	if lost:
		if not state.lose_life():
			_give_up("As raízes devolvem você à superfície")
			return
		player.hp = player.max_hp
		Som.play("life_lost")
	await hud.fade(1.0, 0.22)
	for r in route + extras:
		if r["kind"] == "crumble":
			_restore(r)
	cur = checkpoint
	player.velocity = Vector3.ZERO
	player.global_position = _top(checkpoint) + Vector3(0, 0.1, 0)
	player.iframes = 1.2
	player.back = true
	cam_user = 0.0
	cam_yaw = _yaw_for(player.global_position)
	cam_focus = player.global_position + Vector3(0, 1.2, 0)
	mist.position.y = route[cur]["base"].y - 13.0
	player.frozen = false
	busy = false
	hud.fade(0.0, 0.3)
	hud.tip("-1 vida · Vidas restantes: %d" % state.lives if lost else "Caiu! -%d%% de saúde. De volta ao último totem." % int(FALL_COST * 100), 2.6)


func _win() -> void:
	finished = true
	player.frozen = true
	Som.music("", 0.8)
	Som.play("victory", -2.0, 0.0)
	var gain: int = REWARD + orb_count + (40 if seeds >= 3 else 0)
	var relic: String = state.deep_reward(gain)
	if "--autoplay" in OS.get_cmdline_user_args():
		print("FASE3D VENCIDA (%s) t=%.1f quedas=%d frutos=%d/%d sementes=%d energia+%d reliquia=%s" % [state.hero, play_time, falls, orb_count, orb_total, seeds, gain, relic])
	Fx.flash_light(self, portal.position + Vector3(0, 1.5, 0), Color("#ffe9a8"), 8.0, 14.0, 1.2)
	Fx.burst(self, portal.position + Vector3(0, 1.5, 0), Color("#ffd36b"), 90, 8.0, 1.2)
	var sub := "Energia +%d  ·  Sementes %d/3  ·  Tempo %d:%02d" % [gain, seeds, int(play_time) / 60, int(play_time) % 60]
	if relic != "":
		sub += "\nRelíquia: " + String(Data.RELICS[relic]["name"])
	hud.banner("VOCÊ ESCAPOU DAS RAÍZES", sub, 3.4)
	var tw: Tween = player.create_tween().set_parallel(true)
	tw.tween_property(player, "global_position", portal.position + Vector3(0, 0.8, 0), 0.9).set_delay(0.6)
	tw.tween_property(player, "scale", Vector3.ONE * 0.05, 0.9).set_delay(0.9)
	await get_tree().create_timer(4.0).timeout
	_leave(true)


## Sem vidas ou saindo pela pausa: o deus já está livre, só se perde o prêmio daqui.
func _give_up(msg: String) -> void:
	if finished:
		return
	finished = true
	player.frozen = true
	if "--autoplay" in OS.get_cmdline_user_args():
		print("FASE3D DESISTIU t=%.1f quedas=%d" % [play_time, falls])
	hud.banner(msg.to_upper(), "O deus continua livre. As raízes esperam por você.", 2.4)
	await get_tree().create_timer(2.6).timeout
	_leave(false)


func _leave(won: bool) -> void:
	await hud.fade(1.0, 0.4)
	state.leave_deep(won)
