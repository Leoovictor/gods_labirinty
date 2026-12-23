extends Control
## JOGOS SALVOS: três placas (arte do ChatGPT, art_src/saves) com herói, lugar, deuses libertados, energia e tempo.
## mode "load": Enter continua (espaço vazio começa um jogo). mode "new": Enter começa ali; se há jogo, pede confirmação.
## X apaga (com confirmação) · Esc volta. A tela inicial escuta `chosen` e `closed`.

signal chosen(slot: int, is_new: bool)
signal closed

const Art = preload("res://scripts/art.gd")
const Data = preload("res://scripts/data.gd")
const Ui = preload("res://scripts/ui.gd")
const CARD := Vector2(716, 176)

var state
var mode := "load"
var idx := 0
var cards: Array = []            # [{"root", "slot", "data"}]
var ask := ""                    # confirmação aberta: "erase" ou "over"
var ask_box: PanelContainer
var ask_label: Label
var ask_yes := false
var hint: Label
var head: Label
var t := 0.0


func open(st, m: String) -> void:
	state = st
	mode = m
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.08, 0.86)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	head = Ui.label(38, Ui.GOLD, 10)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.text = "Jogos salvos" if mode == "load" else "Novo jogo: escolha um espaço"
	Ui.place(head, 0.5, 0.0, -400, 24, 400, 78)
	add_child(head)
	hint = Ui.label(16, Color(1, 0.95, 0.85, 0.8), 4)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.place(hint, 0.5, 1.0, -500, -42, 500, -14)
	add_child(hint)
	idx = state.slot - 1
	if mode == "new":                 # já aponta para um espaço livre, se houver
		for n in range(1, state.SLOTS + 1):
			if state.read_slot(n).is_empty():
				idx = n - 1
				break
	_fill()
	ask_box = Ui.panel(Ui.INDIGO, Ui.GOLD, 4)
	Ui.place(ask_box, 0.5, 0.5, -290, -90, 290, 90)
	ask_box.visible = false
	ask_box.z_index = 10
	ask_label = Ui.label(22, Ui.CREAM, 5)
	ask_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ask_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ask_box.add_child(ask_label)
	add_child(ask_box)


static func clock(sec: float) -> String:
	var m := int(sec / 60.0)
	return "%d min" % m if m < 60 else "%dh%02d" % [m / 60, m % 60]


func _fill() -> void:
	for c in cards:
		c["root"].queue_free()
	cards = []
	for n in range(1, state.SLOTS + 1):
		var d: Dictionary = state.read_slot(n)
		var root := Ui.pixel_rect(Art.tex("save_card"))
		root.stretch_mode = TextureRect.STRETCH_SCALE
		root.position = Vector2(640.0 - CARD.x * 0.5, 92.0 + (n - 1) * (CARD.y + 8.0))
		root.size = CARD
		root.pivot_offset = CARD * 0.5
		add_child(root)
		cards.append({"root": root, "slot": n, "data": d})
		if d.is_empty():
			_text(root, 28, Color(Ui.CREAM, 0.7), "Espaço %d · vazio" % n, Vector2(200, 50))
			_text(root, 18, Color(Ui.TURQUOISE, 0.8), "Começar um jogo novo aqui", Vector2(200, 96))
			continue
		var hero: String = d.get("hero", "zeus")
		root.add_child(_face(hero))
		var saved: Array = d.get("rescued", [])
		var where := "Treino do Oráculo"
		if d.get("tutorial_done", false):
			where = "Capítulo completo"
			for i in Data.PHASES.size():
				if not Data.PHASES[i]["god"] in saved:
					where = "Fase %d · %s" % [i + 1, Data.PHASES[i]["name"]]
					break
		_text(root, 28, Ui.GOLD, "Espaço %d · %s" % [n, Data.HEROES[hero]["name"]], Vector2(200, 20))
		_text(root, 20, Ui.CREAM, where, Vector2(200, 60))
		var x := 200.0
		for ph in Data.PHASES:                # deuses libertados acesos; os que faltam, na sombra
			var f := _face(ph["god"], 44.0)
			f.position = Vector2(x, 100)
			f.modulate = Color.WHITE if ph["god"] in saved else Color(0.16, 0.17, 0.3, 0.9)
			root.add_child(f)
			x += 52.0
		var en := Ui.pixel_rect(Art.tex("icon_energy"))
		en.position = Vector2(430, 108)
		en.size = Vector2(28, 28)
		root.add_child(en)
		_text(root, 20, Ui.CREAM, str(int(d.get("energia", 0))), Vector2(464, 106))
		var info := clock(float(d.get("play_time", 0.0))) + " de jogo"
		if d.has("saved_at"):
			var tz: int = Time.get_time_zone_from_system()["bias"] * 60
			var dt := Time.get_datetime_dict_from_unix_time(int(d["saved_at"]) + tz)
			info += "\n%02d/%02d às %02d:%02d" % [dt["day"], dt["month"], dt["hour"], dt["minute"]]
		var r := _text(root, 16, Color(Ui.CREAM, 0.75), info, Vector2(530, 98))
		r.size = Vector2(160, 50)
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_refresh()


func _text(root: Control, size: int, color: Color, txt: String, at: Vector2) -> Label:
	var l := Ui.label(size, color, 5)
	l.text = txt
	l.position = at
	root.add_child(l)
	return l


## Rosto redondo do herói (retrato do ChatGPT), no encaixe da placa.
func _face(who: String, px := 104.0) -> TextureRect:
	var tex: Texture2D = Art.tex(String(Data.TALK.get(who, "zeus_portrait")) + "_talk_01")
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(tex.get_width() * 0.5 - 33.0, 12.0, 74, 74)
	var r := Ui.pixel_rect(at)
	r.size = Vector2(px, px)
	r.position = Vector2(89, 88) - r.size * 0.5
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type canvas_item;\nvarying vec4 md;\nvoid vertex(){ md = COLOR; }\nvoid fragment(){ vec4 c = texture(TEXTURE, UV); vec2 u = (UV - REGION_RECT.xy) / REGION_RECT.zw; c.a *= step(distance(u, vec2(0.5)), 0.5); COLOR = c * md; }"
	r.material = m
	return r


func _refresh() -> void:
	for i in cards.size():
		cards[i]["root"].modulate = Color.WHITE if i == idx else Color(0.55, 0.55, 0.66)
		cards[i]["root"].scale = Vector2.ONE * (1.0 if i == idx else 0.96)
	var empty: bool = cards[idx]["data"].is_empty()
	var go := "começar aqui" if empty or mode == "new" else "continuar"
	hint.text = "↑/↓ escolher · Enter %s%s · Esc voltar" % [go, "" if empty else " · X apagar"]


func _ask(kind: String) -> void:
	ask = kind
	ask_yes = false
	ask_box.visible = true
	_ask_text()


func _ask_text() -> void:
	var q := "Apagar o jogo do espaço %d?" if ask == "erase" else "Já existe um jogo no espaço %d.\nComeçar de novo apaga esse jogo."
	ask_label.text = (q % (idx + 1)) + "\n\n%s        %s" % ["› Não ‹" if not ask_yes else "Não", "› Sim, apagar ‹" if ask_yes else "Sim, apagar"]


func _process(delta: float) -> void:
	t += delta
	if ask != "":
		if Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("move_right"):
			ask_yes = not ask_yes
			Som.play("ui_move")
			_ask_text()
		elif Input.is_action_just_pressed("cancel"):
			_close_ask()
		elif Input.is_action_just_pressed("confirm"):
			if not ask_yes:
				_close_ask()
				return
			Som.play("ui_confirm")
			var kind := ask
			ask = ""
			ask_box.visible = false
			if kind == "erase":
				state.delete_slot(idx + 1)
				_fill()
			else:
				_done(true)
		return
	if Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("move_up"):
		idx = posmod(idx + (1 if Input.is_action_just_pressed("move_down") else -1), cards.size())
		Som.play("ui_move")
		_refresh()
	elif Input.is_action_just_pressed("cancel"):
		Som.play("ui_back")
		set_process(false)
		closed.emit()
	elif Input.is_action_just_pressed("bolt") and not cards[idx]["data"].is_empty():      # X / Y do controle
		Som.play("ui_move")
		_ask("erase")
	elif Input.is_action_just_pressed("confirm"):
		var empty: bool = cards[idx]["data"].is_empty()
		if mode == "new" and not empty:
			Som.play("ui_move")
			_ask("over")
		else:
			Som.play("ui_confirm")
			_done(empty or mode == "new")


func _close_ask() -> void:
	Som.play("ui_back")
	ask = ""
	ask_box.visible = false


func _done(is_new: bool) -> void:
	set_process(false)
	chosen.emit(idx + 1, is_new)
