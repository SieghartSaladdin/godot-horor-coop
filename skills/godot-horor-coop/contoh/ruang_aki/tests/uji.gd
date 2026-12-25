extends "res://tests/bot.gd"
## A1 A5 C1 D1 E1 E8 I7 J4 dari awal sampai menang, lalu urutan terbalik dan mati. Semua lewat tombol dan mouse asli, tanpa pindah tempat langsung.
## --foto=<folder di luar proyek> memotret (hanya lewat diam.sh).

var m: Main


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--foto="): foto = a.get_slice("=", 1)
	seed(7)
	Engine.time_scale = 3.0
	Engine.physics_ticks_per_second = 180
	Engine.max_physics_steps_per_frame = 30
	get_tree().set_deferred("current_scene", null)    # supaya ganti adegan tidak ikut menghapus tes ini
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://main.tscn")
	await _mulai()
	await _utama()
	await _terbalik()
	print("[bot] selesai, gagal %d" % gagal)
	get_tree().quit(mini(gagal, 1))


func _mulai() -> void:
	m = null
	while m == null or not m.is_node_ready():
		await get_tree().process_frame
		m = get_tree().current_scene as Main
	p = m.pemain
	await _frame(5)


func _utama() -> void:
	var awal := p._mata.light_energy
	var ambient_awal := m._env.ambient_light_energy
	await _potret("01_awal_0dtk")
	await _tunggu(func() -> bool: return p.biasa >= 1.0, 7.0)
	await _frame(5)
	_cek("mata terbiasa: cahaya %.3f ke %.3f, ambient %.3f ke %.3f" % [awal, p._mata.light_energy, ambient_awal, m._env.ambient_light_energy], awal < 0.02 and p._mata.light_energy > Pemain.TERANG_MATA * 0.95 and ambient_awal < 0.045 and m._env.ambient_light_energy > 0.079)
	await _potret("02_awal_5dtk")
	_cek("panah gelap sebelum disuruh, tujuan: %s" % m.hud._tujuan.text, not m.panah.visible and "interkom" in m.hud._tujuan.text)
	await _ke(Vector3(0.9, 0, 0.9))
	_bidik(m.aki.global_position)
	await _frame(5)
	await _potret("03_aki_sebelum_disuruh")
	await _tekan(KEY_E)
	_cek("aki belum bisa diangkat sebelum disuruh, tanpa tulisan E", not p.bawa and m.hud._e.text == "")
	await _ke(Vector3(1.2, 0, -1.2))
	_bidik(Vector3(1.4, 1.4, -2.4))
	await _frame(5)
	await _potret("04_interkom_sebelum")
	_cek("tulisan: %s" % m.hud._e.text, m.hud._e.text == "E  Angkat interkom")
	await _tekan(KEY_E)
	_cek("panah menyala setelah interkom, tujuan: %s" % m.hud._tujuan.text, m.disuruh and m.panah.visible and "panah" in m.hud._tujuan.text)
	await _potret("05_interkom_sesudah")
	_bidik(Vector3(0.2, 0, -3.2))
	await _potret("06_panah")
	await _ke(Vector3(0, 0, -1.6))
	await _ke(Vector3(0.1, 0, -5.0))
	_bidik(Vector3(-0.6, 0.63, -5.9))
	await _frame(5)
	await _potret("07_parang_sebelum")
	await _tekan(KEY_E)
	_cek("parang terambil", p.punya_parang)
	await _potret("08_parang_sesudah")
	await _ke(Vector3(0.1, 0, -8.7))
	_bidik(Vector3(0.2, 0.05, -9.9))
	await _frame(5)
	await _potret("09_senter_sebelum")
	await _tekan(KEY_E)
	_cek("senter terambil, panah padam lagi, monster muncul", p.punya_senter and not m.panah.visible and is_instance_valid(m.musuh))
	await _potret("10_senter_sesudah")

	# E1 dan E8: menunggu monster lurus di lorong, lalu ukur lajunya di luar dan di dalam sinar.
	_bidik(Vector3(0, 1.3, 0))
	await _tunggu(func() -> bool: return m.musuh.position.z < -2.7, 15.0)
	var gelap := await _laju()
	await _tekan(KEY_F)
	_bidik(m.musuh.position + Vector3.UP * 1.3)
	await _frame(6)
	var terang := await _laju()
	_cek("laju monster %.2f m/dtk di gelap, %.2f di dalam sinar, senter nyala: %s" % [gelap, terang, p.senter.visible], absf(gelap - 2.3) < 0.1 and absf(terang - 2.3 * 0.45) < 0.1)
	_cek("mata kembali silau begitu senter nyala: %.3f" % p._mata.light_energy, p._mata.light_energy < 0.001)
	await _tunggu(func() -> bool: return _jarak() < 3.0, 8.0)
	_bidik(m.musuh.position + Vector3.UP * 1.3)
	await _potret("11_monster_disorot")
	await _tunggu(func() -> bool: return _jarak() < 1.7, 8.0)
	for i in 30:
		if not is_instance_valid(m.musuh): break
		_bidik(m.musuh.body.part_pos(0))
		await _klik()
		await _frame(12)
		if i == 0: await _potret("12_tebas")
	_cek("monster mati ditebas, noda darah %d, darah pemain %.0f" % [Gore.inst._noda_n, p.hp], not is_instance_valid(m.musuh) and Gore.inst._noda_n > 0)
	await _frame(120)
	await _potret("13_darah")

	await _ke(Vector3(0.1, 0, -2.0))
	await _ke(Vector3(0.9, 0, 0.4))
	_bidik(m.aki.global_position)
	await _frame(5)
	await _potret("14_aki_sebelum")
	_cek("senter menyala sebelum mengangkat, tulisan: %s" % m.hud._e.text, p.senter.visible and m.hud._e.text == "E  Angkat aki")
	await _tekan(KEY_E)
	_cek("aki terangkat, senter padam", p.bawa and not p.senter.visible)
	await _potret("15_aki_sesudah")
	_bidik(Vector3(0, 1.2, -1))
	await _frame(5)
	await _potret("16_membawa")
	var jeda := p._jeda
	await _tekan(KEY_F)
	_cek("F saat membawa hanya menaruh aki, senter tetap padam", not p.bawa and not p.senter.visible and m.aki.position.y > 0.0)
	await _tekan(KEY_F)
	_bidik(m.aki.global_position)
	await _frame(5)
	await _potret("17_aki_ditaruh")
	await _tekan(KEY_E)
	_cek("aki diangkat lagi dari lantai", p.bawa and not p.senter.visible)
	await _klik()
	_cek("klik saat membawa menaruh aki, tidak menebas (jeda %.2f)" % p._jeda, not p.bawa and p._jeda <= 0.0 and jeda <= 0.0)
	await _ke(Vector3(m.aki.position.x, 0, m.aki.position.z + 0.9))
	_bidik(m.aki.global_position)
	await _frame(5)
	await _tekan(KEY_E)

	await _ke(Vector3(0.1, 0, -1.9))
	await _ke(Vector3(0.1, 0, -4.5))
	# Monster kedua supaya aki digotong saat ada yang mengejar.
	m.munculkan_musuh(Vector3(0, 0, 1.2))
	_tombol(KEY_SHIFT, true)
	_bidik(Vector3(0.1, 1.6, -9.0))
	await _frame(3)
	_tombol(KEY_W, true)
	await _frame(20)
	var z0 := p.position.z
	await _frame(60)
	var laju := z0 - p.position.z
	_tombol(KEY_W, false)
	_tombol(KEY_SHIFT, false)
	_cek("membawa sambil menahan Shift: %.2f m/dtk, masih membawa" % laju, absf(laju - 2.6 * 0.78) < 0.05 and p.bawa)
	await _ke(Vector3(0.1, 0, -9.0))
	_bidik(Vector3(-0.45, 1.05, -10.25))
	await _frame(5)
	await _potret("18_panel_sebelum")
	_cek("tulisan: %s, monster masih mengejar" % m.hud._e.text, m.hud._e.text == "E  Pasang aki" and is_instance_valid(m.musuh))
	await _tekan(KEY_E)
	_cek("aki terpasang, menang", m.menang and m.hud.tamat and not p.bawa)
	await _potret("19_panel_sesudah")
	await _frame(120)
	await _potret("20_menang")


## Mengulang dengan E, lalu senter dulu baru interkom, lalu mati.
func _terbalik() -> void:
	await _tekan(KEY_E)
	await _mulai()
	_cek("E mengulang dari awal", not get_tree().paused and not p.punya_senter and not m.disuruh and not m.hud.tamat)
	await _ke(Vector3(0.1, 0, -2.0))
	await _ke(Vector3(0.1, 0, -8.7))
	_bidik(Vector3(0.2, 0.05, -9.9))
	await _frame(5)
	await _tekan(KEY_E)
	_cek("senter tanpa interkom: panah tetap gelap, tujuan: %s" % m.hud._tujuan.text, p.punya_senter and not m.panah.visible and "interkom" in m.hud._tujuan.text)
	await _tekan(KEY_ESCAPE)
	var kini := m.musuh.position
	await _frame(60)
	_cek("Esc menjeda, monster diam", get_tree().paused and m.musuh.position == kini)
	await _potret("21_jeda")
	await _tekan(KEY_ESCAPE)
	_cek("Esc lagi melanjutkan", not get_tree().paused)
	await _tunggu(func() -> bool: return m.musuh.position.z < -4.0, 15.0)
	var dekat := [9.0]
	var catat := func() -> void: if is_instance_valid(m.musuh): dekat[0] = minf(dekat[0], _jarak())
	get_tree().physics_frame.connect(catat)
	_bidik(Vector3(0.1, 1.6, 0))
	_tombol(KEY_W, true)
	await _frame(120)
	_tombol(KEY_W, false)
	get_tree().physics_frame.disconnect(catat)
	_cek("monster tidak bisa ditembus", dekat[0] > 0.45)
	print("[bot] CATATAN jalan lurus ke arah monster: jarak terdekat %.2f m, pemain z %.1f, monster z %.1f, darah %.0f" % [dekat[0], p.position.z, m.musuh.position.z, p.hp])
	await _tunggu(func() -> bool: return p.hp < 100.0, 15.0)
	await _potret("22_dipukul")
	await _tunggu(func() -> bool: return p.mati, 30.0)
	await _frame(150)
	_cek("pemain mati, layar akhir muncul", p.mati and m.hud.tamat and get_tree().paused)
	await _potret("23_mati")
	await _tekan(KEY_E)
	await _mulai()
	_cek("E sesudah mati mengulang", not p.mati and p.hp == 100.0)


func _laju() -> float:
	var jarak := 0.0
	var waktu := 0.0
	var lalu := m.musuh.position
	while waktu < 0.7:
		await get_tree().process_frame
		waktu += get_process_delta_time()
		jarak += m.musuh.position.distance_to(lalu)
		lalu = m.musuh.position
	return jarak / waktu


func _jarak() -> float:
	return Vector2(p.position.x - m.musuh.position.x, p.position.z - m.musuh.position.z).length()


## Satu langkah fisika = 1/60 detik permainan (time_scale 3, 180 langkah).
func _tunggu(syarat: Callable, detik: float) -> void:
	for _i in int(detik * 60.0):
		if syarat.call(): return
		await get_tree().physics_frame


func _bidik(at: Vector3) -> void:
	var d := at - p.kamera.global_position
	var e := InputEventMouseMotion.new()
	e.screen_relative = Vector2(-angle_difference(p.yaw, atan2(-d.x, -d.z)), p.pitch - atan2(d.y, Vector2(d.x, d.z).length())) / 0.003
	Input.parse_input_event(e)


func _klik() -> void:
	for turun: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = turun
		Input.parse_input_event(e)
		await _frame(9)    # 180 langkah per detik: kejadian baru dibaca di frame gambar berikutnya


## Berjalan dengan W sambil membidik tujuan.
func _ke(ke: Vector3) -> void:
	_tombol(KEY_W, true)
	for _i in 1200:
		var d := ke - p.position
		if Vector2(d.x, d.z).length() < 0.12: break
		_bidik(Vector3(ke.x, p.kamera.global_position.y, ke.z))
		await get_tree().physics_frame
	_tombol(KEY_W, false)
	await _frame(4)
	var sisa := Vector2(ke.x - p.position.x, ke.z - p.position.z).length()
	if sisa > 0.4: _cek("berjalan sampai %s, sisa %.2f" % [ke, sisa], false)
