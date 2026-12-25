class_name MenuLobi
## Alat khusus lobi: rak kartu hadir dan tombol tingkat kesulitan.


## Rak empat kartu hadir. Petugas yang datang punya kartu bercap jam datang dan lampu hijau.
class Rak extends Control:
	const UK := Vector2(740, 392)
	const SLOT := Vector2(166, 300)
	const KARTU := Vector2(148, 262)
	const DASAR := Color("c4bda6")
	const CAP := Color("27337a")
	var _jam := {}                        # id: jam datang
	var _masuk: Array[float] = []         # 0..1 per slot, kartu turun ke raknya

	func _init() -> void:
		custom_minimum_size = UK
		size = UK
		mouse_filter = MOUSE_FILTER_IGNORE
		_masuk.resize(Net.MAX)
		_masuk.fill(0.0)

	func _process(dt: float) -> void:
		for i in Net.MAX:
			var ke := 1.0 if i < Net.names.size() else 0.0
			if _masuk[i] != ke:
				_masuk[i] = move_toward(_masuk[i], ke, dt * 4.0)
				if _masuk[i] == 1.0:
					Sfx.play("saklar", null, -18.0)
				queue_redraw()

	func _draw() -> void:
		var ids := Net.names.keys()
		ids.sort()
		Konsol.pelat(self, Rect2(Vector2.ZERO, UK))
		draw_texture_rect(MenuMeja.turun(), Rect2(Vector2.ZERO, UK), false, Color(0, 0, 0, 0.35))
		Konsol.label_di(self, Vector2(28, 16), "Kartu hadir", 19)
		draw_string(Konsol.huruf("pelat"), Vector2(28, 38), "%d DARI %d HADIR" % [ids.size(), Net.MAX], HORIZONTAL_ALIGNMENT_RIGHT, UK.x - 56, 19, Konsol.GADING)
		for i in Net.MAX:
			var p := Vector2(26 + i * (SLOT.x + 8), 66)
			Konsol.lekuk(self, Rect2(p, SLOT))
			if i < ids.size():
				var id: int = ids[i]
				if not _jam.has(id):
					var t := Time.get_time_dict_from_system()
					_jam[id] = "%02d.%02d" % [t.hour, t.minute]
				var n := ease(_masuk[i], 0.35)
				draw_set_transform(p + Vector2(9, 12 - 46.0 * (1.0 - n)))
				_kartu(Net.names[id], _jam[id], id == Net.my_id(), n)
				draw_set_transform(Vector2.ZERO)
			else:
				draw_string(Konsol.huruf("baca"), p + Vector2(0, 128), "belum hadir", HORIZONTAL_ALIGNMENT_CENTER, SLOT.x, 18, Konsol.REDUP)
			# saku penahan kartu
			var s := Rect2(p + Vector2(0, SLOT.y - 56), Vector2(SLOT.x, 56))
			draw_texture_rect(MenuMeja.turun(), Rect2(s.position - Vector2(0, 12), Vector2(s.size.x, 12)), false, Color(0, 0, 0, 0.5))
			draw_rect(s, Konsol.BAJA_TUA)
			draw_rect(Rect2(s.position, Vector2(s.size.x, 2)), Color(1, 1, 1, 0.22))
			Konsol.lampu(self, s.position + Vector2(24, 28), 7.0, Konsol.HIJAU, _masuk[i])
			draw_string(Konsol.huruf("pelat"), s.position + Vector2(44, 35), "PETUGAS %d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Konsol.GADING if i < ids.size() else Konsol.REDUP)

	func _kartu(nama: String, jam: String, aku: bool, n: float) -> void:
		var tinta := Color(Konsol.TINTA, n)
		draw_rect(Rect2(Vector2(3, 4), KARTU), Color(0, 0, 0, 0.5 * n))
		draw_rect(Rect2(Vector2.ZERO, KARTU), Color(DASAR, n))
		draw_rect(Rect2(0, 0, KARTU.x, 34), Color(Konsol.AMBER if aku else Konsol.PELAT_BIRU, n))
		draw_string(Konsol.huruf("pelat"), Vector2(0, 23), "KARTU KAMU" if aku else "REGU JAGA", HORIZONTAL_ALIGNMENT_CENTER, KARTU.x, 17, tinta if aku else Color(Konsol.GADING, n))
		for i in 5:
			draw_line(Vector2(10, 94 + i * 34), Vector2(KARTU.x - 10, 94 + i * 34), Color(Konsol.PELAT_BIRU, 0.4 * n), 1.0)
		var f := Konsol.huruf("ketik_tebal")
		var uk := 24
		while uk > 12 and f.get_string_size(nama, HORIZONTAL_ALIGNMENT_LEFT, -1, uk).x > KARTU.x - 16:
			uk -= 1
		draw_string(f, Vector2(0, 80), nama, HORIZONTAL_ALIGNMENT_CENTER, KARTU.x, uk, tinta)
		draw_string(Konsol.huruf("baca"), Vector2(12, 118), "Datang", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, tinta)
		draw_string(f, Vector2(0, 156), jam, HORIZONTAL_ALIGNMENT_CENTER, KARTU.x, 32, Color(CAP, n))


## Tiga tombol tekan berlampu; yang terpilih menyala dan tertahan ke dalam.
class Tingkat extends Control:
	const UK := Vector2(444, 392)

	func _init() -> void:
		custom_minimum_size = UK
		size = UK
		mouse_filter = MOUSE_FILTER_IGNORE
		for i in Net.TINGKAT.size():
			var b := Tuts.new(i)
			b.position = Vector2(24, 66 + i * 102)
			add_child(b)
		segarkan()

	func segarkan() -> void:
		queue_redraw()
		for b: Tuts in get_children():
			b.disabled = not Net.boleh_pilih()
			b.queue_redraw()

	func _draw() -> void:
		Konsol.pelat(self, Rect2(Vector2.ZERO, UK))
		draw_texture_rect(MenuMeja.turun(), Rect2(Vector2.ZERO, UK), false, Color(0, 0, 0, 0.35))
		Konsol.label_di(self, Vector2(28, 16), "Tingkat kesulitan", 19)
		if not Net.boleh_pilih():
			Konsol.label_di(self, Vector2(UK.x - 28, 19), "Dipilih tuan rumah", 15, Konsol.PELAT_MERAH, true)


class Tuts extends Button:
	const WARNA: Array[Color] = [Konsol.HIJAU, Konsol.AMBER, Konsol.MERAH]
	var _no := 0
	var _dalam := 0.0

	func _init(no: int) -> void:
		_no = no
		_dalam = float(Net.tingkat == no)
		accessibility_name = Net.TINGKAT[no].nama
		size = Vector2(396, 92)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for s in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_entered.connect(func() -> void:
			if not disabled:
				Konsol.sorot(self))
		focus_entered.connect(Sfx.play.bind("click", null, -20.0))
		pressed.connect(func() -> void:
			Sfx.play("saklar", null, -6.0)
			Net.pilih_tingkat(no))

	func _process(dt: float) -> void:
		var ke := 1.0 if Net.tingkat == _no or is_pressed() else 0.0
		if _dalam != ke:
			_dalam = move_toward(_dalam, ke, dt * 9.0)
			queue_redraw()

	func _draw() -> void:
		var pilih := Net.tingkat == _no
		Konsol.lekuk(self, Rect2(Vector2.ZERO, size))
		var r := Rect2(Vector2(4, 4), size - Vector2(8, 13)).grow(-1.5 * _dalam)
		r.position.y += 5.0 * _dalam
		var b := StyleBoxFlat.new()
		b.set_corner_radius_all(5)
		b.bg_color = Color("050706")
		draw_style_box(b, Rect2(r.position + Vector2(0, 7.0 * (1.0 - _dalam)), r.size))
		b.bg_color = Color("2c3133").darkened(0.3 * _dalam)
		b.border_color = Color("5b6266").darkened(0.35 * _dalam)
		b.set_border_width_all(1)
		draw_style_box(b, r)
		# lensa
		var l := Rect2(r.position + Vector2(14, (r.size.y - 48) / 2.0), Vector2(48, 48))
		var w := WARNA[_no]
		if pilih:
			b.shadow_color = Color(w, 0.4)
			b.shadow_size = 16
		b.bg_color = w if pilih else w.darkened(0.78)
		b.border_color = Konsol.KROM.darkened(0.3)
		b.set_border_width_all(2)
		draw_style_box(b, l)
		draw_texture_rect(MenuMeja.bulat(), l.grow(-3), false, Color(1, 1, 1, 0.6 if pilih else 0.08))
		draw_rect(Rect2(l.position + Vector2(6, 6), Vector2(16, 5)), Color(1, 1, 1, 0.3))
		var terang := pilih or not disabled
		draw_string(Konsol.huruf("pelat"), r.position + Vector2(80, 35), String(Net.TINGKAT[_no].nama).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Konsol.GADING if terang else Konsol.REDUP)
		draw_string(Konsol.huruf("baca"), r.position + Vector2(80, 61), Net.TINGKAT[_no].ket, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 88, 17, Konsol.GADING if terang else Konsol.REDUP)
		if has_focus():
			MenuMeja.bingkai(self, Rect2(Vector2.ZERO, size).grow(-3))
