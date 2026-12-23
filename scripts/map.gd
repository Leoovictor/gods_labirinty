extends Control
## TELA DO MAPA: o herói anda livre pelo mundo (map_world.gd) e entra nas fases com E/Enter.
## Tab abre a seleção de heróis, B as relíquias, L (ou a tenda) a loja, Esc volta à tela inicial.

const Art = preload("res://scripts/art.gd")
const Data = preload("res://scripts/data.gd")
const Ui = preload("res://scripts/ui.gd")
const WorldScript = preload("res://scripts/map_world.gd")

var state
var t := 0.0
var auto := false
var auto_t := 0.0
var tour := 0

var world                      # map_world.gd
var info_title: Label
var info_god: Label
var info_hint: Label
var hero_pic: TextureRect
var hero_name: Label
var top_label: Label
var lives_box: HBoxContainer
var toast_label: Label
var toast_tw: Tween
var banner: Label

var select_open := false
var select_root: Control
var select_idx := 0
var cards: Array = []
var build_open := false
var build_root: Control
var build_idx := 0
var relic_cards: Array = []
var build_title: Label
var shop_open := false
var shop_root: Control
var shop_idx := 0
var shop_cards: Array = []
var shop_energy: Label
var shop_talk: Label


func _ready() -> void:
	state = get_node("/root/RunState")
	Som.music("map")
	if state.in_game:
		state.save_game()           # chegar ao mapa sempre salva
	auto = "--autoplay" in OS.get_cmdline_user_args()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	world.place(state.map_node)
	_refresh()
	_arrival_news()
	if "--select" in OS.get_cmdline_user_args():
		_open_select()
	if "--build" in OS.get_cmdline_user_args():
		state.load_game()       # teste: abre direto no mapa com o save de teste
		state.build = state.build.slice(0, 2)
		_refresh()
		_open_build()
	if "--shoptest" in OS.get_cmdline_user_args():
		# teste: energia de sobra, algumas compras e a loja aberta
		state.energia = 700
		for id in ["coracao", "coracao", "nectar", "fio", "bau", "nectar", "sandalias", "sandalias", "sandalias"]:
			state.buy(id)
		state.energia = 230
		_refresh()
		shop_idx = 2
		_open_shop()


func _build() -> void:
	if "--tour" in OS.get_cmdline_user_args():
		state.rescued = Data.PHASES.slice(0, 3).map(func(ph): return ph["god"])
		state.map_node = 0
	world = WorldScript.new()
	add_child(world)
	world.setup(self)
	add_child(Ui.vignette(0.55))
	add_child(Ui.embers(Color("#b89cff"), 40))

	# Barra do topo: deuses libertados, dracmas, vidas.
	var top := Ui.panel(Color(Ui.INDIGO, 0.85), Ui.BRONZE, 2)
	Ui.place(top, 0.0, 0.0, 16, 14, 640, 66)
	add_child(top)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 14)
	top.add_child(th)
	top_label = Ui.label(19, Ui.CREAM, 4)
	th.add_child(top_label)
	lives_box = HBoxContainer.new()
	th.add_child(lives_box)
	for i in state.max_lives():
		var lt := Ui.pixel_rect(Art.tex("life_full"))
		lt.custom_minimum_size = Vector2(34, 30)
		lives_box.add_child(lt)

	# Cartão da fase no canto inferior direito.
	var info := Ui.panel(Color(Ui.NIGHT, 0.93), Ui.BRONZE)
	Ui.place(info, 1.0, 1.0, -452, -212, -16, -16)
	info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(info)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 3)
	info.add_child(iv)
	info_title = Ui.label(22, Ui.GOLD, 7)
	iv.add_child(info_title)
	info_god = Ui.label(15, Ui.CREAM, 4)
	info_god.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_god.custom_minimum_size = Vector2(390, 0)
	iv.add_child(info_god)
	info_hint = Ui.label(13, Color(1, 0.95, 0.85, 0.75), 3)
	info_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	iv.add_child(info_hint)
	var sep := ColorRect.new()
	sep.color = Color(Ui.BRONZE, 0.6)
	sep.custom_minimum_size = Vector2(0, 2)
	iv.add_child(sep)
	var ih := HBoxContainer.new()
	ih.add_theme_constant_override("separation", 12)
	iv.add_child(ih)
	hero_pic = Ui.pixel_rect(null)
	hero_pic.custom_minimum_size = Vector2(52, 52)
	ih.add_child(hero_pic)
	var hv := VBoxContainer.new()
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	hv.add_theme_constant_override("separation", 0)
	ih.add_child(hv)
	hero_name = Ui.label(19, Ui.TURQUOISE, 5)
	hv.add_child(hero_name)
	var hk := Ui.label(13, Color(1, 0.95, 0.85, 0.7), 3)
	hk.text = "Herói  ·  Tab · trocar  ·  B · relíquias  ·  L · loja"
	hv.add_child(hk)

	toast_label = Ui.label(20, Color("#ffd36b"), 8)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.place(toast_label, 0.5, 0.0, -500, 150, 500, 180)
	toast_label.modulate.a = 0.0
	add_child(toast_label)
	banner = Ui.label(46, Ui.GOLD, 12)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.place(banner, 0.5, 0.0, -600, 90, 600, 150)
	banner.modulate.a = 0.0
	add_child(banner)
	_build_select()
	_build_build()
	_build_shop()


func _refresh() -> void:
	world.refresh()
	top_label.text = "Deuses libertados %d/4   ·   Energia %d   ·   Vidas" % [state.rescued.size(), state.energia]
	while lives_box.get_child_count() < state.max_lives():   # Fio das Moiras: mais um coração
		var lt := Ui.pixel_rect(Art.tex("life_full"))
		lt.custom_minimum_size = Vector2(34, 30)
		lives_box.add_child(lt)
	for i in lives_box.get_child_count():
		(lives_box.get_child(i) as TextureRect).texture = Art.tex("life_full" if i < state.lives else "life_empty")
	var walk_hint := "WASD ou setas · andar   ·   Esc · tela inicial"
	var n: int = -1 if world.near == null else int(world.near["id"])
	if n < 0:
		var nxt := next_phase()
		info_title.text = "Capítulo %d" % Data.CURRENT_CHAPTER
		info_god.text = "Todos os deuses daqui estão livres. Explore à vontade." if nxt < 0 else ("Siga as pedras douradas até o ponto %d: %s." % [nxt, "o treino do Oráculo" if nxt == 0 else Data.PHASES[nxt - 1]["name"]])
		info_hint.text = walk_hint
	elif n == 5:
		info_title.text = "Tenda do Oráculo"
		info_god.text = "Troque a energia das sombras por melhorias que ficam para sempre."
		info_hint.text = "E · entrar na loja   ·   " + walk_hint
	elif n == 0:
		info_title.text = "Fase 0 · Treino"
		info_god.text = "Aos pés da grande %s, onde Zeus chegou. O Oráculo ensina os comandos%s." % ["árvore do iroko" if Data.CURRENT_CHAPTER == 3 else "samaúma", " (concluído)" if state.tutorial_done else ""]
		info_hint.text = "E · treinar   ·   " + walk_hint
	else:
		var ph: Dictionary = Data.PHASES[n - 1]
		var god: String = ph["god"]
		info_title.text = "Fase %d · %s" % [n, ph["name"]]
		if state.phase_done(n):
			info_god.text = "%s está livre. Presente: %s" % [Data.NAMES[god], Data.GODS[god]["gift"]]
			info_god.text += "\nRecorde: %d pontos" % state.best_score(n)
			info_hint.text = "E · jogar de novo   ·   " + walk_hint
		else:
			info_god.text = "%s, %s, está preso aqui." % [Data.NAMES[god], Data.GODS[god]["title"]]
			info_hint.text = "E · entrar na fase   ·   " + walk_hint
	hero_name.text = Data.HEROES[state.hero]["name"]


func _arrival_news() -> void:
	if state.rescued.size() >= 4:
		_banner("CAPÍTULO %d COMPLETO" % Data.CURRENT_CHAPTER)
		_toast("Os dois panteões estão unidos. Jogue de novo qualquer fase ou troque de herói.")
	elif state.map_node == 0 and not state.tutorial_done:
		_toast("Comece pelo treino: aperte E. Ou ande por onde quiser.")
	elif state.map_node == 0 and state.rescued.is_empty():
		_toast("Treino concluído! Siga as pedras douradas até o ponto 1.")
	elif state.map_node > 0 and state.map_node < Data.PHASES.size() and state.phase_done(state.map_node):
		var nxt: int = state.map_node + 1
		_banner("NOVA FASE LIBERADA")
		world.wither(nxt)
		var hero_msg := ""
		var god: String = Data.PHASES[state.map_node - 1]["god"]
		if Data.HEROES.has(god):
			hero_msg = " · %s agora é jogável (Tab)" % Data.NAMES[god]
		_toast("Fase %d: %s%s" % [nxt, Data.PHASES[nxt - 1]["name"], hero_msg])


func _banner(text: String) -> void:
	banner.text = text
	var tw := create_tween()
	tw.tween_property(banner, "modulate:a", 1.0, 0.4)
	tw.tween_interval(2.4)
	tw.tween_property(banner, "modulate:a", 0.0, 0.6)


func _toast(text: String) -> void:
	toast_label.text = text
	if toast_tw:
		toast_tw.kill()
	toast_label.modulate.a = 1.0
	toast_tw = create_tween()
	toast_tw.tween_interval(3.0)
	toast_tw.tween_property(toast_label, "modulate:a", 0.0, 0.6)


# ---------------------------------------------------------------- Andar

## Próxima fase liberada e ainda não vencida (-1 se não houver).
func next_phase() -> int:
	for p in range(0, Data.PHASES.size() + 1):
		if state.phase_unlocked(p) and not state.phase_done(p) and (p > 0 or state.rescued.is_empty()):
			return p
	return -1


## Chamado pelo mundo quando o herói chega perto (ou sai de perto) de um lugar.
func near_changed(spot) -> void:
	if spot != null:
		Som.play("ui_move", -6.0)
		if spot["id"] < 5:
			state.map_node = spot["id"]
	_refresh()


func _use_spot() -> void:
	var n: int = world.near["id"]
	if n == 5:
		Som.play("ui_confirm")
		_open_shop()
	elif state.phase_unlocked(n):
		Som.play("ui_confirm")
		_enter_phase(n)


func _enter_phase(n: int) -> void:
	state.phase = n
	state.map_node = n
	state.run_count = 0
	set_process(false)
	Ui.fade_to(self, "res://main.tscn")


func _process(delta: float) -> void:
	t += delta
	hero_pic.texture = Art.tex("%s_%02d" % [Data.PORTRAITS[state.hero], int(t * 5.0) % 4 + 1])
	var menu := select_open or build_open or shop_open
	world.step(delta, Vector2.ZERO if menu or auto else Input.get_vector("move_left", "move_right", "move_up", "move_down"))

	if select_open:
		_process_select()
		return
	if build_open:
		_process_build()
		return
	if shop_open:
		_process_shop()
		return
	if auto:
		_auto(delta)
		return
	if world.near != null and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("confirm")):
		_use_spot()
	elif Input.is_action_just_pressed("heroes"):
		Som.play("ui_confirm")
		_open_select()
	elif Input.is_action_just_pressed("build"):
		Som.play("ui_confirm")
		_open_build()
	elif Input.is_action_just_pressed("shop"):
		Som.play("ui_confirm")
		_open_shop()
	elif Input.is_action_just_pressed("cancel"):
		Som.play("ui_back")
		set_process(false)
		Ui.fade_to(self, "res://title.tscn")


## Piloto automático (testes): anda até a próxima fase ainda presa e entra.
func _auto(delta: float) -> void:
	auto_t += delta
	if auto_t < 1.5 or not world.route.is_empty():
		return
	if "--tour" in OS.get_cmdline_user_args():       # teste: visita todos os lugares com tudo liberado
		if world.near != null and int(world.near["id"]) == tour:
			print("MAPA visitou %d em %.1fs" % [tour, auto_t])
			tour += 1
		if tour < world.spots.size():
			world.walk_to(tour)
		return
	var p := next_phase()
	if p < 0:
		return
	if world.near != null and int(world.near["id"]) == p:
		print("MAPA chegou na fase %d em %.1fs" % [p, auto_t])
		_enter_phase(p)
	else:
		world.walk_to(p)


# ---------------------------------------------------------------- Seleção de heróis

func _build_select() -> void:
	select_root = Control.new()
	select_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	select_root.visible = false
	add_child(select_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.07, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	select_root.add_child(dim)
	var title := Ui.label(40, Ui.GOLD, 10)
	title.text = "ESCOLHA SEU HERÓI"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.place(title, 0.5, 0.0, -400, 40, 400, 96)
	select_root.add_child(title)
	var hint := Ui.label(17, Color(1, 0.95, 0.85, 0.8), 4)
	hint.text = "←/→ escolher   ·   Enter confirmar   ·   Esc voltar"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.place(hint, 0.5, 1.0, -400, -56, 400, -28)
	select_root.add_child(hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	Ui.place(row, 0.5, 0.5, -628, -250, 628, 250)
	select_root.add_child(row)
	for id in Data.HERO_ORDER:
		var h: Dictionary = Data.HEROES[id]
		var card := Ui.panel(Color(Ui.NIGHT, 0.97), Ui.BRONZE, 3)
		card.custom_minimum_size = Vector2(240, 480)
		card.pivot_offset = Vector2(120, 240)
		row.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		card.add_child(v)
		var pic := Ui.pixel_rect(null)
		pic.custom_minimum_size = Vector2(196, 170)
		v.add_child(pic)
		var nm := Ui.label(26, Color(h["color"]), 8)
		nm.text = h["name"]
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(nm)
		var st := Ui.label(14, Ui.CREAM, 3)
		st.text = "Vida %d · Força %d%%\nVelocidade %d%%" % [int(h["max_hp"]), int(float(h["damage"]) * 100.0), int(float(h["speed"]) / 7.5 * 100.0)]
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(st)
		var sp := Ui.label(16, Ui.GOLD, 5)
		sp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sp.custom_minimum_size = Vector2(196, 0)
		sp.text = "Especial: " + String(h["special"])
		sp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(sp)
		var sd := Ui.label(14, Ui.CREAM, 3)
		sd.text = String(h["special_desc"]) + "\nPassivo · %s: %s" % [h.get("passive", ""), h.get("passive_desc", "")]
		sd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sd.custom_minimum_size = Vector2(196, 0)
		v.add_child(sd)
		var lock := Ui.label(14, Color("#c9b6ff"), 4)
		lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lock.custom_minimum_size = Vector2(196, 0)
		v.add_child(lock)
		cards.append({"id": id, "card": card, "pic": pic, "lock": lock})


func _open_select() -> void:
	select_open = true
	select_root.visible = true
	select_idx = Data.HERO_ORDER.find(state.hero)
	_update_cards()


func _update_cards() -> void:
	for i in cards.size():
		var c: Dictionary = cards[i]
		var unlocked: bool = c["id"] in state.unlocked_heroes
		var card: PanelContainer = c["card"]
		var sb: StyleBoxFlat = card.get_theme_stylebox("panel").duplicate()
		sb.border_color = Ui.GOLD if i == select_idx else Ui.BRONZE
		sb.set_border_width_all(5 if i == select_idx else 3)
		card.add_theme_stylebox_override("panel", sb)
		card.scale = Vector2.ONE * (1.04 if i == select_idx else 0.96)
		var pic: TextureRect = c["pic"]
		pic.modulate = Color(1, 1, 1) if unlocked else Color(0.05, 0.05, 0.12)
		var lock: Label = c["lock"]
		if not unlocked:
			lock.text = "BLOQUEADO · " + String(Data.HEROES[c["id"]]["unlock"])
		elif c["id"] == state.hero:
			lock.text = "Em jogo"
		else:
			lock.text = ""


func _process_select() -> void:
	for c in cards:
		var pic: TextureRect = c["pic"]
		pic.texture = Art.tex("%s_%02d" % [Data.PORTRAITS[c["id"]], int(t * 5.0) % 4 + 1])
	if Input.is_action_just_pressed("move_right"):
		Som.play("ui_move")
		select_idx = (select_idx + 1) % cards.size()
		_update_cards()
	elif Input.is_action_just_pressed("move_left"):
		Som.play("ui_move")
		select_idx = (select_idx + cards.size() - 1) % cards.size()
		_update_cards()
	elif Input.is_action_just_pressed("confirm"):
		Som.play("ui_confirm")
		var id: String = cards[select_idx]["id"]
		if id in state.unlocked_heroes:
			state.hero = id
			state.save_game()
			select_open = false
			select_root.visible = false
			_refresh()
			_toast("%s vai para o labirinto!" % Data.HEROES[id]["name"])
		else:
			_toast(String(Data.HEROES[id]["unlock"]))
	elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("heroes"):
		Som.play("ui_back")
		select_open = false
		select_root.visible = false



# ---------------------------------------------------------------- Build (relíquias)

func _build_build() -> void:
	build_root = Control.new()
	build_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	build_root.visible = false
	add_child(build_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.07, 0.86)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	build_root.add_child(dim)
	build_title = Ui.label(40, Ui.GOLD, 10)
	build_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.place(build_title, 0.5, 0.0, -500, 34, 500, 90)
	build_root.add_child(build_title)
	var sub := Ui.label(17, Ui.CREAM, 4)
	sub.text = "Relíquias encontradas nas fases liberam novos ataques. Leve até %d." % Data.MAX_BUILD
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.place(sub, 0.5, 0.0, -500, 92, 500, 118)
	build_root.add_child(sub)
	var hint := Ui.label(17, Color(1, 0.95, 0.85, 0.8), 4)
	hint.text = "Setas escolher   ·   Enter equipar / tirar   ·   Esc ou B voltar"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.place(hint, 0.5, 1.0, -400, -56, 400, -28)
	build_root.add_child(hint)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	Ui.place(grid, 0.5, 0.5, -592, -222, 592, 262)
	build_root.add_child(grid)
	for rid in Data.RELIC_ORDER:
		var info: Dictionary = Data.RELICS[rid]
		var card := Ui.panel(Color(Ui.NIGHT, 0.97), Ui.BRONZE, 3)
		card.custom_minimum_size = Vector2(284, 226)
		card.pivot_offset = Vector2(142, 113)
		grid.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		var icon := Ui.pixel_rect(Art.tex("relic_" + rid))
		icon.custom_minimum_size = Vector2(250, 84)
		v.add_child(icon)
		var nm := Ui.label(20, Color(info["color"]), 6)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(nm)
		var ds := Ui.label(14, Ui.CREAM, 3)
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.custom_minimum_size = Vector2(250, 0)
		ds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(ds)
		var st := Ui.label(15, Ui.GOLD, 4)
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(st)
		relic_cards.append({"id": rid, "card": card, "icon": icon, "name": nm, "desc": ds, "state": st})


func _relic_phase(rid: String) -> int:
	for p in Data.PHASE_RELICS:
		if rid in Data.PHASE_RELICS[p]:
			return p
	return 1


func _open_build() -> void:
	build_open = true
	build_root.visible = true
	_update_build()


func _update_build() -> void:
	build_title.text = "BUILD  ·  %d/%d RELÍQUIAS EQUIPADAS" % [state.build.size(), Data.MAX_BUILD]
	for i in relic_cards.size():
		var c: Dictionary = relic_cards[i]
		var rid: String = c["id"]
		var found: bool = rid in state.relics
		var on: bool = rid in state.build
		var card: PanelContainer = c["card"]
		var sb: StyleBoxFlat = card.get_theme_stylebox("panel").duplicate()
		sb.border_color = Ui.GOLD if i == build_idx else (Ui.TURQUOISE if on else Ui.BRONZE)
		sb.set_border_width_all(5 if i == build_idx or on else 3)
		card.add_theme_stylebox_override("panel", sb)
		card.scale = Vector2.ONE * (1.04 if i == build_idx else 0.97)
		(c["icon"] as TextureRect).modulate = Color(1, 1, 1) if found else Color(0.05, 0.05, 0.12)
		(c["name"] as Label).text = Data.RELICS[rid]["name"] if found else "???"
		(c["desc"] as Label).text = Data.RELICS[rid]["desc"] if found else ""
		var p := _relic_phase(rid)
		(c["state"] as Label).text = ("EQUIPADA" if on else "Enter · equipar") if found else \
			("Encontre no treino" if p == 0 else "Encontre na Fase %d" % p)


func _process_build() -> void:
	var n := relic_cards.size()
	if Input.is_action_just_pressed("move_right"):
		Som.play("ui_move")
		build_idx = (build_idx + 1) % n
		_update_build()
	elif Input.is_action_just_pressed("move_left"):
		Som.play("ui_move")
		build_idx = (build_idx + n - 1) % n
		_update_build()
	elif Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("move_up"):
		Som.play("ui_move")
		build_idx = (build_idx + 4) % n
		_update_build()
	elif Input.is_action_just_pressed("confirm"):
		Som.play("ui_confirm")
		var rid: String = relic_cards[build_idx]["id"]
		match state.toggle_relic(rid):
			"locked":
				_toast("Relíquia ainda não encontrada.")
			"full":
				_toast("Build cheia: tire uma relíquia antes (Enter numa equipada).")
			"on":
				_toast("%s equipada!" % Data.RELICS[rid]["name"])
			"off":
				_toast("%s guardada." % Data.RELICS[rid]["name"])
		_update_build()
	elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("build"):
		Som.play("ui_back")
		build_open = false
		build_root.visible = false



# ---------------------------------------------------------------- Loja do Oráculo (L)

const SHOP_LINES := [
	"A energia que você arranca das sombras não se perde. Troque-a aqui.",
	"Cada vilão derrotado deixa um pouco de luz. Eu guardo o que ela compra.",
	"Escolha com calma, viajante. O labirinto não perdoa pressa.",
]


func _build_shop() -> void:
	shop_root = Control.new()
	shop_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	shop_root.visible = false
	add_child(shop_root)
	if ResourceLoader.exists("res://assets/shop_bg.png"):
		var bg := Ui.pixel_rect(Art.tex("shop_bg"))
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		shop_root.add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.07, 0.25 if ResourceLoader.exists("res://assets/shop_bg.png") else 0.9)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	shop_root.add_child(dim)
	shop_root.add_child(Ui.vignette(0.6))
	var title := Ui.label(40, Ui.GOLD, 10)
	title.text = "LOJA DO ORÁCULO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.place(title, 0.5, 0.0, -500, 22, 500, 76)
	shop_root.add_child(title)
	shop_talk = Ui.label(17, Ui.CREAM, 5)
	shop_talk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.place(shop_talk, 0.5, 0.0, -560, 236, 560, 262)
	shop_root.add_child(shop_talk)
	# energia na bolsa
	var eb := Ui.panel(Color(Ui.NIGHT, 0.92), Ui.TURQUOISE, 3)
	Ui.place(eb, 1.0, 0.0, -250, 22, -24, 74)
	shop_root.add_child(eb)
	var eh := HBoxContainer.new()
	eh.alignment = BoxContainer.ALIGNMENT_CENTER
	eh.add_theme_constant_override("separation", 8)
	eb.add_child(eh)
	var ei := Ui.pixel_rect(Art.tex("icon_energy") if ResourceLoader.exists("res://assets/icon_energy.png") else Art.tex("icon_bolt"))
	ei.custom_minimum_size = Vector2(36, 36)
	eh.add_child(ei)
	shop_energy = Ui.label(26, Color("#9ff8f2"), 6)
	eh.add_child(shop_energy)
	var hint := Ui.label(17, Color(1, 0.95, 0.85, 0.85), 5)
	hint.text = "Setas escolher   ·   Enter comprar   ·   Esc ou L voltar"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.place(hint, 0.5, 1.0, -400, -34, 400, -8)
	shop_root.add_child(hint)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	Ui.place(grid, 0.5, 1.0, -592, -446, 592, -40)
	shop_root.add_child(grid)
	for id in Data.SHOP_ORDER:
		var info: Dictionary = Data.SHOP[id]
		var card := Ui.panel(Color(Ui.NIGHT, 0.94), Ui.BRONZE, 3)
		card.custom_minimum_size = Vector2(284, 190)
		card.pivot_offset = Vector2(142, 95)
		grid.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 1)
		card.add_child(v)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 8)
		v.add_child(top)
		var icon := Ui.pixel_rect(Art.tex("shop_" + id) if ResourceLoader.exists("res://assets/shop_%s.png" % id) else Art.tex("icon_bolt"))
		icon.custom_minimum_size = Vector2(64, 64)
		top.add_child(icon)
		var nm := Ui.label(19, Color(info["color"]), 6)
		nm.text = info["name"]
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.custom_minimum_size = Vector2(180, 0)
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm.size_flags_vertical = Control.SIZE_EXPAND_FILL
		top.add_child(nm)
		var ds := Ui.label(14, Ui.CREAM, 3)
		ds.text = info["desc"]
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.custom_minimum_size = Vector2(250, 40)
		ds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(ds)
		var bot := HBoxContainer.new()
		v.add_child(bot)
		var lv := Ui.label(15, Ui.TURQUOISE, 4)
		lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bot.add_child(lv)
		var pr := Ui.label(18, Ui.GOLD, 5)
		pr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		bot.add_child(pr)
		shop_cards.append({"id": id, "card": card, "icon": icon, "level": lv, "price": pr})


func _open_shop() -> void:
	shop_open = true
	shop_root.visible = true
	shop_talk.text = "Oráculo: “%s”" % SHOP_LINES[randi() % SHOP_LINES.size()]
	_update_shop()


func _update_shop() -> void:
	shop_energy.text = str(state.energia)
	for i in shop_cards.size():
		var c: Dictionary = shop_cards[i]
		var id: String = c["id"]
		var price: int = state.shop_price(id)
		var card: PanelContainer = c["card"]
		var sb: StyleBoxFlat = card.get_theme_stylebox("panel").duplicate()
		sb.border_color = Ui.GOLD if i == shop_idx else Ui.BRONZE
		sb.set_border_width_all(5 if i == shop_idx else 3)
		card.add_theme_stylebox_override("panel", sb)
		card.scale = Vector2.ONE * (1.04 if i == shop_idx else 0.97)
		var costs: Array = Data.SHOP[id]["cost"]
		var lvl := ""
		match id:
			"bau":
				lvl = "Relíquias: %d/%d" % [state.relics.size(), Data.RELIC_ORDER.size()]
			_:
				var l: int = state.shop_level(id)
				lvl = "◆".repeat(l) + "◇".repeat(costs.size() - l) if costs.size() > 1 else ("COMPRADO" if l > 0 else "")
		(c["level"] as Label).text = lvl
		var pl: Label = c["price"]
		if price < 0:
			pl.text = "ESGOTADO"
			pl.modulate = Color(0.6, 0.6, 0.7)
		else:
			pl.text = "⚡ %d" % price
			pl.modulate = Color.WHITE if state.energia >= price else Color(1.0, 0.45, 0.45)
		(c["icon"] as TextureRect).modulate = Color(1, 1, 1) if price >= 0 else Color(0.4, 0.4, 0.5)


func _process_shop() -> void:
	var n := shop_cards.size()
	if Input.is_action_just_pressed("move_right"):
		Som.play("ui_move")
		shop_idx = (shop_idx + 1) % n
		_update_shop()
	elif Input.is_action_just_pressed("move_left"):
		Som.play("ui_move")
		shop_idx = (shop_idx + n - 1) % n
		_update_shop()
	elif Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("move_up"):
		Som.play("ui_move")
		shop_idx = (shop_idx + 4) % n
		_update_shop()
	elif Input.is_action_just_pressed("confirm"):
		var id: String = shop_cards[shop_idx]["id"]
		var res: String = state.buy(id)
		if res == "soldout":
			Som.play("ui_back")
			_toast("Esgotado.")
		elif res == "poor":
			Som.play("ui_back")
			_toast("Energia insuficiente: derrote vilões e feche portais para juntar mais.")
		else:
			Som.play("special_ready", -2.0)
			var card: PanelContainer = shop_cards[shop_idx]["card"]
			card.scale = Vector2.ONE * 1.12
			create_tween().tween_property(card, "scale", Vector2.ONE * 1.04, 0.2)
			if res.begins_with("relic:"):
				var rid := res.substr(6)
				_toast("O Baú revelou: %s! (B para equipar)" % Data.RELICS[rid]["name"])
			else:
				_toast("%s adquirido!" % Data.SHOP[id]["name"])
			_refresh()
		_update_shop()
	elif Input.is_action_just_pressed("cancel") or Input.is_action_just_pressed("shop"):
		Som.play("ui_back")
		shop_open = false
		shop_root.visible = false
