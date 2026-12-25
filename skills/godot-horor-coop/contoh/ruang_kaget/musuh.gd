class_name Musuh
extends Node3D
## Pengejar lambat (E1) yang melambat selama kena sinar senter (E8). `ramah` = orang yang dicari (F6): tidak menyerang dan kebal.

enum S {KEJAR, SERANG}

const K := {"hp": 110.0, "kejar": 2.3, "dmg": 16.0, "jangkau": 1.3, "jeda": 1.3, "goyah": 0.35, "ancang": 0.4, "ayun": 0.95, "sorot": 0.45}
const RUDI := {"t": "orang", "seed": 11, "kulit": Color(0.72, 0.52, 0.38), "baju": Color(0.45, 0.12, 0.1), "celana": Color(0.16, 0.18, 0.25), "rambut": Color(0.06, 0.05, 0.05), "gaya": "pendek", "jaket": true}

var sasaran: Pemain
var body := Body.new()
var state := S.KEJAR
var ramah := false
var kuntit := false    # sedang mendekat diam-diam atas suruhan Kejutan
var laju: float = K.kejar
var beku := 0.0

var _luka := 0.0
var _mati := false
var _disorot := false
var _cd := 0.0
var _stun := 0.0
var _stun_cd := 0.0
var _hit_t := 0.0
var _struck := false
var _last := Vector3.ZERO


func _ready() -> void:
	_last = position
	add_child(body)
	body.build(RUDI if ramah else {"t": "apung", "seed": randi() % 10000})
	if ramah:
		return    # tanpa hitbox dan badan: tidak bisa dilukai, tidak menutup jalan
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
	_cd -= dt
	_stun -= dt
	_stun_cd -= dt
	beku -= dt
	_disorot = _kena_senter()
	if _stun > 0.0 or beku > 0.0:
		_pose(false)
	elif kuntit:
		_go(sasaran.global_position, dt)
	elif ramah:
		_pose(false)
	else:
		match state:
			S.KEJAR: _chase(dt)
			S.SERANG: _attack(dt)
	var v := position.distance_to(_last) / maxf(dt, 0.001)
	_last = position
	body.speed = lerpf(body.speed, minf(v, 7.0), 1.0 - exp(-10.0 * dt))
	body.rotation.x = lerpf(body.rotation.x, 0.24 if _stun > 0.0 else 0.0, 1.0 - exp(-14.0 * dt))
	body.look_target = sasaran.kamera.global_position
	body.animate(dt)


func _kena_senter() -> bool:
	if not sasaran.senter.visible:
		return false
	var mata := sasaran.kamera.global_position
	var v := position + Vector3.UP * 1.3 - mata
	return v.length() < 13.0 and v.normalized().dot(-sasaran.kamera.global_basis.z) > 0.9 and _bebas(sasaran.global_position)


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
		sasaran.terluka(K.dmg)


func _go(g: Vector3, dt: float) -> void:
	for p in NavigationServer3D.map_get_path(get_world_3d().navigation_map, position, g, true):
		var d := _flat(p - position)
		if d.length() > 0.05:
			position += d.limit_length(laju * (K.sorot if _disorot else 1.0) * dt)
			_face(d, dt, 7.0)
			_pose(true)
			return
	_pose(false)


func _bebas(ke: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(position + Vector3.UP, _flat(ke) + Vector3.UP, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _pose(moving: bool) -> void:
	body.anim = Body.A.WALK if moving else Body.A.IDLE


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
		state = S.KEJAR
	_luka += dmg
	if _luka >= K.hp:
		_mati = true
		Gore.inst.burst(body.part_pos(part), dir, 40, Gore.MERAH)
		Gore.inst.pool(global_position, 1.3, Gore.MERAH)
		queue_free()
