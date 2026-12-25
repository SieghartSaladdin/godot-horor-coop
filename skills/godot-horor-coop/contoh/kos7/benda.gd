class_name Benda
## UI yang berupa benda kos: rak kunci (menu), radio (setelan), pita label timbul, strip obat (darah), baterai, peluru.
## Semua digambar dari kode; huruf dan warna dasarnya ikut Hud.

const KAYU := Color("4b3222")
const PITA_HITAM := Color("1d1b1a")
const PITA_MERAH := Color("8c2219")
const PITA_BIRU := Color("1f3c5c")
const KUNINGAN := Color("b08a3e")
const PLASTIK := [Color("9c2b20"), Color("27507a"), Color("2f6b45"), Color("b07a1c"), Color("5a5550")]


## Kursor memindahkan pilihan, kecuali pemain sedang mengetik.
static func sorot(c: Control) -> void:
	if not c.get_viewport().gui_get_focus_owner() is LineEdit:
		c.grab_focus()


# ---------- pita label timbul ----------

static func lebar_pita(teks: String, uk: int) -> float:
	var f := Hud.huruf("cat")
	var w := uk * 1.0
	for h in teks.to_upper():
		w += f.get_string_size(h, HORIZONTAL_ALIGNMENT_LEFT, -1, uk).x + uk * 0.14
	return w


## Mengembalikan lebar pita. pos = pojok kiri atas, atau kanan atas kalau kanan.
static func pita_di(c: CanvasItem, pos: Vector2, teks: String, uk: int, warna := PITA_HITAM, kanan := false) -> float:
	var f := Hud.huruf("cat")
	var w := lebar_pita(teks, uk)
	var t := uk * 1.6
	if kanan:
		pos.x -= w
	var tepi := PackedVector2Array([pos, pos + Vector2(w - 2, 0), pos + Vector2(w, t), pos + Vector2(2, t)])
	c.draw_colored_polygon(tepi * Transform2D(0, Vector2(-3, -4)), Color(0, 0, 0, 0.45))
	c.draw_colored_polygon(tepi, warna)
	c.draw_line(pos + Vector2(1, 1.5), pos + Vector2(w - 2, 1.5), Color(1, 1, 1, 0.22), 1.5)
	c.draw_line(pos + Vector2(2, t - 1), pos + Vector2(w - 1, t - 1), Color(0, 0, 0, 0.35), 2.0)
	var x := pos.x + uk * 0.55
	var i := 0
	for h in teks.to_upper():
		var goyang := sin(i * 2.4 + teks.length()) * uk * 0.045   # huruf cetak timbul tidak pernah lurus benar
		var p := Vector2(x, pos.y + uk * 1.16 + goyang)
		c.draw_string_outline(f, p, h, HORIZONTAL_ALIGNMENT_LEFT, -1, uk, 3, Color(warna.lightened(0.45), 0.35))
		c.draw_string(f, p, h, HORIZONTAL_ALIGNMENT_LEFT, -1, uk, Color("f3eee2"))
		x += f.get_string_size(h, HORIZONTAL_ALIGNMENT_LEFT, -1, uk).x + uk * 0.14
		i += 1
	return w


class Pita extends Control:
	var uk := 18
	var warna := PITA_HITAM:
		set(v):
			warna = v
			queue_redraw()
	var teks := "":
		set(v):
			if v != teks:
				teks = v
				update_minimum_size()
				queue_redraw()

	func _init(t := "", u := 18, w := PITA_HITAM) -> void:
		uk = u
		teks = t
		warna = w
		mouse_filter = MOUSE_FILTER_IGNORE

	func _get_minimum_size() -> Vector2:
		return Vector2(Benda.lebar_pita(teks, uk), uk * 1.6)

	func _draw() -> void:
		Benda.pita_di(self, Vector2.ZERO, teks, uk, warna)


# ---------- rak kunci ----------

## Papan kunci di meja pengelola. isi: [[teks, aksi], ...]; sisa paku dibiarkan kosong.
static func rak(isi: Array, paku := 0) -> Rak:
	return Rak.new(isi, maxi(paku, isi.size()))


class Rak extends Control:
	const LEBAR := 92
	var kunci: Array[Kunci] = []
	var _paku := 0

	func _init(isi: Array, paku: int) -> void:
		_paku = paku
		custom_minimum_size = Vector2(paku * LEBAR + 32, 176)
		size = custom_minimum_size
		size_flags_horizontal = SIZE_SHRINK_BEGIN
		for i in isi.size():
			var k := Kunci.new(isi[i][0], PLASTIK[i % PLASTIK.size()])
			k.pressed.connect(isi[i][1])
			k.position = Vector2(16 + i * LEBAR, 14)
			add_child(k)
			kunci.append(k)

	func _draw() -> void:
		var acak := RandomNumberGenerator.new()
		acak.seed = 11
		var uk := size
		draw_rect(Rect2(Vector2(7, 9), uk), Color(0, 0, 0, 0.5))
		for i in 3:
			var r := Rect2(0, i * uk.y / 3.0, uk.x, uk.y / 3.0 - 1.0)
			draw_rect(r, KAYU.darkened(acak.randf_range(0.0, 0.16)))
			for j in 9:   # serat
				var p := r.position + Vector2(acak.randf_range(4, uk.x * 0.75), acak.randf_range(5, r.size.y - 5))
				draw_line(p, p + Vector2(acak.randf_range(30, uk.x * 0.22), acak.randf_range(-2, 2)), Color(0, 0, 0, 0.22), 1.0)
		draw_line(Vector2(0, 1), Vector2(uk.x, 1), Color(1, 1, 1, 0.12), 2.0)
		var f := Hud.huruf("cat")
		for i in _paku:
			var x := 16.0 + (i + 0.5) * LEBAR
			var tujuh := i == 6
			draw_string(f, Vector2(x - 20, 21), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 15, Color("d2553f") if tujuh else Color(Hud.KREM, 0.75))
			if i >= kunci.size():
				# Bekas gantungan: kayunya lebih gelap di tempat kunci lama tergantung.
				draw_rect(Rect2(x - 30, 58, 60, 56), Color(0, 0, 0, 0.16))
				draw_line(Vector2(x, 114), Vector2(x - 4, 152), Color(0, 0, 0, 0.16), 9.0)
				if tujuh:
					for s in 5:
						draw_line(Vector2(x - 22 + s * 8, 62 + (s % 2) * 9), Vector2(x - 28 + s * 11, 128 - (s % 3) * 12), Color(0.72, 0.56, 0.4, 0.5), 1.6, true)
				draw_circle(Vector2(x, 36), 5.0, Color("1a120c"))
				draw_circle(Vector2(x - 1, 35), 2.4, Color("8d8a84"))


class Kunci extends Button:
	var _baris: PackedStringArray
	var _plastik: Color
	var _sudut := 0.0
	var _laju := 0.0
	var _pilih := 0.0

	func _init(t: String, w: Color) -> void:
		_baris = t.split(" ")
		_plastik = w
		accessibility_name = t
		size = Vector2(Rak.LEBAR, 156)
		pivot_offset = Vector2(Rak.LEBAR / 2.0, 22)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for s in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		_laju = randf_range(-0.8, 0.8)
		mouse_entered.connect(Benda.sorot.bind(self))
		focus_entered.connect(func() -> void:
			_laju += 1.7 if randf() < 0.5 else -1.7
			z_index = 1
			set_process(true))
		focus_exited.connect(func() -> void:
			z_index = 0
			set_process(true))
		pressed.connect(func() -> void: Sfx.play("kunci", null, -6.0))

	func _process(dt: float) -> void:
		dt = minf(dt, 0.033)
		_laju += (-70.0 * _sudut - 3.0 * _laju) * dt
		_sudut += _laju * dt
		_pilih = move_toward(_pilih, 1.0 if has_focus() else 0.0, dt * 7.0)
		if absf(_sudut) + absf(_laju) < 0.004 and _pilih == float(has_focus()):
			_sudut = 0.0
			set_process(false)
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(size.x / 2.0, 22)
		var s := Vector2.ONE * (1.0 + 0.14 * _pilih)
		var redup := 0.32 * (1.0 - _pilih)
		draw_circle(c, 5.0, Color("1a120c"))
		# anak kunci
		draw_set_transform(c, _sudut * 1.4 + 0.2, s)
		var logam := KUNINGAN.darkened(redup)
		draw_circle(Vector2(0, 38), 13.0, logam)
		draw_line(Vector2(0, 48), Vector2(0, 118), logam.darkened(0.45), 9.0)
		draw_line(Vector2(-1, 48), Vector2(-1, 117), logam, 6.0)
		for g: Array in [[96, 9], [104, 13], [112, 8]]:
			draw_rect(Rect2(1, g[0], g[1], 5), logam)
		# gelang dan gantungan plastik
		draw_set_transform(c, _sudut, s)
		draw_arc(Vector2(0, 11), 10.0, 0, TAU, 20, Color("a8a49b").darkened(redup), 2.4, true)
		var badan := StyleBoxFlat.new()
		badan.set_corner_radius_all(9)
		badan.bg_color = Color(0, 0, 0, 0.4)
		draw_style_box(badan, Rect2(-35, 24, 76, 62))
		badan.bg_color = _plastik.darkened(redup)
		badan.border_color = Color("fff6dc") if _pilih > 0.5 else _plastik.lightened(0.2).darkened(redup)
		badan.set_border_width_all(3 if _pilih > 0.5 else 1)
		draw_style_box(badan, Rect2(-38, 20, 76, 62))
		draw_circle(Vector2(0, 26), 3.0, Color("14100c"))
		draw_rect(Rect2(-32, 33, 64, 43), Color("e9dfc4").darkened(redup * 0.8))
		var f := Hud.huruf("cat")
		for i in _baris.size():
			var y := 60.0 if _baris.size() == 1 else 51.0 + i * 18.0
			var uk := 16
			while uk > 11 and f.get_string_size(_baris[i], HORIZONTAL_ALIGNMENT_LEFT, -1, uk).x > 60.0:
				uk -= 1
			draw_string(f, Vector2(-32, y), _baris[i], HORIZONTAL_ALIGNMENT_CENTER, 64, uk, Hud.TINTA)
		draw_line(Vector2(-30, 37), Vector2(8, 34), Color(1, 1, 1, 0.35), 2.0)   # kilap plastik
		draw_set_transform(Vector2.ZERO)


# ---------- radio (setelan) ----------

## Volume, sensitivitas, kualitas, FPS. Tersimpan saat radionya ditutup.
static func radio() -> Control:
	var r := Control.new()
	r.custom_minimum_size = Vector2(600, 400)
	r.size = r.custom_minimum_size
	r.draw.connect(_gambar_radio.bind(r))
	var x := 222.0
	for d: Array in [["Volume", "volume", 0.0, 40.0], ["Mouse", "sens", 0.05, 164.0]]:
		var nama := Pita.new(d[0], 14)
		nama.position = Vector2(x, d[3])
		r.add_child(nama)
		var g := Skala.new()
		g.min_value = d[2]
		g.value = Net.cfg[d[1]]
		g.position = Vector2(x, d[3] + 27)
		g.accessibility_name = d[0]
		g.value_changed.connect(func(v: float) -> void:
			Net.cfg[d[1]] = v
			Sfx.apply_volume())
		r.add_child(g)
	_batas_fps(r, x, 288.0)
	var kualitas := Pita.new("Gambar", 14)
	kualitas.position = Vector2(20, 236)
	r.add_child(kualitas)
	var s := Saklar.new()
	s.position = Vector2(24, 268)
	r.add_child(s)
	var ket := Hud._label(r, "Bayangan ikut di\ngame berikutnya.", 14, Hud.KREM)
	ket.position = Vector2(24, 336)
	r.tree_exiting.connect(Net.save_cfg)
	return r


## Batas FPS: ketik angkanya lalu Terapkan (atau Enter), atau Maks untuk tanpa batas.
static func _batas_fps(r: Control, x: float, y: float) -> void:
	var nama := Pita.new("FPS", 14)
	nama.position = Vector2(x, y)
	r.add_child(nama)
	var isi := LineEdit.new()
	isi.max_length = 4
	isi.placeholder_text = "Maks"
	isi.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for d: Array in [["normal", Color("9c8148"), Color("8d877b")], ["focus", Color("e8b65a"), Color("fff6dc")]]:
		var b := Hud.kotak(d[1], 6, 4)
		b.border_color = d[2]
		b.set_border_width_all(3)
		isi.add_theme_stylebox_override(d[0], b)
	var pasang := func(n: int) -> void:
		Net.cfg.fps = clampi(n, 10, 1000) if n > 0 else 0    # di bawah 10 menu ini susah dipakai lagi
		Net.terap_gambar()
		isi.text = str(Net.cfg.fps) if n > 0 else ""
	var terapkan := func() -> void:
		var n := int(isi.text)
		pasang.call(n if n > 0 else int(Net.cfg.fps))    # bukan angka: kembali ke yang sedang berlaku
	isi.text_submitted.connect(func(_t: String) -> void: terapkan.call())
	isi.text = str(Net.cfg.fps) if int(Net.cfg.fps) > 0 else ""
	var tombol := Button.new()
	tombol.text = "Terapkan"
	tombol.pressed.connect(terapkan)
	var maks := Button.new()
	maks.text = "Maks"
	maks.pressed.connect(pasang.bind(0))
	for d: Array in [[isi, "FPS", 0.0, 100.0], [tombol, "Terapkan FPS", 112.0, 132.0], [maks, "FPS maksimal", 256.0, 96.0]]:
		var c: Control = d[0]
		c.accessibility_name = d[1]
		c.position = Vector2(x + d[2], y + 27)
		c.size = Vector2(d[3], 46)
		if c is Button:    # menyorot kotak ketik akan menahan fokus di sana
			c.mouse_entered.connect(sorot.bind(c))
		r.add_child(c)


static func _gambar_radio(r: Control) -> void:
	var b := StyleBoxFlat.new()
	b.set_corner_radius_all(16)
	b.bg_color = Color(0, 0, 0, 0.5)
	r.draw_line(Vector2(540, 6), Vector2(500, -210), Color("6d6a66"), 5.0, true)   # antena
	r.draw_line(Vector2(516, -122), Vector2(500, -210), Color("b9b5ad"), 3.0, true)
	r.draw_circle(Vector2(500, -210), 5.0, Color("b9b5ad"))
	r.draw_style_box(b, Rect2(8, 10, 600, 400))
	b.bg_color = Color("3a1f17")
	b.border_color = Color("6b4433")
	b.set_border_width_all(3)
	r.draw_style_box(b, Rect2(0, 0, 600, 400))
	b.set_corner_radius_all(8)
	b.bg_color = Color("16100d")
	b.border_color = Color("8d877b")
	b.set_border_width_all(2)
	r.draw_style_box(b, Rect2(20, 24, 180, 162))
	for i in 12:
		r.draw_line(Vector2(32, 38 + i * 12.2), Vector2(188, 38 + i * 12.2), Color("5c564c"), 5.0)
		r.draw_line(Vector2(32, 36.5 + i * 12.2), Vector2(188, 36.5 + i * 12.2), Color(1, 1, 1, 0.1), 1.0)
	r.draw_string(Hud.huruf("miring"), Vector2(26, 215), "Suara Malam", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("c9b98f"))
	for p: Vector2 in [Vector2(12, 12), Vector2(588, 12), Vector2(12, 388), Vector2(588, 388)]:
		r.draw_circle(p, 4.0, Color("8d877b"))
		r.draw_line(p - Vector2(3, 1), p + Vector2(3, 1), Color("2a2521"), 1.5)


## Jendela frekuensi radio dengan jarum merah.
class Skala extends HSlider:
	static var _kosong: ImageTexture

	func _init() -> void:
		if _kosong == null:
			_kosong = ImageTexture.create_from_image(Image.create(2, 46, false, Image.FORMAT_RGBA8))
		max_value = 1.0
		step = 0.01
		custom_minimum_size = Vector2(352, 50)
		size = custom_minimum_size
		for s in ["slider", "grabber_area", "grabber_area_highlight", "focus"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		for i in ["grabber", "grabber_highlight", "grabber_disabled"]:
			add_theme_icon_override(i, _kosong)
		mouse_entered.connect(Benda.sorot.bind(self))

	func _draw() -> void:
		var nyala := has_focus()
		draw_rect(Rect2(Vector2.ZERO, size).grow(3), Color("8d877b") if not nyala else Color("fff6dc"))
		draw_rect(Rect2(Vector2.ZERO, size), Color("e8b65a") if nyala else Color("9c8148"))
		draw_rect(Rect2(0, 0, size.x, 7), Color(0, 0, 0, 0.18))
		var f := Hud.huruf("cat")
		for i in 21:
			var v := i * 0.05
			if v < min_value - 0.001:
				continue
			var x := _x(v)
			var besar := i % 4 == 0
			draw_line(Vector2(x, 10), Vector2(x, 25 if besar else 18), Hud.TINTA, 2.0 if besar else 1.0)
			if besar:
				var a := str(i * 5)
				var w := f.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
				draw_string(f, Vector2(clampf(x - w / 2.0, 3, size.x - w - 3), 42), a, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Hud.TINTA)
		var j := _x(value)
		draw_rect(Rect2(j - 1, 2, 6, 26), Color(0, 0, 0, 0.3))
		draw_rect(Rect2(j - 2.5, 0, 5, 27), Color("b3180f"))

	func _x(v: float) -> float:
		return 1.0 + (v - min_value) / (max_value - min_value) * (size.x - 2.0)


## Saklar lampu dinding: atas tinggi, bawah ringan.
class Saklar extends Button:
	func _init() -> void:
		size = Vector2(110, 58)
		accessibility_name = "Kualitas gambar"
		for s in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_entered.connect(Benda.sorot.bind(self))
		pressed.connect(func() -> void:
			Net.cfg.kualitas = 1 - int(Net.cfg.kualitas)
			Sfx.play("click")
			queue_redraw()
			for w: WorldEnvironment in get_tree().root.find_children("*", "WorldEnvironment", true, false):
				if w.environment:
					w.environment.volumetric_fog_enabled = Net.cfg.kualitas == 1)

	func _draw() -> void:
		var tinggi: bool = Net.cfg.kualitas == 1
		var b := StyleBoxFlat.new()
		b.set_corner_radius_all(5)
		b.bg_color = Color("d9cfb6")
		b.border_color = Color("fff6dc") if has_focus() else Color("8d877b")
		b.set_border_width_all(3 if has_focus() else 1)
		draw_style_box(b, Rect2(0, 0, 40, 58))
		b.bg_color = Color("c2b797")
		b.set_border_width_all(1)
		b.border_color = Color("6f6752")
		draw_style_box(b, Rect2(9, 9, 22, 40))
		draw_rect(Rect2(10, 10 if tinggi else 29, 20, 19), Color("f4ecd6"))
		draw_rect(Rect2(10, 29 if tinggi else 10, 20, 19), Color("8f866c"))
		var f := Hud.huruf("cat")
		for d: Array in [["Tinggi", 22, tinggi], ["Ringan", 50, not tinggi]]:
			draw_string(f, Vector2(50, d[1]), d[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("ffd27a") if d[2] else Color(Hud.KREM, 0.55))
			if d[2]:
				draw_line(Vector2(50, d[1] + 4), Vector2(50 + f.get_string_size(d[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, d[1] + 4), Color("ffd27a"), 2.0)


# ---------- alat di layar main ----------

## Strip obat: tiap tablet sepersekian darah, yang sudah diminum tinggal foil robek.
static func strip(c: CanvasItem, isi: float, kolom := 5, baris := 2) -> void:
	var uk := Vector2(kolom * 28 + 10, baris * 23 + 10)
	c.draw_rect(Rect2(Vector2(4, 5), uk), Color(0, 0, 0, 0.5))
	c.draw_rect(Rect2(Vector2.ZERO, uk), Color("8f9391"))
	c.draw_rect(Rect2(Vector2.ZERO, uk), Color("c3c6c2"), false, 1.5)
	for i in int(uk.x / 7):   # gerigi foil
		c.draw_line(Vector2(3 + i * 7, 2), Vector2(3 + i * 7, uk.y - 2), Color(1, 1, 1, 0.07), 1.0)
	var sisa := ceili(clampf(isi, 0.0, 1.0) * kolom * baris)
	for i in kolom * baris:
		var p := Vector2(19 + (i % kolom) * 28, 16.5 + (i / kolom) * 23)
		if i < sisa:
			c.draw_circle(p + Vector2(-5, 1.5), 8.0, Color(0, 0, 0, 0.3))
			c.draw_circle(p + Vector2(5, 1.5), 8.0, Color(0, 0, 0, 0.3))
			c.draw_circle(p - Vector2(5, 0), 7.5, Color("b92c1f"), true, -1.0, true)
			c.draw_circle(p + Vector2(5, 0), 7.5, Color("ece3cb"), true, -1.0, true)
			c.draw_rect(Rect2(p + Vector2(-5, -7.5), Vector2(5, 15)), Color("b92c1f"))
			c.draw_rect(Rect2(p + Vector2(0, -7.5), Vector2(5, 15)), Color("ece3cb"))
			c.draw_line(p + Vector2(-7, -4), p + Vector2(6, -4), Color(1, 1, 1, 0.5), 2.0, true)
		else:
			var sobek := PackedVector2Array()
			for k in 11:
				sobek.append(p + Vector2.from_angle(k * TAU / 11.0) * Vector2(12.0, 8.0) * (0.72 + 0.28 * absf(sin(k * 2.7 + i))))
			c.draw_colored_polygon(sobek, Color("15110e"))
			sobek.append(sobek[0])
			c.draw_polyline(sobek, Color("d5d8d4"), 1.2, true)


## Baterai senter dengan garis penguji di badannya.
static func baterai(c: CanvasItem, isi: float, nyala: bool) -> void:
	var redup := 0.0 if nyala else 0.35
	c.draw_rect(Rect2(4, 5, 104, 28), Color(0, 0, 0, 0.5))
	c.draw_rect(Rect2(104, 8, 6, 12), Color("a8a49b").darkened(redup))
	c.draw_rect(Rect2(0, 0, 104, 28), Color("23211f"))
	c.draw_rect(Rect2(80, 0, 24, 28), Color("b8702f").darkened(redup))
	c.draw_rect(Rect2(0, 3, 104, 4), Color(1, 1, 1, 0.16))
	c.draw_string(Hud.huruf("cat"), Vector2(86, 20), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Hud.TINTA)
	var sisa := ceili(isi * 4.0)
	for i in 4:
		c.draw_rect(Rect2(8 + i * 17, 9, 14, 12), (Color("d2553f") if sisa == 1 else Color("e2c35a")).darkened(redup) if i < sisa else Color("3a3632"))


## Peluru di magasin, satu gambar per butir, rata kanan di x = 0.
static func peluru(c: CanvasItem, senjata: int, isi: int, muat: int) -> void:
	var l := 11.0 if senjata == 1 else 19.0
	for i in muat:
		var x := -l * (muat - i)
		if i >= isi:
			c.draw_rect(Rect2(x + 1, 24, l - 3, 7), Color(0, 0, 0, 0.5))
			c.draw_rect(Rect2(x + 1, 24, l - 3, 7), Color(Hud.REDUP, 0.6), false, 1.0)
		elif senjata == 1:
			c.draw_rect(Rect2(x + 3, 3, 7, 30), Color(0, 0, 0, 0.45))
			c.draw_circle(Vector2(x + 4.5, 7), 3.4, Color("a35a34"), true, -1.0, true)
			c.draw_rect(Rect2(x + 1, 8, 7, 5), Color("a35a34"))
			c.draw_rect(Rect2(x + 0.5, 12, 8, 19), Color("c39a45"))
			c.draw_rect(Rect2(x + 2, 12, 2, 17), Color(1, 1, 1, 0.35))
		else:
			c.draw_rect(Rect2(x + 4, 2, 15, 32), Color(0, 0, 0, 0.45))
			c.draw_rect(Rect2(x + 1, 0, 15, 23), Color("a32a1d"))
			c.draw_rect(Rect2(x + 4, 0, 3, 23), Color(1, 1, 1, 0.25))
			c.draw_rect(Rect2(x, 22, 17, 9), Color("c39a45"))


## Paraf penghuni di buku tamu, bentuknya tetap untuk nama yang sama.
static func paraf(c: CanvasItem, pos: Vector2, nama: String) -> void:
	var acak := RandomNumberGenerator.new()
	acak.seed = nama.hash()
	var a := acak.randf_range(20, 34)
	var fase := acak.randf_range(0.2, 1.6)
	var t := acak.randf_range(13, 18)
	var garis := PackedVector2Array()
	for i in 120:   # ikal yang mengecil, ditutup tarikan balik di bawahnya
		var k := i / 100.0
		if k <= 1.0:
			garis.append(pos + Vector2(k * 76 + sin(k * a) * 9, -10 + cos(k * a * 0.93 + fase) * t * (1.0 - k * 0.65)))
		else:
			garis.append(garis[100].lerp(pos + Vector2(6, 7), (k - 1.0) * 5.0))
	c.draw_polyline(garis, Color("27407a"), 2.0, true)


## Potongan selotip di tepi atas kertas.
static func selotip(c: CanvasItem, tengah: Vector2, sudut := -0.06, uk := Vector2(84, 24)) -> void:
	c.draw_set_transform(tengah, sudut)
	c.draw_rect(Rect2(-uk / 2, uk), Color(0.86, 0.8, 0.58, 0.62))
	c.draw_line(Vector2(-uk.x / 2, -uk.y / 2 + 3), Vector2(uk.x / 2, -uk.y / 2 + 3), Color(1, 1, 1, 0.3), 1.0)
	c.draw_set_transform(Vector2.ZERO)
