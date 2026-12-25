class_name Kejutan
extends Node
## F1 F3 F4 F6 untuk satu pemain: sunyi, sosok mendekat dari belakang, kamera ditarik, lalu suara dan wajah pecah di frame yang sama.
## Musuh: penunggu lorong datang karena senternya diambil, dan sesudahnya harus dilawan atau disorot.
## Rudi: dipanggil pemain, tidak menjawab, ternyata sudah di belakangnya.

signal selesai(kaget: bool)

const MAJU := 0.16    # kepala tersentak menoleh
const LAMA := 1.5
const LEBAR := 0.6
const BATAS := 12.0

var main: Main
var siapa: Musuh
var jalan := false       # ada yang sedang mendekat atau sedang mengagetkan
var tarik := 0.0         # sisa detik kamera dipegang kejutan
var sunyi := false:
	set(v):
		sunyi = v
		Sfx.latar(not v)

var _t := 0.0
var _bunyi := 0.0
var _kilat := 0.0
var _geser := Vector3.ZERO
var _senter := false
var _kam := Camera3D.new()
var _lampu := SpotLight3D.new()


func _ready() -> void:
	process_priority = 1    # sesudah badannya bergerak, supaya kamera membaca letak wajah frame ini
	_kam.near = 0.05
	add_child(_kam)
	_kam.add_child(_lampu)
	_lampu.light_color = Color(1, 0.9, 0.78)
	_lampu.light_energy = 0.8    # 1,7 milik Mati Lampu membuat kulit orang di sini putih menyala
	_lampu.spot_range = LEBAR * 3.0    # hanya wajahnya yang terang
	_lampu.spot_angle = 55.0
	_lampu.position = Vector3(0.1, -0.35, 0.0) * LEBAR    # dari bawah dagu
	_lampu.rotation.x = 0.45
	_lampu.hide()


## Titik lowong 7-2,4 m di belakang pemain dan di luar pandangannya, yang terjauh dulu. INF kalau tidak ada.
func belakang() -> Vector3:
	var p := main.pemain
	for jauh: float in [7.0, 6.0, 5.0, 4.0, 3.0, 2.4]:
		for i in 33:    # 0; 0,1; -0,1; ... 1,6 rad. Lebih kasar dari ini sering meleset di lorong 1,6 m
			var sudut := ceilf(i / 2.0) * (0.1 if i % 2 else -0.1)
			var c := Musuh._flat(p.position + p.basis.z.rotated(Vector3.UP, sudut) * jauh)
			if _lowong(Musuh._flat(p.position), c) and not p.kamera.is_position_in_frustum(c + Vector3.UP):
				return c
	return Vector3.INF


func _lowong(a: Vector3, b: Vector3) -> bool:
	var arah := (b - a).normalized()
	for s: float in [-0.28, 0.0, 0.28]:
		var geser := arah.cross(Vector3.UP) * s + Vector3.UP * 0.45
		var q := PhysicsRayQueryParameters3D.create(a + geser, b + geser + arah * 0.3, 1)
		if not main.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			return false
	return true


func datangi(n: Musuh) -> void:
	siapa = n
	n.kuntit = true
	n.laju = 1.9
	_t = 0.0
	_bunyi = 0.0
	sunyi = true
	jalan = true


func _process(dt: float) -> void:
	_kilat = move_toward(_kilat, 0.0, dt * 3.5)
	if not jalan:
		pass
	elif not is_instance_valid(siapa) or main.pemain.mati or main.menang:
		_usai(false)
	elif tarik > 0.0:
		_urus_tarik(dt)
	else:
		_urus_dekat(dt)
	main._layar.set_shader_parameter("kejut", _kilat)    # terakhir, supaya kilatnya tergambar di frame benturan juga


func _urus_dekat(dt: float) -> void:
	var p := main.pemain
	_t += dt
	_bunyi -= dt
	if _bunyi <= 0.0:
		siapa.laju = minf(siapa.laju + 0.25, 5.6)
		_bunyi = 0.95 / siapa.laju
		Sfx.play("langkah", siapa.position, -9.0)
	var d := Musuh._flat(p.position - siapa.position).length()
	var bebas := siapa._bebas(p.position)
	var dilihat := bebas and p.kamera.is_position_in_frustum(siapa.position + Vector3.UP * 1.4)
	if bebas and (d < 1.1 or d < 1.8 and dilihat):
		_mulai_tarik()
	elif _t > BATAS or dilihat and not siapa.ramah:
		_usai(false)    # musuh yang sudah kelihatan dari jauh tidak mengagetkan lagi: ia mengejar biasa


func _mulai_tarik() -> void:
	var p := main.pemain
	tarik = MAJU + LAMA
	p.terkunci = true
	p.kebal = tarik + 0.8
	siapa.beku = tarik + 0.7
	_senter = p.senter.visible
	p.senter.hide()
	p._vm.hide()
	_kam.global_transform = p.kamera.global_transform
	_kam.fov = p.kamera.fov
	_kam.make_current()
	_lampu.show()
	var v := siapa.body.wajah() - _kam.global_position
	_geser = -Musuh._flat(v).normalized() * LEBAR * 0.55
	siapa.rotation.y = atan2(v.x, v.z)
	p.yaw = atan2(-v.x, -v.z)    # begitu dilepas, pemain sudah menghadapnya
	p.pitch = atan2(v.y, Musuh._flat(v).length())


func _urus_tarik(dt: float) -> void:
	var menoleh := tarik > LAMA
	tarik -= dt
	if tarik <= 0.0:
		_usai(true)
		return
	siapa.body.terkam = _kam.global_position
	if tarik > LAMA:
		var ke := Basis.looking_at(siapa.body.wajah() - _kam.global_position)
		_kam.global_basis = Basis(_kam.global_basis.get_rotation_quaternion().slerp(ke.get_rotation_quaternion(), 1.0 - exp(-dt * 30.0)))
		return
	if menoleh:
		_kilat = 1.0
		_kam.fov = 58.0
		siapa.body.menjerit = not siapa.ramah
		Sfx.kejut("sentak" if siapa.ramah else "kaget")
	var wajah := siapa.body.wajah()
	_kam.fov = move_toward(_kam.fov, 48.0, dt * 4.0)
	_kam.look_at_from_position(wajah + _geser, wajah)
	_kam.rotation += Vector3(sin(tarik * 61.0), sin(tarik * 73.0 + 1.0), sin(tarik * 53.0 + 2.0)) * (0.012 + 0.07 * _kilat * _kilat)


func _usai(kaget: bool) -> void:
	jalan = false
	sunyi = false
	if is_instance_valid(siapa):
		siapa.kuntit = false
		siapa.laju = Musuh.K.kejar
		siapa.body.terkam = null
		siapa.body.menjerit = false
	if tarik != 0.0:
		var p := main.pemain
		p.terkunci = false
		p.kamera.make_current()
		p.senter.visible = _senter
		p._vm.show()
		_lampu.hide()
	tarik = 0.0
	selesai.emit(kaget)
