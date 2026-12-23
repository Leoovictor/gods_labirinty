extends RefCounted
## CAMINHO PELA FASE (usado pelo piloto automático e pelo teste que confere se toda fase sorteada tem saída).
## Os nós são as células onde dá para ficar de pé; as ligações imitam o que qualquer herói consegue fazer:
## andar, pular 3 de altura, atravessar buracos com pulo + dash, cair e subir escadas.

const REACH := 8               # buraco que pulo + dash atravessam com folga
const RISE := 3

var game
var feet := {}                 # Vector2i(c, altura) -> true


func setup(g) -> void:
	game = g
	for c in g.W:
		for r in range(1, g.H):
			if _stand(c, r):
				feet[Vector2i(c, g.H - r - 1)] = true


func _free(c: int, r: int) -> bool:
	return not game._is_solid_char(game._cell(c, r)) and not game._cell(c, r) in ["/", "%"]


func _stand(c: int, r: int) -> bool:
	var here: String = game._cell(c, r)
	if game._is_solid_char(here):
		return false
	if here in ["/", "%"]:
		return _free(c, r - 1)
	var under: String = game._cell(c, r + 1)
	return _free(c, r - 1) and (game._is_solid_char(under) or under in ["-", "+"])


func node_at(p: Vector3) -> Vector2i:
	var c := int(floor(p.x))
	for dy in [0, -1, 1, -2, -3, -4, -5, -6, -7, -8, -9, -10]:
		for dc in [0, 1, -1]:
			var n := Vector2i(c + dc, int(floor(p.y + 0.3)) + dy)
			if feet.has(n):
				return n
	return Vector2i(-1, -1)


## Tem chão mais ou menos na altura dos pés?
func ground_near(p: Vector3) -> bool:
	for dy in [0, -1, 1]:
		if feet.has(Vector2i(int(floor(p.x)), int(floor(p.y + 0.3)) + dy)):
			return true
	return false


## Coluna livre entre as alturas y0 e y1 (o corpo passa).
func _clear(c: int, y0: int, y1: int) -> bool:
	for y in range(y0, y1 + 1):
		if not _free(c, game.H - y - 1):
			return false
	return true


func links(n: Vector2i) -> Array:
	var out: Array = []           # [nó, custo, tipo]
	for d: int in [-1, 1]:
		for dy: int in [0, 1, -1]:
			var m := n + Vector2i(d, dy)
			if feet.has(m) and (dy == 0 or _slope(n) or _slope(m)):
				out.append([m, 1.0, "walk"])
		# subir num degrau ou plataforma
		for dy in range(1, RISE + 1):
			for dc in range(1, 4):
				var m := n + Vector2i(d * dc, dy)
				if feet.has(m) and _clear(n.x, n.y, m.y + 1) and _clear(m.x, m.y, m.y + 1) and (dc == 1 or _clear(n.x + d, m.y, m.y + 1)):
					out.append([m, 2.0 + dy + dc, "jump"])
		# cair da beirada ou atravessar buraco
		if not feet.has(n + Vector2i(d, 0)) and _clear(n.x + d, n.y, n.y + 1):
			for dc in range(1, REACH + 1):
				var c: int = n.x + int(d) * int(dc)
				if not _clear(c, n.y, n.y + 1):
					break
				for y in range(n.y, -1, -1):
					if feet.has(Vector2i(c, y)):
						out.append([Vector2i(c, y), 2.0 + dc + (n.y - y) * 0.2, "fall" if dc == 1 else "leap"])
						break
					if not _free(c, game.H - y - 1):
						break
	# passarela logo acima (por baixo) e escadas
	for dy in range(1, RISE + 1):
		var up := n + Vector2i(0, dy)
		if feet.has(up) and _clear(n.x, n.y, up.y + 1):
			out.append([up, 2.0 + dy, "jump"])
	for l in game.parts.ladders:
		if int(l["x"]) == n.x and n.y >= int(l["y0"]) and n.y <= int(l["y1"]):
			for y in [int(l["y0"]), int(l["y1"])]:
				if y != n.y and feet.has(Vector2i(n.x, y)):
					out.append([Vector2i(n.x, y), 1.0 + absf(y - n.y), "ladder"])
	# ganchos: a sala inteira conta como atravessável
	for z in game.hook_zones:
		if n.x < z.x + 1.0 and n.x > z.x - 4.0:
			for c in range(int(z.y) - 1, int(z.y) + 4):
				if feet.has(Vector2i(c, n.y)):
					out.append([Vector2i(c, n.y), 20.0, "hook"])
					break
	return out


func _slope(n: Vector2i) -> bool:
	return game._cell(n.x, game.H - n.y - 1) in ["/", "%"]


## Menor caminho de a até b: lista de [nó, tipo da ligação]. Vazia se não der para chegar.
func path(a: Vector2i, b: Vector2i) -> Array:
	var cost := {a: 0.0}
	var from := {}
	var open: Array = [[0.0, a]]
	while not open.is_empty():
		var best := 0
		for i in open.size():
			if open[i][0] < open[best][0]:
				best = i
		var cur: Vector2i = open[best][1]
		open.remove_at(best)
		if cur == b:
			break
		for l in links(cur):
			var nc: float = float(cost[cur]) + float(l[1])
			if nc < float(cost.get(l[0], 1e9)):
				cost[l[0]] = nc
				from[l[0]] = [cur, l[2]]
				open.append([nc + absf(b.x - l[0].x) * 0.9, l[0]])
	if not cost.has(b):
		return []
	var out: Array = []
	var n := b
	while n != a:
		out.push_front([n, from[n][1]])
		n = from[n][0]
	return out
