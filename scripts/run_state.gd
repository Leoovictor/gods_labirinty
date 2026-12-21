extends Node
## Estado do jogo que sobrevive entre telas e tentativas (autoload "RunState"), com save em user://save.json.
## Paralelo JS: é como um módulo singleton + localStorage.

const Data = preload("res://scripts/data.gd")
const MAX_LIVES := 3
## Os testes automáticos (--autoplay) usam outro arquivo para não mexer no save de quem joga.
var SAVE_PATH := "user://save_test.json" if "--autoplay" in OS.get_cmdline_user_args() else "user://save.json"

# Progresso (salvo)
var dracmas := 0
var rescued: Array = []            # ids dos deuses libertados
var unlocked_heroes: Array = ["zeus"]
var hero := "zeus"
var bolt_unlocked := false
var bonus_hp := 0
var special_rate := 1.0
var seen_intro := false
var tutorial_done := false
var relics: Array = []             # relíquias encontradas (ids de Data.RELICS)
var build: Array = []              # relíquias equipadas (até Data.MAX_BUILD)
var best_scores := {}              # recorde de pontos por fase ("1": 12345)

# Sessão
var lives := MAX_LIVES
var phase := 1                     # fase em jogo (1..4)
var map_node := 0                  # onde Zeus está no mapa (0 = portal do Olimpo)
var run_count := 0                 # tentativas na fase atual
var last_defeat := {}               # {"hero", "phase", "score", "time"} para a tela de fim de jogo
var pending_dialogue := {}         # {"lines": [...], "next": "res://map.tscn", "bg": "..."}


func _ready() -> void:
	_add_action("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], -1.0)
	_add_action("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], 1.0)
	_add_action("move_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP])
	_add_action("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN])
	_add_action("jump", [KEY_SPACE, KEY_W, KEY_UP], [JOY_BUTTON_A])
	_add_action("attack", [KEY_J, KEY_Z], [JOY_BUTTON_X])
	_add_action("dash", [KEY_L, KEY_SHIFT, KEY_C], [JOY_BUTTON_B])
	_add_action("parry", [KEY_F, KEY_U], [JOY_BUTTON_RIGHT_SHOULDER])
	_add_action("build", [KEY_B], [JOY_BUTTON_RIGHT_STICK])
	_add_action("bolt", [KEY_K, KEY_X], [JOY_BUTTON_Y])
	_add_action("special", [KEY_Q, KEY_I], [JOY_BUTTON_LEFT_SHOULDER])
	_add_action("interact", [KEY_E, KEY_ENTER], [JOY_BUTTON_A])
	_add_action("confirm", [KEY_ENTER, KEY_SPACE, KEY_J], [JOY_BUTTON_A])
	_add_action("cancel", [KEY_ESCAPE, KEY_BACKSPACE], [JOY_BUTTON_B])
	_add_action("heroes", [KEY_TAB, KEY_H], [JOY_BUTTON_Y])
	_add_action("skip", [KEY_ENTER, KEY_TAB], [JOY_BUTTON_BACK])
	_add_action("pause", [KEY_ESCAPE], [JOY_BUTTON_START])
	_add_action("leave", [KEY_M], [JOY_BUTTON_BACK])


func _add_action(action: String, keys: Array, buttons: Array, axis_dir := 0.0) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.25)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
	for b in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = b
		InputMap.action_add_event(action, jb)
	if axis_dir != 0.0:
		var jm := InputEventJoypadMotion.new()
		jm.axis = JOY_AXIS_LEFT_X
		jm.axis_value = axis_dir
		InputMap.action_add_event(action, jm)


# ---------------------------------------------------------------- Progresso

func phase_unlocked(p: int) -> bool:
	if p <= 1:
		return true
	return Data.PHASES[p - 2]["god"] in rescued


func phase_done(p: int) -> bool:
	if p == 0:
		return tutorial_done
	return Data.PHASES[p - 1]["god"] in rescued


func hero_data() -> Dictionary:
	return Data.HEROES[hero]


func max_hp() -> int:
	return int(hero_data()["max_hp"]) + bonus_hp


## Chamado quando Zeus liberta o deus da fase: aplica o presente e salva.
func rescue(god: String) -> void:
	if god in rescued:
		return
	rescued.append(god)
	if "--autoplay" in OS.get_cmdline_user_args():
		print("RESGATE ", god, " frame ", Engine.get_frames_drawn())
	# presente da fase (Data.PHASES[i]["gift"]) e o deus vira herói jogável
	for ph in Data.PHASES:
		if ph["god"] == god:
			match String(ph.get("gift", "")):
				"bolt":
					bolt_unlocked = true
				"hp":
					bonus_hp += 20
				"special":
					special_rate = 1.5
	if Data.HEROES.has(god) and not god in unlocked_heroes:
		unlocked_heroes.append(god)
	save_game()


## Perde uma vida. Devolve false se acabaram (fim de jogo).
func lose_life() -> bool:
	lives -= 1
	if "--autoplay" in OS.get_cmdline_user_args():
		print("VIDA PERDIDA, restam ", lives)
	return lives > 0


func new_game() -> void:
	dracmas = 0
	rescued = []
	unlocked_heroes = ["zeus"]
	hero = "zeus"
	bolt_unlocked = false
	bonus_hp = 0
	special_rate = 1.0
	tutorial_done = false
	relics = []
	build = []
	best_scores = {}
	lives = MAX_LIVES
	map_node = 0
	phase = 1
	save_game()


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"dracmas": dracmas, "rescued": rescued, "unlocked_heroes": unlocked_heroes, "hero": hero,
		"bolt_unlocked": bolt_unlocked, "bonus_hp": bonus_hp, "special_rate": special_rate, "seen_intro": seen_intro, "tutorial_done": tutorial_done, "relics": relics, "build": build, "best_scores": best_scores,
	}))


func load_game() -> void:
	if not has_save():
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(d) != TYPE_DICTIONARY:
		return
	dracmas = int(d.get("dracmas", 0))
	rescued = d.get("rescued", [])
	unlocked_heroes = d.get("unlocked_heroes", ["zeus"])
	hero = d.get("hero", "zeus")
	bolt_unlocked = d.get("bolt_unlocked", false)
	bonus_hp = int(d.get("bonus_hp", 0))
	special_rate = float(d.get("special_rate", 1.0))
	seen_intro = d.get("seen_intro", false)
	tutorial_done = d.get("tutorial_done", false)
	relics = d.get("relics", [])
	build = d.get("build", [])
	best_scores = d.get("best_scores", {})
	lives = MAX_LIVES
	map_node = rescued.size()


## Abre a tela de diálogo e, no fim, vai para `next`.
func go_dialogue(lines: Array, next: String) -> void:
	pending_dialogue = {"lines": lines, "next": next}
	get_tree().change_scene_to_file("res://dialogue.tscn")



# ---------------------------------------------------------------- Relíquias e pontos

func has_relic(id: String) -> bool:
	return id in build


## Guarda a relíquia encontrada. Devolve true se coube na build (equipada na hora).
func unlock_relic(id: String) -> bool:
	if "--autoplay" in OS.get_cmdline_user_args():
		print("RELIQUIA ", id)
	if not id in relics:
		relics.append(id)
	var equipped := false
	if not id in build and build.size() < Data.MAX_BUILD:
		build.append(id)
		equipped = true
	save_game()
	return equipped


func toggle_relic(id: String) -> String:
	if not id in relics:
		return "locked"
	if id in build:
		build.erase(id)
		save_game()
		return "off"
	if build.size() >= Data.MAX_BUILD:
		return "full"
	build.append(id)
	save_game()
	return "on"


func best_score(p: int) -> int:
	return int(best_scores.get(str(p), 0))


## Registra a pontuação da fase. Devolve true se for recorde.
func record_score(p: int, score: int) -> bool:
	if score <= best_score(p):
		return false
	best_scores[str(p)] = score
	save_game()
	return true
