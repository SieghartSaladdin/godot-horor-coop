class_name Setelan
## Papan setelan, dipakai menu utama dan jeda: dua meter yang jarumnya bisa digeser, sakelar gambar, dan pencacah FPS.
## Tersimpan saat papannya ditutup.

const UK := Vector2(620, 400)
const KOLOM := 292.0      # tepi kiri kolom kanan
const SEL := Vector2(26, 44)
const FPS_Y := 288.0


static func papan() -> Control:
	var r := Control.new()
	r.custom_minimum_size = UK
	r.size = UK
	r.theme = Konsol.tema()
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.draw.connect(_gambar.bind(r))
	for d: Array in [["Volume", "volume", 0.0, 24.0], ["Mouse", "sens", 0.05, 208.0]]:
		var m := Meter.new()
		m.name = d[0]
		m.accessibility_name = d[0]
		m.min_value = d[2]
		m.value = Net.cfg[d[1]]
		m.position = Vector2(28, d[3])
		m.value_changed.connect(func(v: float) -> void:
			Net.cfg[d[1]] = v
			Sfx.apply_volume())
		r.add_child(m)
	var k := Kualitas.new()
	k.name = "Kualitas"
	k.position = Vector2(KOLOM, 69)
	r.add_child(k)
	_batas_fps(r)
	# Kiri dan kanan dipakai menggeser nilai, jadi atas dan bawah harus melewati semua alat.
	for d: Array in [["Volume", "Terapkan", "Mouse"], ["Mouse", "Volume", "Kualitas"], ["Kualitas", "Mouse", "Terapkan"], ["FPS", "Kualitas", ""], ["Terapkan", "Kualitas", ""], ["Maks", "Kualitas", ""]]:
		var c: Control = r.get_node(d[0] as String)
		if d[1] != "":
			c.focus_neighbor_top = NodePath("../" + d[1])
		if d[2] != "":
			c.focus_neighbor_bottom = NodePath("../" + d[2])
	r.tree_exiting.connect(Net.save_cfg)
	return r


## Batas FPS: ketik angkanya lalu Terapkan (atau Enter), atau Maks untuk tanpa batas.
static func _batas_fps(r: Control) -> void:
	var isi := Pencacah.new()
	var pasang := func(n: int) -> void:
		Net.cfg.fps = clampi(n, 10, 1000) if n > 0 else 0    # di bawah 10 menu ini susah dipakai lagi
		Net.terap_gambar()
		isi.text = str(Net.cfg.fps) if n > 0 else ""
	var terapkan := func() -> void:
		var n := int(isi.text)
		pasang.call(n if n > 0 else int(Net.cfg.fps))    # bukan angka: kembali ke yang sedang berlaku
	isi.text_submitted.connect(func(_t: String) -> void: terapkan.call())
	isi.text = str(Net.cfg.fps) if int(Net.cfg.fps) > 0 else ""
	isi.name = "FPS"
	isi.accessibility_name = "FPS"
	isi.position = Vector2(KOLOM, FPS_Y)
	r.add_child(isi)
	for d: Array in [["Terapkan", "Terapkan FPS", terapkan, 116.0, 102.0], ["Maks", "FPS maksimal", pasang.bind(0), 228.0, 72.0]]:
		var b := Button.new()
		b.name = d[0]
		b.text = d[0]
		b.accessibility_name = d[1]
		b.pressed.connect(d[2])
		b.pressed.connect(Sfx.play.bind("saklar", null, -10.0))
		b.position = Vector2(KOLOM + d[3], FPS_Y)
		b.size = Vector2(d[4], SEL.y)
		b.mouse_entered.connect(Konsol.sorot.bind(b))    # kotak ketiknya sengaja tidak ikut: ia akan menahan fokus
		r.add_child(b)


static func _gambar(r: Control) -> void:
	Konsol.pelat(r, Rect2(Vector2.ZERO, UK))
	r.draw_texture_rect(MenuMeja.turun(), Rect2(Vector2.ZERO, UK), false, Color(0, 0, 0, 0.35))
	r.draw_string(Konsol.huruf("baca"), Vector2(KOLOM, 146), "Bayangan ikut di game berikutnya.", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Konsol.GADING)
	Konsol.label_di(r, Vector2(KOLOM, 252), "Batas FPS", 15)


## Meter jarum yang nilainya digeser langsung di piringannya. Di bawahnya pelat nama dengan angka tepatnya.
class Meter extends HSlider:
	const PIRING := Vector2(240, 138)
	static var _kosong: ImageTexture
	var _n := Vector2.ZERO
	var _geser := false

	func _init() -> void:
		if _kosong == null:
			_kosong = ImageTexture.create_from_image(Image.create(2, 2, false, Image.FORMAT_RGBA8))
		max_value = 1.0
		step = 0.01
		custom_minimum_size = Vector2(240, 168)
		size = custom_minimum_size
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for s in ["slider", "grabber_area", "grabber_area_highlight", "focus"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		for i in ["grabber", "grabber_highlight", "grabber_disabled"]:
			add_theme_icon_override(i, _kosong)
		mouse_entered.connect(Konsol.sorot.bind(self))
		focus_entered.connect(Sfx.play.bind("click", null, -20.0))

	func _gui_input(ev: InputEvent) -> void:
		var tombol := ev as InputEventMouseButton
		if tombol and tombol.button_index == MOUSE_BUTTON_LEFT:
			_geser = tombol.pressed
			if _geser:
				grab_focus()
		elif not (ev is InputEventMouseMotion and _geser):
			return
		if _geser:
			value = _nilai_di((ev as InputEventMouse).position)
		accept_event()

	## Nilai yang ditunjuk jarum kalau ujungnya ditarik ke titik p.
	func _nilai_di(p: Vector2) -> float:
		var a := (p - PIRING * Vector2(0.5, 0.87)).angle()    # poros dan busur Konsol.meter
		if a > 0.0:
			a = -PI if a > PI / 2 else 0.0
		return clampf(inverse_lerp(-PI * 0.86, -PI * 0.14, a), 0.0, 1.0)

	func _process(dt: float) -> void:
		_n = MenuMeja.pegas(_n, value, dt)
		queue_redraw()

	func _draw() -> void:
		Konsol.meter(self, Rect2(Vector2.ZERO, PIRING), _n.x, [0, 25, 50, 75, 100], "", 0.0, 1.0 if has_focus() else 0.62)
		draw_rect(Rect2(0, PIRING.y, size.x, size.y - PIRING.y), Konsol.BAKELIT)
		draw_string(Konsol.huruf("pelat"), Vector2(10, 160), accessibility_name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Konsol.GADING)
		draw_string(Konsol.huruf("ketik_tebal"), Vector2(0, 160), str(roundi(value * 100.0)), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 19, Konsol.AMBER)
		if has_focus():
			MenuMeja.bingkai(self, Rect2(Vector2.ZERO, size))


## Sakelar tuas dua arah: kiri ringan, kanan tinggi.
class Kualitas extends Button:
	var _n := Vector2(float(Net.cfg.kualitas), 0.0)

	func _init() -> void:
		size = Vector2(300, 56)
		accessibility_name = "Kualitas gambar"
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for s in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_entered.connect(Konsol.sorot.bind(self))
		focus_entered.connect(Sfx.play.bind("click", null, -20.0))
		pressed.connect(func() -> void:
			Net.cfg.kualitas = 1 - int(Net.cfg.kualitas)
			Sfx.play("saklar", null, -6.0)
			for w: WorldEnvironment in get_tree().root.find_children("*", "WorldEnvironment", true, false):
				if w.environment:
					w.environment.volumetric_fog_enabled = Net.cfg.kualitas == 1)

	func _process(dt: float) -> void:
		_n = MenuMeja.pegas(_n, float(Net.cfg.kualitas), dt * 2.0)
		queue_redraw()

	func _draw() -> void:
		var tinggi: bool = int(Net.cfg.kualitas) == 1
		var f := Konsol.huruf("pelat")
		Konsol.lekuk(self, Rect2(Vector2.ZERO, size))
		draw_string(f, Vector2(0, 17), "GAMBAR", HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Konsol.REDUP)
		for d: Array in [["RINGAN", 14.0, HORIZONTAL_ALIGNMENT_LEFT, not tinggi, 20.0], ["TINGGI", 0.0, HORIZONTAL_ALIGNMENT_RIGHT, tinggi, 280.0]]:
			draw_string(f, Vector2(d[1], 44), d[0], d[2], size.x - 14, 20, Konsol.AMBER if d[3] else Konsol.REDUP)
			Konsol.lampu(self, Vector2(d[4], 14), 4.5, Konsol.AMBER, float(d[3]))
		var y := 36.0
		var x := lerpf(116, 184, _n.x)
		var poros := Vector2(150, y)
		draw_circle(poros, 14.0, Konsol.KROM.darkened(0.55))
		draw_circle(poros, 11.0, Color("0b0d0d"))
		var tuas := PackedVector2Array([Vector2(150, y - 5), Vector2(x, y - 8), Vector2(x, y + 8), Vector2(150, y + 5)])
		if absf(x - 150.0) > 1.0:    # tegak lurus ke layar: tuasnya tidak punya luas
			draw_colored_polygon(tuas, Konsol.KROM.darkened(0.25))
			draw_line(tuas[0] + Vector2(0, 2), tuas[1] + Vector2(0, 3), Color(1, 1, 1, 0.45), 2.0)
			draw_line(tuas[3], tuas[2], Color(0, 0, 0, 0.5), 2.0)
		draw_circle(Vector2(x, y), 9.5, Konsol.KROM.darkened(0.35))
		draw_circle(Vector2(x, y - 1), 7.5, Konsol.KROM)
		if has_focus():
			MenuMeja.bingkai(self, Rect2(Vector2.ZERO, size))


## Pencacah empat roda angka yang bisa diketik. Tulisan bawaan LineEdit bening; angkanya digambar satu per roda.
class Pencacah extends MenuMeja.Isian:
	func _init() -> void:
		size = Vector2(SEL.x * 4.0, SEL.y)
		max_length = 4
		alignment = HORIZONTAL_ALIGNMENT_RIGHT
		select_all_on_focus = true    # angka baru langsung menggantikan yang lama
		add_theme_constant_override("minimum_character_width", 0)
		for s in ["normal", "focus", "read_only"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		for w in ["font_color", "font_selected_color", "font_uneditable_color", "caret_color", "selection_color"]:
			add_theme_color_override(w, Color.TRANSPARENT)

	func _draw() -> void:
		Konsol.lekuk(self, Rect2(Vector2.ZERO, size), Color.BLACK)
		var isi := (text if text != "" else "Maks").lpad(4)
		var f := Konsol.huruf("ketik_tebal")
		for i in 4:
			var r := Rect2(i * SEL.x + 1, 2, SEL.x - 2, SEL.y - 4)
			var pilih := has_selection() and i - 4 + text.length() >= get_selection_from_column() and i - 4 + text.length() < get_selection_to_column()
			draw_rect(r, Color("6b4a12") if pilih else Color("20262a"))
			draw_string(f, Vector2(r.position.x, 32), isi[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 27 if text != "" else 22, Konsol.GADING if text != "" else Konsol.AMBER)
			# lengkung roda: gelap di atas dan bawah
			draw_texture_rect(MenuMeja.turun(), Rect2(r.position + Vector2(0, 26), Vector2(r.size.x, 14)), false, Color(0, 0, 0, 0.7))
			draw_texture_rect(MenuMeja.turun(), Rect2(r.position + Vector2(0, 12), Vector2(r.size.x, -12)), false, Color(0, 0, 0, 0.7))
		if has_focus():
			MenuMeja.bingkai(self, Rect2(Vector2.ZERO, size))
			draw_rect(Rect2((4 - text.length() + caret_column) * SEL.x - 1, 6, 2, SEL.y - 12), Konsol.AMBER)
