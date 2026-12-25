class_name Konsol
## Dasar gaya UI: meja kontrol PLTA tahun 1983. Pelat baja cat ketok, bakelit, label ukir, lampu indikator, jarum meter,
## dan kertas telex bergaris hijau. Semua digambar dari kode; warna, huruf, dan tema UI hanya ditentukan di sini.

const BAJA := Color("4f6459")
const BAJA_TUA := Color("2b3832")
const BAKELIT := Color("16181a")
const GADING := Color("e8dfc8")       # tulisan dan bagian bakelit terang
const REDUP := Color("a3aa9c")
const KROM := Color("a9b0ae")
const AMBER := Color("ffb347")
const HIJAU := Color("52e08c")
const MERAH := Color("ff4b35")
const PELAT_MERAH := Color("8a1d16")
const PELAT_BIRU := Color("23415a")
const TELEX := Color("d9ddcc")
const TELEX_HIJAU := Color("b9cbb2")
const TINTA := Color("1d2522")

static var _huruf := {}
static var _tema: Theme
static var _ketok: ImageTexture


# ---------- huruf dan tema ----------

## "pelat" = huruf ukir sempit tebal, "meter" = angka alat ukur, "ketik" / "ketik_tebal" = telex, "baca" / "baca_tebal" / "baca_miring" = kalimat.
static func huruf(jenis: String) -> Font:
	if _huruf.is_empty():
		var sempit := ["Bahnschrift", "Nimbus Sans Narrow", "Liberation Sans Narrow", "Arial Narrow", "Noto Sans", "sans-serif"]
		var ketik := ["Consolas", "Liberation Mono", "DejaVu Sans Mono", "Courier New", "monospace"]
		var baca := ["Bahnschrift", "Nimbus Sans", "Liberation Sans", "Noto Sans", "Arial", "sans-serif"]
		for d: Array in [["pelat", sempit, 700, 75], ["meter", sempit, 400, 75], ["ketik", ketik, 400, 100], ["ketik_tebal", ketik, 700, 100], ["baca", baca, 400, 100], ["baca_tebal", baca, 700, 100]]:
			var f := SystemFont.new()
			f.font_names = PackedStringArray(d[1])
			f.font_weight = d[2]
			f.font_stretch = d[3]
			f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER    # tanpa ini jarak hurufnya tidak rata di jendela yang skalanya pecahan
			f.hinting = TextServer.HINTING_NONE
			_huruf[d[0]] = f
		var miring := FontVariation.new()
		miring.base_font = _huruf.baca
		miring.variation_transform = Transform2D(Vector2(1, 0.2), Vector2(0, 1), Vector2.ZERO)
		_huruf.baca_miring = miring
	return _huruf[jenis]


static func kotak(warna: Color, kiri_kanan := 0, atas_bawah := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = warna
	s.content_margin_left = kiri_kanan
	s.content_margin_right = kiri_kanan
	s.content_margin_top = atas_bawah
	s.content_margin_bottom = atas_bawah
	return s


static func tema() -> Theme:
	if _tema:
		return _tema
	var t := Theme.new()
	t.default_font = huruf("baca")
	t.default_font_size = 19
	t.set_color("font_color", "Label", GADING)
	t.set_color("font_outline_color", "Label", Color(0.02, 0.03, 0.03, 0.85))
	t.set_constant("outline_size", "Label", 5)
	t.set_color("default_color", "RichTextLabel", GADING)
	t.set_font("normal_font", "RichTextLabel", huruf("baca"))
	t.set_font("bold_font", "RichTextLabel", huruf("baca_tebal"))
	t.set_font("italics_font", "RichTextLabel", huruf("baca_miring"))
	for n in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		t.set_font_size(n, "RichTextLabel", 22)

	# Tombol biasa: tuts bakelit persegi dengan bibir krom, menyala amber saat dipilih.
	for x: Array in [["normal", BAKELIT, Color(KROM, 0.45)], ["hover", Color("3a2c14"), AMBER], ["pressed", Color("6b4a12"), AMBER], ["disabled", BAKELIT, Color(KROM, 0.15)]]:
		var s := kotak(x[1], 16, 8)
		s.border_color = x[2]
		s.set_border_width_all(2)
		s.set_corner_radius_all(4)
		t.set_stylebox(x[0], "Button", s)
	var fokus := StyleBoxFlat.new()
	fokus.draw_center = false
	fokus.border_color = AMBER
	fokus.set_border_width_all(3)
	fokus.set_corner_radius_all(6)
	fokus.set_expand_margin_all(3)
	t.set_stylebox("focus", "Button", fokus)
	t.set_font("font", "Button", huruf("pelat"))
	for n in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(n, "Button", GADING)
	t.set_color("font_disabled_color", "Button", REDUP)

	# Isian: jendela kaca gelap dengan huruf amber, seperti penunjuk angka di meja kontrol.
	for x: Array in [["normal", Color(KROM, 0.5)], ["focus", AMBER]]:
		var s := kotak(Color("0b0f0e"), 10, 5)
		s.border_color = x[1]
		s.set_border_width_all(2)
		s.set_corner_radius_all(3)
		t.set_stylebox(x[0], "LineEdit", s)
	t.set_font("font", "LineEdit", huruf("ketik"))
	t.set_color("font_color", "LineEdit", AMBER)
	t.set_color("caret_color", "LineEdit", AMBER)
	t.set_color("font_placeholder_color", "LineEdit", Color(AMBER, 0.5))
	t.set_color("selection_color", "LineEdit", Color(AMBER, 0.35))
	t.set_color("font_selected_color", "LineEdit", GADING)
	_tema = t
	return t


## Label biasa. garis = garis tepi gelap, untuk tulisan yang langsung di atas gambar 3D.
static func tulisan(induk: Node, teks: String, uk: int, warna: Color, jenis := "baca", garis := true) -> Label:
	var l := Label.new()
	l.text = teks
	l.add_theme_font_size_override("font_size", uk)
	l.add_theme_color_override("font_color", warna)
	l.add_theme_font_override("font", huruf(jenis))
	if not garis:
		l.add_theme_constant_override("outline_size", 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	induk.add_child(l)
	return l


## Kursor memindahkan pilihan, kecuali pemain sedang mengetik.
static func sorot(c: Control) -> void:
	if not c.get_viewport().gui_get_focus_owner() is LineEdit:
		c.grab_focus()


# ---------- pelat baja ----------

## Pelat cat ketok dengan bibir miring, bayangan, dan baut di pojok.
static func pelat(c: CanvasItem, r: Rect2, warna := BAJA, pakai_baut := true) -> void:
	if _ketok == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.frequency = 0.11
		var g := Image.create(96, 96, false, Image.FORMAT_RGB8)
		for y in 96:
			for x in 96:
				var k := 0.86 + 0.16 * absf(n.get_noise_2d(x, y))
				g.set_pixel(x, y, Color(k, k, k))
		_ketok = ImageTexture.create_from_image(g)
	c.draw_rect(Rect2(r.position + Vector2(6, 8), r.size), Color(0, 0, 0, 0.5))
	c.draw_texture_rect(_ketok, r, true, warna)
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), Color(1, 1, 1, 0.2))
	c.draw_rect(Rect2(r.position, Vector2(3, r.size.y)), Color(1, 1, 1, 0.1))
	c.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 3), Vector2(r.size.x, 3)), Color(0, 0, 0, 0.45))
	c.draw_rect(Rect2(r.position + Vector2(r.size.x - 3, 0), Vector2(3, r.size.y)), Color(0, 0, 0, 0.3))
	if pakai_baut:
		for p: Vector2 in [Vector2(13, 13), Vector2(r.size.x - 13, 13), Vector2(13, r.size.y - 13), r.size - Vector2(13, 13)]:
			baut(c, r.position + p)


static func baut(c: CanvasItem, p: Vector2, jari := 5.0) -> void:
	var a := sin(p.x * 12.9 + p.y * 7.1) * 3.0    # tiap baut berhenti di sudut yang berbeda, tapi tetap
	c.draw_circle(p + Vector2(1, 1.5), jari + 0.5, Color(0, 0, 0, 0.5))
	c.draw_circle(p, jari, KROM.darkened(0.25))
	c.draw_circle(p - Vector2(0.8, 0.8), jari * 0.7, KROM)
	c.draw_line(p - Vector2.from_angle(a) * jari * 0.8, p + Vector2.from_angle(a) * jari * 0.8, Color("20262a"), 1.6)


## Cekungan gelap tempat alat ukur atau saklar dipasang.
static func lekuk(c: CanvasItem, r: Rect2, warna := Color("0e1312")) -> void:
	c.draw_rect(r.grow(2), Color(0, 0, 0, 0.55))
	c.draw_rect(r, warna)
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), Color(0, 0, 0, 0.6))
	c.draw_line(r.position + Vector2(0, r.size.y + 2), r.end + Vector2(0, 2), Color(1, 1, 1, 0.16), 1.0)


# ---------- label ukir ----------

static func lebar_label(teks: String, uk: int) -> float:
	return huruf("pelat").get_string_size(teks.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, uk).x + uk * 1.3


## Pelat nama ukir. Mengembalikan lebarnya. pos = pojok kiri atas, atau kanan atas kalau kanan.
static func label_di(c: CanvasItem, pos: Vector2, teks: String, uk: int, warna := BAKELIT, kanan := false) -> float:
	var w := lebar_label(teks, uk)
	var t := uk * 1.6
	if kanan:
		pos.x -= w
	var b := StyleBoxFlat.new()
	b.set_corner_radius_all(3)
	b.bg_color = Color(0, 0, 0, 0.45)
	c.draw_style_box(b, Rect2(pos + Vector2(2, 3), Vector2(w, t)))
	b.bg_color = warna
	b.border_color = warna.lightened(0.3)
	b.set_border_width_all(1)
	c.draw_style_box(b, Rect2(pos, Vector2(w, t)))
	c.draw_string(huruf("pelat"), pos + Vector2(uk * 0.65, uk * 1.16), teks.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, uk, GADING)
	return w


class Ukir extends Control:
	var uk := 18
	var warna := BAKELIT:
		set(v):
			warna = v
			queue_redraw()
	var teks := "":
		set(v):
			if v != teks:
				teks = v
				update_minimum_size()
				queue_redraw()

	func _init(t := "", u := 18, w := BAKELIT) -> void:
		uk = u
		teks = t
		warna = w
		mouse_filter = MOUSE_FILTER_IGNORE

	func _get_minimum_size() -> Vector2:
		return Vector2(Konsol.lebar_label(teks, uk), uk * 1.6)

	func _draw() -> void:
		Konsol.label_di(self, Vector2.ZERO, teks, uk, warna)


## Pelat nama pembuat, dipakai layar muat dan layar tamat.
class Kredit extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(556, 92)
		size = custom_minimum_size
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Konsol.pelat(self, Rect2(Vector2.ZERO, size), Konsol.BAJA_TUA)
		var f := Konsol.huruf("pelat")
		var w := size.x / 2.0
		for d: Array in [["DEVELOP BY", "CLAUDE", 0.0], ["DIREKTOR", "QIFOR", w]]:
			draw_string(f, Vector2(d[2], 32), d[0], HORIZONTAL_ALIGNMENT_CENTER, w, 16, Konsol.REDUP)
			draw_string(f, Vector2(d[2], 71), d[1], HORIZONTAL_ALIGNMENT_CENTER, w, 36, Konsol.GADING)
		draw_rect(Rect2(w - 1, 18, 2, size.y - 36), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(w + 1, 18, 1, size.y - 36), Color(1, 1, 1, 0.14))


# ---------- lampu dan jarum ----------

## Lampu indikator berkaca. nyala 0..1.
static func lampu(c: CanvasItem, p: Vector2, jari: float, warna: Color, nyala: float) -> void:
	for i in 3:
		c.draw_circle(p, jari * (1.5 + i * 0.55), Color(warna, 0.13 * nyala))
	c.draw_circle(p, jari + 2.5, KROM.darkened(0.35))
	c.draw_circle(p, jari + 1.0, Color("0c0f0f"))
	c.draw_circle(p, jari, warna.darkened(0.78).lerp(warna, nyala))
	c.draw_circle(p - Vector2(jari, jari) * 0.3, jari * 0.32, Color(1, 1, 1, 0.25 + 0.5 * nyala))


## Meter jarum setengah lingkaran di dalam r. tanda = tulisan yang disebar rata dari kiri ke kanan; merah = batas bawah daerah merah (0 = tidak ada).
static func meter(c: CanvasItem, r: Rect2, nilai: float, tanda: Array, judul := "", merah := 0.0, terang := 1.0) -> void:
	lekuk(c, r, GADING.darkened(0.62 - 0.55 * terang))
	var pusat := Vector2(r.get_center().x, r.end.y - r.size.y * 0.13)
	var jari := minf(r.size.x * 0.44, r.size.y * 0.68)
	var arah := func(k: float) -> Vector2: return Vector2.from_angle(lerpf(-PI * 0.86, -PI * 0.14, k))
	c.draw_arc(pusat, jari, -PI * 0.86, -PI * 0.14, 24, TINTA, 1.6, true)
	if merah > 0.0:
		c.draw_arc(pusat, jari - 3.0, -PI * 0.86, lerpf(-PI * 0.86, -PI * 0.14, merah), 12, Color("c2301f"), 5.0, true)
	var uk := int(clampf(r.size.y * 0.13, 10, 17))
	var f := huruf("meter")
	for i in tanda.size():
		var k := float(i) / maxi(tanda.size() - 1, 1)
		var d: Vector2 = arah.call(k)
		c.draw_line(pusat + d * jari, pusat + d * (jari - 9.0), TINTA, 2.0)
		var t := str(tanda[i])
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, uk).x
		c.draw_string(f, pusat + d * (jari + uk * 0.75) + Vector2(-w * 0.5, uk * 0.3), t, HORIZONTAL_ALIGNMENT_LEFT, -1, uk, TINTA)
	if judul != "":
		var w := huruf("pelat").get_string_size(judul.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, uk).x
		c.draw_string(huruf("pelat"), Vector2(pusat.x - w * 0.5, pusat.y - jari * 0.34), judul.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, uk, TINTA)
	var ujung: Vector2 = pusat + (arah.call(clampf(nilai, -0.02, 1.02)) as Vector2) * (jari - 2.0)
	c.draw_line(pusat + Vector2(2, 3), ujung + Vector2(2, 3), Color(0, 0, 0, 0.25), 2.5, true)
	c.draw_line(pusat, ujung, Color("a81c12"), 2.5, true)
	c.draw_circle(pusat, 6.0, BAKELIT)
	c.draw_line(r.position + Vector2(r.size.x * 0.08, r.size.y * 0.12), r.position + Vector2(r.size.x * 0.3, r.size.y * 0.05), Color(1, 1, 1, 0.35), 3.0)


# ---------- kertas telex ----------

## Kertas telex sambung: garis hijau berselang dan lubang penarik di kiri kanan. Isi ditaruh minimal 34 px dari tepi kiri dan kanan.
static func telex(uk: Vector2) -> Control:
	var c := Control.new()
	c.custom_minimum_size = uk
	c.size = uk
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var s := c.size
		c.draw_rect(Rect2(Vector2(5, 7), s), Color(0, 0, 0, 0.45))
		c.draw_rect(Rect2(Vector2.ZERO, s), TELEX)
		var y := 0.0
		while y < s.y:
			c.draw_rect(Rect2(22, y, s.x - 44, minf(18.0, s.y - y)), Color(TELEX_HIJAU, 0.55))
			y += 36.0
		for x: float in [22.0, s.x - 22.0]:
			for i in int(s.y / 7.0):
				c.draw_line(Vector2(x, i * 7.0 + 1), Vector2(x, i * 7.0 + 4), Color(TINTA, 0.25), 1.0)
		for i in int((s.y - 6.0) / 18.0):
			for x: float in [11.0, s.x - 11.0]:
				c.draw_circle(Vector2(x, 12.0 + i * 18.0), 4.0, Color(0.03, 0.04, 0.04, 0.9)))
	return c


# ---------- saklar MCB (menu) ----------

## Deretan saklar pemutus arus. isi: [[teks, aksi], ...]. Tiap tombolnya ada di .kunci, accessibility_name = teksnya.
static func sakelar(isi: Array) -> Papan:
	return Papan.new(isi)


class Papan extends Control:
	const LEBAR := 104.0
	var kunci: Array[Mcb] = []

	func _init(isi: Array) -> void:
		custom_minimum_size = Vector2(isi.size() * LEBAR + 36, 196)
		size = custom_minimum_size
		size_flags_horizontal = SIZE_SHRINK_BEGIN
		for i in isi.size():
			var k := Mcb.new(isi[i][0])
			k.pressed.connect(isi[i][1])
			k.position = Vector2(18 + i * LEBAR, 16)
			add_child(k)
			kunci.append(k)

	func _draw() -> void:
		Konsol.pelat(self, Rect2(Vector2.ZERO, size))
		Konsol.lekuk(self, Rect2(16, 40, size.x - 32, 92))


class Mcb extends Button:
	var _baris: PackedStringArray
	var _naik := 0.0    # 0 = tuas di bawah, 1 = di atas

	func _init(t: String) -> void:
		_baris = t.split(" ")
		accessibility_name = t
		size = Vector2(Papan.LEBAR, 168)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for s in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_entered.connect(Konsol.sorot.bind(self))
		focus_entered.connect(func() -> void:
			Sfx.play("click", null, -20.0)
			set_process(true))
		focus_exited.connect(set_process.bind(true))
		pressed.connect(func() -> void:
			_naik = 1.0
			set_process(true)
			Sfx.play("saklar", null, -6.0))

	func _process(dt: float) -> void:
		var ke := 0.34 if has_focus() else 0.0
		_naik = move_toward(_naik, ke, dt * (3.0 if _naik > 0.34 else 6.0))
		if is_equal_approx(_naik, ke):
			set_process(false)
		queue_redraw()

	func _draw() -> void:
		var pilih := has_focus()
		var x := size.x * 0.5
		Konsol.lampu(self, Vector2(x, 12), 6.0, Konsol.AMBER if _naik < 0.6 else Konsol.HIJAU, 1.0 if pilih or _naik > 0.6 else 0.0)
		# badan pemutus arus
		var b := StyleBoxFlat.new()
		b.set_corner_radius_all(4)
		b.bg_color = Konsol.GADING.darkened(0.0 if pilih else 0.28)
		b.border_color = Konsol.AMBER if pilih else Konsol.GADING.darkened(0.55)
		b.set_border_width_all(2)
		draw_style_box(b, Rect2(x - 32, 28, 64, 84))
		draw_rect(Rect2(x - 13, 38, 26, 64), Konsol.BAKELIT)
		draw_rect(Rect2(x - 11, 40, 22, 10), Color("7a2018"))
		draw_rect(Rect2(x - 11, 90, 22, 10), Color("2a6a44"))
		# tuas
		var y := lerpf(76.0, 42.0, _naik)
		draw_rect(Rect2(x - 15, y + 3, 32, 24), Color(0, 0, 0, 0.45))
		b.bg_color = Color("2b2f33")
		b.border_color = Color("5b6266")
		b.set_border_width_all(1)
		draw_style_box(b, Rect2(x - 16, y, 32, 23))
		for i in 3:
			draw_line(Vector2(x - 11, y + 6 + i * 5), Vector2(x + 11, y + 6 + i * 5), Color("6d7579"), 1.5)
		# label ukir di bawahnya
		b.bg_color = Konsol.BAKELIT
		b.border_color = Konsol.AMBER if pilih else Color("3a4044")
		b.set_border_width_all(2 if pilih else 1)
		draw_style_box(b, Rect2(4, 124, size.x - 8, 42))
		var f := Konsol.huruf("pelat")
		for i in _baris.size():
			var t := _baris[i].to_upper()
			var uk := 17
			while uk > 11 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, uk).x > size.x - 18:
				uk -= 1
			draw_string(f, Vector2(4, 151.0 if _baris.size() == 1 else 142.0 + i * 18.0), t, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, uk, Konsol.AMBER if pilih else Konsol.GADING)
