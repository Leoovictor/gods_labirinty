extends Control
## FIM DE JOGO: o herói perdeu as três vidas. Arte gerada com o ChatGPT (art_src/gameover):
## gameover_zeus (Zeus caído no labirinto) e gameover_shadow (o poço do Oráculo escurecendo) para os outros heróis.
## Enter → o Oráculo comenta (diálogo) → mapa. Esc → tela inicial.

const Art = preload("res://scripts/art.gd")
const Data = preload("res://scripts/data.gd")
const Ui = preload("res://scripts/ui.gd")

var state
var t := 0.0
var bg: TextureRect
var art_name := "gameover_shadow"
var prompt: Label
var ready_t := 2.2
var leaving := false


func _ready() -> void:
	state = get_node("/root/RunState")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Som.music("")
	Som.play("game_over", 0.0, 0.0)
	state.lives = state.max_lives()
	state.run_count = 0
	state.save_game()
	var info: Dictionary = state.last_defeat
	var hero: String = info.get("hero", state.hero)
	art_name = "gameover_zeus" if hero == "zeus" else "gameover_shadow"
	if not ResourceLoader.exists("res://assets/%s.png" % art_name):
		art_name = "scene_shadow"

	var back := ColorRect.new()
	back.color = Color("#05060d")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	bg = Ui.pixel_rect(Art.tex(art_name))
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = Vector2(1280, 720)
	bg.pivot_offset = Vector2(640, 420)
	bg.modulate = Color(0.55, 0.5, 0.75)
	add_child(bg)
	var em := Ui.embers(Color("#9b6bff"), 60)
	add_child(em)
	add_child(Ui.vignette(0.95))

	var title := Ui.label(84, Color("#e8d9ff"), 18)
	title.text = "FIM DE JOGO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.place(title, 0.5, 0.0, -600, 70, 600, 170)
	title.modulate.a = 0.0
	add_child(title)
	var sub := Ui.label(28, Color("#c9b6ff"), 8)
	var hname: String = Data.HEROES.get(hero, Data.HEROES["zeus"])["name"]
	sub.text = "%s caiu. A sombra fecha o labirinto..." % hname
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.place(sub, 0.5, 0.0, -600, 168, 600, 210)
	sub.modulate.a = 0.0
	add_child(sub)
	var stats := Ui.label(19, Ui.CREAM, 5)
	var ph: int = info.get("phase", state.phase)
	var pname: String = Data.TUTORIAL_PHASE["name"] if ph == 0 else Data.PHASES[ph - 1]["name"]
	var secs: int = info.get("time", 0)
	stats.text = "Fase %d · %s     ·     Pontos %d     ·     Tempo %d:%02d     ·     Recorde %d" % [
		ph, pname, info.get("score", 0), secs / 60, secs % 60, state.best_score(ph)]
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.place(stats, 0.5, 0.0, -620, 214, 620, 242)
	stats.modulate.a = 0.0
	add_child(stats)
	prompt = Ui.label(20, Color(1, 0.95, 0.85), 5)
	prompt.text = "Enter · ouvir o Oráculo e voltar ao mapa      ·      Esc · tela inicial"
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.place(prompt, 0.5, 1.0, -500, -60, 500, -30)
	prompt.modulate.a = 0.0
	add_child(prompt)

	# entrada: clarão branco → cor fria, título e números aparecem em sequência
	var flash := ColorRect.new()
	flash.color = Color(1, 1, 1, 1)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	var tw := create_tween()
	tw.tween_property(flash, "color:a", 0.0, 0.9)
	tw.parallel().tween_property(bg, "modulate", Color(0.85, 0.8, 1.0), 2.5)
	tw.tween_property(title, "modulate:a", 1.0, 0.6)
	tw.tween_property(sub, "modulate:a", 1.0, 0.5)
	tw.tween_property(stats, "modulate:a", 1.0, 0.5)


func _process(delta: float) -> void:
	t += delta
	ready_t -= delta
	bg.scale = Vector2.ONE * (1.0 + minf(t, 20.0) * 0.006)   # zoom lento na cena
	if ready_t <= 0.0:
		prompt.modulate.a = 0.55 + 0.45 * sin(t * 3.0)
	if leaving or ready_t > 0.0:
		return
	var auto := "--autoplay" in OS.get_cmdline_user_args() and ready_t < -1.0
	if Input.is_action_just_pressed("confirm") or auto:
		leaving = true
		var lines: Array = []
		var hero: String = state.last_defeat.get("hero", state.hero)
		for l in Data.GAME_OVER:
			var d: Dictionary = l.duplicate()
			d["text"] = String(d["text"]).replace("{hero}", Data.HEROES[hero]["name"])
			if d["who"] == "{hero}":
				d["who"] = hero
			if d.get("bg", "") == "{art}":
				d["bg"] = art_name
			lines.append(d)
		state.go_dialogue(lines, "res://map.tscn")
	elif Input.is_action_just_pressed("cancel"):
		leaving = true
		Ui.fade_to(self, "res://title.tscn")
