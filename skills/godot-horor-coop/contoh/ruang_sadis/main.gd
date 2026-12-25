class_name Main
extends Node3D
## Kamar 5x5 m, lorong 8 m ke arah -Z. Parang di atas peti di tengah lorong, senter di ujungnya.
## Monster muncul di kamar begitu senter diambil.

const TOMBOL := {"maju": KEY_W, "mundur": KEY_S, "kiri": KEY_A, "kanan": KEY_D, "senter": KEY_F, "pakai": KEY_E}
const DINDING := Color(0.45, 0.43, 0.38)
const LANTAI := Color(0.3, 0.24, 0.2)
const KAYU := Color(0.35, 0.22, 0.13)

static var ambient := 0.08
var pemain: Pemain
var musuh: Musuh
var _mb := MB.new(7)
var _badan := StaticBody3D.new()
var _layar := ShaderMaterial.new()


func _ready() -> void:
	for a: String in TOMBOL:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
			var k := InputEventKey.new()
			k.physical_keycode = TOMBOL[a]
			InputMap.action_add_event(a, k)
	var nav := NavigationRegion3D.new()
	nav.navigation_mesh = NavigationMesh.new()
	nav.navigation_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.navigation_mesh.agent_radius = 0.25    # bawaan 0,5 menutup celah di samping peti
	nav.add_child(_badan)
	add_child(nav)
	_ruang()
	nav.bake_navigation_mesh(false)
	add_child(Gore.new())
	_mb.node(self)
	_suasana()
	var senter := Node3D.new()
	Pemain.bentuk_senter().node(senter)
	_benda("senter", Vector3(0.2, 0.05, -9.9), senter)
	var parang := Senjata.model(0)
	parang.rotation = Vector3(PI / 2, 0, PI / 2)
	_benda("parang", Vector3(-0.6, 0.63, -5.9), parang)
	pemain = Pemain.new()
	pemain.position = Vector3(0, 0, 1.8)
	add_child(pemain)
	pemain.dapat_senter.connect(munculkan_musuh.bind(Vector3(0, 0, 1.2)))
	var lapis := CanvasLayer.new()
	var layar := ColorRect.new()
	layar.set_anchors_preset(Control.PRESET_FULL_RECT)
	layar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layar.shader = load("res://layar.gdshader")
	layar.material = _layar
	lapis.add_child(layar)
	add_child(lapis)


func _process(_dt: float) -> void:
	_layar.set_shader_parameter("luka", pemain.luka)
	_layar.set_shader_parameter("sekarat", float(pemain.mati))


func munculkan_musuh(at: Vector3) -> void:
	musuh = Musuh.new()
	musuh.position = at
	musuh.sasaran = pemain
	add_child(musuh)


func _kotak(at: Vector3, uk: Vector3, warna: Color) -> void:
	_mb.box(Transform3D(Basis(), at), uk, warna)
	var s := CollisionShape3D.new()
	s.shape = BoxShape3D.new()
	s.shape.size = uk
	s.position = at
	_badan.add_child(s)


func _ruang() -> void:
	_kotak(Vector3(0, -0.1, -4), Vector3(5.4, 0.2, 13.4), LANTAI)
	_kotak(Vector3(0, 2.8, -4), Vector3(5.4, 0.2, 13.4), DINDING * 0.8)
	_kotak(Vector3(-2.6, 1.35, 0), Vector3(0.2, 2.7, 5.4), DINDING)
	_kotak(Vector3(2.6, 1.35, 0), Vector3(0.2, 2.7, 5.4), DINDING)
	_kotak(Vector3(0, 1.35, 2.6), Vector3(5, 2.7, 0.2), DINDING)
	# Dinding depan berlubang 1,6 m, lalu lorong.
	for sisi: float in [-1.0, 1.0]:
		_kotak(Vector3(sisi * 1.65, 1.35, -2.6), Vector3(1.7, 2.7, 0.2), DINDING)
		_kotak(Vector3(sisi * 0.9, 1.35, -6.6), Vector3(0.2, 2.7, 8), DINDING)
	_kotak(Vector3(0, 1.35, -10.6), Vector3(1.6, 2.7, 0.2), DINDING)
	_kotak(Vector3(1.9, 0.25, 0.6), Vector3(1, 0.5, 2), KAYU)
	_kotak(Vector3(-2.1, 0.9, -1), Vector3(0.7, 1.8, 1.1), KAYU)
	_kotak(Vector3(-0.6, 0.3, -6), Vector3(0.4, 0.6, 0.4), KAYU)


func _suasana() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.65, 0.85)
	e.ambient_light_energy = ambient
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.15
	e.fog_enabled = true
	e.fog_light_color = Color(0.02, 0.025, 0.035)
	e.fog_density = 0.022
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)


func _benda(act: String, at: Vector3, isi: Node3D) -> void:
	var a := Area3D.new()
	a.position = at
	a.collision_layer = 16
	a.set_meta("act", act)
	var s := CollisionShape3D.new()
	s.shape = SphereShape3D.new()
	s.shape.radius = 0.25
	a.add_child(s)
	a.add_child(isi)
	var l := OmniLight3D.new()
	l.light_energy = 0.35
	l.omni_range = 0.9
	l.position.y = 0.3
	a.add_child(l)
	add_child(a)
