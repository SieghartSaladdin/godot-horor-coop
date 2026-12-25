extends "res://tests/bot.gd"
## A1, C1, D1-D3, E1. Menoleh dan menebas lewat kejadian mouse asli; hanya posisi pemain yang dipindah langsung.
## Pilihan: --benih=<angka>, --foto=<folder di luar proyek> (hanya lewat diam.sh).

var m: Main


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--foto="): foto = a.get_slice("=", 1)
	var benih := 7
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--benih="): benih = int(a.get_slice("=", 1))
	seed(benih)
	m = load("res://main.tscn").instantiate()
	add_child(m)
	p = m.pemain
	await _frame(10)
	await _klik()
	_cek("klik tanpa parang tidak menebas", p._jeda <= 0.0 and m.musuh == null)
	await _ambil(Vector3(0.3, 0, -5.0), Vector3(-0.6, 0.63, -5.9))
	_cek("E mengambil parang", p.punya_parang and m.musuh == null)
	await _ambil(Vector3(0.2, 0, -8.8), Vector3(0.2, 0.05, -9.9))
	_cek("E mengambil senter, monster muncul", p.punya_senter and m.musuh != null)
	await _tekan(KEY_F)

	# E1: berjalan melewati peti, lalu memukul.
	var jauh := _jarak()
	await _tunggu(func() -> bool: return _jarak() < 3.4, 8.0)
	_cek("monster datang dari %.1f m ke %.1f m" % [jauh, _jarak()], _jarak() < 3.4)
	_bidik(m.musuh.body.part_pos(0))
	await _potret("1_datang")
	await _tunggu(func() -> bool: return p.hp < 100.0, 6.0)
	_cek("monster memukul dari %.2f m, darah pemain %.0f" % [_jarak(), p.hp], p.hp < 100.0 and _jarak() > 0.8)

	# D2: tangan.
	await _tebas_bagian([2, 3])
	_cek("satu tangan putus, monster masih hidup", is_instance_valid(m.musuh) and m.musuh.mask & 12 != 0)
	await _frame(60)
	_cek("darah menempel, noda %d" % Gore.inst._noda_n, Gore.inst._noda_n > 0)
	await _potret("2_tangan_putus")

	# D2: kedua kaki. 110 darah hanya cukup untuk dua bacokan, jadi satu bacokan meleset = ulang dengan monster baru.
	m.musuh.queue_free()
	var coba := 0
	while coba < 12 and not (is_instance_valid(m.musuh) and m.musuh.mask & 48 == 48):
		coba += 1
		if is_instance_valid(m.musuh): m.musuh.queue_free()
		await _baru()
		p.position.z = -7.0
		await _tebas_bagian([4])
		await _tebas_bagian([5])
	print("[bot] kedua kaki putus pada percobaan ke-%d" % coba)
	for g in Gore.inst._mayat: g.map(Gore.inst._hapus)
	Gore.inst._mayat.clear()
	var e := m.musuh
	_cek("dua kaki putus, monster masih hidup", is_instance_valid(e) and e.mask & 48 == 48)
	p.position = Vector3(0.3, 0, -9.8)
	e.position = Vector3(0.3, 0, -5.4)
	await _frame(60)
	var z := e.position.z
	await _frame(60)
	var laju := z - e.position.z
	var tinggi := e.body.part_pos(1).y
	_cek("merayap %.2f m/dtk, kepala setinggi %.2f m" % [laju, tinggi], e.body.anim == Body.A.CRAWL and absf(laju - 0.69) < 0.15 and tinggi < 0.9)
	await _tunggu(func() -> bool: return _jarak() < 2.4, 6.0)
	_bidik(e.body.part_pos(0))
	await _potret("3_merayap")

	# D3: mati, mayat lemas, masih bisa dibacok.
	await _tunggu(func() -> bool: return _jarak() < 1.6, 6.0)
	await _tebas_bagian([0])
	_cek("monster mati, satu mayat", not is_instance_valid(m.musuh) and Gore.inst._mayat.size() == 1)
	await _frame(150)
	var badan: RigidBody3D = Gore.inst._mayat[0][0]
	_cek("mayat rebah di lantai, y %.2f" % badan.global_position.y, badan.global_position.y < 0.45 and badan.global_position.y > -0.1)
	p.position = badan.global_position * Vector3(1, 0, 1) + Vector3(0, 0, -1.3)
	_bidik(badan.global_position)
	await _potret("4_mayat")
	var utuh := _hp_mayat()
	await _klik()
	_cek("mayat masih bisa dibacok, daya tahan %d ke %d" % [utuh, _hp_mayat()], _hp_mayat() < utuh)

	# Pemain mati: tidak bisa bergerak atau menebas lagi.
	await _baru()
	await _tunggu(func() -> bool: return p.mati, 14.0)
	_cek("pemain mati setelah dipukuli", p.mati)
	print("[bot] selesai, gagal %d" % gagal)
	get_tree().quit(mini(gagal, 1))


func _hp_mayat() -> int:
	var n := 0
	for rb: RigidBody3D in Gore.inst._mayat[0]: n += rb.get_meta("hp")
	return n


func _jarak() -> float:
	return Vector2(p.position.x - m.musuh.position.x, p.position.z - m.musuh.position.z).length()


func _tunggu(syarat: Callable, detik: float) -> void:
	for _i in int(detik * Engine.physics_ticks_per_second):
		if syarat.call(): return
		await get_tree().physics_frame


func _baru() -> void:
	p.hp = 100.0
	p.position = Vector3(0.2, 0, -8.8)
	m.munculkan_musuh(Vector3(0.3, 0, -3.5))
	await _frame(5)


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
		await _frame(2)


func _ambil(berdiri: Vector3, benda: Vector3) -> void:
	p.position = berdiri
	await _frame(3)
	_bidik(benda)
	await _frame(3)
	await _tekan(KEY_E)


## Bidik salah satu bagian dan tebas sampai putus (0 = sampai mati), paling lama 12 detik.
## Kaki pertama ditebas sambil mundur dari 1,6 m; lebih dekat, badan dan tangan menutupinya. Kaki kedua sudah
## terjulur 0,75 m di belakang badan yang merayap, jadi pemain maju sampai berdiri di atasnya.
func _tebas_bagian(bagian: Array) -> void:
	var kaki: bool = bagian[0] >= 4
	for i in 720:
		var e := m.musuh
		if not is_instance_valid(e) or bagian.any(func(b: int) -> bool: return b > 0 and e.mask & (1 << b)): break
		var dekat := 0.0
		var jauh := 1.75
		if kaki and e.mask & 48: jauh = 0.72
		elif kaki: dekat = 1.6
		_bidik(e.body.part_pos(bagian[i / 60 % bagian.size()]))
		_tombol(KEY_S, _jarak() < dekat + 0.08 and dekat > 0.0)
		_tombol(KEY_W, _jarak() > jauh and jauh < 1.0)
		await get_tree().physics_frame
		if is_instance_valid(e) and _jarak() < jauh and _jarak() > dekat and p._jeda <= 0.0:
			await _klik()
	_tombol(KEY_S, false)
	_tombol(KEY_W, false)
