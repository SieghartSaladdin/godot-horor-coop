class_name Musuh
extends Node3D
## Pengejar lambat. Dipangkas dari kos7/enemy.gd: tanpa jaringan, pintu, lemari, dan penyamaran.

enum S {KEJAR, SERANG, AMUK}

const K := {"hp": 110.0, "kejar": 2.3, "dmg": 16.0, "jangkau": 1.3, "jeda": 1.3, "goyah": 0.35, "ancang": 0.4, "ayun": 0.95}
const PART_HP: Array[float] = [0.0, 40.0, 30.0, 30.0, 40.0, 40.0]

var sasaran: Pemain
var body := Body.new()
var mask := 0
var state := S.KEJAR

var _taken: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _mati := false
var _t := 0.0
var _cd := 0.0
var _stun := 0.0
var _stun_cd := 0.0
var _hit_t := 0.0
var _struck := false
var _amuk_dir := Vector3.FORWARD
var _last := Vector3.ZERO


func _ready() -> void:
	_last = position
	add_child(body)
	body.build({"t": "daging", "seed": randi() % 10000})
	body.set_hit_owner("e", self)
	# Lapis sendiri (64): menahan pemain, tapi tidak menghalangi garis pandang, darah, dan pencarian jalan.
	var badan := StaticBody3D.new()
	badan.collision_layer = 64
	var s := CollisionShape3D.new()
	s.shape = CapsuleShape3D.new()
	s.shape.radius = 0.25
	s.shape.height = 1.7
	s.position.y = 0.85
	badan.add_child(s)
	add_child(badan)


func _process(dt: float) -> void:
	if _mati:
		return
	_t -= dt
	_cd -= dt
	_stun -= dt
	_stun_cd -= dt
	if _stun > 0.0 and state != S.AMUK:
		_pose(false)
	else:
		match state:
			S.KEJAR: _chase(dt)
			S.SERANG: _attack(dt)
			S.AMUK: _rampage(dt)
	if _mati:
		return
	var v := position.distance_to(_last) / maxf(dt, 0.001)
	_last = position
	body.speed = lerpf(body.speed, minf(v, 7.0), 1.0 - exp(-10.0 * dt))
	body.rotation.x = lerpf(body.rotation.x, 0.24 if _stun > 0.0 else 0.0, 1.0 - exp(-14.0 * dt))
	body.look_target = sasaran.kamera.global_position
	body.animate(dt)


func _chase(dt: float) -> void:
	if sasaran.mati:
		_pose(false)
		return
	var d := _flat(sasaran.global_position - position)
	if d.length() < K.jangkau * 0.95 and _bebas(sasaran.global_position):
		_face(d, dt, 12.0)
		_pose(false)
		if _cd <= 0.0:
			state = S.SERANG
			_hit_t = 0.0
			_struck = false
			_cd = K.jeda
		return
	_go(sasaran.global_position, dt)


func _attack(dt: float) -> void:
	_hit_t += dt
	body.anim = Body.A.ATTACK
	_face(_flat(sasaran.global_position - position), dt, 9.0)
	if not _struck and _hit_t >= K.ancang:
		_struck = true
		_strike()
	if _hit_t >= K.ayun:
		state = S.KEJAR


## Kena hanya kalau pemain belum mundur dari jangkauan dan tidak terhalang.
func _strike() -> void:
	if _flat(sasaran.global_position - position).length() <= K.jangkau + 0.25 and _bebas(sasaran.global_position):
		sasaran.terluka(K.dmg * (0.5 if mask & 12 == 12 else 1.0))


func _rampage(dt: float) -> void:
	if _t <= 0.0:
		_die(1, _amuk_dir)
		return
	if randf() < dt * 2.0 or not _bebas(position + _amuk_dir * 0.7):
		_amuk_dir = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	else:
		position += _amuk_dir * _spd(K.kejar * 1.3) * dt
	_face(_amuk_dir, dt, 10.0)
	body.anim = Body.A.CRAWL if _crawling() else Body.A.ATTACK
	if _cd <= 0.0:
		_cd = 0.5
		_strike()


func _go(g: Vector3, dt: float) -> void:
	for p in NavigationServer3D.map_get_path(get_world_3d().navigation_map, position, g, true):
		var d := _flat(p - position)
		if d.length() > 0.05:
			position += d.limit_length(_spd(K.kejar) * dt)
			_face(d, dt, 7.0)
			_pose(true)
			return
	_pose(false)


func _bebas(ke: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(position + Vector3.UP, _flat(ke) + Vector3.UP, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _crawling() -> bool:
	return mask & 48 == 48


func _spd(v: float) -> float:
	return v * (0.3 if _crawling() else (0.55 if mask & 48 else 1.0))


func _pose(moving: bool) -> void:
	body.anim = Body.A.CRAWL if _crawling() else (Body.A.WALK if moving else Body.A.IDLE)


func _face(d: Vector3, dt: float, rate: float) -> void:
	if d.length_squared() > 0.0001:
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-rate * dt))


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func hit(part: int, dmg: float, dir: Vector3) -> void:
	if _mati:
		return
	if _stun_cd <= 0.0:
		_stun = K.goyah
		_stun_cd = 0.9
		if state == S.SERANG:
			state = S.KEJAR
	_taken[0] += dmg
	if part > 0 and not mask & (1 << part):
		_taken[part] += dmg
		if _taken[part] >= PART_HP[part]:
			mask |= 1 << part
			Gore.inst.sever(body, part, dir, Gore.MERAH)
			body.set_mask(mask)
			if part == 1:
				if randf() < 0.7 or _taken[0] >= K.hp:
					_die(1, dir)
				else:
					state = S.AMUK
					_t = 3.0
					_cd = 0.0
					_amuk_dir = _flat(dir).normalized() if _flat(dir).length() > 0.1 else Vector3.FORWARD
				return
	if _taken[0] >= K.hp:
		_die(part, dir)


func _die(part: int, dir: Vector3) -> void:
	_mati = true
	Gore.inst.burst(body.part_pos(part), dir, 40, Gore.MERAH)
	Gore.inst.pool(global_position, 1.3, Gore.MERAH)
	body.ragdoll(Gore.inst, dir * 4.0, Gore.MERAH)
	queue_free()
