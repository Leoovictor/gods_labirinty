extends RefCounted
## ARTES DO PROJETO (copiadas de MyApp/Assets.xcassets do jogo em Swift).
## Os sprites usam 18 px por unidade do mundo; os pés ficam na última linha do quadro.

const PX := 1.0 / 18.0

static var _cache := {}


static func tex(name: String) -> Texture2D:
	if not _cache.has(name):
		_cache[name] = load("res://assets/%s.png" % name)
	return _cache[name]


## Quadros numerados: prefixo_01.png ... prefixo_04.png
static func frames(prefix: String, count := 4) -> Array:
	var out: Array = []
	for i in count:
		out.append(tex("%s_%02d" % [prefix, i + 1]))
	return out


## Como frames(), mas devolve [] se a arte não existir (para heróis sem alguma animação).
static func frames_opt(prefix: String, count := 4) -> Array:
	if not ResourceLoader.exists("res://assets/%s_01.png" % prefix):
		return []
	return frames(prefix, count)


## Sprite 3D de pixel art com os pés na origem.
static func sprite(texture: Texture2D, scale := 1.0, shaded := true) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = texture
	s.pixel_size = PX * scale
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.shaded = shaded
	s.double_sided = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.position.y = texture.get_height() * 0.5 * PX * scale
	return s
