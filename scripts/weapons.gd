extends RefCounted
## ARMAS. O herói leva duas (J e K) e troca nas redomas das fases, como quiser: qualquer arma em qualquer espaço.
## Para criar uma arma nova basta uma entrada em DATA (e a arte weapon_<id>.png / icon_w_<id>.png, art_src/armas).
##   kind "combo": golpes em sequência. Cada golpe: t = duração, hit = instante do acerto, dmg, reach = alcance,
##                 pose = [preparo, golpe] (Weapons.POSE), arc = [ângulo da arma no preparo, no golpe] em graus.
##   kind "bow" / "axe" / "bolt": à distância; cd = recarga.
##   crit: quando o golpe vira crítico (x1.6): "tip" ponta do chicote · "back" pelas costas ou tonto · "crowd" 2+ vilões · "far" de longe.

const POSE := {"windup": 0, "strike": 1, "follow": 2, "thrust": 3, "draw": 4, "release": 5, "drink": 6, "climb": 7}

const DATA := {
	"classica": {"name": "Golpes do Herói", "kind": "combo", "own": true, "color": "#ffd36b",
		"desc": "O combo próprio de cada herói: três golpes, o último é o mais forte.",
		"steps": [
			{"t": 0.26, "hit": 0.06, "dmg": 12, "reach": 1.5}, {"t": 0.26, "hit": 0.06, "dmg": 15, "reach": 1.5},
			{"t": 0.4, "hit": 0.12, "dmg": 26, "reach": 1.9, "heavy": true}]},
	"raio": {"name": "Raio", "kind": "bolt", "cd": 1.1, "dmg": 9, "color": "#7ff8f0",
		"desc": "Lança um raio que atravessa a sala. Fraco, mas seguro."},
	"chicote": {"name": "Chicote de Cipó", "kind": "combo", "color": "#7ae05a", "crit": "tip",
		"desc": "Alcança longe e acerta todos na linha. Acertar com a PONTA é sempre crítico.",
		"steps": [
			{"t": 0.42, "hit": 0.16, "dmg": 15, "reach": 4.4, "tall": 0.6, "pose": ["windup", "strike"]},
			{"t": 0.5, "hit": 0.2, "dmg": 22, "reach": 4.6, "tall": 0.6, "pose": ["windup", "thrust"], "heavy": true}]},
	"tacape": {"name": "Tacape de Pau-Brasil", "kind": "combo", "art": "weapon_tacape", "color": "#ff6a5a", "power": 3,
		"desc": "Pesado e lento: joga longe, atordoa e derruba portas com um golpe só.",
		"steps": [
			{"t": 0.58, "hit": 0.28, "dmg": 34, "reach": 2.2, "tall": 1.1, "pose": ["windup", "follow"], "arc": [140, -40], "heavy": true, "stun": 0.5},
			{"t": 0.74, "hit": 0.36, "dmg": 52, "reach": 2.4, "tall": 1.2, "pose": ["windup", "follow"], "arc": [170, -60], "heavy": true, "stun": 0.9, "quake": 0.5}]},
	"adagas": {"name": "Adagas de Obsidiana", "kind": "combo", "art": "weapon_adagas", "color": "#b8a8d8", "crit": "back",
		"desc": "Cortes muito rápidos. Pelas costas ou em vilão tonto, todo corte é crítico.",
		"steps": [
			{"t": 0.16, "hit": 0.04, "dmg": 8, "reach": 1.35, "pose": ["windup", "strike"], "arc": [100, -10]},
			{"t": 0.16, "hit": 0.04, "dmg": 8, "reach": 1.35, "pose": ["follow", "strike"], "arc": [-80, 15]},
			{"t": 0.16, "hit": 0.04, "dmg": 9, "reach": 1.35, "pose": ["windup", "follow"], "arc": [100, -30]},
			{"t": 0.32, "hit": 0.08, "dmg": 20, "reach": 1.7, "pose": ["follow", "thrust"], "arc": [-40, 0], "heavy": true}]},
	"lanca_cacador": {"name": "Lança do Caçador", "kind": "combo", "art": "weapon_lanca_cacador", "grip": 0.35, "color": "#7fd6a0", "crit": "crowd",
		"desc": "Estocadas compridas que atravessam. Se pegar dois ou mais vilões, é crítico.",
		"steps": [
			{"t": 0.32, "hit": 0.1, "dmg": 14, "reach": 2.9, "tall": 0.5, "pose": ["draw", "strike"], "arc": [0, 0]},
			{"t": 0.32, "hit": 0.1, "dmg": 16, "reach": 2.9, "tall": 0.5, "pose": ["draw", "strike"], "arc": [8, -4]},
			{"t": 0.46, "hit": 0.14, "dmg": 28, "reach": 3.5, "tall": 0.6, "pose": ["draw", "thrust"], "arc": [0, 0], "heavy": true, "step": 11.0}]},
	"arco": {"name": "Arco da Lua", "kind": "bow", "art": "weapon_arco", "cd": 0.62, "draw": 0.16, "dmg": 17, "color": "#d8d0ff", "crit": "far",
		"desc": "Flechas rápidas e retas. Quanto mais longe o alvo, melhor: de longe é crítico."},
	"machado": {"name": "Machado que Volta", "kind": "axe", "art": "weapon_machado", "cd": 0.35, "draw": 0.12, "dmg": 18, "color": "#ffb26b",
		"desc": "Gira até longe e volta para a mão, ferindo na ida e na volta."},
}
const START := ["classica", "raio"]
const ORDER := ["chicote", "tacape", "adagas", "lanca_cacador", "arco", "machado", "classica", "raio"]


## Número mostrado na ficha: dano por segundo aproximado do ciclo completo.
static func dps(id: String) -> int:
	var w: Dictionary = DATA[id]
	if w["kind"] != "combo":
		return int(round(float(w["dmg"]) * (2.0 if w["kind"] == "axe" else 1.0) / (float(w["cd"]) + float(w.get("draw", 0.0)) + (0.7 if w["kind"] == "axe" else 0.0))))
	var d := 0.0
	var t := 0.0
	for s in w["steps"]:
		d += s["dmg"]
		t += s["t"]
	return int(round(d / t))


static func reach_word(id: String) -> String:
	var w: Dictionary = DATA[id]
	if w["kind"] != "combo":
		return "à distância"
	var r: float = w["steps"][0]["reach"]
	return "curto" if r < 1.45 else ("médio" if r < 2.6 else "longo")


static var _hands := {}

## Posição da mão em cada pose do herói, em pixels a partir do meio dos pés (feito por art_src/armas/cut_armas.py).
static func hands(hero: String) -> Dictionary:
	if _hands.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://assets/poses.json"))
		if typeof(j) == TYPE_DICTIONARY:
			_hands = j
	return _hands.get(hero, {})
