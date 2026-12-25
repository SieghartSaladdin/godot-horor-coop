extends Node
## Bot memakai tombol asli: F sebelum punya senter, jalan ke ujung lorong, E, lalu F lagi.
## --foto=<folder di luar proyek> memotret (hanya lewat diam.sh), --ambient=<angka> mengganti terang dasar.

var gagal := 0
var foto := ""
var p: Pemain


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--foto="): foto = a.get_slice("=", 1)
		if a.begins_with("--ambient="): Main.ambient = float(a.get_slice("=", 1))
	var m: Main = load("res://main.tscn").instantiate()
	add_child(m)
	p = m.pemain
	await _frame(10)
	await _potret("1_awal")
	await _tekan(KEY_F)
	_cek("F sebelum punya senter tidak menyalakan apa pun", not p.senter.visible and not p.punya_senter)
	await _tekan(KEY_E)
	_cek("E dari kejauhan tidak mengambil senter", not p.punya_senter)
	await _jalan(-3.0)
	await _potret("2_mulut_lorong")
	await _jalan(-8.6)
	await _potret("3_dekat_senter")
	p.pitch = -0.88
	await _frame(5)
	await _potret("4_melihat_senter")
	await _tekan(KEY_E)
	_cek("E di dekat senter mengambilnya", p.punya_senter)
	_cek("senter baru diambil masih mati", not p.senter.visible)
	p.pitch = 0.0
	p.yaw = PI
	await _frame(5)
	await _potret("5_mati")
	await _tekan(KEY_F)
	_cek("F sesudah punya senter menyalakan", p.senter.visible)
	await _potret("6_nyala")
	await _tekan(KEY_F)
	_cek("F lagi mematikan", not p.senter.visible)
	print("[bot] selesai, gagal %d" % gagal)
	get_tree().quit(mini(gagal, 1))


func _cek(apa: String, benar: bool) -> void:
	print("[bot] %s: %s" % ["LULUS" if benar else "GAGAL", apa])
	gagal += int(not benar)


func _frame(n: int) -> void:
	for _i in n: await get_tree().physics_frame


func _tombol(k: Key, turun: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k    # aksi bawaan seperti ui_cancel dicocokkan lewat keycode
	e.physical_keycode = k
	e.pressed = turun
	Input.parse_input_event(e)


func _tekan(k: Key) -> void:
	_tombol(k, true)
	await _frame(3)
	_tombol(k, false)
	await _frame(3)


func _jalan(z: float) -> void:
	_tombol(KEY_W, true)
	for _i in 900:
		if p.position.z <= z: break
		await get_tree().physics_frame
	_tombol(KEY_W, false)
	_cek("jalan sampai z=%.1f" % z, p.position.z <= z)
	await _frame(5)


func _potret(nama: String) -> void:
	if foto == "":
		return
	await _frame(5)
	await RenderingServer.frame_post_draw
	var g := get_viewport().get_texture().get_image()
	g.save_png(foto + "/" + nama + ".png")
	g.convert(Image.FORMAT_L8)
	var jumlah := 0
	var data := g.get_data()
	for b in data: jumlah += b
	print("[bot] FOTO %s terang %.1f/255" % [nama, float(jumlah) / data.size()])
