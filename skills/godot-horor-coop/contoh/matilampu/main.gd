extends Node
## Menu, lobi, dan umur node Game. Di server dedicated hanya membuat dan menghapus Game.
## Argumen untuk tes: --solo  --join=<ip[:port]>  --nama=<x>  --auto-start

var _ui: CanvasLayer
var _isi: MenuMeja
var _latar: Node3D
var _kamera: Camera3D
var _level: Level
var _senter: SpotLight3D    # latar menu gelap; yang meneranginya senter yang mengikuti mouse
var _t := 0.0
var _kedip := 4.0
var _pesan := ""
var _tingkat: MenuLobi.Tingkat    # ada hanya di lobi
var _bahaya: MenuMeja.Jarum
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
	_fps = Konsol.tulisan(c, "", 16, Konsol.GADING, "meter")
	_fps.theme = Konsol.tema()
	_fps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_fps.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_fps.offset_right = -10
	_fps.offset_top = 2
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
	if _kedip <= -0.5:
		_kedip = randf_range(7.0, 16.0)
	_senter.visible = _kedip > 0.0 or sin(_kedip * 60.0) > 0.3
	var arah := Basis.looking_at(_kamera.project_ray_normal(get_viewport().get_mouse_position())).get_rotation_quaternion()
	_senter.global_basis = Basis(_senter.global_basis.get_rotation_quaternion().slerp(arah, 1.0 - exp(-dt * 7.0)))


func _gerakkan_kamera() -> void:
	var maju := 0.5 - 0.5 * cos(_t * 0.045)
	_kamera.position = Vector3(lerpf(2.5, 26.0, maju), 1.55 + sin(_t * 0.9) * 0.012, 7.0 + sin(_t * 0.21) * 0.12)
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
	elif _tingkat:
		_segarkan_lobi()
	else:
		_lobi()
	if _mulai_otomatis and Net.names.has(Net.my_id()):
		_mulai_otomatis = false
		Net.request_start.call_deferred()


func _buang_ui() -> void:
	_tingkat = null
	_isi = null
	_level = null
	if _ui:
		_ui.hide()
		_ui.queue_free()
		_ui = null
	if _latar:
		_latar.free()
		_latar = null


## Meja kosong untuk satu tampilan; tampilan sebelumnya dibuang.
func _tampilan() -> MenuMeja:
	if _ui == null:
		_ui = CanvasLayer.new()
		add_child(_ui)
		var pasca := Hud.layar_pasca()
		pasca.light_mask = 0    # ruangan sudah diterangi senter 3D
		_ui.add_child(pasca)
		Sfx.loop("loop_hujan", -16.0)
		_buat_latar()
	if _isi:
		_isi.hide()
		_isi.queue_free()
	_tingkat = null
	_isi = MenuMeja.new()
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
	_senter = SpotLight3D.new()
	_senter.light_color = Color(1, 0.93, 0.78)
	_senter.light_energy = 4.8
	_senter.spot_range = 20.0
	_senter.spot_angle = 34.0
	_senter.spot_angle_attenuation = 0.9
	_senter.spot_attenuation = 0.45
	_senter.shadow_enabled = true
	_kamera.add_child(_senter)
	_senter.position = Vector3(-0.14, -0.12, 0)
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
	lv.set_power(false)
	lv.set_prop("lilin_padam", true)
	lv.set_process(true)
	lv.show()
	_level = lv
	if _pemuat:
		_pemuat.selesai()
		_pemuat = null


## Papan nama yang digantung di atap, dan meter jaringan yang ikut tersentak saat papannya tersendat menyala.
func _papan_nama(t: MenuMeja) -> void:
	var p := MenuMeja.Tanda.new()
	t.gantung(p, 0, 36)
	t.taruh(_meter_jaringan(p), 958)


func _meter_jaringan(p: MenuMeja.Tanda = null) -> MenuMeja.Jarum:
	var m := MenuMeja.Jarum.new("Tegangan", [0, 50, 100, 150, 200], "Jaringan padam")
	m.sumber = func() -> float:
		return 0.012 + 0.006 * sin(Time.get_ticks_msec() * 0.021) + (p.terang * 0.55 if p else 0.0)
	return m


func _menu() -> void:
	var t := _tampilan()
	_papan_nama(t)
	var isian := MenuMeja.modul(Vector2(370, 196))
	var nama := _kolom(isian, 14, "Nama petugas", Net.my_name, "nama kamu", 16)
	var ip := _kolom(isian, 88, "Alamat server", Net.cfg.ip, "100.101.1.2", 64)
	Konsol.tulisan(isian, "Diisi kalau mau ikut server teman.", 15, Konsol.GADING, "baca", false).position = Vector2(28, 162)
	var masuk := func() -> void:
		Net.cfg.ip = ip.text.strip_edges()
		_simpan(nama.text)
		_gabung(ip.text)
	ip.text_submitted.connect(func(_s: String) -> void: masuk.call())
	var saklar := Konsol.sakelar([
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
		["Keluar", get_tree().quit]])
	t.taruh(isian, 572)
	t.taruh(saklar, 0)
	if _pesan != "":
		t.taruh(MenuMeja.Jendela.new(Vector2(370, 98), _pesan, Konsol.MERAH), 572, -106)
		Sfx.play("saklar", null, -4.0)
		_pesan = ""
	else:
		t.taruh(MenuMeja.Jendela.new(Vector2(370, 54), "Tidak ada gangguan"), 572, -62)
	# Kiri dan kanan di kotak ketik menggeser kursor, jadi atas dan bawah yang menghubungkannya dengan saklar.
	for k in saklar.kunci:
		k.focus_neighbor_top = k.get_path_to(nama)
		k.focus_neighbor_bottom = k.get_path_to(ip)
	nama.focus_neighbor_top = nama.get_path_to(saklar.kunci[0])
	ip.focus_neighbor_bottom = ip.get_path_to(saklar.kunci[2])
	saklar.kunci[0].grab_focus()


func _simpan(nama: String) -> void:
	Net.cfg.nama = nama
	Net.save_cfg()


func _gabung(tulisan: String) -> void:
	var a := alamat(tulisan)
	if a.is_empty():
		_pesan = "Tulis IP server, misalnya 100.101.1.2 atau 100.101.1.2:7778."
		_menu()
		return
	var t := _tampilan()
	t.gantung(MenuMeja.Tanda.new(), 0, 36)
	t.taruh(MenuMeja.Mesin.new(Vector2(786, 196), [
		"Memanggil %s" % a[0],
		"lewat port %d" % a[1],
		"",
		"Menunggu server menjawab"]), 156)
	var detik := MenuMeja.Jarum.new("Detik", [0, 2, 4, 6, 8], "Menunggu", 0.75)
	detik.lampu = Konsol.AMBER
	detik.create_tween().tween_property(detik, "ke", 1.0, 8.0)    # Net.join menyerah setelah 8 detik
	t.taruh(detik, 958)
	var saklar := Konsol.sakelar([["Batal", Net.leave]])
	t.taruh(saklar, 0)
	saklar.kunci[0].grab_focus()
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
	var t := _tampilan()
	t.taruh(Setelan.papan(), 0, -412)
	var saklar := Konsol.sakelar([["Kembali", _segarkan]])
	t.taruh(saklar, 0)
	t.taruh(MenuMeja.lembar(Vector2(786, 196), [
		"WASD  jalan       Shift  lari          Ctrl  jongkok",
		"F     senter      R      isi peluru    E     pakai",
		"F3    tampilkan atau sembunyikan FPS dan ping",
		"F11   layar penuh atau jendela"]), 156)
	t.taruh(_meter_jaringan(), 958)
	saklar.kunci[0].focus_neighbor_top = saklar.kunci[0].get_path_to(t.find_child("Terapkan", true, false))    # menutup putaran atas-bawah papannya
	saklar.kunci[0].grab_focus()


func _lobi() -> void:
	var t := _tampilan()
	t.taruh(MenuLobi.Rak.new(), 0, -406)
	_tingkat = MenuLobi.Tingkat.new()
	t.taruh(_tingkat, 756, -406)
	_bahaya = MenuMeja.Jarum.new("Bahaya", [0, "", 50, "", 100], "", 0.67)
	t.taruh(_bahaya, 958)
	var ket := ["Tingkat dipilih tuan rumah, tapi siapa pun" if not Net.boleh_pilih() else "Siapa pun boleh memilih tingkat", "boleh menekan Mulai." if not Net.boleh_pilih() else "dan menekan Mulai.", "Teman masih bisa menyusul di tengah permainan."]
	if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		ket = ["Kamu main sendiri.", "Pilih tingkat kesulitan, lalu tekan Mulai."]
	elif multiplayer.is_server():
		ket = ["Teman masuk lewat IP Tailscale komputer ini,", "port %d." % Net.PORT, "Mereka masih bisa menyusul di tengah permainan."]
	t.taruh(MenuMeja.lembar(Vector2(682, 196), ket), 260)
	var saklar := Konsol.sakelar([
		["Mulai", func() -> void:
			await _muat()
			Net.request_start()],
		["Keluar", Net.leave]])
	t.taruh(saklar, 0)
	_segarkan_lobi()
	saklar.kunci[0].grab_focus()


func _segarkan_lobi() -> void:
	_isi.propagate_call("queue_redraw")
	_tingkat.segarkan()
	_bahaya.ke = (Net.tingkat + 0.5) / Net.TINGKAT.size()
	_bahaya.ket = Net.TINGKAT[Net.tingkat].nama
	_bahaya.lampu = MenuLobi.Tuts.WARNA[Net.tingkat]


## Merakit Level menahan satu-dua detik; tulis dulu supaya tidak dikira macet.
func _muat() -> void:
	_tingkat = null    # kalau ternyata tidak jadi mulai, kabar lobi berikutnya merakit ulang layarnya
	var gelap := ColorRect.new()
	gelap.color = Color(0, 0, 0, 0.72)
	_isi.add_child(gelap)
	gelap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var j := MenuMeja.Jendela.new(Vector2(420, 110), "MEMUAT", Konsol.AMBER, 40)
	gelap.add_child(j)
	j.position = Vector2((gelap.size.x - j.size.x) / 2.0, gelap.size.y - MenuMeja.TINGGI - j.size.y - 8.0)
	get_viewport().gui_release_focus()
	await get_tree().process_frame
	await get_tree().process_frame


## Label ukir dan jendela isian di bawahnya.
func _kolom(induk: Control, y: float, judul: String, isi: String, petunjuk: String, panjang: int) -> LineEdit:
	var j := Konsol.Ukir.new(judul, 14)
	j.position = Vector2(28, y)
	induk.add_child(j)
	var e := MenuMeja.Isian.new()
	e.text = isi
	e.placeholder_text = petunjuk
	e.accessibility_name = judul
	e.max_length = panjang
	e.position = Vector2(28, y + 27)
	e.size = Vector2(induk.size.x - 56, 38)
	induk.add_child(e)
	return e
