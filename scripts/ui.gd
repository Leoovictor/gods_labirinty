extends RefCounted
## Peças de interface compartilhadas pelas telas 2D (inicial, mapa, diálogo): paleta, textos, painéis, transição.

const GOLD := Color("#f4b537")
const CREAM := Color("#fff1ce")
const INDIGO := Color("#101633")
const NIGHT := Color("#191f42")
const BRONZE := Color("#a46a36")
const TURQUOISE := Color("#44e6de")
const VIOLET := Color("#7956c7")


static func label(size: int, color: Color, outline := 6) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.1))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func panel(bg: Color, border: Color, width := 3) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(16)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Quadro de pausa com a moldura dourada (arte do ChatGPT, art_src/pausa), no centro da tela. A arte é mostrada em 2x.
static func pause_panel() -> PanelContainer:
	var tex: Texture2D = load("res://assets/pause_frame.png")
	var p := PanelContainer.new()
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.content_margin_left = 44
	sb.content_margin_right = 44
	sb.content_margin_top = 76          # abaixo da medalha
	sb.content_margin_bottom = 40
	p.add_theme_stylebox_override("panel", sb)
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.z_index = 50                      # por cima das dicas e avisos
	var half := tex.get_size()
	place(p, 0.5, 0.5, -half.x, -half.y, half.x, half.y)
	return p


## Ancora o controle num ponto (ax, ay de 0 a 1) da tela e define a caixa em pixels a partir dele.
static func place(c: Control, ax: float, ay: float, l: float, t: float, r: float, b: float) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = l
	c.offset_top = t
	c.offset_right = r
	c.offset_bottom = b


static func pixel_rect(tex: Texture2D) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func vignette(strength := 0.8) -> TextureRect:
	var vig := TextureRect.new()
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.02, 0.01, 0.05, 0.15), Color(0.02, 0.01, 0.05, strength)])
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.1, 0.5)
	gt.width = 256
	gt.height = 256
	vig.texture = gt
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return vig


## Brasas/poeira subindo devagar pela tela.
static func embers(color: Color, amount: int) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(700, 20)
	p.position = Vector2(640, 760)
	p.direction = Vector2(0, -1)
	p.spread = 25.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 80.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.color = color
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	p.color_ramp = ramp
	return p


## Escurece a tela e troca de cena.
static func fade_to(from: Node, scene: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	from.add_child(layer)
	var black := ColorRect.new()
	black.color = Color(0.02, 0.01, 0.05, 0.0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	var tw := black.create_tween()
	tw.tween_property(black, "color:a", 1.0, 0.35)
	tw.tween_callback(func(): from.get_tree().change_scene_to_file(scene))



## Placa de capítulo (arte do ChatGPT, art_src/logo/chapter_sheet) com o título escrito por cima.
## ch: um item de Data.CHAPTERS. width: largura em px; a altura segue a arte.
static func chapter_plaque(ch: Dictionary, width := 460.0) -> Control:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art_path := "res://assets/%s.png" % ch["art"]
	var tex: Texture2D = load(art_path) if ResourceLoader.exists(art_path) else null
	var h := width * 0.18 if tex == null else width * tex.get_height() / tex.get_width()
	root.custom_minimum_size = Vector2(width, h)
	root.size = Vector2(width, h)
	if tex != null:
		var t := TextureRect.new()
		t.texture = tex
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(t)
	var l := label(int(round(width * 0.041)), Color(ch["color"]), 6)
	l.text = ch["title"]
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.anchor_left = 0.21          # painel escuro da arte: entre a medalha (esquerda) e o enfeite (direita)
	l.anchor_right = 0.86
	l.anchor_top = 0.22
	l.anchor_bottom = 0.78
	root.add_child(l)
	return root
