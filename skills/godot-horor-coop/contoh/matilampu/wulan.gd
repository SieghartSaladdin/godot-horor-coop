class_name Wulan
extends Node3D
## Pendamping. Server menjalankan otaknya, client hanya menampilkan snap. Dialog cerita ada di story.gd.

signal arrived
signal killed(by: int)

const DEKAT := 2.2
const BANGUN_SENDIRI := 40.0
const JEDA := {"takut": 16.0, "belakang": 14.0, "tembak": 40.0, "putus": 35.0, "luka": 45.0, "gelap": 70.0, "aman": 40.0, "peluru": 80.0, "kena": 3.0, "bidik": 50.0, "silau": 45.0, "jatuh": 5.0, "bangun": 5.0}
const UCAP := {
	"takut": [
		"Itu naik lagi. Sorot, sorot!",
		"Aku di belakang kamu, ya. Kamu yang pegang cahaya.",
		"Dia lihat ke senternya, bukan ke kamu. Belum.",
		"Jangan dimatiin sekarang. Plis.",
		"Aku kenal bajunya. Aku kenal, tapi tembak aja.",
		"Nggak, nggak, nggak. Kamu duluan.",
		"Pelan kalau kena cahaya. Lihat, kan? Pelan.",
	],
	"belakang": [
		"Di belakangmu!",
		"{nama}, di belakangmu!",
		"Belakang! Belakang!",
		"Balik badan! Sorot!",
		"{nama}, nengok! Buruan!",
		"Awas, belakangmu!",
	],
	"tembak": [
		"Aduh, kupingku.",
		"Astaga. Kasih aba-aba dulu, kek.",
		"Satu lembah dengar itu.",
		"Kupingku nguing. Barusan kamu ngomong apa?",
		"Gemanya balik. Kedengaran, nggak? Dari bawah.",
		"Kaget aku! Bilang dulu kenapa, sih.",
	],
	"putus": [
		"Itu copot. Itu barusan copot.",
		"Airnya ikut keluar. Banyak banget.",
		"Jangan diinjak. Jangan. Ih, keinjak.",
		"Kenapa dia masih jalan? Kan sudah kurang satu!",
		"Mual. Sebentar. Oke, lanjut.",
		"Aku nggak lihat. Aku nggak lihat apa-apa.",
	],
	"luka": [
		"{nama}, bajumu basah semua. Sini dulu, biar aku balut.",
		"Kamu jalannya sudah miring. Berhenti sebentar, yuk.",
		"Sini, aku lihat lukamu. Jangan sok kuat.",
		"Kalau kamu pingsan, aku nggak kuat gotongnya. Jadi jangan.",
		"Itu perih, kan? Kelihatan perih. Sini.",
		"{nama}, jangan bilang 'nggak apa-apa'. Itu jelas apa-apa.",
	],
	"gelap": [
		"Senternya nyalain, dong. Aku nggak bawa.",
		"Kamu masih di situ, kan? Ngomong apa, kek.",
		"Kalau ada yang pegang tanganmu, itu aku. Kalau dingin, tetap aku.",
		"Aku ngomong terus biar nggak dengar yang lain. Maaf, ya.",
		"Gelap begini aku sudah biasa. Kamu yang kelihatannya belum.",
		"Hitung sampai sepuluh. Matamu nanti kebiasa. Sedikit.",
	],
	"aman": [
		"Udah? Beneran udah?",
		"Oke. Napas dulu.",
		"Tanganku masih gemetar. Lihat, nih. Lucu, ya. Nggak lucu.",
		"Sepi lagi. Aku lebih suka berisik, sebenarnya.",
		"Jangan bilang 'aman'. Tiap ada yang bilang begitu, naik lagi.",
		"Lantainya basah semua. Hati-hati, licin.",
	],
	"peluru": [
		"Nih. Tadi aku nemu di lantai. Kayaknya lebih cocok di kamu.",
		"Pelurumu tinggal dikit, kan? Ambil.",
		"Dari tadi aku kantongin. Agak basah, tapi masih bisa.",
		"Nih, tapi jangan dibuang-buang. Nggak ada kembalian.",
		"Ambil. Di aku cuma bunyi krincing-krincing.",
		"Buat kamu. Bayarnya nanti, traktir es teh.",
	],
	"kena": [
		"Aduh! Ini aku!",
		"Heh! Aku di pihak kamu!",
		"Sakit! Kamu nembak siapa, sih?!",
		"{nama}! Kena aku! Kena aku!",
		"Lihat dulu baru tembak! Itu urutannya!",
		"Jas hujanku! Eh, aduh, bukan cuma jas!",
	],
	"bidik": [
		"Moncongnya jangan ke aku, dong.",
		"Itu jarimu di pelatuk, ya? Oke. Aku minggir.",
		"Geser dikit, ya. Aku nggak mau jadi salah sasaran.",
		"Arahin ke lantai dulu bisa, nggak?",
		"Kamu bidik aku atau tembok di belakangku?",
	],
	"silau": [
		"Silau. Jangan ke muka.",
		"Iya, ini aku. Sudah, turunin senternya.",
		"Ke lantai aja, ke lantai. Mataku.",
		"Lucu, ya. Dulu aku yang nyorot-nyorot orang.",
	],
	"jatuh": [
		"Aku nggak bisa berdiri. Tolong!",
		"Kakiku... tolongin aku!",
		"Jangan tinggalin aku di sini!",
		"{nama}! Aku jatuh!",
		"Aduh. Oke. Lantainya dingin. Tolong.",
	],
	"bangun": [
		"Udah. Aku berdiri sendiri. Makasih atas perhatiannya.",
		"Oke. Bisa. Pinggangku nggak setuju, tapi bisa.",
		"Nggak usah ditolong, aku cuma rebahan, kok.",
		"Masih bisa jalan. Miring sedikit, tapi jalan.",
		"Aku hitung sampai sepuluh, terus berdiri. Tadi aku hitungnya empat kali.",
	],
}

var mode := "diam":   # "diam" | "ikut" | "tunggu"
	set(v):
		mode = v
		_goal = null
		_keluar()
var hp := 100.0
var down := false
var dead := false
var talking := false
var invul := false
var lemari := -1:    # indeks Level.hides tempat ia bersembunyi
	set(v):
		if v == lemari:
			return
		lemari = v
		if body and not dead:
			_shown(v < 0)
var meringkuk := false    # tidak kebagian lemari: jongkok diam di tempat
var body: Body
var threat: Enemy
var kuntit: Player = null    # didatangi diam-diam atas suruhan naskah; lihat Story._mendekat
var laju_kuntit := 1.9

var _srv := false
var _acc := 0.0
var _walk: Enemy.Walk
var _goal: Variant = null
var _hadap: Variant = null
var _spot: Variant = null
var _look: Variant = null
var _who: Player            # pemain hidup terdekat
var _turn := false
var _run := false
var _sense_t := 0.0
var _lost_t := 0.0
var _door_t := 0.0
var _dodge_cd := 0.0
var _hold := 0.0
var _aim_t := 0.0
var _flinch := 0.0
var _dark_t := 0.0
var _calm_t := 0.0
var _fought := false
var _down_t := 0.0
var _since_hit := 99.0
var _lirik_t := 0.0
var _kenal := {}
var _cd := {}
var _gap := 0.0
var _last_line := {}
var _give_to: Player
var _give_t := -1.0
var _give_lim := 0.0

var _incar := -1
var _incar_t := 0.0

var _use: Area3D
var _senter_tangan: Node3D
var _senter: SpotLight3D    # hanya ada setelah pemain memberikan senternya
var _silau_t := 0.0
var _label: Label3D
var _np := Vector3.INF
var _nyaw := 0.0
var _last := Vector3.ZERO
var _time := 0.0


func _ready() -> void:
	_srv = multiplayer.is_server()
	_walk = Enemy.Walk.new(self)
	_use = Enemy.use_area("wulan")
	add_child(_use)
	_make_body()


func _make_body() -> void:
	if body:
		body.queue_free()
	body = Body.new()
	add_child(body)
	body.build(Game.WULAN_LOOK)
	body.set_hit_owner("r", "wulan")
	if Net.dedicated:
		return
	if _label == null:
		# peniru yang menyamar jadi Wulan berlabel; tanpa label di sini penyamarannya langsung ketahuan
		_label = Enemy.name_label("Wulan")
		add_child(_label)


func pegang_senter(on: bool) -> void:
	if Net.dedicated or on == (_senter != null):
		return
	if not on:
		_senter.queue_free()
		_senter = null
		_senter_tangan.queue_free()
		return
	_senter_tangan = Senjata.model_senter()
	body.hand(true).add_child(_senter_tangan)
	_senter = SpotLight3D.new()
	_senter.light_color = Color(1, 0.93, 0.78)
	_senter.light_energy = 3.0
	_senter.spot_range = 12.0
	_senter.spot_angle = 30.0
	_senter.position = Vector3(-0.2, 1.1, -0.3)
	_senter.rotation.x = -0.25
	_senter.visible = not dead
	add_child(_senter)


func _process(dt: float) -> void:
	if _srv:
		_acc += dt
		if not Net.dedicated or _acc >= 0.033:
			_think(minf(_acc, 0.1))
			_acc = 0.0
	elif _np != Vector3.INF:
		var k := 1.0 - exp(-12.0 * dt)
		position = position.lerp(_np, k)
		rotation.y = lerp_angle(rotation.y, _nyaw, k)
	if not Net.dedicated and not dead:
		_show(dt)


func _show(dt: float) -> void:
	_time += dt
	var v := position.distance_to(_last) / maxf(dt, 0.001)
	_last = position
	body.speed = lerpf(body.speed, minf(v, 6.0), 1.0 - exp(-10.0 * dt))
	body.look_target = _look
	body.animate(dt)


# ------------------------------------------------------------------ perintah dari Game (server)

func go_to(pos: Vector3, look: Variant = null) -> void:
	mode = "tunggu"
	kuntit = null
	_goal = pos
	_hadap = look
	_lost_t = 0.0
	_walk.stop()


func follow() -> void:
	mode = "ikut"
	kuntit = null
	_hadap = null
	_spot = null


func face(pos: Vector3) -> void:
	_hadap = pos


func hit(part: int, dmg: float, dir: Vector3, by_player: int) -> void:
	if dead or invul or Game.inst.safe or (down and by_player == 0):
		return
	# Di tengah perkelahian peluru nyasar itu wajar; membunuhnya harus benar-benar disengaja, karena ceritanya pindah jalur.
	var ramai: bool = Game.inst.enemies.values().any(func(e: Enemy) -> bool: return e.state != Enemy.S.NYAMAR and _dist(e.global_position) < 20.0)
	if by_player != 0 and (ramai or _fought):
		dmg *= 0.3
	hp -= dmg
	if by_player != 0 and ramai:
		hp = maxf(hp, 5.0)
	_since_hit = 0.0
	_flinch = 0.5
	if by_player == 0:
		Game.inst.fx_all("burst", [position + Vector3(0, 1.1, 0), dir, 16, Gore.GELAP])
	if hp > 0.0:
		if by_player != 0:
			_say("kena", Game.inst.players.get(by_player), true)
		return
	if by_player == 0:
		down = true
		# sisa darah supaya peluru nyasar saat ia terbaring tetap berarti
		hp = 30.0
		_down_t = BANGUN_SENDIRI
		_say("jatuh", _who, true)
		return
	dead = true
	down = false
	_die.rpc(part, dir)
	killed.emit(by_player)


func revive(pos: Vector3) -> void:
	lemari = -1
	if dead:
		_back.rpc()
	dead = false
	down = false
	hp = 100.0
	_since_hit = 99.0
	position = pos
	_spot = null
	_walk.stop()


@rpc("authority", "call_local", "reliable")
func _die(part: int, dir: Vector3) -> void:
	dead = true
	var g := Game.inst.gore
	if part > 0:
		g.sever(body, part, dir, Gore.GELAP)
		body.set_mask(body.mask | 1 << part)
	g.burst(body.part_pos(part), dir, 60, Gore.GELAP)
	g.pool(position, 1.6, Gore.GELAP)
	Sfx.play("putus", position + Vector3.UP)
	body.ragdoll(g, dir * 4.0, Gore.GELAP)
	_shown(false)


@rpc("authority", "call_local", "reliable")
func _back() -> void:
	dead = false
	_make_body()
	_shown(true)


func _shown(on: bool) -> void:
	_use.collision_layer = 16 if on else 0
	body.visible = on
	if _label:
		_label.visible = on
	if _senter:
		_senter.visible = on


# ------------------------------------------------------------------ otak (server)

func _think(dt: float) -> void:
	if dead:
		return
	for k: String in _cd:
		_cd[k] -= dt
	_gap -= dt
	_since_hit += dt
	_flinch -= dt
	_hold -= dt
	_dodge_cd -= dt
	_lirik_t -= dt
	_sense_t -= dt
	if _sense_t <= 0.0:
		_sense_t = 0.2
		_sense()
		if not down:
			_react()
		_glance()
	if down:
		body.anim = Body.A.DOWN
		_down_t -= dt
		if _down_t <= 0.0:
			revive(position)
			_say("bangun", _who, true)
		return
	if _since_hit > 8.0:
		hp = minf(100.0, hp + 3.0 * dt)
	_walk.moved = false
	if _sembunyi(dt):
		return
	if is_instance_valid(kuntit):
		_step(Enemy._flat(kuntit.global_position), laju_kuntit, dt, 0.95)
	elif _goal != null:
		_to_goal(dt)
	elif _give_to:
		_hand_over(dt)
	elif mode == "ikut":
		_follow(dt)
	if _walk.moved:
		body.anim = Body.A.WALK
		_turn_to(_walk.dir, dt, 8.0)
		return
	_stand(dt)
	if _give_t >= 0.0:
		body.anim = Body.A.AIM
	elif _flinch > 0.0 or (_threatened() and _goal == null):
		body.anim = Body.A.COWER
	else:
		body.anim = Body.A.TALK if talking else Body.A.IDLE


## Pemain yang ia ikuti masuk lemari: ia ikut bersembunyi sampai orangnya keluar. true = sedang sibuk bersembunyi.
func _sembunyi(dt: float) -> bool:
	var perlu: bool = mode == "ikut" and _goal == null and _who != null and _who.hiding >= 0
	if not perlu:
		_keluar()
		_incar = -1
		meringkuk = false
		return false
	if lemari >= 0:
		return true
	_incar_t -= dt
	if _incar >= 0 and Game.inst._occupied(_incar):
		_incar = -1
	if _incar < 0 and _incar_t <= 0.0:
		_incar_t = 2.0
		_incar = _lemari_kosong()
	meringkuk = _incar < 0
	if meringkuk:
		body.anim = Body.A.COWER
		return true
	var h: Dictionary = Game.inst.level.hides[_incar]
	if _step(Enemy._flat(h.pos), 4.4, dt, 0.5):
		Game.inst.sfx_all("pintu", h.pos, -8.0)
		position = Enemy._flat(h.inside)
		lemari = _incar
		return true
	if _walk.lost:
		_incar = -1
	body.anim = Body.A.WALK
	_turn_to(_walk.dir, dt, 8.0)
	return true


func _lemari_kosong() -> int:
	var best := -1
	var bd := 11.0
	for n: int in Game.inst.level.hides:
		var d := _dist(Game.inst.level.hides[n].pos)
		if d < bd and not Game.inst._occupied(n):
			bd = d
			best = n
	return best


func _keluar() -> void:
	if lemari < 0:
		return
	if _srv:
		position = Enemy._flat(Game.inst.level.hides[lemari].pos)
		Game.inst.sfx_all("pintu", position, -8.0)
	lemari = -1


func _threatened() -> bool:
	return threat != null and not invul and (mode == "ikut" or position.distance_to(threat.position) < 6.0)


func _step(g: Vector3, spd: float, dt: float, near := 0.25) -> bool:
	var done := _walk.step(g, spd, dt, near)
	_door_t = _door_t + dt if _walk.door != "" else 0.0
	if _door_t > 0.35:
		_door_t = 0.0
		Game.inst.set_door(_walk.door, 1)
	return done


func _to_goal(dt: float) -> void:
	var g: Vector3 = _goal
	var done := _step(g, 3.6 if _dist(g) > 6.0 else 2.4, dt)
	_lost_t = _lost_t + dt if _walk.lost else 0.0
	# adegan cerita menunggu ia sampai, jadi jalan buntu tidak boleh menggantung
	if _lost_t > 10.0 or (_lost_t > 2.0 and not _watched(position) and not _watched(g)):
		position = Vector3(g.x, position.y, g.z)
		done = true
	if done:
		_goal = null
		arrived.emit()


func _follow(dt: float) -> void:
	var p := _who
	if p == null:
		_spot = null
		return
	var d := _dist(p.global_position)
	_lost_t = _lost_t + dt if d > 25.0 or _walk.lost else 0.0
	if _lost_t > 1.5 and not _watched(position) and _warp(p):
		return
	if d > 6.0:
		_run = true
	elif d < 3.0:
		_run = false
	if _spot == null:
		return
	var spd := 5.2 if _run else (4.0 if threat else clampf(1.7 + (d - DEKAT) * 0.9, 1.7, 3.4))
	if _step(_spot, spd, dt):
		_spot = null
	elif _walk.lost:
		_spot = p.global_position


func _pick_spot() -> void:
	if _hold > 0.0 or _who == null or mode != "ikut":
		return
	var at := _who.global_position
	var d := _dist(at)
	if threat:
		var away := Enemy._flat(at - threat.position).normalized()
		var s: Variant = _best(_who, away, [0, 40, -40, 75, -75], 1.9)
		_spot = s if s != null and _dist(s) > (0.4 if _spot != null else 1.1) else null
		return
	if d > 3.0 or d < 1.0 or _at_door(position):
		var s: Variant = _best(_who, -_ahead(_who), [0, 40, -40, 80, -80, 105, -105], DEKAT)
		if s != null and _at_door(s) and d < 3.0:
			s = null
		_spot = s
		if s == null and d > 3.0:
			_spot = at
	elif _spot != null and d < 2.4:
		_spot = null


## Titik di sekitar pemain yang terjangkau, tidak di pintu, dan tidak di garis tembak siapa pun.
func _best(p: Player, back: Vector3, angles: Array, r: float) -> Variant:
	var lv := Game.inst.level
	var from := Enemy._flat(p.global_position)
	var best: Variant = null
	var bs := INF
	for a: int in angles:
		var c := from + back.rotated(Vector3.UP, deg_to_rad(a)) * r
		if lv.room_at(c) == "" or not lv.clear_line(from + Enemy.Walk.LUTUT, c + Enemy.Walk.LUTUT, 3):
			continue
		var s := _dist(c) * 0.6 + absf(a) * 0.004 + (5.0 if _at_door(c) else 0.0)
		for q in Game.inst.living():
			if _in_aim(q, c):
				s += 3.0
		if s < bs:
			bs = s
			best = c
	return best


func _at_door(p: Vector3) -> bool:
	for d: Dictionary in Game.inst.level.doors.values():
		if Enemy._flat(d.pos - p).length() < 1.1:
			return true
	return false


func _in_aim(p: Player, at: Vector3) -> bool:
	if p.weapon == 0:
		return false
	var v := Enemy._flat(at - p.global_position)
	var f := _ahead(p)
	var along := v.dot(f)
	return along > 0.2 and along < 10.0 and (v - f * along).length() < 0.55


## Geser ke samping kalau ada pemain bersenjata yang membidik ke arahnya.
func _dodge() -> void:
	var by: Player = null
	for p in Game.inst.living():
		if _in_aim(p, position) and Game.inst.level.clear_line(p.eye(), position + Vector3.UP):
			by = p
	_aim_t = _aim_t + 0.2 if by else 0.0
	var genting := threat != null or _fought
	if _aim_t < (0.2 if genting else 0.8) or _dodge_cd > 0.0 or (talking and not genting):
		return
	_dodge_cd = 1.0 if genting else 8.0
	var f := _ahead(by)
	var side := f.cross(Vector3.UP)
	if side.dot(position - by.global_position) < 0.0:
		side = -side
	for s: Vector3 in [side, -side]:
		var c := position + s * 1.3
		if Game.inst.level.room_at(c) != "" and Enemy.Walk.open(position, c):
			_spot = c
			_hold = 1.0
			break
	if not genting:
		_say("bidik", by)


func _warp(p: Player) -> bool:
	for a: int in [180, 150, -150, 120, -120]:
		var c := Enemy._flat(p.global_position) + _ahead(p).rotated(Vector3.UP, deg_to_rad(a)) * (DEKAT if _lost_t < 6.0 else 1.0)
		if Game.inst.level.room_at(c) != "" and Enemy.Walk.open(p.global_position, c) and not _watched(c):
			position = c
			_spot = null
			_lost_t = 0.0
			_walk.stop()
			return true
	return false


## Ada pemain yang sedang melihat titik ini?
func _watched(at: Vector3) -> bool:
	for p in Game.inst.living():
		var v := at + Vector3.UP - p.eye()
		if v.length() < 30.0 and v.normalized().dot(p.aim()) > 0.45 and Game.inst.level.clear_line(p.eye(), at + Vector3.UP):
			return true
	return false


func _hand_over(dt: float) -> void:
	_give_lim -= dt
	if not is_instance_valid(_give_to) or _give_to != _who or threat or _give_lim <= 0.0:
		_give_to = null
		_give_t = -1.0
		_cd["peluru"] = 8.0
		return
	var at := _give_to.global_position
	if _give_t < 0.0:
		if _dist(at) > 1.7:
			_step(at, 3.4, dt, 1.5)
			return
		if not _say("peluru", _give_to):
			return
		_give_t = 0.0
	var before := _give_t
	_give_t += dt
	if before < 0.9 and _give_t >= 0.9:
		var shotgun: bool = _give_to.weapon == 2 or (_give_to.owned[2] and not _give_to.owned[1])
		Game.inst.give(_give_to.pid, "selongsong" if shotgun else "peluru", 4 if shotgun else 8)
	if _give_t > 1.6:
		_give_to = null
		_give_t = -1.0


func _stand(dt: float) -> void:
	var at: Variant = null
	if _give_to:
		at = _give_to.global_position
	elif talking and _who and _goal == null and _dist(_who.global_position) < 9.0:
		at = _who.global_position
	elif _threatened():
		at = threat.position
	elif _hadap != null:
		at = _hadap
	elif _who and mode == "ikut":
		at = _who.global_position
	if at == null:
		return
	var d := Enemy._flat(at - position)
	var beda := absf(angle_difference(rotation.y, atan2(-d.x, -d.z)))
	# kepala menoleh dulu; badan baru ikut kalau sudutnya terlalu jauh
	if beda > 0.8:
		_turn = true
	elif beda < 0.12:
		_turn = false
	if _turn:
		_turn_to(d, dt, 5.0)


func _turn_to(d: Vector3, dt: float, rate: float) -> void:
	if d.length_squared() > 0.0001:
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-rate * dt))


func _dist(p: Vector3) -> float:
	return Enemy._flat(p - position).length()


static func _ahead(p: Player) -> Vector3:
	var f := Enemy._flat(p.aim())
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


func _sees(n: Node3D) -> bool:
	return Game.inst.level.clear_line(position + Vector3(0, 1.45, 0), n.global_position + Vector3(0, 0.8, 0))


# ------------------------------------------------------------------ indra dan celetukan

func _sense() -> void:
	_who = null
	var bd := INF
	for p in Game.inst.living():
		var d := _dist(p.global_position)
		if d < bd:
			bd = d
			_who = p
	threat = null
	bd = 9.0
	var ramai := false
	for e: Enemy in Game.inst.enemies.values():
		# yang masih menyamar tidak ia kenali
		if e.kind == "peniru" and not e.revealed:
			continue
		var d := _dist(e.position)
		ramai = ramai or d < 14.0
		if d < bd and _sees(e):
			bd = d
			threat = e
	if threat:
		_fought = true
		_calm_t = 0.0
	elif not ramai:
		_calm_t += 0.2
	if mode == "ikut" and _goal == null and not down:
		_dodge()
		_pick_spot()


func _react() -> void:
	var g := Game.inst
	if mode == "diam" or _who == null or _dist(_who.global_position) > 14.0:
		return
	for p in g.living():
		if p.hiding < 0 and _cd.get("belakang", 0.0) <= 0.0 and _dist(p.global_position) < 12.0:
			for e: Enemy in g.enemies.values():
				var v := Enemy._flat(e.position - p.global_position)
				if (e.kind != "peniru" or e.revealed) and v.length() < 7.0 and v.normalized().dot(_ahead(p)) < -0.3 and _sees(e):
					_say("belakang", p, true)
					break
		# Game mencatat waktu tembakan terakhir tiap pemain; kapak (0) tidak bikin kaget
		if p.weapon > 0 and g.now - g._last_shot.get(p.pid, -9.0) < 0.25 and _dist(p.global_position) < 6.0:
			_flinch = maxf(_flinch, 0.3)
			if randf() < 0.4:
				_say("tembak", p)
	if threat:
		if _say("takut", _who):
			_look = threat.position + Vector3.UP
		return
	if _fought and _calm_t > 5.0:
		_fought = false
		_say("aman", _who)
	if _dist(_who.global_position) > 9.0:
		return
	if g.P[_who.pid].hp < 35.0:
		_say("luka", _who)
	# Yang membawa jeriken tidak bisa memegang senter, jadi jangan ditagih.
	var terang: bool = (g.W.area == "atas" and g.W.power) or g.P.values().any(func(q: Dictionary) -> bool: return q.bawa) or g.living().any(func(p: Player) -> bool: return p.light_on and _dist(p.global_position) < 10.0)
	_dark_t = 0.0 if terang or mode != "ikut" else _dark_t + 0.2
	if _dark_t > 4.0:
		_say("gelap", _who)
	var disorot := _who.light_on and (position + Vector3(0, 1.55, 0) - _who.eye()).normalized().dot(_who.aim()) > 0.985 and _dist(_who.global_position) < 4.5
	_silau_t = _silau_t + 0.2 if disorot else 0.0
	if _silau_t > 1.2 and threat == null:
		_say("silau", _who)
	if _who.low_ammo and mode == "ikut" and _goal == null and _give_to == null and _cd.get("peluru", 0.0) <= 0.0 and not talking:
		_give_to = _who
		_give_t = -1.0
		_give_lim = 9.0


## Dipanggil Enemy saat ada bagian yang terlepas.
func saw_sever(at: Vector3) -> void:
	if not dead and not down and mode != "diam" and _dist(at) < 9.0:
		_say("putus", _who)


func _say(s: String, p: Player = null, penting := false) -> bool:
	if _cd.get(s, 0.0) > 0.0 or (_gap > 0.0 and not penting):
		return false
	var nama: String = Game.inst.P[p.pid].name if p and Game.inst.P.has(p.pid) else ""
	var pool: Array = UCAP[s].filter(func(u: String) -> bool: return u != _last_line.get(s, "") and (nama not in ["", "Pemain"] or not u.contains("{nama}")))
	var t: String = pool.pick_random()
	if not Game.inst.bark("WULAN", t, null, nama):
		_cd[s] = 1.5   # sedang ada dialog; coba lagi sebentar
		return false
	_last_line[s] = t
	_cd[s] = JEDA[s]
	_gap = 6.0
	return true


## Menentukan arah pandangan kepala.
func _glance() -> void:
	if talking and _who:
		_look = _who.eye()
	elif threat:
		_look = threat.position + Vector3(0, 0.5 if threat.kind == "kepiting" else 1.4, 0)
	elif is_instance_valid(Game.inst.boss) and Game.inst.boss.awake and not Game.inst.boss.dead:
		_look = Game.inst.boss.position + Vector3(0, 2, 0)
	elif _lirik_t <= 0.0:
		_look = null
		for id: int in Game.inst.W.items:
			var at: Vector3 = Game.inst.W.items[id].p
			if not _kenal.has(id) and _dist(at) < 3.5 and Game.inst.level.clear_line(position + Vector3(0, 1.45, 0), at + Vector3(0, 0.1, 0)):
				_kenal[id] = true
				_look = at
				_lirik_t = 1.8
				return
		if randf() < 0.05:
			_look = position + Vector3(0, randf_range(0.7, 2.2), -3.0).rotated(Vector3.UP, rotation.y + randf_range(-1.4, 1.4))
			_lirik_t = randf_range(0.8, 1.8)
		elif _who and _dist(_who.global_position) < 8.0:
			_look = _who.eye()


# ------------------------------------------------------------------ jaringan

func snap() -> PackedFloat32Array:
	var l: Vector3 = _look if _look != null else Vector3.ZERO
	var f := int(down) | (2 if dead else 0) | (4 if talking else 0) | (8 if _look != null else 0)
	return PackedFloat32Array([position.x, position.y, position.z, rotation.y, body.anim, f, l.x, l.y, l.z, hp, lemari])


func apply_snap(s: PackedFloat32Array) -> void:
	var baru := _np == Vector3.INF
	_np = Vector3(s[0], s[1], s[2])
	_nyaw = s[3]
	if baru or position.distance_to(_np) > 5.0:
		position = _np
		rotation.y = _nyaw
		_last = _np
	body.anim = int(s[4]) as Body.A
	var f := int(s[5])
	down = f & 1 != 0
	talking = f & 4 != 0
	_look = null
	if f & 8:
		_look = Vector3(s[6], s[7], s[8])
	hp = s[9]
	lemari = int(s[10])
	# mati/bangkit datang lewat rpc beserta efeknya; snap pertama untuk yang baru masuk
	if baru and f & 2 and not dead:
		dead = true
		_shown(false)
