extends Node
## Tes urutan jumpscare: hening, langkah mendekat, tarikan, pecah, lalu kendali kembali. Pemain diam dan pemain lari.
## godot --headless --path . res://tests/kejut.tscn -- --solo      (foto: tests/diam.sh ... -- --solo --ke=FOLDER)

var gagal := 0
var ke := ""
var _n := 0
var _catat := {}
var _nama := ""


func cek(ok: bool, apa: String) -> void:
	print(("ok    " if ok else "GAGAL ") + apa)
	gagal += int(not ok)


func _process(_dt: float) -> void:
	if _nama == "":
		return
	var g := Game.inst
	var p: Player = g.players[1]
	if p.ditarik() and not _catat.has("tarik"):
		_catat["tarik"] = g.now
	if g.hud._kejut > 0.5 and not _catat.has("pecah"):
		_catat["pecah"] = g.now
	if ke != "" and p.ditarik():
		_n += 1
		get_viewport().get_texture().get_image().save_png("%s/%s_%02d.png" % [ke, _nama, _n])


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ke="): ke = a.get_slice("=", 1)
	var m: Node = load("res://main.tscn").instantiate()
	m.name = "Main"
	get_tree().root.add_child.call_deferred(m)
	while Game.inst == null or Game.inst.hud == null or not Game.inst.players.has(1):
		await get_tree().process_frame
	var g := Game.inst
	await get_tree().create_timer(1.0).timeout
	g.pindah_jalur()
	g.clear_enemies()
	g.adegan = false
	g.safe = true
	g.hud.fade(0.0, 0.0)
	var s := g.story
	var p: Player = g.players[1]
	p.frozen = false
	var titik := Vector3(8, 0, 13)
	for d: Array in [["monster", false], ["menyamar", false], ["ratri", false], ["monster", true], ["menyamar", true]]:
		_nama = "%s_%s" % [d[0], "lari" if d[1] else "diam"]
		_catat = {}
		_n = 0
		g.clear_enemies()
		p.global_position = titik
		p.yaw = -PI / 2
		p.light_on = true
		g.W.loop = "loop_kos"
		g.ratri.global_position = g.level.markers.ratri_kamar
		g.ratri.go_to(g.level.markers.ratri_kamar)
		await g.wait(0.6)
		var suasana := s._hening()
		var blk := await s._cari_belakang()
		cek(blk != Vector3.INF and blk.distance_to(p.global_position) > 2.3, _nama + ": ada tempat di belakang pemain")
		var n: Node3D = g.ratri
		if d[0] == "ratri":
			g.ratri.global_position = blk
		elif d[0] == "monster":
			n = g.spawn_enemy("daging", blk)
		else:
			n = s._disguise("udin", blk)
			n.act_as = "diam"
		if d[1]:
			Input.action_press("maju")
			Input.action_press("lari")
		var t := g.now
		var sampai: bool = await s._mendekat(n, 25.0)
		cek(sampai, "%s: sampai setelah %.1f dtk" % [_nama, g.now - t])
		cek(not _catat.has("tarik") and g.W.loop == "", _nama + ": hening dan kamera bebas selama mendekat")
		cek(g.now - t > 0.8, _nama + ": langkahnya sempat terdengar")
		if n is Enemy and n.act_as == "diam":
			n.reveal_now()
		await g.kejut(n, 1.2, 1.5, 0.6, n == g.ratri)
		Input.action_release("maju")
		Input.action_release("lari")
		cek(_catat.has("pecah") and _catat.pecah - _catat.tarik > 0.05 and _catat.pecah - _catat.tarik < 0.6, "%s: pecah %.2f dtk setelah kamera ditarik" % [_nama, _catat.get("pecah", 0.0) - _catat.get("tarik", 0.0)])
		await g.wait(0.5)
		cek(not p.ditarik() and p._cam.current, _nama + ": kendali kembali")
		s._ramai(suasana)
		cek(g.W.loop == "loop_kos", _nama + ": suasana kembali")
	_nama = ""
	print("LULUS" if gagal == 0 else "GAGAL %d" % gagal)
	get_tree().quit(mini(gagal, 1))
