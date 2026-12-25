extends Node
## Sebab harus mendahului akibat: tokoh tidak boleh protes disorot sebelum senter pemain mengenainya.
## godot --headless --path . res://tests/sebab.tscn -- --solo     Status keluar 0 = LULUS.

var gagal := 0
var ucapan: Array[String] = []


func cek(ok: bool, apa: String) -> void:
	print("ok    " if ok else "GAGAL ", apa)
	gagal += int(not ok)


func dengar(kata: String) -> bool:
	return ucapan.any(func(t: String) -> bool: return kata in t)


func _process(_dt: float) -> void:
	var g := Game.inst
	if g and g.hud and is_instance_valid(g.hud):
		var t: String = g.hud._sub_teks.get_parsed_text()
		if t != "" and (ucapan.is_empty() or ucapan[-1] != t):
			ucapan.append(t)


func tunggu(syarat: Callable, detik: float) -> bool:
	var sampai := Game.inst.now + detik
	while not syarat.call() and Game.inst.now < sampai:
		await get_tree().process_frame
	return syarat.call()


func _ready() -> void:
	Engine.time_scale = 3.0
	Engine.physics_ticks_per_second = 180
	var m: Node = load("res://main.tscn").instantiate()
	m.name = "Main"
	get_tree().root.add_child.call_deferred(m)
	while Game.inst == null or Game.inst.hud == null or not Game.inst.players.has(1):
		await get_tree().process_frame
	var g := Game.inst
	var p: Player = g.players[1]
	cek(await tunggu(func() -> bool: return g.W.props.get("telepon", false), 60.0), "telepon berdering")
	cek(not g.level._panah[0].visible, "panah hijau belum menyala sebelum telepon diangkat")
	p.global_position = Vector3(9.6, 0.05, 7.0)
	g.send_use("telepon")
	cek(await tunggu(func() -> bool: return int(g.W.doors.alat) != 2, 90.0), "ruang alat dibuka setelah telepon")
	cek(g.level._panah[0].visible, "panah hijau menyala setelah telepon")
	# Masuk, tutup pintunya, ambil senter, lalu menghadap rak: Wulan tidak kena sinar sama sekali.
	p.global_position = Vector3(3.0, 0.05, 18.6)
	p.yaw = PI
	await get_tree().create_timer(0.5).timeout
	g.send_use("rak_senter")
	await tunggu(func() -> bool: return p.punya_senter, 5.0)
	p.light_on = true
	cek(await tunggu(func() -> bool: return dengar("Halo?"), 40.0), "Wulan memanggil dari koridor")
	await tunggu(func() -> bool: return false, 24.0)
	cek(not dengar("Silau"), "24 detik tidak disorot, Wulan tidak protes silau")
	cek("koridor" in g.W.obj, "tujuannya menyuruh melihat ke koridor")
	p.global_position = Vector3(3.0, 0.05, 15.0)
	p.yaw = PI / 2
	p.pitch = 0.0
	await get_tree().create_timer(1.5).timeout
	cek(g.wulan.global_position.distance_to(p.global_position) > 15.0, "waktu dicari, belum ada siapa-siapa di koridor")
	cek(await tunggu(p.ditarik, 20.0), "ia mendekat sendiri, lalu kameranya ditarik")
	cek(g.wulan.global_position.distance_to(p.global_position) < 2.5, "sudah persis di sebelah pemain waktu kameranya ditarik")
	cek(not dengar("beneran ada orang"), "ia baru bicara setelah mengagetkan")
	cek(await tunggu(func() -> bool: return dengar("Silau"), 12.0), "begitu disorot, ia protes silau")
	cek(not g.wulan.body.menjerit, "wajahnya tetap wajah orang")
	print("LULUS" if gagal == 0 else "GAGAL %d" % gagal)
	get_tree().quit(gagal)
