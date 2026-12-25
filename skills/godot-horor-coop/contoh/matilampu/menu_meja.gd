class_name MenuMeja extends Control
## Meja kontrol selebar layar, dasar semua layar menu. Alat dipasang di meja lewat taruh(), atau digantung dari atap lewat gantung().

const LEBAR := 1200.0     # lebar deretan alat; di layar yang lebih lebar deretannya di tengah dan mejanya tetap penuh
const TINGGI := 276.0
const REMANG := Color(0.8, 0.8, 0.78)    # kertas di ruangan gelap; senter pemain yang membuatnya terang
const BARIS := 48.0       # tepi atas deretan alat, dihitung dari bibir meja

static var _turun: GradientTexture2D
static var _bulat: GradientTexture2D

var _meja := Control.new()
var _atap := Control.new()
var _cahaya := PointLight2D.new()


func _init() -> void:
	theme = Konsol.tema()
	texture_filter = TEXTURE_FILTER_LINEAR
	mouse_filter = MOUSE_FILTER_IGNORE
	for d: Array in [[_atap, 0.0, 0.0], [_meja, 1.0, -TINGGI]]:
		var c: Control = d[0]
		c.mouse_filter = MOUSE_FILTER_IGNORE
		c.anchor_left = 0.5
		c.anchor_right = 0.5
		c.anchor_top = d[1]
		c.anchor_bottom = d[1]
		c.offset_left = -LEBAR / 2.0
		c.offset_right = -LEBAR / 2.0
		c.offset_top = d[2]
		c.offset_bottom = d[2]
		add_child(c)
	# Senter pemain ikut menerangi alat di meja, bukan cuma ruangan di belakangnya.
	_cahaya.texture = bulat()
	_cahaya.texture_scale = 3.4
	_cahaya.color = Color(1, 0.93, 0.78)
	_cahaya.energy = 0.4
	_cahaya.range_layer_min = 1
	_cahaya.range_layer_max = 1
	add_child(_cahaya)


func taruh(benda: Control, x: float, y := BARIS) -> void:
	benda.position = Vector2(x, y)
	_meja.add_child(benda)


func gantung(benda: Control, x: float, y: float) -> void:
	benda.position = Vector2(x, y)
	_atap.add_child(benda)


func _process(dt: float) -> void:
	_cahaya.position = _cahaya.position.lerp(get_local_mouse_position(), 1.0 - exp(-dt * 7.0))


func _draw() -> void:
	var y := size.y - TINGGI
	draw_texture_rect(turun(), Rect2(0, y - 90, size.x, 90), false, Color(0, 0, 0, 0.75))
	Konsol.pelat(self, Rect2(-8, y, size.x + 16, TINGGI + 8), Konsol.BAJA_TUA.darkened(0.12), false)
	draw_texture_rect(turun(), Rect2(0, y + 60, size.x, TINGGI - 60), false, Color(0, 0, 0, 0.6))
	# bibir meja
	draw_texture_rect(turun(), Rect2(0, y + 18, size.x, -14), false, Color(0, 0, 0, 0.7))
	draw_rect(Rect2(0, y, size.x, 18), Konsol.BAJA.darkened(0.25))
	draw_rect(Rect2(0, y, size.x, 3), Konsol.KROM.darkened(0.15))
	draw_rect(Rect2(0, y + 15, size.x, 3), Color(0, 0, 0, 0.4))
	draw_texture_rect(turun(), Rect2(0, y + 32, size.x, -14), false, Color(0, 0, 0, 0.6))
	# sisa meja di kiri kanan deretan alat: sambungan pelat dan kisi pendingin
	var sisa := (size.x - LEBAR) / 2.0 - 20.0
	if sisa < 60.0:
		return
	for kiri: bool in [true, false]:
		var tepi := sisa if kiri else size.x - sisa
		draw_line(Vector2(tepi, y + 18), Vector2(tepi, size.y), Color(0, 0, 0, 0.6), 2.0)
		draw_line(Vector2(tepi + 2, y + 18), Vector2(tepi + 2, size.y), Color(1, 1, 1, 0.08), 1.0)
		var w := minf(sisa - 56.0, 170.0)
		var x := tepi - 28.0 - w if kiri else tepi + 28.0
		kisi(self, Rect2(x, y + BARIS + 14, w, 170))
		for p: Vector2 in [Vector2(x, y + BARIS - 4), Vector2(x + w, y + BARIS - 4), Vector2(x, y + BARIS + 206), Vector2(x + w, y + BARIS + 206)]:
			Konsol.baut(self, p)


# ---------- alat gambar ----------

## Putih dari bening (atas) ke penuh (bawah); warnanya diatur saat digambar.
static func turun() -> GradientTexture2D:
	if _turun == null:
		_turun = _gradasi(Color(1, 1, 1, 0), Color.WHITE)
		_turun.fill_to = Vector2(0, 1)
	return _turun


static func bulat() -> GradientTexture2D:
	if _bulat == null:
		_bulat = _gradasi(Color.WHITE, Color(1, 1, 1, 0))
		_bulat.gradient.add_point(0.45, Color(1, 1, 1, 0.55))
		_bulat.width = 256
		_bulat.height = 256
		_bulat.fill = GradientTexture2D.FILL_RADIAL
		_bulat.fill_from = Vector2(0.5, 0.5)
		_bulat.fill_to = Vector2(1.0, 0.5)
	return _bulat


static func _gradasi(dari: Color, ke: Color) -> GradientTexture2D:
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, dari)
	g.gradient.set_color(1, ke)
	return g


## Kisi pendingin: celah mendatar yang ditekuk dari pelatnya.
static func kisi(c: CanvasItem, r: Rect2) -> void:
	for i in int((r.size.y + 9.0) / 18.0):
		c.draw_rect(Rect2(r.position + Vector2(0, i * 18), Vector2(r.size.x, 8)), Color("080b0a"))
		c.draw_rect(Rect2(r.position + Vector2(0, i * 18 + 8), Vector2(r.size.x, 2)), Color(1, 1, 1, 0.14))


## Bingkai amber di sekeliling alat yang sedang dipilih.
static func bingkai(c: CanvasItem, r: Rect2) -> void:
	var b := StyleBoxFlat.new()
	b.draw_center = false
	b.set_corner_radius_all(6)
	b.border_color = Konsol.AMBER
	b.set_border_width_all(3)
	b.shadow_color = Color(Konsol.AMBER, 0.22)
	b.shadow_size = 7
	c.draw_style_box(b, r.grow(5))


## Jarum berpegas: x = posisi, y = kecepatan.
static func pegas(n: Vector2, ke: float, dt: float) -> Vector2:
	dt = minf(dt, 0.05)
	n.y += ((ke - n.x) * 90.0 - n.y * 10.0) * dt
	n.x += n.y * dt
	return n


## Pelat kosong untuk dipasangi alat.
static func modul(uk: Vector2) -> Control:
	var c := Control.new()
	c.custom_minimum_size = uk
	c.size = uk
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		Konsol.pelat(c, Rect2(Vector2.ZERO, c.size))
		c.draw_texture_rect(turun(), Rect2(Vector2.ZERO, c.size), false, Color(0, 0, 0, 0.3)))
	return c


## Modul berisi secarik kertas telex; tiap baris sejajar garis hijaunya.
static func lembar(uk: Vector2, baris: Array) -> Control:
	var c := modul(uk)
	var k := Konsol.telex(uk - Vector2(52, 44))
	k.position = Vector2(26, 20)
	k.self_modulate = REMANG
	c.add_child(k)
	for i in baris.size():
		var l := Konsol.tulisan(k, baris[i], 18, Konsol.TINTA, "ketik_tebal", false)
		l.position = Vector2(40, 10 + i * 36)
		l.size = Vector2(k.size.x - 80, 26)
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return c


## Kotak ketik yang enak dipakai tanpa mouse: langsung mengetik begitu ada huruf, dan panah atas bawah selalu keluar dari kotak.
## Bawaan LineEdit minta Enter dulu untuk mulai mengetik, dan menahan panah selama mengetik.
class Isian extends LineEdit:
	func _gui_input(ev: InputEvent) -> void:
		var k := ev as InputEventKey
		if k == null or not k.pressed:
			return
		if is_editing() and (k.keycode == KEY_UP or k.keycode == KEY_DOWN):
			unedit()
		elif not is_editing() and (k.unicode >= 32 or k.keycode in [KEY_BACKSPACE, KEY_DELETE]):
			var semua := select_all_on_focus
			edit()
			if semua:
				select_all()
			else:
				caret_column = text.length()


# ---------- papan nama ----------

## Papan kaca berlampu. Kaca kedua mati dan cuma sesekali tersendat menyala.
class Tanda extends Control:
	const UK := Vector2(556, 176)
	var terang := 0.0    # kaca kedua, 0..1
	var _nyala := false

	func _init() -> void:
		custom_minimum_size = UK
		size = UK
		mouse_filter = MOUSE_FILTER_IGNORE
		var t := Timer.new()
		t.autostart = true
		t.wait_time = 1.6
		t.timeout.connect(func() -> void:
			_nyala = not _nyala and randf() < 0.75
			t.start(randf_range(0.04, 0.16) if _nyala or randf() < 0.55 else randf_range(2.0, 6.0)))
		add_child(t)

	func _process(dt: float) -> void:
		var ke := 1.0 if _nyala else 0.0
		if terang != ke:
			terang = move_toward(terang, ke, dt * (22.0 if _nyala else 7.0))    # gas di tabung padam lebih pelan dari menyalanya
			queue_redraw()

	func _draw() -> void:
		for x: float in [70.0, UK.x - 70.0]:
			draw_rect(Rect2(x - 3, -200, 6, 202), Color("15191a"))
			draw_rect(Rect2(x - 3, -200, 2, 202), Color(1, 1, 1, 0.12))
			draw_rect(Rect2(x - 14, -5, 28, 7), Konsol.KROM.darkened(0.5))
		Konsol.pelat(self, Rect2(Vector2.ZERO, UK), Konsol.BAJA_TUA)
		var f := Konsol.huruf("pelat")
		var uk := 100
		while uk > 40 and _lebar(f, "MATI", uk) + _lebar(f, "LAMPU", uk) > UK.x - 54 - 88:
			uk -= 1
		var w := _lebar(f, "MATI", uk) + 44.0
		var kiri := Rect2(22, 22, w, 112)
		var kanan := Rect2(32 + w, 22, UK.x - 54 - w, 112)
		var b := StyleBoxFlat.new()
		b.bg_color = Color("0a0d0c")
		b.shadow_size = 34
		for d: Array in [[kiri, 1.0 - terang], [kiri.merge(kanan), terang]]:    # satu cahaya bersama, supaya sambungannya tidak menumpuk
			b.shadow_color = Color(1.0, 0.72, 0.3, 0.3 * d[1])
			draw_style_box(b, (d[0] as Rect2).grow(4))
		_kaca(kiri, "MATI", uk, 1.0)
		_kaca(kanan, "LAMPU", uk, terang)
		draw_string(f, Vector2(34, 158), "PLTA KEDUNG WENGI", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Konsol.GADING)
		draw_string(f, Vector2(34, 158), "RUANG KONTROL", HORIZONTAL_ALIGNMENT_RIGHT, UK.x - 68, 16, Konsol.REDUP)

	static func _lebar(f: Font, t: String, uk: int) -> float:
		return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, uk).x

	func _kaca(r: Rect2, teks: String, uk: int, n: float) -> void:
		draw_rect(r.grow(4), Color("0a0d0c"))
		draw_rect(r, Color("62675b").lerp(Color("ffd98c"), n))
		for y: float in [0.3, 0.7]:    # dua tabung lampu di balik kaca susu
			var t := Rect2(r.position + Vector2(10, r.size.y * y - 15), Vector2(r.size.x - 20, 30))
			draw_texture_rect(MenuMeja.bulat(), t.grow_individual(20, 6, 20, 6), false, Color(1, 0.97, 0.86, 0.95 * n))
			if n < 0.5:
				draw_rect(Rect2(t.position + Vector2(0, 11), Vector2(t.size.x, 8)), Color(0, 0, 0, 0.1))
		var f := Konsol.huruf("pelat")
		var y := r.get_center().y + uk * 0.36
		draw_string(f, Vector2(r.position.x + 1, y + 2), teks, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, uk, Color(1, 1, 1, 0.12))
		draw_string(f, Vector2(r.position.x, y), teks, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, uk, Color("14100a"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), Color(0, 0, 0, 0.35))
		if n < 1.0:    # kaca padam di pinggirnya lebih gelap, jadi kelihatan tidak ada lampunya
			draw_texture_rect(MenuMeja.turun(), Rect2(r.position + Vector2(0, r.size.y * 0.35), r.size * Vector2(1, 0.65)), false, Color(0, 0, 0, 0.3 * (1.0 - n)))


# ---------- jendela pemberitahuan ----------

## Jendela kaca bertulisan. Padam = tulisan redup di kaca gelap, menyala = tulisan gelap di kaca berwarna. Kakinya berdiri di bibir meja.
class Jendela extends Control:
	var _warna: Color
	var _t := 0.0
	var _isi: Label

	## warna bening = padam
	func _init(uk: Vector2, teks: String, warna := Color.TRANSPARENT, huruf := 17) -> void:
		custom_minimum_size = uk
		size = uk
		mouse_filter = MOUSE_FILTER_IGNORE
		_warna = warna
		light_mask = 0 if warna.a > 0.0 else 1    # yang menyala sudah punya cahaya sendiri
		_isi = Konsol.tulisan(self, teks, huruf, Konsol.TINTA.darkened(0.4) if warna.a > 0.0 else Konsol.REDUP, "baca_tebal", false)
		_isi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART    # sebelum size: tanpa lipatan, lebarnya dipaksa sepanjang teks
		_isi.position = Vector2(22, 10)
		_isi.size = uk - Vector2(44, 20)
		_isi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_isi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		set_process(warna.a > 0.0)

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()
		if _t > 1.5:
			set_process(false)

	func _draw() -> void:
		var n := 0.0
		if _warna.a > 0.0:
			n = 1.0 if _t > 1.2 else 0.72 + 0.28 * cos(_t * TAU / 0.6)    # berdenyut dua kali, lalu diam
		for x: float in [40.0, size.x - 52.0]:
			draw_rect(Rect2(x, size.y - 2, 12, 12), Konsol.KROM.darkened(0.6))
		var b := StyleBoxFlat.new()
		b.set_corner_radius_all(5)
		b.bg_color = Konsol.BAKELIT
		b.border_color = Konsol.KROM.darkened(0.45)
		b.set_border_width_all(2)
		b.shadow_color = Color(_warna, 0.32 * n) if n > 0.0 else Color(0, 0, 0, 0.4)
		b.shadow_size = 26 if n > 0.0 else 6
		draw_style_box(b, Rect2(Vector2.ZERO, size))
		var r := Rect2(12, 10, size.x - 24, size.y - 20)
		draw_rect(r, Color("18201d").lerp(_warna, n) if n > 0.0 else Color("18201d"))
		draw_texture_rect(MenuMeja.bulat(), r, false, Color(1, 0.9, 0.7, 0.2 * n))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), Color(0, 0, 0, 0.4))


# ---------- meter jarum ----------

## Meter jarum dengan satu lampu dan keterangan di bawahnya. Jarumnya mengejar ke dengan sedikit ayunan.
class Jarum extends Control:
	const UK := Vector2(242, 196)
	var ke := 0.0
	var sumber := Callable()    # kalau diisi, ke diambil dari sini tiap frame
	var ket := ""
	var lampu := Konsol.MERAH
	var _n := Vector2.ZERO
	var _tanda: Array
	var _judul: String
	var _merah: float

	func _init(judul: String, tanda: Array, keterangan: String, merah := 0.0) -> void:
		custom_minimum_size = UK
		size = UK
		mouse_filter = MOUSE_FILTER_IGNORE
		_judul = judul
		_tanda = tanda
		_merah = merah
		ket = keterangan

	func _process(dt: float) -> void:
		if sumber.is_valid():
			ke = sumber.call()
		_n = MenuMeja.pegas(_n, ke, dt)
		queue_redraw()

	func _draw() -> void:
		Konsol.pelat(self, Rect2(Vector2.ZERO, UK))
		var r := Rect2(14, 25, UK.x - 28, 122)
		Konsol.meter(self, r, _n.x, _tanda, _judul, 0.0, 0.72)
		if _merah > 0.0:    # daerah bahaya di ujung kanan; merah milik Konsol.meter ada di ujung kiri
			draw_arc(Vector2(r.get_center().x, r.end.y - r.size.y * 0.13), minf(r.size.x * 0.44, r.size.y * 0.68) - 3.0, lerpf(-PI * 0.86, -PI * 0.14, _merah), -PI * 0.14, 12, Color("c2301f"), 5.0, true)
		Konsol.lampu(self, Vector2(42, 169), 7.0, lampu, 1.0)
		draw_string(Konsol.huruf("pelat"), Vector2(62, 175), ket.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, UK.x - 88, 17, Konsol.GADING)


# ---------- mesin telex ----------

## Mesin telex: kertasnya naik dari celah sambil barisnya diketik satu per satu. Setelah habis, baris terakhir ditambah titik tiap detik.
class Mesin extends Control:
	const KERTAS := Vector2(440, 230)
	const CELAH := 58.0
	const BARIS_TUTS: Array[String] = ["1234567890", "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM."]
	var _baris: Array[Label] = []
	var _kertas: Control
	var _t := 0.0
	var _naik := 0.0
	var _tampil := 0
	var _tuts := ""    # huruf yang sedang diketik, tutsnya ikut turun

	func _init(uk: Vector2, baris: Array) -> void:
		custom_minimum_size = uk
		size = uk
		mouse_filter = MOUSE_FILTER_IGNORE
		var jendela := Control.new()    # memotong kertas di celah
		jendela.clip_contents = true
		jendela.mouse_filter = MOUSE_FILTER_IGNORE
		jendela.position = Vector2((uk.x - KERTAS.x) / 2.0, CELAH - KERTAS.y)
		jendela.size = KERTAS + Vector2(8, 0)
		add_child(jendela)
		_kertas = Konsol.telex(KERTAS)
		_kertas.position.y = KERTAS.y
		_kertas.self_modulate = REMANG
		jendela.add_child(_kertas)
		for i in baris.size():
			var l := Konsol.tulisan(_kertas, baris[i], 19, Konsol.TINTA, "ketik_tebal", false)
			l.position = Vector2(40, 10 + i * 36)
			l.size = Vector2(KERTAS.x - 80, 26)
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			l.visible_characters = 0
			_baris.append(l)

	func _process(dt: float) -> void:
		_t += dt
		var sisa := int(_t * 60.0)
		var tampil := 0
		for l in _baris:
			l.visible_characters = clampi(sisa, 0, l.text.length())
			if sisa > 0 and sisa <= l.text.length():
				_tuts = l.text[sisa - 1].to_upper()
			tampil += int(sisa > 0)
			sisa -= l.text.length()
		if tampil > _tampil:
			_tampil = tampil
			Sfx.play("ketik", null, -12.0)
		var akhir := _baris[-1]
		if sisa > 0 and akhir.text.length() < 30 and int(_t) != int(_t - dt):
			akhir.text += "."
			_tuts = "."
		else:
			_tuts = "" if sisa > 4 else _tuts
		_naik = move_toward(_naik, 22.0 + tampil * 36.0, dt * 480.0)
		_kertas.position.y = KERTAS.y - _naik
		queue_redraw()

	func _draw() -> void:
		Konsol.pelat(self, Rect2(Vector2.ZERO, size))
		var x := (size.x - KERTAS.x) / 2.0
		Konsol.lekuk(self, Rect2(x - 26, CELAH - 26, KERTAS.x + 60, 36), Color("050706"))
		Konsol.lampu(self, Vector2(48, 58), 7.0, Konsol.AMBER, 0.6 + 0.4 * sin(_t * 5.0))
		var f := Konsol.huruf("pelat")
		draw_string(f, Vector2(68, 64), "SALURAN", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Konsol.GADING)
		for sisi: float in [40.0, size.x - 180.0]:
			MenuMeja.kisi(self, Rect2(sisi, 96, 140, 74))
		for b in BARIS_TUTS.size():
			for i in BARIS_TUTS[b].length():
				var p := Vector2(size.x / 2.0 + (i - (BARIS_TUTS[b].length() - 1) / 2.0) * 34.0, 90 + b * 27)
				var turun := 3.0 if BARIS_TUTS[b][i] == _tuts else 0.0
				draw_circle(p + Vector2(1, 3), 12.0, Color(0, 0, 0, 0.55))
				draw_circle(p + Vector2(0, turun), 12.0, Konsol.KROM.darkened(0.4))
				draw_circle(p + Vector2(0, turun), 10.5, Konsol.BAKELIT if turun == 0.0 else Color("6b4a12"))
				draw_string(f, p + Vector2(-11, 5.0 + turun), BARIS_TUTS[b][i], HORIZONTAL_ALIGNMENT_CENTER, 22, 14, Konsol.GADING)
