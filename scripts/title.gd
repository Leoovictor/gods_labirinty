extends Control
## TELA INICIAL: título, Zeus e os deuses do capítulo, menu Continuar / Jogos salvos / Novo jogo / Sair.
## Novo jogo → escolhe o espaço → abertura (diálogo) → mapa. Continuar → mapa com o último jogo salvo.
## Testes: `-- --level --phase=2` vai direto para uma fase; `-- --autoplay` joga o fluxo inteiro sozinho.

const Art = preload("res://scripts/art.gd")
const Data = preload("res://scripts/data.gd")
const Ui = preload("res://scripts/ui.gd")
const Saves = preload("res://scripts/saves_screen.gd")

var state
var t := 0.0
var bg: TextureRect
var title: Control
var bolt_glow: TextureRect
var rift_glow: TextureRect
var options: Array = []      # [{"id", "label"}]
var labels: Array = []
var idx := 0
var busy := false
var saves: Control          # tela de jogos salvos aberta
var menu: VBoxContainer


func _ready() -> void:
	state = get_node("/root/RunState")
	Som.music("title")
	if state.in_game:              # voltou do mapa: guarda e fecha o jogo atual
		state.save_game()
		state.in_game = false
	var args := OS.get_cmdline_user_args()
	if "--level" in args:
		for a in args:
			if a.begins_with("--phase="):
				state.phase = clampi(int(a.substr(8)), 0, 4)
		get_tree().change_scene_to_file.call_deferred("res://main.tscn")
		return
	if "--map" in args:
		# teste: abre o mapa com N deuses libertados (--rescued=N), sem mexer no save
		var n := 0
		for a in args:
			if a.begins_with("--rescued="):
				n = clampi(int(a.substr(10)), 0, 4)
		state.tutorial_done = true
		state.rescued = []
		for i in n:
			state.rescued.append(Data.PHASES[i]["god"])
		state.map_node = mini(n + 1, 4)
		get_tree().change_scene_to_file.call_deferred("res://map.tscn")
		return
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()


func _build() -> void:
	var back := ColorRect.new()
	back.color = Color("#070914")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	# Arte da tela inicial gerada com o ChatGPT: capítulo 1 = Zeus e os deuses do Brasil (art_src/brasil);
	# capítulo 3 = Zeus e os quatro Orixás (art_src/title).
	var art_name := "title_art" if Data.CURRENT_CHAPTER == 3 or not ResourceLoader.exists("res://assets/title_art_brasil.png") else "title_art_brasil"
	bg = Ui.pixel_rect(Art.tex(art_name))
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = Vector2(1280, 720) * 1.06
	add_child(bg)
	if art_name == "title_art_brasil":
		# luzes vivas sobre a arte: o raio de Zeus e a fenda violeta no céu (posição em fração da imagem)
		bolt_glow = _glow(Vector2(0.875, 0.45), 330.0, Color("#44e6de"))
		rift_glow = _glow(Vector2(0.62, 0.3), 620.0, Color("#8a4dff"))
	add_child(Ui.embers(Color("#ffd36b"), 50))
	# Sombra à esquerda para o título e o menu ficarem legíveis sobre a arte.
	var side := TextureRect.new()
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([Color(0.02, 0.02, 0.07, 0.75), Color(0.02, 0.02, 0.07, 0.4), Color(0.02, 0.02, 0.07, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(1, 0)
	side.texture = gt
	side.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	side.stretch_mode = TextureRect.STRETCH_SCALE
	Ui.place(side, 0.0, 0.0, 0, 0, 760, 720)
	add_child(side)
	add_child(Ui.vignette(0.45))

	# Logo gerado com o ChatGPT (art_src/logo, logo_a). Alternativa em assets/logo_alt.png.
	if ResourceLoader.exists("res://assets/logo.png"):
		var logo := TextureRect.new()
		logo.texture = Art.tex("logo")
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		Ui.place(logo, 0.0, 0.0, 34, 14, 610, 324)
		logo.pivot_offset = Vector2(288, 155)
		title = logo
	else:
		var tl := Ui.label(64, Ui.GOLD, 16)
		tl.text = "LABYRINTH\nOF THE GODS"
		Ui.place(tl, 0.0, 0.0, 70, 70, 700, 250)
		title = tl
	add_child(title)
	# Placa do capítulo atual (--chapter=N mostra outra, para testar as artes).
	var chn: int = Data.CURRENT_CHAPTER
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--chapter="):
			chn = clampi(int(a.substr(10)), 1, Data.CHAPTERS.size())
	var plaque := Ui.chapter_plaque(Data.CHAPTERS[chn - 1], 460.0)
	plaque.position = Vector2(92, 312)
	add_child(plaque)

	menu = VBoxContainer.new()
	menu.add_theme_constant_override("separation", 6)
	Ui.place(menu, 0.0, 0.0, 110, 410, 540, 640)
	add_child(menu)
	_fill_menu()
	var help := Ui.label(15, Color(1, 0.95, 0.85, 0.7), 4)
	help.text = "↑/↓ escolher · Enter confirmar   |   Jogo: A/D mover · Espaço pular · J atacar · L dash · K raio · Q especial · E falar"
	Ui.place(help, 0.0, 1.0, 40, -40, 1240, -14)
	add_child(help)
	if "--saves" in OS.get_cmdline_user_args():
		_open_saves("load")
	elif "--autoplay" in OS.get_cmdline_user_args():
		get_tree().create_timer(1.0).timeout.connect(func(): _start(1, true))


func _fill_menu() -> void:
	for l in labels:
		l.queue_free()
	labels = []
	idx = 0
	options = []
	if state.has_save():
		options.append({"id": "continue", "label": "Continuar"})
		options.append({"id": "saves", "label": "Jogos salvos"})
	options.append({"id": "new", "label": "Novo jogo"})
	options.append({"id": "quit", "label": "Sair"})
	for o in options:
		var l := Ui.label(32, Ui.CREAM, 8)
		l.text = o["label"]
		menu.add_child(l)
		labels.append(l)
	_update_menu()


func _glow(at: Vector2, size: float, color: Color) -> TextureRect:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(color, 0.55), Color(color, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var r := TextureRect.new()
	r.texture = gt
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.size = Vector2(size, size)
	r.position = bg.size * at - r.size * 0.5
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	r.material = m
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(r)
	return r


func _update_menu() -> void:
	for i in labels.size():
		var l: Label = labels[i]
		var on := i == idx
		l.text = ("›  " if on else "    ") + String(options[i]["label"])
		l.add_theme_color_override("font_color", Ui.GOLD if on else Color(Ui.CREAM, 0.75))


func _process(delta: float) -> void:
	t += delta
	bg.position = Vector2(-38.0 + sin(t * 0.1) * 30.0, -22.0 + cos(t * 0.08) * 14.0)
	if bolt_glow != null:
		bolt_glow.modulate.a = 0.45 + 0.2 * sin(t * 9.0) + 0.15 * sin(t * 23.0)
		# de vez em quando a fenda relampeja
		var f := fmod(t, 5.0)
		rift_glow.modulate.a = 0.25 + 0.1 * sin(t * 1.4) + (0.55 * maxf(0.0, sin(f * 26.0)) if f < 0.35 else 0.0)
	title.modulate = Color(1, 1, 1) * (1.0 + 0.06 * sin(t * 2.0))
	title.scale = Vector2.ONE * (1.0 + 0.012 * sin(t * 1.3))     # respira devagar
	if busy or saves != null:
		return
	if Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("move_right"):
		Som.play("ui_move")
		idx = (idx + 1) % options.size()
		_update_menu()
	elif Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("move_left"):
		Som.play("ui_move")
		idx = (idx + options.size() - 1) % options.size()
		_update_menu()
	elif Input.is_action_just_pressed("confirm"):
		Som.play("ui_confirm")
		_choose(options[idx]["id"])


func _choose(id: String) -> void:
	if busy:
		return
	match id:
		"quit":
			get_tree().quit()
		"continue":
			_start(state._last_slot(), false)
		"saves":
			_open_saves("load")
		"new":
			if state.has_save():
				_open_saves("new")
			else:
				_start(1, true)


func _open_saves(mode: String) -> void:
	saves = Saves.new()
	add_child(saves)
	saves.open(state, mode)
	saves.chosen.connect(_start)
	saves.closed.connect(func():
		saves.queue_free()
		await get_tree().process_frame
		saves = null
		_fill_menu())


func _start(n: int, is_new: bool) -> void:
	if busy:
		return
	busy = true
	if is_new:
		state.new_game(n)
		state.seen_intro = true
		state.pending_dialogue = {"lines": Data.INTRO, "next": "res://map.tscn"}
		Ui.fade_to(self, "res://dialogue.tscn")
	elif state.load_game(n):
		Ui.fade_to(self, "res://map.tscn")
	else:
		busy = false
