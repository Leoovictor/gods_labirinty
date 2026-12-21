extends Control
## TELA DE DIÁLOGO (visual novel): cena de fundo, retratos grandes de quem fala e de quem ouve,
## caixa de texto com letras aparecendo. Enter avança, Tab pula tudo. No fim vai para RunState.pending_dialogue.next.
## Cada fala é {"who", "text", "bg"} ou [who, text].

const Art = preload("res://scripts/art.gd")
const Data = preload("res://scripts/data.gd")
const Ui = preload("res://scripts/ui.gd")

var state
var lines: Array = []
var next_scene := "res://map.tscn"
var idx := -1
var t := 0.0
var auto := false
var auto_t := 0.0

var bg: TextureRect
var left_pic: TextureRect
var right_pic: TextureRect
var left_who := ""
var right_who := ""
var name_label: Label
var text_label: Label
var arrow: Label
var box: PanelContainer
var speaker := ""
var face := ""


func _ready() -> void:
	state = get_node("/root/RunState")
	auto = "--autoplay" in OS.get_cmdline_user_args()
	var d: Dictionary = state.pending_dialogue
	lines = d.get("lines", [])
	next_scene = d.get("next", "res://map.tscn")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	_advance()


func _build() -> void:
	var back := ColorRect.new()
	back.color = Color("#070914")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	bg = Ui.pixel_rect(null)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.75, 0.75, 0.9)
	add_child(bg)
	add_child(Ui.vignette(0.85))

	left_pic = Ui.pixel_rect(null)
	Ui.place(left_pic, 0.0, 1.0, 40, -580, 430, -196)
	left_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(left_pic)
	right_pic = Ui.pixel_rect(null)
	Ui.place(right_pic, 1.0, 1.0, -430, -580, -40, -196)
	right_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	right_pic.flip_h = true
	add_child(right_pic)

	box = Ui.panel(Color(Ui.NIGHT, 0.94), Ui.BRONZE)
	Ui.place(box, 0.5, 1.0, -560, -200, 560, -30)
	add_child(box)
	var vb := VBoxContainer.new()
	box.add_child(vb)
	name_label = Ui.label(26, Ui.GOLD, 8)
	vb.add_child(name_label)
	text_label = Ui.label(24, Ui.CREAM, 3)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(text_label)
	arrow = Ui.label(22, Ui.GOLD, 6)
	arrow.text = "▼"
	Ui.place(arrow, 0.5, 1.0, 520, -66, 550, -38)
	add_child(arrow)
	var help := Ui.label(15, Color(1, 0.95, 0.85, 0.7), 4)
	help.text = "Enter · avançar    Tab · pular diálogo"
	Ui.place(help, 1.0, 0.0, -360, 18, -20, 40)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(help)


func _line(i: int) -> Dictionary:
	var l = lines[i]
	if l is Array:
		var d := {"who": l[0], "text": l[1]}
		if l.size() > 2:
			d["face"] = l[2]
		return d
	return l


func _advance() -> void:
	idx += 1
	if idx >= lines.size():
		_finish()
		return
	var l := _line(idx)
	var who: String = l["who"]
	if l.has("bg"):
		var b: String = l["bg"]
		if b == "freed":       # "freed" = o mapa do capítulo em jogo
			b = "world_map" if Data.CURRENT_CHAPTER == 3 or not ResourceLoader.exists("res://assets/world_map_brasil.png") else "world_map_brasil"
		bg.texture = Art.tex(b)
	elif bg.texture == null:
		bg.texture = Art.tex("world_map")
	# Zeus fala da esquerda; deuses e outros heróis, da direita. O narrador não tem retrato.
	if who == "zeus":
		left_who = who
	elif Data.TALK.has(who):
		right_who = who
	name_label.text = Data.NAMES.get(who, who)
	name_label.add_theme_color_override("font_color", Ui.CREAM if who == "narrador" else Ui.GOLD)
	text_label.text = l["text"]
	text_label.visible_ratio = 0.0
	text_label.add_theme_color_override("font_color", Color("#d8d2ff") if who == "narrador" else Ui.CREAM)
	right_pic.flip_h = right_who != "narrador"   # o retrato do Oráculo já olha para a esquerda
	speaker = who
	face = l.get("face", "")
	_set_pic(left_pic, left_who, who)
	_set_pic(right_pic, right_who, who)
	t = 0.0
	auto_t = 0.0


func _set_pic(pic: TextureRect, who: String, speaker: String) -> void:
	pic.visible = who != ""
	if who == "":
		return
	pic.set_meta("who", who)
	var on := who == speaker
	pic.modulate = Color(1, 1, 1) if on else Color(0.42, 0.42, 0.55)
	var tw := pic.create_tween()
	tw.tween_property(pic, "scale", Vector2.ONE * (1.0 if on else 0.92), 0.15)
	pic.pivot_offset = Vector2(195, 384)


func _process(delta: float) -> void:
	t += delta
	# Retratos falando (gerados no ChatGPT): boca mexe enquanto o texto aparece; pisca de vez em quando;
	# no fim da fala mostra a expressão da linha (feliz, grito) se houver.
	var typing := text_label.visible_ratio < 1.0
	for pic in [left_pic, right_pic]:
		if pic.visible and pic.has_meta("who"):
			var who: String = pic.get_meta("who")
			var base: String = Data.TALK[who]
			var frame := "talk_01"
			if who == speaker and typing:
				# boca mais lenta e sem trocar de expressão no meio da fala (fica mais natural)
				frame = ["talk_01", "talk_02", "talk_03", "talk_02", "talk_01", "talk_02"][int(t * 6.0) % 6]
			elif who == speaker and face != "":
				frame = face
			elif fmod(t + (0.0 if pic == left_pic else 1.3), 3.4) < 0.14:
				frame = "blink"
			pic.texture = Art.tex("%s_%s" % [base, frame])
	var total := maxf(1.0, float(text_label.text.length()))
	var before := text_label.visible_characters
	text_label.visible_ratio = minf(1.0, text_label.visible_ratio + delta * 45.0 / total)
	if text_label.visible_characters / 3 != before / 3 and text_label.visible_ratio < 1.0:
		Som.play("text", -14.0, 0.12)        # "voz" das letras aparecendo
	arrow.visible = text_label.visible_ratio >= 1.0 and fmod(t, 0.8) < 0.5
	if auto:
		auto_t += delta
		if auto_t > 1.2:
			_advance()
		return
	if Input.is_action_just_pressed("skip") and Input.is_key_pressed(KEY_TAB):
		_finish()
	elif Input.is_action_just_pressed("confirm") or Input.is_action_just_pressed("attack"):
		Som.play("text", -4.0, 0.0)
		if text_label.visible_ratio < 1.0:
			text_label.visible_ratio = 1.0
		else:
			_advance()


func _finish() -> void:
	set_process(false)
	state.pending_dialogue = {}
	Ui.fade_to(self, next_scene)
