extends Node3D
## CURVAS EM L. A fase é uma faixa reta para a física (x cresce, z = 0), mas o cenário é DOBRADO 90° em cada esquina:
## cada trecho entre duas esquinas é um nó próprio, e perto da esquina o mundo inteiro gira em volta dela junto com o herói.
## O trecho onde o herói está fica sempre alinhado com a física; os vizinhos aparecem entrando para o fundo da tela.
##   Quem cria objetos de cenário não precisa saber disso: main.gd monta tudo reto e chama fold_level() no fim.
##   Quem cria algo durante o jogo que fica parado no chão (gotas, cacos) chama place(nó).

const Art = preload("res://scripts/art.gd")

const TURN := 5.0              # metade do trecho em que o mundo gira (colunas antes e depois da esquina)
const FRONT := 1.5             # frente do chão (z): onde as duas faixas se encontram
const BACK := 2.5              # fundo do chão

var game
var corners: Array = []        # x de cada esquina
var arms: Array = []           # um Node3D por trecho
var actors: Array = []         # vilões: {"node", "fold"} (o corpo físico fica reto, o visual acompanha a dobra)
var angle := 0.0               # giro total do mundo até aqui (rad)
var sky: MeshInstance3D
var sky_mat: StandardMaterial3D


func setup(g, xs: Array) -> void:
	game = g
	corners = xs
	for i in xs.size() + 1:
		var n := Node3D.new()
		n.name = "Trecho%d" % i
		add_child(n)
		arms.append(n)


func arm_of(x: float) -> int:
	var k := 0
	for c in corners:
		if x >= c:
			k += 1
	return k


## Perto de uma esquina? (nada de enfeite nem vilão nascendo onde o mundo gira)
func near_corner(x: float, margin := TURN + 1.0) -> bool:
	for c in corners:
		if absf(x - c) < margin:
			return true
	return false


## Divide um trecho visual [x0, x1] nas esquinas. cut0/cut1: quanto a faixa da esquerda passa da esquina e onde a da direita começa.
func split(x0: float, x1: float, cut0 := FRONT, cut1 := BACK) -> Array:
	var out: Array = []
	var a := x0
	for c in corners:
		if a < c and x1 > c:
			out.append(Vector2(a, c + cut0))
			a = c + cut1
	if x1 > a:
		out.append(Vector2(a, x1))
	return out


## Passa os visuais para o trecho certo. Corpos de física e nós marcados com "reto" ficam onde estão.
func fold_level(root: Node3D) -> void:
	for n in root.get_children():
		if n is Node3D and not n is CollisionObject3D and n != self and not n.has_meta("reto"):
			place(n)
	_make_sky()
	_apply(true)


func place(n: Node3D) -> void:
	var x: float = n.get_meta("fold_x", n.position.x)
	n.reparent(arms[arm_of(x)], false)
	if n is Sprite3D and not corners.is_empty():
		(n as Sprite3D).billboard = BaseMaterial3D.BILLBOARD_FIXED_Y      # enfeite de papel: sempre de frente


## Vilão: o visual vai para um nó que pode ser dobrado sem mexer no corpo físico.
func adopt(e: Node3D) -> void:
	if corners.is_empty():
		return
	var f := Node3D.new()
	f.name = "Dobra"
	for ch in e.get_children():
		if ch is Node3D and not ch is CollisionShape3D:
			ch.reparent(f, false)
	e.add_child(f)
	actors.append({"node": e, "fold": f})


# ---------------------------------------------------------------- Giro

## Transformação do trecho k vista do herói em x.
func _arm_transform(k: int, px: float) -> Transform3D:
	var here := arm_of(px)
	# giro dentro da esquina: 0 no começo da curva, 90° no fim (a metade do caminho é a própria esquina)
	var t := Transform3D.IDENTITY
	for i in corners.size():
		var u := smoothstep(-TURN, TURN, px - float(corners[i])) * PI * 0.5
		if k > i:
			t = t * _about(corners[i], PI * 0.5 - u)
		else:
			t = _about(corners[i], -u) * t if i >= here - 1 and u > 0.0 else t
	return t


static func _about(x: float, a: float) -> Transform3D:
	var o := Vector3(x, 0, 0)
	var b := Basis(Vector3.UP, a)
	return Transform3D(b, o - b * o)


func _apply(force := false) -> void:
	if game.player == null:
		return
	var px: float = game.player.global_position.x
	angle = 0.0
	for c in corners:
		angle += smoothstep(-TURN, TURN, px - float(c)) * PI * 0.5
	if corners.is_empty():
		return
	var here := arm_of(px)
	for k in arms.size():
		var arm: Node3D = arms[k]
		arm.visible = absi(k - here) <= 1
		if arm.visible:
			arm.transform = _arm_transform(k, px)
	for a in actors.duplicate():
		var e = a["node"]
		if not is_instance_valid(e):
			actors.erase(a)
			continue
		var f: Node3D = a["fold"]
		var k := arm_of(e.global_position.x)
		f.visible = absi(k - here) <= 1
		if not f.visible:
			continue
		# quem está colado no herói fica reto com ele: a luta na esquina continua legível
		var tr: Transform3D = arms[k].transform
		var w := smoothstep(2.5, 7.0, absf(e.global_position.x - px))
		var at := (tr * (e.global_position as Vector3)).lerp(e.global_position, 1.0 - w)
		f.global_transform = Transform3D(Basis.IDENTITY, at)


func _process(_delta: float) -> void:
	_apply()
	if sky != null and game.camera != null:
		var cam: Camera3D = game.camera
		sky.global_transform = Transform3D(cam.global_basis, cam.global_position - cam.global_basis.z * 120.0)
		sky_mat.uv1_offset.x = angle * 0.16 + game.cam_focus.x * 0.0008


## Paisagem distante que aparece depois da quina do prédio; desliza quando o mundo gira.
func _make_sky() -> void:
	var tex: String = game.Data.VISTAS.get(game.Data.CURRENT_CHAPTER, "vista_brasil")
	if corners.is_empty() or not ResourceLoader.exists("res://assets/%s.png" % tex):
		return
	sky = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(150.0, 84.0)
	sky.mesh = q
	sky_mat = StandardMaterial3D.new()
	sky_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky_mat.albedo_texture = Art.tex(tex)
	sky_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sky_mat.disable_fog = true
	sky_mat.uv1_scale = Vector3(0.75, 0.75, 1)
	sky_mat.uv1_offset = Vector3(0, 0.12, 0)
	sky.material_override = sky_mat
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)
