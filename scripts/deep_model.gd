extends Node3D
## MODELO 3D DO HERÓI NA FASE DAS RAÍZES: cubinhos feitos das vistas do ChatGPT (art_src/zeus3d/make_voxel.py).
## O .glb tem um nó por parte do corpo, com o eixo na junta; aqui as poses são ângulos-alvo que o corpo persegue.
## Para dar modelo a outro herói basta existir assets/<heroi>_3d.glb com os mesmos nomes de partes.

const Fx = preload("res://scripts/fx.gd")
const SHADER := """shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float glow = 0.3;           // luz própria: o herói lê bem até na sombra das raízes
uniform float ghost = 0.0;
uniform float gone = 0.0;           // 0..1: some em blocos, de baixo para cima
varying vec3 lp;
float h(vec3 p) { return fract(sin(dot(p, vec3(12.98, 78.23, 37.71))) * 43758.5); }
void vertex() { lp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 b = floor(lp * 18.0);
	if (gone > 0.0 && h(b) < gone * 1.15) discard;
	vec3 c = COLOR.rgb * tint.rgb * 0.72;
	ALBEDO = c * (1.0 - ghost);
	EMISSION = mix(c * glow, tint.rgb * 0.9, ghost) + vec3(0.3, 1.0, 1.0) * step(h(b), gone * 1.15 + 0.12) * step(0.001, gone) * 1.4;
	if (ghost > 0.0 && mod(FRAGCOORD.x + FRAGCOORD.y, 4.0) > 1.0) discard;
}"""

var parts := {}
var mat: ShaderMaterial
var cur := {}                    # ângulos atuais
var yaw := 0.0
var run_t := 0.0
var die_t := -1.0
var base := {}


static func path_for(hero_id: String) -> String:
	return "res://assets/%s_3d.glb" % hero_id


func setup(hero_id: String) -> void:
	var scene: Node3D = (load(path_for(hero_id)) as PackedScene).instantiate()
	add_child(scene)
	mat = ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = SHADER
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		parts[String(n.name)] = n
		base[String(n.name)] = (n as Node3D).position
		(n as MeshInstance3D).material_override = mat


## Alvos em radianos. s* = balanço para a frente, a* = abertura do braço (0 = caído, 1.5 = em T), b* = cotovelo, k* = joelho.
func _pose(h, inp: Vector2) -> Dictionary:
	var p := {"lean": 0.0, "twist": 0.0, "roll": 0.0, "head": 0.0, "y": 0.0,
		"sl": 0.0, "sr": 0.0, "al": 0.22, "ar": 0.22, "bl": 0.35, "br": 0.35, "tl": 0.0, "tr": 0.0, "kl": 0.0, "kr": 0.0}
	var breath := sin(h.anim_t * 2.6)
	if die_t >= 0.0:
		if die_t < 0.3:            # golpe: arqueia para trás
			p.merge({"lean": -0.5, "head": -0.5, "al": 1.2, "ar": 1.2, "tl": 0.3, "kl": 0.4}, true)
		elif die_t < 0.8:          # joelhos no chão
			p.merge({"lean": 0.35, "head": 0.6, "y": -0.42, "tl": 0.1, "tr": 0.1, "kl": 1.6, "kr": 1.6, "sl": 0.2, "sr": 0.2}, true)
		else:                      # cai de frente
			p.merge({"lean": 1.45, "head": -0.2, "y": -0.5, "tl": -1.4, "tr": -1.4, "kl": 0.1, "kr": 0.25, "sl": 2.6, "sr": 2.3, "bl": 0.6, "br": 0.8}, true)
	elif h.stagger > 0.0:
		p.merge({"lean": -0.45, "head": -0.3, "al": 1.1, "ar": 1.1, "sl": 0.5, "sr": 0.5, "tl": 0.4, "kl": 0.5}, true)
	elif h.dash_t > 0.0:
		p.merge({"lean": 0.95, "head": -0.6, "sl": -1.3, "sr": -1.3, "bl": 0.1, "br": 0.1, "tl": 0.5, "kl": 1.0, "tr": -0.8, "kr": 0.4, "y": -0.06}, true)
	elif h.gliding:
		p.merge({"lean": 0.3, "head": -0.2, "al": 1.5 + 0.12 * breath, "ar": 1.5 + 0.12 * breath, "bl": 0.1, "br": 0.1, "roll": 0.08 * breath,
			"tl": -0.25, "tr": 0.1, "kl": 0.5, "kr": 0.3}, true)
	elif not h.is_on_floor() and not h.frozen:
		if h.velocity.y > 2.0:
			p.merge({"lean": 0.12, "sl": 2.5, "sr": 0.5, "bl": 0.4, "br": 0.9, "tl": 1.1, "kl": 1.3, "tr": -0.3, "kr": 0.5}, true)
		else:
			p.merge({"lean": 0.1, "al": 1.15, "ar": 1.15, "sl": 0.3, "sr": 0.3, "bl": 0.6, "br": 0.6, "tl": 0.5, "kl": 0.8, "tr": 0.1, "kr": 0.5}, true)
	elif inp.length() > 0.2 and not h.frozen:
		var s := sin(run_t)
		var c := cos(run_t)
		p.merge({"lean": 0.24, "twist": s * 0.22, "head": -0.12, "y": absf(c) * 0.09 - 0.03,
			"tl": s * 0.95, "tr": -s * 0.95, "kl": 0.25 + maxf(0.0, c) * 1.25, "kr": 0.25 + maxf(0.0, -c) * 1.25,
			"sl": -s * 1.05, "sr": s * 1.05, "bl": 1.25, "br": 1.25, "al": 0.18, "ar": 0.18}, true)
	else:
		p.merge({"y": breath * 0.012, "al": 0.2 + breath * 0.03, "ar": 0.2 + breath * 0.03, "head": breath * 0.03}, true)
	if h.atk_t > 0.0 and die_t < 0.0:      # soco giratório, um braço de cada vez
		var k: float = 1.0 - h.atk_t / 0.28
		var punch := smoothstep(0.0, 0.3, k)
		var side := "l" if h.atk_n == 1 else "r"
		var other := "r" if side == "l" else "l"
		p["twist"] = (-0.75 if side == "l" else 0.75) * lerpf(-0.6, 1.0, punch)
		p["lean"] = 0.22
		p["s" + side] = lerpf(-0.7, 1.55, punch)
		p["b" + side] = lerpf(1.9, 0.0, punch)
		p["s" + other] = -0.5
		p["b" + other] = 1.7
	return p


func animate(h, delta: float, inp: Vector2) -> void:
	if die_t >= 0.0:
		die_t += delta
	run_t += delta * 2.0 * Vector2(h.velocity.x, h.velocity.z).length() * 0.92
	yaw = lerp_angle(yaw, atan2(h.face.x, h.face.z), 1.0 - exp(-16.0 * delta))
	rotation.y = yaw
	var want := _pose(h, inp)
	var rate := 34.0 if h.atk_t > 0.0 or h.dash_t > 0.0 else (9.0 if die_t >= 0.0 else 20.0)
	for k in want:
		cur[k] = lerpf(float(cur.get(k, want[k])), float(want[k]), 1.0 - exp(-rate * delta))
	var torso := Basis(Vector3.UP, cur["twist"]) * Basis(Vector3.RIGHT, cur["lean"]) * Basis(Vector3.BACK, cur["roll"])
	for n in ["torso", "thigh_l", "thigh_r"]:
		(parts[n] as Node3D).position = base[n] + Vector3(0, cur["y"], 0)
	(parts["torso"] as Node3D).basis = torso
	(parts["head"] as Node3D).basis = Basis(Vector3.UP, -float(cur["twist"]) * 0.8) * Basis(Vector3.RIGHT, cur["head"])
	(parts["arm_l"] as Node3D).basis = Basis(Vector3.RIGHT, -float(cur["sl"])) * Basis(Vector3.BACK, float(cur["al"]) - PI * 0.5)
	(parts["arm_r"] as Node3D).basis = Basis(Vector3.RIGHT, -float(cur["sr"])) * Basis(Vector3.BACK, PI * 0.5 - float(cur["ar"]))
	(parts["fore_l"] as Node3D).basis = Basis(Vector3.UP, -float(cur["bl"]))
	(parts["fore_r"] as Node3D).basis = Basis(Vector3.UP, cur["br"])
	for s in ["l", "r"]:
		(parts["thigh_" + s] as Node3D).basis = Basis(Vector3.RIGHT, -float(cur["t" + s]))
		(parts["shin_" + s] as Node3D).basis = Basis(Vector3.RIGHT, cur["k" + s])
	scale = Vector3(1.0 + h.squash.x, 1.0 + h.squash.y, 1.0 + h.squash.x)
	mat.set_shader_parameter("tint", Color(1.0, 0.45, 0.45) if h.stagger > 0.0 else Color.WHITE)
	if die_t >= 0.0:
		mat.set_shader_parameter("gone", clampf((die_t - 1.25) / 0.9, 0.0, 1.0))
	visible = die_t >= 0.0 or h.iframes <= 0.0 or h.stagger > 0.0 or h.dash_t > 0.0 or int(h.anim_t * 18.0) % 2 == 0


func revive() -> void:
	die_t = -1.0
	mat.set_shader_parameter("gone", 0.0)


## Rastro do dash: uma cópia do corpo na pose do momento, só luz.
func ghost(parent: Node3D, color: Color) -> void:
	var g := Node3D.new()
	var m: ShaderMaterial = mat.duplicate()
	m.set_shader_parameter("ghost", 1.0)
	m.set_shader_parameter("tint", color)
	parent.add_child(g)
	for n in parts:
		var src: MeshInstance3D = parts[n]
		var c := MeshInstance3D.new()
		c.mesh = src.mesh
		c.material_override = m
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(c)
		c.global_transform = src.global_transform
	var tw := g.create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter("gone", v), 0.0, 1.0, 0.28)
	tw.tween_callback(g.queue_free)
