class_name Pemain
extends CharacterBody3D

const JANGKAU := 2.2
const LAPIS_TANGAN := Senjata.LAPIS
const JARAK_PARANG := 2.1
const DMG_PARANG := 45.0
const MASK_TEBAS := 1 | 2 | 8
const JALAN := 2.6
const DETIK_BIASA := 5.0
const TERANG_MATA := 0.08    # 0,2 milik Mati Lampu membuat lorong berdinding terang ini terbaca semua tanpa senter

var yaw := 0.0
var pitch := 0.0
var punya_senter := false
var punya_parang := false
var bawa := false          # memeluk aki: dua tangan penuh
var biasa := 0.0           # 0 baru saja silau, 1 mata sudah terbiasa gelap
var main: Main
var hp := 100.0
var mati := false
var terkunci := false      # kamera sedang dipegang Kejutan
var kebal := 0.0
var luka := 0.0
var senter := SpotLight3D.new()
var kamera := Camera3D.new()
var _vm := Senjata.new()
var _dekap := Node3D.new()
var _mata := OmniLight3D.new()
var _jeda := 0.0
var _langkah := 0.0
var _arah_lalu := Vector2.ZERO


static func bentuk_senter() -> MB:
	var m := MB.new(3)
	var rebah := Basis(Vector3.RIGHT, -PI / 2)
	m.cyl(Transform3D(rebah, Vector3.ZERO), 0.025, 0.025, 0.18, 6, Color(0.6, 0.15, 0.1))
	m.cyl(Transform3D(rebah, Vector3(0, 0, -0.18)), 0.025, 0.045, 0.06, 6, Color(0.7, 0.7, 0.65))
	return m


## Titik asal di tengah alas.
static func bentuk_aki() -> MB:
	var m := MB.new(4)
	m.box(Transform3D(Basis(), Vector3(0, 0.1, 0)), Vector3(0.34, 0.2, 0.19), Color(0.13, 0.13, 0.15))
	m.box(Transform3D(Basis(), Vector3(0, 0.205, 0)), Vector3(0.35, 0.03, 0.2), Color(0.5, 0.42, 0.12))
	m.cyl(Transform3D(Basis(), Vector3(-0.11, 0.22, 0.04)), 0.02, 0.018, 0.04, 8, Color(0.7, 0.12, 0.08))
	m.cyl(Transform3D(Basis(), Vector3(0.11, 0.22, 0.04)), 0.02, 0.018, 0.04, 8, Color(0.6, 0.6, 0.62))
	m.box(Transform3D(Basis(), Vector3(0, 0.11, 0.097)), Vector3(0.2, 0.09, 0.004), Color(0.8, 0.76, 0.6))
	return m


func _ready() -> void:
	# Bukan lapis 1: darah, mayat, dan garis pandang monster memakai mask 1|2 dan tidak boleh kena pemain.
	collision_layer = 4
	collision_mask = 3 | 64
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
	_vm.add_child(_dekap)
	_dekap.position = Vector3(0, -0.42, -0.5)
	bentuk_aki().node(_dekap).layers = LAPIS_TANGAN
	var kulit := Color(0.72, 0.5, 0.36)    # sama dengan bawaan Senjata.setup()
	for x: float in [-1.0, 1.0]:
		var kepal := MB.new(55)
		Senjata._kepal(kepal, Transform3D(Basis(Vector3.BACK, x * -0.35) * Basis(Vector3.RIGHT, -0.7), Vector3(x * 0.178, 0.08, 0.07)), kulit, x)
		kepal.node(_dekap).layers = LAPIS_TANGAN
		var lengan := _vm._lengan(kulit, Color(0.22, 0.27, 0.2))
		lengan.reparent(_dekap, false)
		Senjata._arah_lengan(lengan, Vector3(x * 0.21, 0.05, 0.11), Vector3(x * 0.42, -0.25, 0.48))
	_mata.light_color = Color(0.62, 0.72, 0.92)
	_mata.light_specular = 0.0
	_mata.light_energy = 0.0
	_mata.omni_range = 4.2
	_mata.omni_attenuation = 0.8
	_mata.light_cull_mask = ~LAPIS_TANGAN
	kamera.add_child(_mata)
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
	_vm.pakai(0, punya_parang and not bawa)
	_vm._kiri.visible = punya_senter and not bawa
	_vm._lengan_ki.visible = punya_senter and not bawa
	_dekap.visible = bawa


func _unhandled_input(e: InputEvent) -> void:
	if mati or terkunci:
		return
	if e is InputEventMouseMotion:
		yaw -= e.screen_relative.x * 0.003
		pitch = clampf(pitch - e.screen_relative.y * 0.003, -1.5, 1.5)
	elif bawa and (e.is_action_pressed("senter") or e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed):
		main.taruh_aki()
	elif e.is_action_pressed("senter") and punya_senter:
		senter.visible = not senter.visible
	elif e.is_action_pressed("pakai"):
		_pakai()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		_serang()


## Benda yang ditunjuk; null kalau tidak ada atau memang belum bisa dipakai. Tulisan E dan tombol E sama-sama memakai ini.
func ditunjuk() -> Area3D:
	var dari := kamera.global_position
	var q := PhysicsRayQueryParameters3D.create(dari, dari - kamera.global_basis.z * JANGKAU, 1 | 16)
	q.collide_with_areas = true
	q.exclude = [get_rid()]
	var kena := get_world_3d().direct_space_state.intersect_ray(q)
	if kena and kena.collider is Area3D and main.tulisan(kena.collider.get_meta("act", "")) != "":
		return kena.collider
	return null


func _pakai() -> void:
	var benda := ditunjuk()
	if benda == null:
		return
	main.dipakai(benda.get_meta("act"), benda)
	_tampil_tangan()


## Senter padam begitu aki diangkat dan tetap padam setelah ditaruh.
func atur_bawa(ya: bool) -> void:
	bawa = ya
	senter.visible = false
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
	if kena.collider is Area3D:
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
		var hidup: bool = r.collider is Area3D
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
	if mati or kebal > 0.0:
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
	kebal -= dt
	biasa = 0.0 if senter.visible else minf(1.0, biasa + dt / DETIK_BIASA)
	_mata.light_energy = TERANG_MATA * smoothstep(0.0, 1.0, biasa)
	luka = move_toward(luka, 0.0, dt * 1.2)
	var laju := Vector2(velocity.x, velocity.z).length() / JALAN
	_langkah += laju * dt * 2.0
	var hadap := Vector2(yaw, pitch)
	_vm.animate(dt, _langkah, laju, (hadap - _arah_lalu) / maxf(dt, 0.001), float(senter.visible))
	_arah_lalu = hadap


func _physics_process(dt: float) -> void:
	rotation.y = yaw
	kamera.rotation.x = pitch
	var arah := Vector2.ZERO if mati or terkunci else Input.get_vector("kiri", "kanan", "maju", "mundur")
	var v := basis * Vector3(arah.x, 0, arah.y) * JALAN * (0.78 if bawa else 1.0)
	velocity = Vector3(v.x, velocity.y - 9.8 * dt, v.z)
	move_and_slide()
