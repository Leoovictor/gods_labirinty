extends RefCounted
## SALAS DO LABIRINTO (geração procedural de cada tentativa).
## Cada sala é um mapa em texto, 11 linhas de altura. A primeira linha é o topo.
##
##   #  pedra sólida            =  laje de mármore (plataforma)
##   P  início de Zeus          C  prisão de Xangô
##   b  Cria da Sombra          f  Obsessor (voa e atira)
##   B  Guardião da Sombra      t  tocha        c  coluna de mármore
##   w  Lobo de gelo            s  Feiticeira   O  portal (solta ondas de vilões)
##   H  romã (recupera vida)
##   Quebráveis (soltam cura/moedas):  v vaso · a ânfora · x caixa · u urna amaldiçoada
##   D  decoração sorteada (sem efeito; o jogo também espalha decoração e vasos sozinho)
##   R  altar de relíquia (no treino)
##   g  gancho (prende e balança: Espaço)     G  gancho que desliza     e  cristal de energia parado no ar
##   (  )  curva para a esquerda / direita (começa nesta coluna; sem nenhuma, o jogo sorteia duas por fase)
##   Fase 0 (treino): 1..9, 0, k, h placas do Oráculo · d boneco de treino · X saída (anel de luz)
##
## EDITAR O CENÁRIO: troque as letras abaixo e aperte Play no Godot. Cada linha de uma sala precisa ter o mesmo tamanho.
##
## Regra para as salas se encaixarem: chão nas 2 últimas linhas das duas bordas.

const HEIGHT := 11

const START := [
	"......................",
	"......................",
	"......................",
	"......................",
	"...t.........t........",
	"......................",
	"......................",
	"......c..........c....",
	"..P...................",
	"######################",
	"######################",
]

const MIDDLE := [
	[
		"......................",
		"......................",
		"..........f...........",
		"......................",
		"......................",
		"...t..........t.......",
		".====........====.....",
		"...b....H.....b.......",
		"......................",
		"#######....###########",
		"#######....###########",
	],
	[
		"......................",
		"......................",
		"..........f...........",
		"......................",
		".........######.......",
		".....t...######...t...",
		".......====...====....",
		"..b.................w.",
		"...........O..........",
		"######################",
		"######################",
	],
	[
		"......................",
		"......................",
		"....f..........s......",
		"..........t...........",
		"......................",
		".......c......c.......",
		"..........==..........",
		"...b.............b....",
		"......................",
		"###....########....###",
		"###....########....###",
	],
	[
		"......................",
		"......................",
		"...........f..........",
		"..............t.......",
		"......................",
		"........######........",
		"........######....b...",
		"...t..##########......",
		"..b...##########..O...",
		"######################",
		"######################",
	],
	[
		"......................",
		"......................",
		"......f.......f.......",
		"......................",
		"...t......s.......t...",
		"......................",
		"......................",
		"..c....b.......c......",
		"............O.....H...",
		"######################",
		"######################",
	],
	[
		"......................",
		"......................",
		"......................",
		"....f.................",
		".........====.........",
		"...t..............t...",
		"......................",
		".b....####..####...w..",
		"......####..####..O...",
		"######################",
		"######################",
	],
	[
		"......................",
		"......................",
		"...........f..........",
		"......................",
		".....t..........t.....",
		"......................",
		"......................",
		"...b.............b....",
		"..........H...........",
		"#####...######...#####",
		"#####...######...#####",
	],
	[
		"......................",
		"......................",
		"......................",
		"......................",
		"..........s...........",
		"....t.............t...",
		"...===..........===...",
		".w.......####......b..",
		".........####...v.....",
		"######################",
		"######################",
	],
]

## Quantas salas comuns cada fase tem (1..4) e os DESAFIOS DE GANCHO dela.
## n = ganchos, gap = colunas entre eles, rows = linha de cada gancho (menor = mais alto), move = índices que deslizam, foe = Obsessor no caminho.
const MIDDLE_COUNT := [6, 6, 7, 7]
const HOOK_ROOMS := [
	[{"n": 3, "gap": 6, "rows": [4]}],
	[{"n": 3, "gap": 7, "rows": [4, 3, 4]}, {"n": 3, "gap": 6, "rows": [4, 4, 3]}],
	[{"n": 4, "gap": 6, "rows": [4, 3]}, {"n": 3, "gap": 7, "rows": [4, 3, 4], "move": [1], "foe": true}],
	[{"n": 4, "gap": 7, "rows": [4, 3], "move": [2]}, {"n": 5, "gap": 7, "rows": [4, 3, 4, 3, 4], "move": [1, 3], "foe": true}],
]
const HOOK_LEDGE := 6      # chão firme de cada lado
const HOOK_EDGE := 4       # colunas entre a beirada e o primeiro/último gancho


## Sala de parkour: um abismo largo demais para pular ou planar, com ganchos e cristais de energia marcando o caminho.
static func hook_room(cfg: Dictionary) -> Array:
	var n: int = cfg["n"]
	var gap: int = cfg["gap"]
	var pit: int = HOOK_EDGE * 2 + gap * (n - 1) + 1
	var w := HOOK_LEDGE * 2 + pit
	var rows: Array = []
	for r in HEIGHT:
		rows.append("#".repeat(HOOK_LEDGE) + ".".repeat(pit) + "#".repeat(HOOK_LEDGE) if r >= HEIGHT - 2 else ".".repeat(w))
	rows[4] = _put(_put(rows[4], 2, "t"), w - 3, "t")
	for i in n:
		var c: int = HOOK_LEDGE + HOOK_EDGE + gap * i
		var hr: int = cfg["rows"][i % cfg["rows"].size()]
		rows[hr] = _put(rows[hr], c, "G" if i in cfg.get("move", []) else "g")
		if i < n - 1:
			rows[hr + 1] = _put(rows[hr + 1], c + gap / 2, "e")
	if cfg.get("foe", false):
		rows[1] = _put(rows[1], w / 2 + 2, "f")
	rows[HEIGHT - 3] = _put(rows[HEIGHT - 3], w - 4, "H")
	return rows


static func _put(s: String, c: int, ch: String) -> String:
	return s.substr(0, c) + ch + s.substr(c + 1)


const FINAL := [
	"..............................",
	"..............................",
	"..............................",
	"......t.........t.........t...",
	"..............................",
	"..............................",
	"..............................",
	"..............................",
	"..........B.............C.....",
	"##############################",
	"##############################",
]


## Monta a tentativa: início + salas sorteadas (às vezes espelhadas) com os desafios de gancho no meio + arena final.
static func make_run(rng: RandomNumberGenerator, phase := 1) -> Dictionary:
	var lv := clampi(phase, 1, 4) - 1
	var pool: Array = range(MIDDLE.size())
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var rooms: Array = [START]
	var count: int = MIDDLE_COUNT[lv]
	var hooks: Array = HOOK_ROOMS[lv]
	for i in count:
		for k in hooks.size():
			# desafios espalhados por igual entre as salas
			if i == (k + 1) * count / (hooks.size() + 1):
				rooms.append(hook_room(hooks[k]))
		var tpl: Array = MIDDLE[pool[i % pool.size()]]
		if rng.randf() < 0.5:
			tpl = _mirror(tpl)
		rooms.append(_sprinkle(tpl, rng))
	var final_col := 1
	for room in rooms:
		final_col += _width(room)
	rooms.append(FINAL)
	var grid: Array = []
	for r in HEIGHT:
		var line := "#"
		for room in rooms:
			line += _row(room, r)
		line += "#"
		grid.append(line)
	return {"grid": grid, "final_col": final_col}


static func _width(room: Array) -> int:
	var w := 0
	for line in room:
		w = maxi(w, String(line).length())
	return w


static func _row(room: Array, r: int) -> String:
	var s: String = room[r]
	var w := _width(room)
	while s.length() < w:
		s += "."
	return s


static func _mirror(room: Array) -> Array:
	var out: Array = []
	for line in room:
		var s: String = line
		var rev := ""
		for i in range(s.length() - 1, -1, -1):
			rev += s[i]
		out.append(rev)
	return out


## Pequenas variações: tira alguns inimigos, às vezes põe um Obsessor extra.
static func _sprinkle(room: Array, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for line in room:
		var s: String = line
		var chars := ""
		for ch in s:
			if (ch == "b" or ch == "f") and rng.randf() < 0.2:
				chars += "."
			else:
				chars += ch
		out.append(chars)
	if rng.randf() < 0.5:
		var r := rng.randi_range(1, 3)
		var c := rng.randi_range(3, 18)
		var s2: String = out[r]
		if c < s2.length() and s2[c] == ".":
			out[r] = s2.substr(0, c) + "f" + s2.substr(c + 1)
	return out



## FASE 0 · Treino na Encruzilhada: percurso fixo que ensina os comandos, uma placa por comando.
const TUTORIAL := [
	[
		"............",
		"............",
		"............",
		"............",
		"...t........",
		"............",
		"............",
		"............",
		"..P...1.....",
		"############",
		"############",
	],
	[
		"..............",
		"..............",
		"..............",
		"..............",
		"..........t...",
		"..............",
		"..............",
		".......#######",
		"..2....#######",
		"##############",
		"##############",
	],
	[
		"..............",
		"..............",
		"..............",
		"..............",
		"....t.........",
		"..............",
		"..............",
		"#####.........",
		"#####..3......",
		"#########....#",
		"#########....#",
	],
	[
		"................",
		"................",
		"................",
		"................",
		"...t........t...",
		"................",
		"................",
		"................",
		"..4.............",
		"#####.....######",
		"#####.....######",
	],
	[
		"................",
		"................",
		"................",
		"................",
		"......t.........",
		"................",
		"................",
		"................",
		"..5....d....d...",
		"################",
		"################",
	],
	[
		"..................",
		"..................",
		"..................",
		"...........f......",
		"....t.............",
		"..................",
		"..................",
		"..................",
		"..6......b........",
		"##################",
		"##################",
	],
	[
		"......................",
		"......................",
		"......................",
		"......................",
		"....t...........t.....",
		"..............s.......",
		"......................",
		"......................",
		"..k......9............",
		"######################",
		"######################",
	],
	[
		"..............",
		"..............",
		"..............",
		"..............",
		"......t.......",
		"..............",
		"..............",
		"..............",
		"..0.....R.....",
		"##############",
		"##############",
	],
	[
		"..................",
		"..................",
		"..................",
		"..................",
		"........t.........",
		"..................",
		"..................",
		"..................",
		"..7..v....O..v..H.",
		"##################",
		"##################",
	],
	[
		"..............................",
		"..............................",
		"..............................",
		"..............................",
		"...t......g.....g.....g....t..",
		"..............................",
		"..............................",
		"..............................",
		"..h...........................",
		"######...............#########",
		"######...............#########",
	],
	[
		"............",
		"............",
		"............",
		"............",
		"....t.......",
		"............",
		"............",
		"............",
		"..8.....X...",
		"############",
		"############",
	],
]


static func make_tutorial() -> Dictionary:
	var rows: Array = []
	for r in HEIGHT:
		var line := "#"
		for seg in TUTORIAL:
			line += String(seg[r])
		rows.append(line + "#")
	return {"grid": rows, "final_col": 99999}
