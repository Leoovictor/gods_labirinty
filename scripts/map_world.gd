extends Control
## MUNDO DO MAPA: o herói anda livre (WASD/setas/analógico) por um mapa maior que a tela, a câmera acompanha,
## árvores e templos cobrem quem passa atrás. Quem manda na colisão é a máscara <mapa>_walk.png (branco = livre),
## feita por art_src/mapa/cut_mapa.py. As posições ficam em pixels de terreno.png (1672x941).

const Art = preload("res://scripts/art.gd")
const Data = preload("res://scripts/data.gd")
const Ui = preload("res://scripts/ui.gd")

const SRC := Vector2(1672, 941)
const WORLD := Vector2(2508, 1410)
const K := 1.5                  # pixel de terreno.png -> mundo
const CELL := 6.0               # cada pixel da máscara vale 6 no mundo
const SPEED := 330.0
const HERO_SCALE := 2.0

## id: 0 = treino, 1..4 = fases, 5 = tenda do Oráculo (loja). door = onde o herói para; base = pé da construção.
const SPOTS_CH1 := [
	{"id": 0, "art": "samauma", "base": Vector2(150, 700), "door": Vector2(235, 755)},
	{"id": 1, "art": "toca", "base": Vector2(1060, 700), "door": Vector2(1060, 732)},
	{"id": 2, "art": "templo_agua", "base": Vector2(960, 345), "door": Vector2(945, 376)},
	{"id": 3, "art": "altar_lua", "base": Vector2(590, 140), "door": Vector2(590, 172)},
	{"id": 4, "art": "templo_trovao", "base": Vector2(1420, 155), "door": Vector2(1420, 188)},
	{"id": 5, "art": "tenda", "base": Vector2(860, 720), "door": Vector2(860, 750)},
]
const SPOTS_CH3 := [
	{"id": 0, "art": "", "base": Vector2(231, 840), "door": Vector2(231, 845)},
	{"id": 1, "art": "", "base": Vector2(1003, 790), "door": Vector2(1003, 795)},
	{"id": 2, "art": "", "base": Vector2(1000, 480), "door": Vector2(1000, 485)},
	{"id": 3, "art": "", "base": Vector2(1080, 220), "door": Vector2(1080, 225)},
	{"id": 4, "art": "", "base": Vector2(1480, 188), "door": Vector2(1480, 192)},
	{"id": 5, "art": "tenda", "base": Vector2(1110, 772), "door": Vector2(1072, 800)},
]
## Espinhos que fecham o caminho até a fase k ser liberada.
const THORNS_CH1 := {2: Vector2(790, 520), 3: Vector2(605, 262), 4: Vector2(960, 185)}
const THORNS_CH3 := {2: Vector2(610, 612), 3: Vector2(1037, 350), 4: Vector2(1304, 208)}
## Mata na beira do caminho (só o visual): o herói passa por trás.
const TREES_CH1 := [
	["arvore", 470, 915], ["palmeira", 545, 895], ["mata", 632, 905], ["arvore", 70, 900], ["palmeira", 150, 925],
	["mata", 900, 905], ["palmeira", 985, 912], ["arvore", 1090, 918], ["mata", 1200, 880], ["palmeira", 590, 712],
	["mata", 560, 498], ["palmeira", 1070, 250],
	["palmeira", 440, 262], ["arvore", 1260, 305], ["palmeira", 1530, 275],
]

var map                         # map.gd
var spots: Array = SPOTS_CH3 if Data.CURRENT_CHAPTER == 3 else SPOTS_CH1
var thorns: Dictionary = THORNS_CH3 if Data.CURRENT_CHAPTER == 3 else THORNS_CH1
var walk: Image
var astar: AStarGrid2D
var layer: Node2D               # tudo que se move com a câmera
var things: Node2D              # ordenado pela altura do pé (y-sort)
var hero: Node2D
var hero_spr: Sprite2D
var frames: Dictionary = {}
var look := "down"
var flip := false
var walk_t := 0.0
var step_n := 0
var pos := Vector2.ZERO         # pés do herói no mundo
var near = null                 # lugar ao alcance do botão
var route: PackedVector2Array = PackedVector2Array()
var cam := Vector2.ZERO
var bramble: Dictionary = {}    # fase -> nó dos espinhos
var flags: Dictionary = {}
var bubble: Control
var pads: Dictionary = {}       # fase -> {disc, num, plate}: o ponto redondo no chão
var trail: Dictionary = {}      # fase -> pedras do caminho que chega nela
var arrow: Sprite2D             # seta em cima do próximo ponto
var guide: Control              # aviso na borda da tela quando o próximo ponto está fora dela
var guide_tip: Polygon2D
var guide_num: Label
var t := 0.0


func setup(m) -> void:
	map = m
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var ch3: bool = Data.CURRENT_CHAPTER == 3
	walk = Art.tex("overworld_orixas_walk" if ch3 else "overworld_brasil_walk").get_image()
	if walk.is_compressed():
		walk.decompress()
	layer = Node2D.new()
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(layer)
	var ground := Sprite2D.new()
	ground.texture = Art.tex("world_map" if ch3 else "overworld_brasil")
	ground.centered = false
	ground.scale = WORLD / ground.texture.get_size()
	layer.add_child(ground)
	_build_trail()
	_build_pads()
	things = Node2D.new()
	things.y_sort_enabled = true
	layer.add_child(things)
	for s in spots:
		if s["art"] != "":
			_thing("ow_" + String(s["art"]), s["base"])
			var w: float = Art.tex("ow_" + String(s["art"])).get_width() * 0.36
			_wall(Rect2((s["base"] as Vector2) - Vector2(w, 26), Vector2(w * 2.0, 26)))
		if s["id"] > 0 and s["id"] < 5:
			flags[s["id"]] = _thing("ow_bandeira", (s["door"] as Vector2) + Vector2(-110 if ch3 and s["id"] == 1 else 96, -8))
	if not ch3:
		for tr in TREES_CH1:
			_thing("ow_" + String(tr[0]), Vector2(tr[1], tr[2]))
	for k in thorns:
		if map.state.phase_unlocked(k):
			continue
		bramble[k] = _thing("ow_espinhos", thorns[k])
		_wall(_thorn_rect(k))
	hero = Node2D.new()
	things.add_child(hero)
	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 20:
		pts.append(Vector2(cos(TAU * i / 20.0) * 30.0, sin(TAU * i / 20.0) * 10.0))
	shadow.polygon = pts
	shadow.color = Color(0.02, 0.02, 0.08, 0.45)
	hero.add_child(shadow)
	for d in ["down", "up", "side"]:
		frames[d] = Art.frames("zeus_ow_" + d)
	hero_spr = Sprite2D.new()
	hero_spr.scale = Vector2.ONE * HERO_SCALE
	hero_spr.offset = Vector2(0, -22)
	hero.add_child(hero_spr)
	arrow = Sprite2D.new()
	arrow.texture = Art.tex("ow_ponto_seta")
	arrow.scale = Vector2.ONE * 2.0
	layer.add_child(arrow)
	_build_guide()
	bubble = Ui.panel(Color(Ui.NIGHT, 0.95), Ui.GOLD, 2)
	var bl := Ui.label(18, Ui.CREAM, 4)
	bl.name = "txt"
	bubble.add_child(bl)
	bubble.visible = false
	layer.add_child(bubble)
	_build_astar()
	refresh()


## Pontos de fase no chão: pedra com espinhos = bloqueada, dourada = aberta, louros = vencida.
func _build_pads() -> void:
	for s in spots:
		var id: int = s["id"]
		if id == 5:
			continue
		var at: Vector2 = (s["door"] as Vector2) * K
		var disc := Sprite2D.new()
		disc.position = at
		disc.scale = Vector2.ONE * 3.0
		layer.add_child(disc)
		var num := Ui.label(40, Ui.CREAM, 10)
		num.text = str(id)
		num.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num.size = Vector2(120, 60)
		num.position = at + Vector2(-60, -40)
		layer.add_child(num)
		var plate := Ui.panel(Color(Ui.NIGHT, 0.9), Ui.BRONZE, 2)
		var sb: StyleBoxFlat = plate.get_theme_stylebox("panel")
		sb.set_content_margin_all(4)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		var pl := Ui.label(17, Ui.CREAM, 4)
		pl.name = "txt"
		pl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		plate.add_child(pl)
		layer.add_child(plate)
		pads[id] = {"disc": disc, "num": num, "plate": plate, "at": at}


## Pedras no chão ligando cada fase à seguinte, por cima do caminho de verdade (antes de fechar os espinhos).
func _build_trail() -> void:
	_build_astar()
	for id in range(1, 5):
		var a: Vector2 = (spots[id - 1]["door"] as Vector2) * K
		var b: Vector2 = (spots[id]["door"] as Vector2) * K
		var raw := astar.get_point_path(Vector2i(a / CELL), Vector2i(b / CELL))
		var pts := PackedVector2Array()
		for i in raw.size():          # média dos vizinhos: tira os degraus da grade
			var sum := Vector2.ZERO
			var n := 0
			for j in range(maxi(0, i - 9), mini(raw.size(), i + 10)):
				sum += raw[j]
				n += 1
			pts.append((sum / n + Vector2(0.5, 0.5)) * CELL)
		trail[id] = []
		var run := 0.0
		for i in range(1, pts.size()):
			run += pts[i].distance_to(pts[i - 1])
			if run < 58.0 or pts[i].distance_to(a) < 115.0 or pts[i].distance_to(b) < 115.0:
				continue
			run = 0.0
			if _stone_near(pts[i]):          # trecho repetido (vai e volta pela mesma estrada)
				continue
			var st := Sprite2D.new()
			st.position = pts[i]
			st.scale = Vector2.ONE * 3.0
			layer.add_child(st)
			trail[id].append(st)


func _stone_near(p: Vector2) -> bool:
	for id in trail:
		for st in trail[id]:
			if (st as Sprite2D).position.distance_to(p) < 56.0 and id < trail.size():
				return true
	return false


func _build_guide() -> void:
	guide = Control.new()
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(guide)
	guide_tip = Polygon2D.new()
	guide_tip.polygon = PackedVector2Array([Vector2(56, 0), Vector2(30, -20), Vector2(30, 20)])
	guide_tip.color = Ui.GOLD
	guide.add_child(guide_tip)
	for c in [[34.0, Ui.GOLD], [29.0, Ui.NIGHT]]:
		var ring := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in 28:
			pts.append(Vector2.from_angle(TAU * i / 28.0) * float(c[0]))
		ring.polygon = pts
		ring.color = c[1]
		guide.add_child(ring)
	guide_num = Ui.label(30, Ui.CREAM, 8)
	guide_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide_num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	guide_num.size = Vector2(60, 60)
	guide_num.position = Vector2(-30, -31)
	guide.add_child(guide_num)


## Seta em cima do próximo ponto e, se ele estiver fora da tela, o aviso na borda apontando para lá.
func _point_next() -> void:
	var nxt: int = map.next_phase()
	arrow.visible = nxt >= 0 and (near == null or int(near["id"]) != nxt)
	guide.visible = false
	if nxt < 0:
		return
	var to: Vector2 = pads[nxt]["at"]
	arrow.position = to + Vector2(0, -92.0 + 9.0 * sin(t * 4.0))
	(pads[nxt]["disc"] as Sprite2D).self_modulate = Color.WHITE * (1.12 + 0.14 * sin(t * 4.0))
	var stones: Array = trail.get(nxt, [])
	for i in stones.size():           # luz correndo pelas pedras até o ponto
		var w := pow(maxf(0.0, sin(t * 3.0 - i * 0.55)), 4.0)
		(stones[i] as Sprite2D).self_modulate = Color.WHITE * (1.0 + 0.5 * w)
	var view := get_viewport_rect().size
	var on := to - cam.round()
	if Rect2(Vector2(20, 70), view - Vector2(40, 90)).has_point(on):
		return
	guide.visible = true
	guide_num.text = str(nxt)
	var box := Rect2(Vector2(72, 130), view - Vector2(144, 360))      # longe da barra do topo e do cartão
	var from := pos + Vector2(0, -36) - cam.round()
	from = from.clamp(box.position, box.end)
	var d := from.direction_to(on)
	var k := INF
	if absf(d.x) > 0.001:
		k = minf(k, ((box.end.x if d.x > 0.0 else box.position.x) - from.x) / d.x)
	if absf(d.y) > 0.001:
		k = minf(k, ((box.end.y if d.y > 0.0 else box.position.y) - from.y) / d.y)
	guide.position = from + d * (k + 5.0 * sin(t * 5.0))
	guide_tip.rotation = d.angle()


func _thing(art: String, base: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = Art.tex(art)
	s.scale = Vector2.ONE * 3.0
	s.offset = Vector2(0, -s.texture.get_height() * 0.5)
	s.position = base * K
	things.add_child(s)
	return s


func _thorn_rect(k: int) -> Rect2:
	return Rect2((thorns[k] as Vector2) - Vector2(56, 40), Vector2(112, 40))


## Fecha um retângulo da máscara. r em pixels de terreno.png.
func _wall(r: Rect2) -> void:
	var f := K / CELL
	for y in range(int(r.position.y * f), int(ceil(r.end.y * f))):
		for x in range(int(r.position.x * f), int(ceil(r.end.x * f))):
			if x >= 0 and y >= 0 and x < walk.get_width() and y < walk.get_height():
				walk.set_pixel(x, y, Color.BLACK)


func _build_astar() -> void:
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, walk.get_width(), walk.get_height())
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for y in walk.get_height():
		for x in walk.get_width():
			if not free_at(Vector2(x + 0.5, y + 0.5) * CELL):
				astar.set_point_solid(Vector2i(x, y))


func _px_free(p: Vector2) -> bool:
	var x := int(p.x / CELL)
	var y := int(p.y / CELL)
	return x >= 0 and y >= 0 and x < walk.get_width() and y < walk.get_height() and walk.get_pixel(x, y).r > 0.5


## Os pés cabem aqui? (olha os dois lados do corpo, não só o centro)
func free_at(p: Vector2) -> bool:
	return _px_free(p) and _px_free(p + Vector2(-13, 0)) and _px_free(p + Vector2(13, 0))


func refresh() -> void:
	for id in flags:
		var f: Sprite2D = flags[id]
		f.visible = map.state.phase_unlocked(id)
		f.texture = Art.tex("ow_bandeira_ouro" if map.state.phase_done(id) else "ow_bandeira")
	var nxt: int = map.next_phase()
	for id in pads:
		var p: Dictionary = pads[id]
		var open: bool = map.state.phase_unlocked(id)
		var done: bool = map.state.phase_done(id)
		var disc: Sprite2D = p["disc"]
		disc.texture = Art.tex("ow_ponto_" + ("feito" if done else ("aberto" if open else "preso")))
		disc.self_modulate = Color.WHITE
		(p["num"] as Label).modulate = Color.WHITE if open else Color(0.62, 0.58, 0.75)
		var plate: PanelContainer = p["plate"]
		var tx: Label = plate.get_node("txt")
		tx.text = "Treino" if id == 0 else ("Fase %d · %s" % [id, Data.PHASES[id - 1]["name"]] if open else "Fase %d · bloqueada" % id)
		tx.add_theme_color_override("font_color", Ui.GOLD if id == nxt else (Ui.CREAM if open else Color("#a9a0c4")))
		(plate.get_theme_stylebox("panel") as StyleBoxFlat).border_color = Ui.GOLD if id == nxt else Ui.BRONZE
		plate.reset_size()
		plate.position = (p["at"] as Vector2) + Vector2(-plate.get_combined_minimum_size().x * 0.5, 50)
	for id in trail:
		for st in trail[id]:
			(st as Sprite2D).texture = Art.tex("ow_ponto_pedra_ouro" if map.state.phase_unlocked(id) else "ow_ponto_pedra")
			(st as Sprite2D).self_modulate = Color.WHITE


## Fase recém-liberada: os espinhos dela murcham na frente do jogador.
func wither(k: int) -> void:
	if not thorns.has(k) or bramble.has(k):
		return
	var s := _thing("ow_espinhos", thorns[k])
	var tw := s.create_tween()
	tw.tween_interval(1.0)
	tw.tween_callback(func(): Som.play("break", -6.0))
	tw.tween_property(s, "scale", Vector2(3.4, 0.2), 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 0.7)
	tw.tween_callback(s.queue_free)


func spot(id: int) -> Dictionary:
	return spots[id]


func place(id: int) -> void:
	pos = (spots[id]["door"] as Vector2) * K
	cam = _cam_goal()
	_apply(0.0)


func walk_to(id: int) -> void:
	var a := Vector2i(pos / CELL)
	var b := Vector2i((spots[id]["door"] as Vector2) * K / CELL)
	route = astar.get_point_path(a, b)
	if route.is_empty():
		print("MAPA sem caminho até ", id)


## Um quadro. dir = direção pedida (zero se um menu estiver aberto).
func step(delta: float, dir: Vector2) -> void:
	t += delta
	if not route.is_empty():
		var goal := (route[0] + Vector2(0.5, 0.5)) * CELL
		if pos.distance_to(goal) < SPEED * delta * 1.5:
			route.remove_at(0)
		dir = pos.direction_to(goal)
	var moved := false
	if dir.length() > 0.2:
		var v := dir.limit_length(1.0) * SPEED * delta
		var before := pos
		# desliza na borda: tenta inteiro, depois cada eixo, depois contorna a quina
		if free_at(pos + v):
			pos += v
		elif absf(v.x) > 0.01 and free_at(pos + Vector2(v.x, 0)):
			pos.x += v.x
		elif absf(v.y) > 0.01 and free_at(pos + Vector2(0, v.y)):
			pos.y += v.y
		else:
			for a in [0.6, -0.6, 1.1, -1.1]:
				var w: Vector2 = v.rotated(a) * 0.7
				if free_at(pos + w):
					pos += w
					break
		moved = pos.distance_to(before) > 0.2
		if absf(dir.x) > absf(dir.y) * 0.9:
			look = "side"
			flip = dir.x < 0.0
		else:
			look = "up" if dir.y < 0.0 else "down"
	if moved:
		walk_t += delta * 8.0
		if int(walk_t) != step_n:
			step_n = int(walk_t)
			if step_n % 2 == 0:
				Som.play("step", -12.0, 0.1)
				_puff()
	else:
		walk_t = 0.0
	_apply(delta)
	_find_near()


func _cam_goal() -> Vector2:
	var view := get_viewport_rect().size
	return (pos + Vector2(0, -30) - view * 0.5).clamp(Vector2.ZERO, WORLD - view)


func _apply(delta: float) -> void:
	cam = cam.lerp(_cam_goal(), 1.0 - exp(-6.0 * delta))
	layer.position = -cam.round()
	hero.position = pos
	var fr: Array = frames[look]
	hero_spr.texture = fr[int(walk_t) % fr.size()]
	hero_spr.flip_h = flip and look == "side"
	_point_next()


func _find_near() -> void:
	var best = null
	var bd := 105.0
	for s in spots:
		var d := pos.distance_to((s["door"] as Vector2) * K)
		if d < bd:
			bd = d
			best = s
	if best != near:
		near = best
		map.near_changed(near)
		if near != null:
			var l: Label = bubble.get_node("txt")
			l.text = "E · " + ("loja do Oráculo" if near["id"] == 5 else ("treinar" if near["id"] == 0 else "entrar"))
			bubble.reset_size()
	bubble.visible = near != null
	if near != null:
		bubble.position = pos + Vector2(-bubble.size.x * 0.5, -150 + 3.0 * sin(t * 4.0))


func _puff() -> void:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([Vector2(-5, 0), Vector2(0, -5), Vector2(5, 0), Vector2(0, 5)])
	p.color = Color("#e7d4ac", 0.6)
	p.position = pos + Vector2(randf_range(-8, 8), -2)
	things.add_child(p)
	var tw := p.create_tween()
	tw.set_parallel(true)
	tw.tween_property(p, "position:y", p.position.y - 14.0, 0.4)
	tw.tween_property(p, "scale", Vector2(1.8, 1.8), 0.4)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.chain().tween_callback(p.queue_free)
