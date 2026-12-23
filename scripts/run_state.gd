extends Node
## Estado do jogo que sobrevive entre telas e tentativas (autoload "RunState"), com save em user://save.json.
## Paralelo JS: é como um módulo singleton + localStorage.

const Data = preload("res://scripts/data.gd")
const Weapons = preload("res://scripts/weapons.gd")
const MAX_LIVES := 3
## Os testes automáticos (--autoplay) usam outro arquivo para não mexer no save de quem joga.
## Qualquer flag de teste (--autoplay, --map, --shoptest...) usa o save de teste: o jogo de verdade nunca é tocado.
## --save=<nome> dá um save próprio a cada teste, para rodar vários ao mesmo tempo.
var SAVE_PATH := _save_path()


static func _save_path() -> String:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--save="):
			return "user://save_test_%s.json" % a.substr(7).validate_filename()
	return "user://save_test.json" if not args.is_empty() else "user://save.json"



# Progresso (salvo)
var energia := 0                   # energia divina (moeda da loja do Oráculo)
var shop := {}                     # nível de cada item comprado (Data.SHOP)
var flask := 2                     # doses no frasco de néctar agora (volta a encher em cada tentativa)
var weapons: Array = Weapons.START.duplicate()   # arma de cada espaço: [J, K]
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
var lives := 3
var phase := 1                     # fase em jogo (1..4)
var map_node := 0                  # onde Zeus está no mapa (0 = portal do Olimpo)
var run_count := 0                 # tentativas na fase atual
var last_defeat := {}               # {"hero", "phase", "score", "time"} para a tela de fim de jogo
var pending_deep := {}             # fase 3D em andamento: {"god": quem agradece na volta}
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
	_add_action("shop", [KEY_L], [JOY_BUTTON_LEFT_STICK])
	_add_action("potion", [KEY_R], [JOY_BUTTON_LEFT_STICK])
	# fase 3D: Espaço só pula (W e ↑ andam) e Q/E giram a câmera
	for v in [["move_up", -1.0], ["move_down", 1.0]]:
		var jv := InputEventJoypadMotion.new()
		jv.axis = JOY_AXIS_LEFT_Y
		jv.axis_value = v[1]
		InputMap.action_add_event(v[0], jv)
	_add_action("jump3d", [KEY_SPACE], [JOY_BUTTON_A])
	_add_action("cam_left", [KEY_Q], [])
	_add_action("cam_right", [KEY_E], [])
	for side in [["cam_left", -1.0], ["cam_right", 1.0]]:
		var jm := InputEventJoypadMotion.new()
		jm.axis = JOY_AXIS_RIGHT_X
		jm.axis_value = side[1]
		InputMap.action_add_event(side[0], jm)
	lives = max_lives()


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
	return int(hero_data()["max_hp"]) + bonus_hp + 15 * shop_level("coracao")


## Vidas por tentativa: 3 + Fio das Moiras.
func max_lives() -> int:
	return MAX_LIVES + shop_level("fio")


# ---------------------------------------------------------------- Frasco e armas

## Doses do frasco: 2 + Néctar Farto (loja).
func flask_max() -> int:
	return Data.FLASK_BASE + shop_level("nectar")


## Troca a arma do espaço (0 = J, 1 = K). Devolve a que saiu.
func set_weapon(slot: int, id: String) -> String:
	var old: String = weapons[slot]
	weapons[slot] = id
	save_game()
	return old


## Arma para uma redoma: nenhuma que o herói já leva nem que já esteja em outra redoma da fase.
func roll_weapon(rng: RandomNumberGenerator, taken: Array) -> String:
	var pool: Array = []
	for id in Weapons.ORDER:
		if not id in weapons and not id in taken:
			pool.append(id)
	return "" if pool.is_empty() else pool[rng.randi() % pool.size()]


# ---------------------------------------------------------------- Loja do Oráculo

func shop_level(id: String) -> int:
	return int(shop.get(id, 0))


## Preço da próxima compra, ou -1 se esgotado.
func shop_price(id: String) -> int:
	var it: Dictionary = Data.SHOP[id]
	var costs: Array = it["cost"]
	if id == "bau":
		return costs[0] if not _missing_relics().is_empty() else -1
	var lv := shop_level(id)
	return costs[lv] if lv < costs.size() else -1


func _missing_relics() -> Array:
	var out: Array = []
	for r in Data.RELIC_ORDER:
		if not r in relics:
			out.append(r)
	return out


## Compra: devolve "ok", "soldout", "poor" ou o id da relíquia do Baú ("relic:<id>").
func buy(id: String) -> String:
	var price := shop_price(id)
	if price < 0:
		return "soldout"
	if energia < price:
		return "poor"
	energia -= price
	var res := "ok"
	match id:
		"bau":
			var miss := _missing_relics()
			var rid: String = miss[randi() % miss.size()]
			unlock_relic(rid)
			res = "relic:" + rid
		_:
			shop[id] = shop_level(id) + 1
			if id == "fio":
				lives += 1
	if "--autoplay" in OS.get_cmdline_user_args() or "--shoptest" in OS.get_cmdline_user_args():
		print("COMPRA %s por %d · energia %d · %s" % [id, price, energia, res])
	save_game()
	return res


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
	energia = 0
	shop = {}
	weapons = Weapons.START.duplicate()
	flask = flask_max()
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
	lives = max_lives()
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
		"energia": energia, "shop": shop, "weapons": weapons, "rescued": rescued, "unlocked_heroes": unlocked_heroes, "hero": hero,
		"bolt_unlocked": bolt_unlocked, "bonus_hp": bonus_hp, "special_rate": special_rate, "seen_intro": seen_intro, "tutorial_done": tutorial_done, "relics": relics, "build": build, "best_scores": best_scores,
	}))


func load_game() -> void:
	if not has_save():
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(d) != TYPE_DICTIONARY:
		return
	energia = int(d.get("energia", d.get("dracmas", 0)))   # saves antigos: dracmas viram energia
	shop = d.get("shop", {})
	energia += 40 * int(d.get("potions", 0))      # saves antigos: as ânforas avulsas viram energia (o preço delas)
	weapons = Weapons.START.duplicate()
	var saved: Array = d.get("weapons", [])
	if saved.size() == 2 and Weapons.DATA.has(saved[0]) and Weapons.DATA.has(saved[1]):
		weapons = saved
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
	lives = max_lives()
	map_node = rescued.size()


## Abre a tela de diálogo e, no fim, vai para `next`.
func go_dialogue(lines: Array, next: String) -> void:
	pending_dialogue = {"lines": lines, "next": next}
	get_tree().change_scene_to_file("res://dialogue.tscn")



## Falas de agradecimento do deus libertado, prontas para a tela de diálogo.
func thanks_lines(god: String) -> Array:
	var lines: Array = []
	for l in Data.GODS[god]["thanks"]:
		var line := {"who": l[0], "text": l[1], "bg": "freed"}
		if l.size() > 2:
			line["face"] = l[2]
		lines.append(line)
	return lines


## Prêmio da fase 3D: energia e, se faltar alguma, uma relíquia nova. Devolve o id da relíquia ou "".
func deep_reward(gain: int) -> String:
	energia += gain
	var miss := _missing_relics()
	var rid := ""
	if not miss.is_empty():
		rid = miss[randi() % miss.size()]
		unlock_relic(rid)
	save_game()
	return rid


## Sai da fase 3D: o deus recebe o herói de volta e agradece; depois, o mapa.
func leave_deep(won: bool) -> void:
	var god: String = pending_deep.get("god", "curupira")
	pending_deep = {}
	run_count = 0
	lives = max_lives()
	map_node = phase
	go_dialogue((Data.DEEP_WON if won else Data.DEEP_LOST) + thanks_lines(god), "res://map.tscn")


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
