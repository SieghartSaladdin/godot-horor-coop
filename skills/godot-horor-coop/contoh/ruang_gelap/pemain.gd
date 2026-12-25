class_name Pemain
extends CharacterBody3D

const JANGKAU := 2.2
const LAPIS_TANGAN := 2

var yaw := 0.0
var pitch := 0.0
var punya_senter := false
var senter := SpotLight3D.new()
var kamera := Camera3D.new()
var _tangan: MeshInstance3D


static func bentuk_senter() -> MB:
	var m := MB.new(3)
	var rebah := Basis(Vector3.RIGHT, -PI / 2)
	m.cyl(Transform3D(rebah, Vector3.ZERO), 0.025, 0.025, 0.18, 6, Color(0.6, 0.15, 0.1))
	m.cyl(Transform3D(rebah, Vector3(0, 0, -0.18)), 0.025, 0.045, 0.06, 6, Color(0.7, 0.7, 0.65))
	return m


func _ready() -> void:
	collision_layer = 4
	collision_mask = 3
	var s := CollisionShape3D.new()
	s.shape = CapsuleShape3D.new()
	s.shape.radius = 0.3
	s.shape.height = 1.7
	s.position.y = 0.85
	add_child(s)
	kamera.position.y = 1.6
	add_child(kamera)
	_tangan = bentuk_senter().node(kamera, null, Transform3D(Basis(), Vector3(0.22, -0.2, -0.35)))
	_tangan.layers = LAPIS_TANGAN
	_tangan.hide()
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


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		yaw -= e.screen_relative.x * 0.003
		pitch = clampf(pitch - e.screen_relative.y * 0.003, -1.5, 1.5)
	elif e.is_action_pressed("senter") and punya_senter:
		senter.visible = not senter.visible
	elif e.is_action_pressed("pakai"):
		_pakai()


func _pakai() -> void:
	var dari := kamera.global_position
	var q := PhysicsRayQueryParameters3D.create(dari, dari - kamera.global_basis.z * JANGKAU, 1 | 16)
	q.collide_with_areas = true
	q.exclude = [get_rid()]
	var kena := get_world_3d().direct_space_state.intersect_ray(q)
	if kena and kena.collider.get_meta("act", "") == "senter":
		kena.collider.queue_free()
		punya_senter = true
		_tangan.show()


func _physics_process(dt: float) -> void:
	rotation.y = yaw
	kamera.rotation.x = pitch
	var arah := Input.get_vector("kiri", "kanan", "maju", "mundur")
	var v := basis * Vector3(arah.x, 0, arah.y) * 2.6
	velocity = Vector3(v.x, velocity.y - 9.8 * dt, v.z)
	move_and_slide()
