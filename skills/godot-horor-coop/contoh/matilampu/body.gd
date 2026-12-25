class_name Body
extends Node3D
## Manusia dan monster low-poly prosedural: hierarki pivot, hitbox, dan animasi dari rumus (tanpa file animasi).
## Tiap ruas (badan, kepala, lengan/kaki atas dan bawah) adalah Area3D hitbox yang sekaligus jadi pivot mesh.

enum A { IDLE, WALK, ATTACK, COWER, DOWN, TALK, CRAWL, AIM, SLEEP, SIT }

const ANKLE := 0.075
const TULANG := Color(0.85, 0.79, 0.64)
const DAGING := Color(0.4, 0.055, 0.05)

static var _cache := {}
static var _nz: FastNoiseLite

var anim := A.IDLE
var speed := 0.0
var look_target = null
var terkam = null    # letak kamera jumpscare: wajahnya menatap ke sana
var menjerit := false:
	set(v):
		menjerit = v
		if v and _jerit == null and not _revealed:
			_jerit = _face("jerit")
		for m: MeshInstance3D in [_jerit, _mouth, _iris]:
			if m and _jerit:
				m.visible = v if m == _jerit else not v
## 0..1: pinggul turun dengan telapak tetap di lantai (untuk pemain yang jongkok).
var crouch := 0.0
## Mulut bergerak dalam pose apa pun, misalnya sambil duduk.
var bicara := false
var mask := 0
var blood := Color(0.45, 0.01, 0.01)

var _t := ""
var _key := ""
var _d := {}
var _s := 1.0
var _hips: Node3D
var _torso: Area3D
var _head: Area3D
var _up: Array[Area3D] = []
var _lo: Array[Area3D] = []
var _iris: MeshInstance3D
var _lid: MeshInstance3D
var _mouth: MeshInstance3D
var _jerit: MeshInstance3D
var _hand: Node3D
var _hand_ki: Node3D
var _caps := {}
var _halves: Array[MeshInstance3D] = []
var _owned := false
var _flown := 0
var _bled := {}

var _time := randf() * 50.0
var _ta := 0.0
var _mode := -1
var _last := -1
var _dt := 0.0
var _ph := 0.0
var _w := 0.0
var _k := 1.0
var _rev := 0.0
var _revealed := false
var _blink := 2.0
var _glance := Vector2.ZERO
var _glance_t := 0.0
var _gest := PackedFloat32Array([0, 0, 0, 0])
var _gest_to := 0
var _gest_t := 0.0
var _hq := Quaternion.IDENTITY
var _sb := Basis.IDENTITY
var _sa := 0.0


# ------------------------------------------------------------------ rakit

func build(look: Dictionary) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_up.clear()
	_lo.clear()
	_caps.clear()
	_halves.clear()
	mask = 0
	_flown = 0
	_revealed = false
	_rev = 0.0
	_mode = -1
	_t = look.get("t", "orang")
	blood = Color(0.09, 0.01, 0.015) if _t == "orang" else Color(0.45, 0.01, 0.01)

	# Monster dibatasi beberapa varian supaya memunculkannya di tengah permainan tidak tersendat.
	var sd: int = int(look.get("seed", 1))
	if _t != "orang":
		sd = {"apung": posmod(sd, 5), "kepiting": posmod(sd, 3)}.get(_t, 0)
		_key = "%s%d" % [_t, sd]
	else:
		_key = str([sd, look.get("kulit"), look.get("baju"), look.get("celana"), look.get("rambut"), look.get("gaya"), look.get("jaket")])
	if not _cache.has(_key):
		match _t:
			"apung": _cache[_key] = _make_apung(sd)
			"kepiting": _cache[_key] = _make_kepiting(sd)
			"penyelam": _cache[_key] = _make_penyelam()
			_: _cache[_key] = _make_orang(look, sd)
	_d = _cache[_key]
	_s = _d.s

	_hips = Node3D.new()
	add_child(_hips)
	_torso = _seg(_hips, Vector3.ZERO, 0, "torso")
	_head = _seg(_torso, _d.neck, 1, "head")
	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var at: Vector3 = _d.sh if i < 2 else _d.pel
		var u := _seg(_torso if i < 2 else _hips, Vector3(at.x * side, at.y, at.z), i + 2, "up%d" % i)
		_up.append(u)
		_lo.append(_seg(u, Vector3(0, -_d.l1[i], 0), i + 2, "lo%d" % i))
	_iris = _face("iris")
	_lid = _face("lid")
	_mouth = _face("mouth")
	_hand = Node3D.new()
	_hand.position = Vector3(0, -_d.l2[1] - 0.06, 0) * _s
	_hand.basis = Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
	_lo[1].add_child(_hand)
	if not visibility_changed.is_connected(_sync_hit):
		visibility_changed.connect(_sync_hit)
	_owned = false
	_pose(0.0)


func _seg(parent: Node3D, pos: Vector3, part: int, key: String) -> Area3D:
	var a := Area3D.new()
	a.position = pos * _s
	a.collision_layer = 0
	a.collision_mask = 0
	a.monitoring = false
	a.set_meta("part", part)
	var mi := MeshInstance3D.new()
	mi.mesh = _d[key]
	mi.scale = Vector3.ONE * _s
	a.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = _d["c_" + key][0]
	cs.position = _d["c_" + key][1]
	a.add_child(cs)
	parent.add_child(a)
	return a


func _face(key: String) -> MeshInstance3D:
	if not _d.has(key):
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = _d[key][0]
	mi.position = _d[key][1] * _s
	mi.scale = Vector3.ONE * _s
	mi.visibility_range_end = 14.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.add_child(mi)
	return mi


func set_hit_owner(tipe: String, id) -> void:
	for a in _segs():
		a.set_meta("tipe", tipe)
		a.set_meta("id", id)
	_owned = true
	_sync_hit()


func _segs() -> Array[Area3D]:
	var o: Array[Area3D] = [_torso, _head]
	o.append_array(_up)
	o.append_array(_lo)
	return o


## Hitbox mati kalau badan disembunyikan (jadi ragdoll) atau bagiannya sudah putus.
func _sync_hit() -> void:
	if _torso == null:
		return
	for a in _segs():
		var on: bool = _owned and visible and mask & (1 << int(a.get_meta("part"))) == 0
		a.collision_layer = 8 if on else 0


# ------------------------------------------------------------------ putus, ragdoll

## effect=true juga menerbangkan potongannya, kecuali Gore.sever sudah melakukannya untuk bagian itu.
func set_mask(m: int, effect := true) -> void:
	m &= 62
	var baru := m & ~mask
	mask = m
	_flown &= m
	for part in range(1, 6):
		var off := m & (1 << part) != 0
		if part == 1:
			_head.visible = not off
		else:
			_up[part - 2].visible = not off
		if off and not _caps.has(part):
			_caps[part] = _cap(part)
		elif not off and _caps.has(part):
			_caps[part].queue_free()
			_caps.erase(part)
	_sync_hit()
	if effect and Gore.inst:
		for part in range(1, 6):
			if baru & (1 << part):
				Gore.inst.sever(self, part, (part_pos(part) - part_pos(0)).normalized(), blood)


## Benar satu kali per bagian; dipakai Gore supaya sever + set_mask tidak melempar dua potongan.
func claim(part: int) -> bool:
	if _flown & (1 << part):
		return false
	_flown |= 1 << part
	return true


func stump(part: int) -> Node3D:
	_bled[part] = Time.get_ticks_msec()
	return _caps.get(part)


## Puntung di sisi badan; +Y lokal mengarah keluar luka.
func _cap(part: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _cap_mesh(blood)
	var r: float = _d.r[0 if part == 1 else (1 if part < 4 else 2)]
	mi.scale = Vector3.ONE * r * _s * 1.2
	if part == 1:
		mi.position = (_d.neck + Vector3(0, 0.025, 0)) * _s
		_torso.add_child(mi)
	else:
		var u := _up[part - 2]
		var out := Vector3(signf(u.position.x), -0.25, 0).normalized() if part < 4 else Vector3.DOWN
		mi.basis = Basis(Quaternion(Vector3.UP, out)).scaled(mi.scale)
		mi.position = u.position - Vector3(out.x * 0.012, -0.02 if part > 3 else 0.0, 0) * _s
		u.get_parent().add_child(mi)
	return mi


func part_pos(part: int) -> Vector3:
	match part:
		0: return _torso.to_global(Vector3(0, 0.3, 0) * _s)
		1: return _head.to_global(Vector3(0, 0.17, 0) * _s)
	return _lo[part - 2].global_position


## Pusat wajah untuk kamera jumpscare: turun ke mulut waktu menjerit, dan ke rahang yang terbelah.
func wajah() -> Vector3:
	return _head.to_global(Vector3(0, lerpf(0.125 if menjerit and _jerit else 0.17, 0.08, _rev), 0) * _s)


## kiri=true dipakai pemain yang tangan kanannya putus.
func hand(kiri := false) -> Node3D:
	if not kiri:
		return _hand
	if _hand_ki == null:
		_hand_ki = Node3D.new()
		_hand_ki.position = Vector3(0, -_d.l2[0] - 0.06, 0) * _s
		_hand_ki.basis = Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
		_lo[0].add_child(_hand_ki)
	return _hand_ki


## Bagian yang putus sebagai satu RigidBody (belum masuk tree) + transform globalnya di meta "xf".
func piece(part: int) -> RigidBody3D:
	if part == 1:
		return _rigid([_head], 4.0, part)
	return _rigid([_up[part - 2], _lo[part - 2]], 4.0, part)


func _rigid(segs: Array, mass: float, part: int, with_cap := true) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.collision_layer = 32
	rb.collision_mask = 3
	rb.mass = mass
	rb.angular_damp = 2.5
	rb.linear_damp = 0.15
	var xf: Transform3D = segs[0].global_transform.orthonormalized()
	var inv := xf.affine_inverse()
	for a: Area3D in segs:
		for c in a.get_children():
			var n: Node3D = null
			if c is MeshInstance3D and c.visible:
				n = MeshInstance3D.new()
				n.mesh = c.mesh
			elif c is CollisionShape3D:
				n = CollisionShape3D.new()
				n.shape = c.shape
				if part == 0:
					# Bokong bulat: kotak penuh bisa berdiri tegak seperti kardus.
					var dada := BoxShape3D.new()
					dada.size = c.shape.size * Vector3(1, 0.6, 0.9)
					n.shape = dada
					var bola := SphereShape3D.new()
					bola.radius = c.shape.size.z * 0.42
					var b := CollisionShape3D.new()
					b.shape = bola
					rb.add_child(b)
			if n:
				n.transform = inv * a.global_transform * c.transform
				if part == 0 and n is CollisionShape3D:
					n.position.y += c.shape.size.y * 0.18
				rb.add_child(n)
	if part > 0:
		var cap := MeshInstance3D.new()
		cap.mesh = _cap_mesh(blood)
		var out := Vector3.DOWN if part == 1 else Vector3.UP
		cap.basis = Basis(Quaternion(Vector3.UP, out) if part != 1 else Quaternion(Vector3.RIGHT, PI)).scaled(Vector3.ONE * _d.r[0 if part == 1 else (1 if part < 4 else 2)] * _s * 0.95)
		cap.visible = with_cap
		rb.add_child(cap)
		rb.set_meta("cap", cap)
	rb.set_meta("part", part)
	rb.set_meta("col", blood)
	rb.set_meta("xf", xf)
	return rb


## `push` = kira-kira kecepatan awal badan (m/dtk).
func ragdoll(parent: Node, push: Vector3, col: Color) -> void:
	if Net.dedicated or not visible or not is_inside_tree():
		visible = false
		return
	blood = col
	push = push.limit_length(9.0)
	var t := _rigid([_torso], 14.0, 0)
	var all: Array[RigidBody3D] = [t]
	var pairs := []
	# Kaki menempel di pinggul, bukan di badan, tapi sebagai mayat semuanya bergantung ke badan.
	for part in range(1, 6):
		if mask & (1 << part):
			if part > 3 and _caps.has(part):
				var c: MeshInstance3D = _caps[part]
				var n := MeshInstance3D.new()
				n.mesh = c.mesh
				n.transform = (t.get_meta("xf") as Transform3D).affine_inverse() * c.global_transform
				t.add_child(n)
			continue
		if part == 1:
			var h := _rigid([_head], 4.0, 1, false)
			all.append(h)
			pairs.append([t, h, part])
		else:
			var u := _rigid([_up[part - 2]], 4.0, part, false)
			var l := _rigid([_lo[part - 2]], 3.0, part, false)
			all.append(u)
			all.append(l)
			pairs.append([t, u, part])
			pairs.append([u, l, -part])
	for rb in all:
		parent.add_child(rb)
		rb.global_transform = rb.get_meta("xf")
		rb.reset_physics_interpolation()
		rb.linear_velocity = push * randf_range(0.55, 1.0) + Vector3(randf_range(-0.6, 0.6), randf_range(0.2, 1.4), randf_range(-0.6, 0.6))
		rb.angular_velocity = Vector3.UP.cross(push) * randf_range(0.2, 0.7) + Vector3(randf_range(-2, 2), randf_range(-2, 2), randf_range(-2, 2))
		rb.set_meta("sendi", [])
	for p: Array in pairs:
		var a: RigidBody3D = p[0]
		var b: RigidBody3D = p[1]
		var j := PinJoint3D.new()
		b.add_child(j)
		j.node_a = j.get_path_to(a)
		j.node_b = j.get_path_to(b)
		# Penutup luka disiapkan tersembunyi; Gore menampilkannya saat sendi ini putus.
		var cap := MeshInstance3D.new()
		cap.mesh = _cap_mesh(col)
		cap.visible = false
		var local := a.global_transform.affine_inverse() * b.global_position
		var out := Vector3.DOWN if absi(p[2]) > 3 or p[2] < 0 else (Vector3.UP if p[2] == 1 else Vector3(signf(local.x), -0.2, 0).normalized())
		var q := Quaternion(Vector3.RIGHT, PI) if out == Vector3.DOWN else Quaternion(Vector3.UP, out)
		cap.transform = Transform3D(Basis(q).scaled(Vector3.ONE * _s * (_d.r[0 if p[2] == 1 else (1 if absi(p[2]) < 4 else 2)] * (1.0 if p[2] > 0 else 0.75))), local * 0.97)
		a.add_child(cap)
		j.set_meta("caps", [cap, b.get_meta("cap")])
		a.get_meta("sendi").append(j)
		b.get_meta("sendi").append(j)
	visible = false
	if Gore.inst:
		Gore.inst.adopt(all)
		for part: int in _caps:
			if Time.get_ticks_msec() - int(_bled.get(part, -9999)) < 5000:
				Gore.inst.fountain(t, col, 2.5)


# ------------------------------------------------------------------ animasi

## dt 0 atau lebih dari 0,4 dtk = langsung ke pose akhir tanpa transisi (untuk tubuh diam).
func animate(dt: float) -> void:
	if visible and not _d.is_empty():
		_pose(0.0 if dt > 0.4 else minf(dt, 0.1))


func _pose(dt: float) -> void:
	_time += dt
	var kepiting := _t == "kepiting"
	var mode: int = anim
	if mask & 48 and not kepiting and mode not in [A.DOWN, A.SLEEP, A.SIT]:
		mode = A.CRAWL
	if mode != _mode or anim != _last:
		_ta = 0.0 if _mode >= 0 else 1.0
		_mode = mode
		_last = anim
	_ta += dt
	_dt = dt
	# Lembut saat ganti pose, lalu rapat supaya telapak benar-benar diam di lantai.
	_k = 1.0 - exp(-dt * (7.0 + 60.0 * smoothstep(0.0, 0.45, _ta))) if dt > 0.0 else 1.0
	_rev = move_toward(_rev, 1.0 if _revealed else 0.0, dt * (1.6 if terkam == null else 3.5))
	if terkam != null:
		look_target = terkam

	var v := absf(speed)
	var run := smoothstep(3.4, 4.8, v)
	var half := lerpf(minf(0.12 + 0.11 * v, 0.37), 0.44, run)
	var duty := lerpf(0.58, 0.38, run)
	if kepiting:
		half = 0.3
		duty = 0.5
	elif mode == A.CRAWL:
		half = 0.2
		duty = 0.6
	half *= _s
	# Satu siklus = jarak yang pas ditempuh telapak saat menapak, jadi kaki tidak meluncur.
	_ph = fposmod(_ph + speed * dt * duty / (2.0 * half), 1.0)
	_w = lerpf(_w, smoothstep(0.02, 0.35, v), 1.0 - exp(-dt * 9.0))

	var hip: float = _d.hip * _s
	var hp := Vector3(0, hip, 0)
	var he := Vector3.ZERO
	var te := Vector3.ZERO
	var face := Vector3.ZERO
	var follow := 1.0
	var breath := sin(_time * 1.7)
	var step := TAU * _ph
	var hit := 0.0
	var wind := 0.0
	if anim == A.ATTACK:
		var c: float = fmod(_ta, _d.atk) / _d.atk
		wind = smoothstep(0.0, 0.32, c) * (1.0 - smoothstep(0.36, 0.48, c))
		hit = smoothstep(0.36, 0.48, c) * (1.0 - smoothstep(0.62, 1.0, c))

	match mode:
		A.COWER:
			var peek := smoothstep(0.75, 0.9, sin(_time * 0.9))
			var shiver := Vector3(_n(_time * 14.0), _n(_time * 13.0 + 40.0), _n(_time * 15.0 + 80.0))
			hp = Vector3(0, 0.27, 0.1) * _s + shiver * 0.012
			te = Vector3(lerpf(-0.75, -0.5, peek), 0, 0) + shiver * 0.09
			face = Vector3(lerpf(-0.55, 0.2, peek), 0, 0) + shiver * 0.1
			follow = peek
			breath = sin(_time * 7.0)
		A.DOWN:
			breath = sin(_time * 3.2)
			hp = Vector3(0, 0.13, 0.1) * _s
			te = Vector3(0.42 + breath * 0.025, 0.08, -0.12)
			face = Vector3(-0.3 + sin(_time * 0.8) * 0.12, 0, 0.2)
			follow = 0.65
		A.SLEEP:
			breath = sin(_time * 1.1)
			hp = Vector3(0, 0.12, 0) * _s
			he = Vector3(PI / 2, 0, 0)
			face = Vector3(-0.1, 0.35, 0)
			follow = 0.0
		A.SIT:
			# Dudukan kursi 0,45 m; bokong menempel di situ berapa pun tinggi badannya.
			hp = Vector3(sin(_time * 0.4) * 0.006, 0.45 + 0.085 * _s, 0)
			te = Vector3(-0.05 + breath * 0.014, _n(_time * 0.3) * 0.06, sin(_time * 0.4) * 0.015)
		A.CRAWL:
			var pull := sin(step * 2.0) * _w
			hp = Vector3(0, 0.13, 0.35) * _s + Vector3(0, 0, pull * 0.03)
			he = Vector3(-PI / 2 + 0.1, 0, sin(step) * 0.12 * _w)
			te = Vector3(0.28 + breath * 0.02 + wind * 0.3 - hit * 0.15, 0, sin(step) * 0.16 * _w)
			if mask & 12 == 12:
				# Tanpa lengan hanya bisa menggeliat.
				te += Vector3(sin(_time * 5.0) * 0.12, 0, sin(_time * 3.1) * 0.3)
		_:
			if kepiting:
				hp = Vector3(0, 0.4, 0.24) * _s + Vector3(_n(_time * 6.0) * 0.02, sin(step * 2.0) * 0.03 * _w + wind * 0.12, -hit * 0.25)
				te = Vector3(-0.1 + _n(_time * 5.0) * 0.1 + wind * 0.55 - hit * 0.1, sin(step) * 0.12 * _w, sin(step) * 0.16 * _w)
				face = Vector3(0, 0, _n(_time * 3.0) * 0.5)
			else:
				# Kaki terentang = panggul turun; itu yang membuat langkah terasa berbobot.
				var leg: float = (_d.l1[2] + _d.l2[2]) * _s
				var drop: float = leg - sqrt(maxf(leg * leg - half * half * 0.85, 0.01))
				var limp: float = _d.limp
				hp.y -= _w * drop * (0.62 + 0.38 * cos(step * 2.0)) + (1.0 - _w) * 0.008 * (1.0 + breath)
				hp.y += _w * run * 0.05
				hp.x = _w * sin(step) * (0.022 + limp * 0.05) + (1.0 - _w) * sin(_time * 0.55) * 0.018
				te = Vector3(_d.lean - _w * (0.05 + 0.2 * run) - _rev * 0.5 + breath * 0.012, _w * sin(step) * 0.1, _w * sin(step) * (0.03 + limp * 0.16) + (1.0 - _w) * -sin(_time * 0.55) * 0.02)
				hp += Vector3(0, -0.36, 0.1) * crouch * _s
				te.x -= 0.45 * crouch
				if limp > 0.0:
					te += Vector3(_n(_time * 1.3), _n(_time * 1.7 + 9.0), _n(_time * 1.1 + 30.0)) * 0.16
					face.z = _n(_time * 0.9 + 60.0) * 0.7 + _twitch()
				te += Vector3(wind * 0.18 - hit * 0.4, wind * -0.4 + hit * 0.45, 0) if _d.two < 1 else Vector3(wind * 0.3 - hit * 0.5, 0, 0)
				if mode == A.ATTACK and mask & 12 == 12:
					te.x -= hit * 0.4
				if mode == A.TALK:
					te += Vector3(_n(_time * 1.1) * 0.05, _n(_time * 0.8 + 5.0) * 0.14, 0)
				if _rev > 0.0:
					face.z += _twitch() * 1.5

	var hq := Quaternion.from_euler(he)
	if kepiting and mode != A.SLEEP:
		# Kayang: perut ke atas, kepala duluan.
		hq = Quaternion(Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN))
	_hips.position = _hips.position.lerp(hp, _k)
	_hq = _hq.slerp(hq, _k).normalized()
	_hips.quaternion = _hq
	_torso.quaternion = _torso.quaternion.slerp(Quaternion.from_euler(te), _k).normalized()
	var chest := 1.0 + breath * 0.012
	(_torso.get_child(0) as MeshInstance3D).scale = Vector3(1.0 + (chest - 1.0) * 0.5, 1.0, chest) * _s

	_pose_head(dt, face, follow, hit, wind)
	for i in 4:
		if mask & (4 << i) == 0:
			if kepiting and mode != A.SLEEP:
				_pose_spider(i, half, duty, wind, hit)
			elif i < 2:
				_pose_arm(i, mode, half, duty, run, wind, hit, breath)
			else:
				_pose_leg(i, mode, half, duty, run)
	if _d.has("hold"):
		return
	# Senjata searah bidikan, bukan searah tulang lengan.
	var hb := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
	if mode == A.AIM:
		hb = ((_hips.basis * _torso.basis * _up[1].basis * _lo[1].basis).inverse() * Basis.from_euler(Vector3(_pitch(), 0, 0))).orthonormalized()
	_hand.basis = _hand.basis.slerp(hb, _k).orthonormalized()


func _n(x: float) -> float:
	return _nz.get_noise_1d(x * 20.0)


## Sentakan leher sesekali, khas monster.
func _twitch() -> float:
	return _n(_time * 25.0) * 0.9 if _n(_time * 0.7 + 200.0) > 0.18 else 0.0


func _aim_dir() -> Vector3:
	if look_target == null or not is_inside_tree():
		return Vector3.FORWARD
	var p: Vector3 = to_local(look_target) - _torso_xf() * (_d.neck * _s + Vector3(0, 0.15 * _s, 0))
	return p.normalized() if p.length_squared() > 0.01 else Vector3.FORWARD


func _pitch() -> float:
	return clampf(asin(clampf(_aim_dir().y, -1.0, 1.0)), -1.2, 1.2)


func _torso_xf() -> Transform3D:
	return _hips.transform * _torso.transform


func _pose_head(dt: float, face: Vector3, follow: float, hit: float, wind: float) -> void:
	_glance_t -= dt
	if _glance_t <= 0.0:
		_glance_t = randf_range(0.5, 2.8)
		_glance = Vector2(randf_range(-1, 1), randf_range(-0.6, 0.4)) if randf() < 0.65 else Vector2.ZERO
	var want := Vector2(_glance.x * 0.45, _glance.y * 0.2) if _mode == A.IDLE or _mode == A.SIT else Vector2.ZERO
	if look_target != null:
		var d := _aim_dir()
		want = Vector2(atan2(-d.x, -d.z), asin(clampf(d.y, -1.0, 1.0)))
		if absf(want.x) > 2.0:
			want = Vector2.ZERO
	var e := Vector3(clampf(want.y, -0.7, 0.65), clampf(want.x, -1.15, 1.15), 0)
	if _mode == A.TALK:
		e += Vector3(_n(_time * 2.3) * 0.16, _n(_time * 1.2 + 70.0) * 0.12, _n(_time * 1.5 + 20.0) * 0.12)
	e += Vector3(-0.12 * hit + 0.1 * wind, 0, face.z)
	# Sasaran arah kepala dihitung di ruang tubuh, jadi badan membungkuk pun wajahnya tetap menatap.
	var world := Basis.from_euler(e)
	if _t == "kepiting" and _mode != A.SLEEP:
		world = world * Basis(Vector3.BACK, PI)
	var q := Quaternion((_torso_xf().basis.inverse() * world).orthonormalized())
	var rest := Quaternion.from_euler(face)
	if follow < 1.0:
		q = rest.slerp(q, follow)
	# Leher tidak boleh patah melebihi batas ini walau badannya tengkurap.
	var ang := q.get_angle()
	ang = ang - TAU if ang > PI else ang
	var lim := 2.3 if _t != "orang" else 1.45
	if absf(ang) > lim:
		q = Quaternion(q.get_axis(), signf(ang) * lim)
	_head.quaternion = _head.quaternion.slerp(q, 1.0 - exp(-dt * (8.0 if terkam == null else 40.0)) if dt > 0.0 else 1.0).normalized()
	if terkam != null:
		_head.rotation += Vector3(_n(_time * 31.0), _n(_time * 27.0 + 50.0), _n(_time * 29.0 + 90.0)) * 0.1

	if _iris:
		var off := (want - Vector2(e.y, e.x)) if look_target != null else _glance * 0.5
		var to: Vector3 = _d.iris[1] + Vector3(clampf(-off.x * 0.02, -0.006, 0.006), clampf(off.y * 0.015, -0.003, 0.003), 0)
		_iris.position = _iris.position.lerp(to * _s, 1.0 - exp(-dt * 25.0))
		_iris.scale = Vector3.ONE * _s * (0.6 if menjerit else 1.0)    # matanya membelalak
	if _lid:
		_blink -= dt
		if _blink < -0.14:
			_blink = randf_range(0.15, 0.3) if randf() < 0.15 else randf_range(1.8, 5.0)
		var shut := sin(clampf(-_blink / 0.14, 0.0, 1.0) * PI)
		if _mode == A.SLEEP:
			shut = 1.0
		elif _mode == A.DOWN:
			shut = maxf(shut, 0.45)
		elif _mode == A.COWER:
			shut = maxf(shut, 1.0 - follow)
		_lid.visible = shut > 0.05 and _rev < 0.05 and terkam == null
		_lid.scale.y = maxf(shut, 0.05) * _s
	if _mouth:
		if _d.has("jaw"):
			var gape: float = 0.25 + 0.12 * _n(_time * 2.0) + 0.5 * wind + 0.15 * absf(_twitch()) + (0.45 if menjerit else 0.0)
			_mouth.rotation.x = -lerpf(gape, 0.05, hit)
		else:
			var open := 0.12
			if _mode == A.TALK or bicara:
				open = 0.15 + absf(sin(_time * 11.0)) * clampf(0.55 + _n(_time * 3.0) * 1.6, 0.0, 1.0)
			elif _mode == A.COWER or _mode == A.DOWN:
				open = 0.35 + 0.15 * sin(_time * 5.0)
			elif _mode == A.ATTACK:
				open = 0.5
			_mouth.scale.y = lerpf(_mouth.scale.y, open * _s, 1.0 - exp(-dt * 30.0))
	if not _halves.is_empty():
		var o := smoothstep(0.0, 0.5, _rev) * (0.95 + 0.12 * sin(_time * 6.0) + 0.3 * _twitch()) * (1.0 - 0.75 * hit)
		_halves[0].rotation = Vector3(-0.25 * o, 0, o)
		_halves[1].rotation = Vector3(-0.25 * o, 0, -o)
		_halves[2].scale = Vector3(1, 0.05 + smoothstep(0.3, 1.0, _rev) * (1.0 + 0.25 * sin(_time * 9.0)), 1) * _s
		_halves[2].rotation = Vector3(-0.5 + 0.3 * sin(_time * 4.0), 0, 0.5 * sin(_time * 5.3))


## Titik telapak pada fase p: x = maju-mundur (negatif = depan), y = tinggi angkat 0..1.
func _tread(p: float, half: float, duty: float) -> Vector2:
	p = fposmod(p, 1.0)
	if p < duty:
		return Vector2(lerpf(-half, half, p / duty), 0.0)
	var s := (p - duty) / (1.0 - duty)
	return Vector2(lerpf(half, -half, s * s * (3.0 - 2.0 * s)), sin(s * PI))


func _pose_leg(i: int, mode: int, half: float, duty: float, run: float) -> void:
	var side := -1.0 if i == 2 else 1.0
	match mode:
		A.COWER:
			_plant(i, Vector3(side * 0.13, ANKLE, -0.13) * _s, Vector3(side * 0.35, 0.4, -1))
		A.DOWN:
			if i == 2:
				_plant(i, Vector3(-0.17, ANKLE, -0.42) * _s, Vector3(-0.25, 1, -0.3))
			else:
				_ik(i, Vector3(0.16, ANKLE, -0.66) * _s, Vector3(0.5, 1, 0))
		A.SIT:
			_plant(i, Vector3(side * 0.12, ANKLE, -0.4 + side * 0.03) * _s, Vector3(side * 0.12, 1, -1))
		A.SLEEP:
			_fk(i, Vector3(0.06, 0, side * 0.09), 0.12 if i == 2 else 0.3)
		A.CRAWL:
			_fk(i, Vector3(-0.1, 0, side * (0.14 + 0.06 * sin(TAU * _ph + i))), 0.15 + 0.1 * sin(TAU * _ph * 2.0 + i))
		_:
			var limp: float = _d.limp if i == 2 else 0.0
			var t := _tread(_ph + (0.0 if i == 2 else 0.5), half, duty)
			var lift := lerpf(0.07 + 0.02 * absf(speed), 0.24, run) * (1.0 - limp * 0.75)
			var foot := Vector3(side * 0.085 * _s, ANKLE * _s + t.y * lift * _s, t.x)
			var rest := Vector3(side * 0.1 + limp * 0.03, ANKLE, side * 0.03 + limp * 0.08) * _s
			_plant(i, rest.lerp(foot, _w), Vector3(side * (0.14 + limp * 0.3), 0, -1))


## IK kaki dengan ujung sepatu dijaga di atas lantai: tumit terangkat sendiri di akhir langkah.
func _plant(i: int, at: Vector3, pole: Vector3) -> void:
	_solve(i, at, pole)
	var foot := _hips.basis * _sb * Basis(Vector3.RIGHT, -_sa)
	var low := minf((foot * Vector3(0, -ANKLE, -0.17)).y, (foot * Vector3(0, -ANKLE, 0.06)).y) * _s + at.y
	if low < 0.0:
		# Diam berdiri telapaknya rata; tanpa ini lutut menekuk dan tumitnya terangkat seperti berjinjit.
		_solve(i, at - Vector3(0, low * maxf(smoothstep(0.0, 0.3, _w), crouch), 0), pole)
	_apply(i, _sb, -_sa)


func _pose_arm(i: int, mode: int, half: float, duty: float, run: float, wind: float, hit: float, breath: float) -> void:
	var side := -1.0 if i == 0 else 1.0
	var swing := sin(TAU * _ph) * side * _w
	match mode:
		A.COWER:
			# Tangan benar-benar menutupi kepala, ke mana pun kepalanya bergerak.
			_ik(i, _torso_xf() * _head.transform * (Vector3(side * 0.115, 0.2, 0.0) * _s), Vector3(side, -0.2, -0.7))
		A.DOWN:
			if i == 0:
				_ik(i, Vector3(-0.34, 0.05, 0.42) * _s, Vector3(-0.6, 0.3, 1))
			else:
				_ik(i, _torso_xf() * (Vector3(0.0, 0.13, -0.14 - breath * 0.004) * _s), Vector3(1, -0.6, 0.4))
		A.SIT:
			_ik(i, _hips.position + Vector3(side * 0.12, 0.125 + breath * 0.002, -0.23) * _s, Vector3(side * 0.7, 0.2, 1))
		A.SLEEP:
			if i == 0:
				_fk(i, Vector3(0.05, 0, -0.18), 0.25)
			else:
				_ik(i, _torso_xf() * (Vector3(-0.03, 0.17, -0.135 - breath * 0.003) * _s), Vector3(1, -0.4, 0.3))
		A.CRAWL:
			if anim == A.ATTACK and (i == 1 or mask & 8):
				_ik(i, _torso_xf() * (Vector3(side * 0.15, 0.55 + 0.25 * hit, -0.1 - 0.35 * wind) * _s), Vector3(side, 1, 0.3))
				return
			var t := _tread(_ph + 0.5 * i, half, duty)
			var len_: float = (_d.l1[i] + _d.l2[i]) * _s
			var z := -0.18 * _s - len_ * 0.78 + (t.x if _w > 0.05 else side * 0.08) * minf(len_ / 0.52, 1.3)
			_ik(i, Vector3(side * 0.27 * _s, (0.04 + t.y * 0.14 * _w) * _s, z), Vector3(side, 0.9, 0.4))
		A.AIM:
			var ab := Basis.from_euler(Vector3(_pitch(), 0, 0))
			var c := _torso_xf() * (Vector3(0, _d.sh.y - 0.02, 0) * _s)
			var to := c + ab * (Vector3(0.05, 0.02, -0.44) if i == 1 else Vector3(-0.02, -0.03, -0.42)) * _s
			_ik(i, to, Vector3(side * 0.7, -1, 0.2))
		_:
			var limp: float = _d.limp
			var e := Vector3(0.05 + swing * lerpf(0.2 + 0.16 * absf(speed), 0.95, run), 0, side * (0.09 + _d.out + (1.0 - _w) * 0.015 * breath))
			var bend := 0.22 + _w * (0.15 + 0.2 * maxf(swing, 0.0)) + run * 1.15
			var genggam := _hand if i == 1 else _hand_ki
			if genggam and genggam.get_child_count() > 0:
				e.x = lerpf(0.12, e.x, 0.25)
				bend = 1.25
			if limp > 0.0:
				# Lengan daging menggapai ke depan, tidak berayun seperti orang.
				e = Vector3(0.45 + 0.35 * _w + _n(_time * 1.6 + i * 30.0) * 0.6, side * -0.1, side * 0.16)
				bend = 0.55 + _n(_time * 2.1 + i * 70.0) * 0.8
			if mode == A.TALK:
				_gesture(e, bend, i, side)
				return
			if _rev > 0.0:
				e = e.lerp(Vector3(0.75 + _n(_time * 2.0 + i * 40.0) * 0.7, side * -0.2, side * 0.45), _rev)
				bend = lerpf(bend, 0.7 + _n(_time * 2.6 + i * 20.0) * 0.9, _rev)
			if anim == A.ATTACK and (i == 1 or _d.two or _rev > 0.5 or mask & 8):
				e = e.lerp(Vector3(2.75, side * 0.1, side * 0.3), wind).lerp(Vector3(0.75, side * -0.45, side * -0.05), hit)
				bend = lerpf(lerpf(bend, 1.1, wind), 0.15, hit)
			_fk(i, e, maxf(bend, 0.05))


## Gestur bicara: tiap beberapa saat pindah ke bentuk tangan lain, plus ayunan kecil mengikuti ucapan.
func _gesture(e: Vector3, bend: float, i: int, side: float) -> void:
	if i == 0 or mask & 4:
		_gest_t -= _dt
		if _gest_t <= 0.0:
			_gest_t = randf_range(1.0, 2.4)
			_gest_to = randi() % 5
		for g in 4:
			_gest[g] = lerpf(_gest[g], 1.0 if _gest_to == g else 0.0, 1.0 - exp(-_dt * 6.0))
	var beat := _n(_time * 5.0 + i * 33.0)
	# 0 dua telapak terbuka, 1 tangan kanan menerangkan, 2 tangan ke dada, 3 menunjuk; 4 = santai.
	e = e.lerp(Vector3(0.45 + beat * 0.35, side * 0.25, side * 0.22), _gest[0])
	bend = lerpf(bend, 1.45 + beat * 0.5, _gest[0])
	if i == 1:
		e = e.lerp(Vector3(0.6 + beat * 0.45, 0.15, 0.18), _gest[1])
		bend = lerpf(bend, 1.75 + beat * 0.6, _gest[1])
		e = e.lerp(Vector3(0.45, 1.0, 0.25 + beat * 0.1), _gest[2])
		bend = lerpf(bend, 2.0, _gest[2])
		e = e.lerp(Vector3(1.25 + beat * 0.15, -0.1, 0.1), _gest[3])
		bend = lerpf(bend, 0.35, _gest[3])
	_fk(i, e, bend)


func _pose_spider(i: int, half: float, duty: float, wind: float, hit: float) -> void:
	# Badan terbalik membuat kiri dan kanan bertukar, jadi sisi diambil dari letak pivotnya sekarang.
	var pivot: Vector3 = (_torso_xf() if i < 2 else _hips.transform) * _up[i].position
	var side := signf(pivot.x)
	var t := _tread(_ph + (0.5 if i == 1 or i == 2 else 0.0), half, duty) * _w
	var at := Vector3(side * (0.4 if i < 2 else 0.42), 0.03 if i < 2 else ANKLE, -0.52 if i < 2 else 0.5) * _s
	at += Vector3(_n(_time * 2.0 + i * 25.0) * 0.03, t.y * 0.2 * _s, t.x)
	if i < 2 and anim == A.ATTACK:
		at = at.lerp(pivot + Vector3(side * 0.12, 0.45, -0.25), wind).lerp(pivot + Vector3(side * -0.05, -0.05, -0.75), hit)
	_ik(i, at, Vector3(side * 0.9, 1.6, 0.3 if i < 2 else 0.0))


func _fk(i: int, e: Vector3, bend: float) -> void:
	_apply(i, Basis.from_euler(e), bend if i < 2 else -bend)


func _ik(i: int, at: Vector3, pole: Vector3) -> void:
	_solve(i, at, pole)
	_apply(i, _sb, _sa if i < 2 else -_sa)


func _apply(i: int, b: Basis, bend: float) -> void:
	_up[i].quaternion = _up[i].quaternion.slerp(Quaternion(b.orthonormalized()), _k).normalized()
	_lo[i].quaternion = _lo[i].quaternion.slerp(Quaternion(Vector3.RIGHT, bend), _k).normalized()


## IK dua ruas di ruang tubuh. Hasil: _sb (putaran ruas atas) dan _sa (sudut tekuk). `pole` = arah siku/lutut.
func _solve(i: int, at: Vector3, pole: Vector3) -> void:
	var pxf := _torso_xf() if i < 2 else _hips.transform
	var d := pxf.affine_inverse() * at - _up[i].position
	var l1 := -_lo[i].position.y
	var l2: float = _d.l2[i] * _s * (1.0 + 0.5 * _rev if i < 2 else 1.0)
	var dist := clampf(d.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.998)
	var dir := d.normalized() if d.length_squared() > 0.0001 else Vector3.DOWN
	var p := pxf.basis.inverse() * pole
	p = p - dir * p.dot(dir)
	p = p.normalized() if p.length_squared() > 0.0001 else dir.cross(Vector3.RIGHT).normalized()
	var ca := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
	var u := (dir * ca + p * sqrt(1.0 - ca * ca)).normalized()
	var low := (dir * dist - u * l1).normalized()
	var z := (p - u * p.dot(u)).normalized() * (1.0 if i < 2 else -1.0)
	_sb = Basis((-u).cross(z), -u, z)
	_sa = acos(clampf(u.dot(low), -1.0, 1.0))


# ------------------------------------------------------------------ peniru

func reveal() -> void:
	if _revealed or _d.is_empty():
		return
	_revealed = true
	var key := _key + "r"
	if not _cache.has(key):
		_cache[key] = _make_split()
	var r: Dictionary = _cache[key]
	for c in _head.get_children():
		if c is MeshInstance3D:
			c.queue_free()
	_iris = null
	_lid = null
	_mouth = null
	_jerit = null
	for k: String in ["kiri", "kanan", "lidah"]:
		var mi := MeshInstance3D.new()
		mi.mesh = r[k]
		mi.position = r.pos * _s
		mi.scale = Vector3.ONE * _s
		_head.add_child(mi)
		_halves.append(mi)
	for i in 2:
		_up[i].get_child(0).mesh = r["up%d" % i]
		_lo[i].get_child(0).mesh = r["lo%d" % i]
		for a: Area3D in [_up[i], _lo[i]]:
			var c := _capsule(0.06, 0.45, _s)
			a.get_child(1).shape = c[0]
			a.get_child(1).position = c[1]
		_grow(i)
	if Gore.inst and is_inside_tree():
		Gore.inst.burst(part_pos(1), Vector3.UP, 45, blood)


## Lengan peniru memanjang 1,5x: ruas, sendi, tangan, dan hitbox ikut.
func _grow(i: int) -> void:
	var tw := create_tween() if is_inside_tree() else null
	var f := func(x: float) -> void:
		var l := 1.0 + 0.5 * x
		_lo[i].position.y = -_d.l1[i] * _s * l
		for a: Area3D in [_up[i], _lo[i]]:
			a.get_child(0).scale = Vector3(1.0 - 0.12 * x, l, 1.0 - 0.12 * x) * _s
		if i == 1:
			_hand.position.y = (-_d.l2[1] - 0.06) * _s * l
	if tw:
		tw.tween_method(f, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		f.call(1.0)


## Belah mesh kepala di bidang x=0, isi sisi dalamnya dengan daging dan gigi.
func _make_split() -> Dictionary:
	var hinge := Vector3(0, 0.05, 0.015)
	var out := {"pos": hinge}
	for sgn: float in [-1.0, 1.0]:
		var mb := MB.new(int(sgn) + 9)
		for part: Array in [[_d.head, Vector3.ZERO], _d.iris, _d.mouth]:
			var arr: Array = (part[0] as Mesh).surface_get_arrays(0)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var cs: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			for f in range(0, vs.size(), 3):
				var poly := PackedVector3Array()
				for e in 3:
					var a: Vector3 = vs[f + e] + part[1]
					var b: Vector3 = vs[f + (e + 1) % 3] + part[1]
					if a.x * sgn >= 0.0:
						poly.append(a)
					if (a.x * sgn >= 0.0) != (b.x * sgn >= 0.0):
						poly.append(a.lerp(b, a.x / (a.x - b.x)))
				var n := Plane(vs[f], vs[f + 1], vs[f + 2]).normal
				for e in range(1, poly.size() - 1):
					mb.tri(poly[0] - hinge, poly[e] - hinge, poly[e + 1] - hinge, cs[f], poly[0] - hinge - n)
		# Garis profil kepala dari dagu depan ke atas lalu turun lewat belakang.
		var prof := PackedVector2Array([Vector2(0.06, -0.075), Vector2(0.1, -0.095), Vector2(0.17, -0.09), Vector2(0.23, -0.092), Vector2(0.28, -0.05), Vector2(0.295, 0.01), Vector2(0.27, 0.075), Vector2(0.2, 0.1), Vector2(0.12, 0.09), Vector2(0.05, 0.05)])
		var core := Vector3(sgn * 0.05, 0.17, 0.0) - hinge
		for e in prof.size():
			var a := Vector3(sgn * 0.001, prof[e].x, prof[e].y) - hinge
			var j := (e + 1) % prof.size()
			var b := Vector3(sgn * 0.001, prof[j].x, prof[j].y) - hinge
			var am := a.lerp(core, 0.35) + Vector3(sgn * 0.015, 0, 0)
			var bm := b.lerp(core, 0.35) + Vector3(sgn * 0.015, 0, 0)
			var away := Vector3(sgn * 0.6, 0.12, 0)
			mb.quad(a, b, bm, am, Color(0.42, 0.05, 0.06), away)
			mb.tri(am, bm, core, Color(0.13, 0.01, 0.02), away)
			if e < 9:
				for u: float in [0.2, 0.7]:
					var p := a.lerp(b, u).lerp(core, 0.12)
					var d := (Vector3(-sgn, 0, 0) + (core - p).normalized() * 0.5).normalized()
					mb.cyl(Transform3D(Basis(Quaternion(Vector3.UP, d)), p), 0.0085, 0.0, 0.055 if e % 2 == 0 else 0.035, 4, TULANG)
		out["kiri" if sgn < 0.0 else "kanan"] = mb.mesh(MB.mat("basah"))
	var t := MB.new(4)
	t.tube(PackedVector3Array([Vector3(0, -0.02, 0), Vector3(0, 0.08, -0.01), Vector3(0.01, 0.18, -0.03), Vector3(-0.01, 0.27, -0.08), Vector3(0, 0.33, -0.15)]), PackedFloat32Array([0.036, 0.03, 0.024, 0.016, 0.004]), 6, Color(0.5, 0.08, 0.1))
	for i in 5:
		var a := TAU * i / 5.0
		t.tube(PackedVector3Array([Vector3(cos(a) * 0.02, 0, sin(a) * 0.02), Vector3(cos(a) * 0.05, 0.1, sin(a) * 0.05), Vector3(cos(a) * 0.03, 0.17, sin(a) * 0.06)]), PackedFloat32Array([0.01, 0.007, 0.002]), 4, Color(0.3, 0.02, 0.04))
	out["lidah"] = t.mesh(MB.mat("basah"))
	# Lengan yang memanjang: kulit robek memperlihatkan daging, jari jadi cakar.
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for i in 2:
		var skin: Color = _d.kulit
		var u := MB.new(20 + i)
		var kain: Color = _d.baju
		_meat_limb(u, r, _d.l1[i], 0.052, 0.036, skin, -0.05)
		_loft(u, [[0.034, 0.03, 0.036, 0, 0, kain], [0.018, 0.052, 0.056, 0, 0, kain], [-0.04, 0.06, 0.066, 0, 0, kain], [-0.1, 0.063, 0.068, 0, 0, kain.darkened(0.3)]], 8, func(e: int, k: int) -> bool: return e == 2 and k % 3 == 0)
		out["up%d" % i] = u.mesh(MB.mat("basah"))
		var l := MB.new(30 + i)
		_meat_limb(l, r, _d.l2[i], 0.038, 0.023, skin, -0.12)
		_claw(l, Vector3(0, -_d.l2[i], 0), skin.darkened(0.3), 0.15)
		out["lo%d" % i] = l.mesh(MB.mat("basah"))
	return out


# ------------------------------------------------------------------ perkakas mesh

static func _ring(y: float, rx: float, rz: float, ox: float, oz: float, sides: int) -> PackedVector3Array:
	var r := PackedVector3Array()
	for k in sides:
		var a := TAU * k / sides
		r.append(Vector3(sin(a) * rx + ox, y, -cos(a) * rz + oz))
	return r


## Kulit di antara cincin titik. Titik ke-0 tiap cincin = depan (-Z), berputar ke kanan (+X).
## `skip.call(i, k)` melubangi muka; `alt` merembes ke warna dasar di tempat noise melewati `thr`.
static func _skin(mb: MB, rings: Array, cols: Array, skip := Callable(), alt := Color.BLACK, thr := 9.0) -> void:
	var mids: Array[Vector3] = []
	for r: PackedVector3Array in rings:
		var m := Vector3.ZERO
		for p in r:
			m += p
		mids.append(m / r.size())
	var n: int = rings[0].size()
	for i in rings.size() - 1:
		var a: PackedVector3Array = rings[i]
		var b: PackedVector3Array = rings[i + 1]
		for k in n:
			if skip.is_valid() and skip.call(i, k):
				continue
			var j := (k + 1) % n
			var mulai := mb._v.size()
			mb.quad(a[k], a[j], b[j], b[k], cols[i], (mids[i] + mids[i + 1]) * 0.5)
			if thr < 5.0:
				# Diwarnai per titik, bukan per muka, supaya luka tidak jadi pola kotak-kotak.
				for q in range(mulai, mb._v.size()):
					mb._c[q] = mb._c[q].lerp(alt, smoothstep(thr - 0.1, thr + 0.1, _nz.get_noise_3dv(mb._v[q] * 230.0)))
	if skip.is_valid():
		return
	for e: int in [0, rings.size() - 1]:
		var r: PackedVector3Array = rings[e]
		for k in n:
			mb.tri(mids[e], r[k], r[(k + 1) % n], cols[mini(e, cols.size() - 1)], mids[1 if e == 0 else e - 1])


## Baris: [y, rx, rz, ox, oz, warna].
static func _loft(mb: MB, rows: Array, sides: int, skip := Callable(), alt := Color.BLACK, thr := 9.0) -> void:
	var rings := []
	var cols := []
	for r: Array in rows:
		rings.append(_ring(r[0], r[1], r[2], r[3], r[4], sides))
		cols.append(r[5])
	_skin(mb, rings, cols, skip, alt, thr)


## Segi-n pipih menghadap -Z lokal.
static func _disc(mb: MB, xf: Transform3D, rx: float, ry: float, n: int, col: Color) -> void:
	for k in n:
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		mb.tri(xf.origin, xf * Vector3(cos(a) * rx, sin(a) * ry, 0), xf * Vector3(cos(b) * rx, sin(b) * ry, 0), col, xf * Vector3(0, 0, 1))


static func _at(p: Vector3, e := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(e), p)


static func _capsule(r: float, l: float, s: float) -> Array:
	var c := CapsuleShape3D.new()
	c.radius = r * s
	c.height = maxf(l * s, r * s * 2.0)
	return [c, Vector3(0, -l * 0.5 * s + r * 0.4 * s, 0)]


static func _boxed(size: Vector3, at: Vector3, s: float) -> Array:
	var b := BoxShape3D.new()
	b.size = size * s
	return [b, at * s]


static func _claw(mb: MB, w: Vector3, col: Color, length: float) -> void:
	mb.box(_at(w + Vector3(0, -0.03, 0)), Vector3(0.035, 0.08, 0.075), col, 0.8)
	for f in 4:
		var z := -0.03 + f * 0.02
		var a := w + Vector3(0, -0.06, z)
		var b := a + Vector3(0.012, -length * 0.55, z * 0.9)
		mb.tube(PackedVector3Array([a, b]), PackedFloat32Array([0.011, 0.008]), 4, col)
		mb.cyl(Transform3D(Basis(Quaternion(Vector3.UP, Vector3(-0.35, -1, z * 3.0).normalized())), b), 0.008, 0.0, length * 0.6, 4, TULANG.darkened(0.45))


## Puntung: cincin kulit robek, daging, sumsum putih menonjol. Jari-jari 1, menghadap +Y.
static func _cap_mesh(col: Color) -> Mesh:
	var key := "cap" + col.to_html()
	if _cache.has(key):
		return _cache[key]
	var mb := MB.new(77)
	var meat := col.lerp(Color(0.55, 0.07, 0.07), 0.55)
	mb.blob(_at(Vector3(0, -0.05, 0)), Vector3(0.98, 0.42, 0.98), meat, 0.5)
	mb.cyl(_at(Vector3(0.05, 0, 0.05), Vector3(0.12, 0, -0.1)), 0.34, 0.3, 0.85, 6, TULANG)
	mb.cyl(_at(Vector3(-0.04, 0.8, 0.13), Vector3(0.12, 0, -0.1)), 0.18, 0.1, 0.1, 5, Color(0.4, 0.05, 0.05))
	for i in 9:
		var a := TAU * i / 9.0
		var d := Vector3(cos(a), 0, sin(a))
		var up := 0.25 + 0.55 * absf(sin(i * 2.7))
		mb.tri(d.rotated(Vector3.UP, -0.32) * 0.95, d.rotated(Vector3.UP, 0.32) * 0.95, d * 1.08 + Vector3(0, up, 0), meat.darkened(0.3), Vector3.ZERO)
		mb.tri(d.rotated(Vector3.UP, -0.32) * 0.95, d.rotated(Vector3.UP, 0.32) * 0.95, d * 1.08 + Vector3(0, up, 0), meat.lightened(0.1), d * 3.0)
	for i in 4:
		var a := 0.6 + TAU * i / 4.0
		var d := Vector3(cos(a), 0, sin(a)) * 0.55
		mb.tube(PackedVector3Array([d, d * 1.2 + Vector3(0, 0.45, 0), d * 1.7 + Vector3(0, 0.6 + 0.3 * sin(i * 3.0), 0)]), PackedFloat32Array([0.14, 0.1, 0.03]), 4, meat.darkened(0.45))
	_cache[key] = mb.mesh(MB.mat("basah"))
	return _cache[key]


static func _static_init() -> void:
	_nz = FastNoiseLite.new()
	_nz.seed = 7
	_nz.frequency = 0.05


# ------------------------------------------------------------------ orang

static func _make_orang(look: Dictionary, sd: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = sd * 7919 + 13
	var skin: Color = look.get("kulit", Color(0.7, 0.5, 0.37))
	var baju: Color = look.get("baju", Color(0.4, 0.4, 0.45))
	var celana: Color = look.get("celana", Color(0.16, 0.18, 0.25))
	var rambut: Color = look.get("rambut", Color(0.05, 0.04, 0.04))
	var gaya: String = look.get("gaya", "pendek")
	var jaket: bool = look.get("jaket", false)
	var slim := gaya == "panjang" or gaya == "kuncir"
	var tua := rambut.get_luminance() > 0.35
	var w := 0.9 if slim else r.randf_range(0.97, 1.06)
	var kering := MB.mat("kering")
	var d := {
		"s": r.randf_range(0.94, 0.98) if slim else r.randf_range(0.98, 1.04), "hip": 0.889, "neck": Vector3(0, 0.525, 0.005),
		"sh": Vector3(0.186 * w, 0.462, 0.005), "pel": Vector3(0.082, 0.0, 0.0), "l1": [0.27, 0.27, 0.41, 0.41], "l2": [0.25, 0.25, 0.4, 0.4],
		"r": [0.05, 0.052, 0.078], "lean": -0.02, "limp": 0.0, "out": 0.03, "two": 0, "atk": 0.6, "kulit": skin, "baju": baju,
	}
	var s: float = d.s

	# Badan: panggul celana, sabuk, kaus; jaket jadi lapisan kedua yang terbuka di depan.
	var kaus := baju if not jaket else Color(0.72, 0.7, 0.64).lerp(baju, 0.15)
	var waist := 0.118 if slim else 0.142
	var hips := 0.152 if slim else 0.15
	var aksen := kaus.lightened(0.35) if kaus.get_luminance() < 0.35 else kaus.darkened(0.45)
	var pita := kaus if jaket or r.randf() < 0.45 else aksen
	var mb := MB.new(sd)
	_loft(mb, [
		[-0.085, 0.085, 0.075, 0, 0, celana], [-0.045, hips * 0.97, 0.108, 0, 0.004, celana], [0.03, hips, 0.11, 0, 0.004, celana],
		[0.085, waist * 1.06, 0.096, 0, 0, celana.darkened(0.55)], [0.108, waist * 1.06, 0.096, 0, 0, kaus],
		[0.112, waist * 1.12, 0.104, 0, 0, kaus], [0.2, waist, 0.092, 0, 0, kaus],
		[0.3, 0.152 * w, 0.108 + (0.012 if slim else 0.0), 0, -0.004 if slim else 0.0, pita], [0.365, 0.168 * w, 0.112, 0, 0, kaus],
		[0.445, 0.18 * w, 0.098, 0, 0.004, kaus], [0.482, 0.15 * w, 0.082, 0, 0.007, kaus], [0.52, 0.066, 0.062, 0, 0.006, aksen], [0.53, 0.06, 0.056, 0, 0.006, skin],
	], 12)
	mb.box(_at(Vector3(0, 0.096, -0.1)), Vector3(0.035, 0.026, 0.012), Color(0.6, 0.55, 0.4))
	if jaket:
		var buka := func(_i: int, k: int) -> bool: return k == 0 or k == 11
		var tepi := baju.darkened(0.4)
		var lapis := [
			[0.02, hips * 1.1, 0.128, 0, 0.004, tepi], [0.055, hips * 1.12, 0.13, 0, 0.004, baju], [0.13, waist * 1.24, 0.118, 0, 0, baju],
			[0.3, 0.168 * w, 0.126, 0, 0, baju], [0.4, 0.186 * w, 0.124, 0, 0.002, baju], [0.455, 0.192 * w, 0.106, 0, 0.005, baju], [0.49, 0.155 * w, 0.092, 0, 0.009, baju],
			[0.505, 0.115 * w, 0.086, 0, 0.012, tepi], [0.555, 0.088, 0.09, 0, 0.018, tepi],
		]
		_loft(mb, lapis, 12, buka)
		# Sisi dalam jaket di dekat bukaan, kalau tidak ia bolong dilihat dari samping.
		for i in lapis.size() - 1:
			var a := _ring(lapis[i][0], lapis[i][1], lapis[i][2], 0, lapis[i][4], 12)
			var b := _ring(lapis[i + 1][0], lapis[i + 1][1], lapis[i + 1][2], 0, lapis[i + 1][4], 12)
			for k: int in [1, 2, 9, 10]:
				mb.quad(a[k], a[k + 1], b[k + 1], b[k], tepi, a[k] * Vector3(6, 1, 6))
		# Ritsleting dan saku.
		for x: float in [-1.0, 1.0]:
			var rits := PackedVector3Array()
			for q: Array in lapis.slice(0, 7):
				rits.append(Vector3(x * 0.5 * q[1], q[0], -0.866 * q[2] + q[4]))
			mb.tube(rits, PackedFloat32Array([0.008, 0.008, 0.008, 0.008, 0.008, 0.008, 0.008]), 4, tepi)
			mb.box(_at(Vector3(x * 0.115, 0.13, -0.09), Vector3(0, x * -0.75, 0)), Vector3(0.07, 0.012, 0.02), tepi)
		if not slim:
			mb.blob(_at(Vector3(0, 0.49, 0.105), Vector3(0.3, 0, 0)), Vector3(0.11, 0.075, 0.05), baju.darkened(0.12), 0.1)
	elif not slim and pita == kaus:
		mb.box(_at(Vector3(-0.075, 0.355, -0.102), Vector3(0, 0.28, 0)), Vector3(0.062, 0.062, 0.014), kaus.darkened(0.25))
	d["torso"] = mb.mesh(kering)
	d["c_torso"] = _boxed(Vector3(0.34 * w, 0.58, 0.24), Vector3(0, 0.23, 0), s)

	_orang_head(d, sd, r, skin, rambut, gaya, slim, tua, s)

	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var u := MB.new(sd + 40 + i)
		var l := MB.new(sd + 50 + i)
		if i < 2:
			var kain := baju
			var k := 1.12 if jaket else 1.0
			if jaket:
				_loft(u, [[0.034, 0.03, 0.036, -side * 0.024, 0, kain], [0.018, 0.05 * k, 0.054 * k, -side * 0.012, 0, kain], [-0.025, 0.055 * k, 0.062 * k, 0, 0, kain], [-0.14, 0.05 * k, 0.055 * k, 0, 0, kain], [-0.28, 0.044 * k, 0.047 * k, 0, 0, kain]], 8)
				_loft(l, [[0.03, 0.036, 0.038, 0, 0, kain], [0.01, 0.048, 0.052, 0, 0, kain], [-0.09, 0.047, 0.05, 0, 0, kain], [-0.2, 0.04, 0.042, 0, 0, kain.darkened(0.4)], [-0.232, 0.038, 0.04, 0, 0, kain.darkened(0.4)], [-0.234, 0.026, 0.029, 0, 0, skin], [-0.25, 0.024, 0.028, 0, 0, skin]], 8)
			else:
				var b := 0.86 if slim else 1.0
				_loft(u, [[0.032, 0.028, 0.034, -side * 0.026, 0, kain], [0.016, 0.048 * b, 0.053 * b, -side * 0.014, 0, kain], [-0.028, 0.056 * b, 0.062 * b, 0, 0, kain], [-0.15, 0.054 * b, 0.058 * b, 0, 0, kain], [-0.152, 0.043 * b, 0.047 * b, 0, 0, skin], [-0.28, 0.037 * b, 0.039 * b, 0, 0, skin]], 8)
				_loft(l, [[0.03, 0.028, 0.03, 0, 0, skin], [0.0, 0.038 * b, 0.041 * b, 0, 0, skin], [-0.07, 0.038 * b, 0.043 * b, 0, 0, skin], [-0.2, 0.026, 0.029, 0, 0, skin], [-0.25, 0.022, 0.028, 0, 0, skin]], 8)
				if i == 0 and r.randf() < 0.6:
					_loft(l, [[-0.205, 0.03, 0.034, 0, 0, Color(0.08, 0.08, 0.09)], [-0.23, 0.029, 0.033, 0, 0, Color(0.08, 0.08, 0.09)]], 8)
			_orang_hand(l, skin, side)
			d["c_up%d" % i] = _capsule(0.062, 0.31, s)
			d["c_lo%d" % i] = _capsule(0.052, 0.36, s)
		else:
			var b := 0.95 if slim else 1.0
			var sepatu: Color = [Color(0.13, 0.12, 0.13), Color(0.5, 0.48, 0.44), Color(0.3, 0.17, 0.1), Color(0.16, 0.2, 0.3)][posmod(sd, 4)]
			_loft(u, [[0.05, 0.05, 0.06, -side * 0.01, 0.0, celana], [0.02, 0.076 * b, 0.09, 0, 0.004, celana], [-0.06, 0.08 * b, 0.09 * b, 0, 0.002, celana], [-0.24, 0.066 * b, 0.072 * b, 0, 0, celana], [-0.42, 0.053, 0.057, 0, 0, celana]], 8)
			_loft(l, [[0.035, 0.044, 0.046, 0, 0, celana], [0.0, 0.053, 0.06, 0, -0.002, celana], [-0.12, 0.052 * b, 0.06 * b, 0, 0.008, celana], [-0.33, 0.046, 0.052, 0, 0.004, celana.darkened(0.15)], [-0.362, 0.049, 0.056, 0, 0.002, celana.darkened(0.3)]], 8)
			# Sepatu: sol, badan, lidah, tali.
			_loft(l, [[-0.475, 0.042, 0.128, 0, -0.045, Color(0.7, 0.68, 0.62)], [-0.452, 0.045, 0.132, 0, -0.045, Color(0.7, 0.68, 0.62)], [-0.45, 0.043, 0.127, 0, -0.045, sepatu], [-0.42, 0.041, 0.108, 0, -0.035, sepatu], [-0.395, 0.037, 0.07, 0, -0.008, sepatu], [-0.35, 0.038, 0.045, 0, 0.004, sepatu]], 10)
			for t in 3:
				l.box(_at(Vector3(0, -0.402 - t * 0.012, -0.066 - t * 0.026), Vector3(-0.5, 0, 0)), Vector3(0.05, 0.007, 0.012), Color(0.8, 0.78, 0.74))
			d["c_up%d" % i] = _capsule(0.085, 0.47, s)
			d["c_lo%d" % i] = _capsule(0.066, 0.5, s)
		d["up%d" % i] = u.mesh(kering)
		d["lo%d" % i] = l.mesh(kering)
	return d


## Tangan rileks: telapak menghadap paha, ibu jari di depan.
static func _orang_hand(l: MB, skin: Color, side: float) -> void:
	l.box(_at(Vector3(0, -0.282, -0.002), Vector3(0, 0, side * -0.06)), Vector3(0.028, 0.075, 0.066), skin, 0.86)
	for f in 4:
		var z := -0.027 + f * 0.0178
		var n := [0.05, 0.058, 0.054, 0.042][f] as float
		l.box(_at(Vector3(-side * 0.004, -0.318 - n * 0.42, z), Vector3(0, 0, side * -0.22)), Vector3(0.017, n, 0.0155), skin, 1.15)
		l.box(_at(Vector3(-side * 0.016, -0.318 - n * 1.12, z), Vector3(0, 0, side * -0.65)), Vector3(0.015, n * 0.72, 0.0145), skin, 1.15)
	l.box(_at(Vector3(-side * 0.008, -0.29, -0.043), Vector3(-0.55, 0, side * -0.15)), Vector3(0.018, 0.058, 0.018), skin, 1.3)


static func _orang_head(d: Dictionary, sd: int, r: RandomNumberGenerator, skin: Color, rambut: Color, gaya: String, slim: bool, tua: bool, s: float) -> void:
	var mb := MB.new(sd + 5)
	var jaw := 0.92 if slim else r.randf_range(0.98, 1.1)
	_loft(mb, [[-0.03, 0.054, 0.056, 0, 0.008, skin.darkened(0.1)], [0.02, 0.043 if slim else 0.05, 0.05, 0, 0.008, skin.darkened(0.1)], [0.09, 0.043 if slim else 0.05, 0.05, 0, 0.012, skin.darkened(0.14)]], 8)
	var rows := [
		[0.056, 0.026 * jaw, 0.034, -0.046], [0.068, 0.05 * jaw, 0.07, -0.022], [0.098, 0.066 * jaw, 0.088, -0.007], [0.134, 0.075, 0.093, -0.001],
		[0.168, 0.077, 0.093, 0.002], [0.198, 0.08, 0.098, 0.002], [0.24, 0.078, 0.096, 0.004], [0.273, 0.058, 0.074, 0.006], [0.29, 0.022, 0.03, 0.008]]
	var rings := []
	var cols := []
	for q: Array in rows:
		rings.append(_ring(q[0], q[1], q[2], 0, q[3], 12))
		cols.append(skin)
	# Rongga mata masuk, alis dan tulang pipi keluar.
	for k: int in [1, 11]:
		rings[4][k] += Vector3(0, 0, 0.007)
		rings[5][k] += Vector3(0, 0, -0.004)
		rings[3][k] += Vector3(signf(rings[3][k].x) * 0.004, 0, -0.003)
	rings[0][0] += Vector3(0, 0, -0.004)
	cols[0] = skin.darkened(0.06)
	_skin(mb, rings, cols)

	# Hidung.
	var nl := r.randf_range(0.02, 0.028) * (0.85 if slim else 1.0)
	var nw := r.randf_range(0.013, 0.018)
	var nc := Vector3(0, 0.145, -0.07)
	var a := Vector3(0, 0.178, -0.092)
	var tip := Vector3(0, 0.137, -0.094 - nl)
	var kiri := Vector3(-nw, 0.128, -0.09)
	var kanan := Vector3(nw, 0.128, -0.09)
	var hid := skin.lightened(0.04)
	mb.tri(a, tip, kiri, hid, nc)
	mb.tri(a, tip, kanan, hid, nc)
	mb.tri(tip, kiri, kanan, skin.darkened(0.35), nc)

	var ey := 0.166
	var ex := r.randf_range(0.0315, 0.0345)
	var tilt := r.randf_range(-0.05, 0.12)
	var iris := MB.new(sd + 6)
	var lid := MB.new(sd + 7)
	var alis := rambut.lightened(0.05) if not tua else rambut.darkened(0.15)
	for side: float in [-1.0, 1.0]:
		var yaw := side * -0.3
		_disc(mb, _at(Vector3(side * ex, ey, -0.0925), Vector3(0, yaw, 0)), 0.0165, 0.0085, 8, Color(0.93, 0.91, 0.86))
		# Garis bulu mata memberi bentuk mata yang terbaca dari jauh.
		mb.box(_at(Vector3(side * ex, ey + 0.0085, -0.094), Vector3(0, yaw, side * -0.08)), Vector3(0.036, 0.0045 if slim else 0.0032, 0.006), Color(0.05, 0.035, 0.03))
		mb.box(_at(Vector3(side * ex, ey - 0.0095, -0.0915), Vector3(0, yaw, 0)), Vector3(0.03, 0.003, 0.004), skin.darkened(0.3))
		mb.box(_at(Vector3(side * (ex + 0.002), ey + 0.026, -0.098), Vector3(0, yaw, side * -tilt)), Vector3(0.037, 0.0055 if slim else 0.0085, 0.008), alis)
		mb.box(_at(Vector3(side * 0.079, 0.155, 0.008), Vector3(0, side * 0.35, side * -0.1)), Vector3(0.014, 0.046, 0.028), skin.darkened(0.04), 1.2)
		var f := _at(Vector3(side * ex, 0, 0), Vector3(0, yaw, 0))
		_disc(iris, f * _at(Vector3(0, 0, -0.0005)), 0.0078, 0.0078, 7, Color(0.17, 0.09, 0.05))
		_disc(iris, f * _at(Vector3(0, 0, -0.0011)), 0.0042, 0.0042, 6, Color(0.01, 0.01, 0.01))
		_disc(iris, f * _at(Vector3(0.0028, 0.003, -0.0017)), 0.0016, 0.0016, 4, Color(1, 1, 1))
		_disc(lid, f * _at(Vector3(0, -0.0095, 0)), 0.019, 0.0105, 8, skin.darkened(0.12))
		lid.box(f * _at(Vector3(0, -0.019, -0.0005)), Vector3(0.034, 0.0025, 0.003), Color(0.05, 0.035, 0.03))
	d["iris"] = [iris.mesh(MB.mat("basah")), Vector3(0, ey, -0.0938)]
	d["lid"] = [lid.mesh(MB.mat("kering")), Vector3(0, ey + 0.0095, -0.0965)]

	# Bibir atas diam di kepala; rongga + bibir bawah ada di node mulut yang membuka-tutup.
	var bibir := skin.lerp(Color(0.62, 0.22, 0.2) if slim else Color(0.45, 0.2, 0.17), 0.45)
	mb.box(_at(Vector3(0, 0.1045, -0.094)), Vector3(0.042, 0.0055, 0.01), bibir)
	mb.box(_at(Vector3(0, 0.1015, -0.0935)), Vector3(0.044, 0.002, 0.0095), Color(0.12, 0.03, 0.03))
	var mulut := MB.new(sd + 8)
	mulut.box(_at(Vector3(0, -0.011, 0)), Vector3(0.036, 0.022, 0.006), Color(0.1, 0.015, 0.02))
	mulut.box(_at(Vector3(0, -0.003, -0.0015)), Vector3(0.028, 0.006, 0.006), Color(0.85, 0.82, 0.74))
	mulut.box(_at(Vector3(0, -0.026, 0)), Vector3(0.036, 0.026, 0.009), bibir)
	d["mouth"] = [mulut.mesh(MB.mat("kering")), Vector3(0, 0.1012, -0.0935)]

	# Wajah jumpscare: rahangnya turun, mulutnya hitam menganga, matanya tinggal rongga dengan setitik cahaya.
	var j := MB.new(sd + 9)
	_disc(j, _at(Vector3(0, 0.062, -0.0975), Vector3.ZERO), 0.042, 0.056, 12, skin.lightened(0.25))
	_disc(j, _at(Vector3(0, 0.064, -0.0985), Vector3.ZERO), 0.033, 0.048, 12, Color(0.22, 0.03, 0.03))
	_disc(j, _at(Vector3(0, 0.064, -0.0995), Vector3.ZERO), 0.028, 0.043, 12, Color(0.008, 0.0, 0.0))
	for i in 6:
		var gx := -0.0175 + i * 0.007
		var gy := sqrt(1.0 - pow(gx / 0.028, 2.0)) * 0.043
		j.box(_at(Vector3(gx, 0.064 + gy - 0.004, -0.1005), Vector3(0, 0, r.randf_range(-0.2, 0.2))), Vector3(0.0055, 0.011, 0.002), Color(0.62, 0.56, 0.42))
		j.box(_at(Vector3(gx, 0.064 - gy + 0.003, -0.1005), Vector3(0, 0, r.randf_range(-0.2, 0.2))), Vector3(0.0055, 0.008, 0.002), Color(0.55, 0.48, 0.36))
	for side: float in [-1.0, 1.0]:
		var m := _at(Vector3(side * ex, ey, -0.0985), Vector3(0, side * -0.3, 0))
		_disc(j, m, 0.0245, 0.023, 10, Color(0.1, 0.03, 0.03))
		_disc(j, m * _at(Vector3(0, 0, -0.0008), Vector3.ZERO), 0.02, 0.0185, 10, Color(0.01, 0.0, 0.0))
		_disc(j, m * _at(Vector3(0, 0, -0.0016), Vector3.ZERO), 0.0032, 0.0032, 6, Color(0.95, 0.93, 0.85))
	d["jerit"] = [j.mesh(MB.mat("nyala")), Vector3.ZERO]    # tanpa bayangan: rongganya harus hitam walau disorot

	_orang_hair(mb, r, skin, rambut, gaya, tua)
	d["head"] = mb.mesh(MB.mat("kering"))
	var c := CapsuleShape3D.new()
	c.radius = 0.1 * s
	c.height = 0.27 * s
	d["c_head"] = [c, Vector3(0, 0.165, 0) * s]


static func _orang_hair(mb: MB, r: RandomNumberGenerator, skin: Color, rambut: Color, gaya: String, tua: bool) -> void:
	if gaya == "botak":
		if tua:
			_loft(mb, [[0.11, 0.076, 0.098, 0, 0.008, rambut], [0.16, 0.084, 0.104, 0, 0.007, rambut], [0.205, 0.086, 0.106, 0, 0.007, rambut], [0.215, 0.076, 0.094, 0, 0.007, rambut]], 12, func(_i: int, k: int) -> bool: return k < 3 or k > 8)
			for x: float in [-1.0, 1.0]:
				mb.box(_at(Vector3(x * 0.014, 0.113, -0.1), Vector3(0, x * -0.25, x * -0.22)), Vector3(0.032, 0.012, 0.012), rambut)
		else:
			# Bayangan rambut cukur.
			_loft(mb, [[0.2, 0.0815, 0.0995, 0, 0.003, skin.darkened(0.3)], [0.242, 0.0795, 0.0975, 0, 0.0045, skin.darkened(0.3)], [0.275, 0.0595, 0.0755, 0, 0.0065, skin.darkened(0.3)], [0.2915, 0.02, 0.03, 0, 0.008, skin.darkened(0.3)]], 12, func(i: int, k: int) -> bool: return i == 0 and (k < 2 or k > 9))
			for x: float in [-1.0, 1.0]:
				mb.box(_at(Vector3(x * 0.012, 0.114, -0.0985), Vector3(0, x * -0.2, x * -0.1)), Vector3(0.026, 0.008, 0.008), rambut)
			mb.box(_at(Vector3(0, 0.066, -0.083), Vector3(0.35, 0, 0)), Vector3(0.036, 0.022, 0.012), rambut)
		return
	var tebal := 0.011 if gaya == "kuncir" else 0.017
	var tepi := func(i: int, k: int) -> bool:
		if k == 0 or k == 1 or k == 10 or k == 11:
			return i < 4
		return i < 2 if k == 2 or k == 9 else false
	_loft(mb, [
		[0.075, 0.06, 0.07, 0, 0.026, rambut], [0.11, 0.073 + tebal, 0.088 + tebal, 0, 0.008, rambut], [0.15, 0.077 + tebal, 0.092 + tebal, 0, 0.006, rambut],
		[0.19, 0.08 + tebal, 0.097 + tebal, 0, 0.004, rambut], [0.222, 0.081 + tebal, 0.098 + tebal, 0, 0.003, rambut], [0.262, 0.074 + tebal, 0.09 + tebal, 0, 0.004, rambut],
		[0.296, 0.05 + tebal, 0.062 + tebal, 0, 0.006, rambut], [0.312, 0.018, 0.024, 0, 0.008, rambut]], 12, tepi)
	# Tutup atas + dahi supaya kulit rambut tidak bolong.
	_loft(mb, [[0.309, 0.022, 0.03, 0, 0.008, rambut], [0.314, 0.005, 0.006, 0, 0.008, rambut]], 6)
	match gaya:
		"panjang":
			for x: float in [-1.0, 1.0]:
				mb.box(_at(Vector3(x * 0.036, 0.232, -0.1), Vector3(-0.1, x * -0.35, x * 0.5)), Vector3(0.075, 0.03, 0.014), rambut)
				_loft(mb, [[-0.1, 0.012, 0.018, x * 0.088, -0.03, rambut], [0.0, 0.02, 0.034, x * 0.09, -0.028, rambut], [0.12, 0.018, 0.036, x * 0.09, -0.026, rambut], [0.225, 0.014, 0.04, x * 0.08, -0.03, rambut]], 6)
			_loft(mb, [[-0.2, 0.05, 0.02, 0, 0.105, rambut], [-0.13, 0.09, 0.034, 0, 0.1, rambut], [0.0, 0.095, 0.045, 0, 0.075, rambut], [0.12, 0.095, 0.055, 0, 0.062, rambut], [0.23, 0.085, 0.055, 0, 0.058, rambut]], 9)
		"kuncir":
			for x: float in [-1.0, 1.0]:
				mb.box(_at(Vector3(x * 0.038, 0.228, -0.1), Vector3(-0.1, x * -0.38, x * 0.52)), Vector3(0.078, 0.03, 0.014), rambut)
				# Anak rambut membingkai wajah sampai ke rahang.
				_loft(mb, [[0.015, 0.004, 0.006, x * 0.074, -0.066, rambut], [0.08, 0.011, 0.016, x * 0.083, -0.056, rambut], [0.15, 0.012, 0.02, x * 0.088, -0.05, rambut], [0.23, 0.012, 0.024, x * 0.08, -0.046, rambut]], 5)
			# Kuncir tersampir ke depan lewat bahu, jadi terlihat dari depan maupun belakang.
			mb.tube(PackedVector3Array([Vector3(0, 0.16, 0.085), Vector3(0.05, 0.13, 0.135), Vector3(0.115, 0.05, 0.1), Vector3(0.135, -0.02, 0.02), Vector3(0.118, -0.1, -0.09), Vector3(0.1, -0.2, -0.13), Vector3(0.095, -0.27, -0.128)]), PackedFloat32Array([0.026, 0.034, 0.036, 0.034, 0.032, 0.024, 0.004]), 7, rambut)
			mb.cyl(_at(Vector3(0.03, 0.145, 0.105), Vector3(1.2, 0.7, 0)), 0.036, 0.036, 0.02, 7, Color(0.7, 0.12, 0.14))
		_:
			for i in 6:
				var x := (i - 2.5) * 0.028
				mb.box(_at(Vector3(x, 0.246 + r.randf_range(-0.004, 0.006), -0.104 + absf(x) * 0.35), Vector3(-0.45, x * -5.0, r.randf_range(-0.5, 0.15))), Vector3(0.034, 0.042, 0.018), rambut, 1.2)
			for i in 5:
				mb.box(_at(Vector3(r.randf_range(-0.05, 0.05), 0.3, r.randf_range(-0.05, 0.06)), Vector3(r.randf_range(-0.6, 0.2), r.randf() * 3.0, r.randf_range(-0.4, 0.4))), Vector3(0.05, 0.028, 0.05), rambut, 0.5)


# ------------------------------------------------------------------ monster

## Anggota badan dari daging: cincin tak rata, kulit mengelupas, urat menempel.
static func _meat_limb(mb: MB, r: RandomNumberGenerator, length: float, r0: float, r1: float, skin: Color, thr: float, alt := DAGING) -> void:
	var rows := [[0.04, r0 * 0.6, r0 * 0.6, 0, 0, skin]]
	for i in 6:
		var u := i / 5.0
		var k := lerpf(r0, r1, u)
		rows.append([-length * u, k * r.randf_range(0.82, 1.25), k * r.randf_range(0.82, 1.25), r.randf_range(-0.008, 0.008), r.randf_range(-0.008, 0.008), skin])
	rows.append([-length - 0.03, r1 * 0.6, r1 * 0.6, 0, 0, skin])
	_loft(mb, rows, 7, Callable(), alt, thr)
	for i in 2:
		var a := r.randf() * TAU
		var p := PackedVector3Array()
		var q := PackedFloat32Array()
		for j in 5:
			var u := j / 4.0
			var k := lerpf(r0, r1, u) * 1.05
			p.append(Vector3(cos(a + u * 1.3) * k, -length * u, sin(a + u * 1.3) * k))
			q.append(0.007 + 0.005 * sin(u * PI))
		mb.tube(p, q, 4, alt.darkened(0.35))


static func _ribs(mb: MB, y0: float, y1: float, n: int, rx: float, rz: float, a0: float, a1: float) -> void:
	for i in n:
		var y := lerpf(y0, y1, i / float(n - 1))
		var k := 1.0 - 0.18 * absf(i / float(n - 1) - 0.4)
		var p := PackedVector3Array()
		for j in 6:
			var a := lerpf(a0, a1, j / 5.0)
			p.append(Vector3(sin(a) * rx * k, y - 0.025 * sin(j / 5.0 * PI) + 0.01 * j, -cos(a) * rz * k))
		mb.tube(p, PackedFloat32Array([0.004, 0.0095, 0.0105, 0.0105, 0.0095, 0.006]), 5, TULANG)


static func _teeth(mb: MB, c: Vector3, rx: float, rz: float, n: int, dir: float, h: float, r: RandomNumberGenerator) -> void:
	for i in n:
		var a := lerpf(-1.25, 1.25, i / float(n - 1))
		var p := c + Vector3(sin(a) * rx, 0, -cos(a) * rz)
		mb.cyl(_at(p, Vector3(r.randf_range(-0.25, 0.25) + (PI if dir < 0.0 else 0.0), 0, r.randf_range(-0.25, 0.25))), 0.0075, 0.0025, h * r.randf_range(0.6, 1.2), 4, TULANG.darkened(r.randf() * 0.35))


## Orang tenggelam: kulit pucat membengkak, sarung basah sampai betis, akar air tumbuh dari dadanya.
static func _make_apung(v: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = 500 + v * 31
	var skin: Color = [Color(0.52, 0.55, 0.50), Color(0.47, 0.51, 0.49), Color(0.56, 0.55, 0.47), Color(0.42, 0.46, 0.44), Color(0.53, 0.52, 0.49)][v]
	var lebam := Color(0.20, 0.25, 0.24)
	var akar := Color(0.24, 0.18, 0.12)
	var sarung: Color = [Color(0.30, 0.12, 0.12), Color(0.12, 0.20, 0.30), Color(0.16, 0.26, 0.17), Color(0.32, 0.24, 0.11), Color(0.24, 0.15, 0.28)][v]
	var basah := MB.mat("basah")
	var s := r.randf_range(0.99, 1.09)
	var long := v % 2
	var l1 := [0.27, 0.27, 0.4, 0.4]
	var l2 := [0.24, 0.24, 0.39, 0.39]
	l1[long] = 0.33
	l2[long] = 0.36
	var sg := -1.0 if long == 0 else 1.0
	var d := {"s": s, "hip": 0.86, "neck": Vector3(-sg * 0.045, 0.5, -0.045), "sh": Vector3(0.19, 0.44, 0.0), "pel": Vector3(0.085, 0, 0), "l1": l1, "l2": l2,
		"r": [0.058, 0.056, 0.078], "lean": -0.24, "limp": 1.0, "out": 0.0, "two": 1, "atk": 0.95, "jaw": true}

	var mb := MB.new(v + 60)
	# Perutnya kembung oleh air.
	_loft(mb, [
		[-0.09, 0.08, 0.075, 0, 0, skin], [-0.04, 0.145, 0.12, 0, -0.01, skin], [0.05, 0.168, 0.155, 0.005, -0.03, skin], [0.14, 0.165, 0.15, 0.01, -0.028, skin],
		[0.22, 0.148, 0.12, 0.01, -0.008, skin], [0.31, 0.16, 0.118, 0, 0.006, skin], [0.4, 0.176, 0.116, -sg * 0.01, 0.01, skin], [0.46, 0.152, 0.1, -sg * 0.02, 0.01, skin], [0.5, 0.07, 0.065, -sg * 0.04, -0.02, skin]], 11, Callable(), lebam, 0.05)
	# Luka tempat akar keluar, lalu akarnya melilit bahu.
	mb.blob(_at(Vector3(-sg * 0.06, 0.33, -0.098)), Vector3(0.062, 0.075, 0.036), Color(0.08, 0.05, 0.05), 0.2)
	_ribs(mb, 0.28, 0.38, 3, 0.158, 0.128, -sg * 0.22, -sg * 0.95)
	for i in 5:
		var a := r.randf_range(-0.7, 0.7)
		var tuju := Vector3(-sg * 0.06 + sin(a) * 0.2, 0.33 + r.randf_range(-0.22, 0.2), -0.16 + absf(sin(a)) * 0.1)
		mb.tube(PackedVector3Array([Vector3(-sg * 0.06, 0.33, -0.08), Vector3(-sg * 0.06 + sin(a) * 0.07, 0.335, -0.15), tuju, tuju + Vector3(sin(a) * 0.08, -0.1, 0.05)]), PackedFloat32Array([0.02, 0.015, 0.01, 0.003]), 5, akar)
	mb.tube(PackedVector3Array([Vector3(-sg * 0.08, 0.36, -0.12), Vector3(sg * 0.02, 0.45, -0.13), Vector3(sg * 0.14, 0.5, -0.03), Vector3(sg * 0.12, 0.44, 0.1), Vector3(0, 0.3, 0.14), Vector3(-sg * 0.1, 0.16, 0.12)]), PackedFloat32Array([0.018, 0.02, 0.019, 0.016, 0.012, 0.004]), 5, akar)
	# Sarung kotak-kotak, basah dan berat, robek di tepi bawahnya.
	var garis := sarung.lightened(0.28)
	var kain := []
	for q: Array in [[-0.56, 0.205, 0.2], [-0.45, 0.2, 0.19], [-0.43, 0.2, 0.19], [-0.33, 0.196, 0.182], [-0.31, 0.196, 0.182], [-0.2, 0.19, 0.172], [-0.18, 0.19, 0.172], [-0.07, 0.184, 0.162], [0.0, 0.182, 0.17], [0.045, 0.188, 0.178], [0.07, 0.165, 0.15]]:
		kain.append([q[0], q[1], q[2], 0, -0.012 + minf(0.0, q[0]) * 0.24, garis if kain.size() in [1, 3, 5] else sarung])
	_loft(mb, kain, 12, func(i: int, k: int) -> bool: return i == 0 and (k * 5 + v) % 4 == 0)
	mb.blob(_at(Vector3(sg * 0.05, 0.05, -0.19)), Vector3(0.05, 0.035, 0.03), sarung.lightened(0.1), 0.25)
	d["torso"] = mb.mesh(basah)
	d["c_torso"] = _boxed(Vector3(0.36, 0.58, 0.28), Vector3(0, 0.22, 0), s)

	_meat_head(d, v, r, skin, s, 1.0, lebam)
	for i in 4:
		var u := MB.new(v * 9 + 70 + i)
		var l := MB.new(v * 9 + 80 + i)
		if i < 2:
			_meat_limb(u, r, l1[i], 0.058, 0.044, skin, 0.02, lebam)
			_meat_limb(l, r, l2[i], 0.046, 0.032, skin, -0.02, lebam)
			_claw(l, Vector3(0, -l2[i], 0), skin.lerp(lebam, 0.35), 0.12 if i == long else 0.08)
			d["c_up%d" % i] = _capsule(0.066, l1[i] + 0.04, s)
			d["c_lo%d" % i] = _capsule(0.056, l2[i] + 0.12, s)
		else:
			_meat_limb(u, r, 0.4, 0.082, 0.056, skin, 0.05, lebam)
			_meat_limb(l, r, 0.37, 0.058, 0.038, skin, 0.0, lebam)
			_foot(l, skin.lerp(lebam, 0.3), 0.39)
			d["c_up%d" % i] = _capsule(0.09, 0.46, s)
			d["c_lo%d" % i] = _capsule(0.066, 0.49, s)
		d["up%d" % i] = u.mesh(basah)
		d["lo%d" % i] = l.mesh(basah)
	return d


static func _foot(l: MB, col: Color, ankle: float) -> void:
	_loft(l, [[-ankle - 0.073, 0.04, 0.11, 0, -0.045, col], [-ankle - 0.045, 0.043, 0.108, 0, -0.042, col], [-ankle - 0.015, 0.036, 0.062, 0, -0.012, col], [-ankle + 0.03, 0.034, 0.038, 0, 0, col]], 8)
	for t in 4:
		l.box(_at(Vector3(-0.027 + t * 0.018, -ankle - 0.06, -0.155 + absf(t - 1.0) * 0.008)), Vector3(0.015, 0.02, 0.034), col.darkened(0.15))


## Kepala gagal: satu mata melotot, satu rongga kosong, tanpa hidung, rahang bawah menggantung bergigi.
static func _meat_head(d: Dictionary, v: int, r: RandomNumberGenerator, skin: Color, s: float, long: float, alt := DAGING) -> void:
	var mb := MB.new(v + 65)
	var sg := -1.0 if v % 2 == 0 else 1.0
	_loft(mb, [[-0.05, 0.06, 0.06, 0, 0.01, alt], [0.02, 0.045, 0.048, 0, 0.012, alt.darkened(0.2)], [0.1, 0.046, 0.05, 0, 0.02, alt]], 7)
	var rings := []
	var cols := []
	for q: Array in [[0.088, 0.05, 0.062, 0.01], [0.108, 0.07, 0.092, -0.004], [0.14, 0.077, 0.096, -0.002], [0.172, 0.079, 0.094, 0.002], [0.21, 0.086, 0.102, 0.004], [0.255, 0.083, 0.1, 0.01], [0.288, 0.058, 0.074, 0.014], [0.302, 0.02, 0.03, 0.016]]:
		var ring := _ring(q[0] * long, q[1], q[2], 0, q[3], 11)
		for k in ring.size():
			ring[k] += Vector3(r.randf_range(-1, 1), r.randf_range(-0.6, 0.6), r.randf_range(-1, 1)) * 0.006
			if ring[k].x * sg > 0.02 and q[0] > 0.18:
				ring[k] += Vector3(sg * 0.02, 0.012, 0)
		rings.append(ring)
		cols.append(skin)
	_skin(mb, rings, cols, Callable(), alt, 0.0)
	var y := 0.178 * long
	mb.blob(_at(Vector3(-sg * 0.034, y, -0.088)), Vector3(0.022, 0.02, 0.012), Color(0.03, 0.0, 0.005), 0.1)
	mb.blob(_at(Vector3(sg * 0.034, y + 0.006, -0.082)), Vector3(0.029, 0.029, 0.024), DAGING.darkened(0.4), 0.25)
	mb.blob(_at(Vector3(sg * 0.034, y + 0.006, -0.093)), Vector3(0.021, 0.021, 0.019), Color(0.88, 0.84, 0.72), 0.02)
	for x: float in [-1.0, 1.0]:
		mb.box(_at(Vector3(x * 0.008, y - 0.038, -0.096), Vector3(0, 0, x * 0.25)), Vector3(0.007, 0.022, 0.008), Color(0.04, 0, 0.01))
	# Rongga mulut dan gigi atas.
	mb.blob(_at(Vector3(0, 0.098 * long, -0.045)), Vector3(0.056, 0.022, 0.055), Color(0.07, 0.0, 0.01), 0.1)
	_teeth(mb, Vector3(0, 0.112 * long, -0.012), 0.058, 0.082, 9, -1.0, 0.03, r)
	# Sisa rambut lepek.
	for i in 7:
		var a := r.randf_range(1.2, 5.0)
		var p := Vector3(sin(a) * 0.07, 0.27 * long, -cos(a) * 0.085 + 0.012)
		if long > 1.0:
			mb.tube(PackedVector3Array([p * Vector3(0.9, 0.97, 0.9), p + Vector3(sin(a) * 0.01, 0.05, 0.0), p + Vector3(-sin(a) * 0.01, 0.1 + r.randf() * 0.05, 0.02)]), PackedFloat32Array([0.009, 0.008, 0.002]), 3, Color(0.04, 0.03, 0.03))
			continue
		mb.tube(PackedVector3Array([p * Vector3(0.6, 1.05, 0.6), p + Vector3(sin(a) * 0.022, -0.05, -cos(a) * 0.022), p + Vector3(sin(a) * 0.025, -0.13 - r.randf() * 0.08, -cos(a) * 0.028)]), PackedFloat32Array([0.007, 0.008, 0.002]), 3, Color(0.04, 0.03, 0.03))
	d["head"] = mb.mesh(MB.mat("basah"))
	var iris := MB.new(3)
	_disc(iris, _at(Vector3(sg * 0.034, 0, 0)), 0.0085, 0.0085, 7, Color(0.35, 0.3, 0.12))
	_disc(iris, _at(Vector3(sg * 0.034, 0, -0.0008)), 0.0035, 0.0035, 6, Color(0, 0, 0))
	d["iris"] = [iris.mesh(MB.mat("basah")), Vector3(0, y + 0.006, -0.1128)]
	# Rahang: engsel di belakang, dekat telinga.
	var j := MB.new(v + 66)
	var jr := []
	for q: Array in [[-0.052, 0.03, 0.03, -0.075], [-0.04, 0.054, 0.062, -0.05], [-0.012, 0.064, 0.078, -0.03], [0.002, 0.06, 0.074, -0.028]]:
		jr.append(_ring(q[0], q[1], q[2], 0, q[3] - 0.01, 9))
	_skin(j, jr, [skin.darkened(0.1), skin, skin, Color(0.12, 0.01, 0.02)], Callable(), alt, 0.05)
	_teeth(j, Vector3(0, 0.0, -0.036), 0.054, 0.068, 9, 1.0, 0.028, r)
	j.tube(PackedVector3Array([Vector3(0, 0.006, -0.02), Vector3(0, 0.014, -0.08), Vector3(0.01, 0.006, -0.125), Vector3(0.014, -0.04, -0.14)]), PackedFloat32Array([0.018, 0.019, 0.015, 0.004]), 5, Color(0.5, 0.12, 0.14))
	d["mouth"] = [j.mesh(MB.mat("basah")), Vector3(0, 0.094 * long, 0.022)]
	var c := CapsuleShape3D.new()
	c.radius = 0.108 * s
	c.height = 0.29 * s
	d["c_head"] = [c, Vector3(0, 0.17, 0) * s]


static func _make_kepiting(v: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = 900 + v * 17
	var skin: Color = [Color(0.40, 0.43, 0.38), Color(0.45, 0.43, 0.36), Color(0.35, 0.38, 0.38)][v]
	var lebam := Color(0.16, 0.20, 0.18)
	var basah := MB.mat("basah")
	var s := r.randf_range(0.95, 1.05)
	var d := {"s": s, "hip": 0.4, "neck": Vector3(0, 0.49, 0.0), "sh": Vector3(0.145, 0.42, 0), "pel": Vector3(0.09, 0, 0), "l1": [0.36, 0.36, 0.42, 0.42], "l2": [0.38, 0.38, 0.42, 0.42],
		"r": [0.045, 0.042, 0.055], "lean": 0.0, "limp": 0.0, "out": 0.0, "two": 1, "atk": 0.7, "jaw": true}
	var mb := MB.new(v + 90)
	_loft(mb, [
		[-0.08, 0.05, 0.05, 0, 0, skin], [-0.04, 0.115, 0.08, 0, 0, skin], [0.03, 0.12, 0.078, 0, 0, skin], [0.11, 0.075, 0.05, 0, 0.012, skin], [0.19, 0.08, 0.056, 0, 0.012, skin],
		[0.27, 0.115, 0.085, 0, 0.004, skin], [0.37, 0.13, 0.09, 0, 0, skin], [0.44, 0.115, 0.075, 0, 0, skin], [0.49, 0.045, 0.045, 0, 0, skin]], 10, Callable(), lebam, 0.09)
	_ribs(mb, 0.2, 0.41, 6, 0.128, 0.1, 0.12, 1.9)
	_ribs(mb, 0.2, 0.41, 6, 0.128, 0.1, -0.12, -1.9)
	mb.box(_at(Vector3(0, 0.33, -0.094)), Vector3(0.018, 0.2, 0.012), TULANG)
	mb.blob(_at(Vector3(0, 0.14, -0.045)), Vector3(0.055, 0.075, 0.03), Color(0.2, 0.02, 0.025), 0.3)
	for x: float in [-1.0, 1.0]:
		mb.cyl(_at(Vector3(x * 0.06, 0.02, -0.055), Vector3(0.6, 0, x * -0.6)), 0.022, 0.008, 0.075, 5, TULANG.darkened(0.1))
	for i in 7:
		mb.blob(_at(Vector3(0, 0.02 + i * 0.07, 0.075 - 0.012 * absf(i - 4.0) + (0.0 if i > 2 else -0.012))), Vector3(0.013, 0.02, 0.028), TULANG, 0.1, 0)
	d["torso"] = mb.mesh(basah)
	d["c_torso"] = _boxed(Vector3(0.28, 0.58, 0.24), Vector3(0, 0.22, 0), s)
	_meat_head(d, v + 1, r, skin, s, 1.12, lebam)
	for i in 4:
		var u := MB.new(v * 9 + 100 + i)
		var l := MB.new(v * 9 + 110 + i)
		_meat_limb(u, r, d.l1[i], 0.045 if i < 2 else 0.054, 0.027 if i < 2 else 0.032, skin, 0.08, lebam)
		u.blob(_at(Vector3(0, -d.l1[i], 0)), Vector3(0.036, 0.036, 0.036), skin.darkened(0.15), 0.25, 0)
		_meat_limb(l, r, d.l2[i] - 0.02, 0.031, 0.019, skin, 0.03, lebam)
		if i < 2:
			_claw(l, Vector3(0, -d.l2[i] + 0.06, 0), skin.darkened(0.25), 0.13)
		else:
			_foot(l, skin.darkened(0.2), 0.42)
		d["c_up%d" % i] = _capsule(0.056, d.l1[i] + 0.04, s)
		d["c_lo%d" % i] = _capsule(0.05, d.l2[i] + 0.06, s)
		d["up%d" % i] = u.mesh(basah)
		d["lo%d" % i] = l.mesh(basah)
	return d


## Penyelam bendungan: helm kuningan yang penuh air, baju kanvas, sepatu timah, gancu di tangan kanan.
static func _make_penyelam() -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = 1300
	var kanvas := Color(0.42, 0.39, 0.30)
	var kotor := Color(0.17, 0.17, 0.13)
	var kuningan := Color(0.56, 0.38, 0.16)
	var karat := Color(0.20, 0.33, 0.27)
	var timah := Color(0.25, 0.26, 0.27)
	var kulit_sabuk := Color(0.15, 0.10, 0.07)
	var basah := MB.mat("basah")
	var logam := MB.mat("logam")
	var s := 1.32
	var d := {"s": s, "hip": 0.86, "neck": Vector3(0, 0.525, -0.02), "sh": Vector3(0.235, 0.445, 0), "pel": Vector3(0.1, 0, 0), "l1": [0.28, 0.28, 0.4, 0.4], "l2": [0.26, 0.26, 0.385, 0.385],
		"r": [0.075, 0.078, 0.1], "lean": -0.1, "limp": 0.0, "out": 0.14, "two": 0, "atk": 1.2, "hold": true}
	var mb := MB.new(130)
	_loft(mb, [
		[-0.1, 0.1, 0.09, 0, 0, kotor], [-0.04, 0.19, 0.15, 0, 0, kanvas], [0.04, 0.215, 0.175, 0, -0.01, kanvas], [0.1, 0.205, 0.165, 0, -0.008, kanvas], [0.17, 0.222, 0.182, 0, -0.012, kanvas], [0.26, 0.212, 0.17, 0, -0.006, kanvas],
		[0.36, 0.222, 0.168, 0, 0, kanvas], [0.44, 0.216, 0.148, 0, 0.005, kanvas], [0.5, 0.15, 0.12, 0, 0.0, kanvas], [0.535, 0.1, 0.1, 0, -0.01, kanvas]], 12, Callable(), kotor, 0.08)
	# Kerah kuningan bermur di bahu, pemberat timah di dada dan punggung, sabuk.
	_loft(mb, [[0.4, 0.205, 0.178, 0, -0.004, kuningan], [0.415, 0.225, 0.196, 0, -0.004, kuningan], [0.47, 0.2, 0.17, 0, -0.004, kuningan], [0.52, 0.132, 0.13, 0, -0.008, kuningan], [0.56, 0.12, 0.12, 0, -0.01, kuningan]], 12, Callable(), karat, 0.1)
	for i in 12:
		var a := TAU * i / 12.0
		mb.blob(_at(Vector3(sin(a) * 0.212, 0.448, -cos(a) * 0.184 - 0.004)), Vector3(0.012, 0.012, 0.012), kuningan.lightened(0.15), 0.0, 0)
	for z: float in [-0.2, 0.175]:
		mb.box(_at(Vector3(0, 0.27, z)), Vector3(0.18, 0.2, 0.045), timah, 0.9)
		for x: float in [-1.0, 1.0]:
			mb.tube(PackedVector3Array([Vector3(x * 0.07, 0.36, z), Vector3(x * 0.1, 0.45, z * 0.95)]), PackedFloat32Array([0.009, 0.009]), 4, kulit_sabuk)
	_loft(mb, [[0.05, 0.226, 0.188, 0, -0.01, kulit_sabuk], [0.095, 0.222, 0.184, 0, -0.01, kulit_sabuk]], 12)
	mb.box(_at(Vector3(0, 0.072, -0.2)), Vector3(0.06, 0.05, 0.015), kuningan)
	# Tali yang dulu dipegang orang di atas; ujungnya terpotong.
	mb.tube(PackedVector3Array([Vector3(0.1, 0.08, 0.17), Vector3(0.16, -0.06, 0.2), Vector3(0.1, -0.3, 0.23), Vector3(0.14, -0.55, 0.26)]), PackedFloat32Array([0.013, 0.013, 0.012, 0.016]), 5, Color(0.45, 0.38, 0.24))
	d["torso"] = mb.mesh(basah)
	d["c_torso"] = _boxed(Vector3(0.44, 0.6, 0.38), Vector3(0, 0.23, -0.01), s)

	# Helm bulat dengan jendela depan berjeruji dan dua jendela samping.
	var h := MB.new(131)
	_loft(h, [[-0.01, 0.112, 0.112, 0, 0, kuningan], [0.03, 0.125, 0.125, 0, 0, kuningan], [0.08, 0.152, 0.152, 0, 0, kuningan], [0.14, 0.165, 0.165, 0, 0, kuningan], [0.2, 0.158, 0.158, 0, 0, kuningan], [0.255, 0.127, 0.127, 0, 0, kuningan], [0.295, 0.07, 0.07, 0, 0, kuningan], [0.306, 0.02, 0.02, 0, 0, kuningan]], 12, Callable(), karat, 0.06)
	for q: Array in [[0.0, 0.068], [1.35, 0.05], [-1.35, 0.05]]:
		var arah := Basis(Vector3.UP, q[0])
		var pusat := Vector3(0, 0.15, 0) + arah * Vector3(0, 0, -0.158)
		h.cyl(Transform3D(arah * Basis(Vector3.RIGHT, PI / 2), pusat + arah * Vector3(0, 0, -0.036)), q[1] * 1.22, q[1] * 1.22, 0.04, 12, kuningan.lightened(0.08))
		_disc(h, Transform3D(arah, pusat + arah * Vector3(0, 0, -0.0365)), q[1], q[1], 12, Color(0.03, 0.06, 0.06))
		for x: float in [-0.45, 0.0, 0.45]:
			h.box(Transform3D(arah, pusat + arah * Vector3(q[1] * x, 0, -0.04)), Vector3(0.007, q[1] * 1.9, 0.007), kuningan.darkened(0.3))
		h.box(Transform3D(arah, pusat + arah * Vector3(0, 0, -0.042)), Vector3(q[1] * 1.9, 0.007, 0.007), kuningan.darkened(0.3))
	h.cyl(_at(Vector3(0.05, 0.275, 0.02)), 0.022, 0.026, 0.05, 6, kuningan.darkened(0.2))
	h.tube(PackedVector3Array([Vector3(0.05, 0.2, 0.15), Vector3(0.07, 0.22, 0.24), Vector3(0.1, 0.1, 0.29), Vector3(0.08, -0.12, 0.25), Vector3(0.08, -0.3, 0.14)]), PackedFloat32Array([0.022, 0.022, 0.021, 0.021, 0.024]), 6, Color(0.10, 0.09, 0.08))
	d["head"] = h.mesh(logam)
	# Air keruh di balik kaca, berpendar samar: satu-satunya tanda keberadaannya di lorong gelap.
	var iris := MB.new(132)
	_disc(iris, _at(Vector3.ZERO), 0.05, 0.05, 10, Color(0.10, 0.30, 0.27))
	_disc(iris, _at(Vector3(0.012, 0.01, -0.001)), 0.02, 0.024, 8, Color(0.22, 0.52, 0.44))
	d["iris"] = [iris.mesh(MB.mat("nyala")), Vector3(0, 0.15, -0.183)]
	var c := CapsuleShape3D.new()
	c.radius = 0.165 * s
	c.height = 0.35 * s
	d["c_head"] = [c, Vector3(0, 0.15, 0) * s]

	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var u := MB.new(140 + i)
		var l := MB.new(150 + i)
		if i < 2:
			_loft(u, [[0.06, 0.05, 0.055, -side * 0.025, 0, kanvas], [0.035, 0.085, 0.09, -side * 0.01, 0, kanvas], [-0.03, 0.09, 0.096, 0, 0, kanvas], [-0.15, 0.078, 0.082, 0, 0, kanvas], [-0.2, 0.084, 0.088, 0, 0, kanvas], [-0.29, 0.074, 0.077, 0, 0, kanvas]], 9, Callable(), kotor, 0.08)
			_loft(l, [[0.035, 0.05, 0.05, 0, 0, kanvas], [0.0, 0.074, 0.078, 0, 0, kanvas], [-0.08, 0.07, 0.076, 0, 0, kanvas], [-0.19, 0.068, 0.072, 0, 0, kanvas], [-0.22, 0.056, 0.06, 0, 0, kulit_sabuk], [-0.27, 0.05, 0.054, 0, 0, kulit_sabuk]], 9, Callable(), kotor, 0.08)
			# Sarung tangan tebal.
			l.box(_at(Vector3(0, -0.31, -0.005)), Vector3(0.07, 0.1, 0.108), kulit_sabuk.lightened(0.06), 0.85)
			for f in 4:
				l.box(_at(Vector3(-side * 0.034, -0.335, -0.039 + f * 0.026)), Vector3(0.038, 0.055, 0.024), kulit_sabuk.lightened(0.1))
			if i == 1:
				# Gancu: tongkat menembus kepalan, kait besi di ujung depannya.
				l.cyl(_at(Vector3(-0.012, -0.33, -0.52), Vector3(PI / 2, 0, 0)), 0.017, 0.017, 0.72, 7, Color(0.28, 0.20, 0.12))
				var besi := Color(0.36, 0.30, 0.26)
				l.tube(PackedVector3Array([Vector3(-0.012, -0.33, -0.5), Vector3(-0.012, -0.33, -0.63), Vector3(-0.012, -0.36, -0.71), Vector3(-0.012, -0.44, -0.73), Vector3(-0.012, -0.5, -0.67), Vector3(-0.012, -0.49, -0.6)]), PackedFloat32Array([0.022, 0.018, 0.018, 0.017, 0.012, 0.002]), 6, besi)
				l.cyl(_at(Vector3(-0.012, -0.33, -0.66), Vector3(-PI / 2, 0, 0)), 0.012, 0.0, 0.2, 5, besi)
			d["c_up%d" % i] = _capsule(0.09, 0.34, s)
			d["c_lo%d" % i] = _capsule(0.078, 0.4, s)
		else:
			_loft(u, [[0.05, 0.07, 0.08, 0, 0, kanvas], [0.02, 0.104, 0.116, 0, 0, kanvas], [-0.1, 0.104, 0.114, 0, 0, kanvas], [-0.28, 0.09, 0.094, 0, 0, kanvas], [-0.41, 0.078, 0.082, 0, 0, kanvas]], 9, Callable(), kotor, 0.05)
			_loft(l, [[0.04, 0.06, 0.063, 0, 0, kanvas], [0.0, 0.08, 0.086, 0, 0, kanvas], [-0.12, 0.078, 0.086, 0, 0.005, kanvas], [-0.26, 0.082, 0.09, 0, 0.004, kanvas], [-0.3, 0.07, 0.08, 0, 0.002, kulit_sabuk], [-0.385, 0.068, 0.106, 0, -0.024, kulit_sabuk], [-0.415, 0.072, 0.15, 0, -0.05, timah], [-0.46, 0.074, 0.155, 0, -0.05, timah]], 10, Callable(), kotor, 0.08)
			for q: float in [-0.12, -0.02]:
				l.box(_at(Vector3(0, -0.375, q)), Vector3(0.15, 0.03, 0.02), kulit_sabuk.lightened(0.12))
			d["c_up%d" % i] = _capsule(0.108, 0.46, s)
			d["c_lo%d" % i] = _capsule(0.09, 0.49, s)
		d["up%d" % i] = u.mesh(basah)
		d["lo%d" % i] = l.mesh(basah)
	return d
