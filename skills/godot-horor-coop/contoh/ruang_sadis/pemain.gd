class_name Pemain
extends CharacterBody3D

signal dapat_senter

const JANGKAU := 2.2
const LAPIS_TANGAN := Senjata.LAPIS
const JARAK_PARANG := 2.1
const DMG_PARANG := 45.0
const MASK_TEBAS := 1 | 2 | 8 | 32

var yaw := 0.0
var pitch := 0.0
var punya_senter := false
var punya_parang := false
var hp := 100.0
var mati := false
var luka := 0.0
var senter := SpotLight3D.new()
var kamera := Camera3D.new()
var _vm := Senjata.new()
var _jeda := 0.0
var _langkah := 0.0
var _arah_lalu := Vector2.ZERO


static func bentuk_senter() -> MB:
	var m := MB.new(3)
	var rebah := Basis(Vector3.RIGHT, -PI / 2)
	m.cyl(Transform3D(rebah, Vector3.ZERO), 0.025, 0.025, 0.18, 6, Color(0.6, 0.15, 0.1))
	m.cyl(Transform3D(rebah, Vector3(0, 0, -0.18)), 0.025, 0.045, 0.06, 6, Color(0.7, 0.7, 0.65))
	return m


func _ready() -> void:
	# Bukan lapis 1: darah, mayat, dan garis pandang monster memakai mask 1|2 dan tidak boleh kena pemain.
	collision_layer = 4
	collision_mask = 3 | 64    # 64 = badan monster
	var s := CollisionShape3D.new()
	s.shape = CapsuleShape3D.new()
	s.shape.radius = 0.3
	s.shape.height = 1.7
	s.position.y = 0.85
	add_child(s)
	kamera.position.y = 1.6
	add_child(kamera)
	kamera.add_child(_vm)
	_vm.setup({})
	_tampil_tangan()
	senter.spot_range = 20.0
	senter.spot_angle = 40.0
	senter.spot_angle_attenuation = 2.6
	senter.spot_attenuation = 0.45
	senter.light_energy = 6.0
	senter.shadow_enabled = true
	senter.light_cull_mask = ~LAPIS_TANGAN
	senter.shadow_caster_mask = ~LAPIS_TANGAN    # cull_mask saja masih menyisakan bayangan tangan
	senter.visible = false
	kamera.add_child(senter)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _tampil_tangan() -> void:
	_vm.pakai(0, punya_parang)
	_vm._kiri.visible = punya_senter
	_vm._lengan_ki.visible = punya_senter


func _unhandled_input(e: InputEvent) -> void:
	if mati:
		return
	if e is InputEventMouseMotion:
		yaw -= e.screen_relative.x * 0.003
		pitch = clampf(pitch - e.screen_relative.y * 0.003, -1.5, 1.5)
	elif e.is_action_pressed("senter") and punya_senter:
		senter.visible = not senter.visible
	elif e.is_action_pressed("pakai"):
		_pakai()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		_serang()


func _pakai() -> void:
	var dari := kamera.global_position
	var q := PhysicsRayQueryParameters3D.create(dari, dari - kamera.global_basis.z * JANGKAU, 1 | 16)
	q.collide_with_areas = true
	q.exclude = [get_rid()]
	var kena := get_world_3d().direct_space_state.intersect_ray(q)
	if kena.is_empty():
		return
	match kena.collider.get_meta("act", ""):
		"senter":
			punya_senter = true
			dapat_senter.emit()
		"parang": punya_parang = true
		_: return
	kena.collider.queue_free()
	_tampil_tangan()


func _serang() -> void:
	if not punya_parang or _jeda > 0.0:
		return
	_jeda = Senjata.JEDA[0]
	_vm.tembak()
	var arah := -kamera.global_basis.z
	var kena := _tebas(kamera.global_position, arah)
	if kena.is_empty():
		return
	if kena.collider is RigidBody3D:
		Gore.inst.hit_gib(kena.collider, kena.position, arah)
	elif kena.collider is Area3D:
		Gore.inst.burst(kena.position, arah, 22, Gore.MERAH)
		(kena.collider.get_meta("id") as Musuh).hit(kena.collider.get_meta("part"), DMG_PARANG, arah)


func _tebas(dari: Vector3, arah: Vector3) -> Dictionary:
	var b := Basis.looking_at(arah, Vector3.UP if absf(arah.y) < 0.99 else Vector3.RIGHT)
	var daging := {}
	var dinding := {}
	for sudut: Vector2 in [Vector2.ZERO, Vector2(8, 0), Vector2(-8, 0), Vector2(0, -9), Vector2(16, 2), Vector2(-16, -2), Vector2(24, 4), Vector2(-24, -4), Vector2(9, -14), Vector2(-9, -18)]:
		var d := b * Basis.from_euler(Vector3(deg_to_rad(sudut.y), deg_to_rad(sudut.x), 0)) * Vector3.FORWARD
		var q := PhysicsRayQueryParameters3D.create(dari, dari + d * JARAK_PARANG, MASK_TEBAS)
		q.collide_with_areas = true
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		if r.is_empty():
			continue
		var hidup: bool = r.collider is Area3D or r.collider is RigidBody3D
		if hidup and sudut == Vector2.ZERO:
			return r
		var juara := daging if hidup else dinding
		if juara.is_empty() or dari.distance_squared_to(r.position) < dari.distance_squared_to(juara.position):
			if hidup:
				daging = r
			else:
				dinding = r
	return dinding if daging.is_empty() else daging


func terluka(dmg: float) -> void:
	if mati:
		return
	hp -= dmg
	luka = 1.0
	if hp <= 0.0:
		mati = true
		senter.visible = false
		_vm.hide()
		create_tween().tween_property(kamera, "position:y", 0.25, 0.6).set_ease(Tween.EASE_IN)


func _process(dt: float) -> void:
	_jeda -= dt
	luka = move_toward(luka, 0.0, dt * 1.2)
	var laju := Vector2(velocity.x, velocity.z).length() / 2.6
	_langkah += laju * dt * 2.0
	var hadap := Vector2(yaw, pitch)
	_vm.animate(dt, _langkah, laju, (hadap - _arah_lalu) / maxf(dt, 0.001), float(senter.visible))
	_arah_lalu = hadap


func _physics_process(dt: float) -> void:
	rotation.y = yaw
	kamera.rotation.x = pitch
	var arah := Vector2.ZERO if mati else Input.get_vector("kiri", "kanan", "maju", "mundur")
	var v := basis * Vector3(arah.x, 0, arah.y) * 2.6
	velocity = Vector3(v.x, velocity.y - 9.8 * dt, v.z)
	move_and_slide()
