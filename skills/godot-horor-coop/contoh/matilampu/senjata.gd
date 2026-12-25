class_name Senjata
extends Node3D
## Senjata orang pertama (anak kamera) dan perakit model senjata untuk pemain lain.
## Model: gagang di titik asal sejajar Y, laras ke -Z, kepala kapak ke +Y.

const MAG := [0, 12, 6]
const JEDA := [0.55, 0.22, 0.9]
const ISI := [0.0, 1.4, 2.2]
const MONCONG := [Vector3.ZERO, Vector3(0, 0.055, -0.19), Vector3(0, 0.052, -0.68)]
const PUTAR_KIRI := -0.95   # punggung tangan di atas senter, jari melingkar ke bawah
const LAPIS := 2  # layer visual khusus viewmodel, supaya cahaya pengisi tidak bocor ke dunia

const BESI := Color(0.2, 0.2, 0.22)
const HITAM := Color(0.09, 0.09, 0.1)
const KAYU := Color(0.36, 0.19, 0.09)

# [waktu, geser, putar(euler)]
const AYUN := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.05, Vector3(0.06, 0.1, 0.04), Vector3(0.35, -0.3, -0.45)], [0.17, Vector3(-0.26, -0.02, -0.12), Vector3(-0.75, 0.55, 1.15)], [0.26, Vector3(-0.32, -0.14, -0.06), Vector3(-0.95, 0.7, 1.45)], [0.5, Vector3.ZERO, Vector3.ZERO]]
const ISI_PISTOL := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.16, Vector3(-0.07, 0.06, 0.03), Vector3(0.45, 0.25, 0.45)], [0.7, Vector3(-0.07, 0.05, 0.03), Vector3(0.4, 0.25, 0.4)], [0.8, Vector3(-0.05, 0.03, 0.05), Vector3(0.15, 0.1, 0.15)], [1.0, Vector3.ZERO, Vector3.ZERO]]
const ISI_KIRI := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.3, Vector3(0.02, -0.3, 0.05), Vector3(-0.3, 0, 0)], [0.45, Vector3(0.2, -0.22, 0.04), Vector3(0.2, 0, 0)], [0.64, Vector3(0.22, -0.05, 0.04), Vector3(0.3, 0, 0)], [0.72, Vector3(0.22, -0.07, 0.04), Vector3(0.3, 0, 0)], [1.0, Vector3.ZERO, Vector3.ZERO]]
const ISI_SHOTGUN := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.12, Vector3(-0.05, 0.05, 0.03), Vector3(0.22, 0.2, -0.55)], [0.8, Vector3(-0.05, 0.05, 0.03), Vector3(0.22, 0.2, -0.55)], [0.9, Vector3.ZERO, Vector3.ZERO], [1.0, Vector3.ZERO, Vector3.ZERO]]

static var _mats := {}

var _dasar: Array[Transform3D] = [
	Transform3D(Basis.from_euler(Vector3(-0.85, 0.35, -0.3)), Vector3(0.27, -0.2, -0.46)),
	Transform3D(Basis.from_euler(Vector3(0.03, 0.08, 0.0)), Vector3(0.13, -0.135, -0.38)),
	Transform3D(Basis.from_euler(Vector3(0.05, 0.08, 0.0)), Vector3(0.15, -0.155, -0.4)),
]
var _dasar_kiri := Transform3D(Basis.from_euler(Vector3(0.06, -0.12, 0.0)), Vector3(-0.2, -0.135, -0.42))
var _pivot: Array[Node3D] = []
var _model: Array[Node3D] = []
var _kiri: Node3D        # tangan kiri + senter (kapak dan pistol)
var _kiri_sg: Node3D     # tangan kiri di pompa shotgun
var _peluru: Node3D
var _lengan_ka: Node3D
var _lengan_ki: Node3D
var _nadi: Array[Vector3] = []   # pergelangan kanan per senjata, dalam ruang pivot
var _lensa: Array[Node3D] = []
var _isi_cahaya: OmniLight3D
var putus := 0    # sama dengan Player.putus
var _ada := true
var _punya_senter := false
var _bawa := false
var _jeriken: Node3D
var _kepal_jeriken: Array[Node3D] = []    # kiri, kanan
var _w := 0
var _t := 9.0            # detik sejak tembakan terakhir
var _isi_t := -1.0
var _angkat := 1.0
var _sway := Vector2.ZERO


static func _mat(kind: String, vm: bool) -> StandardMaterial3D:
	if not vm:
		return MB.mat(kind)
	if not _mats.has(kind):
		var m: StandardMaterial3D = MB.mat(kind).duplicate()
		# Digambar lebih dekat ke kamera supaya laras tidak masuk dinding, tanpa mengubah cahayanya.
		m.use_z_clip_scale = true
		m.z_clip_scale = 0.3
		m.use_fov_override = true
		m.fov_override = 55.0
		m.metallic = minf(m.metallic, 0.35)
		_mats[kind] = m
	return _mats[kind]


static func _pasang(m: MB, induk: Node, kind: String, vm: bool) -> MeshInstance3D:
	var mi := m.node(induk, _mat(kind, vm))
	if vm:
		mi.layers = LAPIS
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _p(x: float, y: float, z: float, rx := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, rx), Vector3(x, y, z))


static func _ke_depan(x: float, y: float, z: float) -> Transform3D:
	return _p(x, y, z, -PI / 2)


## Model tanpa tangan. Anak "geser" = slide/pompa, "mag" = magasin.
static func model(w: int, vm := false) -> Node3D:
	var akar := Node3D.new()
	var geser := Node3D.new()
	geser.name = "geser"
	akar.add_child(geser)
	var b := MB.new(3 + w)
	var k := MB.new(13 + w)
	var g := MB.new(23 + w)
	match w:
		0:
			_kapak(b, k)
		1:
			# rangka, pelatuk, gagang
			b.box(_p(0, 0.03, -0.062), Vector3(0.025, 0.022, 0.18), HITAM)
			b.box(_p(0, 0.012, -0.075), Vector3(0.008, 0.005, 0.055), HITAM)
			b.box(_p(0, 0.022, -0.102), Vector3(0.008, 0.024, 0.005), HITAM)
			b.box(_p(0, 0.02, -0.06, 0.3), Vector3(0.006, 0.022, 0.006), BESI)
			b.box(_p(0, -0.025, 0.012, -0.24), Vector3(0.024, 0.115, 0.046), HITAM)
			for s: float in [-1.0, 1.0]:
				k.box(_p(s * 0.0135, -0.022, 0.012, -0.24), Vector3(0.005, 0.085, 0.036), KAYU)
				b.box(_p(s * 0.0165, -0.022, 0.012, -0.24), Vector3(0.002, 0.008, 0.008), BESI * 1.6)
			b.box(_p(0, 0.06, 0.036, 0.5), Vector3(0.008, 0.024, 0.008), BESI)
			# slide dengan alur, lubang selongsong, pisir
			g.box(_p(0, 0.057, -0.074), Vector3(0.028, 0.032, 0.2), BESI * 1.25)
			g.box(_p(0, 0.0735, -0.074), Vector3(0.018, 0.004, 0.196), BESI * 1.6)
			for i in 5:
				g.box(_p(0, 0.057, 0.018 - i * 0.008), Vector3(0.0295, 0.024, 0.003), HITAM)
			g.box(_p(0.0125, 0.066, -0.07), Vector3(0.005, 0.012, 0.04), Color(0.55, 0.42, 0.18))
			g.box(_p(0, 0.079, -0.165), Vector3(0.004, 0.01, 0.01), Color(0.8, 0.75, 0.6))
			for s: float in [-1.0, 1.0]:
				g.box(_p(s * 0.007, 0.079, 0.018), Vector3(0.006, 0.01, 0.008), HITAM)
			g.cyl(_ke_depan(0, 0.057, -0.172), 0.0095, 0.0095, 0.008, 8, HITAM * 0.4)
			var mag := Node3D.new()
			mag.name = "mag"
			akar.add_child(mag)
			var m := MB.new(5)
			m.box(_p(0, -0.03, 0.013, -0.24), Vector3(0.017, 0.12, 0.034), BESI * 1.3)
			m.box(_p(0, -0.09, 0.027, -0.24), Vector3(0.028, 0.012, 0.052), HITAM)
			_pasang(m, mag, "logam", vm)
		2:
			b.box(_p(0, 0.036, -0.08), Vector3(0.042, 0.062, 0.21), BESI * 1.5)
			b.box(_p(0, 0.0685, -0.08), Vector3(0.026, 0.004, 0.2), BESI * 2.0)
			b.box(_p(0.0215, 0.045, -0.085), Vector3(0.002, 0.02, 0.075), HITAM * 0.6)
			b.box(_p(0, 0.004, -0.045), Vector3(0.012, 0.006, 0.075), HITAM)
			b.box(_p(0, 0.018, -0.082), Vector3(0.012, 0.032, 0.006), HITAM)
			b.cyl(_ke_depan(0, 0.052, -0.18), 0.0145, 0.0135, 0.5, 8, BESI * 1.2)
			b.cyl(_ke_depan(0, 0.052, -0.679), 0.0095, 0.0095, 0.002, 8, HITAM * 0.3)
			b.cyl(_ke_depan(0, 0.023, -0.18), 0.0135, 0.0135, 0.4, 8, HITAM * 1.3)
			b.box(_p(0, 0.037, -0.565), Vector3(0.024, 0.05, 0.014), HITAM)
			b.box(_p(0, 0.07, -0.665), Vector3(0.005, 0.009, 0.005), Color(0.85, 0.7, 0.3))
			# popor: leher melengkung lalu bantalan karet
			k.box(_p(0, 0.012, 0.055, -0.42), Vector3(0.036, 0.046, 0.12), KAYU)
			k.box(_p(0, -0.03, 0.2, -0.16), Vector3(0.04, 0.085, 0.2), KAYU * 1.1)
			k.box(_p(0, -0.046, 0.302, -0.16), Vector3(0.042, 0.1, 0.016), HITAM)
			# pompa beralur
			var p := MB.new(6)
			p.cyl(_ke_depan(0, 0.023, -0.36), 0.025, 0.025, 0.15, 8, KAYU * 1.25)
			for i in 6:
				p.cyl(_ke_depan(0, 0.023, -0.372 - i * 0.022), 0.0272, 0.0272, 0.01, 8, KAYU * 0.7)
			_pasang(p, geser, "kering", vm)
		3:
			Game.jeriken(b, _p(0, -0.42, -0.12))
	if not b.is_empty():
		_pasang(b, akar, "logam", vm)
	if not k.is_empty():
		_pasang(k, akar, "kering", vm)
	if not g.is_empty():
		_pasang(g, geser, "logam", vm)
	return akar


static func _kapak(b: MB, k: MB) -> void:
	var gagang := Color(0.55, 0.36, 0.16)
	k.cyl(_p(0, -0.13, 0.004, 0.03), 0.0165, 0.0145, 0.34, 7, gagang)
	k.cyl(_p(0, 0.2, 0.002), 0.0145, 0.014, 0.34, 7, gagang * 0.9)
	k.cyl(_p(0, -0.135, 0.004), 0.02, 0.018, 0.03, 7, gagang * 0.7)
	# Kepala kapak: badan merah pemadam, mata terang yang sudah somplak.
	var cat_ := Color(0.50, 0.07, 0.05)
	b.box(_p(0, 0.47, -0.012), Vector3(0.034, 0.075, 0.075), cat_)
	b.box(_p(0, 0.47, 0.05), Vector3(0.022, 0.04, 0.06), cat_ * 0.8, 0.7)
	for s: float in [-1.0, 1.0]:
		var pusat := Vector3(0, 0.47, -0.09)
		b.quad(Vector3(s * 0.016, 0.435, -0.045), Vector3(s * 0.016, 0.505, -0.045), Vector3(s * 0.006, 0.54, -0.115), Vector3(s * 0.006, 0.395, -0.115), cat_ * 1.1, pusat)
		b.quad(Vector3(s * 0.006, 0.395, -0.115), Vector3(s * 0.006, 0.54, -0.115), Vector3(0, 0.552, -0.142), Vector3(0, 0.383, -0.142), Color(0.72, 0.72, 0.70), pusat)
	b.quad(Vector3(-0.016, 0.505, -0.045), Vector3(0.016, 0.505, -0.045), Vector3(0.0, 0.552, -0.142), Vector3(0.0, 0.552, -0.142), cat_ * 1.3, Vector3(0, 0.47, -0.09))
	b.quad(Vector3(-0.016, 0.435, -0.045), Vector3(0.016, 0.435, -0.045), Vector3(0.0, 0.383, -0.142), Vector3(0.0, 0.383, -0.142), cat_ * 0.6, Vector3(0, 0.47, -0.09))


## Kepalan menggenggam sumbu Y. sisi 1 = tangan kanan, -1 = kiri.
static func _kepal(m: MB, xf: Transform3D, kulit: Color, sisi: float, telunjuk_lurus := false) -> void:
	var v := func(x: float, y: float, z: float) -> Vector3: return xf * Vector3(x * sisi, y, z)
	var kotak := func(x: float, y: float, z: float, s: Vector3, c: Color) -> void:
		m.box(xf * Transform3D(Basis.IDENTITY, Vector3(x * sisi, y, z)), s, c)
	kotak.call(0.03, -0.002, 0.012, Vector3(0.026, 0.084, 0.066), kulit)
	kotak.call(0.012, -0.004, 0.042, Vector3(0.05, 0.076, 0.024), kulit * 0.95)
	for i in 4:
		var y := 0.033 - i * 0.0205
		var r := 0.0112 - 0.0009 * absf(i - 1.0)
		var c := kulit * (1.0 - 0.05 * (i % 2))
		c.a = 1.0
		if i == 0 and telunjuk_lurus:
			m.tube(PackedVector3Array([v.call(0.036, y, -0.014), v.call(0.031, y + 0.002, -0.046), v.call(0.012, y, -0.066), v.call(0.002, y, -0.062)]), PackedFloat32Array([r, r, r * 0.9, 0.002]), 6, c)
			continue
		m.tube(PackedVector3Array([v.call(0.04, y, -0.006), v.call(0.034, y, -0.034), v.call(0.004, y, -0.046), v.call(-0.022, y, -0.034), v.call(-0.027, y, -0.01), v.call(-0.025, y, 0.004), v.call(-0.024, y, 0.007)]), PackedFloat32Array([r, r * 1.08, r, r, r * 0.95, r * 0.8, 0.002]), 6, c)
		kotak.call(-0.0355, y, -0.002, Vector3(0.003, 0.011, 0.01), kulit.lerp(Color(0.95, 0.75, 0.68), 0.5))
	m.tube(PackedVector3Array([v.call(0.012, 0.022, 0.045), v.call(-0.018, 0.04, 0.034), v.call(-0.027, 0.049, 0.006), v.call(-0.022, 0.05, -0.022), v.call(-0.018, 0.049, -0.03)]), PackedFloat32Array([0.015, 0.0145, 0.0125, 0.011, 0.002]), 6, kulit)


## Pergelangan + lengan jaket: pergelangan di titik asal, siku ke +Z.
func _lengan(kulit: Color, baju: Color) -> Node3D:
	var m := MB.new(60)
	m.tube(PackedVector3Array([Vector3(0, 0, -0.012), Vector3(0, 0, 0.09)]), PackedFloat32Array([0.026, 0.03]), 7, kulit)
	m.tube(PackedVector3Array([Vector3(0, 0, 0.035), Vector3(0, 0, 0.037), Vector3(0, 0, 0.078), Vector3(0, 0, 0.08)]), PackedFloat32Array([0.028, 0.041, 0.043, 0.036]), 8, baju * 0.6)
	var pts := PackedVector3Array()
	var rad := PackedFloat32Array([0.039, 0.046, 0.043, 0.051, 0.048, 0.057, 0.06, 0.06])
	for i in rad.size():
		pts.append(Vector3(0, 0, 0.078 + i * 0.09))
	m.tube(pts, rad, 8, baju)
	return _pasang(m, self, "kering", true)


## Siku diam di bawah layar, jadi lengan tetap masuk akal sekeras apa pun tangannya berayun.
static func _arah_lengan(n: Node3D, pergelangan: Vector3, siku: Vector3) -> void:
	n.transform = Transform3D(Basis.looking_at(pergelangan - siku), pergelangan)


## Senter: silinder ke -Z dengan lensa yang bisa dinyalakan.
func _senter(m: MB, induk: Node3D, pos: Vector3, skala := 1.0) -> void:
	var xf := func(z: float) -> Transform3D: return _ke_depan(pos.x, pos.y, pos.z + z * skala)
	m.cyl(xf.call(0.085), 0.017 * skala, 0.017 * skala, 0.15 * skala, 8, Color(0.55, 0.12, 0.08))
	m.cyl(xf.call(0.09), 0.0185 * skala, 0.0185 * skala, 0.014 * skala, 8, HITAM)
	m.cyl(xf.call(-0.065), 0.018 * skala, 0.03 * skala, 0.035 * skala, 8, HITAM * 1.6)
	m.cyl(xf.call(-0.1), 0.031 * skala, 0.031 * skala, 0.02 * skala, 8, BESI * 2.0)
	var l := MB.new()
	l.cyl(xf.call(-0.119), 0.026 * skala, 0.026 * skala, 0.004 * skala, 8, Color(1, 0.95, 0.8))
	_lensa.append(_pasang(l, induk, "nyala", true))


## Senter di tangan tokoh lain, dipasang ke Body.hand(). Berkasnya tetap dipancarkan SpotLight pemiliknya.
static func model_senter() -> Node3D:
	var n := Node3D.new()
	var m := MB.new(60)
	m.cyl(_ke_depan(0, 0, 0.085), 0.017, 0.017, 0.15, 8, Color(0.55, 0.12, 0.08))
	m.cyl(_ke_depan(0, 0, -0.065), 0.018, 0.03, 0.035, 8, HITAM * 1.6)
	m.cyl(_ke_depan(0, 0, -0.1), 0.031, 0.031, 0.02, 8, BESI * 2.0)
	_pasang(m, n, "kering", false)
	var l := MB.new()
	l.cyl(_ke_depan(0, 0, -0.119), 0.026, 0.026, 0.004, 8, Color(1.6, 1.5, 1.2))
	_pasang(l, n, "nyala", false)
	return n


func setup(look: Dictionary) -> void:
	var kulit: Color = look.get("kulit", Color(0.72, 0.5, 0.36))
	var baju: Color = look.get("baju", Color(0.22, 0.27, 0.2))
	_lengan_ka = _lengan(kulit, baju)
	_lengan_ki = _lengan(kulit, baju)
	for w in 3:
		var pv := Node3D.new()
		add_child(pv)
		_pivot.append(pv)
		_model.append(model(w, true))
		pv.add_child(_model[w])
		var h := MB.new(40 + w)
		var pegang: Transform3D = [Transform3D(Basis.IDENTITY, Vector3(0, -0.016, 0)), _p(0, -0.013, 0.012, -0.24), _p(0, -0.004, 0.045, -0.5)][w]
		_kepal(h, pegang, kulit, 1.0, w > 0)
		_nadi.append(pegang * Vector3(0.016, -0.008, 0.05))
		_pasang(h, pv, "kering", true)

	_kiri = Node3D.new()
	add_child(_kiri)
	var k := MB.new(50)
	_senter(k, _kiri, Vector3(0, 0, -0.065))
	_kepal(k, Transform3D(Basis(Vector3.BACK, PUTAR_KIRI), Vector3.ZERO) * _p(0, 0, 0, -PI / 2), kulit, -1.0)
	_pasang(k, _kiri, "kering", true)

	# Shotgun butuh dua tangan: senternya dilakban di samping tabung peluru.
	_kiri_sg = Node3D.new()
	_pivot[2].add_child(_kiri_sg)
	var s := MB.new(51)
	var telapak := Transform3D(Basis(Vector3.BACK, 1.15) * Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.02, -0.435))
	_kepal(s, telapak.scaled_local(Vector3(1.12, 1.0, 1.12)), kulit, -1.0)
	_pasang(s, _kiri_sg, "kering", true)
	var t := MB.new(52)
	_senter(t, _pivot[2], Vector3(-0.036, 0.03, -0.55), 0.75)
	for z: float in [-0.535, -0.505]:
		t.box(_p(-0.018, 0.034, z), Vector3(0.072, 0.052, 0.014), Color(0.6, 0.6, 0.57))
	_pasang(t, _pivot[2], "kering", true)
	_peluru = Node3D.new()
	_kiri_sg.add_child(_peluru)
	var c := MB.new(53)
	c.cyl(_ke_depan(0.004, 0.05, -0.41), 0.0105, 0.0105, 0.05, 8, Color(0.75, 0.08, 0.05))
	c.cyl(_ke_depan(0.004, 0.05, -0.4), 0.0112, 0.0112, 0.014, 8, Color(0.8, 0.62, 0.25))
	_pasang(c, _peluru, "kering", true)

	_isi_cahaya = OmniLight3D.new()
	_isi_cahaya.light_cull_mask = LAPIS
	_isi_cahaya.position = Vector3(-0.15, 0.3, 0.15)
	_isi_cahaya.omni_range = 2.0
	_isi_cahaya.light_color = Color(1, 0.93, 0.82)
	add_child(_isi_cahaya)

	_jeriken = Node3D.new()
	add_child(_jeriken)
	var j := MB.new(54)
	Game.jeriken(j, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, -0.3, 0)))
	_pasang(j, _jeriken, "kering", true)
	for x: float in [-1.0, 1.0]:
		var kepal := Node3D.new()
		_jeriken.add_child(kepal)
		_kepal_jeriken.append(kepal)
		var t2 := MB.new(55)
		_kepal(t2, Transform3D(Basis(Vector3.BACK, x * -0.35) * Basis(Vector3.RIGHT, -0.7), Vector3(x * 0.178, -0.02, 0.07)), kulit, x)
		_pasang(t2, kepal, "kering", true)
	pakai(-1, false)


## w = -1: tangan kanan kosong. senter = tangan kiri memegang senter. bawa = dua tangan memeluk jeriken.
func pakai(w: int, senter := true, bawa := false) -> void:
	_bawa = bawa
	_ada = w >= 0 and not bawa
	_punya_senter = senter and not bawa
	_w = w if _ada else 0
	_lengan_ka.visible = _ada or bawa
	_lengan_ki.visible = _punya_senter or bawa or _w == 2
	scale.x = 1.0
	_angkat = 1.0
	_t = 9.0
	_isi_t = -1.0
	for i in 3:
		_pivot[i].visible = _ada and i == _w
	_kiri.visible = _punya_senter and _w != 2
	_jeriken.visible = bawa


func tembak() -> void:
	_t = 0.0
	if _w > 0:
		kilat(_pivot[_w], MONCONG[_w], _w, true)


func isi() -> void:
	_isi_t = 0.0


static func _kunci(t: float, kunci: Array) -> Transform3D:
	for i in range(1, kunci.size()):
		var a: Array = kunci[i - 1]
		var b: Array = kunci[i]
		if t < b[0]:
			var k := smoothstep(a[0], b[0], t)
			return Transform3D(Basis.from_euler((a[2] as Vector3).lerp(b[2], k)), (a[1] as Vector3).lerp(b[1], k))
	return Transform3D.IDENTITY


## stride = hitungan langkah, laju 0..1, putar = kecepatan menoleh (rad/dtk). senter = terangnya saat ini,
## menyala = saklarnya: lampu yang sedang tersendat tetap dipegang.
func animate(dt: float, stride: float, laju: float, putar: Vector2, senter: float, menyala: bool) -> void:
	_t += dt
	_angkat *= exp(-dt * 9.0)
	_sway = _sway.lerp((putar * 0.012).limit_length(0.05), 1.0 - exp(-dt * 11.0))
	var napas := sin(Time.get_ticks_msec() * 0.0016) * 0.0022
	var goyang := Vector3(sin(stride * PI) * 0.011 * laju - _sway.x, -absf(sin(stride * PI)) * 0.011 * laju + napas + _sway.y, 0)
	var induk := Transform3D(Basis.from_euler(Vector3(_sway.y * 1.4 - _angkat * 0.7, _sway.x * 1.6, -_sway.x * 1.5)), goyang + Vector3(0, -_angkat * 0.3, 0))
	var gerak := Transform3D.IDENTITY
	var geser := 0.0
	var kiri := Transform3D.IDENTITY
	match _w:
		0:
			gerak = _kunci(_t, AYUN)
		1:
			var r := exp(-_t * 15.0)
			gerak = Transform3D(Basis(Vector3.RIGHT, r * 0.24), Vector3(0, r * 0.016, r * 0.05))
			geser = 0.032 * maxf(0.0, 1.0 - _t / 0.1)
		2:
			var r := exp(-_t * 8.0)
			var pompa := sin(PI * clampf((_t - 0.32) / 0.42, 0.0, 1.0))
			gerak = Transform3D(Basis.from_euler(Vector3(r * 0.3 + pompa * 0.07, 0, pompa * 0.1)), Vector3(0, r * 0.02 - pompa * 0.012, r * 0.11 + pompa * 0.015))
			geser = pompa * 0.095
	_peluru.visible = false
	if _isi_t >= 0.0:
		_isi_t += dt / ISI[_w]
		var k := _isi_t
		if k >= 1.0:
			_isi_t = -1.0
		elif _w == 1:
			gerak = _kunci(k, ISI_PISTOL) * gerak
			kiri = _kunci(k, ISI_KIRI)
			var mag: Node3D = _model[1].get_node("mag")
			mag.visible = k < 0.3 or k > 0.45
			mag.position = Vector3(0, -1, 0.245) * (0.3 * smoothstep(0.14, 0.3, k) if k < 0.4 else 0.16 * (1.0 - smoothstep(0.45, 0.64, k)))
			geser = 0.032 * sin(PI * clampf((k - 0.74) / 0.12, 0.0, 1.0))
		elif _w == 2:
			gerak = _kunci(k, ISI_SHOTGUN) * gerak
			var muat := smoothstep(0.08, 0.16, k) * (1.0 - smoothstep(0.76, 0.84, k))
			var daur := fposmod((k - 0.14) / 0.155, 1.0)
			# tangan kiri turun mengambil peluru lalu mendorongnya ke bawah rumah mekanik, berulang
			kiri.origin = Vector3(-0.015, -0.055 - 0.13 * absf(cos(PI * daur)), 0.3 - 0.05 * sin(PI * daur)) * muat
			_peluru.visible = muat > 0.9 and daur < 0.62
			geser = 0.095 * sin(PI * clampf((k - 0.86) / 0.12, 0.0, 1.0))
	if _isi_t < 0.0:
		var mag: Node3D = _model[1].get_node("mag")
		mag.visible = true
		mag.position = Vector3.ZERO
	_pivot[_w].transform = induk * _dasar[_w] * gerak if _w != 0 else induk * _ayun_dunia(gerak)
	_model[_w].get_node("geser").position.z = geser
	_kiri.transform = induk * Transform3D(kiri.basis, kiri.origin) * _dasar_kiri
	_kiri_sg.transform = Transform3D(Basis.IDENTITY, kiri.origin + Vector3(0, 0, geser))
	_arah_lengan(_lengan_ka, _pivot[_w].transform * _nadi[_w], Vector3(0.44, -0.42, -0.06))
	_arah_lengan(_lengan_ki, _kiri.transform * Vector3(-0.022, 0.0, 0.04).rotated(Vector3.BACK, PUTAR_KIRI) if _w != 2 else _pivot[2].transform * _kiri_sg.transform * Vector3(-0.02, -0.018, -0.385), Vector3(-0.42, -0.4, -0.08) if _w != 2 else Vector3(-0.2, -0.5, -0.15))
	for l in _lensa:
		l.visible = senter > 0.05
	if _bawa:
		_jeriken.transform = induk * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, -0.2 - absf(sin(stride * PI)) * 0.012 * laju, -0.46))
		_arah_lengan(_lengan_ka, _jeriken.transform * Vector3(0.21, -0.05, 0.11), Vector3(0.42, -0.5, -0.02))
		_arah_lengan(_lengan_ki, _jeriken.transform * Vector3(-0.21, -0.05, 0.11), Vector3(-0.42, -0.5, -0.02))
		_lengan_ki.visible = putus != 2
		_kepal_jeriken[0].visible = putus != 2
		_lengan_ka.visible = putus != 3
		_kepal_jeriken[1].visible = putus != 3
	elif putus > 0:
		# Tangan yang tersisa memegang senter atau senjata; dicerminkan kalau barangnya biasa di tangan yang hilang.
		var pegang_senter := menyala
		_kiri.visible = pegang_senter
		_lengan_ki.visible = pegang_senter
		_pivot[_w].visible = _ada and not pegang_senter
		_lengan_ka.visible = _ada and not pegang_senter
		scale.x = -1.0 if (putus == 2) == pegang_senter else 1.0
	_isi_cahaya.light_energy = 0.05 + 0.5 * senter


## Ayunan kapak dihitung dalam ruang kamera, bukan ruang gagang, supaya busurnya melintasi layar.
func _ayun_dunia(gerak: Transform3D) -> Transform3D:
	var d := _dasar[0]
	return Transform3D(gerak.basis * d.basis, d.origin + gerak.origin)


## Kilat moncong + cahaya sesaat; dipakai viewmodel dan pemain lain.
static func kilat(induk: Node3D, pos: Vector3, w: int, vm := false) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.z = randf() * TAU
	induk.add_child(n)
	var b := 1.0 if w == 1 else 1.7
	var m := MB.new(randi())
	m.cyl(_ke_depan(0, 0, 0), 0.018 * b, 0.0, 0.13 * b, 6, Color(1, 0.95, 0.7))
	for i in 5:
		var a := TAU * i / 5.0
		m.cyl(Transform3D(Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, -0.5), Vector3(0, 0, -0.01)), 0.012 * b, 0.0, randf_range(0.05, 0.09) * b, 4, Color(1, 0.62, 0.2))
	var mi := _pasang(m, n, "nyala", vm)
	var o := OmniLight3D.new()
	o.position.z = -0.1
	o.light_color = Color(1, 0.72, 0.38)
	o.light_energy = 2.5 * b
	o.omni_range = 11.0
	o.shadow_enabled = Net.cfg.kualitas == 1
	n.add_child(o)
	var tw := n.create_tween()
	tw.tween_interval(0.045)
	tw.tween_callback(mi.hide)
	tw.tween_property(o, "light_energy", 0.0, 0.06)
	tw.tween_callback(n.queue_free)
