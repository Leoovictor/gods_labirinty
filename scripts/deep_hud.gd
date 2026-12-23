extends CanvasLayer
## Interface da fase 3D: saúde, vidas, frutos de luz, sementes, dicas, falas, pausa e a cortina preta.

const Art = preload("res://scripts/art.gd")
const Ui = preload("res://scripts/ui.gd")
const Data = preload("res://scripts/data.gd")

const K := 1.2
const SLOT := Rect2(53, 16, 235, 19)      # trilho da barra na arte healthbar_zeus

var game
var fill: ColorRect
var trail: ColorRect
var lives: HBoxContainer
var orb_label: Label
var seed_label: Label
var tip_label: Label
var tip_box: PanelContainer
var tip_tw: Tween
var ban: VBoxContainer
var ban_a: Label
var ban_b: Label
var ban_tw: Tween
var talk: PanelContainer
var talk_name: Label
var talk_text: Label
var talk_pic: TextureRect
var talk_t := 0.0
var pause_box: PanelContainer
var black: ColorRect
var ratio := 1.0
var trail_r := 1.0


func setup(g) -> void:
	game = g
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(Ui.vignette(0.55))
	var root := VBoxContainer.new()
	root.position = Vector2(26, 20)
	root.add_theme_constant_override("separation", 6)
	add_child(root)
	var tex: Texture2D = Art.tex("healthbar_zeus")
	var bar := Control.new()
	bar.custom_minimum_size = tex.get_size() * K
	root.add_child(bar)
	var fr := Ui.pixel_rect(tex)
	fr.size = tex.get_size() * K
	bar.add_child(fr)
	trail = ColorRect.new()
	trail.color = Color(1, 0.95, 0.85, 0.85)
	fill = ColorRect.new()
	fill.color = Ui.TURQUOISE
	for r in [trail, fill]:
		r.position = SLOT.position * K
		r.size = SLOT.size * K
		bar.add_child(r)
	var av := Ui.pixel_rect(Art.tex(Data.TALK.get(game.state.hero, "zeus_portrait") + "_talk_01"))
	av.position = Vector2(8, 8) * K
	av.size = Vector2(36, 36) * K
	av.material = ShaderMaterial.new()
	av.material.shader = Shader.new()
	av.material.shader.code = "shader_type canvas_item;\nvoid fragment(){ vec4 c = texture(TEXTURE, UV); c.a *= step(distance(UV, vec2(0.5)), 0.5); COLOR = c * COLOR; }"
	bar.add_child(av)
	lives = HBoxContainer.new()
	root.add_child(lives)
	for i in game.state.max_lives():
		var l := Ui.pixel_rect(Art.tex("life_full"))
		l.custom_minimum_size = Vector2(38, 34)
		lives.add_child(l)
	var row := HBoxContainer.new()
	root.add_child(row)
	var ic := Ui.pixel_rect(Art.tex("energy_orb"))
	ic.custom_minimum_size = Vector2(28, 28)
	row.add_child(ic)
	orb_label = Ui.label(20, Ui.CREAM, 6)
	row.add_child(orb_label)
	seed_label = Ui.label(20, Ui.GOLD, 6)
	row.add_child(seed_label)

	tip_box = Ui.panel(Color(Ui.NIGHT, 0.85), Ui.TURQUOISE, 2)
	Ui.place(tip_box, 0.5, 1.0, -430, -92, 430, -34)
	tip_label = Ui.label(19, Ui.CREAM, 4)
	tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_box.add_child(tip_label)
	tip_box.modulate.a = 0.0
	add_child(tip_box)

	ban = VBoxContainer.new()
	Ui.place(ban, 0.5, 0.0, -560, 176, 560, 320)
	ban_a = Ui.label(50, Ui.GOLD, 14)
	ban_b = Ui.label(22, Ui.CREAM, 8)
	for l in [ban_a, ban_b]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ban.add_child(l)
	ban.modulate.a = 0.0
	add_child(ban)

	talk = Ui.panel(Color(Ui.NIGHT, 0.92), Ui.BRONZE)
	Ui.place(talk, 1.0, 0.0, -520, 20, -24, 150)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	talk.add_child(h)
	talk_pic = Ui.pixel_rect(null)
	talk_pic.custom_minimum_size = Vector2(84, 84)
	h.add_child(talk_pic)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	talk_name = Ui.label(18, Ui.GOLD, 5)
	v.add_child(talk_name)
	talk_text = Ui.label(17, Ui.CREAM, 3)
	talk_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(talk_text)
	talk.visible = false
	add_child(talk)

	pause_box = Ui.pause_panel()
	var pl := Ui.label(20, Ui.CREAM, 4)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pl.size_flags_vertical = Control.SIZE_FILL
	pl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pl.text = "PAUSA\n\nEsc ou Enter · continuar\nM · sair das raízes (o deus continua livre)\n\nWASD andar · Espaço pular · L dash\nJ golpear · Q / E girar a câmera"
	pause_box.add_child(pl)
	pause_box.visible = false
	add_child(pause_box)

	black = ColorRect.new()
	black.color = Color(0.0, 0.02, 0.04, 1.0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	fade(0.0, 0.7)
	pop_orbs()


func fade(to: float, time: float) -> void:
	var tw := create_tween()
	tw.tween_property(black, "color:a", to, time)
	await tw.finished


func tip(text: String, time: float) -> void:
	tip_label.text = text
	if tip_tw:
		tip_tw.kill()
	tip_tw = create_tween()
	tip_tw.tween_property(tip_box, "modulate:a", 1.0, 0.2)
	tip_tw.tween_interval(time)
	tip_tw.tween_property(tip_box, "modulate:a", 0.0, 0.5)


func banner(a: String, b: String, time := 2.0) -> void:
	ban_a.text = a
	ban_b.text = b
	if ban_tw:
		ban_tw.kill()
	ban_tw = create_tween()
	ban_tw.tween_property(ban, "modulate:a", 1.0, 0.3)
	ban_tw.tween_interval(time)
	ban_tw.tween_property(ban, "modulate:a", 0.0, 0.5)


func say(who: String, text: String) -> void:
	talk_name.text = Data.NAMES[who]
	talk_text.text = text
	talk_text.visible_ratio = 0.0
	talk_pic.texture = Art.tex(Data.TALK[who] + "_talk_01")
	talk.visible = true
	talk_t = 2.5 + text.length() * 0.05


func pop_orbs() -> void:
	orb_label.text = "%d" % game.orb_count
	seed_label.text = "    ✦ %d/3" % game.seeds


func _process(delta: float) -> void:
	if game == null or game.player == null:
		return
	var tree := get_tree()
	if tree.paused:
		if Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("confirm"):
			tree.paused = false
			pause_box.visible = false
		elif Input.is_action_just_pressed("leave"):
			tree.paused = false
			pause_box.visible = false
			game._give_up("Você deixa as raízes")
		return
	if Input.is_action_just_pressed("pause") and not game.finished:
		tree.paused = true
		pause_box.visible = true
		return
	ratio = clampf(float(game.player.hp) / game.player.max_hp, 0.0, 1.0)
	trail_r = maxf(ratio, trail_r - delta * 0.5)
	fill.size.x = SLOT.size.x * K * ratio
	trail.size.x = SLOT.size.x * K * trail_r
	fill.color = Ui.TURQUOISE if ratio > 0.3 else Color("#ff5a6a")
	for i in lives.get_child_count():
		(lives.get_child(i) as TextureRect).texture = Art.tex("life_full" if i < game.state.lives else "life_empty")
	if talk.visible:
		talk_t -= delta
		talk_text.visible_ratio = minf(1.0, talk_text.visible_ratio + delta * 32.0 / maxf(1.0, talk_text.text.length()))
		if talk_t <= 0.0:
			talk.visible = false
