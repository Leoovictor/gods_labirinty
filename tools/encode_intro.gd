extends Control
## Ferramenta (não faz parte do jogo): toca os quadros da abertura renderizados pelo three.js com a música e,
## rodando com --write-movie assets/intro.ogv, grava o vídeo no formato que o Godot toca (Theora + Vorbis).
## Uso: art_src/intro_anim/render.sh

var frames: PackedStringArray
var rect: TextureRect
var i := 0
var dir := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--frames="):
			dir = a.substr(9)
	var d := DirAccess.open(dir)
	for f in d.get_files():
		if f.ends_with(".jpg"):
			frames.append(f)
	frames.sort()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	rect = TextureRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(rect)
	var music := AudioStreamPlayer.new()
	music.stream = AudioStreamWAV.load_from_file(dir.path_join("../intro.wav"))
	add_child(music)
	music.play()
	print("quadros: ", frames.size())


func _process(_delta: float) -> void:
	if i >= frames.size():
		get_tree().quit()
		return
	rect.texture = ImageTexture.create_from_image(Image.load_from_file(dir.path_join(frames[i])))
	i += 1
