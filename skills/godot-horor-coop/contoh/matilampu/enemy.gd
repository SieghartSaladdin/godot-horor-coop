class_name Enemy
extends Node3D
## Musuh. Server menjalankan otaknya, client hanya menampilkan snap.

enum S {KELILING, CURIGA, KEJAR, SERANG, SERET, HILANG, NYAMAR, AMUK}

# ancang = saat pukulan mendarat, ayun = lama satu ayunan; keduanya mengikuti gerak ATTACK di body.gd
const KIND := {
	"apung": {"hp": 110.0, "jalan": 1.3, "kejar": 2.3, "dmg": 16.0, "jangkau": 1.3, "jeda": 1.3, "goyah": 0.35, "bagian": 1.0, "mata": 1.5, "lebar": 0.7, "ancang": 0.4, "ayun": 0.95},
	"kepiting": {"hp": 55.0, "jalan": 1.8, "kejar": 3.7, "dmg": 10.0, "jangkau": 1.1, "jeda": 0.9, "goyah": 0.4, "bagian": 1.0, "mata": 0.5, "lebar": 0.8, "ancang": 0.32, "ayun": 0.7},
	# bagian x4: tanpa ini dua peluru di kepala sudah merobohkan penyelam yang HP-nya 650
	"penyelam": {"hp": 650.0, "jalan": 1.4, "kejar": 2.2, "dmg": 40.0, "jangkau": 1.9, "jeda": 1.8, "goyah": 0.08, "bagian": 4.0, "mata": 1.9, "lebar": 1.0, "ancang": 0.55, "ayun": 1.2},
	"peniru": {"hp": 90.0, "jalan": 1.2, "kejar": 4.4, "dmg": 28.0, "jangkau": 1.4, "jeda": 1.1, "goyah": 0.3, "bagian": 1.0, "mata": 1.5, "lebar": 0.7, "ancang": 0.35, "ayun": 0.65},
}
const KINDS: Array[String] = ["apung", "kepiting", "penyelam", "peniru"]
const PART_HP: Array[float] = [0.0, 40.0, 30.0, 30.0, 40.0, 40.0]

var id := 0
var kind := ""
var look := {}
var hp_mul := 1.0
var body: Body
var blood := Color.BLACK
var mask := 0
var revealed := false
var state := S.KELILING
var target: Node3D
var act_as := ""    # penyamaran peniru: "" menguntit | "ikut" | "diam"
var asli := false    # tidak melawan dan tidak berubah saat dilukai; lihat Story
var kuntit: Variant = null    # Player atau Vector3 yang didatangi diam-diam atas suruhan naskah
var laju_kuntit := 1.9
var nama: String:    # kosong = warga tanpa label, tidak bisa diajak bicara
	get: return look.get("nama", "")
var chasing: bool:
	get: return state in [S.KEJAR, S.SERANG, S.SERET] if _srv else _flag & 2 != 0

var _k: Dictionary
var _srv := false
var _gone := false
var _acc := 0.0
var _walk: Walk
var _taken: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _goal := Vector3.INF
var _seen_at := Vector3.ZERO
var _unseen := 0.0
var _t := 1.0
var _sense_t := randf() * 0.25
var _cd := 0.0
var _stun := 0.0
var _stun_cd := 0.0
var _hit_t := 0.0
var _struck := false
var _door_t := 0.0
var _force_door := false
var _stare := 0.0
var _beku := 0.0       # mematung sesaat setelah terbongkar
var _lari := []        # [dari, ke, sudah, lama] selama menerjang di jumpscare
var _saw_t := 99.0     # sejak terakhir target terlihat jelas dari dekat
var _seret_t := 0.0    # baru diseret keluar: status sembunyinya mungkin belum sempat padam
var _henti := 0.0
var _lama := 4.0
var _lemari := -1
var _sampai := false
var _buntu := 0.0
var _jalan := false
var _tatap := true
var _tatap_t := 0.0
var _suka_wulan := false
var _amuk_dir := Vector3.FORWARD

var _senter: SpotLight3D
var _senter_tangan: Node3D
var _disorot := false      # ada senter pemain yang mengenainya
var _sorot_t := 0.0
var _label: Label3D
var _use: Area3D
var _np := Vector3.INF
var _nyaw := 0.0
var _mask_beda := 0
var _flag := 0
var _last := Vector3.ZERO
var _growl := randf_range(3.0, 9.0)


func setup(id_: int, kind_: String, look_: Dictionary) -> void:
	id = id_
	kind = kind_
	look = look_
	_k = KIND[kind]
	_srv = multiplayer.is_server()
	blood = Gore.GELAP if kind == "peniru" else Gore.MERAH
	if look.get("t", "") == "peniru":
		look = Game.LOOKS[int(look.get("seed", 0)) % Game.LOOKS.size()].duplicate()
	_walk = Walk.new(self)
	position.y = 0.0
	_last = position
	rotation.y = randf() * TAU
	body = Body.new()
	add_child(body)
	body.build(look)
	body.set_hit_owner("e", id)
	if look.get("senter", false) and not Net.dedicated:
		_senter = SpotLight3D.new()
		_senter.light_color = Color(1, 0.93, 0.78)
		_senter.light_energy = 4.0
		_senter.spot_range = 14.0
		_senter.spot_angle = 32.0
		_senter.spot_attenuation = 0.6
		_senter.position = Vector3(-0.2, 1.15, -0.35)
		_senter.rotation.x = -0.12
		add_child(_senter)
		_senter_tangan = Senjata.model_senter()    # sama persis dengan yang asli
		body.hand(true).add_child(_senter_tangan)
	if kind == "peniru":
		state = S.NYAMAR
		if nama != "" and not Net.dedicated:
			_label = name_label(nama)
			add_child(_label)
		_use = use_area("peniru:%d" % id)
		add_child(_use)


func max_hp() -> float:
	return _k.hp * hp_mul


## Jumpscare: berlari lurus ke `ke` dalam `lama` detik, makin dekat makin cepat. Dijalankan di semua komputer.
func terjang(ke: Vector3, lama: float) -> void:
	_lari = [position, ke, 0.0, maxf(lama, 0.01)]


func _process(dt: float) -> void:
	if body == null or _gone:
		return
	if not _lari.is_empty():
		_lari[2] += dt
		var k: float = minf(1.0, _lari[2] / _lari[3])
		position = (_lari[0] as Vector3).lerp(_lari[1], k * k * 0.6 + k * 0.4)
		if _np != Vector3.INF:
			_np = position
		if k >= 1.0:
			_lari = []
	elif _srv:
		_acc += dt
		# server dedicated tidak menggambar, jadi 30 Hz cukup
		if not Net.dedicated or _acc >= 0.033:
			_think(minf(_acc, 0.1))
			_acc = 0.0
	elif _np != Vector3.INF:
		var k := 1.0 - exp(-12.0 * dt)
		position = position.lerp(_np, k)
		rotation.y = lerp_angle(rotation.y, _nyaw, k)
	if not Net.dedicated and not _gone:
		_show(dt)


func _show(dt: float) -> void:
	var v := position.distance_to(_last) / maxf(dt, 0.001)
	_last = position
	body.speed = lerpf(body.speed, minf(v, 7.0), 1.0 - exp(-10.0 * dt)) if _lari.is_empty() else 7.0
	var f := _flags() if _srv else _flag
	body.rotation.x = lerpf(body.rotation.x, 0.24 if f & 4 else 0.0, 1.0 - exp(-14.0 * dt))
	# peniru berdiri sedikit miring, seperti lupa caranya
	body.rotation.z = 0.07 if f & 16 else 0.0
	body.look_target = null
	if f & 10:
		var near := 14.0 if f & 2 else 40.0
		for p: Player in Game.inst.living():
			var d := p.global_position.distance_to(position)
			if d < near:
				near = d
				body.look_target = p.eye()
	body.animate(dt)
	_growl -= dt
	if _growl <= 0.0:
		_growl = randf_range(2.5, 6.0) if f & 2 else randf_range(7.0, 18.0)
		if kind != "peniru" or revealed:
			Sfx.play("geram%d" % randi_range(0, 2), position + Vector3.UP, 2.0 if kind == "penyelam" else 0.0)


# ------------------------------------------------------------------ otak (server)

func _think(dt: float) -> void:
	_t -= dt
	_cd -= dt
	_stun -= dt
	_stun_cd -= dt
	_sense_t -= dt
	_unseen += dt
	_saw_t += dt
	_seret_t -= dt
	_beku -= dt
	if kuntit is Vector3 and position.distance_to(kuntit) < 1.6:    # langkah terakhir ke kursi, yang tidak ada di peta jalan
		_face(kuntit - position, dt, 7.0)
		position = position.move_toward(kuntit, laju_kuntit * dt)
		_pose(position != kuntit)
		return
	if kuntit is Vector3 or is_instance_valid(kuntit):
		_go(_flat(kuntit if kuntit is Vector3 else kuntit.global_position), laju_kuntit, dt, 0.15 if kuntit is Vector3 else 0.95)
		return
	if _sense_t <= 0.0:
		_sense_t = randf_range(0.2, 0.3)
		_sense()
	if _beku > 0.0 or (_stun > 0.0 and state != S.AMUK):
		_pose(false)
		return
	match state:
		S.KELILING: _roam(dt)
		S.CURIGA:
			if _go(_goal, lerpf(_k.jalan, _k.kejar, 0.5), dt) or _walk.lost:
				_look_around(_lama)
		S.KEJAR: _chase(dt)
		S.SERANG: _attack(dt)
		S.SERET: _drag(dt)
		S.HILANG: _search(dt)
		S.NYAMAR: _disguise(dt)
		S.AMUK: _rampage(dt)
	if not _gone:
		_separate(dt)


func _sense() -> void:
	if is_instance_valid(target) and target is Player and target.hiding < 0 and position.distance_to(target.global_position) < 7.0 and _sees(target):
		_saw_t = 0.0
		_unseen = 0.0
		_seen_at = target.global_position
	_disorot = Game.inst.living().any(_kena_senter)
	if state in [S.NYAMAR, S.AMUK, S.SERANG, S.SERET]:
		return
	var best: Node3D = null
	var bd: float = 14.0 * Game.tk().indra
	for p in Game.inst.living():
		var d := position.distance_to(p.global_position)
		if d < bd and _ok(p) and (d < (3.0 if kind != "penyelam" else (1.5 if p.crouching else 2.4)) or _sees(p)):
			best = p
			bd = d
	var r := Game.inst.wulan
	if _ok(r) and position.distance_to(r.global_position) * (3.5 if r.meringkuk else (0.5 if _suka_wulan else 1.8)) < bd and _sees(r):
		best = r
	if best and state != S.KEJAR:
		_suka_wulan = randf() < 0.25
		target = best
		state = S.KEJAR
	elif best and (not _ok(target) or _unseen > 1.0 or position.distance_to(best.global_position) < 0.6 * position.distance_to(target.global_position)):
		target = best
	if _ok(target) and (best == target or _sees(target)):
		_unseen = 0.0
		_seen_at = target.global_position


func _kena_senter(p: Player) -> bool:
	if not p.light_on:
		return false
	var v: Vector3 = position + Vector3.UP * float(_k.mata) * 0.8 - p.eye()
	return v.length() < 13.0 and v.normalized().dot(p.aim()) > 0.9 and Game.inst.level.clear_line(p.eye(), position + Vector3.UP * _k.mata * 0.8)


## Penyelam buta: helmnya berisi air. Ia hanya tahu apa yang terdengar atau tersentuh.
func _sees(n: Node3D) -> bool:
	if kind == "penyelam":
		return false
	return position.distance_to(n.global_position) < 14.0 * Game.tk().indra and Game.inst.level.clear_line(position + Vector3.UP * _k.mata, n.global_position + Vector3.UP)


## Masih bisa dijadikan sasaran?
func _ok(n: Variant) -> bool:
	if not is_instance_valid(n):
		return false
	if n is Player:
		return _hidup(n) and (n.hiding < 0 or (n == target and _seret_t > 0.0))
	return not (n.down or n.dead or n.invul or n.lemari >= 0)


static func _hidup(p: Player) -> bool:
	return not Game.inst.P.get(p.pid, {"dead": true}).dead


func _nearest(boleh_sembunyi := false) -> Player:
	var best: Player = null
	var bd := INF
	for p in Game.inst.living():
		var d := position.distance_to(p.global_position)
		if d < bd and (boleh_sembunyi or _ok(p)):
			bd = d
			best = p
	return best


## Target lenyap: kalau ia terlihat masuk lemari, seret keluar; kalau tidak, cari di sekitar titik terakhir.
func _lose() -> void:
	if not is_instance_valid(target) or not target is Player or not _hidup(target):
		_look_around(randf_range(2.5, 4.0))
	elif target.hiding >= 0 and _saw_t < 1.0:
		state = S.SERET
		_sampai = false
	else:
		state = S.CURIGA
		_goal = _seen_at
		_lama = randf_range(5.0, 9.0)


func _look_around(lama: float) -> void:
	state = S.HILANG
	_t = lama
	_goal = Vector3.INF
	_lemari = -1
	_henti = 0.8


func _drag(dt: float) -> void:
	if not is_instance_valid(target):
		_lose()
		return
	var p := target as Player
	if p == null or p.hiding < 0 or not _hidup(p):
		state = S.KEJAR
		return
	var h: Dictionary = Game.inst.level.hides[p.hiding]
	if not _sampai:
		# sisakan tempat di depan pintu lemari: di situ mangsanya akan jatuh
		if _go(h.pos, _k.kejar, dt, 0.8) or _walk.lost:
			_sampai = true
			_henti = 0.8
			Game.inst.sfx_all("geram0", position + Vector3.UP, 5.0)
		return
	_pose(false)
	_face(_flat(h.inside - position), dt, 10.0)
	_henti -= dt
	if _henti <= 0.0:
		_seret_t = 2.0
		_unseen = 0.0
		Game.inst.drag_out(p.pid)
		_swing()


func _search(dt: float) -> void:
	if _henti > 0.0:
		_henti -= dt
		_pose(false)
		if _lemari >= 0:
			_face(_flat(Game.inst.level.hides[_lemari].inside - position), dt, 6.0)
		else:
			rotation.y += sin(_henti * 3.0) * 1.6 * dt
		return
	if _t <= 0.0:
		_give_up()
		return
	if _goal == Vector3.INF:
		var dulu := _lemari
		_lemari = _closet() if randf() < 0.6 else -1
		if _lemari == dulu:
			_lemari = -1
		var c := position + Vector3(randf_range(1.0, 3.0), 0, 0).rotated(Vector3.UP, randf() * TAU)
		if _lemari >= 0:
			_goal = _flat(Game.inst.level.hides[_lemari].pos)
		elif Walk.open(position, c):
			_goal = c
		else:
			_henti = 0.2
		return
	var tiba := _go(_goal, _k.jalan * 1.2, dt)
	if tiba or _walk.lost or _walk.door != "":
		_goal = Vector3.INF
		_henti = randf_range(0.5, 1.2)
		if _lemari >= 0 and tiba:
			# berdiri tepat di depannya, menggeram, tapi tidak membuka
			_henti = 2.0
			Game.inst.sfx_all("geram1", position + Vector3.UP, -7.0)


## Lemari terdekat dalam 6 m, atau -1.
func _closet() -> int:
	var best := -1
	var bd := 6.0
	for n: int in Game.inst.level.hides:
		var d := _flat(Game.inst.level.hides[n].pos - position).length()
		if d < bd:
			bd = d
			best = n
	return best


func _give_up() -> void:
	state = S.KELILING
	target = null
	_t = 0.0
	_force_door = true
	var lv := Game.inst.level
	_goal = lv.random_cell(lv.area_of(position))
	for _i in 4:
		var c := lv.random_cell(lv.area_of(position))
		if c.distance_to(position) > _goal.distance_to(position):
			_goal = c


func _roam(dt: float) -> void:
	if _goal == Vector3.INF:
		_pose(false)
		if _t <= 0.0:
			_goal = Game.inst.level.random_cell(Game.inst.level.area_of(position))
			# kalau semua yang keliaran mendobrak, semua pintu terbuka dalam semenit
			_force_door = randf() < 0.25
		return
	if _go(_goal, _k.jalan, dt) or _walk.lost or (_walk.door != "" and not _force_door):
		_goal = Vector3.INF
		_t = randf_range(1.0, 6.0)


func _chase(dt: float) -> void:
	if not _ok(target):
		_lose()
		return
	var d := _flat(target.global_position - position)
	if d.length() < _k.jangkau * 0.95 and _clear_to(target):
		_face(d, dt, 12.0)
		_pose(false)
		if _cd <= 0.0 and not Game.inst.safe:
			_swing()
		return
	# sesaat setelah lepas dari pandangan ia masih "mencium" arah mangsanya
	var g := target.global_position if _unseen < 2.5 else _seen_at
	if (_go(g, _k.kejar, dt) and _unseen > 2.5) or _walk.lost:
		_look_around(randf_range(5.0, 9.0))
	_buntu = 0.0 if _walk.moved else _buntu + dt


func _swing() -> void:
	state = S.SERANG
	_hit_t = 0.0
	_struck = false
	_cd = _k.jeda
	if kind == "penyelam":
		Game.inst.sfx_all("geram2", position + Vector3.UP, 3.0)


func _attack(dt: float) -> void:
	if not is_instance_valid(target) or target is Player and not _ok(target):
		_lose()
		return
	_hit_t += dt
	body.anim = Body.A.ATTACK
	if _ok(target):
		_face(_flat(target.global_position - position), dt, 9.0)
	if not _struck and _hit_t >= _k.ancang:
		_struck = true
		var kena := _ok(target) and _strike(target)
		var bunyi: Array = ["swing", "tebas"] if kind == "penyelam" else ["cakar", "pukul"]
		Game.inst.sfx_all(bunyi[int(kena)], position + Vector3.UP)
	if _hit_t >= _k.ayun:
		state = S.KEJAR


## Kena hanya kalau target belum mundur dari jangkauan dan tidak terhalang.
func _strike(who: Node3D) -> bool:
	var d := _flat(who.global_position - position)
	if Game.inst.safe or d.length() > _k.jangkau + 0.25 or not _clear_to(who):
		return false
	var dmg: float = _k.dmg * (0.5 if mask & 12 == 12 else 1.0)
	var part: int = [0, 0, 0, 0, 1, 2, 3, 2, 3, 4, 5].pick_random()
	if _crawling() or kind == "kepiting":
		part = [0, 4, 5, 4, 5].pick_random()
	if who is Player:
		Game.inst.damage_player(who.pid, dmg, part, d.normalized(), kind)
	else:
		Game.inst.damage_wulan(dmg, part, d.normalized(), 0)
	return true


func _disguise(dt: float) -> void:
	_pose(false)
	var p := _nearest()
	if p == null:
		return
	var d := position.distance_to(p.global_position)
	if act_as == "diam":
		if not _sampai:
			_sampai = true
			_face(_flat(p.global_position - position), 1.0, 99.0)
	elif act_as == "ikut":
		_accompany(p, d, dt)
	else:
		_stalk(p, d, dt)


## Menguntit: berdiri menghadap pemain, mendekat sebentar-sebentar, berhenti kalau ditatap lama.
func _stalk(p: Player, d: float, dt: float) -> void:
	if d < 2.6:
		target = p
		_reveal(true)
		return
	_face(_flat(p.global_position - position), dt, 3.0)
	var v := position + Vector3.UP * 1.4 - p.eye()
	var stared: bool = v.normalized().dot(p.aim()) > 0.96 and _sees(p)
	# Disorot dari dekat, penyamarannya luntur seperti cat basah.
	_sorot_t = _sorot_t + dt if stared and p.light_on and d < 8.0 else maxf(0.0, _sorot_t - dt)
	if _sorot_t > 1.2:
		target = p
		_reveal(true)
		return
	_stare = clampf(_stare + (dt if stared else -dt * 0.7), 0.0, 2.0)
	if _t <= 0.0:
		_jalan = not _jalan
		_t = randf_range(2.0, 4.5)
	if d < 30.0 and _stare < 1.0 and _jalan:
		_go(p.global_position, _k.jalan, dt)


## Berjalan bersama pemain seperti pendamping sungguhan; satu-satunya yang janggal tatapannya.
func _accompany(p: Player, d: float, dt: float) -> void:
	_tatap_t -= dt
	if _tatap_t <= 0.0:
		_tatap = not _tatap
		_tatap_t = randf_range(3.0, 6.0) if not _tatap else (randf_range(5.0, 8.0) if randf() < 0.3 else randf_range(0.8, 1.6))
	if d > 3.2:
		_jalan = true
	elif d < 2.6:
		_jalan = false
	var at := _flat(p.global_position)
	if _jalan:
		var c := at - _flat(p.aim()).normalized().rotated(Vector3.UP, 0.7 if id % 2 else -0.7) * 2.5
		var terbuka := Game.inst.level.room_at(c) != "" and Walk.open(at, c)
		_go(c if terbuka else at, 5.2 if d > 6.0 else clampf(1.7 + (d - 2.2) * 0.9, 1.7, 3.4), dt, 0.3 if terbuka else 2.3)
	elif absf(angle_difference(rotation.y, atan2(position.x - at.x, position.z - at.z))) > 0.7:
		_face(at - position, dt, 5.0)


func padamkan() -> void:
	if _senter:
		_senter.queue_free()
		_senter = null
		_senter_tangan.queue_free()


func reveal_now() -> void:
	if state != S.NYAMAR:
		return
	target = _nearest() if _nearest() else _nearest(true)
	_reveal(true)


func _reveal(loud: bool) -> void:
	if revealed:
		return
	revealed = true
	body.reveal()
	padamkan()
	if _label:
		_label.queue_free()
		_label = null
	if _use:
		_use.queue_free()
		_use = null
	if loud:
		Sfx.play("jerit", position + Vector3.UP * 1.5, 4.0)
	if _srv:
		_beku = 0.5
		_unseen = 0.0
		state = S.KEJAR
		if target:
			_seen_at = target.global_position


func _rampage(dt: float) -> void:
	if _t <= 0.0:
		_die(1, _amuk_dir)
		return
	var h := position + Vector3.UP * 0.5
	if randf() < dt * 2.0 or not Game.inst.level.clear_line(h, h + _amuk_dir * 0.7, 3):
		_amuk_dir = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	else:
		position += _amuk_dir * _spd(_k.kejar * 1.3) * dt
	_face(_amuk_dir, dt, 10.0)
	body.anim = Body.A.CRAWL if _crawling() else Body.A.ATTACK
	if _cd <= 0.0:
		_cd = 0.5
		var dekat: Array[Node3D] = []
		dekat.assign(Game.inst.living())
		dekat.append(Game.inst.wulan)
		var kena := false
		for n in dekat:
			kena = _ok(n) and _strike(n) or kena
		Game.inst.sfx_all("pukul" if kena else "cakar", position + Vector3.UP)


# ------------------------------------------------------------------ gerak

func _go(g: Vector3, spd: float, dt: float, near := 0.25) -> bool:
	var teman := kuntit != null or (state == S.NYAMAR and act_as == "ikut")
	var done := _walk.step(g, _spd(spd), dt, near)
	_pose(_walk.moved)
	if _walk.moved and (state != S.NYAMAR or teman):
		_face(_walk.dir, dt, 7.0)
	if _walk.door == "" or state == S.HILANG or (state == S.KELILING and not _force_door):
		_door_t = 0.0
		return done
	_face(_walk.dir, dt, 9.0)
	var lalu := _door_t
	_door_t += dt
	if not teman and (lalu == 0.0 or int(lalu / 0.5) != int(_door_t / 0.5)):
		Game.inst.sfx_all("ketuk" if state == S.NYAMAR else "gedor", Game.inst.level.doors[_walk.door].pos + Vector3.UP)
	if state != S.NYAMAR:
		body.anim = Body.A.ATTACK
	if _door_t >= (0.35 if teman else 1.5):
		_door_t = 0.0
		Game.inst.set_door(_walk.door, 1)
	return false


func _crawling() -> bool:
	return mask & 48 == 48


func _spd(v: float) -> float:
	if _disorot:
		v *= {"apung": 0.45, "kepiting": 0.8}.get(kind, 1.0)
	return v * (0.3 if _crawling() else (0.55 if mask & 48 else 1.0))


func _pose(moving: bool) -> void:
	body.anim = Body.A.CRAWL if _crawling() else (Body.A.WALK if moving else Body.A.IDLE)


func _face(d: Vector3, dt: float, rate: float) -> void:
	if d.length_squared() > 0.0001:
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-rate * dt))


func _separate(dt: float) -> void:
	var push := Vector3.ZERO
	for e: Enemy in Game.inst.enemies.values():
		if e == self:
			continue
		var d := _flat(position - e.position)
		var r: float = (_k.lebar + e._k.lebar) * 0.5
		if d.length() < r:
			var n := d.normalized() if d.length() > 0.01 else Vector3.RIGHT.rotated(Vector3.UP, id)
			push += n * (r - d.length())
	if push.length() < 0.001:
		return
	push = push.limit_length(0.5)
	var h := position + Vector3.UP * 0.5
	if Game.inst.level.clear_line(h, h + push + push.normalized() * 0.3, 3):
		position += push * minf(1.0, 8.0 * dt)


func _clear_to(n: Node3D) -> bool:
	var lv := Game.inst.level
	# Meja menahan pukulan supaya bisa dipakai mengecoh; kalau target berdiam di ceruk, pukulannya melewati meja.
	return lv.clear_line(position + Vector3.UP * 0.6, n.global_position + Vector3.UP * 0.6, 3) or ((_buntu > 2.5 or _seret_t > 0.0) and lv.clear_line(position + Vector3.UP, n.global_position + Vector3.UP))


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


# ------------------------------------------------------------------ dipanggil Game (server)

func hear(pos: Vector3) -> void:
	if kind == "penyelam" and state == S.KEJAR:
		_seen_at = _flat(pos)
		_unseen = minf(_unseen, 1.5)
		return
	if state in [S.KELILING, S.CURIGA, S.HILANG]:
		if state != S.CURIGA:
			_stun = maxf(_stun, 0.3)
		state = S.CURIGA
		_goal = _flat(pos)
		_lama = randf_range(2.5, 4.0)


func hit(part: int, dmg: float, dir: Vector3, _pos: Vector3, weapon: int, peer: int) -> void:
	if _gone:
		return
	if asli:
		_taken[0] += dmg
		if _taken[0] >= 60.0:
			_die(part, dir)
		return
	var by: Player = Game.inst.players.get(peer)
	if state != S.AMUK and is_instance_valid(by) and _ok(by):
		target = by
		_unseen = 0.0
		_seen_at = by.global_position
		if state not in [S.SERANG, S.SERET]:
			state = S.KEJAR
	if kind == "peniru":
		_reveal(true)
	if _stun_cd <= 0.0:
		_stun = maxf(_stun, _k.goyah)
		_stun_cd = 0.9
		if state == S.SERANG and kind != "penyelam":
			state = S.KEJAR
	_taken[0] += dmg
	if part > 0 and not mask & (1 << part):
		_taken[part] += dmg
		if _taken[part] >= PART_HP[part] * _k.bagian * hp_mul:
			lose_part.rpc(part, dir)
			Game.inst.wulan.saw_sever(position)
			if part == 1:
				if randf() < 0.7 or _taken[0] >= max_hp():
					_die(1, dir)
				else:
					state = S.AMUK
					_t = 3.0
					_cd = 0.0
					_amuk_dir = _flat(dir).normalized() if _flat(dir).length() > 0.1 else Vector3.FORWARD
				return
	if _taken[0] < max_hp():
		return
	if part == 0 and weapon == 2 and is_instance_valid(by) and by.global_position.distance_to(position) < 4.5:
		var at := body.part_pos(0)
		for p: int in [2, 3, 4, 5]:
			if randf() < 0.5:
				lose_part.rpc(p, dir)
		for _i in 2:
			Game.inst.fx_all("chunks", [at, dir, 14, blood])
		Game.inst.sfx_all("hancur", at)
	_die(part, dir)


func _die(part: int, dir: Vector3) -> void:
	_gone = true
	Game.inst.enemy_died(self, part, dir)


@rpc("authority", "call_local", "reliable")
func lose_part(part: int, dir: Vector3) -> void:
	if body == null or mask & (1 << part):
		return
	mask |= 1 << part
	var at := body.part_pos(part)
	# sever sekaligus memasang semburan di puntungnya
	Game.inst.gore.sever(body, part, dir, blood)
	body.set_mask(mask)
	Sfx.play("putus", at)


# ------------------------------------------------------------------ jaringan

## 1 terbongkar, 2 mengejar, 4 terhuyung, 8 menatap pemain, 16 berdiri miring
func _flags() -> int:
	var nyamar := state == S.NYAMAR
	return int(revealed) | (2 if chasing else 0) | (4 if _stun > 0.0 else 0) | (8 if nyamar and (_tatap or act_as != "ikut") else 0) | (16 if nyamar and act_as == "" else 0)


func snap() -> PackedFloat32Array:
	return PackedFloat32Array([id, KINDS.find(kind), position.x, position.y, position.z, rotation.y, body.anim, mask, _flags()])


func apply_snap(s: PackedFloat32Array) -> void:
	var baru := _np == Vector3.INF
	_np = Vector3(s[2], s[3], s[4])
	_nyaw = s[5]
	if baru or position.distance_to(_np) > 5.0:
		position = _np
		rotation.y = _nyaw
		_last = _np
	body.anim = int(s[6]) as Body.A
	# mask biasanya datang lewat lose_part lengkap dengan efeknya; snap cadangan untuk yang baru masuk
	_mask_beda = _mask_beda + 1 if int(s[7]) != mask else 0
	if _mask_beda > 0 and (baru or _mask_beda > 12):
		mask = int(s[7])
		body.set_mask(mask, false)
		_mask_beda = 0
	var f := int(s[8])
	if f & 2 and not _flag & 2:
		_growl = minf(_growl, 0.3)
	_flag = f
	if f & 1:
		_reveal(not baru)


## Gayanya harus sama persis dengan label nama di player.gd; itu inti penyamarannya.
static func name_label(nama: String) -> Label3D:
	var l := Label3D.new()
	l.text = nama
	l.position.y = 2.0
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.pixel_size = 0.002
	l.font_size = 40
	l.outline_size = 10
	l.modulate = Color(0.85, 0.85, 0.8, 0.8)
	l.visibility_range_end = 10.0
	return l


static func use_area(act: String) -> Area3D:
	var a := Area3D.new()
	a.collision_layer = 16
	a.collision_mask = 0
	a.set_meta("act", act)
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(0.75, 1.75, 0.75)
	c.shape = s
	c.position.y = 0.88
	a.add_child(c)
	return a


## Penuntun jalan bersama (musuh dan Wulan): ikut level.path, lurus kalau garisnya bersih.
class Walk extends RefCounted:
	const LUTUT := Vector3(0, 0.45, 0)

	var me: Node3D
	var door := ""     # pintu tertutup yang sedang menghalangi langkah
	var lost := false  # tidak ada jalur ke tujuan
	var moved := false
	var dir := Vector3.FORWARD
	var _pts := PackedVector3Array()
	var _i := 0
	var _gate := ""
	var _to := Vector3.INF
	var _t := 0.0

	func _init(owner: Node3D) -> void:
		me = owner

	func stop() -> void:
		_to = Vector3.INF
		_pts.clear()
		_gate = ""
		door = ""
		lost = false

	## Maju ke `g`. true = sudah sampai, atau sudah sedekat yang bisa dicapai.
	func step(g: Vector3, spd: float, dt: float, near := 0.25) -> bool:
		moved = false
		door = ""
		g = _luar_boss(Vector3(g.x, me.position.y, g.z))
		if me.position.distance_to(g) <= near:
			return true
		_t -= dt
		if _t <= 0.0 or _to.distance_to(g) > 0.8 or (_gate != "" and Game.inst.level.doors[_gate].state != 0):
			_plan(g)
		if lost:
			return false
		var d := _pts[_i] - me.position
		d.y = 0.0
		var l := d.length()
		if l < 0.08:
			if _i < _pts.size() - 1:
				_i += 1
				return false
			door = _gate
			if door != "":
				dir = (Game.inst.level.doors[door].pos - me.position) * Vector3(1, 0, 1)
			return door == ""
		dir = d / l
		moved = true
		me.position += dir * minf(spd * dt, l)
		var luar := _luar_boss(me.position)
		if luar != me.position:
			var singgung := (luar - Game.inst.boss.position).cross(Vector3.UP).normalized()
			me.position = luar + singgung * (1.0 if singgung.dot(dir) >= 0.0 else -1.0) * spd * dt
		return false

	func _plan(g: Vector3) -> void:
		var lv := Game.inst.level
		_to = g
		_t = randf_range(0.4, 0.6)
		_i = 0
		_gate = ""
		lost = false
		_pts = PackedVector3Array([g])
		if open(me.position, g):
			return
		var cells := lv.path(me.position, g)
		if cells.is_empty():
			lost = true
			return
		var from := me.position
		_pts.clear()
		for c in cells:
			var k := lv.door_between(from, c)
			if k != "" and lv.doors[k].state == 0:
				# berhenti selangkah di depan daun pintu
				_gate = k
				_pts.append(from.lerp(c, 0.5) - (c - from).normalized() * 0.65)
				break
			if _luar_boss(c) == c:
				_pts.append(c)
			from = c
		if _gate == "":
			# sedekat mungkin ke tujuan tanpa menembus perabot
			for f: float in [1.0, 0.8, 0.6, 0.4, 0.2]:
				var q := from.lerp(g, f)
				if lv.clear_line(from + LUTUT, q + (g - from).normalized() * (0.0 if f == 1.0 else 0.3) + LUTUT, 3):
					_pts.append(q)
					break
		if _pts.is_empty():
			_pts.append(g)
		# jangan balik ke pusat sel sendiri kalau sudah melewatinya, nanti bolak-balik tiap kali rute dihitung ulang
		if _pts.size() > 1 and me.position.distance_to(_pts[1]) < _pts[0].distance_to(_pts[1]):
			var dekat_boss := is_instance_valid(Game.inst.boss) and me.position.distance_to(Game.inst.boss.position) < Boss.R + 2.0
			if lv.clear_line(me.position + LUTUT, _pts[1] + LUTUT, 1 if dekat_boss else 3):
				_i = 1
		while _i < _pts.size() - 1 and open(me.position, _pts[_i + 1]):
			_i += 1

	func _luar_boss(p: Vector3) -> Vector3:
		var b := Game.inst.boss
		if not is_instance_valid(b) or b.dead:
			return p
		var d := Vector3(p.x - b.position.x, 0.0, p.z - b.position.z)
		if d.length() >= Boss.R:
			return p
		return Vector3(b.position.x, p.y, b.position.z) + (d.normalized() if d.length() > 0.01 else Vector3.RIGHT) * Boss.R

	## Tiga garis setinggi lutut supaya bahu tidak menembus sudut dinding.
	static func open(a: Vector3, b: Vector3) -> bool:
		var d := b - a
		d.y = 0.0
		var s := d.normalized().cross(Vector3.UP) * 0.28
		for o: Vector3 in [Vector3.ZERO, s, -s]:
			if not Game.inst.level.clear_line(a + LUTUT + o, b + LUTUT + o, 3):
				return false
		return true
