extends RefCounted
## EFEITOS: brilho aditivo em HDR (vira bloom), faíscas, arcos de golpe, números de dano, flashes de luz.

static var _glow_shader: Shader
static var _glow_bb_shader: Shader

const GLOW_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float energy = 3.0;
uniform float fade = 1.0;
void fragment() {
	ALBEDO = tint.rgb * COLOR.rgb * energy;
	ALPHA = clamp(tint.a * COLOR.a * fade, 0.0, 1.0);
}
"""

## Igual, mas sempre de frente para a câmera (billboard) e com borda suave redonda.
const GLOW_BB_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float energy = 3.0;
uniform float fade = 1.0;
void vertex() {
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sc.x, INV_VIEW_MATRIX[1] * sc.y, INV_VIEW_MATRIX[2] * sc.z, MODEL_MATRIX[3]);
}
void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float m = clamp(1.0 - d, 0.0, 1.0);
	m = m * m;
	ALBEDO = tint.rgb * COLOR.rgb * energy;
	ALPHA = clamp(tint.a * COLOR.a * m * fade, 0.0, 1.0);
}
"""


static func glow_mat(color: Color, energy := 3.0, billboard := false) -> ShaderMaterial:
	if _glow_shader == null:
		_glow_shader = Shader.new()
		_glow_shader.code = GLOW_CODE
		_glow_bb_shader = Shader.new()
		_glow_bb_shader.code = GLOW_BB_CODE
	var m := ShaderMaterial.new()
	m.shader = _glow_bb_shader if billboard else _glow_shader
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("energy", energy)
	m.set_shader_parameter("fade", 1.0)
	return m


static func _fade_ramp() -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	return gt


## Partículas contínuas (brasas de tocha, poeira no ar).
static func embers(color: Color, amount: int, extents: Vector3, lifetime: float, speed := 0.9, energy := 3.0) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = lifetime
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 30.0
	pm.initial_velocity_min = speed * 0.5
	pm.initial_velocity_max = speed
	pm.gravity = Vector3(0, 0.4, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	pm.color_ramp = _fade_ramp()
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	q.material = glow_mat(color, energy, true)
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Explosão única de faíscas (some sozinha).
static func burst(parent: Node3D, pos: Vector3, color: Color, amount: int, speed: float, life: float) -> void:
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = life
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = speed * 0.35
	pm.initial_velocity_max = speed
	pm.gravity = Vector3(0, -9.0, 0)
	pm.damping_min = 2.0
	pm.damping_max = 4.0
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	pm.color_ramp = _fade_ramp()
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.11, 0.11)
	q.material = glow_mat(color, 4.0, true)
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	parent.add_child(p)
	p.emitting = true
	parent.get_tree().create_timer(life + 0.6).timeout.connect(p.queue_free)


## Luz que acende e apaga rápido (impactos, raios).
static func flash_light(parent: Node3D, pos: Vector3, color: Color, energy: float, light_range: float, duration: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.position = pos
	parent.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, duration)
	tw.tween_callback(l.queue_free)


## Número de dano que salta e some (como no print de referência).
static func damage_number(parent: Node3D, pos: Vector3, text: String, color: Color, big := false) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 72 if big else 54
	l.outline_size = 16
	l.pixel_size = 0.0065
	l.modulate = color
	l.outline_modulate = Color(0.12, 0.04, 0.16)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 10
	l.outline_render_priority = 9
	l.position = pos + Vector3(randf_range(-0.3, 0.3), 0.0, 0.0)
	l.scale = Vector3.ONE * 1.7
	parent.add_child(l)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y + 1.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.25).set_delay(0.5)
	tw.tween_property(l, "outline_modulate:a", 0.0, 0.25).set_delay(0.5)
	tw.chain().tween_callback(l.queue_free)


## Arco de golpe (meia-lua) afinando nas pontas; alpha cresce na borda que lidera o golpe.
static func arc_mesh(r_in: float, r_out: float, a0: float, a1: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var u0 := float(i) / segs
		var u1 := float(i + 1) / segs
		var t0 := lerpf(a0, a1, u0)
		var t1 := lerpf(a0, a1, u1)
		var in0 := r_out - (r_out - r_in) * sin(PI * u0)
		var in1 := r_out - (r_out - r_in) * sin(PI * u1)
		var c0 := Color(1, 1, 1, 0.15 + 0.85 * u0)
		var c1 := Color(1, 1, 1, 0.15 + 0.85 * u1)
		var o0 := Vector3(cos(t0), sin(t0), 0) * r_out
		var o1 := Vector3(cos(t1), sin(t1), 0) * r_out
		var i0 := Vector3(cos(t0), sin(t0), 0) * in0
		var i1 := Vector3(cos(t1), sin(t1), 0) * in1
		st.set_color(c0)
		st.add_vertex(i0)
		st.set_color(c0)
		st.add_vertex(o0)
		st.set_color(c1)
		st.add_vertex(o1)
		st.set_color(c0)
		st.add_vertex(i0)
		st.set_color(c1)
		st.add_vertex(o1)
		st.set_color(c1)
		st.add_vertex(i1)
	return st.commit()


## EXPLOSÃO EM PIXELS: cada pixel visível do sprite vira um cubinho da mesma cor que voa, cai e some.
## Usa um MultiMesh (um único objeto para centenas de pixels) e uma tween que calcula as posições.
## rise: em vez de voar e cair, os pixels sobem devagar em espiral, como brasas.
static func pixel_explode(parent: Node3D, sprite: Sprite3D, flipped: bool, life := 1.6, rise := false) -> void:
	var tex: Texture2D = sprite.texture
	if tex == null:
		return
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var px: float = sprite.pixel_size
	var w := img.get_width()
	var h := img.get_height()
	var origin: Vector3 = sprite.global_position
	var center := origin
	var starts: Array = []
	var vels: Array = []
	var cols: Array = []
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var lx := (float(x) - w * 0.5 + 0.5) * px * (-1.0 if flipped else 1.0)
			var ly := (h * 0.5 - float(y) - 0.5) * px
			var p := origin + Vector3(lx, ly, 0.0)
			var out := Vector3(lx, ly + 0.25, 0.0)
			if out.length() < 0.01:
				out = Vector3.UP
			var v := out.normalized() * randf_range(2.0, 7.5) + Vector3(randf_range(-1.0, 1.0), randf_range(2.0, 6.0), randf_range(-0.8, 1.2))
			if rise:
				v = Vector3(randf_range(-0.5, 0.5), randf_range(0.7, 2.6), randf_range(-0.2, 0.4))
			starts.append(p)
			vels.append(v)
			cols.append(c)
	if starts.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE * px * 1.35
	mm.mesh = box
	mm.instance_count = starts.size()
	for i in starts.size():
		mm.set_instance_transform(i, Transform3D(Basis(), starts[i]))
		mm.set_instance_color(i, cols[i])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.82, 0.82, 0.82)   # abaixo do limiar do bloom: as cores do sprite aparecem
	box.material = mat
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	var floor_y := center.y - h * 0.5 * px - 0.02
	var tw := node.create_tween()
	tw.tween_method(func(t: float):
		var s := clampf(1.0 - maxf(0.0, t - life * 0.55) / (life * 0.45), 0.0, 1.0)
		var b := Basis().scaled(Vector3.ONE * s)
		for i in starts.size():
			var v: Vector3 = vels[i]
			var p: Vector3 = starts[i] + v * t + (Vector3(sin(t * 3.0 + i * 0.7) * 0.18 * t, 0.5 * t * t, 0) if rise else Vector3(0, -22.0, 0) * (0.5 * t * t))
			if p.y < floor_y:
				p.y = floor_y      # os pixels "assentam" no chão em vez de atravessá-lo
			var spin := Basis(Vector3(0.3, 1, 0.2).normalized(), t * (6.0 + float(i % 7)))
			mm.set_instance_transform(i, Transform3D(spin * b, p))
		, 0.0, life, life)
	tw.tween_callback(node.queue_free)
	if not rise:
		burst(parent, center, Color(1, 0.9, 0.7), 14, 4.0, 0.35)


## Coluna de luz que sobe do chão e some (a alma do herói indo embora).
static func light_shaft(parent: Node3D, at: Vector3, color: Color, life := 1.6, yaw := 0.0) -> void:
	for i in 2:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.9 - i * 1.1, 9.0)
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = "shader_type spatial;\nrender_mode unshaded, blend_add, shadows_disabled, cull_disabled, depth_draw_never;\nuniform vec4 col : source_color;\nuniform float k = 0.0;\nvoid fragment(){ float x = floor(UV.x * 16.0) / 16.0 + 0.03; float e = 1.0 - abs(x - 0.5) * 2.0; ALBEDO = col.rgb * e * (0.25 + 0.75 * UV.y) * k; }"
		m.set_shader_parameter("col", color.lerp(Color.WHITE, i * 0.5))
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.rotation.y = yaw
		mi.position = at + Vector3(0, 4.5, 0) + Vector3(sin(yaw), 0, cos(yaw)) * (-0.12 - 0.02 * i)
		parent.add_child(mi)
		var tw := mi.create_tween()
		tw.tween_method(func(v: float): m.set_shader_parameter("k", v), 0.0, 0.55, life * 0.3)
		tw.tween_method(func(v: float): m.set_shader_parameter("k", v), 0.55, 0.0, life * 0.7)
		tw.tween_callback(mi.queue_free)



## Poeira de pulo/queda: tufos que se espalham para os lados, rente ao chão, e somem (não brilham).
static func dust(parent: Node3D, pos: Vector3, amount: int, speed: float, color := Color("#d9c7a0"), up := 0.35) -> void:
	for side in [-1.0, 1.0]:
		var p := GPUParticles3D.new()
		p.one_shot = true
		p.explosiveness = 0.9
		p.amount = maxi(2, amount / 2)
		p.lifetime = 0.55
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(side, up, 0)
		pm.spread = 28.0
		pm.initial_velocity_min = speed * 0.4
		pm.initial_velocity_max = speed
		pm.gravity = Vector3(0, 1.2, 0)
		pm.damping_min = 5.0
		pm.damping_max = 8.0
		pm.scale_min = 0.7
		pm.scale_max = 1.6
		var curve := Curve.new()
		curve.add_point(Vector2(0, 0.6))
		curve.add_point(Vector2(0.3, 1.0))
		curve.add_point(Vector2(1, 0.0))
		var ct := CurveTexture.new()
		ct.curve = curve
		pm.scale_curve = ct
		pm.color_ramp = _fade_ramp()
		p.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2(0.22, 0.22)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.albedo_color = color
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		q.material = m
		p.draw_pass_1 = q
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.position = pos
		parent.add_child(p)
		p.emitting = true
		parent.get_tree().create_timer(1.2).timeout.connect(p.queue_free)
