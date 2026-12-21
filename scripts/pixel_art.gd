extends RefCounted
## PIXEL ART GERADA POR CÓDIGO (placeholders originais).
## Cada sprite é desenhado como texto: cada caractere é um pixel, a paleta diz a cor.
## Troque por PNGs de verdade depois (mesmo tamanho: 1 unidade do mundo = 16 px).

static var _cache := {}


static func _tex(rows: Array, pal: Dictionary) -> ImageTexture:
	var h := rows.size()
	var w := 0
	for r in rows:
		w = maxi(w, String(r).length())
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		var row: String = rows[y]
		for x in row.length():
			var ch := row[x]
			if pal.has(ch):
				img.set_pixel(x, y, pal[ch])
	return ImageTexture.create_from_image(img)


# ---------------------------------------------------------------- Zeus

static func _zeus_pal() -> Dictionary:
	return {
		"k": Color("#1a1430"), "w": Color("#f4f1ea"), "g": Color("#b9b4c8"),
		"y": Color("#f4b537"), "s": Color("#e8b48a"), "S": Color("#b97a5a"),
		"e": Color("#101633"), "i": Color("#e7d4ac"), "I": Color("#a8916a"),
		"b": Color("#a46a36"), "t": Color("#44e6de"), "T": Color("#d6fffb"),
		"l": Color("#6b4423"),
	}


## frame 0 = parado, 1 = passo (corrida / ar).
static func zeus(frame: int) -> ImageTexture:
	var key := "zeus%d" % frame
	if _cache.has(key):
		return _cache[key]
	var top := [
		"......kkkk......",
		"....kkyyyykk....",
		"...kywwwwwwyk...",
		"...kwwwwwssek...",
		"..kgwwwssssSk...",
		"..kgwwwwsssk....",
		"..kgwwwwwwwk....",
		"..kggwwwwwgk....",
		".kkigggwwgik....",
		"kiiiiiggiiiik...",
		"kiIiiiiiiiibsk..",
		"kIkiiiiiiiikssk.",
		"ksbkiiiiiiiktTk.",
		"ksskbbbbbbbbkTt.",
		".kkiiiiiiiiikTk.",
		"..kiiiIiiiiik...",
		"..kiiiIIiiiik...",
	]
	var legs: Array
	if frame == 0:
		legs = [
			"..kiiIIkIiiik...",
			"..kIIIk.kIIIk...",
			"...kssk..kssk...",
			"...kssk..kssk...",
			"...kSSk..kSSk...",
			"..kllllk.kllllk.",
			"..kkkkk..kkkkk..",
		]
	else:
		legs = [
			"..kiiIIIiiiik...",
			".kIIIk...kIIIk..",
			".kssk.....kssk..",
			"kssk.......kssk.",
			"kSSk.......kSSk.",
			"klllk.......kllk",
			"kkkk........kkkk",
		]
	var tex := _tex(top + legs, _zeus_pal())
	_cache[key] = tex
	return tex


# ---------------------------------------------------------------- Xangô

static func xango() -> ImageTexture:
	if _cache.has("xango"):
		return _cache["xango"]
	var pal := {
		"k": Color("#1a1018"), "d": Color("#6b3a26"), "D": Color("#432116"),
		"r": Color("#d0402f"), "R": Color("#7d1f1a"), "w": Color("#f4f1ea"),
		"y": Color("#f4b537"),
	}
	var rows := [
		".....kyyyk......",
		"....kyryryk.....",
		"....kyyyyyk.....",
		"....kddddwk.....",
		"....kdddddk.....",
		"....kDdddDk.....",
		".....kdddk......",
		"...krrwwwrrk....",
		"..krrrwwwrrrk...",
		"..kdrrwwwrrdk.yk",
		"..kdrrrwrrrdkyyy",
		"..kdkrrrrrkdk.yk",
		"..kdkyyyyykddkk.",
		"...kkrrrrrkkdk..",
		"...kwrwrwrwk....",
		"...kwrwrwrwk....",
		"...krwrwrwrk....",
		"...kRRRkRRRk....",
		"....kdk.kdk.....",
		"....kdk.kdk.....",
		"....kDk.kDk.....",
		"...kyyk.kyyk....",
		"...kkkk.kkkk....",
	]
	var tex := _tex(rows, pal)
	_cache["xango"] = tex
	return tex


# ---------------------------------------------------------------- Inimigos da sombra

static func brute() -> ImageTexture:
	if _cache.has("brute"):
		return _cache["brute"]
	var pal := {
		"k": Color("#0d0a1a"), "v": Color("#4a3378"), "V": Color("#2e1f52"),
		"p": Color("#7956c7"), "e": Color("#ff5a5a"), "c": Color("#c9b6ff"),
		"m": Color("#1a0f2e"),
	}
	var rows := [
		".....kk......kk.....",
		"....kpvk....kvpk....",
		"....kvvkkkkkkvvk....",
		"...kvvvvvvvvvvvvk...",
		"..kvvpvvvvvvvvpvvk..",
		"..kvveevvvvvveevvk..",
		"..kvvvvvvvvvvvvvvk..",
		"..kvvmcmcmcmcmvvvk..",
		".kVvvmmmmmmmmmvvvVk.",
		"kVVvvvvvvvvvvvvvvVVk",
		"kVvpvvvvvvvvvvvvpvVk",
		"kcVvvvvVVVVVVvvvvVck",
		"kccVvvvvvvvvvvvvVcck",
		".kkVvvvvvvvvvvvvVkk.",
		"...kVvvvvvvvvvvVk...",
		"...kVVvvvkkvvvVVk...",
		"...kVVvvk..kvvVVk...",
		"..kcVVVk....kVVVck..",
		"..kcccck....kcccck..",
		"..kkkkk......kkkkk..",
	]
	var tex := _tex(rows, pal)
	_cache["brute"] = tex
	return tex


static func obsessor() -> ImageTexture:
	if _cache.has("obsessor"):
		return _cache["obsessor"]
	var pal := {
		"k": Color("#120c24"), "p": Color("#7956c7"), "P": Color("#b89cff"),
		"w": Color("#efe8ff"), "e": Color("#ff5a5a"),
	}
	var rows := [
		"....kkkkkk....",
		"..kkPPPPPPkk..",
		".kPPwwPPwwPPk.",
		"kPPweePPeewPPk",
		"kPPPwwPPwwPPPk",
		"kpPPPPPPPPPPpk",
		"kppPPkkkkPPppk",
		".kppPPPPPPppk.",
		".kpppppppppk..",
		"..kppkppkpk...",
		"..kpk.kpk.kk..",
		"...k...k......",
	]
	var tex := _tex(rows, pal)
	_cache["obsessor"] = tex
	return tex


# ---------------------------------------------------------------- Texturas de pedra

## Devolve [albedo, normal]. Blocos com argamassa, variação de tom e relevo (normal map),
## para a luz das tochas "raspar" nas pedras como no HD-2D.
static func stone(base: Color, mortar: Color, bw: int, bh: int, seed_v: int, size := 16) -> Array:
	var key := "stone_%s_%d_%d_%d" % [base.to_html(), bw, bh, seed_v]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var hgt := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var cols_per_row := size / bw
	for y in size:
		var course := y / bh
		var off := (course % 2) * (bw / 2)
		for x in size:
			var bx := (x + off) % bw
			var by := y % bh
			var col_i := ((x + off) / bw) % cols_per_row
			var c: Color
			var hv: float
			if by == bh - 1 or bx == bw - 1:
				c = mortar
				hv = 0.0
			else:
				var n := float(absi(hash(Vector3i(course, col_i, seed_v))) % 1000) / 1000.0
				c = base.darkened(0.16 * n) if n > 0.5 else base.lightened(0.12 * n)
				if by == 0:
					c = c.lightened(0.14)
				elif by == bh - 2:
					c = c.darkened(0.12)
				if bx == 0:
					c = c.lightened(0.06)
				var sp := absi(hash(Vector3i(x, y, seed_v + 7))) % 100
				if sp < 7:
					c = c.darkened(0.22)
				elif sp > 95:
					c = c.lightened(0.15)
				hv = 0.75 + 0.25 * n
				if by == 0 or bx == 0:
					hv = 0.55
			img.set_pixel(x, y, c)
			hgt.set_pixel(x, y, Color(hv, hv, hv))
	hgt.bump_map_to_normal_map(2.5)
	img.generate_mipmaps()
	hgt.generate_mipmaps()
	var result := [ImageTexture.create_from_image(img), ImageTexture.create_from_image(hgt)]
	_cache[key] = result
	return result
