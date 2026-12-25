class_name MB
extends RefCounted
## Perakit mesh low-poly. Semua bentuk masuk ke satu ArrayMesh flat-shaded dengan warna vertex,
## jadi satu ruangan penuh perabot cukup satu draw call.

const UV_SCALE := 0.5

static var _mats := {}

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _u := PackedVector2Array()
var _r := RandomNumberGenerator.new()


func _init(seed_ := 1) -> void:
	_r.seed = seed_


func is_empty() -> bool:
	return _v.is_empty()


func _shade(col: Color) -> Color:
	var k := 1.0 + _r.randf_range(-0.07, 0.07)
	return Color(col.r * k, col.g * k, col.b * k, col.a)


## Segitiga yang selalu menghadap menjauhi `center`.
func tri(a: Vector3, b: Vector3, c: Vector3, col: Color, center: Vector3) -> void:
	var n := Plane(a, b, c).normal
	if n.length_squared() < 0.5:
		return
	if n.dot((a + b + c) / 3.0 - center) < 0.0:
		var t := b
		b = c
		c = t
		n = -n
	var ax := n.abs()
	for p: Vector3 in [a, b, c]:
		_v.append(p)
		_n.append(n)
		_c.append(col)
		if ax.x >= ax.y and ax.x >= ax.z:
			_u.append(Vector2(p.z, -p.y) * UV_SCALE)
		elif ax.y >= ax.z:
			_u.append(Vector2(p.x, p.z) * UV_SCALE)
		else:
			_u.append(Vector2(p.x, -p.y) * UV_SCALE)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, center: Vector3) -> void:
	var s := _shade(col)
	tri(a, b, c, s, center)
	tri(a, c, d, s, center)


## Kotak dengan titik pusat di xf. `taper` mengecilkan sisi atas (1 = lurus).
func box(xf: Transform3D, size: Vector3, col: Color, taper := 1.0) -> void:
	var h := size * 0.5
	var p: Array[Vector3] = []
	for y: float in [-1.0, 1.0]:
		var k := taper if y > 0.0 else 1.0
		for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.append(xf * Vector3(s.x * h.x * k, y * h.y, s.y * h.z * k))
	var c := xf.origin
	quad(p[0], p[1], p[2], p[3], col, c)
	quad(p[4], p[5], p[6], p[7], col, c)
	for i in 4:
		var j := (i + 1) % 4
		quad(p[i], p[j], p[j + 4], p[i + 4], col, c)


## Silinder/kerucut sepanjang +Y lokal, alasnya di titik asal xf.
func cyl(xf: Transform3D, r0: float, r1: float, h: float, sides: int, col: Color) -> void:
	var c := xf * Vector3(0, h * 0.5, 0)
	var lo := xf.origin
	var hi := xf * Vector3(0, h, 0)
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var da := Vector3(cos(a), 0, sin(a))
		var db := Vector3(cos(b), 0, sin(b))
		quad(xf * (da * r0), xf * (db * r0), xf * (db * r1 + Vector3(0, h, 0)), xf * (da * r1 + Vector3(0, h, 0)), col, c)
		tri(lo, xf * (da * r0), xf * (db * r0), col, c)
		tri(hi, xf * (da * r1 + Vector3(0, h, 0)), xf * (db * r1 + Vector3(0, h, 0)), col, c)


## Gumpalan organik: ikosfer yang digeser noise. detail 0 = 20 sisi, 1 = 80, 2 = 320.
func blob(xf: Transform3D, radii: Vector3, col: Color, amp := 0.18, detail := 1) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = _r.randi()
	noise.frequency = 0.9
	var t := (1.0 + sqrt(5.0)) / 2.0
	var pts: Array[Vector3] = [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	var idx := [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	var faces: Array[PackedVector3Array] = []
	for i in range(0, idx.size(), 3):
		faces.append(PackedVector3Array([pts[idx[i]].normalized(), pts[idx[i + 1]].normalized(), pts[idx[i + 2]].normalized()]))
	for _k in detail:
		var next: Array[PackedVector3Array] = []
		for f in faces:
			var ab := (f[0] + f[1]).normalized()
			var bc := (f[1] + f[2]).normalized()
			var ca := (f[2] + f[0]).normalized()
			next.append(PackedVector3Array([f[0], ab, ca]))
			next.append(PackedVector3Array([f[1], bc, ab]))
			next.append(PackedVector3Array([f[2], ca, bc]))
			next.append(PackedVector3Array([ab, bc, ca]))
		faces = next
	for f in faces:
		var q: Array[Vector3] = []
		for d in f:
			q.append(xf * (d * radii * (1.0 + amp * 2.0 * noise.get_noise_3dv(d * 1.6))))
		tri(q[0], q[1], q[2], _shade(col), xf.origin)


## Selang mengikuti titik-titik `pts` dengan jari-jari per titik.
func tube(pts: PackedVector3Array, radii: PackedFloat32Array, sides: int, col: Color) -> void:
	var rings: Array[PackedVector3Array] = []
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var up := Vector3.RIGHT if absf(d.y) > 0.9 else Vector3.UP
		var s := d.cross(up).normalized()
		var t := s.cross(d)
		var ring := PackedVector3Array()
		for k in sides:
			var a := TAU * k / sides
			ring.append(pts[i] + (s * cos(a) + t * sin(a)) * radii[i])
		rings.append(ring)
	for i in pts.size() - 1:
		var mid := (pts[i] + pts[i + 1]) * 0.5
		for k in sides:
			var j := (k + 1) % sides
			quad(rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k], col, mid)


func mesh(material: Material = null) -> ArrayMesh:
	var m := ArrayMesh.new()
	if _v.is_empty():
		return m
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = _n
	arr[Mesh.ARRAY_COLOR] = _c
	arr[Mesh.ARRAY_TEX_UV] = _u
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, material if material else mat("kering"))
	return m


## Buat MeshInstance3D dari isi perakit ini dan pasang di `parent`.
func node(parent: Node, material: Material = null, xf := Transform3D.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(material)
	mi.transform = xf
	parent.add_child(mi)
	return mi


## Material bersama: "kering", "basah" (daging/darah mengilap), "logam", "nyala" (tanpa cahaya).
static func mat(kind: String) -> StandardMaterial3D:
	if _mats.has(kind):
		return _mats[kind]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	if ResourceLoader.exists("res://assets/tex/grunge.png"):
		m.albedo_texture = load("res://assets/tex/grunge.png")
	m.roughness = 0.9
	match kind:
		"basah":
			m.roughness = 0.28
			m.metallic_specular = 0.75
		"logam":
			m.roughness = 0.45
			m.metallic = 0.7
		"nyala":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_texture = null
	_mats[kind] = m
	return m
