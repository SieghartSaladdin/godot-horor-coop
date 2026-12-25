extends Node
## Tes layar muat: muncul sejak frame pertama, lampunya bergerak, tombol tidak tembus ke menu, lalu menu bisa dipakai.
## MESA_SHADER_CACHE_DISABLE=true XDG_DATA_HOME=<folder kosong> tests/diam.sh res://tests/buka.tscn [-- --ke=FOLDER]
## XDG kosong dan cache mati meniru komputer yang baru pertama kali membuka gamenya.

var gagal := 0
var _m: Node
var _l := 0
var _terlama := 0
var _maju := {}
var _ke := ""


func cek(ok: bool, apa: String) -> void:
	print(("ok    " if ok else "GAGAL ") + apa)
	gagal += int(not ok)


func _process(_dt: float) -> void:
	var t := Time.get_ticks_msec()
	if _l > 0:
		_terlama = maxi(_terlama, t - _l)
		if t - _l > 150:
			print("UKUR membeku %d ms, sampai %d ms" % [t - _l, t])
	_l = t


func _enter() -> void:
	for d: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_ENTER
		ev.physical_keycode = KEY_ENTER
		ev.pressed = d
		Input.parse_input_event(ev)


func jepret(nama: String) -> void:
	if _ke != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_ke, nama])


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ke="):
			_ke = a.trim_prefix("--ke=")
	print("UKUR skrip pertama di %d ms" % Time.get_ticks_msec())
	_m = load("res://main.tscn").instantiate()
	_m.name = "Main"
	get_tree().root.add_child.call_deferred(_m)
	await get_tree().process_frame
	var p: Pemuat = _m._pemuat
	cek(p != null, "layar muat ada sejak frame pertama")
	var setengah := false
	while is_instance_valid(p) and p.is_processing_input():
		_maju[p.maju] = true
		_enter()
		if p.maju > 0.5 and not setengah:
			setengah = true
			await jepret("muat")
		await get_tree().process_frame
	print("UKUR menu bisa dipakai di %d ms" % Time.get_ticks_msec())
	cek(_maju.size() > 15, "lampunya bergerak: %d langkah" % _maju.size())
	cek(Net.names.is_empty() and not Net.in_game, "Enter selama memuat tidak memulai apa-apa")
	cek(_m._level != null and Time.get_ticks_msec() >= Pemuat.MINIMAL, "ruangannya sudah jadi waktu layar muat ditutup")
	await get_tree().create_timer(0.8).timeout
	cek(not is_instance_valid(p), "layar muat dibuang")
	await jepret("menu")
	_enter()
	for i in 5:
		await get_tree().process_frame
	cek(not Net.names.is_empty(), "Enter di menu bekerja lagi")
	print("LULUS" if gagal == 0 else "GAGAL %d" % gagal)
	get_tree().quit(mini(gagal, 1))
