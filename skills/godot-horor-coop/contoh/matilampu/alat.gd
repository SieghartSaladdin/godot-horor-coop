class_name Alat
## Alat ukur, tuts, dan jendela lampu yang dilihat pemain selama bermain. Gaya dasarnya dari Konsol; dipakai Hud.
## Pelatnya sengaja gelap dan hanya bagian kecilnya yang menyala, supaya layar tidak menerangi permainannya.

const AIR := Color("3f9f95")
const KACA := Color("0a0e0e")
const PELAT := Color("33433b")
const TAPE := Color("d3d2bb")     # pita telex

static var _pijar: GradientTexture2D


# ---------- bagian kecil ----------

## Pelat baja ukuran saku: bautnya ikut mengecil.
static func pelat(c: CanvasItem, r: Rect2, warna := PELAT) -> void:
	Konsol.pelat(c, r, warna, false)
	for p: Vector2 in [Vector2(8, 8), Vector2(r.size.x - 8, 8), Vector2(8, r.size.y - 8), r.size - Vector2(8, 8)]:
		Konsol.baut(c, r.position + p, 3.0)


static func lebar_tuts(teks: String, uk: int) -> float:
	return maxf(Konsol.huruf("pelat").get_string_size(teks.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, uk).x + uk * 0.95, uk * 1.7)


## Tuts bakelit berlampu. isi 0..1 = seberapa penuh lampunya selama ditahan. Mengembalikan lebarnya.
static func tuts(c: CanvasItem, pos: Vector2, teks: String, uk: int, isi := 0.0) -> float:
	var r := Rect2(pos, Vector2(lebar_tuts(teks, uk), uk * 1.7))
	var b := StyleBoxFlat.new()
	b.set_corner_radius_all(4)
	b.bg_color = Color(0, 0, 0, 0.5)
	c.draw_style_box(b, Rect2(r.position + Vector2(2, 3), r.size))
	b.bg_color = Color("3a2a10")
	b.border_color = Konsol.KROM.darkened(0.3)
	b.set_border_width_all(2)
	c.draw_style_box(b, r)
	var k := r.grow(-3)
	if isi > 0.0:
		c.draw_rect(Rect2(k.position, Vector2(k.size.x * minf(isi, 1.0), k.size.y)), Konsol.AMBER.darkened(0.12))
	c.draw_rect(Rect2(k.position, Vector2(k.size.x, 2)), Color(1, 1, 1, 0.16))
	var f := Konsol.huruf("pelat")
	var x := pos + Vector2(0, uk * 1.2)
	c.draw_string_outline(f, x, teks.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, uk, 4, Color(0.05, 0.03, 0.0, 0.9))
	c.draw_string(f, x, teks.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, uk, Konsol.AMBER.lightened(0.35))
	return r.size.x


## Jendela lampu tanda: kaca buram yang tulisannya terbaca karena lampu di belakangnya. nyala 0..1.
static func jendela(c: CanvasItem, r: Rect2, baris: PackedStringArray, warna: Color, nyala: float, uk := 15) -> void:
	c.draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.4))
	c.draw_rect(r, Color("23282a"))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color(1, 1, 1, 0.2))
	var k := r.grow(-3)
	c.draw_rect(k, warna.darkened(0.84).lerp(warna.darkened(0.5), nyala))
	if nyala > 0.0:    # lampunya di tengah, jadi tepi kacanya lebih gelap
		if _pijar == null:
			_pijar = GradientTexture2D.new()
			_pijar.gradient = Gradient.new()
			_pijar.gradient.set_color(0, Color.WHITE)
			_pijar.gradient.set_color(1, Color(1, 1, 1, 0))
			_pijar.width = 256
			_pijar.height = 48
			_pijar.fill = GradientTexture2D.FILL_RADIAL
			_pijar.fill_from = Vector2(0.5, 0.5)
			_pijar.fill_to = Vector2(1.08, 0.5)
		c.draw_texture_rect(_pijar, k, false, Color(warna.darkened(0.16), 0.8 * nyala))
	c.draw_rect(k, Color(0, 0, 0, 0.45), false, 2.0)
	var f := Konsol.huruf("pelat")
	var y := r.get_center().y - uk * 0.58 * baris.size() + uk * 0.94
	var tinta := Konsol.GADING    # kaca merah terlalu gelap untuk tulisan hitam
	if warna.get_luminance() > 0.5:
		tinta = Konsol.REDUP.lerp(Konsol.TINTA.darkened(0.7), smoothstep(0.3, 0.6, nyala))
	for b in baris:
		c.draw_string(f, Vector2(r.position.x, y), b.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, uk, tinta)
		y += uk * 1.16


# ---------- alat ukur ----------

## Tabung kaca berisi cairan. isi 0..1; getar menggoyang permukaannya. tegak = false untuk versi rebah.
static func tabung(c: CanvasItem, r: Rect2, isi: float, warna: Color, getar := 0.0, t := 0.0, tegak := true) -> void:
	c.draw_rect(r.grow(2), Color(0, 0, 0, 0.6))
	c.draw_rect(r, KACA)
	isi = clampf(isi, 0.0, 1.0)
	if not tegak:
		var p := r.size.x * isi
		c.draw_rect(Rect2(r.position, Vector2(p, r.size.y)), warna)
		c.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.62), Vector2(p, r.size.y * 0.38)), Color(0, 0, 0, 0.35))
		c.draw_rect(Rect2(r.position + Vector2(0, 1), Vector2(r.size.x, 1.5)), Color(1, 1, 1, 0.3))
		return
	var y := r.end.y - r.size.y * isi
	if isi > 0.0:
		var a := (1.0 + 5.0 * getar) * (r.size.x / 18.0)
		var kiri := clampf(y + sin(t * 9.0) * a, r.position.y, r.end.y)
		var kanan := clampf(y - sin(t * 9.0) * a, r.position.y, r.end.y)
		c.draw_colored_polygon([Vector2(r.position.x, kiri), Vector2(r.end.x, kanan), r.end + Vector2(0, 0.5), Vector2(r.position.x, r.end.y + 0.5)], warna)
		c.draw_line(Vector2(r.position.x, kiri), Vector2(r.end.x, kanan), warna.lightened(0.5), 2.0)
		if getar > 0.05:
			for i in 3:
				var naik := fposmod(t * (0.7 + i * 0.23) + i * 0.37, 1.0)
				c.draw_circle(Vector2(r.position.x + r.size.x * (0.3 + 0.2 * i), lerpf(r.end.y - 3, maxf(kiri, kanan) + 3, naik)), 1.6, Color(1, 1, 1, 0.4 * getar))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x * 0.24, r.size.y)), Color(0, 0, 0, 0.32))
	c.draw_rect(Rect2(Vector2(r.end.x - r.size.x * 0.18, r.position.y), Vector2(r.size.x * 0.18, r.size.y)), Color(0, 0, 0, 0.4))
	c.draw_rect(Rect2(r.position + Vector2(r.size.x * 0.32, 2), Vector2(maxf(r.size.x * 0.12, 1.0), r.size.y - 4)), Color(1, 1, 1, 0.22))


## Gelas duga: ketinggian air = nyawa. Skala di kanannya, daerah merah sampai `merah`.
static func gelas_duga(c: CanvasItem, r: Rect2, isi: float, getar: float, t: float, merah: float) -> void:
	tabung(c, r, isi, AIR if isi >= merah else Color("c8301f"), getar, t)
	for y: float in [r.position.y - 7, r.end.y - 1]:    # klem kuningan di kedua ujung
		c.draw_rect(Rect2(r.position.x - 4, y, r.size.x + 8, 8), Color("6f5a2c"))
		c.draw_rect(Rect2(r.position.x - 4, y, r.size.x + 8, 2), Color("b89a55"))
		c.draw_rect(Rect2(r.position.x - 4, y + 6, r.size.x + 8, 2), Color(0, 0, 0, 0.4))
	var x := r.end.x + 5
	c.draw_line(Vector2(x + 1, r.end.y - r.size.y * merah), Vector2(x + 1, r.end.y), Konsol.MERAH.darkened(0.25), 3.0)
	for i in 11:
		var y := roundf(r.end.y - r.size.y * i / 10.0)
		c.draw_line(Vector2(x, y), Vector2(x + (11 if i % 5 == 0 else 6), y), Color(Konsol.GADING, 0.85 if i % 5 == 0 else 0.45), 1.0)


## Meter jarum berwajah hitam: angkanya menyala dari belakang selama nyala > 0.
static func meter_gelap(c: CanvasItem, r: Rect2, nilai: float, nyala: float, merah: float) -> void:
	Konsol.lekuk(c, r, KACA.lerp(Color("2b1d09"), nyala))
	var pusat := Vector2(r.get_center().x, r.end.y - 7)
	var jari := minf(r.size.x * 0.46, r.size.y - 13)
	var arah := func(k: float) -> Vector2: return Vector2.from_angle(lerpf(-PI * 0.88, -PI * 0.12, k))
	var warna := Color(Konsol.KROM, 0.45).lerp(Konsol.AMBER, nyala)
	c.draw_arc(pusat, jari - 2.0, -PI * 0.88, lerpf(-PI * 0.88, -PI * 0.12, merah), 8, Konsol.MERAH.darkened(0.45 - 0.4 * nyala), 4.0, true)
	for i in 11:
		var d: Vector2 = arah.call(i / 10.0)
		c.draw_line(pusat + d * jari, pusat + d * (jari - (8.0 if i % 5 == 0 else 4.0)), warna, 2.0 if i % 5 == 0 else 1.0, true)
	var ujung: Vector2 = pusat + (arah.call(clampf(nilai, -0.03, 1.03)) as Vector2) * (jari - 3.0)
	c.draw_line(pusat, ujung, Color(Konsol.GADING, 0.55 + 0.45 * nyala), 2.0, true)
	c.draw_circle(pusat, 5.0, Color("2d3234"))
	c.draw_line(r.position + Vector2(5, 7), r.position + Vector2(r.size.x * 0.28, 4), Color(1, 1, 1, 0.14), 2.0)


## Saklar pilih tiga posisi, seperti pemilih tegangan. posisi boleh pecahan selama kenopnya berputar.
static func pemilih(c: CanvasItem, p: Vector2, jari: float, posisi: float, punya: Array) -> void:
	var sudut := func(i: float) -> Vector2: return Vector2.from_angle(-PI / 2 + (i - 1.0) * 0.95)
	var f := Konsol.huruf("pelat")
	for i in 3:
		var q: Vector2 = p + (sudut.call(i) as Vector2) * (jari + 11.0)
		var warna := Color(Konsol.GADING, 0.7) if punya[i] else Color(Konsol.GADING, 0.18)
		c.draw_string(f, q + Vector2(-10, 5), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 20, 14, Konsol.AMBER if roundi(posisi) == i else warna)
	c.draw_circle(p + Vector2(2, 3), jari + 1.0, Color(0, 0, 0, 0.5))
	c.draw_circle(p, jari, Konsol.KROM.darkened(0.55))
	c.draw_circle(p, jari - 2.0, Konsol.BAKELIT)
	var d: Vector2 = sudut.call(posisi)
	var s := d.orthogonal() * jari * 0.3
	c.draw_colored_polygon([p - d * jari * 0.9 - s, p - d * jari * 0.9 + s, p + d * jari * 0.95 + s * 0.6, p + d * jari * 0.95 - s * 0.6], Color("34393c"))
	c.draw_line(p + d * jari * 0.3, p + d * jari * 0.9, Konsol.AMBER, 2.5, true)


# ---------- benda yang berdiri sendiri ----------

class Tuts extends Control:
	var uk := 18
	var teks := ""
	var isi := 0.0:
		set(v):
			if v != isi:
				isi = v
				queue_redraw()

	func _init(t: String, u := 18) -> void:
		teks = t
		uk = u
		mouse_filter = MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(Alat.lebar_tuts(t, u), u * 1.7)
		size_flags_vertical = SIZE_SHRINK_CENTER

	func _draw() -> void:
		Alat.tuts(self, Vector2.ZERO, teks, uk, isi)


## Penghitung mekanik: roda angkanya berputar ke nilai baru.
class Penghitung extends Control:
	var uk := 22
	var digit := 2
	var warna := Konsol.GADING:
		set(v):
			if v != warna:
				warna = v
				queue_redraw()
	var nilai := 0:
		set(v):
			if v != nilai:
				nilai = v
				set_process(true)
	var _v := 0.0

	func _init(d: int, u: int) -> void:
		digit = d
		uk = u
		clip_contents = true
		mouse_filter = MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(d * roundf(u * 0.9) + 2, roundf(u * 1.4))
		size = custom_minimum_size

	func _process(dt: float) -> void:
		_v = move_toward(_v, nilai, dt * maxf(9.0, absf(nilai - _v) * 6.0))
		if is_equal_approx(_v, nilai):
			_v = nilai
			set_process(false)
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("050606"))
		var f := Konsol.huruf("pelat")
		var l := roundf(uk * 0.9)
		for i in digit:
			var p := pow(10, digit - 1 - i)
			# Roda di kiri baru bergerak selama roda di kanannya berpindah dari 9 ke 0.
			var v := floorf(_v / p) + clampf(fposmod(_v, p) - (p - 1.0), 0.0, 1.0) if p > 1.0 else _v
			var r := Rect2(2 + i * l, 2, l - 2, size.y - 4)
			draw_rect(r, Color("1d2123"))
			for k in 2:
				var y := size.y * 0.5 + uk * 0.36 + (k - fposmod(v, 1.0)) * size.y
				draw_string(f, Vector2(r.position.x, y), str(posmod(int(floorf(v)) + k, 10)), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, uk, warna)
			draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.2)), Color(0, 0, 0, 0.45))
			draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.82), Vector2(r.size.x, r.size.y * 0.18)), Color(0, 0, 0, 0.5))


## Deretan lampu kecil: penunjuk waktu (padam satu per satu) dan jumlah suara.
class Deret extends Control:
	const JARAK := 17.0
	var n := 12
	var warna := Konsol.AMBER
	var nyala := 0.0:
		set(v):
			if v != nyala:
				nyala = v
				queue_redraw()

	func _init(jumlah: int, w := Konsol.AMBER) -> void:
		n = jumlah
		warna = w
		mouse_filter = MOUSE_FILTER_IGNORE
		size_flags_horizontal = SIZE_SHRINK_CENTER
		size_flags_vertical = SIZE_SHRINK_CENTER
		custom_minimum_size = Vector2(n * JARAK, 18)

	func _draw() -> void:
		for i in n:
			Konsol.lampu(self, Vector2((i + 0.5) * JARAK, 9), 3.6, warna, clampf(nyala - i, 0.0, 1.0))


## Jendela lampu tanda untuk kabar singkat: berkedip saat menyala, padam, lalu hilang sendiri.
class Tanda extends Control:
	const LEBAR := 214.0
	const UK := 15
	var warna := Konsol.AMBER
	var _baris: PackedStringArray
	var _nyala := 0.0

	func _init(teks: String, w := Konsol.AMBER) -> void:
		warna = w
		mouse_filter = MOUSE_FILTER_IGNORE
		_baris = Alat.lipat(Konsol.huruf("pelat"), teks.to_upper(), UK, LEBAR - 22)
		custom_minimum_size = Vector2(LEBAR, 18 + _baris.size() * UK * 1.16)

	func _ready() -> void:
		var t := create_tween()
		for x: Array in [[1.0, 0.06], [0.15, 0.14], [1.0, 0.06], [0.15, 0.14], [1.0, 0.06]]:
			t.tween_method(_atur, 1.0 - x[0], x[0], x[1])
			t.tween_interval(0.07)
		t.tween_interval(2.2)
		t.tween_method(_atur, 1.0, 0.0, 0.35)
		t.tween_property(self, "modulate:a", 0.0, 0.4)
		t.tween_callback(queue_free)

	func _atur(v: float) -> void:
		_nyala = v
		queue_redraw()

	func _draw() -> void:
		Alat.jendela(self, Rect2(Vector2.ZERO, size), _baris, warna, _nyala, UK)


## Pita telex berisi tujuan: diketik huruf demi huruf, ditempel per baris seperti telegram, lalu meredup.
class Telegram extends Control:
	const UK := 17
	const LEBAR := 340.0
	const BARIS := 25.0
	const KEPALA := 27.0
	var _baris := PackedStringArray()
	var _l := 11.0
	var _total := 0
	var _n := 0.0
	var _umur := 0.0
	var _bunyi := 0.0

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		set_process(false)

	func tulis(teks: String) -> void:
		var f := Konsol.huruf("ketik_tebal")
		_l = f.get_string_size("M", HORIZONTAL_ALIGNMENT_LEFT, -1, UK).x
		_baris = Alat.lipat(f, teks, UK, LEBAR)
		_total = 0
		var terpanjang := 0
		for b in _baris:
			_total += b.length()
			terpanjang = maxi(terpanjang, b.length())
		custom_minimum_size = Vector2(maxf(terpanjang * _l + 44, 110), KEPALA + _baris.size() * BARIS)
		size = custom_minimum_size
		_n = 0.0
		_umur = 0.0
		_bunyi = 0.0
		set_process(true)

	func _process(dt: float) -> void:
		_umur += dt
		_bunyi -= dt
		if _n < _total:
			_n = minf(_n + dt * 46.0, _total)
			if _bunyi <= 0.0:
				_bunyi = 0.52
				Sfx.play("ketik", null, -17.0, 0.03)
		elif _umur > 6.0:
			set_process(false)
		queue_redraw()

	func _draw() -> void:
		var kedip := 1.0 if _umur < 4.5 and fposmod(_umur, 0.5) < 0.3 else 0.35
		Konsol.lampu(self, Vector2(9, 11), 4.5, Konsol.HIJAU, kedip)
		Konsol.label_di(self, Vector2(22, 1), "Tugas", 12)
		var f := Konsol.huruf("ketik_tebal")
		var sisa := int(_n)
		for i in _baris.size():
			if sisa <= 0:
				break
			var b := _baris[i].left(sisa)
			var mengetik := sisa < _baris[i].length()
			sisa -= _baris[i].length()
			var x: float = [0.0, 4.0, 1.5, 5.0][i % 4]    # ditempel tangan, jadi tepinya tidak rata
			var y := KEPALA + i * BARIS
			var w := 22.0 + b.length() * _l
			var miring := -3.0 if i % 2 else 3.0
			var kertas := PackedVector2Array([Vector2(x, y), Vector2(x + w + miring, y), Vector2(x + w - miring, y + 22), Vector2(x, y + 22)])
			draw_colored_polygon([kertas[0] + Vector2(2, 3), kertas[1] + Vector2(2, 3), kertas[2] + Vector2(2, 3), kertas[3] + Vector2(2, 3)], Color(0, 0, 0, 0.5))
			draw_colored_polygon(kertas, Alat.TAPE)
			draw_line(Vector2(x, y + 20), Vector2(x + w - miring, y + 20), Color("7fa07f", 0.6), 3.0)
			draw_circle(Vector2(x + 6, y + 6), 1.7, Color(0.03, 0.04, 0.04, 0.9))
			draw_circle(Vector2(x + 6, y + 14), 1.7, Color(0.03, 0.04, 0.04, 0.9))
			draw_string(f, Vector2(x + 13, y + 16), b, HORIZONTAL_ALIGNMENT_LEFT, -1, UK, Color("0b100e"))
			if mengetik:    # kepala cetak
				draw_rect(Rect2(x + w - 2, y - 2, 9, 26), Konsol.BAKELIT)
				draw_rect(Rect2(x + w - 2, y - 2, 9, 2), Konsol.KROM.darkened(0.3))


## Pelat nama interkom: lampu berwarna pembicaranya, kisi suara, dan nama.
class Interkom extends Control:
	const UK := 15
	var warna := Konsol.GADING
	var teks := "":
		set(v):
			teks = v
			custom_minimum_size = Vector2(Konsol.lebar_label(v, UK) + 62, UK * 1.6)
			queue_redraw()

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		size_flags_horizontal = SIZE_SHRINK_CENTER

	func _draw() -> void:
		var h := size.y
		var b := StyleBoxFlat.new()
		b.set_corner_radius_all(3)
		b.bg_color = Konsol.BAKELIT
		b.border_color = warna.darkened(0.45)
		b.set_border_width_all(1)
		draw_style_box(b, Rect2(Vector2.ZERO, size))
		Konsol.lampu(self, Vector2(14, h * 0.5), 4.5, warna, 1.0)
		draw_string(Konsol.huruf("pelat"), Vector2(28, UK * 1.16), teks.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, UK, warna.lerp(Konsol.GADING, 0.35))
		for i in 4:
			draw_line(Vector2(size.x - 30, 7 + i * 3.5), Vector2(size.x - 9, 7 + i * 3.5), Color(Konsol.KROM, 0.4), 1.5)


## Satu jawaban: tuts angka, pelat kalimat, dan nama pemain lain yang memilihnya.
class Jawaban extends Control:
	const UK := 19
	var teks := ""
	var no := 0
	var dipilih := false:
		set(v):
			dipilih = v
			queue_redraw()
	var suara := PackedStringArray():
		set(v):
			suara = v
			queue_redraw()

	func _init(i: int, t: String) -> void:
		no = i
		teks = t
		mouse_filter = MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(Konsol.huruf("baca_tebal").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, UK).x + 76, 34)

	func _draw() -> void:
		var w := Alat.tuts(self, Vector2(0, 1), str(no), UK, float(dipilih))
		var b := StyleBoxFlat.new()
		b.set_corner_radius_all(3)
		b.bg_color = Color(Konsol.BAKELIT, 0.93) if not dipilih else Color("2c2110")
		b.border_color = Konsol.AMBER if dipilih else Color("4a5255")
		b.set_border_width_all(1)
		draw_style_box(b, Rect2(w + 6, 1, size.x - w - 6, 32))
		draw_string(Konsol.huruf("baca_tebal"), Vector2(w + 20, 24), teks, HORIZONTAL_ALIGNMENT_LEFT, -1, UK, Konsol.GADING)
		var x := size.x + 8
		for s in suara:
			x += Konsol.label_di(self, Vector2(x, 6), s, 13, Konsol.PELAT_BIRU) + 5


# ---------- tulisan ----------

## Lipat kalimat per kata supaya tiap barisnya muat di `lebar`.
static func lipat(f: Font, teks: String, uk: int, lebar: float) -> PackedStringArray:
	var o := PackedStringArray()
	for alinea in teks.split("\n"):
		var baris := ""
		for kata in alinea.split(" ", false):
			var coba := kata if baris == "" else baris + " " + kata
			if baris != "" and f.get_string_size(coba, HORIZONTAL_ALIGNMENT_LEFT, -1, uk).x > lebar:
				o.append(baris)
				baris = kata
			else:
				baris = coba
		o.append(baris)
	return o
