extends "res://tests/uji.gd"
## F1 F3 F4 F6: mencatat tiap frame gambar, dengan pemain diam (lewat tombol asli) dan pemain yang berjalan menjauh.
## godot --headless --fixed-fps 60 --path . res://tests/kaget.tscn
## tests/diam.sh --fixed-fps 60 res://tests/kaget.tscn -- --foto=<folder di luar proyek>    foto tiap frame di sekitar benturan

var kasus := ""
var log_: Array[Dictionary] = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--foto="): foto = a.get_slice("=", 1)
	process_priority = 100    # sesudah Kejutan: yang dicatat adalah yang tergambar di frame ini
	RenderingServer.frame_post_draw.connect(_potret_benturan)
	await _rudi_diam()
	await _musuh_diam()
	await _rudi_jalan()
	await _musuh_jalan("musuh, pemain berjalan menjauh", false)
	await _musuh_jalan("musuh, pemain menggotong aki", true)
	await _musuh_terlihat()
	print("[bot] selesai, gagal %d" % gagal)
	get_tree().quit(mini(gagal, 1))


func _baru(nama: String) -> void:
	if m:
		m.queue_free()
		await _frame(2)
	m = load("res://main.tscn").instantiate()
	add_child(m)
	p = m.pemain
	await _frame(5)
	Sfx._keras.stop()    # bunyi berjalan di waktu nyata, tes tidak
	kasus = nama
	log_.clear()


func _process(_dt: float) -> void:
	if kasus == "" or not is_instance_valid(m):
		return
	var k := m.kejut
	var kam := get_viewport().get_camera_3d()
	var r := {"sunyi": k.sunyi and not Sfx._latar.playing, "jalan": k.jalan, "tarik": k.tarik, "kam_pemain": kam == p.kamera, "bunyi": Sfx._keras.stream.resource_path.get_file() if Sfx._keras.playing else "",
		"kilat": m._layar.get_shader_parameter("kejut"), "v": Vector2(p.velocity.x, p.velocity.z).length(), "ucap": m.hud._ucap.text, "hp": p.hp, "d": INF, "di": Vector3.INF, "wajah": 0.0, "jerit": false, "tampak": false}
	if is_instance_valid(k.siapa):
		var b := k.siapa.body
		r.di = k.siapa.position
		r.d = Vector2(p.position.x - r.di.x, p.position.z - r.di.z).length()
		r.jerit = b.menjerit or b._jerit != null
		r.tampak = [0.1, 1.0, 1.7].any(func(y: float) -> bool: return p.kamera.is_position_in_frustum(r.di + Vector3.UP * y))
		var atas: Vector3 = b._head.to_global(Vector3(0, 0.29, 0) * b._s)
		var dagu: Vector3 = b._head.to_global(Vector3(0, 0.05, 0) * b._s)
		if kam.is_position_in_frustum(b.wajah()):
			r.wajah = kam.unproject_position(atas).distance_to(kam.unproject_position(dagu)) / get_viewport().get_visible_rect().size.y
	log_.append(r)


func _potret_benturan() -> void:
	if foto == "" or log_.is_empty() or not log_[-1].jalan or log_[-1].d > 1.5 and log_[-1].tarik == 0.0 or log_[-1].tarik > 0.0 and log_[-1].tarik < Kejutan.LAMA - 0.35:
		return
	get_viewport().get_texture().get_image().save_png("%s/%s_%04d.png" % [foto, kasus.replace(", ", "_").replace(" ", "_"), log_.size()])


## Menunggu satu kejutan selesai, lalu memeriksa seluruh catatannya.
func _periksa(ramah: bool, berjalan: bool) -> void:
	await _tunggu(func() -> bool: return m.kejut.jalan, 8.0)
	await _tunggu(func() -> bool: return not m.kejut.jalan, 15.0)
	_tombol(KEY_W, false)
	await _frame(10)
	var datang := _cari(func(r: Dictionary) -> bool: return r.jalan)
	var ditarik := _cari(func(r: Dictionary) -> bool: return r.tarik > 0.0)
	var bunyi := _cari(func(r: Dictionary) -> bool: return r.bunyi != "")
	var wajah := _cari(func(r: Dictionary) -> bool: return r.wajah > 0.5)
	if ditarik < 0 or bunyi < 0:
		_cek("%s: kameranya ditarik" % kasus, false)
		return
	var a := log_[datang]
	var z := log_[ditarik - 1]
	_cek("%s: sunyi menyala %.2f dtk sebelum ia muncul, dan tetap sunyi sampai benturan" % [kasus, (datang - _cari(func(r: Dictionary) -> bool: return r.sunyi)) / 60.0], log_.slice(datang, bunyi).all(func(r: Dictionary) -> bool: return r.sunyi))
	_cek("%s: muncul %.1f m di belakang, di luar pandangan" % [kasus, a.d], a.d >= 2.3 and a.d <= 7.2 and not a.tampak)
	var loncat := 0.0
	for i in range(datang + 1, ditarik): loncat = maxf(loncat, log_[i].di.distance_to(log_[i - 1].di))
	_cek("%s: berjalan mendekat %.2f dtk, langkah terjauh %.2f m per frame, %.2f m saat kamera ditarik" % [kasus, (ditarik - datang) / 60.0, loncat, z.d], z.d < 1.8 and loncat < 0.12 and log_.slice(datang, ditarik).all(func(r: Dictionary) -> bool: return r.kam_pemain))
	_cek("%s: suara %s di frame %d, wajah %.0f%% tinggi layar di frame %d (sebelumnya %.0f%%), hentakan %.2f" % [kasus, log_[bunyi].bunyi, bunyi, log_[wajah].wajah * 100, wajah, log_[bunyi - 1].wajah * 100, log_[bunyi].kilat], bunyi == wajah and log_[bunyi].kilat == 1.0 and log_[bunyi].bunyi == ("sentak.wav" if ramah else "kaget.wav"))
	_cek("%s: wajahnya %s" % [kasus, "tetap biasa" if ramah else "menjerit"], log_.any(func(r: Dictionary) -> bool: return r.jerit) != ramah)
	if berjalan:
		_cek("%s: pemain masih berjalan %.2f m/dtk saat tersusul" % [kasus, z.v], z.v > 1.9)
	_cek("%s: masih ada sesudahnya, kendali kembali, pemain menghadapnya" % kasus, is_instance_valid(m.kejut.siapa) and p.kamera.current and not p.terkunci and log_[-1].tampak and p.hp == 100.0)
	if ramah:
		_cek("%s: baru bicara sesudahnya: %s" % [kasus, m.hud._ucap.text.left(20)], _cari(func(r: Dictionary) -> bool: return r.ucap.begins_with("Rudi")) >= _cari(func(r: Dictionary) -> bool: return r.tarik > 0.0 and r.tarik < 0.04))
	else:
		await _tunggu(func() -> bool: return p.hp < 100.0, 8.0)
		_cek("%s: sesudahnya ia benar-benar menyerang, darah %.0f" % [kasus, p.hp], p.hp < 100.0)


func _cari(syarat: Callable) -> int:
	for i in log_.size():
		if syarat.call(log_[i]): return i
	return -1


func _rudi_diam() -> void:
	await _baru("rudi, pemain diam")
	await _ke(Vector3(1.0, 0, 1.3))
	_bidik(Vector3(1.85, 0.53, 1.3))
	await _frame(5)
	_cek("helm belum bisa dipakai sebelum interkom", m.hud._e.text == "")
	await _ke(Vector3(1.2, 0, -1.2))
	_bidik(Vector3(1.4, 1.4, -2.4))
	await _frame(5)
	await _tekan(KEY_E)
	await _potret("interkom")
	await _ke(Vector3(0.9, 0, 0.0))
	await _ke(Vector3(1.0, 0, 1.3))
	_bidik(Vector3(1.85, 0.53, 1.3))
	await _frame(5)
	_cek("sesudah interkom: %s, tujuan: %s" % [m.hud._e.text, m.hud._tujuan.text], m.hud._e.text == "E  Panggil Rudi")
	await _potret("helm")
	await _tekan(KEY_E)
	await _periksa(true, false)
	await _potret("rudi_sesudah")
	_cek("tujuan sesudahnya: %s" % m.hud._tujuan.text, m.hud._tujuan.text == "Ikuti panah hijau ke senter")


func _musuh_diam() -> void:
	await _baru("musuh, pemain diam")
	p.position = Vector3(0.1, 0, -4.5)
	m.disuruh = true
	await _ke(Vector3(0.1, 0, -8.7))
	_bidik(Vector3(0.2, 0.05, -9.9))
	await _frame(5)
	await _tekan(KEY_E)
	await _periksa(false, false)
	await _potret("musuh_sesudah")


func _rudi_jalan() -> void:
	await _baru("rudi, pemain berjalan menjauh")
	p.position = Vector3(0, 0, 1.0)
	m.disuruh = true
	m._cari_rudi()
	await _frame(114)
	_tombol(KEY_W, true)
	await _periksa(true, true)


func _musuh_jalan(nama: String, bawa: bool) -> void:
	await _baru(nama)
	p.position = Vector3(0, 0, 0)
	p.atur_bawa(bawa)
	_tombol(KEY_W, true)
	await _frame(15)
	m.munculkan_musuh(m.kejut.belakang())
	m.kejut.datangi(m.musuh)
	await _periksa(false, true)


## Yang sudah kelihatan dari jauh tidak mengagetkan: ia mengejar biasa.
func _musuh_terlihat() -> void:
	await _baru("musuh yang terlihat dari jauh")
	p.position = Vector3(0.1, 0, -8.7)
	await _frame(3)
	m.munculkan_musuh(m.kejut.belakang())
	m.kejut.datangi(m.musuh)
	await _frame(20)
	_bidik(m.musuh.position + Vector3.UP * 1.4)
	await _tunggu(func() -> bool: return p.hp < 100.0, 15.0)
	_cek("%s: tidak ada kejutan, tetap mengejar sampai menyerang" % kasus, p.hp < 100.0 and not log_.any(func(r: Dictionary) -> bool: return r.tarik > 0.0))
