extends CanvasLayer
## HUD: vida, energia, armas, barra do chefe, falas com retrato, faixas de título e vinheta.
## Paleta da identidade visual do jogo (índigo, bronze, ouro, turquesa, creme).

const GOLD := Color("#f4b537")
const CREAM := Color("#fff1ce")
const INDIGO := Color("#101633")
const NIGHT := Color("#191f42")
const BRONZE := Color("#a46a36")
const TURQUOISE := Color("#44e6de")
const Art = preload("res://scripts/art.gd")
const Ui = preload("res://scripts/ui.gd")
## Molduras geradas com o ChatGPT (art_src/hud). slot = trilho interno [x, y, largura, altura] em pixels da arte.
const BAR_SLOTS := {
	"healthbar_zeus": Rect2(53, 16, 235, 19),
	"healthbar_boss": Rect2(21, 35, 281, 19),
	"special_bar": Rect2(28, 14, 263, 16),
}
const Data = preload("res://scripts/data.gd")

var game
var zeus_bar: Dictionary
var energy_label: Label
var energy_box: HBoxContainer
var arms                      # armas e frasco (hud_weapons.gd)
var run_label: Label
var boss_box: VBoxContainer
var boss_bar: Dictionary
var dialog: PanelContainer
var portrait: TextureRect
var name_label: Label
var text_label: Label
var cine_bars: Array = []
var boss_name: VBoxContainer
var banner_box: VBoxContainer
var banner_cc: Control
var banner_title: Label
var banner_sub: Label
var toast_label: Label
var special_bar: Dictionary
var special_badge: TextureRect
var lives_box: HBoxContainer
var interact_label: Label
var pause_box: PanelContainer
var pause_label: Label
var hint_box: PanelContainer
var score_label: Label
var avatar: TextureRect
var avatar_face := ""
var last_hp := -1
var hurt_face_t := 0.0
var combo_label: Label
var score_box: Control         # moldura do contador (arte do ChatGPT, art_src/hud/score_sheet)
var score_medal: TextureRect
var combo_box: Control
var shown_score := 0
var build_box: HBoxContainer
var results_box: PanelContainer
var results_label: Label
var hint_label: Label

var queue: Array = []
var line_t := 0.0
var showing := false
var banner_tw: Tween
var toast_tw: Tween


func setup(g) -> void:
	game = g
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


## Morte: o cenário perde a cor e escurece, menos um círculo de luz em volta do herói.
func death_dark() -> void:
	var r := ColorRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_nearest;
uniform vec2 at = vec2(0.5, 0.6);
uniform float k = 0.0;
void fragment() {
	vec3 c = texture(scr, SCREEN_UV).rgb;
	vec2 d = (SCREEN_UV - at) * vec2(1.0 / SCREEN_PIXEL_SIZE.x * SCREEN_PIXEL_SIZE.y, 1.0);
	float o = smoothstep(0.16, 0.62, length(d)) * k;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(mix(c, vec3(g) * vec3(0.12, 0.13, 0.26), o), 1.0);
}"""
	r.material = m
	add_child(r)
	move_child(r, 0)
	banner_cc.offset_bottom = -330.0        # o texto sobe para não cobrir a queda
	var tw := r.create_tween().set_ignore_time_scale(true)
	tw.tween_method(func(v: float):
		if game.player != null and is_instance_valid(game.player):
			var p: Vector2 = game.camera.unproject_position(game.player.global_position + Vector3(0, 0.8, 0))
			m.set_shader_parameter("at", p / r.get_viewport_rect().size)
		m.set_shader_parameter("k", minf(1.0, v)), 0.0, 9.0, 9.0)


func _label(size: int, color: Color, outline := 6) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.1))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _bar(width: float, fill_color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(width, 16)
	b.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = NIGHT
	bg.border_color = BRONZE
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(2)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fill)
	return b


func _build() -> void:
	# Vinheta escura nas bordas (o "diorama" do HD-2D).
	var vig := TextureRect.new()
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.02, 0.01, 0.05, 0.15), Color(0.02, 0.01, 0.05, 0.8)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.1, 0.5)
	gt.width = 256
	gt.height = 256
	vig.texture = gt
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vig)

	# Canto superior esquerdo: Zeus, vida e energia.
	var tl := VBoxContainer.new()
	tl.position = Vector2(26, 20)
	tl.add_theme_constant_override("separation", 4)
	add_child(tl)
	zeus_bar = _framed_bar("healthbar_zeus", 1.2, TURQUOISE)
	tl.add_child(zeus_bar["root"])
	# Avatar do herói dentro do medalhão da barra de vida (máscara redonda).
	var hp_root: Control = zeus_bar["root"]
	avatar = TextureRect.new()
	avatar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_SCALE
	var k := 1.2                     # mesma escala da barra
	avatar.position = Vector2(8, 8) * k
	avatar.size = Vector2(36, 36) * k
	var mask := ShaderMaterial.new()
	mask.shader = Shader.new()
	mask.shader.code = "shader_type canvas_item;\nvoid fragment(){ vec4 c = texture(TEXTURE, UV); float d = distance(UV, vec2(0.5)); c.a *= step(d, 0.5); COLOR = c * COLOR; }"
	avatar.material = mask
	hp_root.add_child(avatar)
	_set_avatar("talk_01")

	lives_box = HBoxContainer.new()
	lives_box.add_theme_constant_override("separation", 2)
	tl.add_child(lives_box)
	for i in game.state.max_lives():
		var lt := TextureRect.new()
		lt.custom_minimum_size = Vector2(38, 34)
		lt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lives_box.add_child(lt)
	energy_box = HBoxContainer.new()
	energy_box.add_theme_constant_override("separation", 6)
	tl.add_child(energy_box)
	var eic := TextureRect.new()
	eic.custom_minimum_size = Vector2(28, 28)
	eic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	eic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	eic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	eic.texture = Art.tex("icon_energy") if ResourceLoader.exists("res://assets/icon_energy.png") else Art.tex("icon_bolt")
	energy_box.add_child(eic)
	energy_label = _label(18, Color("#9ff8f2"))
	energy_box.add_child(energy_label)

	# Canto inferior direito: relíquias (build) e barra de especial.
	var br := VBoxContainer.new()
	br.alignment = BoxContainer.ALIGNMENT_END
	br.add_theme_constant_override("separation", 4)
	_place(br, 1.0, 1.0, -420, -190, -20, -40)
	add_child(br)
	build_box = HBoxContainer.new()
	build_box.alignment = BoxContainer.ALIGNMENT_END
	build_box.add_theme_constant_override("separation", 6)
	br.add_child(build_box)
	refresh_build()
	var sp_row := HBoxContainer.new()
	sp_row.alignment = BoxContainer.ALIGNMENT_END
	sp_row.add_theme_constant_override("separation", 6)
	br.add_child(sp_row)
	special_bar = _framed_bar("special_bar", 1.05, Color("#ffd36b"))
	special_bar["fill_color"] = Color("#ffd36b")
	sp_row.add_child(special_bar["root"])
	special_badge = TextureRect.new()
	special_badge.texture = Art.tex("special_ready")
	special_badge.custom_minimum_size = Vector2(46, 45)
	special_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	special_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	special_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	special_badge.pivot_offset = Vector2(23, 22)
	sp_row.add_child(special_badge)

	# Canto superior direito: pontos e combo.
	_build_score()

	# Topo central: tentativa.
	run_label = _label(16, CREAM)
	run_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(run_label, 0.5, 0.0, -220, 18, 220, 42)
	add_child(run_label)

	arms = preload("res://scripts/hud_weapons.gd").new()
	add_child(arms)
	arms.setup(self)

	# Barra do chefe.
	boss_box = VBoxContainer.new()
	_place(boss_box, 0.5, 0.0, -258, 46, 258, 160)
	boss_box.visible = false
	add_child(boss_box)
	var bname := _label(17, Color("#c9b6ff"))
	bname.text = "Guardião da Sombra"
	bname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_box.add_child(bname)
	boss_bar = _framed_bar("healthbar_boss", 1.6, Color("#9b6bff"))
	boss_box.add_child(boss_bar["root"])

	# Ajuda de controles.
	var help := _label(13, Color(1, 0.95, 0.85, 0.75), 4)
	help.text = "A/D mover · Espaço pular · J e K armas · R frasco · L dash · F aparar · Q especial · E interagir · ↑/↓ escadas · ↓ abaixar · Esc pausa"
	_place(help, 0.0, 1.0, 20, -30, 860, -8)
	add_child(help)
	help.visible = not "--trailer" in OS.get_cmdline_user_args()     # gravação do comercial: sem a linha de comandos

	# Caixa de diálogo com retrato.
	dialog = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(NIGHT, 0.93)
	sb.border_color = BRONZE
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 16
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	dialog.add_theme_stylebox_override("panel", sb)
	dialog.anchor_left = 0.5
	dialog.anchor_right = 0.5
	dialog.anchor_top = 1.0
	dialog.anchor_bottom = 1.0
	dialog.offset_left = -400
	dialog.offset_right = 400
	dialog.offset_top = -190
	dialog.offset_bottom = -50
	dialog.visible = false
	add_child(dialog)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	dialog.add_child(hb)
	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(72, 108)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hb.add_child(portrait)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	name_label = _label(19, GOLD)
	vb.add_child(name_label)
	text_label = _label(18, CREAM, 2)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(text_label)

	# Cena de chegada ao chefe: faixas de cinema e o nome dele.
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color(0.012, 0.012, 0.035)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		bar.anchor_top = float(i)
		bar.anchor_bottom = float(i)
		add_child(bar)
		move_child(bar, 0)          # atrás da fala do deus
		cine_bars.append(bar)
	boss_name = VBoxContainer.new()
	boss_name.modulate.a = 0.0
	boss_name.add_theme_constant_override("separation", -6)
	_place(boss_name, 0.0, 1.0, 70, -230, 900, -110)
	add_child(boss_name)
	boss_name.add_child(_label(66, GOLD, 14))
	boss_name.add_child(_label(24, CREAM, 8))

	# Faixa de título no centro.
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)
	banner_box = VBoxContainer.new()
	banner_box.modulate.a = 0.0
	cc.add_child(banner_box)
	banner_cc = cc
	banner_title = _label(52, GOLD, 12)
	banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_box.add_child(banner_title)
	banner_sub = _label(20, CREAM, 6)
	banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_box.add_child(banner_sub)

	interact_label = _label(20, CREAM, 8)
	interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interact_label.visible = false
	add_child(interact_label)

	pause_box = Ui.pause_panel()
	pause_box.visible = false
	add_child(pause_box)
	pause_label = _label(20, CREAM, 4)
	pause_label.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pause_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pause_label.size_flags_vertical = Control.SIZE_FILL
	pause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_box.add_child(pause_label)
	_update_pause_text()

	# Dica de comando do treino (Fase 0): grande e nítida no topo.
	hint_box = PanelContainer.new()
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(INDIGO, 0.88)
	hsb.border_color = TURQUOISE
	hsb.set_border_width_all(2)
	hsb.set_corner_radius_all(6)
	hsb.set_content_margin_all(10)
	hsb.content_margin_left = 22
	hsb.content_margin_right = 22
	hint_box.add_theme_stylebox_override("panel", hsb)
	_place(hint_box, 0.5, 0.0, -300, 150, 340, 198)
	hint_box.visible = false
	add_child(hint_box)
	hint_label = _label(26, Color("#7ff8f0"), 6)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_box.add_child(hint_label)

	toast_label = _label(17, Color("#ffd36b"), 6)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(toast_label, 0.5, 1.0, -340, -232, 340, -206)
	toast_label.modulate.a = 0.0
	add_child(toast_label)


## Ancora o controle num ponto (ax, ay de 0 a 1) da tela e define a caixa em pixels a partir dele.
func _place(c: Control, ax: float, ay: float, l: float, t: float, r: float, b: float) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = l
	c.offset_top = t
	c.offset_right = r
	c.offset_bottom = b


## Barra com moldura de pixel art: preenchimento colorido + rastro branco que desce devagar.
func _framed_bar(art_name: String, scale: float, fill_color: Color) -> Dictionary:
	var tex: Texture2D = Art.tex(art_name)
	var root := Control.new()
	root.custom_minimum_size = tex.get_size() * scale
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slot: Rect2 = BAR_SLOTS[art_name]
	slot = Rect2(slot.position * scale, slot.size * scale)
	var frame := TextureRect.new()
	frame.texture = tex
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.size = tex.get_size() * scale
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(frame)
	var trail := ColorRect.new()
	trail.color = Color(1.0, 0.95, 0.85, 0.85)
	trail.position = slot.position
	trail.size = slot.size
	trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(trail)
	var fill := ColorRect.new()
	fill.color = fill_color
	fill.position = slot.position
	fill.size = slot.size
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fill)
	var shine := ColorRect.new()
	shine.color = Color(1, 1, 1, 0.35)
	shine.position = Vector2(0, 0)
	shine.size = Vector2(slot.size.x, maxf(2.0, slot.size.y * 0.2))
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.add_child(shine)
	return {"root": root, "fill": fill, "trail": trail, "shine": shine, "width": slot.size.x, "ratio": 1.0, "trail_ratio": 1.0}


func _set_bar(bar: Dictionary, ratio: float, delta: float) -> void:
	ratio = clampf(ratio, 0.0, 1.0)
	var shown: float = lerpf(bar["ratio"], ratio, clampf(18.0 * delta, 0.0, 1.0))
	bar["ratio"] = shown
	var tr: float = bar["trail_ratio"]
	tr = maxf(shown, tr - delta * 0.35) if tr > shown else shown
	bar["trail_ratio"] = tr
	var w: float = bar["width"]
	var fill: ColorRect = bar["fill"]
	fill.size.x = w * shown
	var shine: ColorRect = bar["shine"]
	shine.size.x = w * shown
	var trail: ColorRect = bar["trail"]
	trail.size.x = w * tr


func say_lines(lines: Array) -> void:
	queue.append_array(lines)
	if not showing:
		_next_line()


func _next_line() -> void:
	if queue.is_empty():
		dialog.visible = false
		showing = false
		return
	var l: Dictionary = queue.pop_front()
	showing = true
	dialog.visible = true
	name_label.text = l["name"]
	text_label.text = l["text"]
	text_label.visible_ratio = 0.0
	portrait.texture = l["portrait"]
	portrait.visible = l["portrait"] != null
	line_t = 1.4 + String(l["text"]).length() * 0.045


func banner(title: String, sub: String) -> void:
	banner_title.text = title
	banner_sub.text = sub
	if banner_tw:
		banner_tw.kill()
	banner_box.modulate.a = 0.0
	banner_tw = create_tween()
	banner_tw.tween_property(banner_box, "modulate:a", 1.0, 0.35)
	banner_tw.tween_interval(2.2)
	banner_tw.tween_property(banner_box, "modulate:a", 0.0, 0.6)


## Faixas de cinema: entram na cena do chefe e escondem o resto da interface.
func cinema(on: bool) -> void:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(cine_bars[0], "offset_bottom", 78.0 if on else 0.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(cine_bars[1], "offset_top", -78.0 if on else 0.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for c in get_children():
		if c is Control and not c in cine_bars and c != boss_name and c != toast_label and c != dialog and c != pause_box:
			tw.tween_property(c, "modulate:a", 0.0 if on else 1.0, 0.3)
	if not on:
		tw.tween_property(boss_name, "modulate:a", 0.0, 0.3)


func boss_card_out() -> void:
	create_tween().tween_property(boss_name, "modulate:a", 0.0, 0.25)


func boss_card(title: String, sub: String, color: Color) -> void:
	var a: Label = boss_name.get_child(0)
	var b: Label = boss_name.get_child(1)
	a.text = title
	b.text = sub
	a.add_theme_color_override("font_color", color.lerp(Color.WHITE, 0.25))
	var tw := create_tween()
	tw.tween_property(boss_name, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(boss_name, "offset_left", 70.0, 0.45).from(-40.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func toast(text: String) -> void:
	toast_label.text = text
	if toast_tw:
		toast_tw.kill()
	toast_label.modulate.a = 1.0
	toast_tw = create_tween()
	toast_tw.tween_interval(1.6)
	toast_tw.tween_property(toast_label, "modulate:a", 0.0, 0.5)


func _process(delta: float) -> void:
	if game == null or game.player == null:
		return
	var tree := get_tree()
	if tree.paused:
		var dv := 0.0
		var kind := ""
		if Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("move_right"):
			kind = "music"
			dv = 0.1 if Input.is_action_just_pressed("move_right") else -0.1
		elif Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("move_down"):
			kind = "sfx"
			dv = 0.1 if Input.is_action_just_pressed("move_up") else -0.1
		if kind != "":
			Som.set_volume(kind, snappedf(float(Som.volume[kind]) + dv, 0.1))
			Som.play("ui_move")
			_update_pause_text()
		if Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("confirm"):
			tree.paused = false
			set_paused(false)
		elif Input.is_action_just_pressed("leave"):
			tree.paused = false
			Engine.time_scale = 1.0
			game.state.run_count = 0
			tree.change_scene_to_file("res://map.tscn")
		return
	if Input.is_action_just_pressed("pause") and not game.game_over and not game.leaving and not game.parts.choosing:
		tree.paused = true
		set_paused(true)
		return
	var pl = game.player
	var st = game.state
	_set_bar(zeus_bar, float(pl.hp) / float(pl.max_hp), delta)
	energy_label.text = str(st.energia)
	_update_avatar(delta, pl)
	_update_score(delta)
	var sp: float = pl.special / pl.SPECIAL_MAX
	_set_bar(special_bar, sp, delta)
	var ready := sp >= 1.0
	var fc: Color = pl.hero_color if ready else special_bar["fill_color"]
	(special_bar["fill"] as ColorRect).color = fc * (1.0 + 0.35 * sin(game.time * 10.0)) if ready else fc
	special_badge.modulate = Color(1, 1, 1, 1) if ready else Color(0.35, 0.35, 0.45, 0.7)
	special_badge.scale = Vector2.ONE * (1.0 + 0.08 * sin(game.time * 8.0) if ready else 1.0)
	for i in lives_box.get_child_count():
		var lt: TextureRect = lives_box.get_child(i)
		lt.texture = Art.tex("life_full" if i < st.lives else "life_empty")
	_update_interact()
	run_label.text = "Fase %d · %s · Tentativa %d" % [st.phase, game.phase_info["name"], st.run_count]

	var b = game.boss
	(boss_box.get_child(0) as Label).text = "%s · %s" % [b.display_name(), b.info["title"]] if b != null and is_instance_valid(b) else ""
	boss_box.visible = game.boss_visible and b != null and is_instance_valid(b) and not b.dead
	if boss_box.visible:
		_set_bar(boss_bar, float(b.hp) / float(b.max_hp), delta)

	if showing:
		var total := maxf(1.0, float(text_label.text.length()))
		text_label.visible_ratio = minf(1.0, text_label.visible_ratio + delta * 40.0 / total)
		line_t -= delta
		if Input.is_action_just_pressed("skip"):
			if text_label.visible_ratio < 1.0:
				text_label.visible_ratio = 1.0
			else:
				line_t = 0.0
		if line_t <= 0.0:
			_next_line()


## "E: falar com Xangô" flutuando sobre o deus libertado.
func _update_interact() -> void:
	var show: bool = game.can_interact()
	interact_label.visible = show
	if not show:
		return
	var p: Vector3 = game.god_pivot.global_position + Vector3(0, 3.0, 0)
	var sp: Vector2 = game.camera.unproject_position(p)
	interact_label.text = "E · falar com %s" % Data.NAMES[game.god_id]
	interact_label.size = Vector2(360, 30)
	interact_label.position = sp - Vector2(180, 15 + 4.0 * sin(game.time * 4.0))


func set_paused(on: bool) -> void:
	pause_box.visible = on
	_update_pause_text()


func _bar10(v: float) -> String:
	var n := int(round(v * 10.0))
	return "■".repeat(n) + "□".repeat(10 - n)


func _update_pause_text() -> void:
	pause_label.text = "PAUSA\n\nMúsica  ← %s →  %d%%\nEfeitos  ↓ %s ↑  %d%%\n\nEnter · continuar\nM · voltar ao mapa (perde a tentativa)" % [
		_bar10(Som.volume["music"]), int(round(Som.volume["music"] * 100.0)),
		_bar10(Som.volume["sfx"]), int(round(Som.volume["sfx"] * 100.0))]


func set_hint(text: String) -> void:
	hint_box.visible = text != ""
	if text != "" and hint_label.text != text:
		hint_label.text = text
		hint_box.modulate.a = 0.0
		create_tween().tween_property(hint_box, "modulate:a", 1.0, 0.25)


## Pisca os ícones de vida quando uma é perdida.
func flash_lives() -> void:
	var tw := create_tween()
	for i in 3:
		tw.tween_property(lives_box, "modulate", Color(2.0, 0.6, 0.6), 0.12)
		tw.tween_property(lives_box, "modulate", Color(1, 1, 1), 0.12)



func refresh_build() -> void:
	for c in build_box.get_children():
		c.queue_free()
	for rid in game.state.build:
		var icon := TextureRect.new()
		icon.texture = Art.tex("relic_" + rid)
		icon.custom_minimum_size = Vector2(46, 46)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.tooltip_text = Data.RELICS[rid]["name"]
		build_box.add_child(icon)


func _update_score(delta: float) -> void:
	if game.tutorial:
		score_box.visible = false
	# o número sobe rolando até o valor real
	if shown_score != game.score:
		var was := shown_score
		shown_score = mini(game.score, shown_score + maxi(1, int((game.score - shown_score) * minf(1.0, delta * 10.0))))
		if game.score - was > 120:
			score_label.scale = Vector2.ONE * 1.12
			if score_medal != null:
				score_medal.scale = Vector2.ONE * 1.25
	score_label.scale = score_label.scale.lerp(Vector2.ONE, minf(1.0, delta * 8.0))
	if score_medal != null:
		# a moeda gira (achatando na horizontal) enquanto os pontos sobem, e pulsa nos ganhos grandes
		var spin := 1.0 if shown_score == game.score else absf(cos(Time.get_ticks_msec() * 0.012))
		var sc := score_medal.scale.lerp(Vector2.ONE, minf(1.0, delta * 6.0))
		score_medal.scale = Vector2(maxf(0.15, spin) * sc.y, sc.y)
	score_label.text = _thousands(shown_score)
	if game.combo >= 2:
		combo_box.visible = true
		combo_label.text = "COMBO %d  ·  x%.2f" % [game.combo, game.score_mult()]
		combo_box.modulate.a = clampf(game.combo_t / 0.8, 0.3, 1.0)
	else:
		combo_box.visible = false


static func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


## Resumo da fase quando o deus é libertado.
func show_results(r: Dictionary) -> void:
	if results_box == null:
		results_box = PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(NIGHT, 0.92)
		sb.border_color = GOLD
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(16)
		results_box.add_theme_stylebox_override("panel", sb)
		_place(results_box, 1.0, 0.5, -380, -150, -26, 150)
		add_child(results_box)
		results_label = _label(18, CREAM, 4)
		results_box.add_child(results_label)
	results_label.text = "FASE CONCLUÍDA\n\nFase: +%s\nTempo %d:%02d: +%s\nVidas: +%s\nMaior combo: %d   ·   Parries: %d\n\nTOTAL  %s\n%s" % [
		_thousands(r["clear"]), r["secs"] / 60, r["secs"] % 60, _thousands(r["time"]), _thousands(r["lives"]),
		r["combo"], r["parries"], _thousands(r["score"]),
		"NOVO RECORDE!" if r["record"] else "Recorde: %s" % _thousands(r["best"])]
	results_box.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(results_box, "modulate:a", 1.0, 0.4)
	tw.tween_interval(6.0)
	tw.tween_property(results_box, "modulate:a", 0.0, 0.8)



## Rosto do herói (retrato de diálogo recortado no rosto) para o medalhão da barra de vida.
func _set_avatar(face: String) -> void:
	if face == avatar_face:
		return
	avatar_face = face
	var who: String = game.state.hero
	var base: String = Data.TALK.get(who, "zeus_portrait")
	var path := "%s_%s" % [base, face]
	if not ResourceLoader.exists("res://assets/%s.png" % path):
		path = base + "_talk_01"
	var tex: Texture2D = Art.tex(path)
	var at := AtlasTexture.new()
	at.atlas = tex
	var w := tex.get_width()
	var side := 74.0
	at.region = Rect2(w * 0.5 - side * 0.5 + 4.0, 12.0, side, side)    # recorte no rosto
	avatar.texture = at


func _update_avatar(delta: float, pl) -> void:
	hurt_face_t -= delta
	if last_hp >= 0 and pl.hp < last_hp:
		hurt_face_t = 0.6
	last_hp = pl.hp
	var face := "talk_01"
	if pl.dead or hurt_face_t > 0.0:
		face = "shout"
	elif fmod(game.time, 4.0) > 3.85:
		face = "blink"
	elif pl.special >= pl.SPECIAL_MAX:
		face = "happy"
	_set_avatar(face)
	avatar.modulate = Color(1.6, 0.6, 0.6) if hurt_face_t > 0.4 else (Color(0.8, 0.8, 0.9) if float(pl.hp) / float(pl.max_hp) < 0.25 and int(game.time * 3.0) % 2 == 0 else Color(1, 1, 1))



## Contador de pontos no canto superior direito: placa de bronze com a moeda-raio à esquerda e o combo embaixo.
func _build_score() -> void:
	var has_art := ResourceLoader.exists("res://assets/score_frame.png")
	score_box = Control.new()
	score_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(score_box, 1.0, 0.0, -384, 12, -22, 74)          # 362 x 62
	add_child(score_box)
	if has_art:
		var fr := _art_rect("score_frame")
		fr.set_anchors_preset(Control.PRESET_FULL_RECT)
		score_box.add_child(fr)
		score_medal = _art_rect("score_medal")
		_place(score_medal, 0.0, 0.0, -6, -4, 64, 66)
		score_medal.pivot_offset = Vector2(35, 35)
		score_box.add_child(score_medal)
	var cap := _label(13, CREAM, 4)
	cap.text = "PONTOS"
	_place(cap, 0.0, 0.0, 72, 14, 160, 48)
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score_box.add_child(cap)
	score_label = _label(28, GOLD, 8)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(score_label, 0.0, 0.0, 120, 8, 318, 54)
	score_label.pivot_offset = Vector2(198, 23)
	score_box.add_child(score_label)

	combo_box = Control.new()
	combo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(combo_box, 1.0, 0.0, -230, 74, -22, 135)          # 208 x 61
	add_child(combo_box)
	if has_art:
		var cf := _art_rect("combo_frame")
		cf.set_anchors_preset(Control.PRESET_FULL_RECT)
		combo_box.add_child(cf)
	combo_label = _label(15, TURQUOISE, 5)
	combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combo_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(combo_label, 0.0, 0.0, 50, 18, 194, 48)
	combo_box.add_child(combo_label)
	combo_box.visible = false


func _art_rect(name: String) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Art.tex(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Energia entrou na bolsa: o contador pulsa.
func weapon_card(id: String) -> void:
	arms.show_card(id)


func weapon_choice(id: String) -> void:
	arms.show_choice(id)


func refresh_weapons() -> void:
	arms.refresh()


func energy_pulse() -> void:
	energy_box.pivot_offset = Vector2(14, 14)
	energy_box.scale = Vector2(1.18, 1.18)
	var tw := create_tween()
	tw.tween_property(energy_box, "scale", Vector2.ONE, 0.18)
