extends RefCounted
## MALHAS DA FASE 3D: ilhas de pedra, cogumelos, troncos e tentáculos, com textura de pixel art.
## Tudo é criado em código (sem arquivos .glb): lathe() gira um perfil, tube() segue uma linha de pontos.

const Art = preload("res://scripts/art.gd")

static var _shader: Shader
static var _tex := {}

## Pixel art em 3D: textura de cima (musgo) e dos lados (pedra), projetadas pela posição, com o mesmo tamanho de
## pixel dos sprites (18 por unidade). O musgo escorre pela beirada e a borda fica acesa: ajuda a ver onde pisar.
const CODE := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D top_tex : source_color, filter_nearest_mipmap, repeat_disable;
uniform sampler2D side_tex : source_color, filter_nearest_mipmap, repeat_disable;
uniform vec3 offset = vec3(0.0);
uniform float top_y = 0.0;
uniform float fringe = 0.5;
uniform vec4 rim : source_color = vec4(0.3, 0.95, 0.85, 1.0);
uniform float rim_energy = 0.35;
uniform vec4 tint : source_color = vec4(1.0);
uniform float glow = 0.0;
uniform vec4 alert : source_color = vec4(0.0);
varying vec3 lp;
varying vec3 ln;
vec2 mir(vec2 u) { return abs(fract(u * 0.5) * 2.0 - 1.0); }
float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 p = (lp + offset) * 0.1875;
	vec3 n = abs(ln);
	vec2 side_uv = n.x > n.z ? p.zy : p.xy;
	bool up = ln.y > 0.6;
	vec3 c = up ? texture(top_tex, mir(p.xz)).rgb : texture(side_tex, mir(side_uv)).rgb;
	float d = top_y - lp.y;
	float col = floor((n.x > n.z ? lp.z : lp.x) * 9.0);
	float hang = fringe * (0.35 + 0.9 * hash(col));
	if (!up && fringe > 0.0 && d < hang) c = texture(top_tex, mir(side_uv)).rgb * (1.05 - 0.5 * d / hang);
	ALBEDO = c * tint.rgb;
	EMISSION = c * glow + alert.rgb * alert.a;
	if (!up && fringe > 0.0 && d < 0.07 && d > -0.02) EMISSION += rim.rgb * rim_energy;
	ROUGHNESS = 0.95;
	SPECULAR = 0.08;
}
"""


## Textura com mipmaps (longe da câmera o pixel art não cintila).
static func mip(name: String) -> Texture2D:
	if not _tex.has(name):
		var img: Image = Art.tex(name).get_image()
		if img.is_compressed():
			img.decompress()
		img.generate_mipmaps()
		_tex[name] = ImageTexture.create_from_image(img)
	return _tex[name]


static func mat(top: String, side: String, top_y := 0.0, fringe := 0.5, offset := Vector3.ZERO) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("top_tex", mip(top))
	m.set_shader_parameter("side_tex", mip(side))
	m.set_shader_parameter("top_y", top_y)
	m.set_shader_parameter("fringe", fringe)
	m.set_shader_parameter("offset", offset)
	return m


## Triângulo de face reta virado para `out`.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 0.0000001:
		return
	if n.dot(out) < 0.0:
		var x := b
		b = c
		c = x
		n = -n
	n = n.normalized()
	for v in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(v)


static func rings_mesh(rings: Array, center_of: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in rings.size() - 1:
		var a: PackedVector3Array = rings[k]
		var b: PackedVector3Array = rings[k + 1]
		var n := a.size()
		var mid: Vector3 = center_of.call(k)
		for i in n:
			var j := (i + 1) % n
			var out := (a[i] + a[j] + b[i] + b[j]) * 0.25 - mid
			_tri(st, a[i], a[j], b[i], out)
			_tri(st, a[j], b[j], b[i], out)
	return st.commit()


## Gira o perfil (x = raio, y = altura) em volta do eixo Y; `jitter` deixa a borda irregular como rocha.
## Devolve {"mesh", "rings"}; os anéis servem também para a colisão.
static func lathe(profile: Array, sides: int, jitter := 0.0, seed_n := 1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	var wob: Array = []
	for i in sides:
		wob.append(1.0 + rng.randf_range(-jitter, jitter))
	var rings: Array = []
	var top := -INF
	var bottom := INF
	for p in profile:
		top = maxf(top, p.y)
		bottom = minf(bottom, p.y)
		var ring := PackedVector3Array()
		for i in sides:
			var a := TAU * i / sides
			var deep := clampf(-p.y / 2.0, 0.0, 1.0) * jitter
			var r: float = p.x * float(wob[i]) * (1.0 + rng.randf_range(-deep, deep))
			ring.append(Vector3(cos(a) * r, p.y, sin(a) * r))
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in rings.size() - 1:
		var a: PackedVector3Array = rings[k]
		var b: PackedVector3Array = rings[k + 1]
		var pa: Vector2 = profile[k]
		var pb: Vector2 = profile[k + 1]
		for i in sides:
			var j := (i + 1) % sides
			var rad := (a[i] + a[j] + b[i] + b[j]) * 0.25
			rad.y = 0.0
			rad = rad.normalized()
			var out := rad * (pa.y - pb.y) + Vector3.UP * (pb.x - pa.x)      # normal do perfil
			_tri(st, a[i], a[j], b[i], out)
			_tri(st, a[j], b[j], b[i], out)
	return {"mesh": st.commit(), "rings": rings}


## Tubo (raiz, cipó, tentáculo) que segue os pontos, com raio próprio em cada um.
static func tube(points: Array, radii: Array, sides := 7) -> ArrayMesh:
	var rings: Array = []
	var ref := Vector3(0.13, 0.2, 0.97).normalized()
	for i in points.size():
		var d: Vector3 = points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		d = d.normalized() if d.length() > 0.001 else Vector3.UP
		var x := d.cross(ref)
		if x.length() < 0.05:
			x = d.cross(Vector3.RIGHT)
		x = x.normalized()
		var y := d.cross(x)
		var ring := PackedVector3Array()
		for s in sides:
			var a := TAU * s / sides
			ring.append(points[i] + (x * cos(a) + y * sin(a)) * float(radii[i]))
		rings.append(ring)
	return rings_mesh(rings, func(k): return (points[k] + points[k + 1]) * 0.5)


## Curva suave (Catmull-Rom) passando pelos pontos.
static func smooth(ctrl: Array, count: int) -> Array:
	var out: Array = []
	var n := ctrl.size() - 1
	for i in count:
		var u := float(i) / (count - 1) * n
		var k := mini(int(u), n - 1)
		var a: Vector3 = ctrl[maxi(k - 1, 0)]
		var d: Vector3 = ctrl[mini(k + 2, n)]
		out.append((ctrl[k] as Vector3).cubic_interpolate(ctrl[k + 1], a, d, u - k))
	return out


static func instance(mesh: Mesh, material: Material, shadow := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
