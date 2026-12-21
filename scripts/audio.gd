extends Node
## Som do jogo (autoload "Som"): efeitos e música.
## Som.play("hit")  ·  Som.music("level")  ·  Som.set_volume("music", 0.6)
## Arquivos em res://assets/audio (gerados por art_src/audio/make_audio.py).

const DIR := "res://assets/audio/"
const VOICES := 16
const CFG := "user://audio.cfg"

var sfx: Dictionary = {}          # nome -> AudioStream
var last_play: Dictionary = {}    # nome -> hora (evita o mesmo som empilhado no mesmo instante)
var voices: Array[AudioStreamPlayer] = []
var next_voice := 0
var mus_a: AudioStreamPlayer
var mus_b: AudioStreamPlayer
var current_music := ""
var volume := {"music": 0.7, "sfx": 0.85}
var silent := false               # modo headless (testes): sem placa de som, não toca nada


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS       # a música continua no menu de pausa
	silent = DisplayServer.get_name() == "headless"
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	# limitador no canal principal: vários golpes juntos não estouram o som
	if AudioServer.get_bus_effect_count(0) == 0:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -1.0
		lim.pre_gain_db = -2.0
		AudioServer.add_bus_effect(0, lim)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		voices.append(p)
	mus_a = _music_player()
	mus_b = _music_player()
	var d := DirAccess.open(DIR)
	if d:
		for f in d.get_files():
			var fname := f.trim_suffix(".import")
			if fname.begins_with("sfx_") and fname.ends_with(".wav") and not sfx.has(fname.substr(4).get_basename()):
				var s = load(DIR + fname)
				if s:
					sfx[fname.substr(4).get_basename()] = s
	_load_cfg()


func _music_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Music"
	p.volume_db = -80.0
	add_child(p)
	return p


## Toca um efeito. pitch_var sorteia a afinação (variação para não cansar o ouvido).
func play(name: String, vol_db := 0.0, pitch_var := 0.06, pitch := 1.0) -> void:
	var s = sfx.get(name)
	if s == null or silent:
		return
	var now := Time.get_ticks_msec()
	if now - int(last_play.get(name, -1000)) < 35:
		return
	last_play[name] = now
	var p := voices[next_voice]
	next_voice = (next_voice + 1) % VOICES
	p.stream = s
	p.volume_db = vol_db
	p.pitch_scale = pitch * (1.0 + randf_range(-pitch_var, pitch_var))
	p.play()


## Troca a música com fade cruzado. "" para silenciar.
func music(name: String, fade := 1.0) -> void:
	if name == current_music:
		return
	current_music = name
	var old := mus_a if mus_a.playing else null
	var nxt := mus_b if old == mus_a else mus_a
	if old:
		var tw := create_tween()
		tw.tween_property(old, "volume_db", -60.0, fade)
		tw.tween_callback(old.stop)
	if name == "" or silent:
		return
	var s = load(DIR + "music_" + name + ".wav")
	if s == null:
		return
	if s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = s.data.size() / 2          # 16 bits mono: 2 bytes por amostra
	nxt.stream = s
	nxt.volume_db = -40.0
	nxt.play()
	create_tween().tween_property(nxt, "volume_db", 0.0, fade * 0.8)


## Volume de 0 a 1 ("music" ou "sfx"), salvo entre partidas.
func set_volume(kind: String, v: float) -> void:
	volume[kind] = clampf(v, 0.0, 1.0)
	_apply()
	var c := ConfigFile.new()
	for k in volume:
		c.set_value("audio", k, volume[k])
	c.save(CFG)


func _load_cfg() -> void:
	var c := ConfigFile.new()
	if c.load(CFG) == OK:
		for k in volume:
			volume[k] = float(c.get_value("audio", k, volume[k]))
	_apply()


func _apply() -> void:
	for pair in [["Music", "music"], ["SFX", "sfx"]]:
		var i := AudioServer.get_bus_index(pair[0])
		var v: float = volume[pair[1]]
		AudioServer.set_bus_mute(i, v <= 0.001)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))


func _exit_tree() -> void:
	for p in voices + [mus_a, mus_b]:
		p.stop()
		p.stream = null
	sfx.clear()
