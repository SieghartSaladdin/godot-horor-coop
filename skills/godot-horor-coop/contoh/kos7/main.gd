extends Node
## Menu, lobi, dan umur node Game. Di server dedicated hanya membuat dan menghapus Game.
## Argumen untuk tes: --solo  --join=<ip[:port]>  --nama=<x>  --auto-start

var _ui: CanvasLayer
var _isi: Control
var _latar: Node3D
var _kamera: Camera3D
var _level: Level
var _t := 0.0
var _kedip := 4.0
var _pesan := ""
var _daftar: Control
var _papan_tingkat: Control
var _mulai_otomatis := false
var _fps: Label
var _pemuat: Pemuat    # ada hanya selama game baru dibuka


func _ready() -> void:
	Net.started.connect(_mulai)
	Net.finished.connect(_selesai)
	Net.restarted.connect(_ulang)
	if Net.dedicated:
		return
	get_window().size_changed.connect(Net.terap_gambar)
	Net.terap_gambar()
	_pasang_fps()
	Net.lobby_changed.connect(_segarkan)
	Net.failed.connect(func(msg: String) -> void:
		_pesan = msg
		_menu())
	var masuk := ""
	var solo := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--nama="):
			Net.cfg.nama = Net.clean(a.get_slice("=", 1))
			Net.my_name = Net.cfg.nama
		elif a.begins_with("--join="):
			masuk = a.get_slice("=", 1)
		elif a == "--auto-start":
			_mulai_otomatis = true
		elif a == "--solo":
			solo = true
	if solo:
		Net.solo.call_deferred()
	elif masuk != "":
		_gabung.call_deferred(masuk)
	else:
		if DisplayServer.get_name() != "headless":
			_pemuat = Pemuat.new()
			add_child(_pemuat)
		_menu()


func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F3 and _fps:
		Net.cfg.lihat_fps = not Net.cfg.lihat_fps
		_fps.visible = Net.cfg.lihat_fps
		Net.save_cfg()
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F11:
		var penuh := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if penuh else DisplayServer.WINDOW_MODE_FULLSCREEN)


## Angka FPS dan ping di pojok kanan atas, di atas semua layar. F3 menyembunyikannya.
func _pasang_fps() -> void:
	var c := CanvasLayer.new()
	c.layer = 100
	add_child(c)
	_fps = Hud._label(c, "", 15, Hud.KREM)
	_fps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_fps.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_fps.offset_right = -10
	_fps.offset_top = 2
	_fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps.visible = Net.cfg.lihat_fps
	var t := Timer.new()
	t.autostart = true
	t.wait_time = 0.5
	t.ignore_time_scale = true
	t.timeout.connect(func() -> void: _fps.text = "%d FPS%s" % [Engine.get_frames_per_second(), Net.ping()])
	c.add_child(t)


func _process(dt: float) -> void:
	if _level == null:
		return
	_t += dt
	_gerakkan_kamera()
	_kedip -= dt
	if _kedip <= 0.0:
		_kedip = randf_range(6.0, 14.0)
		_level.flicker("kos", randf_range(0.5, 1.4))


func _gerakkan_kamera() -> void:
	var maju := 0.5 - 0.5 * cos(_t * 0.045)
	_kamera.position = Vector3(lerpf(2.5, 24.0, maju), 1.55 + sin(_t * 0.9) * 0.012, 5.0 + sin(_t * 0.21) * 0.12)
	_kamera.rotation = Vector3(-0.03, -PI / 2 + 0.16 + sin(_t * 0.13) * 0.05, sin(_t * 0.17) * 0.008)


# ---------- Game ----------

func _mulai() -> void:
	var lama := get_node_or_null("Game")
	if lama and not lama.is_queued_for_deletion():
		return
	_buang_ui()
	while has_node("Game"):   # nama "Game" harus kosong dulu, jalur RPC bergantung padanya
		await get_tree().process_frame
	if not Net.in_game:
		return
	var g := Game.new()
	g.name = "Game"
	add_child(g)


func _ulang() -> void:
	var g := get_node_or_null("Game")
	if g:
		g.queue_free()
	var tirai := CanvasLayer.new()
	if not Net.dedicated:
		tirai.layer = 20
		add_child(tirai)
		var hitam := ColorRect.new()
		hitam.color = Color.BLACK
		tirai.add_child(hitam)
		hitam.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _mulai()
	tirai.queue_free()


func _selesai() -> void:
	var g := get_node_or_null("Game")
	if g:
		g.queue_free()
	if not Net.dedicated:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_segarkan()


# ---------- tampilan ----------

func _segarkan() -> void:
	if Net.in_game:
		return
	if Net.names.is_empty():
		_menu()
	elif _daftar:
		_daftar.queue_redraw()
		_segarkan_tingkat()
	else:
		_lobi()
	if _mulai_otomatis and Net.names.has(Net.my_id()):
		_mulai_otomatis = false
		Net.request_start.call_deferred()


func _buang_ui() -> void:
	_daftar = null
	_papan_tingkat = null
	_isi = null
	_level = null
	if _ui:
		_ui.hide()
		_ui.queue_free()
		_ui = null
	if _latar:
		_latar.free()
		_latar = null


## Wadah kosong untuk satu tampilan; tampilan sebelumnya dibuang.
func _tampilan() -> Control:
	if _ui == null:
		_ui = CanvasLayer.new()
		add_child(_ui)
		var pasca := Hud.layar_pasca()
		_ui.add_child(pasca)
		var gradasi := GradientTexture2D.new()
		gradasi.gradient = Gradient.new()
		gradasi.gradient.set_color(0, Color(0.02, 0.018, 0.015, 0.9))
		gradasi.gradient.set_color(1, Color(0.02, 0.018, 0.015, 0.0))
		gradasi.gradient.set_offset(0, 0.25)
		var tirai := TextureRect.new()
		tirai.texture = gradasi
		tirai.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(tirai)
		tirai.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tirai.anchor_right = 0.75
		Sfx.loop("loop_hujan", -16.0)
		_buat_latar()
	if _isi:
		_isi.hide()
		_isi.queue_free()
	_daftar = null
	_papan_tingkat = null
	_isi = Control.new()
	_isi.theme = Hud.tema()
	_ui.add_child(_isi)
	_isi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return _isi


func _buat_latar() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var l := Node3D.new()
	_latar = l
	add_child(l)
	# Level berat dirakit: biarkan menu tergambar dulu.
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(l):
		return
	_kamera = Camera3D.new()
	_kamera.fov = 68.0
	l.add_child(_kamera)
	_t = 0.0
	_gerakkan_kamera()
	_kamera.make_current()
	var lv := Level.new()
	l.add_child(lv)
	lv.set_process(false)    # isinya belum lengkap
	lv.hide()    # tiap keadaan setengah jadi yang sempat tergambar menambah satu-dua detik penyiapan shader
	var langkah := lv.langkah()
	for i in langkah.size():
		langkah[i].call()
		if _pemuat:
			_pemuat.maju = (i + 1.0) / langkah.size()
			await get_tree().process_frame
			if not is_instance_valid(l):
				return
	lv.set_power(true)
	lv.set_process(true)
	lv.show()
	_level = lv
	if _pemuat:
		_pemuat.selesai()
		_pemuat = null


## Papan nama di atas, benda-benda lain ditaruh bebas di bawahnya.
func _meja(papan := true) -> Control:
	var t := _tampilan()
	if papan:
		var p := _papan_nama()
		p.position = Vector2(64, 32)
		t.add_child(p)
	return t


func _taruh(t: Control, benda: Control, x: float, y: float) -> void:
	benda.position = Vector2(x, y)
	t.add_child(benda)

func _menu() -> void:
	var t := _meja()
	var kartu := Hud.kertas(Vector2(590, 172))
	kartu.rotation_degrees = 0.7
	var isi := VBoxContainer.new()
	isi.add_theme_constant_override("separation", 5)
	kartu.add_child(isi)
	isi.position = Vector2(34, 26)
	isi.size = Vector2(522, 130)
	kartu.draw.connect(func() -> void:
		Benda.selotip(kartu, Vector2(70, 2), -0.12)
		Benda.selotip(kartu, Vector2(526, 3), 0.1))
	var nama := _baris_kolom(isi, "Nama penghuni", Net.my_name, "nama kamu", 16)
	var ip := _baris_kolom(isi, "Alamat server", Net.cfg.ip, "100.101.1.2", 64)
	var pesan := Hud._label(isi, _pesan if _pesan != "" else "Alamat server cukup diisi kalau ikut server teman.", 17, Hud.MERAH if _pesan != "" else Hud.TINTA)
	pesan.add_theme_constant_override("outline_size", 0)
	pesan.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _pesan != "":
		pesan.add_theme_font_override("font", Hud.huruf("tebal"))
		pesan.name = "Galat"
		_pesan = ""
	var masuk := func() -> void:
		Net.cfg.ip = ip.text.strip_edges()
		_simpan(nama.text)
		_gabung(ip.text)
	ip.text_submitted.connect(func(_s: String) -> void: masuk.call())
	var rak := Benda.rak([
		["Main sendiri", func() -> void:
			_simpan(nama.text)
			Net.sendiri()],
		["Buat room", func() -> void:
			_simpan(nama.text)
			Net.host()],
		["Gabung server", masuk],
		["Setelan", func() -> void:
			_simpan(nama.text)
			_setelan()],
		["Keluar", get_tree().quit]], 7)
	_taruh(t, rak, 64, 238)
	_taruh(t, kartu, 86, 452)
	rak.kunci[0].grab_focus()

func _simpan(nama: String) -> void:
	Net.cfg.nama = nama
	Net.save_cfg()


func _gabung(tulisan: String) -> void:
	var a := alamat(tulisan)
	if a.is_empty():
		_pesan = "Tulis IP server, misalnya 100.101.1.2 atau 100.101.1.2:7777."
		_menu()
		return
	var t := _meja()
	var k := Hud.kertas(Vector2(470, 128))
	k.rotation_degrees = -1.2
	k.draw.connect(func() -> void: Benda.selotip(k, Vector2(235, 2)))
	for d: Array in [["Mengetuk pintu %s" % tulisan.strip_edges(), "tebal", 23, 34], ["Menunggu jawaban server.", "serif", 18, 74]]:
		var l := Hud._label(k, d[0], d[2], Hud.TINTA)
		l.add_theme_font_override("font", Hud.huruf(d[1]))
		l.add_theme_constant_override("outline_size", 0)
		l.position = Vector2(32, d[3])
		l.size.x = 410
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_taruh(t, k, 72, 250)
	var rak := Benda.rak([["Batal", Net.leave]])
	_taruh(t, rak, 72, 410)
	rak.kunci[0].grab_focus()
	Net.join(a[0], a[1])


## "ip" atau "ip:port" → [ip, port]; kosong kalau tidak masuk akal.
static func alamat(s: String) -> Array:
	s = s.strip_edges()
	var port := Net.PORT
	if s.count(":") == 1:
		if not s.get_slice(":", 1).is_valid_int():
			return []
		port = int(s.get_slice(":", 1))
		s = s.get_slice(":", 0)
	if s == "" or " " in s or port < 1 or port > 65535:
		return []
	return [s, port]


func _setelan() -> void:
	var t := _meja(false)
	_taruh(t, Benda.radio(), 64, 114)
	var rak := Benda.rak([["Kembali", _segarkan]])
	_taruh(t, rak, 64, 524)
	rak.kunci[0].grab_focus()

func _lobi() -> void:
	var t := _tampilan()
	var k := Hud.kertas(Vector2(600, 380))
	k.rotation_degrees = -0.8
	_taruh(t, k, 64, 44)
	_daftar = k
	k.draw.connect(_gambar_buku)
	_taruh(t, _kertas_tingkat(), 700, 58)
	_segarkan_tingkat()
	var rak := Benda.rak([
		["Mulai", func() -> void:
			await _muat()
			Net.request_start()],
		["Keluar", Net.leave]])
	_taruh(t, rak, 64, 462)
	var ket := "Siapa pun boleh memilih tingkat dan menekan Mulai. Teman masih bisa menyusul di tengah permainan."
	if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		ket = "Kamu main sendiri."
	elif multiplayer.is_server():
		ket = "Teman masuk lewat IP Tailscale komputer ini, port %d. Mereka masih bisa menyusul di tengah permainan." % Net.PORT
	var l := Hud._label(t, ket, 18, Hud.KREM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = Vector2(310, 500)
	l.custom_minimum_size.x = 360
	l.size = Vector2(360, 0)
	rak.kunci[0].grab_focus()

## Tingkat kesulitan: tiga baris di secarik kertas, yang terpilih dilingkari.
func _kertas_tingkat() -> Control:
	var k := Hud.kertas(Vector2(400, 330))
	k.rotation_degrees = 1.4
	_papan_tingkat = k
	k.draw.connect(func() -> void:
		Benda.selotip(k, Vector2(200, 2), 0.05)
		k.draw_string(Hud.huruf("tebal"), Vector2(34, 56), "Tingkat kesulitan", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Hud.TINTA)
		var y := 84.0 + Net.tingkat * 74.0
		var acak := RandomNumberGenerator.new()
		acak.seed = 5 + Net.tingkat
		var garis := PackedVector2Array()
		for i in 27:   # satu putaran lebih sedikit, seperti digores bolpoin
			var a := -2.4 + i * TAU / 24.0
			garis.append(Vector2(200, y + 33) + Vector2(cos(a) * (184 + acak.randf_range(-2, 2) + i * 0.15), sin(a) * (39 + acak.randf_range(-1.5, 1.5))))
		k.draw_polyline(garis, Color(Hud.MERAH, 0.9), 3.0, true))
	for i in Net.TINGKAT.size():
		var b := Button.new()
		b.flat = true
		b.position = Vector2(26, 84 + i * 74)
		b.size = Vector2(348, 66)
		b.accessibility_name = Net.TINGKAT[i].nama
		b.pressed.connect(Net.pilih_tingkat.bind(i))
		for gaya: String in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(gaya, Hud.kotak(Color(Hud.TINTA, 0.1 if gaya in ["hover", "pressed"] else 0.0)))
		k.add_child(b)
		for d: Array in [[Net.TINGKAT[i].nama, "tebal", 24, 5], [Net.TINGKAT[i].ket, "serif", 17, 36]]:
			var l := Hud._label(b, d[0], d[2], Hud.TINTA)
			l.add_theme_font_override("font", Hud.huruf(d[1]))
			l.add_theme_constant_override("outline_size", 0)
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			l.position = Vector2(18, d[3])
	return k


func _segarkan_tingkat() -> void:
	if _papan_tingkat == null:
		return
	_papan_tingkat.queue_redraw()
	for b: Button in _papan_tingkat.find_children("*", "Button", false, false):
		b.disabled = not Net.boleh_pilih()
		b.tooltip_text = "Dipilih tuan rumah" if b.disabled else ""


## Buku tamu kos: satu baris per penghuni, lengkap dengan parafnya.
func _gambar_buku() -> void:
	var c := _daftar
	var tinta := Hud.TINTA
	var ids := Net.names.keys()
	ids.sort()
	c.draw_line(Vector2(70, 8), Vector2(70, 372), Color(Hud.MERAH, 0.55), 1.5)
	c.draw_line(Vector2(74, 8), Vector2(74, 372), Color(Hud.MERAH, 0.35), 1.0)
	c.draw_string(Hud.huruf("tebal"), Vector2(88, 58), "Buku tamu", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, tinta)
	c.draw_string(Hud.huruf("serif"), Vector2(400, 56), "%d dari %d datang" % [ids.size(), Net.MAX], HORIZONTAL_ALIGNMENT_LEFT, 170, 18, tinta)
	for d: Array in [[34, "No"], [88, "Nama penghuni"], [440, "Paraf"]]:
		c.draw_string(Hud.huruf("mono"), Vector2(d[0], 98), d[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(tinta, 0.85))
	c.draw_line(Vector2(24, 108), Vector2(576, 108), Color(tinta, 0.7), 2.0)
	for i in Net.MAX:
		var y := 154.0 + i * 58.0
		c.draw_string(Hud.huruf("mono"), Vector2(38, y), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, tinta)
		if i < ids.size():
			var nama: String = Net.names[ids[i]]
			c.draw_string(Hud.huruf("serif"), Vector2(88, y), nama + ("  (kamu)" if ids[i] == Net.my_id() else ""), HORIZONTAL_ALIGNMENT_LEFT, 330, 27, tinta)
			Benda.paraf(c, Vector2(440, y), nama)
		else:
			c.draw_string(Hud.huruf("miring"), Vector2(88, y), "belum datang", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(tinta, 0.72))
		c.draw_line(Vector2(24, y + 14), Vector2(576, y + 14), Color(tinta, 0.35), 1.0)


## Merakit Level menahan satu-dua detik; tulis dulu supaya tidak dikira macet.
func _muat() -> void:
	_taruh(_tampilan(), Benda.Pita.new("Memuat", 24), 72, 56)
	await get_tree().process_frame
	await get_tree().process_frame


func _baris_kolom(induk: Control, judul: String, isi: String, petunjuk: String, panjang: int) -> LineEdit:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	induk.add_child(h)
	var j := Hud._label(h, judul, 19, Hud.TINTA)
	j.add_theme_constant_override("outline_size", 0)
	j.custom_minimum_size.x = 150
	var e := LineEdit.new()
	e.text = isi
	e.placeholder_text = petunjuk
	e.accessibility_name = judul
	e.max_length = panjang
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(e)
	return e

## Papan nama kos: tiga bilah kayu bercat hijau, angka 7 di pelat seng yang pakunya tinggal satu.
func _papan_nama() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(440, 176)
	c.pivot_offset = Vector2(220, 0)
	c.rotation_degrees = -1.3
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	c.draw.connect(func() -> void:
		var acak := RandomNumberGenerator.new()
		acak.seed = 70
		var f := Hud.huruf("cat")
		for x: float in [46.0, 394.0]:
			c.draw_line(Vector2(x, 14), Vector2(x + 2, -80), Color(0.2, 0.17, 0.14), 3.0)
		c.draw_rect(Rect2(6, 8, 440, 172), Color(0, 0, 0, 0.45))
		for i in 3:
			var r := Rect2(acak.randf_range(-3, 3), i * 58.0, 440, 57)
			c.draw_rect(r, Hud.PAPAN.lightened(acak.randf_range(0.0, 0.07)))
			for j in 7:   # serat kayu
				var p := r.position + Vector2(acak.randf_range(0, 300), acak.randf_range(6, 51))
				c.draw_line(p, p + Vector2(acak.randf_range(40, 130), acak.randf_range(-2, 2)), Color(0, 0, 0, 0.2), 1.0)
		c.draw_rect(Rect2(11, 10, 418, 153), Color(Hud.KREM, 0.7), false, 2.0)
		c.draw_string(f, Vector2(28, 74), "KOS", HORIZONTAL_ALIGNMENT_LEFT, 260, 62, Hud.KREM)
		c.draw_string(f, Vector2(28, 126), "NOMOR", HORIZONTAL_ALIGNMENT_LEFT, 260, 54, Hud.KREM)
		c.draw_string(Hud.huruf("serif"), Vector2(29, 152), "Terima putra dan putri. Hubungi Ibu Kos.", HORIZONTAL_ALIGNMENT_LEFT, 280, 14, Hud.KREM)
		for i in 26:   # cat mengelupas
			var p := Vector2(acak.randf_range(16, 300), acak.randf_range(16, 160))
			c.draw_circle(p, acak.randf_range(0.8, 2.6), Hud.PAPAN.darkened(0.35))
		for x: float in [46.0, 394.0]:
			c.draw_circle(Vector2(x, 15), 4.5, Color(0.32, 0.2, 0.13))
			c.draw_line(Vector2(x, 19), Vector2(x + 1, 40), Color(0.35, 0.17, 0.08, 0.45), 3.0)
		c.draw_set_transform(Vector2(372, 32), deg_to_rad(7.0))
		c.draw_rect(Rect2(-46, -8, 100, 122), Color(0, 0, 0, 0.4))
		c.draw_rect(Rect2(-50, -12, 100, 122), Hud.KREM.darkened(0.05))
		c.draw_rect(Rect2(-44, -6, 88, 110), Hud.MERAH, false, 3.0)
		var uk := f.get_string_size("7", HORIZONTAL_ALIGNMENT_LEFT, -1, 104)
		c.draw_string(f, Vector2(-uk.x / 2, 88), "7", HORIZONTAL_ALIGNMENT_LEFT, -1, 104, Hud.MERAH)
		c.draw_circle(Vector2(0, -5), 4.0, Color(0.3, 0.19, 0.12))
		c.draw_set_transform(Vector2.ZERO))
	return c
