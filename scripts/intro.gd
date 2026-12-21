extends Control
## ABERTURA: o templo do Oráculo visto do alto, os fogos dos deuses do capítulo acendendo (assets/intro.ogv,
## feito por art_src/intro_anim/render.sh). Qualquer tecla ou botão pula. Depois vem a tela inicial.

var player: VideoStreamPlayer
var leaving := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = Color.BLACK
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# testes e atalhos de linha de comando (--level, --map, --autoplay...) vão direto para a tela inicial
	if not OS.get_cmdline_user_args().is_empty() or not ResourceLoader.exists("res://assets/intro.ogv"):
		get_tree().change_scene_to_file.call_deferred("res://title.tscn")
		return
	player = VideoStreamPlayer.new()
	player.stream = load("res://assets/intro.ogv")
	player.expand = true
	player.bus = "Music"
	add_child(player)
	player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)   # depois de entrar na árvore: ocupa a tela toda
	player.finished.connect(_done)
	player.play()
	var hint := Label.new()
	hint.text = "qualquer tecla para pular"
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
	add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.position -= Vector2(24, 16)


func _input(event: InputEvent) -> void:
	if leaving or player == null:
		return
	var pressed := (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton) and event.is_pressed()
	if pressed:
		get_viewport().set_input_as_handled()
		_done()


func _done() -> void:
	if leaving:
		return
	leaving = true
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color.BLACK, 0.5)
	tw.tween_callback(func(): get_tree().change_scene_to_file("res://title.tscn"))
