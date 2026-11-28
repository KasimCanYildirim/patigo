extends Node2D

const KUTU_BOYUTU := 28.0

var kutu_no: int = 0
var tur: int = 0 # 0: Boş Taş, 1: Hazine Sandığı, 2: Tehlike Rünü, 3: Bölge Sancağı, 4: Mistik Portal, 5: Kader Taşı
var sahip_id: int = -1

var doku_resmi: TextureRect
var sancak_resmi: TextureRect
var ozel_etiket: Label

func ayarla(no: int, yeni_tur: int) -> void:
	kutu_no = no
	tur = yeni_tur

	for cocuk in get_children():
		if cocuk is Panel or cocuk is ColorRect or cocuk is Label or cocuk is TextureRect:
			cocuk.queue_free()
	sancak_resmi = null

	doku_resmi = TextureRect.new()
	doku_resmi.position = Vector2.ZERO
	doku_resmi.size = Vector2(KUTU_BOYUTU, KUTU_BOYUTU)
	doku_resmi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	doku_resmi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	doku_resmi.texture = piksel_tas_uret(tur, Color.TRANSPARENT)
	add_child(doku_resmi)

	ozel_etiket = Label.new()
	ozel_etiket.position = Vector2(0, 1)
	ozel_etiket.size = Vector2(KUTU_BOYUTU, KUTU_BOYUTU)
	ozel_etiket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ozel_etiket.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ozel_etiket.add_theme_font_size_override("font_size", 9)
	ozel_etiket.add_theme_color_override("font_outline_color", Color("#090d16"))
	ozel_etiket.add_theme_constant_override("outline_size", 3)
	ozel_etiket.add_theme_color_override("font_color", Color("#f8fafc"))
	ozel_etiket.text = str(no) if tur == 0 else ""
	add_child(ozel_etiket)

func sahiplen(oyuncu_id: int, renk: Color) -> void:
	sahip_id = oyuncu_id
	if doku_resmi:
		doku_resmi.texture = piksel_tas_uret(3, renk)

	if sancak_resmi:
		sancak_resmi.queue_free()

	sancak_resmi = TextureRect.new()
	sancak_resmi.position = Vector2(15, -7)
	sancak_resmi.size = Vector2(15, 15)
	sancak_resmi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sancak_resmi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sancak_resmi.texture = piksel_sancak_uret(renk)
	add_child(sancak_resmi)

func piksel_sancak_uret(renk: Color) -> ImageTexture:
	var img = Image.create(12, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	for y in range(1, 11):
		img.set_pixel(2, y, Color("#e2e8f0"))

	for y in range(2, 7):
		for x in range(3, 10):
			if y == 6 and x > 7:
				continue
			var ton = renk.lightened(0.22) if y == 2 else (renk.darkened(0.25) if y == 6 else renk)
			img.set_pixel(x, y, ton)

	return ImageTexture.create_from_image(img)

func piksel_tas_uret(tas_turu: int, vurgu_rengi: Color) -> ImageTexture:
	var img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var kenar = Color("#18181b")
	var koyu = Color("#3f3f46")
	var ana = Color("#71717a")
	var parlak = Color("#a1a1aa")

	match tas_turu:
		1: # Hazine Sandığı
			kenar = Color("#271306")
			koyu = Color("#78350f")
			ana = Color("#b45309")
			parlak = Color("#fbbf24")
		2: # Tehlike Rünü
			kenar = Color("#1c0a0a")
			koyu = Color("#450a0a")
			ana = Color("#991b1b")
			parlak = Color("#f87171")
		3: # Bölge Sancağı
			if vurgu_rengi != Color.TRANSPARENT:
				kenar = Color("#090d16")
				koyu = vurgu_rengi.darkened(0.45)
				ana = vurgu_rengi
				parlak = vurgu_rengi.lightened(0.35)
			else:
				kenar = Color("#052e16")
				koyu = Color("#14532d")
				ana = Color("#15803d")
				parlak = Color("#4ade80")
		4: # Mistik Portal
			kenar = Color("#1e1035")
			koyu = Color("#4c1d95")
			ana = Color("#7c3aed")
			parlak = Color("#c4b5fd")
		5: # Kader Taşı
			kenar = Color("#2e0a24")
			koyu = Color("#831843")
			ana = Color("#db2777")
			parlak = Color("#f9a8d4")

	for y in range(2, 14):
		for x in range(2, 14):
			var dx = abs(x - 7.5)
			var dy = abs(y - 7.5)
			if dx + dy > 9.6:
				continue
			if dx + dy > 8.3:
				img.set_pixel(x, y, kenar)
			elif y >= 11:
				img.set_pixel(x, y, koyu)
			elif y <= 4 or x <= 4:
				img.set_pixel(x, y, parlak)
			else:
				img.set_pixel(x, y, ana)

	if tas_turu == 1:
		for y in range(6, 10):
			for x in range(5, 11):
				img.set_pixel(x, y, Color("#f59e0b"))
		img.set_pixel(7, 8, Color("#fffbeb"))
		img.set_pixel(8, 8, Color("#fffbeb"))
	elif tas_turu == 2:
		for i in range(5, 11):
			img.set_pixel(i, i, Color("#fef2f2"))
			img.set_pixel(15 - i, i, Color("#fef2f2"))
	elif tas_turu == 3:
		for y in range(5, 10):
			for x in range(6, 10):
				img.set_pixel(x, y, Color("#f8fafc"))
	elif tas_turu == 4:
		for x in range(5, 11):
			img.set_pixel(x, 6, Color("#f3e8ff"))
			img.set_pixel(x, 9, Color("#f3e8ff"))
	elif tas_turu == 5:
		for x in range(5, 11):
			img.set_pixel(x, 7, Color("#fdf2f8"))
			img.set_pixel(x, 8, Color("#fdf2f8"))
		for y in range(5, 11):
			img.set_pixel(7, y, Color("#fdf2f8"))
			img.set_pixel(8, y, Color("#fdf2f8"))

	return ImageTexture.create_from_image(img)
