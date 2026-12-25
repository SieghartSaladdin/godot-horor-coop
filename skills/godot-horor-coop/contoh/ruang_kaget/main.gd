class_name Main
extends Node3D
## Kamar 5x5 m, lorong 8 m ke arah -Z. Interkom menyuruh mengikuti panah ke senter di ujung lorong,
## lalu aki di kamar digotong ke panel di ujung lorong. Monster muncul di kamar begitu senter diambil.

const TOMBOL := {"maju": KEY_W, "mundur": KEY_S, "kiri": KEY_A, "kanan": KEY_D, "senter": KEY_F, "pakai": KEY_E}
const DINDING := Color(0.45, 0.43, 0.38)
const LANTAI := Color(0.3, 0.24, 0.2)
const KAYU := Color(0.35, 0.22, 0.13)
const BESI := Color(0.28, 0.3, 0.32)
const PENDAR := Color(0.30, 0.95, 0.50)
const AKI := Vector3(1.75, 0.61, 0.5)
const RUDI_HILANG := " Rudi turun duluan dan tidak menjawab; helmnya di atas peti kayu. Panggil dia."

static var ambient := 0.08
var pemain: Pemain
var musuh: Musuh
var rudi: Musuh
var kejut := Kejutan.new()
var hud := Hud.new()
var disuruh := false
var dipanggil := false
var mencari := false
var menang := false
var panah: MeshInstance3D
var aki: Area3D
var _env := Environment.new()
var _gagang: Node3D
var _gagang_lepas: Node3D
var _lampu_panggil: Node3D
var _lampu_merah: Node3D
var _lampu_hijau: Node3D
var _aki_terpasang: Node3D
var _lampu_kamar: Array[OmniLight3D] = []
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
	aki = _benda("aki", AKI, _isi(Pemain.bentuk_aki(), Vector3(0, -0.11, 0)))
	var helm := MB.new(5)
	helm.blob(Transform3D(), Vector3(0.12, 0.1, 0.14), Color(0.85, 0.6, 0.08), 0.0)
	helm.cyl(Transform3D(Basis(), Vector3(0, -0.03, 0)), 0.16, 0.15, 0.015, 10, Color(0.85, 0.6, 0.08))
	_benda("helm", Vector3(1.85, 0.53, 1.3), _isi(helm))
	_interkom()
	_panel()
	_panah()
	pemain = Pemain.new()
	pemain.main = self
	pemain.position = Vector3(0, 0, 1.8)
	add_child(pemain)
	kejut.main = self
	add_child(kejut)
	var lapis := CanvasLayer.new()
	var layar := ColorRect.new()
	layar.set_anchors_preset(Control.PRESET_FULL_RECT)
	layar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layar.shader = load("res://layar.gdshader")
	layar.material = _layar
	lapis.add_child(layar)
	add_child(lapis)
	add_child(hud)
	hud.tujuan("Jawab interkom yang berkedip")


func _process(_dt: float) -> void:
	if not pemain.punya_senter and pemain.position.z < -6.0 and not kejut.sunyi:
		kejut.sunyi = true    # angin mati selagi mendekati senter; musuhnya baru datang setelah senternya diambil
	_layar.set_shader_parameter("luka", pemain.luka)
	_layar.set_shader_parameter("sekarat", float(pemain.mati))
	_env.ambient_light_energy = ambient * lerpf(0.5, 1.0, smoothstep(0.0, 1.0, pemain.biasa))
	_lampu_panggil.visible = not disuruh and Time.get_ticks_msec() % 900 < 550
	for l: Label in [hud._e, hud._toast, hud._titik]: l.visible = not pemain.terkunci    # tidak menutupi wajahnya
	var benda := pemain.ditunjuk() if not (pemain.mati or menang or pemain.terkunci) else null
	hud.petunjuk(tulisan(benda.get_meta("act")) if benda else ("F / klik  Taruh aki" if pemain.bawa else ""))
	if pemain.mati and not hud.tamat:
		hud.akhir("KAMU MATI", "Lampunya tidak pernah menyala.")


## Tulisan E sebuah benda; kosong berarti belum atau tidak lagi bisa dipakai.
func tulisan(act: String) -> String:
	match act:
		"interkom": return "" if disuruh else "E  Angkat interkom"
		"senter": return "" if mencari else "E  Ambil senter"    # jangan memanggil musuh selagi Rudi mendekat
		"helm": return "E  Panggil Rudi" if disuruh and not dipanggil and not is_instance_valid(musuh) else ""
		"parang": return "E  Ambil parang"
		"aki": return "E  Angkat aki" if disuruh and pemain.punya_senter else ""
		"panel": return "E  Pasang aki" if pemain.bawa else ""
	return ""


func dipakai(act: String, benda: Area3D) -> void:
	match act:
		"interkom":
			disuruh = true
			benda.queue_free()
			_gagang.hide()
			_gagang_lepas.show()
			if pemain.punya_senter:
				hud.ucap("Interkom", "Senternya sudah kamu pegang? Bagus. Bawa aki dari kamar ini ke panel di ujung lorong." + RUDI_HILANG)
				hud.tujuan("Bawa aki dari kamar ke panel di ujung lorong")
			else:
				hud.ucap("Interkom", "Listrik padam. Ikuti panah hijau ke senter. Lalu bawa aki dari kamar ini ke panel di ujung lorong. Kalau ada yang mendekat, sorot." + RUDI_HILANG)
				hud.tujuan("Panggil Rudi di dekat helmnya, lalu ikuti panah hijau ke senter")
				panah.show()
		"senter":
			pemain.punya_senter = true
			panah.hide()
			benda.queue_free()
			var blk := kejut.belakang()
			munculkan_musuh(blk if blk != Vector3.INF else Vector3(0, 0, 1.2))
			if blk != Vector3.INF:
				kejut.datangi(musuh)
			hud.toast("F menyalakan dan mematikan senter")
			hud.tujuan("Bawa aki dari kamar ke panel di ujung lorong" if disuruh else "Jawab interkom yang berkedip di kamar")
		"helm":
			_cari_rudi()
		"parang":
			pemain.punya_parang = true
			benda.queue_free()
			hud.toast("Klik untuk menebas")
		"aki":
			benda.position.y = -50.0
			pemain.atur_bawa(true)
		"panel":
			pemain.atur_bawa(false)
			_menang()


func _cari_rudi() -> void:
	dipanggil = true
	mencari = true
	hud.ucap("Kamu", "Rudi?")
	kejut.sunyi = true
	await get_tree().create_timer(2.5, false).timeout    # sempat menoleh dan tidak menemukan siapa-siapa
	var at := kejut.belakang()
	while at == Vector3.INF:
		await get_tree().create_timer(0.2, false).timeout
		at = kejut.belakang()
	rudi = Musuh.new()
	rudi.ramah = true
	rudi.position = at
	rudi.sasaran = pemain
	add_child(rudi)
	kejut.datangi(rudi)
	await kejut.selesai
	mencari = false
	if menang:
		return
	hud.ucap("Rudi", "Sst! Ini aku. Jangan teriak, yang di lorong datang kalau ada yang mengambil senternya. Aku jaga di sini.")
	hud.tujuan("Bawa aki dari kamar ke panel di ujung lorong" if pemain.punya_senter else "Ikuti panah hijau ke senter")


func taruh_aki() -> void:
	var dari := pemain.position + Vector3.UP * 0.3
	var depan := -pemain.basis.z
	var q := PhysicsRayQueryParameters3D.create(dari, dari + depan * 1.0, 1)
	var kena := get_world_3d().direct_space_state.intersect_ray(q)
	var jauh := 0.7 if kena.is_empty() else maxf(0.0, dari.distance_to(kena.position) - 0.3)
	aki.position = pemain.position + depan * jauh
	aki.position.y = 0.11
	aki.rotation.y = pemain.rotation.y
	pemain.atur_bawa(false)


func _menang() -> void:
	menang = true
	_aki_terpasang.show()
	_lampu_merah.hide()
	_lampu_hijau.show()
	for l in _lampu_kamar: l.show()
	if is_instance_valid(musuh):
		musuh.queue_free()
	hud.akhir("LAMPU MENYALA", "Kamu selamat.")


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
	_kotak(Vector3(1.4, 1.4, -2.46), Vector3(0.24, 0.4, 0.08), BESI)
	_kotak(Vector3(-0.45, 1.35, -10.42), Vector3(0.6, 1.0, 0.16), BESI)
	_kotak(Vector3(-0.45, 0.72, -10.28), Vector3(0.6, 0.06, 0.44), BESI)


func _isi(mb: MB, at := Vector3.ZERO, bahan := "kering") -> Node3D:
	var n := Node3D.new()
	mb.node(n, MB.mat(bahan), Transform3D(Basis(), at))
	return n


func _lampu_kecil(at: Vector3, warna: Color) -> Node3D:
	var mb := MB.new(2)
	mb.box(Transform3D(), Vector3(0.045, 0.045, 0.02), warna)
	var n := _isi(mb, Vector3.ZERO, "nyala")
	n.position = at
	var l := OmniLight3D.new()
	l.light_color = warna
	l.light_energy = 0.5
	l.omni_range = 1.2
	l.position.z = 0.12
	n.add_child(l)
	add_child(n)
	return n


func _interkom() -> void:
	var hitam := Color(0.08, 0.08, 0.09)
	var g := MB.new(8)
	g.box(Transform3D(Basis(), Vector3(-0.05, 1.4, -2.39)), Vector3(0.06, 0.26, 0.06), hitam)
	_gagang = _isi(g)
	add_child(_gagang)
	var h := MB.new(8)
	h.box(Transform3D(Basis(Vector3.BACK, 0.25), Vector3(0.02, 0.85, -2.42)), Vector3(0.06, 0.26, 0.06), hitam)
	h.tube(PackedVector3Array([Vector3(0, 1.24, -2.4), Vector3(-0.03, 1.1, -2.4), Vector3(0.0, 0.96, -2.42)]), PackedFloat32Array([0.008, 0.008, 0.008]), 5, hitam)
	_gagang_lepas = _isi(h)
	add_child(_gagang_lepas)
	_gagang_lepas.hide()
	for n: Node3D in [_gagang, _gagang_lepas]: n.position.x = 1.4
	_lampu_panggil = _lampu_kecil(Vector3(1.47, 1.52, -2.41), Color(1.0, 0.2, 0.12))
	_benda("interkom", Vector3(1.4, 1.4, -2.4), Node3D.new())


func _panel() -> void:
	_lampu_merah = _lampu_kecil(Vector3(-0.6, 1.72, -10.33), Color(1.0, 0.15, 0.1))
	_lampu_hijau = _lampu_kecil(Vector3(-0.3, 1.72, -10.33), Color(0.2, 1.0, 0.35))
	_lampu_hijau.hide()
	_aki_terpasang = _isi(Pemain.bentuk_aki(), Vector3(-0.45, 0.75, -10.2))
	add_child(_aki_terpasang)
	_aki_terpasang.hide()
	_benda("panel", Vector3(-0.45, 1.05, -10.25), Node3D.new(), 0.38)
	for z: float in [0.0, -4.5, -9.0]:
		var l := OmniLight3D.new()
		l.position = Vector3(0, 2.4, z)
		l.omni_range = 6.0
		l.light_energy = 1.4
		l.light_color = Color(1.0, 0.93, 0.8)
		l.visible = false
		add_child(l)
		_lampu_kamar.append(l)


func _panah() -> void:
	var mb := MB.new(6)
	var titik: Array[Vector3] = [Vector3(1.0, 0, -1.7), Vector3(0.1, 0, -2.6)]
	for i in 5: titik.append(Vector3(0.1, 0, -3.9 - i * 1.25))
	for i in titik.size():
		var ke := titik[i + 1] - titik[i] if i + 1 < titik.size() else Vector3.FORWARD
		var x := Transform3D(Basis.looking_at(-ke), titik[i])    # ujung panahnya di +Z
		mb.box(x * Transform3D(Basis(), Vector3(0, 0.014, -0.14)), Vector3(0.09, 0.004, 0.42), PENDAR * 0.55)
		for s: float in [-1.0, 1.0]:
			mb.box(x * Transform3D(Basis.from_euler(Vector3(0, s * -0.72, 0)), Vector3(s * 0.085, 0.014, 0.12)), Vector3(0.09, 0.004, 0.27), PENDAR * 0.55)
	panah = mb.node(self, MB.mat("nyala"))
	panah.hide()


func _suasana() -> void:
	var e := _env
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


func _benda(act: String, at: Vector3, isi: Node3D, jari := 0.25) -> Area3D:
	var a := Area3D.new()
	a.position = at
	a.collision_layer = 16
	a.set_meta("act", act)
	var s := CollisionShape3D.new()
	s.shape = SphereShape3D.new()
	s.shape.radius = jari
	a.add_child(s)
	a.add_child(isi)
	var l := OmniLight3D.new()
	l.light_energy = 0.35
	l.omni_range = 0.9
	l.position.y = 0.3
	a.add_child(l)
	add_child(a)
	return a
