class_name Game
extends Node3D
## Inti permainan: sinkronisasi, damage, item, interaksi. Alur cerita ada di story.gd (hanya jalan di server).

signal tick

const LOOKS: Array[Dictionary] = [
	{"t": "orang", "seed": 11, "kulit": Color(0.72, 0.52, 0.38), "baju": Color(0.45, 0.12, 0.1), "celana": Color(0.16, 0.18, 0.25), "rambut": Color(0.06, 0.05, 0.05), "gaya": "pendek", "jaket": true},
	{"t": "orang", "seed": 22, "kulit": Color(0.62, 0.43, 0.3), "baju": Color(0.13, 0.27, 0.45), "celana": Color(0.2, 0.18, 0.15), "rambut": Color(0.1, 0.07, 0.05), "gaya": "panjang", "jaket": true},
	{"t": "orang", "seed": 33, "kulit": Color(0.78, 0.6, 0.46), "baju": Color(0.2, 0.36, 0.18), "celana": Color(0.12, 0.12, 0.13), "rambut": Color(0.05, 0.05, 0.06), "gaya": "botak", "jaket": true},
	{"t": "orang", "seed": 44, "kulit": Color(0.68, 0.48, 0.35), "baju": Color(0.36, 0.2, 0.42), "celana": Color(0.24, 0.22, 0.2), "rambut": Color(0.12, 0.08, 0.06), "gaya": "kuncir", "jaket": true},
]
const RATRI_LOOK := {"t": "orang", "seed": 3, "kulit": Color(0.66, 0.46, 0.33), "baju": Color(0.72, 0.55, 0.2), "celana": Color(0.15, 0.15, 0.2), "rambut": Color(0.05, 0.04, 0.05), "gaya": "kuncir", "jaket": false}
const WIRYO_LOOK := {"t": "orang", "seed": 70, "kulit": Color(0.6, 0.43, 0.32), "baju": Color(0.75, 0.73, 0.68), "celana": Color(0.25, 0.22, 0.2), "rambut": Color(0.6, 0.6, 0.6), "gaya": "botak", "jaket": false}
const BAYU_LOOK := {"t": "orang", "seed": 5, "kulit": Color(0.64, 0.45, 0.32), "baju": Color(0.2, 0.3, 0.34), "celana": Color(0.2, 0.2, 0.24), "rambut": Color(0.05, 0.05, 0.05), "gaya": "pendek", "jaket": false}

const UDIN_LOOK := {"t": "orang", "seed": 61, "kulit": Color(0.5, 0.38, 0.3), "baju": Color(0.62, 0.66, 0.7), "celana": Color(0.08, 0.1, 0.2), "rambut": Color(0.12, 0.12, 0.12), "gaya": "pendek", "jaket": false}

const DMG := [45.0, 34.0, 16.0]
const GAP := [0.45, 0.17, 0.75]
const LOUD := [3.0, 22.0, 30.0]
const LAMA_TOLONG := 3.0
const ITEM_NAME := {"sekring": "sekring", "peluru": "peluru pistol", "selongsong": "peluru shotgun", "baterai": "baterai", "perban": "perban", "kaset1": "kaset Bayu", "kaset2": "kaset", "kaset3": "kaset terakhir", "kunci": "kunci gudang karyawan"}
const ITEM_N := {"peluru": 12, "selongsong": 5, "baterai": 50, "perban": 45}

static var inst: Game

var level: Level
var gore: Gore
var hud: Hud
var ratri: Ratri
var boss: Boss
var story: Story
var players := {}
var enemies := {}
var P := {}
var W := {
	"stage": 0, "power": false, "doors": {}, "items": {}, "area": "kos", "obj": "", "sekring": 0, "terpasang": 0,
	"katup": [], "senjata": [], "rak": [], "wiryo": 0, "tubuh": [], "kunci": false, "kunci_ratri": false,
	"mati_ratri": 0, "lucut": false, "kunci_loker": false, "teman_tembak": 0, "loop": "loop_kos", "props": {}, "jasad": false, "akrab": 0, "jawab": -1, "tolong": 0,
}

var now := 0.0
var adegan := false:    # adegan yang boleh dilewati sedang jalan; mati sendiri begitu cerita menunggu pemain
	set(v):
		if v == adegan:
			return
		if lewati:
			lewati = false
			_bungkam.rpc()
		adegan = v
		_mau_lewat.clear()
		_adegan.rpc(v, 0, 0)
var lewati := false    # sudah disetujui: wait dan say langsung selesai sampai adegannya habis
var _mau_lewat := {}
var _tanya := {}
var _tanya_no := 0
var babak := 0    # naik saat cerita pindah jalur; adegan jalur lama yang masih menunggu tidak pernah lanjut
var flags := {}
var safe := true
var talking := false
var last_progress := 0.0
var _next_id := 1
var _last_shot := {}
var _kebal := {}
var _jatuh := {}      # pemain yang terbaring: {"habis": batas waktu menolong, "oleh": yang menjatuhkan}
var _ditolong := 0    # pemain tunggal yang sedang didatangi Ratri
var _kena := {}       # hitungan luka tiap tangan
var gagal := false    # bad ending sedang berjalan
var bisa_ulang := false
var _snap_t := 0.0
var _heal_t := 0.0
var _items := {}
var _wiryo: Body
var _jasad: Body
var _players_n: Node3D
var _enemies_n: Node3D
var _items_n: Node3D
var _bodies_done := false
var _loop := ""
var _chase_until := 0.0


func _enter_tree() -> void:
	inst = self


func _exit_tree() -> void:
	if inst == self:
		inst = null


func _ready() -> void:
	level = Level.new()
	level.name = "Level"
	add_child(level)
	level.build()
	gore = Gore.new()
	gore.name = "Gore"
	add_child(gore)
	_players_n = _group("Players")
	_enemies_n = _group("Enemies")
	_items_n = _group("Items")
	ratri = Ratri.new()
	ratri.name = "Ratri"
	add_child(ratri)
	ratri.global_position = level.markers.ratri_kamar
	if not Net.dedicated:
		hud = Hud.new()
		hud.name = "Hud"
		add_child(hud)
		hud.fade(1.0, 0.0)
	if multiplayer.is_server():
		for id: String in level.doors:
			W.doors[id] = level.doors[id].state
		Net.left.connect(_on_left)
		ratri.killed.connect(_ratri_killed)
		story = Story.new()
		story.g = self
		story.name = "Story"
		add_child(story)
		if not Net.dedicated:
			_add_player(1)
		story.run()
	else:
		_hello.rpc_id(1)


func _group(n: String) -> Node3D:
	var x := Node3D.new()
	x.name = n
	add_child(x)
	return x


func _process(dt: float) -> void:
	now += dt
	tick.emit()
	if boss and is_instance_valid(boss) and boss.is_queued_for_deletion():
		boss = null
	if hud:
		_local(players.get(Net.my_id()))
	if not multiplayer.is_server():
		return
	_urus_jatuh()
	_snap_t += dt
	if _snap_t >= 1.0 / 15.0:
		_snap_t = 0.0
		if not multiplayer.get_peers().is_empty():
			var es: Array[PackedFloat32Array] = []
			for e: Enemy in enemies.values():
				es.append(e.snap())
			_snap.rpc(ratri.snap(), es, boss.snap() if boss else PackedFloat32Array())


## Hal yang murni dirasakan pemain di komputer ini: senjata disita, musik kejaran, kaget.
func _local(me: Player) -> void:
	if me and P.has(me.pid):
		if me.armed == W.lucut:
			if W.lucut:
				me.disarm()
			else:
				me.rearm()
		for e: Enemy in enemies.values():
			if not e.chasing or e.kind not in ["peniru", "jagal"] or e.global_position.distance_to(me.global_position) > 16.0:
				continue
			_chase_until = now + 2.5
			if e.kind == "peniru" and not e.has_meta("kaget"):
				e.set_meta("kaget", true)
				if me.ditarik():
					continue
				me.scare(e.global_position)
				Sfx.kejut()
	var want: String = "loop_kejar" if now < _chase_until else W.loop
	if want != _loop:
		_loop = want
		Sfx.loop(want)


# ------------------------------------------------------------------ waktu untuk skrip cerita

## Menunggu lewat sinyal milik node ini sendiri, jadi skrip cerita mati bersih saat Game dihapus.
func wait(t: float) -> void:
	var b := babak
	var end := now + t
	await tick    # selalu lepas satu frame, supaya lingkaran cerita tidak macet saat adegan dilewati
	while b != babak or (now < end and not lewati):
		await tick


func until(cond: Callable) -> void:
	var b := babak
	if not cond.call():
		adegan = false
	while b != babak or not cond.call():
		await tick


## Cerita tidak pindah bagian selama ada yang tergeletak: pindah area akan membangunkannya cuma-cuma.
func tegak() -> bool:
	return P.values().all(func(d: Dictionary) -> bool: return not d.dead)


## Tunggu yang bukan bagian cerita (bangkit dari mati), jadi tidak ikut putus.
func _tunda(t: float) -> void:
	var end := now + t
	while now < end:
		await tick


func pindah_jalur() -> void:
	babak += 1
	adegan = false
	if not _tanya.is_empty():
		_tutup_pilihan.rpc(_tanya.no, -1)
		_tanya = {}
	talking = false
	ratri.talking = false
	_bungkam.rpc()


## Hentikan kalimat yang sedang diucapkan, di tengah kata sekalipun.
@rpc("authority", "call_local", "reliable")
func _bungkam() -> void:
	Sfx.bungkam()
	if hud:
		hud.subtitle("", "", 0.0)


func flag(n: String) -> void:
	flags[n] = true
	last_progress = now


# ------------------------------------------------------------------ pilihan jawaban

## Tawarkan jawaban ke semua pemain dan tunggu suara terbanyak. -1 = tidak ada yang menjawab.
## Dengan `hanya` berisi satu pemain, itu obrolan pribadinya: tidak menahan cerita, dan batal kalau ada dialog lain.
func tanya(opsi: Array, lama := 14.0, hanya := 0) -> int:
	var b := babak
	while b != babak or (talking and hanya == 0):
		await tick
	if lewati or P.is_empty():
		return -1
	_tanya_no += 1
	var q := {"no": _tanya_no, "n": opsi.size(), "pemilih": P.keys() if hanya == 0 else [hanya], "suara": {}}
	_tanya = q
	if hanya == 0:
		talking = true
	for id: int in q.pemilih:
		_buka_pilihan.rpc_id(id, q.no, opsi, lama, q.pemilih.size() > 1, hanya == 0)
	var end := now + lama
	await tick
	while b != babak or (now < end and not lewati and (hanya == 0 or not talking) and q.pemilih.any(func(id: int) -> bool: return P.has(id) and not q.suara.has(id))):
		await tick
	var menang := pemenang(opsi.size(), q.suara)
	if _tanya == q:
		_tanya = {}
	for id: int in q.pemilih:
		if P.has(id):
			_tutup_pilihan.rpc_id(id, q.no, menang)
	await wait(1.1 if q.pemilih.size() > 1 else 0.35)
	if hanya == 0:
		talking = false
	return menang


## Seri diundi di antara yang seri saja.
static func pemenang(n: int, suara: Dictionary) -> int:
	var jumlah: Array = range(n).map(func(i: int) -> int: return suara.values().count(i))
	if jumlah.max() == 0:
		return -1
	return range(n).filter(func(i: int) -> bool: return jumlah[i] == jumlah.max()).pick_random()


func kirim_suara(no: int, i: int) -> void:
	if multiplayer.is_server():
		_suara(no, i)
	else:
		_suara.rpc_id(1, no, i)


@rpc("any_peer", "reliable")
func _suara(no: int, i: int) -> void:
	if not multiplayer.is_server():
		return
	var id := _sender()
	if _tanya.get("no", -1) != no or not _tanya.pemilih.has(id) or i < 0 or i >= _tanya.n:
		return
	_tanya.suara[id] = i
	for p: int in _tanya.pemilih:
		if P.has(p):
			_hitungan.rpc_id(p, no, _tanya.suara)


@rpc("authority", "call_local", "reliable")
func _buka_pilihan(no: int, opsi: Array, lama: float, ramai: bool, ulang: bool) -> void:
	if hud:
		hud.pilihan(no, opsi, lama, ramai, ulang)


@rpc("authority", "call_local", "reliable")
func _hitungan(no: int, suara: Dictionary) -> void:
	if hud:
		hud.hitungan(no, suara)


@rpc("authority", "call_local", "reliable")
func _tutup_pilihan(no: int, menang: int) -> void:
	if hud:
		hud.tutup_pilihan(no, menang)


# ------------------------------------------------------------------ lewati adegan

func minta_lewat() -> void:
	if multiplayer.is_server():
		_minta_lewat()
	else:
		_minta_lewat.rpc_id(1)


@rpc("any_peer", "reliable")
func _minta_lewat() -> void:
	if multiplayer.is_server() and adegan and not lewati and P.has(_sender()):
		_mau_lewat[_sender()] = true
		_cek_lewat()


## Lebih dari separuh pemain harus setuju.
func _cek_lewat() -> void:
	if not adegan or lewati or P.is_empty():
		return
	var mau: int = P.keys().filter(func(id: int) -> bool: return _mau_lewat.has(id)).size()
	var perlu := P.size() / 2 + 1
	if mau >= perlu:
		lewati = true
		_bungkam.rpc()
		_adegan.rpc(false, 0, 0)
	elif mau > 0:
		_adegan.rpc(true, mau, perlu)


@rpc("authority", "call_local", "reliable")
func _adegan(jalan: bool, mau: int, perlu: int) -> void:
	if hud:
		hud.tawar_lewat(jalan, mau, perlu)


# ------------------------------------------------------------------ pemain masuk/keluar

@rpc("any_peer", "reliable")
func _hello() -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if not Net.names.has(id):
		return
	_welcome.rpc_id(id, W, P)
	_adegan.rpc_id(id, adegan and not lewati, 0, 0)
	for e: Enemy in enemies.values():
		_spawned.rpc_id(id, e.id, e.kind, e.global_position, e.look, e.hp_mul)
	_add_player(id)


@rpc("authority", "reliable")
func _welcome(w: Dictionary, p: Dictionary) -> void:
	_set_world(w)
	_set_players(p)


func _add_player(id: int) -> void:
	if P.has(id):
		return
	var used := P.values().map(func(p: Dictionary) -> int: return p.i)
	var lama: Dictionary = Net.titik.get("P", {})
	var i: int = lama[id].i if lama.has(id) else 0    # setelah mengulang, bajunya tetap sama
	if used.has(i) or not lama.has(id):
		i = 0
		while used.has(i) or lama.values().any(func(p: Dictionary) -> bool: return p.i == i):
			i += 1
	P[id] = {"name": Net.names.get(id, "Pemain"), "hp": 100.0, "dead": false, "deaths": 0, "i": i, "col": LOOKS[i % 4].baju, "putus": 0, "jatuh": 0}
	_sync_p()
	_respawned.rpc(id, _spawn_point(i))
	_bekali(id)
	if story.started:
		_black.rpc_id(id, [], 0.0)
		_fade.rpc_id(id, 0.0, 2.0)
		_sync_w()


## Yang menyusul di tengah permainan langsung dapat senjata yang sudah ditemukan rombongan.
func _bekali(id: int) -> void:
	# Sudah tercatat punya senjata padahal baru datang: komputernya lambat, dan bab sudah diulang tanpa menunggunya.
	if W.senjata.has(id) or W.rak.has(id):
		_pulihkan_bekal.rpc_id(id)
		return
	if not W.senjata.is_empty() and not W.senjata.has(id):
		W.senjata.append(id)
		_got.rpc_id(id, "pistol", 1)
		_got.rpc_id(id, "peluru", 24)
	if not W.rak.is_empty() and not W.rak.has(id):
		W.rak.append(id)
		_got.rpc_id(id, "shotgun", 1)
		_got.rpc_id(id, "selongsong", 6)


func _on_left(id: int) -> void:
	P.erase(id)
	_sync_p()
	_cek_lewat()


func _spawn_point(i: int) -> Vector3:
	var m: Vector3 = level.markers["spawn_" + W.area]
	return m + Vector3(0.55, 0, 0).rotated(Vector3.UP, TAU * i / 4.0) + Vector3(0, 0.05, 0)


func living() -> Array[Player]:
	var o: Array[Player] = []
	for id: int in players:
		if P.has(id) and not P[id].dead:
			o.append(players[id])
	return o


func many() -> bool:
	return P.size() > 1


static func tk() -> Dictionary:
	return Net.TINGKAT[Net.tingkat]


# ------------------------------------------------------------------ titik ulang

## Simpan keadaan di awal bab. `lain` hanya terisi untuk jalur cerita yang lain.
func catat_titik(bab: int, lain := []) -> void:
	Net.titik = {"bab": bab, "lain": lain, "W": W.duplicate(true), "P": P.duplicate(true), "flags": flags.duplicate(), "next": _next_id}
	_catat_bekal.rpc()


@rpc("authority", "call_local", "reliable")
func _catat_bekal() -> void:
	var me: Player = players.get(Net.my_id())
	if me:
		Net.bekal = me.bekal()


@rpc("authority", "call_local", "reliable")
func _pulihkan_bekal() -> void:
	var me: Player = players.get(Net.my_id())
	if me and not Net.bekal.is_empty():
		me.pulihkan(Net.bekal)


## Kembalikan dunia ke titik ulang terakhir. Game ini baru dirakit, jadi cukup mengisi keadaannya.
func pulihkan() -> void:
	var t: Dictionary = Net.titik
	var w: Dictionary = t.W.duplicate(true)
	w.obj = ""
	if w.stage == Story.IBU:    # stage itu akan melahirkan Ibu lagi, padahal ia sudah mati
		w.stage = Story.TUBUH
	flags = t.flags.duplicate()
	_next_id = maxi(_next_id, t.next)
	for id: int in P:
		if t.P.has(id):
			for k: String in ["deaths", "putus", "jatuh"]:
				P[id][k] = t.P[id][k]
			P[id].hp = maxf(60.0, t.P[id].hp)
	_world.rpc(w)
	_sync_p()
	for id: int in P:
		_respawned.rpc(id, _spawn_point(P[id].i))
		if t.P.has(id):
			_pulihkan_bekal.rpc_id(id)
		else:
			_bekali(id)
	ratri.global_position = level.markers["spawn_" + W.area] + Vector3(0, 0, 0.9)


# ------------------------------------------------------------------ sinkronisasi keadaan

func _sync_p() -> void:
	_players.rpc(P)


func _sync_w() -> void:
	_world.rpc(W)


@rpc("authority", "call_local", "reliable")
func _players(p: Dictionary) -> void:
	_set_players(p)


@rpc("authority", "call_local", "reliable")
func _world(w: Dictionary) -> void:
	_set_world(w)


func _set_players(p: Dictionary) -> void:
	P = p
	for id: int in P:
		if not players.has(id):
			var n := Player.new()
			n.name = str(id)
			var look: Dictionary = LOOKS[P[id].i % 4].duplicate()
			look["nama"] = P[id].name
			_players_n.add_child(n)
			n.setup(id, look)
			n.global_position = _spawn_point(P[id].i)
			n.atur_putus(P[id].putus, false)
			players[id] = n
	for id: int in players.keys():
		if not P.has(id):
			players[id].queue_free()
			players.erase(id)
		else:
			players[id].atur_putus(P[id].putus)


func _set_world(w: Dictionary) -> void:
	W = w
	for id: String in W.doors:
		if level.doors.has(id) and level.doors[id].state != W.doors[id]:
			level.set_door(id, W.doors[id])
	level.set_power(W.power)
	for k: String in W.props:
		level.set_prop(k, W.props[k])
	for id: int in _items.keys():
		if not W.items.has(id):
			_items[id].queue_free()
			_items.erase(id)
	for id: int in W.items:
		if not _items.has(id):
			_items[id] = _make_item(id, W.items[id])
	if W.area == "sarang" and W.stage == Story.IBU and boss == null:
		boss = Boss.new()
		boss.name = "Boss"
		add_child(boss)
		boss.global_position = level.markers.boss
		boss.setup(maxi(1, P.size()))
		if multiplayer.is_server():
			boss.cords_cut.connect(flag.bind("tali"))
			boss.died.connect(flag.bind("ibu_mati"))
	elif boss and W.stage > Story.IBU and W.area != "sarang":
		boss.queue_free()
		boss = null
	if W.wiryo > 0 and _wiryo == null:
		_wiryo = Body.new()
		add_child(_wiryo)
		_wiryo.global_position = level.markers.wiryo
		_wiryo.build(WIRYO_LOOK)
		_wiryo.set_hit_owner("n", "wiryo")
		_wiryo.anim = Body.A.DOWN
		gore.pool(level.markers.wiryo, 1.6, Gore.TERANG)
	if W.jasad and _jasad == null:
		_jasad = Body.new()
		add_child(_jasad)
		_jasad.global_position = level.markers.ratri_kamar
		_jasad.build(RATRI_LOOK)
		_jasad.set_hit_owner("r", "jasad")
		_jasad.anim = Body.A.DOWN
		gore.pool(level.markers.ratri_kamar, 1.6, Gore.GELAP)
	elif not W.jasad and _jasad:
		_jasad.queue_free()
		_jasad = null
	if not W.tubuh.is_empty() and not _bodies_done:
		_bodies_done = true
		level.set_bodies(_bodies(W.tubuh))
	if not Net.dedicated:
		if hud and hud.get_meta("obj", "") != W.obj:
			hud.set_meta("obj", W.obj)
			hud.objective(W.obj)


func _bodies(rows: Array) -> Array:
	var o := []
	for r: Array in rows:
		var look: Dictionary = {"bayu": BAYU_LOOK, "ratri": RATRI_LOOK}.get(r[0], LOOKS[int(r[3]) % 4]).duplicate()
		for i: int in r[2]:
			look = look.duplicate()
			if r[0] == "ratri" and i < 4:
				look.gaya = "pendek"
			o.append({"label": r[1] if r[2] == 1 else "%s\n%d" % [r[1], i + 1], "look": look, "blood": Gore.TERANG if r[0] == "bayu" else Gore.GELAP})
	return o


@rpc("authority", "unreliable_ordered")
func _snap(r: PackedFloat32Array, es: Array[PackedFloat32Array], b: PackedFloat32Array) -> void:
	ratri.apply_snap(r)
	for s in es:
		var e: Enemy = enemies.get(int(s[0]))
		if e:
			e.apply_snap(s)
	if boss and not b.is_empty():
		boss.apply_snap(b)


# ------------------------------------------------------------------ musuh

func spawn_enemy(kind: String, pos: Vector3, look: Dictionary = {}) -> Enemy:
	var id := _next_id
	_next_id += 1
	if look.is_empty():
		look = {"t": kind, "seed": randi() % 10000}
	_spawned.rpc(id, kind, pos, look, 1.0 + 0.5 * (maxi(1, P.size()) - 1))
	return enemies[id]


@rpc("authority", "call_local", "reliable")
func _spawned(id: int, kind: String, pos: Vector3, look: Dictionary, mul: float) -> void:
	if enemies.has(id):
		return
	var e := Enemy.new()
	e.name = str(id)
	e.hp_mul = mul
	_enemies_n.add_child(e)
	e.global_position = pos
	e.setup(id, kind, look)
	enemies[id] = e


func enemy_died(e: Enemy, part: int, dir: Vector3) -> void:
	if not enemies.has(e.id):
		return
	flags["bunuh"] = flags.get("bunuh", 0) + 1
	if e.asli:
		W.mati_ratri += 1
		_bungkam.rpc()
		_gone.rpc(e.id, part, dir, true)
		story.lain_mati()
		return
	if e.kind == "jagal":
		flag("jagal_mati")
	var t: float = randf() / tk().barang
	if e.kind == "jagal":
		drop("selongsong", e.global_position)
		drop("perban", e.global_position + Vector3(0.5, 0, 0))
	elif t < 0.34:
		drop("selongsong" if W.stage >= Story.KATUP and randf() < 0.5 else "peluru", e.global_position)
	elif t < 0.42:
		drop("perban", e.global_position)
	_gone.rpc(e.id, part, dir, true)


func clear_enemies() -> void:
	for id: int in enemies.keys():
		_gone.rpc(id, 0, Vector3.ZERO, false)


@rpc("authority", "call_local", "reliable")
func _gone(id: int, part: int, dir: Vector3, show_death: bool) -> void:
	var e: Enemy = enemies.get(id)
	if e == null:
		return
	enemies.erase(id)
	if show_death:
		var col := Gore.GELAP if e.kind == "peniru" else Gore.MERAH
		var at := e.body.part_pos(part)
		gore.burst(at, dir, 40, col)
		gore.pool(e.global_position, 1.3, col)
		e.body.ragdoll(gore, dir * 4.0, col)
		Sfx.play("daging%d" % (randi() % 3), at)
	e.queue_free()


func noise(pos: Vector3, radius: float) -> void:
	for e: Enemy in enemies.values():
		if e.global_position.distance_to(pos) < radius:
			e.hear(pos)


# ------------------------------------------------------------------ tembakan & damage

func send_shot(weapon: int, origin: Vector3, dir: Vector3, hits: Array) -> void:
	_shot_visual(weapon, dir, hits)
	if multiplayer.is_server():
		_srv_shot(weapon, origin, dir, hits)
	else:
		_srv_shot.rpc_id(1, weapon, origin, dir, hits)


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id != 0 else multiplayer.get_unique_id()


@rpc("any_peer", "reliable")
func _srv_shot(weapon: int, origin: Vector3, dir: Vector3, hits: Array) -> void:
	if not multiplayer.is_server():
		return
	var id := _sender()
	if not P.has(id) or P[id].dead or W.lucut or players[id].hiding >= 0 or weapon < 0 or weapon > 2 or hits.size() > 10 or not dir.is_finite() or not origin.is_finite():
		return
	if now - _last_shot.get(id, -9.0) < GAP[weapon]:
		return
	_last_shot[id] = now
	for p: int in multiplayer.get_peers():
		if p != id and P.has(p):
			_fx_shot.rpc_id(p, id, weapon, dir, hits)
	if id != multiplayer.get_unique_id() and players.has(id):
		players[id].shot_fx(weapon, not hits.is_empty())
		_shot_visual(weapon, dir, hits)
	noise(origin, LOUD[weapon])
	for h: Variant in hits:
		if not (h is Array and h.size() >= 5 and h[0] is String and h[3] is Vector3):
			continue
		var part := clampi(int(h[2]), 0, 5)
		var mul := 1.0
		if weapon == 2:
			mul = clampf(1.6 - origin.distance_to(h[3]) / 14.0, 0.35, 1.4)
		var d: float = DMG[weapon] * mul
		match h[0]:
			"e":
				var e: Enemy = enemies.get(int(h[1]))
				if e:
					e.hit(part, d, dir, h[3], weapon, id)
			"p":
				var v := int(h[1])
				if v != id and P.has(v):
					damage_player(v, d * (2.0 if part == 1 else 1.0), part, dir, str(id), 1.0 if weapon < 2 else (0.7 if mul > 1.15 else 0.2))
			"r":
				damage_ratri(d, part, dir, id)
			"b":
				hit_boss(str(h[1]), d)


@rpc("authority", "reliable")
func _fx_shot(id: int, weapon: int, dir: Vector3, hits: Array) -> void:
	if players.has(id):
		players[id].shot_fx(weapon, not hits.is_empty())
	_shot_visual(weapon, dir, hits)


func _shot_visual(weapon: int, dir: Vector3, hits: Array) -> void:
	var n := 9 if weapon == 2 else 22
	for h: Array in hits:
		var at: Vector3 = h[3]
		match h[0]:
			"w":
				if weapon > 0:
					gore.hole(at, h[4])
				else:
					Sfx.play("bacok", at)
				continue
			"e":
				var e: Enemy = enemies.get(int(h[1]))
				gore.burst(at, dir, n, Gore.GELAP if e and e.kind == "peniru" else Gore.MERAH)
			"p", "r":
				gore.burst(at, dir, n, Gore.GELAP)
			"n":
				gore.burst(at, dir, n, Gore.TERANG)
			"b":
				gore.burst(at, -dir, n, Gore.MERAH)
			_:
				continue
		if weapon < 2 or h == hits[0]:
			Sfx.play("tebas" if weapon == 0 else "daging%d" % (randi() % 3), at)


## `luka` = seberapa besar hitungannya untuk memutuskan tangan; satu peluru shotgun jauh lebih kecil dari satu bacokan.
func damage_player(id: int, dmg: float, part: int, dir: Vector3, by: String, luka := 1.0) -> void:
	if safe or gagal or not P.has(id) or P[id].dead or now < _kebal.get(id, 0.0):
		return
	if not by.is_valid_int():
		dmg *= tk().pukul
	if part in [2, 3]:
		dmg *= 0.5
		_luka_tangan(id, part, luka)
	P[id].hp -= dmg
	if by.is_valid_int():
		story.friendly_fire(id)
	if P[id].hp > 0.0:
		_sync_p()
		_hurt.rpc_id(id, dmg, dir)
		if by.is_valid_int() == false:
			_fx.rpc("burst", [players[id].global_position + Vector3(0, 1.2, 0), dir, 14, Gore.GELAP])
		return
	P[id].hp = 0.0
	P[id].dead = true
	P[id].jatuh += 1
	if by.is_valid_int():
		W.teman_tembak += 1
	_sync_p()
	if players[id].hiding >= 0:
		_unhide.rpc(id)
	var lama: float = tk().tolong[mini(P[id].jatuh, tk().tolong.size()) - 1]
	if not many():
		lama = 16.0 if _ratri_bisa(id) else 0.0
	_jatuh[id] = {"habis": now + maxf(lama, 2.6), "oleh": by}
	_tumbang.rpc(id, dir, lama, players[id].global_position)
	if not many() and lama > 0.0:
		_ratri_menolong(id)


## Dua luka di tangan yang sama memutuskannya. Cuma satu tangan yang bisa hilang, supaya permainan tetap bisa ditamatkan.
func _luka_tangan(id: int, part: int, luka: float) -> void:
	if P[id].putus != 0:
		return
	var k: Array = _kena.get_or_add(id, [0.0, 0.0])
	k[part - 2] += luka
	if k[part - 2] >= 2.0:
		_kena.erase(id)
		P[id].putus = part


# ------------------------------------------------------------------ jatuh dan ditolong

func _urus_jatuh() -> void:
	if gagal or _jatuh.is_empty():
		return
	for id: int in _jatuh.keys():
		if not P.has(id) or not P[id].dead:
			_jatuh.erase(id)
		elif now >= _jatuh[id].habis:
			gagal = true
			story.tamat_buruk(id, _jatuh[id].oleh, not living().is_empty())
			return
		elif living().is_empty() and _ditolong != id:    # tidak ada lagi yang bisa menolong
			_jatuh[id].habis = minf(_jatuh[id].habis, now + 2.6)


## Jatah Ratri dihitung di W.tolong; Story mengosongkannya tiap bab kalau tingkatnya mengizinkan.
func _ratri_bisa(id: int) -> bool:
	return tk().ratri != "" and W.tolong < 1 and not ratri.dead and not ratri.down and ratri.mode != "diam" and ratri.global_position.distance_to(players[id].global_position) < 16.0


func _ratri_menolong(id: int) -> void:
	W.tolong += 1
	_ditolong = id
	var b := babak
	var ikut := ratri.mode == "ikut"
	var kebal := ratri.invul
	ratri.invul = true
	var at: Vector3 = players[id].global_position
	var sisi := Enemy._flat(ratri.global_position - at)
	at += (sisi.normalized() if sisi.length() > 0.1 else Vector3.BACK) * 0.8
	ratri.go_to(at, players[id].global_position)
	var end := now + 7.0
	while now < end and ratri.global_position.distance_to(at) > 1.0:
		await tick
	if ratri.global_position.distance_to(at) > 1.0:
		ratri.global_position = at
	await _tunda(2.4)
	_ditolong = 0
	ratri.invul = kebal
	if b != babak or gagal:
		return
	if ikut:
		ratri.follow()
	if P.has(id) and P[id].dead:
		_bangkitkan(id)
		story.healed()


func _bangkitkan(id: int) -> void:
	_jatuh.erase(id)
	_kebal[id] = now + 3.0
	P[id].dead = false
	P[id].hp = 40.0
	for e: Enemy in enemies.values():
		if e.state != Enemy.S.NYAMAR and e.global_position.distance_to(players[id].global_position) < 7.0:
			e._beku = 1.6
	_sync_p()
	_bangun.rpc(id)


@rpc("authority", "call_local", "reliable")
func _hurt(dmg: float, dir: Vector3) -> void:
	var me: Player = players.get(Net.my_id())
	if me:
		me.hurt(dmg, dir)
		hud.hurt(clampf(dmg / 30.0, 0.3, 1.0))
		Sfx.play("sakit%d" % (randi() % 2))


@rpc("authority", "call_local", "reliable")
func _tumbang(id: int, dir: Vector3, lama: float, pos: Vector3) -> void:
	var p: Player = players.get(id)
	if p == null:
		return
	if not p.mine:    # samakan dengan server, supaya penolongnya berdiri di tempat yang benar
		p.global_position = pos
	var at := p.global_position
	gore.burst(at + Vector3(0, 1.2, 0), dir, 60, Gore.GELAP)
	gore.pool(at, 1.3, Gore.GELAP)
	Sfx.play("daging0", at)
	p.tumbang(lama)
	if id == Net.my_id() and hud:
		Sfx.play("sakit0")
		hud.death(true, lama)


@rpc("authority", "call_local", "reliable")
func _bangun(id: int) -> void:
	var p: Player = players.get(id)
	if p == null:
		return
	p.bangkit()
	if id == Net.my_id() and hud:
		hud.death(false, 0.0)


## Badan pemain yang gagal ditolong diganti monster di tempat yang sama.
@rpc("authority", "call_local", "reliable")
func _hilangkan_badan(id: int) -> void:
	if players.has(id):
		players[id].hilang()


@rpc("authority", "call_local", "reliable")
func _respawned(id: int, pos: Vector3) -> void:
	if players.has(id):
		players[id].global_position = pos


# ------------------------------------------------------------------ jumpscare utama

## Sosoknya sampai di depan muka pemain terdekat, lalu suaranya pecah. `ramah` = ternyata orang, wajahnya tetap biasa. `wajah` = false: cuma diperlihatkan, tanpa menerjang. Semua pemain melihat dari mata yang diterjang,
## jadi yang jauh pun kena. Selama itu monster lain diam dan pemain kebal. `lebar` = ukuran sasaran dalam meter.
func kejut(n: Node3D, lama := 1.6, tinggi := 1.5, lebar := 0.6, ramah := false, wajah := true) -> void:
	if lewati or not is_instance_valid(n) or P.is_empty():
		return
	var orang: bool = wajah and (n is Enemy or n is Ratri) and n.body != null
	var at: Vector3 = n.body.part_pos(1) if orang else n.global_position + Vector3.UP * tinggi
	var dekat: Player = null
	for p in living():
		if dekat == null or p.global_position.distance_to(at) < dekat.global_position.distance_to(at):
			dekat = p
	var arah := Enemy._flat(dekat.eye() - at).normalized() if dekat else Vector3.BACK
	if arah == Vector3.ZERO:
		arah = Vector3.BACK
	var kam := at + arah * 0.9
	var jarak := lebar * 2.2
	var dari_mata: bool = (orang or not wajah) and dekat != null and dekat.eye().distance_to(at) < 9.0 and (level.clear_face(dekat.eye(), at) if orang else level.clear_line(dekat.eye(), at))
	var halang: Array = living().map(func(p: Player) -> Vector3: return p.global_position) + ([] if n == ratri else [ratri.global_position])
	var titik := func(ketat: bool) -> Variant:
		for sudut: float in [0.5, -0.5, 0.0, 0.95, -0.95, 1.5, -1.5, 2.3, -2.3, PI]:
			var c := at + arah.rotated(Vector3.UP, sudut) * jarak
			var lega := halang.all(func(o: Vector3) -> bool: return Geometry3D.get_closest_point_to_segment(Vector3(o.x, at.y, o.z), at, c).distance_to(Vector3(o.x, at.y, o.z)) > (0.9 if ketat else 0.5))
			if lega and level.room_at(c) != "" and (level.clear_face(c, at) if ketat else level.clear_line(at, c)):
				return sudut
		return null
	var pilih: Variant = null if dari_mata else titik.call(true)    # kusen pintu tidak boleh menutupi separuh wajahnya
	if pilih == null and not dari_mata:
		pilih = titik.call(false)
	if dari_mata:
		kam = dekat.eye()
	elif pilih != null:
		kam = at + arah.rotated(Vector3.UP, pilih) * jarak
	var ke := n.global_position
	var maju := 0.0
	if n is Enemy and not orang:    # cuma diperlihatkan, tapi tetap menatap yang melihatnya
		n.rotation.y = atan2(at.x - kam.x, at.z - kam.z)
	if orang and n is Enemy:
		var sampai := Enemy._flat(kam) - Enemy._flat(kam - at).normalized() * (lebar * 0.55 + 0.5)    # badannya condong waktu lari, kepalanya setengah meter di depan
		ke = Vector3(sampai.x, ke.y, sampai.z)
		# Cukup lama untuk sadar ada yang datang, terlalu singkat untuk bersiap. Lewat dari 0,4 detik terasa telat.
		maju = clampf(n.global_position.distance_to(ke) / 10.0, 0.26, 0.42)
	if orang and (n == ratri or n.global_position.distance_to(ke) < 1.2):
		ke = n.global_position
		maju = 0.16    # sudah di sebelahnya: tinggal tersentak menoleh
	for e: Enemy in enemies.values():
		if e.state != Enemy.S.NYAMAR:
			e._beku = maxf(e._beku, maju + lama + (0.7 if e == n else 0.0))
	for id: int in P:
		_kebal[id] = maxf(_kebal.get(id, 0.0), now + maju + lama + 0.8)
	_kejut.rpc(n.id if orang and n is Enemy else (0 if n == ratri else -1), at, kam, ke, maju, lama, lebar, ramah)
	await wait(maju + lama)


@rpc("authority", "call_local", "reliable")
func _kejut(id: int, at: Vector3, kam: Vector3, ke: Vector3, maju: float, lama: float, lebar: float, ramah: bool) -> void:
	var siapa: Node3D = ratri if id == 0 else enemies.get(id)
	if siapa:
		siapa.rotation.y = atan2(at.x - kam.x, at.z - kam.z)
	if siapa is Enemy and siapa.position.distance_to(ke) > 0.1:
		siapa.terjang(ke, maju)
		Sfx.play("terjang", null, 0.0, 0.0)
	var me: Player = players.get(Net.my_id())
	if me == null or hud == null:
		return
	for e: Enemy in enemies.values():
		if e.global_position.distance_to(at) < 8.0:
			e.set_meta("kaget", true)
	hud.sorot(maju + lama)
	me.tarik(at, kam, maju, lama, lebar, siapa, ramah)


func damage_ratri(dmg: float, part: int, dir: Vector3, by_player: int) -> void:
	if safe:
		return
	ratri.hit(part, dmg, dir, by_player)


func _ratri_killed(by: int) -> void:
	W.mati_ratri += 1
	_sync_w()
	story.ratri_killed(by)


func hit_boss(part: String, dmg: float) -> void:
	if boss:
		boss.hit(part, dmg, level.markers.boss)


# ------------------------------------------------------------------ item

func drop(t: String, pos: Vector3) -> int:
	var id := _next_id
	_next_id += 1
	W.items[id] = {"t": t, "p": pos + Vector3(0, 0.02, 0)}
	_sync_w()
	return id


## Sebar item ke titik acak; satu ruangan paling banyak satu sekring.
func scatter(area: String, counts: Dictionary, skip: Array = []) -> void:
	var free := []
	for room: String in level.spots:
		if room.begins_with(area + ":") and not skip.has(room):
			for s: Vector3 in level.spots[room]:
				free.append([room, s])
	free.shuffle()
	var used := {}
	for t: String in counts:
		var n: int = counts[t]
		if t in ["peluru", "selongsong", "perban"]:
			n = ceili(n * tk().barang)
		for _i in n:
			for k in free.size():
				var f: Array = free[k]
				if t == "sekring" and used.has(f[0]):
					continue
				used[f[0]] = true
				var id := _next_id
				_next_id += 1
				W.items[id] = {"t": t, "p": f[1]}
				free.remove_at(k)
				break
	_sync_w()


func _make_item(id: int, it: Dictionary) -> Node3D:
	var n := Node3D.new()
	_items_n.add_child(n)
	n.global_position = it.p
	n.rotation.y = fmod(id * 1.7, TAU)
	var m := MB.new(id)
	var o := Transform3D.IDENTITY
	var glow := Color(1, 0.8, 0.5)
	match it.t:
		"sekring":
			m.cyl(o.translated(Vector3(0, 0.0, 0)), 0.035, 0.035, 0.03, 8, Color(0.7, 0.55, 0.25))
			m.cyl(o.translated(Vector3(0, 0.03, 0)), 0.045, 0.045, 0.09, 8, Color(0.85, 0.83, 0.75))
			m.cyl(o.translated(Vector3(0, 0.12, 0)), 0.035, 0.02, 0.03, 8, Color(0.7, 0.55, 0.25))
			glow = Color(1, 0.55, 0.2)
		"peluru":
			m.box(o.translated(Vector3(0, 0.035, 0)), Vector3(0.13, 0.07, 0.09), Color(0.5, 0.35, 0.12))
			for i in 4:
				m.cyl(o.translated(Vector3(-0.045 + i * 0.03, 0.07, 0)), 0.01, 0.006, 0.03, 5, Color(0.85, 0.65, 0.25))
		"selongsong":
			for i in 4:
				m.cyl(o.translated(Vector3(-0.06 + i * 0.04, 0, 0)), 0.016, 0.016, 0.025, 6, Color(0.8, 0.6, 0.25))
				m.cyl(o.translated(Vector3(-0.06 + i * 0.04, 0.025, 0)), 0.016, 0.016, 0.055, 6, Color(0.7, 0.1, 0.08))
		"baterai":
			for i in 2:
				m.cyl(o.translated(Vector3(i * 0.05, 0, 0)), 0.02, 0.02, 0.09, 7, Color(0.15, 0.35, 0.2))
				m.cyl(o.translated(Vector3(i * 0.05, 0.09, 0)), 0.008, 0.008, 0.012, 5, Color(0.8, 0.8, 0.8))
			glow = Color(0.5, 1, 0.6)
		"perban":
			m.box(o.translated(Vector3(0, 0.05, 0)), Vector3(0.2, 0.1, 0.14), Color(0.85, 0.84, 0.8))
			m.box(o.translated(Vector3(0, 0.102, 0)), Vector3(0.1, 0.006, 0.03), Color(0.75, 0.08, 0.08))
			m.box(o.translated(Vector3(0, 0.102, 0)), Vector3(0.03, 0.006, 0.1), Color(0.75, 0.08, 0.08))
			glow = Color(1, 0.7, 0.7)
		_:
			m.box(o.translated(Vector3(0, 0.03, 0)), Vector3(0.26, 0.06, 0.16), Color(0.14, 0.14, 0.16))
			m.box(o.translated(Vector3(0, 0.062, 0.02)), Vector3(0.12, 0.006, 0.07), Color(0.75, 0.7, 0.55))
			glow = Color(1, 0.3, 0.2)
	m.node(n)
	if not Net.dedicated:
		var l := OmniLight3D.new()
		l.light_color = glow
		l.light_energy = 0.35
		l.omni_range = 0.9
		l.position.y = 0.25
		l.distance_fade_enabled = true
		l.distance_fade_begin = 9.0
		n.add_child(l)
	var a := Area3D.new()
	a.collision_layer = 16
	a.collision_mask = 0
	a.set_meta("act", "item:%d" % id)
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(0.42, 0.36, 0.42)
	c.shape = s
	c.position.y = 0.14
	a.add_child(c)
	n.add_child(a)
	return n


func give(peer: int, item: String, n: int) -> void:
	_got.rpc_id(peer, item, n)


@rpc("authority", "call_local", "reliable")
func _got(item: String, n: int) -> void:
	var me: Player = players.get(Net.my_id())
	if me == null or hud == null:
		return
	me.give(item, n)
	match item:
		"pistol": hud.toast("Pistol. Tekan 2.")
		"shotgun": hud.toast("Shotgun. Tekan 3.")
		"perban": hud.toast("Luka dibalut.")
		"baterai": hud.toast("Baterai senter terisi.")
		_: hud.toast("+%d %s" % [n, ITEM_NAME.get(item, item)])


# ------------------------------------------------------------------ interaksi

func prompt(act: String) -> String:
	var k := act.get_slice(":", 1)
	match act.get_slice(":", 0):
		"door":
			if k == "gerbang":
				return "Tahan: keluar" if _bisa_keluar() else "Gerbang"
			if k == "urat":
				return ""
			match int(W.doors.get(k, 0)):
				0: return "Buka"
				1: return "Tutup"
				_:
					if k == "karyawan" and W.kunci_loker:
						return "Tahan: buka kunci"
					return "Ketuk" if k == "kos_3" and _bisa_ketuk() else "Terkunci"
		"item":
			var it: Dictionary = W.items.get(int(k), {})
			if it.is_empty():
				return ""
			return ("Putar " if it.t.begins_with("kaset") else "Ambil ") + ITEM_NAME[it.t]
		"note":
			return "Baca"
		"peniru":
			return "" if W.stage == Story.GILIRAN else "Bicara"
		"lemari":
			return "Sudah ada orang" if _occupied(int(k)) else "Sembunyi"
		"tolong":
			return "Tahan: tolong %s" % P[int(k)].name if P.has(int(k)) and P[int(k)].dead else ""
	match act:
		"gerbang": return "Tahan: keluar" if _bisa_keluar() else "Gerbang"
		"poster": return "Lihat poster"
		"panel":
			if W.power or W.terpasang >= 3:
				return ""
			return "Tahan: pasang sekring" if W.sekring > 0 else "Butuh sekring (%d/3 terpasang)" % W.terpasang
		"senjata":
			return "" if W.senjata.has(Net.my_id()) or W.stage < Story.SENJATA else "Ambil pistol"
		"rak":
			return "" if W.rak.has(Net.my_id()) else ("Ambil semua senjata" if W.lucut else "Ambil shotgun")
		"lift_kos":
			return "Turun" if W.stage == Story.LIFT else ("Lift barang" if W.stage < Story.LIFT else "")
		"lift_jagal":
			return "Naik" if W.stage == Story.PILIHAN else "Tombolnya mati"
		"katup1", "katup2", "katup3":
			return "" if W.katup.has(act) or W.stage != Story.KATUP else "Tahan: putar katup"
		"tuas":
			return "Tahan: nyalakan tungku" if W.stage == Story.PILIHAN and not W.kunci_ratri else ("" if W.kunci_ratri else "Terkunci")
		"lubang": return "Masuk" if W.stage == Story.PENDINGIN else ""
		"lubang_balik": return "Merangkak keluar" if W.stage == Story.PILIHAN else ""
		"ratri":
			if ratri.dead or W.stage == Story.BANGUN:
				return ""
			if ratri.down:
				return "Tahan: bantu Ratri berdiri"
			return "Tahan: berikan kunci tungku" if _can_give_key() else "Bicara"
	return ""


func hold_time(act: String) -> float:
	if act.begins_with("tolong:"):
		return LAMA_TOLONG
	match act:
		"door:gerbang", "gerbang": return 3.0 if _bisa_keluar() else 0.0
		"door:karyawan": return 1.6 if W.kunci_loker and int(W.doors.karyawan) == 2 else 0.0
		"panel": return 1.4 if W.sekring > 0 else 0.0
		"katup1", "katup2", "katup3": return 2.5
		"tuas": return 3.0 if W.stage == Story.PILIHAN else 0.0
		"ratri": return 2.0 if ratri.down or _can_give_key() else 0.0
	return 0.0


func _bisa_keluar() -> bool:
	return W.stage in [Story.PILIHAN, Story.LARI]


func _bisa_ketuk() -> bool:
	return W.stage in [Story.BANGUN, Story.SUNYI, Story.GILIRAN]


func _can_give_key() -> bool:
	return W.stage == Story.PILIHAN and W.area == "jagal" and not W.kunci_ratri and W.akrab > Story.DINGIN and ratri.global_position.distance_to(level.markers.tungku) < 7.0


func send_use(act: String) -> void:
	if act.begins_with("note:"):
		var n: Array = Story.NOTES.get(act.get_slice(":", 1), ["", ""])
		Sfx.play("kertas")
		hud.note(n[0], n[1])
	elif act == "poster":
		Sfx.play("kertas")
		hud.note(Story.POSTER[0], Story.POSTER[1])
	if multiplayer.is_server():
		_use(act)
	else:
		_use.rpc_id(1, act)


@rpc("any_peer", "reliable")
func _use(act: String) -> void:
	if not multiplayer.is_server():
		return
	var id := _sender()
	if not P.has(id) or P[id].dead:
		return
	var pos: Vector3 = players[id].global_position
	var k := act.get_slice(":", 1)
	if act in ["lift_kos", "lift_jagal", "lubang", "lubang_balik", "tuas", "gerbang", "door:gerbang"] and _tertinggal(id):
		return
	match act.get_slice(":", 0):
		"door":
			_use_door(k, id)
			return
		"item":
			_take(int(k), id)
			return
		"note":
			story.note_read(k)
			return
		"peniru":
			story.talk_fake(int(k), id)
			return
		"tolong":
			var t := int(k)
			if not gagal and P.has(t) and P[t].dead and pos.distance_to(players[t].global_position) < 3.5:
				sfx_all("ambil", pos)
				_bangkitkan(t)
			return
		"lemari":
			if level.hides.has(int(k)) and not _occupied(int(k)) and players[id].hiding < 0:
				sfx_all("pintu", level.hides[int(k)].pos, -6.0)
				_hide.rpc(id, int(k))
			return
	match act:
		"gerbang": _use_door("gerbang", id)
		"keluar_lemari":
			if players[id].hiding >= 0:
				sfx_all("pintu", pos, -6.0)
				_unhide.rpc(id)
		"poster": flag("poster")
		"panel":
			if W.sekring > 0 and not W.power:
				W.terpasang += W.sekring
				W.sekring = 0
				sfx_all("reload", level.markers.panel)
				flag("panel")
				if W.terpasang >= 3:
					flag("listrik")
				story.fuse_objective()
		"senjata":
			if W.stage >= Story.SENJATA and not W.senjata.has(id):
				W.senjata.append(id)
				give(id, "pistol", 1)
				give(id, "peluru", 24)
				sfx_all("reload", pos)
				_sync_w()
				flag("senjata")
		"rak":
			if not W.rak.has(id):
				W.rak.append(id)
				give(id, "shotgun", 1)
				give(id, "selongsong", 8)
				W.lucut = false
				sfx_all("reload", pos)
				_sync_w()
				flag("rak")
		"lift_kos":
			if W.stage == Story.LIFT:
				flag("lift_kos")
		"lift_jagal":
			if W.stage == Story.PILIHAN:
				flag("lift_jagal")
		"katup1", "katup2", "katup3":
			if W.stage == Story.KATUP and not W.katup.has(act):
				W.katup.append(act)
				sfx_all("katup", pos)
				noise(pos, 26.0)
				flag(act)
				story.valve_turned()
		"tuas":
			if W.stage == Story.PILIHAN and not W.kunci_ratri:
				flag("tuas")
		"lubang":
			if W.stage == Story.PENDINGIN:
				flag("lubang")
		"lubang_balik":
			if W.stage == Story.PILIHAN and W.area == "sarang":
				flag("lubang_balik")
		"ratri":
			_use_ratri(id)


## Tidak boleh pindah area selama ada yang masih tergeletak.
func _tertinggal(id: int) -> bool:
	for i: int in P:
		if P[i].dead:
			_toast.rpc_id(id, "%s masih tergeletak. Tolong dulu." % P[i].name)
			return true
	return false


func _use_door(k: String, id: int) -> void:
	if not W.doors.has(k):
		return
	if k == "gerbang":
		if _bisa_keluar() and W.area == "kos":
			flag("gerbang")
		return
	var pos: Vector3 = level.doors[k].pos
	match int(W.doors[k]):
		0: set_door(k, 1)
		1: set_door(k, 0)
		2:
			if k == "kos_3" and _bisa_ketuk():
				flag("ketuk")
			elif k == "karyawan" and W.kunci_loker:
				sfx_all("terkunci", pos)
				if flags.has("terungkap"):
					set_door(k, 1)
				else:
					_toast.rpc_id(id, "Kuncinya seret. Coba lagi.")
			else:
				sfx_all("terkunci", pos)
				story.locked(k)


func set_door(id: String, state: int) -> void:
	if W.doors.get(id, -1) == state or not level.doors.has(id):
		return
	W.doors[id] = state
	_sync_w()


func _take(item: int, id: int) -> void:
	if not W.items.has(item):
		return
	var it: Dictionary = W.items[item]
	if it.t == "perban" and P[id].hp >= 100.0:
		_toast.rpc_id(id, "Kamu belum terluka.")
		return
	W.items.erase(item)
	sfx_all("ambil", it.p)
	match it.t:
		"sekring":
			W.sekring += 1
			flag("dapat_sekring")
			story.fuse_objective()
			story.fuse_found()
		"perban":
			P[id].hp = minf(100.0, P[id].hp + ITEM_N.perban)
			_sync_p()
			give(id, "perban", 1)
		"kunci":
			W.kunci_loker = true
			flag("kunci")
		"kaset1", "kaset2", "kaset3":
			sfx_all("kaset", it.p)
			flag(it.t)
		_:
			give(id, it.t, ITEM_N[it.t])
	_sync_w()


func _use_ratri(id: int) -> void:
	if ratri.dead or W.stage == Story.BANGUN:
		return
	if ratri.down:
		ratri.revive(ratri.global_position)
		story.helped_ratri()
	elif _can_give_key():
		story.offer_key()
	elif P[id].hp < 70.0 and now > _heal_t:
		_heal_t = now + clampf(75.0 - 8.0 * W.akrab, 30.0, 100.0)
		P[id].hp = minf(100.0, P[id].hp + clampf(40.0 + 6.0 * W.akrab, 20.0, 80.0))
		_sync_p()
		give(id, "perban", 1)
		story.healed()
	else:
		story.chat(id)


func _occupied(n: int) -> bool:
	return ratri.lemari == n or players.values().any(func(p: Player) -> bool: return p.hiding == n)


## Musuh yang melihat pemain masuk lemari menyeretnya keluar.
func drag_out(id: int) -> void:
	if not players.has(id) or players[id].hiding < 0:
		return
	sfx_all("gedor", players[id].global_position, 4.0)
	_unhide.rpc(id)
	_scared.rpc_id(id)


@rpc("authority", "call_local", "reliable")
func _scared() -> void:
	var me: Player = players.get(Net.my_id())
	if me:
		me.scare(me.global_position)
		Sfx.kejut()


@rpc("authority", "call_local", "reliable")
func _hide(id: int, n: int) -> void:
	if players.has(id):
		players[id].hide_in(n)


@rpc("authority", "call_local", "reliable")
func _unhide(id: int) -> void:
	if players.has(id) and players[id].hiding >= 0:
		players[id].unhide()


# ------------------------------------------------------------------ siaran ke semua client

func sfx_all(n: String, pos: Variant = null, vol_db := 0.0) -> void:
	if lewati:
		return
	_sfx.rpc(n, pos, vol_db)


@rpc("authority", "call_local", "reliable")
func _sfx(n: String, pos: Variant, vol_db: float) -> void:
	Sfx.play(n, pos, vol_db)


func fx_all(method: String, args: Array) -> void:
	_fx.rpc(method, args)


@rpc("authority", "call_local", "reliable")
func _fx(method: String, args: Array) -> void:
	gore.callv(method, args)


func flicker_all(area: String, dur: float) -> void:
	_flicker.rpc(area, dur)


@rpc("authority", "call_local", "reliable")
func _flicker(area: String, dur: float) -> void:
	level.flicker(area, dur)


@rpc("authority", "call_local", "reliable")
func _toast(t: String) -> void:
	if hud:
		hud.toast(t)


@rpc("authority", "call_local", "reliable")
func _sub(who: String, text: String, dur: float, pos: Variant, ucap := "", nada := 1.0) -> void:
	if hud == null:
		return
	hud.subtitle(who, text, dur)
	Sfx.voice(who, ucap if ucap != "" else text, pos, nada, W.stage == Story.IBU)


@rpc("authority", "call_local", "reliable")
func _black(lines: Array, per: float) -> void:
	if hud and not lines.is_empty():
		hud.black_text(lines, per)


@rpc("authority", "call_local", "reliable")
func _fade(to: float, dur: float) -> void:
	if hud:
		hud.fade(to, dur)


@rpc("authority", "call_local", "reliable")
func _freeze(on: bool) -> void:
	var me: Player = players.get(Net.my_id())
	if me:
		me.frozen = on


@rpc("authority", "call_local", "reliable")
func _ending(title: String, lines: Array, buruk: int) -> void:
	if hud:
		hud.ending(title, lines, buruk)


func objective(t: String) -> void:
	W.obj = t
	_sync_w()


func set_stage(s: int, obj := "") -> void:
	W.stage = s
	last_progress = now
	if obj != "":
		W.obj = obj
	_sync_w()


## Kalimat yang diucapkan: tanpa nama pemain, karena rekaman tidak bisa menyebut nama orang.
## Aturannya harus sama dengan lisan() di tools/make_dub.py.
static func lisan(text: String) -> String:
	var re := RegEx.create_from_string("\\{nama\\}[,!?.] *")
	var t := re.sub(text, "", true).strip_edges()
	return t.left(1).to_upper() + t.substr(1)


static func read_time(text: String) -> float:
	return 1.3 + text.length() * 0.052


## Dialog cerita: berurutan, menunggu dialog lain selesai.
func say(who: String, text: String, pos: Variant = null, nama := "", nada := 1.0) -> void:
	text = text.replace("{k}", "kalian" if many() else "kamu").replace("{K}", "Kalian" if many() else "Kamu")
	var b := babak
	while b != babak or talking:
		await tick
	if lewati:
		return
	talking = true
	if pos is String:    # "interkom": terdengar di mana-mana
		pos = null
	elif who == "RATRI" and pos == null and not W.kunci_ratri:
		pos = ratri.global_position + Vector3(0, 1.5, 0)
		ratri.talking = true
	var ucap := lisan(text)
	text = text.replace("{nama}", nama)
	var d := Sfx.durasi_dub(who, ucap) / nada
	d = maxf(d, 1.0 + text.length() * 0.03) if d > 0.0 else read_time(text)
	_sub.rpc(who, text, d, pos, ucap, nada)
	await wait(d + 0.25)
	ratri.talking = false
	talking = false


func bark(who: String, text: String, pos: Variant = null, nama := "") -> bool:
	if talking or (story and story.quiet):
		return false
	# "diam" = belum bertemu atau sedang terpisah: ia tidak bisa mengomentari yang tidak ia lihat
	if who == "RATRI" and (ratri.dead or ratri.mode == "diam" or ratri.lemari >= 0):
		return false
	say(who, text, pos, nama)
	return true


## Pindahkan seluruh rombongan ke area lain; yang mati ikut bangun di sana.
func move_all(area: String, at := "") -> void:
	clear_enemies()
	W.area = area
	_sync_w()
	for id: int in P:
		if P[id].dead:
			P[id].dead = false
			P[id].hp = 60.0
	_jatuh.clear()
	_sync_p()
	ratri.lemari = -1
	for id: int in P:
		if players[id].hiding >= 0:
			_unhide.rpc(id)
		var pos := _spawn_point(P[id].i)
		if at != "":
			pos = pos - level.markers["spawn_" + area] + level.markers[at]
		_respawned_quiet.rpc(id, pos)
	if W.stage > Story.PILIHAN:
		return
	var base: Vector3 = level.markers[at if at != "" else "spawn_" + area]
	if ratri.dead or ratri.down:
		ratri.revive(base + Vector3(0, 0, 0.9))
	ratri.global_position = base + Vector3(0, 0, 0.9)


@rpc("authority", "call_local", "reliable")
func _respawned_quiet(id: int, pos: Vector3) -> void:
	var p: Player = players.get(id)
	if p == null:
		return
	if p.dead:
		p.bangkit()
		if id == Net.my_id() and hud:
			hud.death(false, 0.0)
	p.global_position = pos
	p.velocity = Vector3.ZERO
