extends Node
## Tes jalan kaki: pemain digerakkan lewat input (bukan teleport) ke setiap interaksi penting,
## lalu dicek apakah ray interaksi pemain benar-benar bisa menargetnya. --area=kos|jagal|sarang

const TUJUAN := {
	"kos": ["door:kos_3", "senjata", "panel", "note:pengumuman", "note:buku5", "note:nota", "poster", "lift_kos", "lemari:*", "gerbang", "item"],
	"jagal": ["door:karyawan", "rak", "katup1", "katup2", "katup3", "note:jadwal", "note:catatan", "tuas", "lift_jagal", "lubang", "lemari:*", "item"],
	"sarang": ["lubang_balik", "item"],
}
var area := "kos"
var gagal := 0
var bagian := Vector2i(0, 1)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--area="): area = a.get_slice("=", 1)
		if a.begins_with("--bagian="): bagian = Vector2i(int(a.get_slice("=", 1).get_slice("/", 0)), int(a.get_slice("/", 1)))
	Story.mulai = {"kos": 2, "jagal": 5, "sarang": 9}[area]
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	var m: Node = load("res://main.tscn").instantiate()
	m.name = "Main"
	get_tree().root.add_child.call_deferred(m)
	await get_tree().create_timer(3.0).timeout
	await _uji()
	print("KAKI %s selesai, gagal %d" % [area, gagal])
	get_tree().quit(mini(gagal, 1))


func _uji() -> void:
	var g := Game.inst
	if g == null:
		_salah("permainan tidak mulai, jalankan dengan --solo")
		return
	var p: Player = g.players[1]
	g.safe = true
	g.story.set_process(false)
	for id: String in g.level.doors:
		if g.level.area_of(g.level.doors[id].pos) == area:
			g.set_door(id, 1)
	for k: String in ["kaset1", "kaset2", "kunci"]:
		if g.level.area_of(g.level.markers[k]) == area:
			g.drop(k, g.level.markers[k])
	if area == "kos":
		g.W.props["lift_buka"] = true
		g._sync_w()
	await get_tree().create_timer(2.0).timeout
	var acts := []
	for a: Area3D in g.find_children("*", "Area3D", true, false):
		var act := str(a.get_meta("act", ""))
		if act == "" or g.level.area_of(a.global_position) != area:
			continue
		for t: String in TUJUAN[area]:
			if act == t or (t == "lemari:*" and act.begins_with("lemari:")) or (t == "item" and act.begins_with("item:")):
				acts.append([act, a])
	for t: String in TUJUAN[area]:
		if t not in ["item", "lemari:*"] and not acts.any(func(x: Array) -> bool: return x[0] == t):
			_salah("%s tidak ada di area" % t)
	for i in acts.size():
		if i % bagian.y != bagian.x:
			continue
		var x: Array = acts[i]
		g.clear_enemies()
		if is_instance_valid(x[1]):
			await _datangi(g, p, x[0], x[1])
	print("KAKI %s: %d interaksi dicoba" % [area, acts.size()])


func _salah(s: String) -> void:
	gagal += 1
	print("GAGAL: " + s)


func _datangi(g: Game, p: Player, act: String, a: Area3D) -> void:
	var s: CollisionShape3D = a.find_children("*", "CollisionShape3D", true, false)[0]
	var at := s.global_position
	# Coba sel-sel terdekat; pemain sungguhan juga bergeser mencari sudut.
	var cells := []
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var c := Vector3(floorf(at.x / 2.0) * 2.0 + 1.0 + dx * 2, 0, floorf(at.z / 2.0) * 2.0 + 1.0 + dz * 2)
			if g.level.room_at(c) != "" and c.distance_to(at * Vector3(1, 0, 1)) < 3.6:
				cells.append(c)
	cells.sort_custom(func(u: Vector3, v: Vector3) -> bool: return u.distance_squared_to(at) < v.distance_squared_to(at))
	var macet := ""
	for c: Vector3 in cells:
		var jalur := g.level.path(p.global_position, c)
		if jalur.is_empty() or jalur[-1].distance_to(c) > 1.2:
			continue
		var ok := true
		for titik in jalur:
			if not await _langkah(p, titik):
				ok = false
				macet = "macet di %s menuju %s" % [p.global_position.snapped(Vector3.ONE * 0.1), titik]
				break
		if not ok:
			continue
		for maju in 4:
			_lihat(p, at)
			for _i in 3: await get_tree().physics_frame
			if _kena(p, act):
				return
			Input.action_press("maju")
			for _i in 12: await get_tree().physics_frame
			Input.action_release("maju")
	_salah("%s di %s tidak terjangkau. %s" % [act, at.snapped(Vector3.ONE * 0.1), macet])


## Sama seperti Player._cari_act, tapi tidak peduli apakah tombolnya aktif di bab ini.
func _kena(p: Player, act: String) -> bool:
	var dari := p.eye()
	var ke := dari + p.aim() * Player.JANGKAU
	var tembok := p._sinar(dari, ke, 1, false)
	var batas: float = Player.JANGKAU if tembok.is_empty() else dari.distance_to(tembok.position) + 0.1
	var kecuali: Array[RID] = p._abaikan.duplicate()
	for _i in 4:
		var r := p._sinar(dari, ke, 16, true, false, kecuali)
		if r.is_empty() or dari.distance_to(r.position) > batas:
			return false
		if r.collider.get_meta("act", "") == act:
			return true
		kecuali.append(r.rid)
	return false


func _lihat(p: Player, at: Vector3) -> void:
	var d := (at - p.eye()).normalized()
	p.yaw = atan2(-d.x, -d.z)
	p.pitch = asin(d.y)
	p._arahkan()


func _langkah(p: Player, titik: Vector3) -> bool:
	var batas := 0
	while (p.global_position * Vector3(1, 0, 1)).distance_to(titik * Vector3(1, 0, 1)) > 0.35:
		_lihat(p, Vector3(titik.x, p.eye().y, titik.z))
		Input.action_press("maju")
		await get_tree().physics_frame
		batas += 1
		if batas > 420:
			Input.action_release("maju")
			return false
	Input.action_release("maju")
	return true
