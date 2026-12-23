extends Node3D
## LABYRINTH OF THE GODS (HD-2D) — uma FASE do capítulo em jogo (Data.PHASES).
## Monta tudo por código: ambiente HD-2D (luz, bloom, névoa, profundidade de campo),
## labirinto sorteado, herói, inimigos, câmera, golpes, especiais, hit-stop e a prisão do deus da fase.
## Fluxo: tela inicial → mapa → ESTA FASE → deus libertado → diálogo → mapa.

const PixelArt = preload("res://scripts/pixel_art.gd")
const Fx = preload("res://scripts/fx.gd")
const Art = preload("res://scripts/art.gd")
const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const BossScript = preload("res://scripts/boss.gd")
const TentacleScript = preload("res://scripts/tentacle.gd")
const ArenaScript = preload("res://scripts/arena.gd")
const Rooms = preload("res://scripts/rooms.gd")
const HudScript = preload("res://scripts/hud.gd")
const Data = preload("res://scripts/data.gd")
const Ui = preload("res://scripts/ui.gd")

const H := 11

var state
var rng := RandomNumberGenerator.new()
var grid: Array = []
var W := 0
var final_col := 0
var level_root: Node3D
var player
var camera: Camera3D
var env: Environment
var moon: DirectionalLight3D
var arena                       # arena do chefe: cena de chegada, luz e miniplataformas (arena.gd)
var cam_zoom := 14.0            # distância atual da câmera (a arena aproxima e afasta)
var hud
var enemies: Array = []
var projectiles: Array = []
var enemy_shots: Array = []
var pickups: Array = []
var portal_hint_shown := false
var god_sprite: Sprite3D
var god_frames: Array = []
var phase_info: Dictionary
var god_id := ""
var leaving := false
var tutorial := false          # Fase 0: treino com o Oráculo
var signs: Array = []          # [{"pos", "id", "done"}]
var exit_pos := Vector3.INF
var torches: Array = []
var boss
var boss_visible := false
var cage_bars: Array = []
var cage_light: OmniLight3D
var god_pivot: Node3D
var plea_played := false
var rescued := false
var game_over := false
var shake := 0.0
var quake_t := 0.0             # terremoto (martelada do Thrym): a tela inteira vibra
var quake_len := 1.0
var quake_amp := 0.0
var cam_focus := Vector3.ZERO
var time := 0.0
var hitstop_depth := 0
# Pontos
var score := 0
var combo := 0                # acertos seguidos sem levar dano
var combo_t := 0.0            # o combo cai se ficar 3 s sem acertar
var best_combo := 0
var phase_time := 0.0
var parries := 0
var waves: Array = []         # ondas de trovão (Oxê de Xangô)
var altars: Array = []        # relíquias no cenário
var breakables: Array = []    # vasos, ânforas e caixas que quebram com golpes
var drops: Array = []
var energy_orbs: Array = []   # orbes de energia voando até o herói
var gate: Node3D               # portão da arena do Guardião (fecha atrás do herói)
var gate_body: StaticBody3D
var gate_closed := false
var cut_shot := {}             # enquadramento de cena (mesmas chaves de arena.shot())
var abducting := false         # o tentáculo vai puxar o herói para a fase 3D (deep.gd)
var curves: Array = []         # trechos de curva: {"c0", "len", "dir"}; a câmera gira e o fundo dobra
var cam_yaw := 0.0
var cam_dist := 14.0            # --vertical afasta a câmera para caber mais cenário na tela em pé         # gotas de cura e moedas soltas por vasos e vilões

var mat_stone: StandardMaterial3D
var mat_cap: StandardMaterial3D
var mat_wall: StandardMaterial3D
var mat_marble: StandardMaterial3D
var mat_bronze: StandardMaterial3D


func _ready() -> void:
	Engine.time_scale = 1.0
	state = get_node("/root/RunState")
	if "--shopitems" in OS.get_cmdline_user_args():
		state.potions = 2          # teste: itens da loja
		state.shop = {"atena": 1, "centelha": 1, "forja": 2}
	state.run_count += 1
	Som.music("level")
	rng.randomize()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			rng.seed = int(arg.substr(7))
		if arg.begins_with("--hero="):
			state.hero = arg.substr(7)
	tutorial = state.phase == 0
	phase_info = Data.TUTORIAL_PHASE if tutorial else Data.PHASES[state.phase - 1]
	god_id = phase_info["god"]
	if "--debug" in OS.get_cmdline_user_args():
		print("seed=%d" % rng.seed)
	level_root = Node3D.new()
	add_child(level_root)
	_make_materials()
	_setup_environment()
	_build_level()
	if not tutorial:
		_place_altars()
		_place_breakables()
	_place_decor()
	if not tutorial:
		_make_gate()
		arena = ArenaScript.new()
		level_root.add_child(arena)
		arena.setup(self)
	hud = HudScript.new()
	add_child(hud)
	hud.setup(self)
	if "--vertical" in OS.get_cmdline_user_args():
		# gravação do comercial em pé (TikTok / Shorts): tela inteira na vertical, câmera mais afastada, sem HUD
		get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		cam_dist = 18.5
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		print("VERTICAL viewport=", get_viewport().get_visible_rect().size, " window=", get_window().size)
		hud.visible = false
		for c in hud.get_children():
			if c is CanvasItem:
				c.visible = false
	var args := OS.get_cmdline_user_args()
	if "--boss" in args:
		player.global_position = Vector3(final_col + 1.5, 2.2, 0.0)
	if "--autoplay" in args:
		var bot = preload("res://scripts/autoplay.gd").new()
		bot.game = self
		bot.process_physics_priority = -100   # aperta os botões antes de Zeus ler os controles
		add_child(bot)
	cam_zoom = cam_dist
	cam_focus = player.global_position + Vector3(0, 2.1, 0)
	camera.position = cam_focus + Vector3(0, 1.8, 14.0)
	if tutorial:
		hud.banner("FASE 0 · TREINO", "O Oráculo vai ensinar os comandos")
	else:
		hud.banner("FASE %d · %s" % [state.phase, String(phase_info["name"]).to_upper()],
			"Liberte %s · Tentativa %d" % [Data.NAMES[god_id], state.run_count])


func _exit_tree() -> void:
	Engine.time_scale = 1.0


# ================================================================ Materiais e ambiente

func _make_materials() -> void:
	mat_stone = _art_stone_mat(Color(1, 1, 1))
	mat_cap = _stone_mat(Color("#cdb88f"), Color("#5e4d39"), 8, 8, 2)
	mat_wall = _art_stone_mat(Color(0.55, 0.55, 0.7))
	mat_marble = _stone_mat(Color("#e7d4ac"), Color("#8f7a58"), 16, 4, 4)
	mat_bronze = StandardMaterial3D.new()
	mat_bronze.albedo_color = Color("#a46a36")
	mat_bronze.metallic = 0.7
	mat_bronze.roughness = 0.35


## Pedra desenhada para o jogo (ground_fill, 64×64) + relevo calculado a partir dela.
func _art_stone_mat(tint: Color) -> StandardMaterial3D:
	var tex: Texture2D = Art.tex("ground_fill")
	var img := tex.get_image()
	img.decompress()
	var hgt := img.duplicate()
	hgt.convert(Image.FORMAT_RGBA8)
	hgt.bump_map_to_normal_map(3.0)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(hgt)
	m.normal_scale = 0.8
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * (18.0 / 64.0)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.roughness = 0.85
	return m


func _stone_mat(base: Color, mortar: Color, bw: int, bh: int, seed_v: int) -> StandardMaterial3D:
	var tex: Array = PixelArt.stone(base, mortar, bw, bh, seed_v)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex[0]
	m.normal_enabled = true
	m.normal_texture = tex[1]
	m.normal_scale = 0.9
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 0.85
	return m


func _setup_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#070914")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#56679a")
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_strength = 1.1
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 0.95
	env.ssao_enabled = true
	env.ssao_intensity = 1.6
	env.fog_enabled = true
	env.fog_light_color = Color("#241c3c")
	env.fog_density = 0.012
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.018
	env.volumetric_fog_albedo = Color("#b9a8d8")
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	moon = DirectionalLight3D.new()
	moon.light_color = Color("#8fa6ff")
	moon.light_energy = 0.3
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-50, -35, 0)
	add_child(moon)

	# Câmera com profundidade de campo: frente e fundo desfocados = "diorama" HD-2D.
	camera = Camera3D.new()
	camera.fov = 36.0
	camera.near = 0.1
	camera.far = 200.0
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = 16.5
	attrs.dof_blur_far_transition = 5.0
	attrs.dof_blur_near_enabled = true
	attrs.dof_blur_near_distance = 10.5
	attrs.dof_blur_near_transition = 2.5
	attrs.dof_blur_amount = 0.09
	camera.attributes = attrs
	add_child(camera)
	camera.current = true


# ================================================================ Labirinto

func _cell(c: int, r: int) -> String:
	if r < 0 or r >= H or c < 0 or c >= W:
		return "."
	var row: String = grid[r]
	return row[c]


func _is_solid_char(ch: String) -> bool:
	return ch == "#" or ch == "="


func _solid_at(p: Vector3) -> bool:
	var c := int(floor(p.x))
	var r := H - 1 - int(floor(p.y))
	return _is_solid_char(_cell(c, r))


## Altura do topo do primeiro bloco sólido abaixo da célula.
func _floor_below(c: int, r: int) -> float:
	for rr in range(r, H):
		if _is_solid_char(_cell(c, rr)):
			return float(H - rr)
	return 0.0


func _build_level() -> void:
	var run: Dictionary = Rooms.make_tutorial() if tutorial else Rooms.make_run(rng, state.phase)
	grid = run["grid"]
	final_col = run["final_col"]
	W = String(grid[0]).length()

	# Blocos sólidos: junta células vizinhas da mesma linha num bloco só.
	for r in H:
		var c := 0
		while c < W:
			var ch := _cell(c, r)
			if _is_solid_char(ch):
				var start := c
				while c < W and _cell(c, r) == ch:
					c += 1
				_add_block(start, c, r, ch)
			else:
				c += 1

	# Tampa de lajes claras sobre cada chão exposto.
	for r in H:
		var c := 0
		while c < W:
			if _cell(c, r) == "#" and _cell(c, r - 1) != "#":
				var start := c
				while c < W and _cell(c, r) == "#" and _cell(c, r - 1) != "#":
					c += 1
				var w := float(c - start)
				var top := float(H - r)
				_box(Vector3(start + w * 0.5, top - 0.04, -0.5), Vector3(w + 0.02, 0.12, 4.04), mat_cap, false)
			else:
				c += 1

	# Objetos especiais.
	for r in H:
		for c in W:
			var ch := _cell(c, r)
			var pos := Vector3(c + 0.5, H - r - 0.5, 0.0)
			match ch:
				"P":
					player = PlayerScript.new()
					add_child(player)
					player.setup(self, pos - Vector3(0, 0.5, 0))
				"b":
					_spawn_enemy("brute", pos - Vector3(0, 0.5, 0))
				"B":
					boss = _spawn_enemy("boss", pos - Vector3(0, 0.5, 0))
				"f":
					_spawn_enemy("flyer", pos)
				"w":
					_spawn_enemy("wolf", pos - Vector3(0, 0.5, 0))
				"s":
					_spawn_enemy("caster", pos)
				"O":
					_spawn_enemy("portal", Vector3(pos.x, _floor_below(c, r), 0.0))
				"H":
					_make_pickup(pos + Vector3(0, -0.1, 0))
				"g", "G":
					_make_hook(pos, ch == "G")
				"e":
					_make_crystal(pos)
				"t":
					_make_torch(Vector3(pos.x, pos.y, -1.9))
				"c":
					_make_column(Vector3(pos.x, _floor_below(c, r), -1.9), rng.randf_range(4.0, 6.0), 0.32)
				"C":
					_make_cage(Vector3(pos.x, _floor_below(c, r), -0.9))
				"d":
					_spawn_enemy("dummy", pos - Vector3(0, 0.5, 0))
				"X":
					exit_pos = pos - Vector3(0, 0.5, 0)
					_make_exit(exit_pos)
				"v":
					_make_breakable(pos - Vector3(0, 0.5, 0), "pot")
				"a":
					_make_breakable(pos - Vector3(0, 0.5, 0), "amphora")
				"x":
					_make_breakable(pos - Vector3(0, 0.5, 0), "crate")
				"u":
					_make_breakable(pos - Vector3(0, 0.5, 0), "urn")
				"D":
					_make_decor(pos - Vector3(0, 0.5, 0), -0.6)
				"R":
					var rid: String = Data.PHASE_RELICS[0][0]
					if not rid in state.relics:
						_make_altar(pos - Vector3(0, 0.5, 0), rid)
				"1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "k", "h":
					_make_sign(pos - Vector3(0, 0.5, 0), ch)

	# Paredes externas altas (para nada sair do labirinto por cima).
	_box(Vector3(0.5, 16.0, -0.5), Vector3(1, 10, 4), mat_stone, true)
	_box(Vector3(W - 0.5, 16.0, -0.5), Vector3(1, 10, 4), mat_stone, true)

	_place_tentacles()
	_place_curves()
	_build_background()
	_build_curve_corners()
	_build_props_3d()
	_build_foreground()


func _add_block(c0: int, c1: int, r: int, ch: String) -> void:
	var w := float(c1 - c0)
	var x := c0 + w * 0.5
	var top := float(H - r)
	if ch == "#":
		_box(Vector3(x, top - 0.5, -0.5), Vector3(w, 1.0, 4.0), mat_stone, true)
	else:
		# lajes na camada 4 (valor 8): todos batem nelas, menos o Guardião, que é alto demais e ficava preso embaixo
		_box(Vector3(x, top - 0.25, -0.4), Vector3(w, 0.5, 2.2), mat_marble, true, 8)


func _box(center: Vector3, size: Vector3, mat: Material, collide: bool, layer := 1) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = center
	level_root.add_child(mi)
	if collide:
		var sb := StaticBody3D.new()
		sb.collision_layer = layer
		sb.position = center
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		level_root.add_child(sb)
	return mi


func _make_column(base: Vector3, height: float, radius: float) -> void:
	var col := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius * 1.05
	cm.height = height
	cm.radial_segments = 12
	col.mesh = cm
	col.material_override = mat_marble
	col.position = base + Vector3(0, height * 0.5, 0)
	level_root.add_child(col)
	var s := radius * 2.8
	_box(base + Vector3(0, 0.15, 0), Vector3(s, 0.3, s), mat_marble, false)
	_box(base + Vector3(0, height - 0.12, 0), Vector3(s, 0.25, s), mat_marble, false)


func _make_torch(p: Vector3) -> void:
	var root := Node3D.new()
	root.position = p
	level_root.add_child(root)
	_box(p + Vector3(0, -0.35, 0), Vector3(0.1, 0.55, 0.1), mat_bronze, false)
	var bowl := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.2
	cm.bottom_radius = 0.09
	cm.height = 0.16
	cm.radial_segments = 8
	bowl.mesh = cm
	bowl.material_override = mat_bronze
	bowl.position = Vector3(0, -0.05, 0)
	root.add_child(bowl)
	var flame := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.6, 0.8)
	flame.mesh = q
	flame.material_override = Fx.glow_mat(Color(phase_info["torch"]).darkened(0.1), 3.0, true)
	flame.position = Vector3(0, 0.28, 0.05)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(flame)
	var core := MeshInstance3D.new()
	var q2 := QuadMesh.new()
	q2.size = Vector2(0.28, 0.42)
	core.mesh = q2
	core.material_override = Fx.glow_mat(Color("#ffe08a"), 5.0, true)
	core.position = Vector3(0, 0.2, 0.08)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(core)
	var light := OmniLight3D.new()
	light.light_color = Color(phase_info["torch"])
	light.light_energy = 2.4
	light.omni_range = 7.5
	light.shadow_enabled = true
	light.position = Vector3(0, 0.35, 0.4)
	root.add_child(light)
	var em := Fx.embers(Color("#ffb04a"), 14, Vector3(0.12, 0.05, 0.12), 1.6)
	em.position = Vector3(0, 0.3, 0.05)
	root.add_child(em)
	torches.append({"light": light, "base": 2.4, "phase": rng.randf() * 10.0, "flame": flame})


func _make_cage(base: Vector3) -> void:
	var root := Node3D.new()
	root.position = base
	level_root.add_child(root)
	god_pivot = Node3D.new()
	root.add_child(god_pivot)
	var cage_art: String = Data.GODS[god_id]["cage"]
	god_frames = Art.frames(cage_art)
	# retratos de 96 px (Iansã, Oxalá) ficam na metade do tamanho para caber na prisão
	var big := cage_art.begins_with("god_")
	god_sprite = Art.sprite(god_frames[0], 0.48 if big else 1.0)
	god_sprite.flip_h = not big
	god_pivot.add_child(god_sprite)
	for i in 10:
		var a := TAU * i / 10.0
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 2.3, 0.05)
		bar.mesh = bm
		bar.material_override = Fx.glow_mat(Color("#9b7bff"), 0.9)
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bar.position = Vector3(cos(a) * 0.9, 1.15, sin(a) * 0.6)
		root.add_child(bar)
		cage_bars.append(bar)
	for y in [0.06, 2.32]:
		var ring := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0
		cm.bottom_radius = 1.0
		cm.height = 0.12
		cm.radial_segments = 16
		ring.mesh = cm
		ring.material_override = mat_bronze
		ring.position = Vector3(0, y, 0)
		ring.scale = Vector3(1.0, 1.0, 0.68)
		root.add_child(ring)
		if y > 1.0:
			cage_bars.append(ring)
	cage_light = OmniLight3D.new()
	cage_light.light_color = Color("#9b7bff")
	cage_light.light_energy = 1.8
	cage_light.omni_range = 4.5
	cage_light.position = Vector3(0, 1.3, 1.0)
	root.add_child(cage_light)


func _build_background() -> void:
	# Muro do fundo, plataforma traseira e um "pórtico" de colunas quebradas.
	_box(Vector3(W * 0.5, 7.0, -5.2), Vector3(W + 40.0, 30.0, 1.0), mat_wall, false)
	_box(Vector3(W * 0.5, 1.1, -3.75), Vector3(W + 40.0, 1.0, 2.5), mat_stone, false)
	var x := 2.0
	while x < (W if tutorial else final_col - 1):      # a arena do chefe tem cenário próprio (arena.gd)
		var h := rng.randf_range(7.0, 10.0) if rng.randf() < 0.75 else rng.randf_range(2.5, 5.0)
		_make_column(Vector3(x, 1.6, -3.9), h, 0.42)
		if rng.randf() < 0.35:
			# Janela distante com luar.
			# Janela para o céu do Olimpo (arte do jogo), com moldura de mármore.
			var win := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(1.6, 2.4)
			win.mesh = q
			var wm := StandardMaterial3D.new()
			wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			wm.albedo_texture = Art.tex("platform_background")
			wm.albedo_color = Color(1.25, 1.25, 1.5)
			wm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			wm.uv1_scale = Vector3(0.22, 0.6, 1.0)
			wm.uv1_offset = Vector3(rng.randf_range(0.0, 0.75), 0.05, 0.0)
			win.material_override = wm
			var wy := rng.randf_range(6.0, 8.0)
			win.position = Vector3(x + 2.6, wy, -4.68)
			level_root.add_child(win)
			_box(Vector3(x + 2.6, wy - 1.3, -4.6), Vector3(2.0, 0.25, 0.3), mat_marble, false)
			_box(Vector3(x + 2.6, wy + 1.3, -4.6), Vector3(2.0, 0.25, 0.3), mat_marble, false)
			var moon := OmniLight3D.new()
			moon.light_color = Color("#7f9cff")
			moon.light_energy = 0.6
			moon.omni_range = 4.0
			moon.position = Vector3(x + 2.6, wy, -3.8)
			level_root.add_child(moon)
		x += rng.randf_range(4.5, 7.0)
	# Abismo violeta lá embaixo (onde os buracos caem).
	var abyss := StandardMaterial3D.new()
	abyss.albedo_color = Color("#0c0818")
	abyss.emission_enabled = true
	abyss.emission = Color("#3b1d6e")
	abyss.emission_energy_multiplier = 0.8
	_box(Vector3(W * 0.5, -4.0, -0.5), Vector3(W + 40.0, 0.5, 12.0), abyss, false)
	# Poeira suspensa no ar, iluminada pelas tochas.
	var dust := Fx.embers(Color("#d8d2ff"), 140, Vector3(W * 0.5, 5.0, 3.0), 9.0, 0.15, 1.2)
	dust.position = Vector3(W * 0.5, 5.5, -0.5)
	dust.visibility_aabb = AABB(Vector3(-W * 0.5 - 4.0, -8.0, -6.0), Vector3(W + 8.0, 18.0, 12.0))
	level_root.add_child(dust)


func _build_foreground() -> void:
	# Escombros e correntes perto da câmera: ficam desfocados e dão profundidade.
	var mat_fg := StandardMaterial3D.new()
	mat_fg.albedo_color = Color("#1a1c2c")
	mat_fg.roughness = 1.0
	var x := 3.0
	while x < (W if tutorial else final_col - 1):
		if rng.randf() < 0.6:
			var h := rng.randf_range(0.8, 2.4)
			var w := rng.randf_range(0.6, 1.4)
			_box(Vector3(x, -1.0 + h * 0.5 + 1.0, rng.randf_range(3.2, 4.3)), Vector3(w, h + 1.0, w), mat_fg, false)
		if rng.randf() < 0.3:
			_box(Vector3(x + 1.5, 10.5, 2.6), Vector3(0.08, 4.0, 0.08), mat_bronze, false)
		x += rng.randf_range(4.0, 8.0)


func _spawn_enemy(kind: String, pos: Vector3):
	var e = BossScript.new() if kind == "boss" else EnemyScript.new()
	if kind == "boss":
		e.bid = phase_info["boss"]
	add_child(e)
	e.setup(self, kind, pos)
	enemies.append(e)
	return e


# ================================================================ Loop

func _process(delta: float) -> void:
	time += delta
	if not rescued and not game_over and not in_intro():
		phase_time += delta
	combo_t -= delta
	if combo_t <= 0.0 and combo > 0:
		combo = 0
	_update_altars()
	_update_drops(delta)
	_update_energy(delta)
	_update_hooks()
	if can_interact() and Input.is_action_just_pressed("interact"):
		_talk_to_god()
	if tutorial:
		_update_tutorial()

	for t in torches:
		var l: OmniLight3D = t["light"]
		var ph: float = t["phase"]
		var f := 0.82 + 0.1 * sin(time * 11.0 + ph) + 0.08 * sin(time * 23.7 + ph * 2.3)
		l.light_energy = float(t["base"]) * f
		var fl: Node3D = t["flame"]
		fl.scale = Vector3(1.0, 0.88 + 0.16 * f, 1.0)

	if god_sprite:
		god_sprite.texture = god_frames[int(time * 6.0) % god_frames.size()]
	_update_pickups()

	if player == null:
		return
	var p: Vector3 = player.global_position
	var look_ahead := float(player.facing) * 1.4
	# na arena do chefe quem dirige a câmera é arena.gd (cena de chegada e enquadramento da luta)
	var sh: Dictionary = arena.shot() if arena != null else {}
	if not cut_shot.is_empty():
		sh = cut_shot
	if sh.is_empty():
		cam_focus.x = lerpf(cam_focus.x, p.x + look_ahead, 1.0 - exp(-4.0 * delta))
		cam_focus.y = lerpf(cam_focus.y, maxf(p.y, 2.0) + 2.1, 1.0 - exp(-3.0 * delta))
		cam_zoom = lerpf(cam_zoom, cam_dist, 1.0 - exp(-1.8 * delta))
	else:
		var k := 1.0 - exp(-float(sh["rate"]) * delta)
		cam_focus.x = lerpf(cam_focus.x, sh["x"], k)
		cam_focus.y = lerpf(cam_focus.y, sh["y"], k)
		cam_zoom = lerpf(cam_zoom, float(sh["dist"]) * cam_dist / 14.0, k)
	if not in_intro():
		cam_focus.x = clampf(cam_focus.x, 9.5, W - 9.5)
	var ca: CameraAttributesPractical = camera.attributes
	ca.dof_blur_far_distance = cam_zoom + 2.5      # o foco acompanha a distância da câmera
	ca.dof_blur_near_distance = cam_zoom - 3.5
	var s := shake * shake
	var off := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), 0.0) * s * 0.35
	# Curva: a câmera gira em volta do herói (o cenário de fundo foi montado dobrando nesse trecho).
	cam_yaw = lerpf(cam_yaw, float(sh.get("yaw", curve_yaw(p.x))), 1.0 - exp(-2.5 * delta))
	var focus := Vector3(cam_focus.x, cam_focus.y + 0.2, 0.0)
	var arm := Vector3(0.0, 1.6 * cam_zoom / 14.0, cam_zoom).rotated(Vector3.UP, cam_yaw)
	camera.position = focus + arm + off
	camera.look_at(focus + off * 0.6, Vector3.UP)
	_update_quake(delta)
	# heróis e vilões viram junto, para continuarem de frente para a câmera
	player.pivot.rotation.y = cam_yaw
	for e in enemies:
		if is_instance_valid(e) and e.pivot != null:
			e.pivot.rotation.y = cam_yaw
	shake = maxf(0.0, shake - delta * 2.0)

	if arena != null and not plea_played and p.x > final_col + 3.0:
		plea_played = true
		_close_gate()
		arena.begin()          # cena de chegada; a luta começa quando ela termina


## Terremoto: tranco para baixo, vibração que vai sumindo, tela inclinando, interface tremendo e poeira do teto.
func quake(amp: float, time: float) -> void:
	quake_amp = amp
	quake_len = time
	quake_t = time
	hitstop(0.08)
	Som.play("thunder", -3.0, 0.05, 0.55)
	# pedrinhas e pó se soltam do teto
	var p := Fx.embers(Color.WHITE, 90, Vector3(10.0, 0.6, 1.6), 1.3, 1.5)
	p.preprocess = 0.0
	p.one_shot = true
	p.explosiveness = 0.55
	var pm: ParticleProcessMaterial = p.process_material
	pm.direction = Vector3(0, -1, 0)
	pm.gravity = Vector3(0, -13.0, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.8
	pm.color_ramp = null
	var q := QuadMesh.new()
	q.size = Vector2(0.11, 0.11)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("#8f8798")
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.draw_pass_1 = q
	p.position = Vector3(cam_focus.x, cam_focus.y + 5.0, 0.0)
	p.visibility_aabb = AABB(Vector3(-14, -16, -4), Vector3(28, 20, 8))
	level_root.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	for t in torches:
		var l: OmniLight3D = t["light"]
		if absf(l.global_position.x - cam_focus.x) < 14.0:
			Fx.burst(level_root, l.global_position, l.light_color, 10, 3.5, 0.6)


func _update_quake(delta: float) -> void:
	if quake_t <= 0.0:
		return
	quake_t -= delta
	if quake_t <= 0.0:
		hud.offset = Vector2.ZERO
		return
	var k := quake_t / quake_len
	var a := quake_amp * k * k
	var e := quake_len - quake_t
	camera.position += Vector3(sin(e * 71.0) * 0.16, -cos(e * 58.0) * 0.34, 0.0) * a
	camera.rotate_object_local(Vector3.BACK, sin(e * 47.0) * 0.022 * a)
	hud.offset = Vector2(sin(e * 83.0) * 7.0, -cos(e * 64.0) * 11.0) * a


func in_intro() -> bool:
	return arena != null and arena.intro


func _physics_process(delta: float) -> void:
	_update_enemy_shots(delta)
	_update_waves(delta)
	for pr in projectiles.duplicate():
		var n: Node3D = pr["node"]
		var dir: float = pr["dir"]
		pr["life"] = float(pr["life"]) - delta
		n.position.x += dir * 24.0 * delta
		n.rotation.z = rng.randf_range(-0.12, 0.12)
		var hit := false
		for e in enemies.duplicate():
			if not is_instance_valid(e) or e.dead:
				continue
			var c: Vector2 = e.center()
			if absf(c.x - n.position.x) < e.half.x + 0.5 and absf(c.y - n.position.y) < e.half.y + 0.3:
				# raio à distância: mais fraco que o combo (12-26); o presente de Xangô o fortalece
				var dmg := rng.randi_range(10, 12) if state.bolt_unlocked else rng.randi_range(7, 9)
				e.take_hit(dmg, dir, false, rng.randf() < 0.15)
				if state.has_relic("corrente"):
					_chain_lightning(e, dmg)
				hit = true
				break
		if not hit and hit_breakables(n.position.x, n.position.y, 0.4, 0.3):
			hit = true
		if hit or float(pr["life"]) <= 0.0 or _solid_at(n.position):
			Fx.burst(level_root, n.position, Color("#44e6de"), 24, 6.0, 0.5)
			Fx.flash_light(level_root, n.position, Color("#44e6de"), 5.0, 5.0, 0.25)
			if hit:
				shake = maxf(shake, 0.4)
				hitstop(0.06)
			n.queue_free()
			projectiles.erase(pr)


# ================================================================ Combate (chamado por Zeus e inimigos)

## Congela o jogo por um instante no impacto: dá "peso" ao golpe.
func hitstop(duration: float) -> void:
	hitstop_depth += 1
	Engine.time_scale = 0.04
	await get_tree().create_timer(duration, true, false, true).timeout
	hitstop_depth -= 1
	if hitstop_depth <= 0:
		hitstop_depth = 0
		Engine.time_scale = 1.0


func spawn_slash(pos: Vector3, dir: int, step: int, color := Color(0, 0, 0, 0), size := 1.0) -> void:
	var colors := [Color("#ffd36b"), Color("#ffe39a"), Color("#7ff8f0")]
	var col: Color = color if color.a > 0.0 else colors[clampi(step, 0, 2)]
	var big := step == 2
	var mesh := Fx.arc_mesh(0.7 if big else 0.55, 1.45 if big else 1.05, -1.35, 1.35, 20)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := Fx.glow_mat(col, 4.5 if big else 3.2)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.scale = Vector3(float(dir), -1.0 if step == 1 else 1.0, 1.0) * size
	mi.rotation.z = (0.25 if step == 0 else -0.25 if step == 1 else 0.0) * dir
	level_root.add_child(mi)
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", mi.scale * 1.18, 0.16)
	tw.tween_method(func(v: float): mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.18)
	tw.chain().tween_callback(mi.queue_free)


func spawn_bolt(pos: Vector3, dir: int) -> void:
	Som.play("bolt", -3.0)
	var n := Node3D.new()
	n.position = pos
	level_root.add_child(n)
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
	var l := OmniLight3D.new()
	l.light_color = Color("#44e6de")
	l.light_energy = 3.0
	l.omni_range = 5.0
	n.add_child(l)
	projectiles.append({"node": n, "dir": float(dir), "life": 0.9})
	Fx.flash_light(level_root, pos, Color("#44e6de"), 4.0, 4.0, 0.15)
	shake = maxf(shake, 0.2)


func on_enemy_killed(e, reward: bool) -> void:
	enemies.erase(e)
	if reward:
		var gain := 25 if e == boss else (10 if e.kind == "portal" else (3 if e.kind == "flyer" else 5))
		if e.kind == "portal":
			hud.toast("Portal fechado! As ondas pararam.")
			shake = maxf(shake, 0.8)
		var c: Vector2 = e.center()
		spawn_energy(Vector3(c.x, c.y, 0.3), gain)
		add_score(int(Data.SCORE.get(e.kind, 80)) if e != boss else int(Data.SCORE["boss"]))
		if player and not player.dead and state.has_relic("semente"):
			player.hp = mini(player.max_hp, player.hp + 3)
			Fx.damage_number(level_root, player.global_position + Vector3(0, 2.2, 0.6), "+3", Color("#7dffa8"), false)
		if player and not player.dead:
			player.add_special(30.0 if e == boss else (22.0 if e.kind == "portal" else 12.0))

		# às vezes o vilão solta uma gota de cura (mais fácil quando a vida está baixa)
		var low: bool = player != null and player.hp < player.max_hp * 0.4
		if e.kind != "dummy" and e.kind != "tentacle" and rng.randf() < (0.3 if low else 0.14):
			spawn_drop("heal_small", Vector3(c.x, c.y, 0.0))
		if e.kind == "portal" or e == boss:
			spawn_drop("heal_big", Vector3(c.x, c.y, 0.0))
	if e == boss:
		_open_cage()


## Queda no abismo. Devolve true se o herói continua (volta para a borda), false se acabaram as vidas.
func on_pit_fall() -> bool:
	if tutorial:
		hud.toast("Caiu! No treino você não perde vidas.")
		return true
	if in_hook_zone(player.global_position.x, 2.0) or in_hook_zone(player.safe_pos.x, 5.0):
		# desafio dos ganchos: errar custa saúde, não uma vida inteira
		var cost := int(player.max_hp * 0.2)
		if player.hp > cost:
			player.hp -= cost
			Som.play("hurt")
			hud.toast("Caiu! Espaço perto do gancho prende; Espaço de novo solta.")
			return true
		player.hp = player.max_hp      # sem saúde: aí sim custa uma vida
	var alive: bool = state.lose_life()
	if alive:
		Som.play("life_lost")
		hud.banner("CAIU NO ABISMO", "-1 vida · Vidas restantes: %d" % state.lives)
		hud.flash_lives()
		return true
	_game_over_sequence()
	return false


func on_player_died() -> void:
	if game_over:
		return
	game_over = true
	shake = 1.0
	if tutorial:
		# no treino não se perde vida: recomeça na hora
		hud.banner("TENTE DE NOVO", "No treino você não perde vidas")
		await get_tree().create_timer(1.6, true, false, true).timeout
		Engine.time_scale = 1.0
		get_tree().reload_current_scene()
		return
	_death_slowmo()
	var alive: bool = state.lose_life()
	if not alive:
		_game_over_sequence()
		return
	var who := String(player.hero["name"]).to_upper()
	if alive:
		hud.banner("%s CAIU" % who, "Vidas restantes: %d · A sombra reergue o labirinto..." % state.lives)
	else:
		hud.banner("FIM DE JOGO", "Todas as vidas se foram")
	await get_tree().create_timer(2.8, true, false, true).timeout
	Engine.time_scale = 1.0
	if alive:
		get_tree().reload_current_scene()
	else:
		state.lives = state.max_lives()
		state.run_count = 0
		state.go_dialogue(Data.GAME_OVER, "res://map.tscn")


## Câmera lenta enquanto os pixels do herói voam (depois do hit-stop do golpe).
func _death_slowmo() -> void:
	await get_tree().create_timer(0.1, true, false, true).timeout
	Engine.time_scale = 0.35
	await get_tree().create_timer(0.7, true, false, true).timeout
	Engine.time_scale = 1.0


func _game_over_sequence() -> void:
	game_over = true
	shake = 1.0
	Som.music("", 1.5)
	hud.banner("FIM DE JOGO", "Todas as vidas se foram")
	state.last_defeat = {"hero": state.hero, "phase": state.phase, "score": score, "time": int(phase_time)}
	await get_tree().create_timer(2.4, true, false, true).timeout
	Engine.time_scale = 1.0
	Ui.fade_to(self, "res://gameover.tscn")     # a tela de fim de jogo restaura as vidas


func _open_cage() -> void:
	rescued = true
	boss_visible = false
	Som.music("", 0.8)
	Som.play("cage_open")
	Som.play("victory", -2.0, 0.0)
	shake = 1.2
	hitstop(0.3)
	var center := god_pivot.global_position + Vector3(0, 1.1, 0)
	Fx.flash_light(level_root, center + Vector3(0, 0, 1.0), Color(1, 1, 1), 8.0, 9.0, 0.6)
	Fx.burst(level_root, center, Color("#b89cff"), 70, 7.0, 0.9)
	Fx.burst(level_root, center, Color("#ffd36b"), 40, 5.0, 1.0)
	for bar in cage_bars:
		var b: Node3D = bar
		var away := Vector3(b.position.x, 0.8, b.position.z + 0.4).normalized()
		var tw := b.create_tween()
		tw.set_parallel(true)
		tw.tween_property(b, "position", b.position + away * 3.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector3.ONE * 0.01, 0.5)
		tw.chain().tween_callback(b.queue_free)
	cage_light.light_color = Color("#ffd36b")
	cage_light.light_energy = 2.4
	var jump := god_pivot.create_tween()
	jump.tween_property(god_pivot, "position:y", 0.9, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	jump.tween_property(god_pivot, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	spawn_energy(god_pivot.global_position + Vector3(0, 1.0, 0.3), 30)
	state.rescue(god_id)
	# fim da Mata dos Ecos: em vez da conversa, um braço da sombra puxa o herói para as Raízes do Mundo
	abducting = state.phase == 1 and Data.CURRENT_CHAPTER == 1
	var name: String = Data.NAMES[god_id]
	hud.banner("%s LIBERTADO!" % name.to_upper(), "Presente: %s · +30 de energia" % Data.GODS[god_id]["gift"])
	# Bônus de fim de fase: fase concluída + rapidez + vidas que sobraram.
	var time_bonus := maxi(0, 3000 - int(phase_time) * 10)
	var life_bonus: int = state.lives * Data.SCORE_LIFE
	score += Data.SCORE_CLEAR + time_bonus + life_bonus
	var record: bool = state.record_score(state.phase, score)
	if "--autoplay" in OS.get_cmdline_user_args():
		print("PONTOS fase %d: %d (combo max %d, parries %d)" % [state.phase, score, best_combo, parries])
	hud.show_results({"score": score, "clear": Data.SCORE_CLEAR, "time": time_bonus, "secs": int(phase_time),
		"lives": life_bonus, "combo": best_combo, "parries": parries, "record": record, "best": state.best_score(state.phase)})
	await get_tree().create_timer(1.2).timeout
	if abducting:
		_abduct()
		return
	hud.toast("Aproxime-se e aperte E para falar com %s" % name)


## Um portal se abre atrás do herói, um tentáculo 3D sai dele, se enrola no herói e o arrasta para dentro.
func _abduct() -> void:
	await get_tree().create_timer(2.6).timeout
	if game_over or leaving or player == null or player.dead:
		return
	leaving = true
	var fy: float = arena.floor_y if arena != null else player.global_position.y
	var side := 1.0 if player.global_position.x < final_col + 16.0 else -1.0
	var frames := Art.frames("portal_idle", 8)
	var pp := Vector3(player.global_position.x + side * 5.0, fy, -0.7)
	var por := Art.sprite(frames[0], 1.35, false)
	por.modulate = Color(1.5, 1.1, 1.7)
	var holder := Node3D.new()
	holder.position = pp
	level_root.add_child(holder)
	holder.add_child(por)
	holder.scale = Vector3(0.05, 0.05, 1.0)
	holder.create_tween().tween_property(holder, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var glow := OmniLight3D.new()
	glow.light_color = Color("#9a6bff")
	glow.light_energy = 5.0
	glow.omni_range = 9.0
	glow.position = Vector3(0, 2.0, 1.2)
	holder.add_child(glow)
	Som.music("", 0.6)
	Som.play("portal_open")
	quake(0.7, 1.1)
	hud.say_lines(_lines([["curupira", "Cuidado! Atrás de você!"]]))
	var arm = load("res://scripts/tentacle3d.gd").new()
	arm.thick = 0.42
	arm.tip = 0.42
	hud.cinema(true)
	cut_shot = {"x": (pp.x + player.global_position.x) * 0.5, "y": fy + 1.9, "dist": 10.5, "yaw": side * 0.12, "rate": 3.0}
	arm.visible = false
	level_root.add_child(arm)
	var mouth := pp + Vector3(0, 2.0, 0.1)
	var t := 0.0
	var held := false
	var start := Vector3.ZERO
	while t < 3.05:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		por.texture = frames[int(time * 10.0) % 8]
		if t < 0.7:
			continue
		if t > 1.3 and not held:
			held = true
			player.set_physics_process(false)
			player.velocity = Vector3.ZERO
			start = player.global_position
			if not player.anim_hurt.is_empty():
				player.sprite.texture = player.anim_hurt[0]
			Som.play("hurt")
			Som.play("hit_heavy", -3.0)
			shake = maxf(shake, 0.8)
			Fx.burst(level_root, start + Vector3(0, 0.8, 0.3), Color("#b89cff"), 40, 5.0, 0.6)
		var lift := smoothstep(1.35, 1.85, t) * 1.5
		var pull := pow(clampf((t - 2.35) / 0.6, 0.0, 1.0), 2.2)
		if held:
			player.global_position = (start + Vector3(sin(time * 26.0) * 0.05, lift, 0.0)).lerp(mouth - Vector3(0, 0.6, 0), pull)
			player.pivot.scale = Vector3.ONE * lerpf(1.0, 0.12, pull * pull)
			player.pivot.rotation.z = sin(time * 9.0) * 0.12 - side * pull * 0.9
		var c: Vector3 = player.global_position + Vector3(0, 0.75, 0)
		var out := smoothstep(0.7, 1.3, t)
		var ctrl: Array = [mouth + Vector3(side * 0.6, 0, -0.5), mouth]
		var arch := 1.7 * (1.0 - pull) * (1.0 + 0.15 * sin(time * 5.0))
		var tip: Vector3 = mouth.lerp(c + Vector3(side * 0.7, -0.1, 0.0), out)
		ctrl.append(mouth.lerp(tip, 0.4) + Vector3(0, arch * out, 0.3))
		ctrl.append(mouth.lerp(tip, 0.75) + Vector3(0, arch * 0.6 * out, 0.4))
		ctrl.append(tip)
		# a ponta se enrola no herói
		var wrap := smoothstep(1.2, 1.45, t) * (1.0 - pull * 0.8)
		for i in 5:
			var a := (0.0 if side > 0.0 else PI) + side * (i + 1) * 1.35
			ctrl.append(tip.lerp(c + Vector3(cos(a) * 0.62, -0.12 - i * 0.09, sin(a) * 0.55), wrap) + Vector3(-side * 0.12 * i, 0.12 * i, 0.0) * (1.0 - wrap))
		arm.visible = true
		arm.bend(ctrl, Vector3(0, -1, 0.3))
	player.visible = false
	arm.visible = false
	Som.play("portal_close")
	Fx.flash_light(level_root, mouth + Vector3(0, 0, 1.0), Color("#c9a8ff"), 9.0, 12.0, 0.6)
	Fx.burst(level_root, mouth, Color("#b06bff"), 80, 8.0, 0.8)
	shake = 1.0
	var shut := holder.create_tween()
	shut.tween_property(holder, "scale", Vector3(0.02, 1.4, 1.0), 0.3)
	shut.tween_callback(holder.queue_free)
	await get_tree().create_timer(0.6).timeout
	state.pending_deep = {"god": god_id}
	state.run_count = 0
	Ui.fade_to(self, "res://deep.tscn")


# ================================================================ Fase 0 (treino)

func _make_sign(base: Vector3, id: String) -> void:
	var post := _box(base + Vector3(0, 0.55, -0.6), Vector3(0.12, 1.1, 0.12), mat_bronze, false)
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var board := _box(base + Vector3(0, 1.25, -0.6), Vector3(1.3, 0.55, 0.08), mat_marble, false)
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# o texto do comando aparece nítido no HUD quando o herói chega perto (ver _update_tutorial)
	var gem := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.35, 0.35)
	gem.mesh = q
	gem.material_override = Fx.glow_mat(Color("#7ff8f0"), 2.5, true)
	gem.position = base + Vector3(0, 1.25, -0.5)
	level_root.add_child(gem)
	signs.append({"pos": base, "id": id, "done": false})


func _make_exit(base: Vector3) -> void:
	# Anel de luz dourada: a saída do treino.
	var ring := MeshInstance3D.new()
	ring.mesh = Fx.arc_mesh(0.95, 1.15, 0.0, TAU, 40)
	ring.material_override = Fx.glow_mat(Color("#ffd36b"), 3.5)
	ring.position = base + Vector3(0, 1.25, 0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level_root.add_child(ring)
	var core := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.9, 1.9)
	core.mesh = q
	core.material_override = Fx.glow_mat(Color("#fff1c8"), 0.9, true)
	core.position = base + Vector3(0, 1.25, -0.05)
	level_root.add_child(core)
	var l := OmniLight3D.new()
	l.light_color = Color("#ffd36b")
	l.light_energy = 2.0
	l.omni_range = 5.0
	l.position = base + Vector3(0, 1.3, 1.0)
	level_root.add_child(l)
	var em := Fx.embers(Color("#ffd36b"), 20, Vector3(0.8, 0.8, 0.1), 1.5)
	em.position = base + Vector3(0, 1.2, 0)
	level_root.add_child(em)


func _update_tutorial() -> void:
	if player == null or player.dead or leaving:
		return
	if player.hp < player.max_hp * 0.35:
		player.hp = player.max_hp     # no treino o Oráculo protege o herói
	var p: Vector3 = player.global_position
	var hint := ""
	for sg in signs:
		if p.x > sg["pos"].x - 3.0 and p.x < sg["pos"].x + 9.0:
			hint = Data.TUTORIAL_SIGNS[sg["id"]][0]
	hud.set_hint(hint)
	for sg in signs:
		if not sg["done"] and absf(p.x - sg["pos"].x) < 1.6 and absf(p.y - sg["pos"].y) < 2.5:
			sg["done"] = true
			hud.say_lines([_line("narrador", Data.TUTORIAL_SIGNS[sg["id"]][1])])
			if sg["id"] == "6":
				player.special = player.SPECIAL_MAX
	if exit_pos != Vector3.INF and absf(p.x - exit_pos.x) < 0.9 and absf(p.y - exit_pos.y) < 2.0:
		leaving = true
		state.tutorial_done = true
		state.save_game()
		Fx.flash_light(level_root, exit_pos + Vector3(0, 1.3, 1.2), Color("#ffd36b"), 8.0, 8.0, 0.5)
		await get_tree().create_timer(0.4).timeout
		state.run_count = 0
		state.map_node = 0
		state.go_dialogue(Data.TUTORIAL_END, "res://map.tscn")


## Pode falar com o deus libertado? (perto da prisão aberta)
func can_interact() -> bool:
	if not rescued or abducting or leaving or player == null or player.dead or god_pivot == null:
		return false
	var d: Vector3 = god_pivot.global_position - player.global_position
	return absf(d.x) < 2.6 and absf(d.y) < 2.5


func _talk_to_god() -> void:
	leaving = true
	player.velocity = Vector3.ZERO
	Fx.flash_light(level_root, god_pivot.global_position + Vector3(0, 1.2, 1.2), Color("#ffd36b"), 6.0, 6.0, 0.5)
	await get_tree().create_timer(0.35).timeout
	state.run_count = 0
	state.lives = state.max_lives()
	state.map_node = state.phase
	state.go_dialogue(state.thanks_lines(god_id), "res://map.tscn")


# ================================================================ História (de Story.swift)

func _line(who: String, text: String) -> Dictionary:
	var portrait = null
	if Data.TALK.has(who):
		portrait = Art.tex(Data.TALK[who] + "_talk_01")
	return {"name": Data.NAMES.get(who, who), "text": text, "portrait": portrait}


func _lines(pairs: Array) -> Array:
	var out: Array = []
	for p in pairs:
		out.append(_line(p[0], p[1]))
	return out


# ================================================================ Especiais dos heróis

## Zeus · Tempestade do Olimpo: um raio cai em cada vilão à vista.
func special_storm(p) -> void:
	shake = maxf(shake, 1.0)
	Fx.flash_light(level_root, p.global_position + Vector3(0, 4, 2), Color("#bff8ff"), 10.0, 14.0, 0.5)
	var targets: Array = []
	for e in enemies:
		if is_instance_valid(e) and not e.dead and absf(e.global_position.x - p.global_position.x) < 12.0:
			targets.append(e)
	if targets.is_empty():
		_strike(p.global_position + Vector3(p.facing * 3.0, 0, 0), null, 0)
	var delay := 0.0
	for e in targets:
		_strike_later(e, delay, int(48 * p.dmg_mult))
		delay += 0.09


func _strike_later(e, delay: float, dmg: int) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	if is_instance_valid(e) and not e.dead:
		_strike(e.global_position, e, dmg)


func _strike(at: Vector3, e, dmg: int) -> void:
	Som.play("thunder", -4.0, 0.15)
	var bolt := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.22, 14.0, 0.22)
	bolt.mesh = bm
	var mat := Fx.glow_mat(Color("#bff8ff"), 7.0)
	bolt.material_override = mat
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolt.position = Vector3(at.x, at.y + 7.0, 0.3)
	level_root.add_child(bolt)
	var tw := bolt.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.3)
	tw.tween_callback(bolt.queue_free)
	Fx.burst(level_root, at + Vector3(0, 0.6, 0.3), Color("#7ff8f0"), 30, 7.0, 0.5)
	Fx.flash_light(level_root, at + Vector3(0, 1.5, 1.0), Color("#7ff8f0"), 7.0, 6.0, 0.25)
	if e != null:
		e.take_hit(dmg, 1.0 if rng.randf() < 0.5 else -1.0, true, rng.randf() < 0.35)
	hitstop(0.04)


## Iansã · Vendaval: um tornado avança à frente dela e acerta os vilões várias vezes, puxando-os junto.
func special_wind(p) -> void:
	shake = maxf(shake, 0.8)
	var dir: float = float(p.facing)
	var start: Vector3 = p.global_position + Vector3(dir * 1.0, 0, 0)
	var tornado := Node3D.new()
	tornado.position = start + Vector3(0, 0.2, 0.3)
	level_root.add_child(tornado)
	var mats: Array = []
	for k in 4:
		var ring := MeshInstance3D.new()
		ring.mesh = Fx.arc_mesh(0.3 + k * 0.22, 0.42 + k * 0.24, 0.0, TAU * 0.8, 18)
		var m := Fx.glow_mat(p.fx_color.lightened(0.55) if k % 2 == 0 else p.fx_color, 2.4)
		ring.material_override = m
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position.y = 0.3 + k * 0.55
		ring.rotation.x = PI * 0.5
		tornado.add_child(ring)
		mats.append(m)
	var hit_times := {}
	var dur := 1.0
	var tw := tornado.create_tween()
	tw.tween_method(func(v: float):
		tornado.position.x = start.x + dir * 8.0 * v
		tornado.rotation.y = v * 40.0
		for e in enemies.duplicate():
			if not is_instance_valid(e) or e.dead:
				continue
			var ec: Vector2 = e.center()
			if absf(ec.x - tornado.position.x) < 1.6 and absf(ec.y - tornado.position.y - 1.0) < 2.4:
				var last: float = hit_times.get(e, -1.0)
				if v - last > 0.22:
					hit_times[e] = v
					e.take_hit(int(22 * p.dmg_mult), dir, false, rng.randf() < 0.2)
					if not e.dead and e.kind != "portal" and e.kind != "boss":
						e.global_position.x = lerpf(e.global_position.x, tornado.position.x, 0.5)
		, 0.0, 1.0, dur)
	tw.tween_method(func(f: float):
		for m in mats:
			m.set_shader_parameter("fade", f), 1.0, 0.0, 0.25)
	tw.tween_callback(tornado.queue_free)
	Fx.burst(level_root, start + Vector3(0, 1, 0.3), p.fx_color.lightened(0.55), 40, 6.0, 0.6)


## Oxalá · Luz da Criação: cúpula de luz que cura o herói e fere todos os vilões por perto.
func special_light(p) -> void:
	var c: Vector3 = p.global_position
	p.hp = mini(p.max_hp, p.hp + 35)
	Fx.damage_number(level_root, c + Vector3(0, 2.2, 0.6), "+35", Color("#7dffa8"), true)
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	dome.mesh = sm
	var mat := Fx.glow_mat(p.fx_color.lightened(0.8), 1.2)
	dome.material_override = mat
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.position = c + Vector3(0, 0.6, 0)
	dome.scale = Vector3.ONE * 0.3
	level_root.add_child(dome)
	var tw := dome.create_tween()
	tw.set_parallel(true)
	tw.tween_property(dome, "scale", Vector3(7.0, 5.0, 2.0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float): mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.7)
	tw.chain().tween_callback(dome.queue_free)
	Fx.flash_light(level_root, c + Vector3(0, 1.5, 1.5), p.fx_color.lightened(0.8), 10.0, 12.0, 0.6)
	Fx.burst(level_root, c + Vector3(0, 1.0, 0.3), p.fx_color.lightened(0.9), 60, 7.0, 0.8)
	shake = maxf(shake, 0.7)
	for e in enemies.duplicate():
		if not is_instance_valid(e) or e.dead:
			continue
		var d: Vector3 = e.global_position - c
		if absf(d.x) < 7.0 and absf(d.y) < 4.5:
			e.take_hit(int(45 * p.dmg_mult), signf(d.x) if d.x != 0.0 else 1.0, true, false)


## Xangô · Machado da Justiça: golpe no chão com onda de fogo e trovão dos dois lados.
func special_quake(p) -> void:
	shake = maxf(shake, 1.3)
	hitstop(0.12)
	var c: Vector3 = p.global_position
	for dir in [-1, 1]:
		for k in 4:
			spawn_slash(c + Vector3(dir * (0.8 + k * 1.3), 0.4, 0.35), dir, 2, p.fx_color if k % 2 == 0 else p.fx_color.lightened(0.45), 1.0 + k * 0.2)
	Fx.flash_light(level_root, c + Vector3(0, 1.2, 1.2), p.fx_color, 9.0, 10.0, 0.4)
	Fx.burst(level_root, c + Vector3(0, 0.3, 0.3), p.fx_color.lightened(0.2), 60, 9.0, 0.7)
	for e in enemies.duplicate():
		if not is_instance_valid(e) or e.dead:
			continue
		var d: Vector3 = e.global_position - c
		if absf(d.x) < 6.5 and absf(d.y) < 3.5:
			e.take_hit(int(60 * p.dmg_mult), signf(d.x) if d.x != 0.0 else 1.0, true, rng.randf() < 0.3)


# ================================================================ Portais, magias inimigas e romãs

func spawn_from_portal(kind: String, pos: Vector3):
	var e = _spawn_enemy(kind, pos)
	e.state = "chase" if kind != "caster" else "patrol"
	Fx.burst(level_root, pos + Vector3(0, 0.8, 0.3), Color("#6fd8ff"), 30, 5.0, 0.6)
	Fx.flash_light(level_root, pos + Vector3(0, 1.0, 0.8), Color("#6fd8ff"), 4.0, 5.0, 0.3)
	e.pivot.scale = Vector3(0.1, 0.1, 1.0)
	return e


func on_portal_opened(_portal) -> void:
	Som.play("portal_open", -4.0)
	if not portal_hint_shown:
		portal_hint_shown = true
		hud.toast("Um portal se abriu: vilões de outras mitologias atravessam! Destrua o portal.")


func spawn_enemy_shot(from: Vector3, dir: Vector3, dmg: int, color := Color("#ff6a2a"), speed := 7.5, owner = null) -> void:
	Som.play("enemy_shot", -6.0)
	var n := Node3D.new()
	n.position = from
	level_root.add_child(n)
	var ball := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 0.7)
	ball.mesh = q
	ball.material_override = Fx.glow_mat(color, 4.0, true)
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(ball)
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = 2.0
	l.omni_range = 3.5
	n.add_child(l)
	var trail := Fx.embers(color.lightened(0.3), 16, Vector3(0.1, 0.1, 0.05), 0.5, 0.3, 3.0)
	n.add_child(trail)
	enemy_shots.append({"node": n, "vel": dir * speed, "life": 3.0, "dmg": dmg, "color": color, "owner": owner, "ball": ball, "light": l})


func _update_enemy_shots(delta: float) -> void:
	for sh in enemy_shots.duplicate():
		var n: Node3D = sh["node"]
		var v: Vector3 = sh["vel"]
		n.position += v * delta
		sh["life"] = float(sh["life"]) - delta
		var pc: Vector2 = player.center()
		if sh.get("reflected", false):
			# tiro devolvido pelo parry: agora fere os vilões (dano dobrado)
			var hit_enemy := false
			for e in enemies.duplicate():
				if is_instance_valid(e) and not e.dead:
					var ec: Vector2 = e.center()
					if absf(ec.x - n.position.x) < e.half.x + 0.3 and absf(ec.y - n.position.y) < e.half.y + 0.3:
						if e.kind == "boss" and not e.dead:
							e.orb_returned()      # o próprio orbe abre a couraça
						e.take_hit(int(sh["dmg"]) * 2, signf(v.x), true, true)
						if "--autoplay" in OS.get_cmdline_user_args():
							print("TIRO DEVOLVIDO ACERTOU %s" % e.kind)
						hit_enemy = true
						break
			if hit_enemy or float(sh["life"]) <= 0.0 or _solid_at(n.position):
				Fx.burst(level_root, n.position, Color("#fff1c8"), 24, 5.0, 0.4)
				n.queue_free()
				enemy_shots.erase(sh)
			continue
		var hit_player: bool = not player.dead and absf(pc.x - n.position.x) < player.half.x + 0.25 and absf(pc.y - n.position.y) < player.half.y + 0.25
		# APARADO: com o parry ativo, o tiro é devolvido já de perto (não precisa encostar no herói)
		if player.parry_t > 0.0 and not player.dead and Vector2(n.position.x, n.position.y).distance_to(pc) < PARRY_SHOT_RADIUS:
			_reflect_shot(sh)
			player.parry_success(null, n.position.x)
			continue
		if hit_player:
			player.take_damage(int(sh["dmg"]), n.position.x)
		if hit_player or float(sh["life"]) <= 0.0 or _solid_at(n.position):
			Fx.burst(level_root, n.position, sh["color"], 16, 4.0, 0.4)
			n.queue_free()
			enemy_shots.erase(sh)


func _make_pickup(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	level_root.add_child(root)
	var spr := Art.sprite(Art.tex("pomegranate"), 0.9, false)   # power-up menor no cenário
	spr.position.y = 0.0
	root.add_child(spr)
	var l := OmniLight3D.new()
	l.light_color = Color("#ff4d6d")
	l.light_energy = 0.7
	l.omni_range = 1.6
	l.position = Vector3(0, 0, 0.6)
	root.add_child(l)
	pickups.append({"node": root, "y": pos.y})


func _update_pickups() -> void:
	if player == null:
		return
	for pk in pickups.duplicate():
		var n: Node3D = pk["node"]
		n.position.y = float(pk["y"]) + sin(time * 3.0) * 0.12
		var pc: Vector2 = player.center()
		if absf(pc.x - n.position.x) < 0.7 and absf(pc.y - n.position.y) < 1.0 and player.hp < player.max_hp:
			player.hp = mini(player.max_hp, player.hp + 25)
			Som.play("heal")
			Fx.damage_number(level_root, n.position + Vector3(0, 0.6, 0.6), "+25", Color("#7dffa8"), true)
			Fx.burst(level_root, n.position, Color("#ff4d6d"), 20, 3.0, 0.5)
			n.queue_free()
			pickups.erase(pk)



# ================================================================ Pontos, parry e relíquias

## Multiplicador de pontos pelo combo: +5% por acerto seguido, até x3.
func score_mult() -> float:
	return 1.0 + minf(float(combo), 40.0) * 0.05


func add_score(base: int) -> void:
	if tutorial:
		return
	score += int(base * score_mult())


func register_hit() -> void:
	combo += 1
	combo_t = 3.0
	best_combo = maxi(best_combo, combo)


func on_player_hurt() -> void:
	combo = 0
	if "--bosslog" in OS.get_cmdline_user_args() and boss_visible:
		print("ZEUS ATINGIDO pelo Guardião (estado %s, parry_t=%.2f, cd=%.2f, chão=%s) frame=%d" % [boss.state, player.parry_t, player.parry_cd, player.is_on_floor(), Engine.get_physics_frames()])
	if "--bossunder" in OS.get_cmdline_user_args():
		print("HEROI ATINGIDO frame=%d" % Engine.get_physics_frames())


func on_parry(p, source) -> void:
	parries += 1
	if "--autoplay" in OS.get_cmdline_user_args():
		print("PARRY ", source.kind if source != null and is_instance_valid(source) else "tiro")
	register_hit()
	add_score(Data.SCORE_PARRY)
	p.add_special(15.0)
	var at: Vector3 = p.global_position + Vector3(p.facing * 0.5, 0.9, 0.4)
	spawn_slash(at, p.facing, 2, Color("#fff1c8"), 1.4)
	Fx.burst(level_root, at, Color("#ffe39a"), 36, 6.0, 0.45)
	Fx.flash_light(level_root, at + Vector3(0, 0, 0.8), Color("#fff1c8"), 7.0, 6.0, 0.25)
	Fx.damage_number(level_root, at + Vector3(0, 1.0, 0.3), "PARRY!", Color("#ffe39a"), true)
	shake = maxf(shake, 0.5)
	hitstop(0.13)
	if source != null and is_instance_valid(source) and not source.dead:
		source.parried(1.4)
	if state.has_relic("egide"):
		# Égide: onda de choque em volta do herói
		spawn_slash(p.global_position + Vector3(0, 0.8, 0.3), 1, 2, Color("#44e6de"), 2.6)
		spawn_slash(p.global_position + Vector3(0, 0.8, 0.3), -1, 2, Color("#44e6de"), 2.6)
		for e in enemies.duplicate():
			if is_instance_valid(e) and not e.dead and e.global_position.distance_to(p.global_position) < 3.6:
				e.take_hit(int(22 * p.dmg_mult), signf(e.global_position.x - p.global_position.x), true, false)


## Queda do Martelo: impacto no chão.
func slam_impact(pos: Vector3, dmg: int) -> void:
	shake = maxf(shake, 0.9)
	hitstop(0.07)
	Fx.burst(level_root, pos + Vector3(0, 0.1, 0.3), Color("#d9c7a0"), 50, 7.0, 0.6)
	Fx.flash_light(level_root, pos + Vector3(0, 0.6, 1.0), Color("#ffe9c4"), 5.0, 6.0, 0.3)
	spawn_slash(pos + Vector3(0, 0.15, 0.3), 1, 2, Color("#d9c7a0"), 1.8)
	spawn_slash(pos + Vector3(0, 0.15, 0.3), -1, 2, Color("#d9c7a0"), 1.8)
	hit_breakables(pos.x, pos.y + 0.5, 2.4, 1.0)
	for e in enemies.duplicate():
		if is_instance_valid(e) and not e.dead:
			var c: Vector2 = e.center()
			if absf(c.x - pos.x) < 2.7 and absf(c.y - pos.y - 0.6) < 1.6:
				e.take_hit(dmg, signf(c.x - pos.x), true, rng.randf() < 0.2)


## Oxê de Xangô: onda de trovão que corre pelo chão e atravessa os vilões.
func spawn_wave(pos: Vector3, dir: int, dmg: int) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Fx.arc_mesh(0.5, 1.2, -1.2, 1.2, 16)
	var mat := Fx.glow_mat(Color("#ff6a5a"), 4.0)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos + Vector3(0, 0.6, 0.3)
	mi.scale = Vector3(float(dir), 1.0, 1.0)
	level_root.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color("#ff6a5a")
	l.light_energy = 2.0
	l.omni_range = 3.0
	mi.add_child(l)
	waves.append({"node": mi, "mat": mat, "dir": float(dir), "life": 0.55, "dmg": dmg, "hit": []})


func _update_waves(delta: float) -> void:
	for w in waves.duplicate():
		var n: MeshInstance3D = w["node"]
		w["life"] = float(w["life"]) - delta
		n.position.x += float(w["dir"]) * 15.0 * delta
		(w["mat"] as ShaderMaterial).set_shader_parameter("fade", clampf(float(w["life"]) / 0.2, 0.0, 1.0))
		for e in enemies.duplicate():
			if is_instance_valid(e) and not e.dead and not e in w["hit"]:
				var c: Vector2 = e.center()
				if absf(c.x - n.position.x) < e.half.x + 0.6 and absf(c.y - n.position.y) < e.half.y + 0.8:
					w["hit"].append(e)
					e.take_hit(int(w["dmg"]), float(w["dir"]), false, false)
		if float(w["life"]) <= 0.0 or _solid_at(n.position):
			n.queue_free()
			waves.erase(w)


## Raio em Cadeia: o raio salta para mais 2 vilões próximos.
func _chain_lightning(first, dmg: int) -> void:
	var from: Vector3 = first.global_position + Vector3(0, first.half.y, 0)
	var done := [first]
	for i in 2:
		var best = null
		var bd := 6.0
		for e in enemies:
			if is_instance_valid(e) and not e.dead and not e in done:
				var d := from.distance_to(e.global_position + Vector3(0, e.half.y, 0))
				if d < bd:
					bd = d
					best = e
		if best == null:
			return
		var to: Vector3 = best.global_position + Vector3(0, best.half.y, 0)
		_zap(from, to)
		best.take_hit(maxi(1, int(dmg * 0.7)), signf(to.x - from.x), false, false)
		done.append(best)
		from = to


func _zap(a: Vector3, b: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var len := a.distance_to(b)
	bm.size = Vector3(len, 0.08, 0.08)
	mi.mesh = bm
	var mat := Fx.glow_mat(Color("#bff8ff"), 6.0)
	mi.material_override = mat
	mi.position = (a + b) * 0.5 + Vector3(0, 0, 0.3)
	mi.rotation.z = atan2(b.y - a.y, b.x - a.x)
	level_root.add_child(mi)
	var tw := mi.create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.2)
	tw.tween_callback(mi.queue_free)


# ---------------------------------------------------------------- Altares de relíquias

## Coloca até 2 altares com as relíquias da fase que ainda não foram encontradas.
func _place_altars() -> void:
	var todo: Array = []
	for rid in Data.PHASE_RELICS.get(state.phase, []):
		if not rid in state.relics:
			todo.append(rid)
	var fracs := [0.4, 0.72]
	for i in todo.size():
		var target := int(final_col * fracs[i % 2])
		for k in 80:
			var c: int = target + (k + 1) / 2 * (1 if k % 2 == 1 else -1)
			var spot := _standable(c)
			if spot >= 0:
				_make_altar(Vector3(c + 0.5, H - spot - 1, 0.0), todo[i])
				break


## Linha da célula mais baixa onde dá para ficar de pé na coluna c (-1 se não houver).
func _standable(c: int) -> int:
	for r in range(H - 2, 1, -1):
		if not _is_solid_char(_cell(c, r)) and not _is_solid_char(_cell(c, r - 1)) and _is_solid_char(_cell(c, r + 1)) \
				and not _is_solid_char(_cell(c - 1, r)) and not _is_solid_char(_cell(c + 1, r)):
			return r
	return -1


func _make_altar(base: Vector3, rid: String) -> void:
	var info: Dictionary = Data.RELICS[rid]
	var col := Color(info["color"])
	var ped := _box(base + Vector3(0, 0.35, -0.2), Vector3(0.9, 0.7, 0.9), mat_marble, false)
	ped.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(base + Vector3(0, 0.74, -0.2), Vector3(1.05, 0.1, 1.05), mat_bronze, false)
	var root := Node3D.new()
	root.position = base + Vector3(0, 1.3, 0.0)
	level_root.add_child(root)
	var spr := Art.sprite(Art.tex("relic_" + rid), 0.42, false)
	spr.position.y = 0.0
	root.add_child(spr)
	var halo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	halo.mesh = q
	halo.material_override = Fx.glow_mat(col, 0.35, true)
	halo.position = Vector3(0, 0, -0.1)
	root.add_child(halo)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 0.9            # brilho discreto: o altar se mistura com a decoração
	l.omni_range = 2.6
	l.position = Vector3(0, 0, 0.8)
	root.add_child(l)
	var em := Fx.embers(col, 6, Vector3(0.4, 0.4, 0.1), 1.0)
	root.add_child(em)
	altars.append({"node": root, "id": rid, "y": root.position.y})


func _update_altars() -> void:
	if player == null or player.dead:
		return
	for a in altars.duplicate():
		var n: Node3D = a["node"]
		n.position.y = float(a["y"]) + sin(time * 2.4) * 0.12
		n.rotation.y = sin(time * 1.3) * 0.5
		var p: Vector3 = player.global_position
		if absf(p.x - n.position.x) < 1.0 and absf(p.y + 1.0 - n.position.y) < 1.6:
			var rid: String = a["id"]
			var info: Dictionary = Data.RELICS[rid]
			var equipped: bool = state.unlock_relic(rid)
			Som.play("relic")
			altars.erase(a)
			Fx.burst(level_root, n.position, Color(info["color"]), 60, 6.0, 0.8)
			Fx.flash_light(level_root, n.position + Vector3(0, 0, 1.0), Color(info["color"]), 8.0, 7.0, 0.5)
			n.queue_free()
			add_score(300)
			hud.banner("RELÍQUIA: %s" % String(info["name"]).to_upper(), info["desc"])
			hud.refresh_build()
			if equipped:
				hud.toast("Equipada! (%d/%d)  ·  Troque a build no mapa com B" % [state.build.size(), Data.MAX_BUILD])
			else:
				hud.toast("Build cheia: equipe no mapa com B")



# ================================================================ Quebráveis e gotas de cura

const BREAK_KINDS := {
	"pot": {"art": "prop_pot", "hp": 1},
	"amphora": {"art": "prop_amphora", "hp": 1},
	"crate": {"art": "prop_crate", "hp": 2},
	"urn": {"art": "prop_urn", "hp": 3},      # urna amaldiçoada: mais dura, sempre dá cura grande
}


## Espalha vasos pelo caminho (6 a 9), longe do começo e da arena do chefe.
func _place_breakables() -> void:
	var count := rng.randi_range(6, 9)
	var used: Array = []
	for a in altars:
		used.append(int((a["node"] as Node3D).position.x))
	var tries := 0
	while count > 0 and tries < 200:
		tries += 1
		var c := rng.randi_range(8, final_col - 3)
		var near := false
		for u in used:
			if absi(u - c) < 4:
				near = true
		if near:
			continue
		var r := _standable(c)
		if r < 0:
			continue
		var roll := rng.randf()
		var kind := "pot" if roll < 0.4 else ("amphora" if roll < 0.7 else ("crate" if roll < 0.9 else "urn"))
		_make_breakable(Vector3(c + 0.5, H - r - 1, 0.0), kind)
		used.append(c)
		count -= 1


func _make_breakable(base: Vector3, kind: String) -> void:
	var info: Dictionary = BREAK_KINDS[kind]
	var art: String = info["art"]
	if not ResourceLoader.exists("res://assets/%s.png" % art):
		art = "pomegranate"
	var spr := Art.sprite(Art.tex(art), 1.0, true)
	spr.position = base + Vector3(0, spr.position.y, -0.15)
	level_root.add_child(spr)
	breakables.append({"sprite": spr, "kind": kind, "hp": int(info["hp"]), "pos": base,
		"half": Vector2(spr.texture.get_width() * 0.5 * Art.PX, spr.texture.get_height() * 0.5 * Art.PX)})


## Golpes do herói (corpo a corpo, raio, ondas) também acertam os quebráveis. Devolve true se acertou algum.
func hit_breakables(cx: float, cy: float, rx: float, ry: float) -> bool:
	var any := false
	for b in breakables.duplicate():
		var hb: Vector2 = b["half"]
		var p: Vector3 = b["pos"]
		if absf(p.x - cx) < rx + hb.x and absf(p.y + hb.y - cy) < ry + hb.y:
			any = true
			b["hp"] = int(b["hp"]) - 1
			var spr: Sprite3D = b["sprite"]
			if int(b["hp"]) > 0:
				var tw := spr.create_tween()
				tw.tween_property(spr, "modulate", Color(2, 2, 2), 0.05)
				tw.tween_property(spr, "modulate", Color(1, 1, 1), 0.1)
				Fx.burst(level_root, p + Vector3(0, hb.y, 0.3), Color("#e7d4ac"), 8, 3.0, 0.3)
				continue
			_break(b)
	return any


func _break(b: Dictionary) -> void:
	Som.play("break", -2.0)
	breakables.erase(b)
	var spr: Sprite3D = b["sprite"]
	var p: Vector3 = b["pos"]
	Fx.pixel_explode(level_root, spr, false, 1.0)
	spr.queue_free()
	shake = maxf(shake, 0.25)
	add_score(25)
	if ResourceLoader.exists("res://assets/prop_shards.png"):
		var sh := Art.sprite(Art.tex("prop_shards"), 1.0, true)
		sh.position = p + Vector3(0, sh.position.y, -0.2)
		level_root.add_child(sh)
		var tw := sh.create_tween()
		tw.tween_interval(6.0)
		tw.tween_property(sh, "modulate:a", 0.0, 1.0)
		tw.tween_callback(sh.queue_free)
	var at := p + Vector3(0, 0.5, 0)
	var roll := rng.randf()
	match b["kind"]:
		"urn":
			spawn_drop("heal_big", at)
			spawn_drop("coins", at + Vector3(0.4, 0, 0))
		"crate":
			spawn_drop("heal_small" if roll < 0.5 else "coins", at)
			spawn_drop("coins", at + Vector3(-0.3, 0, 0))
		_:
			if roll < 0.55:
				spawn_drop("heal_small", at)
			elif roll < 0.85:
				spawn_drop("coins", at)


## Gota que pula para fora e fica quicando no chão até o herói pegar.
func spawn_drop(kind: String, at: Vector3) -> void:
	var art: String = {"heal_small": "drop_heal_small", "heal_big": "drop_heal_big", "coins": "drop_energy"}[kind]
	if kind == "coins" and not ResourceLoader.exists("res://assets/drop_energy.png"):
		art = "drop_coins"
	if not ResourceLoader.exists("res://assets/%s.png" % art):
		art = "pomegranate"
	var root := Node3D.new()
	root.position = at
	level_root.add_child(root)
	var spr := Art.sprite(Art.tex(art), 0.8 if kind == "heal_small" else (0.6 if kind == "coins" else 1.0), false)
	spr.position.y = 0.0
	root.add_child(spr)
	if true:
		var l := OmniLight3D.new()
		l.light_color = Color("#44e6de") if kind == "coins" else Color("#ff4d6d")
		l.light_energy = 1.2
		l.omni_range = 2.0
		l.position = Vector3(0, 0, 0.6)
		root.add_child(l)
	drops.append({"node": root, "kind": kind, "vel": Vector3(rng.randf_range(-2.5, 2.5), rng.randf_range(5.0, 7.0), 0.0),
		"t": 0.0, "rest": false})


func _update_drops(delta: float) -> void:
	if player == null:
		return
	for d in drops.duplicate():
		var n: Node3D = d["node"]
		d["t"] = float(d["t"]) + delta
		if not d["rest"]:
			var v: Vector3 = d["vel"]
			v.y -= 22.0 * delta
			var np := n.position + v * delta
			if _solid_at(np + Vector3(0, -0.25, 0)) and v.y < 0.0:
				if v.y < -3.0:
					v.y = -v.y * 0.4          # quica
					v.x *= 0.6
				else:
					d["rest"] = true
					v = Vector3.ZERO
					np.y = floorf(np.y - 0.25) + 1.0 + 0.25
			if _solid_at(Vector3(np.x, np.y, 0)):
				v.x = 0.0
				np.x = n.position.x
			d["vel"] = v
			n.position = np
			if n.position.y < -4.0:
				n.queue_free()
				drops.erase(d)
				continue
		else:
			n.get_child(0).position.y = sin(float(d["t"]) * 4.0) * 0.08
		if player.dead or float(d["t"]) < 0.35:
			continue
		var pc: Vector2 = player.center()
		if absf(pc.x - n.position.x) < 0.8 and absf(pc.y - n.position.y) < 1.0:
			var kind: String = d["kind"]
			if kind == "coins":
				spawn_energy(n.position + Vector3(0, 0.3, 0), rng.randi_range(4, 9))
			else:
				if player.hp >= player.max_hp:
					continue          # vida cheia: a gota fica esperando
				var amount := 10 if kind == "heal_small" else 30
				player.hp = mini(player.max_hp, player.hp + amount)
				Som.play("heal")
				Fx.damage_number(level_root, n.position + Vector3(0, 0.6, 0.6), "+%d" % amount, Color("#7dffa8"), true)
				Fx.burst(level_root, n.position, Color("#ff6a8a"), 20, 3.0, 0.5)
			n.queue_free()
			drops.erase(d)



# ================================================================ Energia divina

## Solta `amount` de energia em orbes que se espalham e depois voam até o herói.
func spawn_energy(at: Vector3, amount: int) -> void:
	if amount <= 0:
		return
	var n := clampi(amount / 4, 1, 7)
	var orb_tex: Texture2D = Art.tex("energy_orb") if ResourceLoader.exists("res://assets/energy_orb.png") else null
	for i in n:
		var v := amount / n + (1 if i < amount % n else 0)
		var root := Node3D.new()
		root.position = at
		level_root.add_child(root)
		if orb_tex:
			var spr := Art.sprite(orb_tex, 0.55, false)
			spr.position.y = 0.0
			root.add_child(spr)
		else:
			var m := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 0.09
			sph.height = 0.18
			m.mesh = sph
			m.material_override = Fx.glow_mat(Color("#44e6de"), 4.0)
			root.add_child(m)
		var a := rng.randf_range(0.3, PI - 0.3)
		energy_orbs.append({"node": root, "value": v, "t": 0.0,
			"vel": Vector3(cos(a) * rng.randf_range(2.0, 4.0), sin(a) * rng.randf_range(3.0, 5.5), 0.0)})


func _update_energy(delta: float) -> void:
	for o in energy_orbs.duplicate():
		var n: Node3D = o["node"]
		o["t"] = float(o["t"]) + delta
		var v: Vector3 = o["vel"]
		if float(o["t"]) < 0.35 or player == null or player.dead:
			v *= 1.0 - 4.0 * delta          # espalha e freia
		else:
			var to: Vector3 = player.global_position + Vector3(0, 1.0, 0.3) - n.position
			if to.length() < 0.45:
				state.energia += int(o["value"])
				hud.energy_pulse()
				Som.play("coin", -9.0, 0.08, 1.0 + minf(0.5, combo * 0.02))
				Fx.burst(level_root, n.position, Color("#7ff8f0"), 4, 1.5, 0.2)
				n.queue_free()
				energy_orbs.erase(o)
				continue
			var speed := 6.0 + float(o["t"]) * 22.0
			v = v.lerp(to.normalized() * speed, minf(1.0, 8.0 * delta))
		o["vel"] = v
		n.position += v * delta
		n.scale = Vector3.ONE * (1.0 + 0.15 * sin(float(o["t"]) * 20.0))


# ================================================================ Tentáculos nos fossos

var tentacle_hint_shown := false


## Sorteia alguns fossos comuns; se faltarem, usa os abismos dos ganchos (entre dois ganchos: pega quem balança baixo).
func _place_tentacles() -> void:
	if tutorial:
		return
	var small: Array = []
	var wide: Array = []
	var c := 1
	while c < final_col:
		if _is_solid_char(_cell(c, H - 1)):
			c += 1
			continue
		var c0 := c
		while c < W and not _is_solid_char(_cell(c, H - 1)):
			c += 1
		if c - c0 >= 8:
			wide.append(Vector2(c0, c))
		elif c - c0 >= 3:
			small.append(Vector2(c0, c))
	var spots: Array = []
	for list in [small, wide]:
		for i in range(list.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp = list[i]
			list[i] = list[j]
			list[j] = tmp
		spots.append_array(list)
	for i in mini(Data.TENTACLES[clampi(state.phase, 1, 4) - 1], spots.size()):
		var p: Vector2 = spots[i]
		var x := (p.x + p.y) * 0.5
		if p.y - p.x >= 8.0:
			x = p.x + 7.5            # entre o primeiro e o segundo gancho
			p = Vector2(x - 2.0, x + 2.0)
		var e = TentacleScript.new()
		add_child(e)
		e.pit = p
		e.setup(self, "tentacle", Vector3(x, 0.0, 0.0))
		enemies.append(e)
		if "--hooklog" in OS.get_cmdline_user_args():
			print("TENTACULO no fosso %.0f-%.0f" % [p.x, p.y])


func on_tentacle_seen() -> void:
	if not tentacle_hint_shown:
		tentacle_hint_shown = true
		hud.toast("Tem algo no fosso! Espere o bote e pule, apare (F) ou corte da beirada.")


# ================================================================ Ganchos (parkour sobre o abismo)

const HOOK_RANGE := 3.7
var hooks: Array = []          # {"node", "ring", "mat", "x0", "move", "phase"}
var hook_zones: Array = []     # Vector2(x inicial, x final) de cada abismo com ganchos
var hook_hint_shown := false


## Argola de bronze presa a uma corrente que vem do teto; acende quando dá para se prender.
func _make_hook(pos: Vector3, moving: bool) -> void:
	var root := Node3D.new()
	root.position = pos
	level_root.add_child(root)
	var chain := MeshInstance3D.new()
	chain.mesh = _cyl(0.05, 9.0)
	chain.material_override = mat_bronze
	chain.position = Vector3(0, 4.9, 0)
	root.add_child(chain)
	for i in 14:
		var lk := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.07
		t.outer_radius = 0.15
		t.rings = 10
		t.ring_segments = 6
		lk.mesh = t
		lk.material_override = mat_bronze
		lk.position = Vector3(0, 0.55 + i * 0.3, 0)
		lk.rotation = Vector3(PI * 0.5, (PI * 0.5) * (i % 2), 0)
		root.add_child(lk)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.24
	tm.outer_radius = 0.42
	ring.mesh = tm
	ring.rotation.x = PI * 0.5
	ring.material_override = mat_bronze
	root.add_child(ring)
	var core := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.75, 0.75)
	core.mesh = q
	var mat := Fx.glow_mat(Color("#b89cff") if moving else Color("#44e6de"), 1.2, true)
	core.material_override = mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(core)
	var l := OmniLight3D.new()
	l.light_color = Color("#b89cff") if moving else Color("#44e6de")
	l.light_energy = 1.3
	l.omni_range = 3.5
	l.position.z = 0.8
	root.add_child(l)
	hooks.append({"node": root, "core": core, "mat": mat, "x0": pos.x, "move": moving, "phase": pos.x})
	# junta ganchos vizinhos numa zona só
	for i in hook_zones.size():
		if absf(hook_zones[i].y - pos.x) < 10.0 or absf(hook_zones[i].x - pos.x) < 10.0 or (pos.x > hook_zones[i].x and pos.x < hook_zones[i].y):
			hook_zones[i] = Vector2(minf(hook_zones[i].x, pos.x - 4.5), maxf(hook_zones[i].y, pos.x + 4.5))
			return
	hook_zones.append(Vector2(pos.x - 4.5, pos.x + 4.5))


func in_hook_zone(x: float, margin := 0.0) -> bool:
	for z in hook_zones:
		if x > z.x - margin and x < z.y + margin:
			return true
	return false


func _update_hooks() -> void:
	if player == null or hooks.is_empty():
		return
	var best = nearest_hook(player) if not player.is_on_floor() else null
	for h in hooks:
		var n: Node3D = h["node"]
		if h["move"]:
			n.position.x = float(h["x0"]) + sin(time * 1.3 + float(h["phase"])) * 1.1
		var on: bool = best != null and best["node"] == n
		(h["mat"] as ShaderMaterial).set_shader_parameter("energy", 4.5 + sin(time * 14.0) if on else 1.2)
		(h["core"] as Node3D).scale = Vector3.ONE * (1.5 if on else 1.0)
	if not hook_hint_shown and not tutorial and in_hook_zone(player.global_position.x, 4.0):
		hook_hint_shown = true
		hud.toast("Ganchos! Pule e aperte Espaço perto deles para prender; Espaço de novo para soltar.")


## Gancho que o herói alcança agora (acima dele, de preferência à frente), ou null.
func nearest_hook(p):
	var chest: Vector3 = p.global_position + Vector3(0, 1.0, 0)
	var best = null
	var best_score := 999.0
	for h in hooks:
		var to: Vector3 = (h["node"] as Node3D).position - chest
		if to.length() > HOOK_RANGE or to.y < -0.2 or (p.last_hook == h["node"] and p.hook_lock > 0.0):
			continue
		var score := to.length() - (1.5 if to.x * p.facing > 0.0 else 0.0)
		if score < best_score:
			best_score = score
			best = h
	return best


## Cristal de energia parado no ar, marcando o caminho entre os ganchos.
func _make_crystal(pos: Vector3) -> void:
	spawn_drop("coins", pos)
	drops[-1]["rest"] = true
	drops[-1]["vel"] = Vector3.ZERO


# ================================================================ Decoração do cenário

const DECOR_COUNT := 12


## Espalha decoração pelo chão e pelas plataformas: atrás do herói (fundo) e, às vezes, no mesmo plano dos vasos,
## para que vasos quebráveis e altares não fiquem destacados.
func _place_decor() -> void:
	if not ResourceLoader.exists("res://assets/decor_01.png"):
		return
	var c := 3
	while c < W - 3:
		c += rng.randi_range(2, 4)
		if not tutorial and c > final_col + 2 and c < final_col + 28 and rng.randf() < 0.7:
			continue          # arena do chefe: pouca coisa, para não atrapalhar a luta
		if not tutorial and (absf(c - final_col - 11) < 4.0 or absf(c - final_col - 25) < 3.0):
			continue          # nada na frente do chefe nem do deus preso na cena de chegada
		var spots: Array = []
		for r in range(H - 2, 1, -1):
			if not _is_solid_char(_cell(c, r)) and _is_solid_char(_cell(c, r + 1)) and not _is_solid_char(_cell(c, r - 1)):
				spots.append(r)
		if spots.is_empty():
			continue
		var r: int = spots[rng.randi() % spots.size()]
		var base := Vector3(c + 0.5 + rng.randf_range(-0.3, 0.3), H - r - 1, 0.0)
		var behind := rng.randf() < 0.65
		_make_decor(base, rng.randf_range(-1.4, -0.7) if behind else rng.randf_range(-0.45, -0.25))


func _make_decor(base: Vector3, z: float) -> void:
	var name := "decor_%02d" % rng.randi_range(1, DECOR_COUNT)
	if not ResourceLoader.exists("res://assets/%s.png" % name):
		return
	var spr := Art.sprite(Art.tex(name), rng.randf_range(0.9, 1.05), true)
	spr.flip_h = rng.randf() < 0.5
	spr.position = Vector3(base.x, base.y + spr.position.y, z)
	spr.modulate = Color(0.82, 0.82, 0.9) if z < -0.6 else Color(1, 1, 1)
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level_root.add_child(spr)



## Salto do Trovão (Xangô): estrondo no pulo duplo.
func thunder_hop(p) -> void:
	var at: Vector3 = p.global_position
	Som.play("double_jump")
	Fx.burst(level_root, at + Vector3(0, 0.2, 0.3), p.fx_color, 26, 5.0, 0.4)
	Fx.flash_light(level_root, at + Vector3(0, 0.4, 1.0), p.fx_color.lightened(0.3), 4.0, 4.0, 0.2)
	spawn_slash(at + Vector3(0, 0.1, 0.3), 1, 2, p.fx_color, 1.1)
	spawn_slash(at + Vector3(0, 0.1, 0.3), -1, 2, p.fx_color, 1.1)
	shake = maxf(shake, 0.3)
	for e in enemies.duplicate():
		if is_instance_valid(e) and not e.dead and e.global_position.distance_to(at) < 2.2:
			e.take_hit(int(8 * p.dmg_mult), signf(e.global_position.x - at.x), false, false)



# ================================================================ Portão da arena

## Grade de ferro suspensa na entrada da arena; cai quando o herói entra e não deixa voltar.
func _make_gate() -> void:
	var x := final_col + 0.5
	var floor_y := _floor_below(final_col, H - 3)
	gate = Node3D.new()
	gate.position = Vector3(x, floor_y + 8.5, 0.0)    # começa erguida, à mostra no alto
	level_root.add_child(gate)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("#2b2a36")
	iron.metallic = 0.7
	iron.roughness = 0.45
	var rune := Fx.glow_mat(Color("#9b6bff"), 2.5)
	var z := -1.8
	while z <= 1.9:
		var bar := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.09
		cm.bottom_radius = 0.09
		cm.height = 8.0
		bar.mesh = cm
		bar.material_override = iron
		bar.position = Vector3(0, 4.0, z)
		gate.add_child(bar)
		var tip := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.22, 0.35, 0.22)
		tip.mesh = pm
		tip.material_override = iron
		tip.rotation.z = PI
		tip.position = Vector3(0, -0.15, z)
		gate.add_child(tip)
		z += 0.45
	for hy in [1.2, 4.0, 6.8]:
		var band := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.16, 0.18, 3.9)
		band.mesh = bm
		band.material_override = iron
		band.position = Vector3(0, hy, 0.05)
		gate.add_child(band)
	var seal := MeshInstance3D.new()
	seal.mesh = Fx.arc_mesh(0.35, 0.48, 0.0, TAU, 24)
	seal.material_override = rune
	seal.position = Vector3(0.12, 2.6, 2.0)
	gate.add_child(seal)
	var gl := OmniLight3D.new()       # brilho violeta da runa: o portão aparece no escuro
	gl.light_color = Color("#9b6bff")
	gl.light_energy = 2.2
	gl.omni_range = 4.5
	gl.position = Vector3(1.2, 2.6, 1.5)
	gate.add_child(gl)
	# moldura de pedra: dois pilares e a viga (sem colisão, só visual)
	_box(Vector3(x, floor_y + 5.0, -2.35), Vector3(1.0, 10.0, 0.6), mat_stone, false)
	_box(Vector3(x, floor_y + 5.0, 2.35), Vector3(1.0, 10.0, 0.6), mat_stone, false)
	_box(Vector3(x, floor_y + 9.6, 0.0), Vector3(1.2, 0.8, 5.3), mat_stone, false)
	gate_body = StaticBody3D.new()
	gate_body.position = Vector3(x, floor_y + 12.0, 0.0)
	gate_body.collision_layer = 0          # só passa a bloquear quando fecha
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.7, 24.0, 6.0)
	cs.shape = bs
	gate_body.add_child(cs)
	level_root.add_child(gate_body)


func _close_gate() -> void:
	if gate == null or gate_closed:
		return
	gate_closed = true
	var floor_y := _floor_below(final_col, H - 3)
	var tw := gate.create_tween()
	tw.tween_property(gate, "position:y", floor_y, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		gate_body.collision_layer = 1
		shake = maxf(shake, 1.0)
		Som.play("gate")
		hitstop(0.06)
		Fx.dust(level_root, Vector3(gate.position.x, floor_y + 0.05, 0.6), 30, 6.0, Color("#bfb3a0"), 0.25)
		Fx.burst(level_root, Vector3(gate.position.x, floor_y + 0.4, 0.6), Color("#9b6bff"), 30, 5.0, 0.5)
		Fx.flash_light(level_root, Vector3(gate.position.x, floor_y + 2.0, 1.5), Color("#9b6bff"), 5.0, 6.0, 0.3))
	tw.tween_property(gate, "position:y", floor_y + 0.25, 0.08)
	tw.tween_property(gate, "position:y", floor_y, 0.1)
	# o herói não fica preso dentro da grade
	if player != null and player.global_position.x < gate_body.position.x + 0.6:
		player.global_position.x = gate_body.position.x + 0.8


# ================================================================ Objetos 3D no fundo (sem interação)

## Arcos, estátuas, braseiros, estandartes, correntes e escadas quebradas sobre a plataforma do fundo.
func _build_props_3d() -> void:
	var x := 4.0
	while x < (W - 3 if tutorial else final_col - 2):
		var z := rng.randf_range(-3.3, -2.7)
		match rng.randi() % 6:
			0:
				_prop_arch(Vector3(x, 1.6, -4.4))
			1:
				_prop_statue(Vector3(x, 1.6, z))
			2:
				_prop_brazier(Vector3(x, 1.6, z))
			3:
				_prop_banner(Vector3(x, rng.randf_range(7.0, 9.0), -4.55))
			4:
				_prop_chain(Vector3(x, 12.0, rng.randf_range(-3.0, -1.6)))
			5:
				_prop_stairs(Vector3(x, 1.6, -4.0))
		x += rng.randf_range(3.0, 5.5)


func _mesh(mesh: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	level_root.add_child(mi)
	return mi


func _cyl(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	return c


func _prop_arch(b: Vector3) -> void:
	var h := rng.randf_range(3.5, 5.0)
	_box(b + Vector3(-1.3, h * 0.5, 0), Vector3(0.55, h, 0.55), mat_marble, false)
	_box(b + Vector3(1.3, h * 0.5, 0), Vector3(0.55, h, 0.55), mat_marble, false)
	var arc := MeshInstance3D.new()
	arc.mesh = Fx.arc_mesh(1.0, 1.55, 0.0, PI, 16)
	arc.material_override = mat_marble
	arc.position = b + Vector3(0, h, 0)
	level_root.add_child(arc)
	_box(b + Vector3(0, h + 1.7, 0), Vector3(3.4, 0.35, 0.6), mat_cap, false)


func _prop_statue(b: Vector3) -> void:
	_box(b + Vector3(0, 0.45, 0), Vector3(1.1, 0.9, 1.1), mat_stone, false)
	_box(b + Vector3(0, 0.95, 0), Vector3(1.25, 0.12, 1.25), mat_bronze, false)
	var body_h := rng.randf_range(1.6, 2.2)
	_mesh(_cyl(0.32, body_h), b + Vector3(0, 1.0 + body_h * 0.5, 0), mat_marble)
	var head := SphereMesh.new()
	head.radius = 0.28
	head.height = 0.56
	_mesh(head, b + Vector3(0, 1.0 + body_h + 0.3, 0), mat_marble)
	if rng.randf() < 0.6:
		# braço erguido com lança de bronze
		_mesh(_cyl(0.05, 2.4), b + Vector3(0.38, 1.0 + body_h * 0.9, 0), mat_bronze)


func _prop_brazier(b: Vector3) -> void:
	_mesh(_cyl(0.12, 1.2), b + Vector3(0, 0.6, 0), mat_bronze)
	var bowl := CylinderMesh.new()
	bowl.top_radius = 0.45
	bowl.bottom_radius = 0.2
	bowl.height = 0.35
	_mesh(bowl, b + Vector3(0, 1.35, 0), mat_bronze)
	var col := Color("#ff9a3c") if rng.randf() < 0.7 else Color("#9b6bff")
	var em := Fx.embers(col, 16, Vector3(0.2, 0.1, 0.2), 0.9, 0.6, 1.6)
	em.position = b + Vector3(0, 1.55, 0)
	level_root.add_child(em)
	var fl := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.6)
	fl.mesh = q
	fl.material_override = Fx.glow_mat(col, 3.0, true)
	fl.position = b + Vector3(0, 1.75, 0)
	level_root.add_child(fl)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 1.2
	l.omni_range = 3.5
	l.position = b + Vector3(0, 2.0, 0.5)
	level_root.add_child(l)


func _prop_banner(top: Vector3) -> void:
	_mesh(_cyl(0.04, 1.6), top + Vector3(0, 0.1, 0.05), mat_bronze, Vector3(0, 0, PI * 0.5))
	var q := QuadMesh.new()
	q.size = Vector2(1.2, 2.6)
	var m := StandardMaterial3D.new()
	var cols := [Color("#a8243a"), Color("#e8e0d0"), Color("#4b2d7a"), Color("#1f5a4a")]
	m.albedo_color = cols[rng.randi() % cols.size()]
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var flag := _mesh(q, top + Vector3(0, -1.3, 0), m)
	var tw := flag.create_tween().set_loops()
	var ph := rng.randf_range(1.6, 2.6)
	tw.tween_property(flag, "rotation:y", 0.12, ph).set_trans(Tween.TRANS_SINE)
	tw.tween_property(flag, "rotation:y", -0.12, ph).set_trans(Tween.TRANS_SINE)
	_box(top + Vector3(0, -1.6, 0.02), Vector3(1.22, 0.12, 0.02), mat_bronze, false)


func _prop_chain(top: Vector3) -> void:
	var links := rng.randi_range(6, 12)
	for i in links:
		var t := TorusMesh.new()
		t.inner_radius = 0.07
		t.outer_radius = 0.14
		_mesh(t, top + Vector3(0, -i * 0.24, 0), mat_bronze, Vector3(PI * 0.5, (PI * 0.5) * (i % 2), 0))
	if rng.randf() < 0.5:
		# gaiola pendurada
		_mesh(_cyl(0.35, 0.8), top + Vector3(0, -links * 0.24 - 0.4, 0), mat_bronze)


func _prop_stairs(b: Vector3) -> void:
	var steps := rng.randi_range(3, 5)
	for i in steps:
		_box(b + Vector3(i * 0.5, 0.2 + i * 0.4, 0), Vector3(0.55, 0.4 + i * 0.8, 1.4), mat_stone, false)
	_box(b + Vector3(steps * 0.5 + 0.4, steps * 0.4 - 0.1, 0), Vector3(0.4, 0.3, 1.2), mat_cap, false)



# ================================================================ Devolver tiros

const PARRY_SHOT_RADIUS := 1.5


## O tiro passa a ser do herói: volta mais rápido mirando em quem atirou (ou pelo mesmo caminho) e muda de cor.
func _reflect_shot(sh: Dictionary) -> void:
	Som.play("reflect")
	var n: Node3D = sh["node"]
	var v: Vector3 = sh["vel"]
	var spd := maxf(v.length() * 1.8, 11.0)
	var dir := -v.normalized()
	var owner = sh.get("owner")
	if owner != null and is_instance_valid(owner) and not owner.dead:
		var oc: Vector2 = owner.center()
		dir = (Vector3(oc.x, oc.y, 0.0) - Vector3(n.position.x, n.position.y, 0.0)).normalized()
	sh["reflected"] = true
	sh["vel"] = dir * spd
	if "--autoplay" in OS.get_cmdline_user_args():
		print("REBATE frame=%d" % Engine.get_physics_frames())
	sh["life"] = 2.0
	var col: Color = (player.hero_color as Color).lerp(Color.WHITE, 0.3)
	if sh.has("ball") and is_instance_valid(sh["ball"]):
		(sh["ball"] as MeshInstance3D).material_override = Fx.glow_mat(col, 5.0, true)
		(sh["ball"] as MeshInstance3D).scale = Vector3.ONE * 1.25
	if sh.has("light") and is_instance_valid(sh["light"]):
		(sh["light"] as OmniLight3D).light_color = col
	Fx.burst(level_root, n.position, col, 18, 5.0, 0.35)
	Fx.flash_light(level_root, n.position + Vector3(0, 0, 0.8), col, 4.0, 4.0, 0.15)


## Golpe corpo a corpo que acerta um tiro também o rebate (chamado pelo herói a cada golpe).
func reflect_shots(cx: float, cy: float, rx: float, ry: float) -> bool:
	var any := false
	for sh in enemy_shots:
		if sh.get("reflected", false):
			continue
		var n: Node3D = sh["node"]
		if absf(n.position.x - cx) < rx + 0.35 and absf(n.position.y - cy) < ry + 0.35:
			_reflect_shot(sh)
			any = true
	if any:
		Fx.damage_number(level_root, Vector3(cx, cy + 0.9, 0.6), "REBATIDO!", Color("#fff1c8"), true)
		add_score(Data.SCORE_PARRY / 2)
		hitstop(0.05)
		shake = maxf(shake, 0.3)
	return any



# ================================================================ Curvas (a estrada "vira" e a câmera acompanha)

const CURVE_ANGLE := 0.5          # ~29° de giro no meio da curva
const CURVE_LEN := 18.0           # colunas de cada curva (entra, segura, sai)


## Duas curvas por fase (uma para cada lado), longe do começo e da arena do Guardião.
## Nas salas também dá para marcar à mão: "(" curva para a esquerda, ")" para a direita (a curva começa na coluna).
func _place_curves() -> void:
	curves.clear()
	for r in H:
		for c in W:
			var ch := _cell(c, r)
			if ch == "(" or ch == ")":
				curves.append({"c0": float(c), "len": CURVE_LEN, "dir": -1.0 if ch == "(" else 1.0})
	if not curves.is_empty() or tutorial:
		return
	var first_dir := 1.0 if rng.randf() < 0.5 else -1.0
	for i in 2:
		var at: float = final_col * (0.22 + 0.36 * i) + rng.randf_range(-4.0, 4.0)
		# a câmera não gira em cima dos ganchos: a mira do pulo precisa ficar estável
		for k in 60:
			var clear := true
			for z in hook_zones:
				if at < z.y + 2.0 and at + CURVE_LEN > z.x - 2.0:
					clear = false
			if clear:
				break
			at += 1.0
		if at + CURVE_LEN > final_col - 2:
			continue
		curves.append({"c0": at, "len": CURVE_LEN, "dir": first_dir * (1.0 if i == 0 else -1.0)})


## Quanto a câmera está girada nesta posição x (0 fora das curvas).
func curve_yaw(x: float) -> float:
	for cv in curves:
		var t: float = (x - float(cv["c0"])) / float(cv["len"])
		if t > 0.0 and t < 1.0:
			var bump := smoothstep(0.0, 0.32, t) * (1.0 - smoothstep(0.68, 1.0, t))
			return float(cv["dir"]) * CURVE_ANGLE * bump
	return 0.0


## Cenário de fundo dobrando na curva: o muro faz uma quina (dois painéis em ângulo), com arco e tochas na dobra.
func _build_curve_corners() -> void:
	for cv in curves:
		var mid: float = float(cv["c0"]) + float(cv["len"]) * 0.5
		var dir: float = cv["dir"]
		var ang := CURVE_ANGLE * 1.6
		for side in [-1.0, 1.0]:
			# cada painel sai da quina e volta para trás, virado para o lado da curva
			var panel := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(11.0, 18.0, 0.8)
			panel.mesh = bm
			panel.material_override = mat_wall
			panel.rotation.y = -side * ang * 0.5 + dir * ang * 0.25
			panel.position = Vector3(mid + side * 5.2 * cos(ang * 0.5), 8.0, -3.9 - 2.4 * sin(ang * 0.5))
			level_root.add_child(panel)
		# pilar e arco na quina, onde a estrada "vira"
		_make_column(Vector3(mid, 1.6, -3.3), 9.0, 0.55)
		_box(Vector3(mid, 1.6 + 9.2, -3.3), Vector3(2.2, 0.6, 1.4), mat_cap, false)
		for side in [-1.0, 1.0]:
			_prop_brazier(Vector3(mid + side * 2.2, 1.6, -2.9))
		# setas gravadas no chão do fundo apontando para onde a estrada segue
		var arrow := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.9, 0.9, 0.12)
		arrow.mesh = pm
		arrow.material_override = Fx.glow_mat(Color("#ffd36b"), 1.6)
		arrow.rotation.z = -dir * PI * 0.5
		arrow.position = Vector3(mid, 4.2, -3.0)
		level_root.add_child(arrow)



# ================================================================ Corpos dos vilões

const MAX_CORPSES := 16
var corpses: Array = []


## Vilões derrotados ficam deitados no chão; acima do limite, o mais antigo some devagar.
func register_corpse(e) -> void:
	corpses.append(e)
	Som.play("body_fall", -8.0)
	if "--autoplay" in OS.get_cmdline_user_args():
		print("CORPO %s frame=%d" % [e.kind, Engine.get_frames_drawn()])
	while corpses.size() > MAX_CORPSES:
		var old = corpses.pop_front()
		if is_instance_valid(old):
			var tw: Tween = old.create_tween()
			tw.tween_property(old.sprite, "modulate:a", 0.0, 1.2)
			tw.tween_callback(old.queue_free)



# ================================================================ Efeito "C" de cada herói (rastro do golpe)

## Rastro do golpe corpo a corpo com o jeito de cada herói. step 0/1/2 = golpe do combo (2 = o mais forte).
func spawn_hero_slash(hero: String, pos: Vector3, dir: int, step: int, size := 1.0) -> void:
	if "--slashlog" in OS.get_cmdline_user_args():
		print("SLASH %s step=%d frame=%d" % [hero, step, Engine.get_frames_drawn()])
	match hero:
		"zeus":
			# raio: crescente turquesa com faíscas em zigue-zague na borda
			spawn_slash(pos, dir, step, Color("#7ff8f0") if step < 2 else Color("#d8fffb"), size)
			for i in (3 if step < 2 else 6):
				var a := lerpf(-1.1, 1.1, (i + 0.5) / (3.0 if step < 2 else 6.0)) * (-1.0 if step == 1 else 1.0)
				var r := (1.05 if step < 2 else 1.45) * size
				_zap_spark(pos + Vector3(cos(a) * r * dir, sin(a) * r, 0.05), Color("#44e6de"))
			Fx.flash_light(level_root, pos + Vector3(dir * 0.6, 0, 0.6), Color("#44e6de"), 2.5 if step < 2 else 5.0, 3.5, 0.12)
		"xango":
			# fogo: arco grosso laranja com miolo amarelo e brasas
			_arc_fx(pos, dir, step, Color("#ff5a1f"), 0.55, 1.25, 1.0, 4.0, size * (1.2 if step == 2 else 1.0))
			_arc_fx(pos, dir, step, Color("#ffd36b"), 0.75, 1.05, 1.0, 5.0, size * (1.2 if step == 2 else 1.0))
			Fx.burst(level_root, pos + Vector3(dir * 0.8, 0.0, 0.1), Color("#ff8a3d"), 10 if step < 2 else 22, 4.0, 0.45)
		"ogum":
			# ferro: risco fino e comprido prateado; no 3º golpe um círculo completo (giro da espada)
			if step == 2:
				var mi := _arc_fx(pos, dir, 0, Color("#e9f2ff"), 1.25, 1.45, 3.14, 4.0, size, 0.26)
				mi.rotation.z = 0.0
				_arc_fx(pos, dir, 0, Color("#9dff7a"), 1.45, 1.55, 3.14, 2.5, size, 0.26).rotation.z = 0.0
			else:
				_arc_fx(pos, dir, step, Color("#e9f2ff"), 0.95, 1.2, 1.5, 4.5, size * 1.1)
				_arc_fx(pos, dir, step, Color("#9dff7a"), 1.2, 1.28, 1.5, 2.5, size * 1.1)
			Fx.burst(level_root, pos + Vector3(dir * 1.0, 0.0, 0.1), Color("#ffffff"), 6, 5.0, 0.2)
		"iansa":
			# vento: três fitas finas; no 3º golpe um redemoinho de anéis girando
			if step == 2:
				for k in 4:
					var ring := _arc_fx(pos + Vector3(0, -0.6 + k * 0.38, 0), dir, 0, Color("#ffe2b8"), 0.55 + k * 0.12, 0.66 + k * 0.12, 3.14, 2.5, size, 0.32)
					ring.rotation.x = 1.25
					var tw := ring.create_tween()
					tw.tween_property(ring, "rotation:y", ring.rotation.y + dir * 5.0, 0.32)
			else:
				for k in 3:
					_arc_fx(pos + Vector3(0, (k - 1) * 0.12, 0), dir, step, Color("#ffd2a0").lerp(Color.WHITE, k * 0.3), 0.7 + k * 0.2, 0.78 + k * 0.2, 1.3, 2.6, size, 0.2 + k * 0.04)
		"oxala":
			# luz: arco largo e suave branco, pontinhos de luz; 3º golpe solta uma onda para os dois lados
			_arc_fx(pos, dir, step, Color("#fff3c4"), 0.85, 1.15, 1.25, 1.6, size, 0.24)
			_arc_fx(pos, dir, step, Color("#ffffff"), 1.12, 1.2, 1.25, 3.0, size, 0.24)
			Fx.burst(level_root, pos + Vector3(dir * 0.8, 0.0, 0.1), Color("#fff7d6"), 8 if step < 2 else 16, 2.0, 0.6)
			if step == 2:
				for side in [-1, 1]:
					var wave := _arc_fx(pos + Vector3(side * 0.4, -0.75, 0), side, 0, Color("#fff3c4"), 0.6, 0.75, 0.7, 2.2, 1.4, 0.3)
					wave.rotation.z = 0.0
					var tw := wave.create_tween()
					tw.tween_property(wave, "position:x", wave.position.x + side * 1.6, 0.3)
		"tupa":
			# trovão de Tupã: crescente amarelo largo com raios na borda; o 3º golpe estoura no chão
			_arc_fx(pos, dir, step, Color("#ffe36b"), 0.6, 1.3, 1.25, 4.5, size * (1.25 if step == 2 else 1.05))
			_arc_fx(pos, dir, step, Color("#fffbe0"), 1.15, 1.3, 1.25, 5.0, size * (1.25 if step == 2 else 1.05))
			for i in (3 if step < 2 else 6):
				var a := lerpf(-1.1, 1.1, (i + 0.5) / (3.0 if step < 2 else 6.0)) * (-1.0 if step == 1 else 1.0)
				var r := (1.15 if step < 2 else 1.6) * size
				_zap_spark(pos + Vector3(cos(a) * r * dir, sin(a) * r, 0.05), Color("#ffe36b"))
			if step == 2:
				Fx.burst(level_root, pos + Vector3(dir * 0.9, -0.7, 0.1), Color("#ffe36b"), 24, 6.0, 0.4)
				shake = maxf(shake, 0.3)
			Fx.flash_light(level_root, pos + Vector3(dir * 0.6, 0, 0.6), Color("#ffe36b"), 3.0 if step < 2 else 6.0, 4.0, 0.12)
		"jaci":
			# lua: crescente prateado fino e elegante; o 3º golpe desenha a lua cheia inteira
			if step == 2:
				_arc_fx(pos, dir, 0, Color("#f2f0ff"), 1.2, 1.42, 3.14, 3.5, size, 0.3).rotation.z = 0.0
				_arc_fx(pos, dir, 0, Color("#b9a8ff"), 1.42, 1.5, 3.14, 2.5, size, 0.3).rotation.z = 0.0
			else:
				_arc_fx(pos, dir, step, Color("#f2f0ff"), 0.9, 1.22, 1.35, 3.8, size)
				_arc_fx(pos, dir, step, Color("#b9a8ff"), 1.22, 1.3, 1.35, 2.5, size)
			Fx.burst(level_root, pos + Vector3(dir * 0.9, 0.0, 0.1), Color("#e8e2ff"), 8 if step < 2 else 18, 2.5, 0.5)
		"iara":
			# água: duas lâminas de água azul-esverdeada com respingos; o 3º golpe vira um redemoinho
			if step == 2:
				for k in 3:
					var ring := _arc_fx(pos + Vector3(0, -0.5 + k * 0.4, 0), dir, 0, Color("#7ff8e0"), 0.6 + k * 0.15, 0.74 + k * 0.15, 3.14, 2.8, size, 0.32)
					ring.rotation.x = 1.25
					ring.create_tween().tween_property(ring, "rotation:y", ring.rotation.y + dir * 5.0, 0.32)
			else:
				_arc_fx(pos, dir, step, Color("#2fc8c0"), 0.7, 1.15, 1.3, 3.5, size)
				_arc_fx(pos + Vector3(dir * 0.15, 0, 0), dir, step, Color("#c8fff4"), 1.05, 1.15, 1.2, 4.0, size)
			Fx.burst(level_root, pos + Vector3(dir * 0.9, -0.1, 0.1), Color("#8ff0ff"), 12 if step < 2 else 24, 4.0, 0.45)
		"curupira":
			# mata e fogo: arco verde rápido com folhas; o 3º golpe solta um anel de fogo
			_arc_fx(pos, dir, step, Color("#7ae05a"), 0.75, 1.05, 1.3, 3.2, size * 0.95, 0.15)
			_arc_fx(pos, dir, step, Color("#ff6a3d"), 1.0, 1.08, 1.3, 4.0, size * 0.95, 0.15)
			Fx.burst(level_root, pos + Vector3(dir * 0.8, 0.0, 0.1), Color("#5fc84a"), 8, 3.5, 0.5)
			if step == 2:
				var fire := _arc_fx(pos + Vector3(0, -0.75, 0), dir, 0, Color("#ff7a3d"), 0.9, 1.15, 3.14, 4.0, size, 0.3)
				fire.rotation.z = 0.0
				fire.rotation.x = 1.3
				Fx.burst(level_root, pos + Vector3(0, -0.7, 0.1), Color("#ffb03d"), 20, 4.5, 0.4)
		_:
			spawn_slash(pos, dir, step, Color(0, 0, 0, 0), size)


## Arco brilhante que cresce e some (base dos efeitos acima). half = meia abertura em radianos.
func _arc_fx(pos: Vector3, dir: int, step: int, col: Color, r_in: float, r_out: float, half: float, energy: float, size: float, life := 0.18) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Fx.arc_mesh(r_in, r_out, -half, half, 24)
	var mat := Fx.glow_mat(col, energy)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.scale = Vector3(float(dir), -1.0 if step == 1 else 1.0, 1.0) * size
	mi.rotation.z = (0.25 if step == 0 else -0.25 if step == 1 else 0.0) * dir
	level_root.add_child(mi)
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", mi.scale * 1.18, life)
	tw.tween_method(func(v: float): mat.set_shader_parameter("fade", v), 1.0, 0.0, life)
	tw.chain().tween_callback(mi.queue_free)
	return mi


## Faísca de raio em zigue-zague (3 traços) que pisca e some.
func _zap_spark(at: Vector3, col: Color) -> void:
	var n := Node3D.new()
	n.position = at
	level_root.add_child(n)
	var p := Vector3.ZERO
	for i in 3:
		var q := p + Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(0.12, 0.25) * (1 if i % 2 == 0 else -1), 0)
		var seg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(p.distance_to(q), 0.04, 0.04)
		seg.mesh = bm
		seg.material_override = Fx.glow_mat(col, 6.0)
		seg.position = (p + q) * 0.5
		seg.rotation.z = atan2(q.y - p.y, q.x - p.x)
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(seg)
		p = q
	var tw := n.create_tween()
	tw.tween_interval(0.1)
	tw.tween_callback(n.queue_free)
