extends Control
## HUD das armas: dois espaços (J e K), frasco de néctar (R), ficha da arma perto de uma redoma e a escolha do espaço.

const Art = preload("res://scripts/art.gd")
const Weapons = preload("res://scripts/weapons.gd")
const GOLD := Color("#f4b537")
const CREAM := Color("#fff1ce")
const SLOT := 78.0

var hud
var game
var slots: Array = []          # {"root", "frame", "icon", "shade"}
var flask_icon: TextureRect
var flask_label: Label
var card: PanelContainer
var card_icon: TextureRect
var card_name: Label
var card_stats: Label
var card_desc: Label
var card_hint: Label
var choice: Control
var choice_icons: Array = []
var choice_names: Array = []
var choice_title: Label
var shown := ""


func setup(h) -> void:
	hud = h
	game = h.game
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# canto inferior esquerdo: frasco, arma 1, arma 2 (fora da linha de ajuda)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	hud._place(row, 0.0, 1.0, 24, -134, 330, -40)
	add_child(row)
	var fb := _slot(row, "R", "slot_frame")
	flask_icon = fb["icon"]
	flask_label = hud._label(20, CREAM, 7)
	flask_label.position = Vector2(SLOT - 30, SLOT - 30)
	(fb["root"] as Control).add_child(flask_label)
	for i in 2:
		slots.append(_slot(row, ["J", "K"][i], "slot_frame_on"))
	_make_card()
	_make_choice()
	refresh()


func _slot(parent: Control, key: String, frame_art: String) -> Dictionary:
	var root := Control.new()
	root.custom_minimum_size = Vector2(SLOT, SLOT + 16)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(root)
	var frame := _pic(frame_art, Vector2(SLOT, SLOT))
	root.add_child(frame)
	var icon := _pic("icon_w_classica", Vector2(SLOT - 18, SLOT - 18))
	icon.position = Vector2(9, 9)
	root.add_child(icon)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.1, 0.72)
	shade.position = Vector2(12, 12)
	shade.size = Vector2(SLOT - 24, 0)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var k: Label = hud._label(16, GOLD, 6)
	k.text = key
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	k.position = Vector2(0, SLOT - 8)
	k.size = Vector2(SLOT, 22)
	root.add_child(k)
	return {"root": root, "frame": frame, "icon": icon, "shade": shade}


func _pic(art: String, size_px: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Art.tex(art)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.custom_minimum_size = size_px
	t.size = size_px
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _panel() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#101633", 0.95)
	sb.border_color = Color("#a46a36")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(12)
	return sb


func _make_card() -> void:
	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _panel())
	card.custom_minimum_size = Vector2(390, 0)
	card.visible = false
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	card.add_child(hb)
	card_icon = _pic("icon_w_chicote", Vector2(64, 64))
	hb.add_child(card_icon)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	hb.add_child(v)
	card_name = hud._label(20, GOLD, 5)
	v.add_child(card_name)
	card_stats = hud._label(14, Color("#9ff8f2"), 4)
	v.add_child(card_stats)
	card_desc = hud._label(14, CREAM, 3)
	card_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_desc.custom_minimum_size = Vector2(280, 0)
	v.add_child(card_desc)
	card_hint = hud._label(15, Color("#ffe9a8"), 5)
	card_hint.text = "E · pegar"
	v.add_child(card_hint)


func _make_choice() -> void:
	choice = Control.new()
	choice.set_anchors_preset(Control.PRESET_FULL_RECT)
	choice.visible = false
	choice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(choice)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.07, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	choice.add_child(dim)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	hud._place(box, 0.5, 0.5, -330, -170, 330, 170)
	choice.add_child(box)
	choice_title = hud._label(28, GOLD, 8)
	choice_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(choice_title)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 60)
	box.add_child(row)
	for i in 2:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		row.add_child(v)
		var fr := Control.new()
		fr.custom_minimum_size = Vector2(200, 124)
		v.add_child(fr)
		var f := _pic("slot_frame_on", Vector2(120, 120))
		f.position = Vector2(40, 0)
		fr.add_child(f)
		var ic := _pic("icon_w_classica", Vector2(76, 76))
		ic.position = Vector2(62, 22)
		fr.add_child(ic)
		choice_icons.append(ic)
		var n: Label = hud._label(17, CREAM, 5)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(n)
		choice_names.append(n)
	var hint: Label = hud._label(15, Color(1, 0.95, 0.85, 0.8), 4)
	hint.text = "A arma que sair fica na redoma   ·   Esc cancela"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)


func refresh() -> void:
	for i in 2:
		(slots[i]["icon"] as TextureRect).texture = Art.tex("icon_w_" + String(game.state.weapons[i]))


func show_card(id: String) -> void:
	if id == shown and card.visible == (id != ""):
		return
	shown = id
	card.visible = id != ""
	if id == "":
		return
	var w: Dictionary = Weapons.DATA[id]
	card_icon.texture = Art.tex("icon_w_" + id)
	card_name.text = w["name"]
	card_stats.text = "%d de dano por segundo  ·  alcance %s" % [Weapons.dps(id), Weapons.reach_word(id)]
	card_desc.text = w["desc"]
	card.reset_size()


func show_choice(id: String) -> void:
	choice.visible = id != ""
	hud.banner_box.visible = not choice.visible      # o título da fase não passa por cima da escolha
	card.modulate.a = 0.0 if choice.visible else 1.0
	if id == "":
		return
	choice_title.text = "%s: trocar por qual?" % Weapons.DATA[id]["name"]
	for i in 2:
		var old: String = game.state.weapons[i]
		(choice_icons[i] as TextureRect).texture = Art.tex("icon_w_" + old)
		(choice_names[i] as Label).text = "%s · %s" % [["J", "K"][i], Weapons.DATA[old]["name"]]


func _process(_delta: float) -> void:
	var pl = game.player
	if pl == null:
		return
	var st = game.state
	var most: int = st.flask_max()
	flask_icon.texture = Art.tex("flask_%d" % (0 if st.flask <= 0 else (3 if st.flask >= most else clampi(int(ceil(3.0 * st.flask / most)), 1, 2))))
	flask_label.text = "%d" % st.flask
	flask_icon.modulate = Color(1, 1, 1) if pl.drink_t <= 0.0 else Color(1.5, 1.4, 1.0)
	for i in 2:
		var w: Dictionary = Weapons.DATA[st.weapons[i]]
		var cd: float = float(w.get("cd", 0.0)) * (0.5 if st.weapons[i] == "raio" and st.bolt_unlocked else 1.0)
		var k := clampf(float(pl.cool[i]) / cd, 0.0, 1.0) if cd > 0.0 else 0.0
		if w["kind"] == "axe" and game.shots.axe_flying():
			k = 1.0
		var sh: ColorRect = slots[i]["shade"]
		sh.size.y = (SLOT - 24) * k
	if card.visible and game.parts.near_jar != null:
		var at: Vector2 = game.camera.unproject_position(game.parts.near_jar["pos"] + Vector3(0, 3.0, 0))
		card.position = Vector2(clampf(at.x - card.size.x * 0.5, 16, size.x - card.size.x - 16), clampf(at.y - card.size.y, 96, size.y - 330))
