extends Node3D
## TENTÁCULO 3D da sombra: um tubo que se dobra por pontos de controle, com ventosas acesas do lado de dentro.
## Usado na cena em que ele puxa o herói pelo portal (main.gd) e nas pontes da fase 3D (deep.gd).

const DM = preload("res://scripts/deep_mesh.gd")
const Fx = preload("res://scripts/fx.gd")

const SEGS := 22
var thick := 0.55
var tip := 0.16                   # grossura da ponta em relação à base
var body: MeshInstance3D
var material: ShaderMaterial
var suckers: Array = []


func _ready() -> void:
	material = DM.mat("deep_skin", "deep_skin", 0.0, 0.0)
	material.set_shader_parameter("glow", 0.35)
	body = DM.instance(null, material)
	add_child(body)
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 0.6
	sm.radial_segments = 6
	sm.rings = 3
	for i in 12:
		var s := DM.instance(sm, Fx.glow_mat(Color("#6ff0e0"), 0.9), false)
		add_child(s)
		suckers.append(s)


## ctrl: pontos (locais) da base à ponta; inner: lado das ventosas.
func bend(ctrl: Array, inner: Vector3) -> void:
	var pts := DM.smooth(ctrl, SEGS)
	var radii: Array = []
	for i in SEGS:
		radii.append(thick * lerpf(1.0, tip, pow(float(i) / (SEGS - 1), 1.3)))
	body.mesh = DM.tube(pts, radii, 8)
	for i in suckers.size():
		var k := 7 + i
		var d: Vector3 = (pts[mini(k + 1, SEGS - 1)] - pts[k - 1]).normalized()
		var side := inner - d * inner.dot(d)
		side = side.normalized() if side.length() > 0.05 else Vector3.UP
		var s: Node3D = suckers[i]
		s.position = pts[k] + side * float(radii[k]) * 0.92
		s.scale = Vector3.ONE * float(radii[k]) * 0.62


func alert(v: float) -> void:
	material.set_shader_parameter("alert", Color(1.0, 0.15, 0.3, v))
