class_name Level
extends Node3D
## Tiga area dari peta ASCII: dinding, pintu, lampu, perabot, tabrakan, pathfinding, suasana.

const P := preload("res://scripts/perabot.gd")
const SEL := 2.0
const TEBAL := 0.16
const LEBAR_PINTU := 1.1
const TINGGI_PINTU := 2.1
const BESI_BIRU := Color("3a5a6a")

const AREA := {
	"kos": {"o": Vector3(0, 0, 0), "h": 2.8, "peta": [
		"1122334455667777",
		"1122334455667777",
		"cccccccccccccccc",
		"cDDDDDkkkttggggc",
		"cDDDDDkkkttggggc",
		"cDDDDDkkkttggggc",
		"cccccccccccccccc",
		"LLLLLL8899aabbss",
		"LLLLLL8899aabbss",
		"LLLLLL##########",
		"hhhhhh##########",
		"hhhhhh##########",
		"hhhhhh##########"]},
	"jagal": {"o": Vector3(200, 0, 0), "h": 3.4, "peta": [
		"jjjjjjjjhhhhhhhhwwww",
		"jjjjjjjjhhhhhhhhwwww",
		"jjjjjjjjhhhhhhhhwwww",
		"jjjjjjjjhhhhhhhhnnnn",
		"nnnnnnnnnnnnnnnnnnnn",
		"pppprrrrnfffffffnvvv",
		"pppprrrrnfffffffnvvv",
		"pppprrrrnfffffffnvvv",
		"nnnnnnnnnnnnnnnnnnnn",
		"eeeexxxxnyyyyyyynttt",
		"eeeexxxxnyyyyyyynttt",
		"eeee####nyyyyyyynttt"]},
	"sarang": {"o": Vector3(400, 0, 0), "h": 4.2, "peta": [
		"#######uuuuu#####",
		"#######uuuuu#####",
		"#######uuuuu#####",
		"######ooooooo####",
		"######ooooooo####",
		"qqq###ooooooo####",
		"q#q###ooooooo####",
		"q#qqqqooooooo####",
		"q#####ooooooo####",
		"q#####ooooooo####"]},
}

## [id, x, y, arah, jenis, terkunci, tulisan]
const PINTU := {
	"kos": [
		["kos_1", 0, 1, "S", "kayu", false, "1"], ["kos_2", 2, 1, "S", "kayu", false, "2"],
		["kos_3", 4, 1, "S", "kayu", true, "3"], ["kos_4", 6, 1, "S", "kayu", false, "4"],
		["kos_5", 8, 1, "S", "kayu", false, "5"], ["kos_6", 10, 1, "S", "kayu", false, "6"],
		["kos_7", 13, 1, "S", "kayu", true, "7"],
		["dapur", 7, 5, "S", "kayu", false, "DAPUR"], ["dapur2", 5, 4, "E", "kayu", false, ""],
		["toilet", 9, 2, "S", "kayu", false, "KM / WC"],
		["gudang", 12, 5, "S", "kayu", false, "GUDANG"], ["gudang2", 14, 4, "E", "kayu", false, "GUDANG"],
		["kos_8", 7, 6, "S", "kayu", false, "8"], ["kos_9", 9, 6, "S", "kayu", false, "9"],
		["kos_10", 11, 6, "S", "kayu", false, "10"], ["kos_11", 13, 6, "S", "kayu", false, "11"],
		["satpam", 15, 6, "S", "kayu", false, "SATPAM"],
		["depan", 2, 9, "S", "depan", true, ""], ["gerbang", 2, 12, "S", "gerbang", true, ""],
	],
	"jagal": [
		["potong", 11, 3, "S", "besi", false, "RUANG POTONG"], ["gantung", 3, 3, "S", "besi", false, "RUANG GANTUNG"],
		["kontrol", 17, 2, "S", "besi", true, "KONTROL"], ["karyawan", 2, 7, "S", "besi", true, "KARYAWAN"],
		["mesin", 5, 4, "S", "besi", false, "RUANG MESIN"], ["pendingin", 11, 7, "S", "besi", true, "PENDINGIN"],
		["kantor", 5, 8, "S", "kayu", true, "KANTOR"], ["cuci", 11, 8, "S", "besi", false, "RUANG CUCI"],
		["kandang", 16, 6, "E", "besi", false, "KANDANG"], ["tungku", 16, 10, "E", "besi", false, "TUNGKU"],
		["liftj", 2, 8, "S", "besi", false, "LIFT"],
	],
	"sarang": [["urat", 9, 2, "S", "urat", true, ""]],
}
## Bukaan tanpa daun: [x, y, arah, lebar, tinggi bawah, tinggi atas]. Bawah > 0 berarti jendela berkaca.
const BUKAAN := {
	"kos": [
		[3, 2, "S", 1.5, 0.0, 2.3], [3, 5, "S", 1.5, 0.0, 2.3], [2, 6, "S", 1.6, 0.0, 2.35], [3, 6, "S", 1.6, 0.0, 2.35],
		[0, 9, "S", 1.5, 0.85, 2.15], [1, 9, "S", 1.5, 0.85, 2.15], [4, 9, "S", 1.5, 0.85, 2.15], [5, 9, "S", 1.5, 0.85, 2.15],
	],
	"jagal": [
		[7, 1, "E", 1.7, 0.0, 2.6],
		[16, 2, "S", 1.6, 0.9, 2.1], [18, 2, "S", 1.7, 0.9, 2.1], [19, 2, "S", 1.6, 0.9, 2.1],
	],
	"sarang": [[5, 7, "E", 2.0, 0.0, 4.2]],
}
const CAT := {
	"kos:1": Color(0.78, 0.86, 1.0), "kos:2": Color(1.0, 0.76, 0.80), "kos:3": Color(1.0, 0.95, 0.74), "kos:4": Color(0.80, 1.0, 0.82),
	"kos:5": Color(0.88, 0.88, 0.84), "kos:6": Color(0.74, 0.72, 0.68), "kos:7": Color(0.80, 0.80, 0.80), "kos:8": Color(0.92, 0.86, 0.72),
	"kos:9": Color(0.72, 0.70, 0.86), "kos:a": Color(1.0, 0.88, 0.78), "kos:b": Color(0.80, 0.66, 0.60), "kos:t": Color(0.74, 0.92, 0.95),
	"kos:g": Color(0.68, 0.68, 0.66), "kos:s": Color(0.80, 0.90, 0.80), "kos:h": Color(0.62, 0.64, 0.66),
	"jagal:f": Color(0.80, 0.92, 1.0), "jagal:t": Color(0.62, 0.50, 0.44), "jagal:v": Color(0.76, 0.70, 0.56), "jagal:x": Color(0.92, 0.88, 0.74),
	"jagal:n": Color(0.84, 0.86, 0.82), "jagal:r": Color(0.62, 0.62, 0.56),
}
## Peluang satu petak dinding terciprat darah.
const PERCIK := {"kos:b": 0.4, "jagal:j": 0.6, "jagal:h": 0.7, "jagal:y": 0.45, "jagal:n": 0.25, "jagal:v": 0.4, "jagal:e": 0.2, "jagal:f": 0.15, "jagal:t": 0.3, "jagal:w": 0.25, "jagal:p": 0.1}
## [x, z, jenis, mode] relatif area; mode: 0 normal, 1 berkedip, 2 mati.
const LAMPU := {
	"kos": [
		[5, 5, "neon", 0], [17, 5, "neon", 1], [29, 5, "neon", 0], [31, 9, "neon", 2], [1, 9, "bohlam", 2],
		[7, 13, "neon", 0], [19, 13, "neon", 1], [28, 13, "neon", 0],
		[5.4, 17, "neon", 0], [7, 9.4, "neon", 0], [15, 9, "neon", 1], [20.6, 8.0, "bohlam", 0], [26, 9, "bohlam", 0],
		[27, 2, "bohlam", 0], [30, 16.6, "neon", 0], [18, 2, "bohlam", 0],
		[2, 2, "bohlam", 2], [6, 2, "bohlam", 2], [10, 2, "bohlam", 2], [14, 2, "bohlam", 2], [22, 2, "bohlam", 2],
		[14, 16, "bohlam", 2], [18, 16, "bohlam", 2], [22, 16, "bohlam", 2], [26, 16, "bohlam", 2],
	],
	"jagal": [
		[6, 20, "jagal", 0], [8, 4, "jagal", 1], [24, 4, "jagal", 0], [36, 3.4, "monitor", 0],
		[9, 9, "jagal", 0], [27, 9, "jagal", 1], [17, 17, "jagal", 0], [33, 17, "merah", 0], [36, 7, "merah", 1],
		[12, 13, "jagal", 0], [25, 13, "dingin", 0], [13, 20, "jagal", 0], [25, 21, "jagal", 1], [37, 13, "merah", 0],
	],
	"sarang": [],
}
const JENIS_LAMPU := {
	"neon": [Color(0.80, 0.95, 0.86), 3.4, 7.0, 66.0], "bohlam": [Color(1.0, 0.74, 0.42), 2.8, 6.0, 62.0],
	"jagal": [Color(1.0, 0.66, 0.34), 3.4, 8.0, 60.0], "merah": [Color(1.0, 0.20, 0.12), 3.0, 8.0, 60.0],
	"dingin": [Color(0.55, 0.80, 1.0), 4.2, 9.0, 66.0], "monitor": [Color(0.45, 0.85, 0.80), 1.8, 7.0, 64.0],
}
## Satu angka untuk terang seluruh game di luar senter. Terlalu gelap di layar pemain? Naikkan, misalnya 1.5.
const TERANG := 1.0
const REDUP := 0.42    # lampu ruangan: cukup untuk menandai jalan, tidak cukup untuk mematikan senter
## Suasana per area: [langit, ambient, energi ambient, kabut, kepadatan kabut]
const SUASANA := {
	"kos": [Color(0.010, 0.014, 0.026), Color(0.46, 0.55, 0.78), 0.115, Color(0.010, 0.013, 0.020), 0.024],
	"jagal": [Color(0.005, 0.005, 0.005), Color(0.66, 0.60, 0.52), 0.085, Color(0.013, 0.011, 0.008), 0.028],
	"sarang": [Color(0.008, 0.001, 0.002), Color(0.80, 0.56, 0.60), 0.095, Color(0.026, 0.004, 0.004), 0.030],
	"fajar": [Color(0.72, 0.55, 0.48), Color(0.86, 0.78, 0.80), 0.42, Color(0.40, 0.33, 0.32), 0.012],
}

static var _bahan := {}

var mata := 1.0:    # seberapa terbiasa mata pemain dengan gelap; diisi Player
	set(v):
		mata = v
		if _env and _k_fajar <= 0.0 and SUASANA.has(_area_kamera):
			_env.ambient_light_energy = SUASANA[_area_kamera][2] * TERANG * lerpf(0.5, 1.0, smoothstep(0.0, 1.0, v))

var spots := {}
var markers := {}
var doors := {}
var hides := {}

var _astar := AStar3D.new()
var _sel := {}  # id titik → "area:huruf"
var _tepi := {}  # "area:x:y:arah" → id pintu
var _halang := {}  # area → Array[Rect2] perabot yang dilebihi jarak badan
var _lampu := []
var _listrik := true
var _prop := {"api": false, "fajar": false, "lift_buka": false}
var _kedip := {}  # area → sisa detik
var _ayun := []
var _denyut := []
var _gerbang_lift := []
var _tubuh: Node3D
var _noise := FastNoiseLite.new()
var _r := RandomNumberGenerator.new()
var _waktu := 0.0
var _kualitas := -1
var _area_kamera := ""
var _env: Environment
var _hujan: GPUParticles3D
var _bulan: SpotLight3D
var _kilat: SpotLight3D
var _petir := 9.0
var _api_cahaya: OmniLight3D
var _api_lidah: GPUParticles3D
var _semut: StandardMaterial3D
var _k_fajar := 0.0


func build() -> void:
	for l in langkah():
		l.call()


## Perakitannya dalam potongan yang harus dipanggil berurutan; layar muat menggambar kemajuannya di antaranya.
func langkah() -> Array[Callable]:
	_r.seed = 7
	_noise.seed = 77
	_noise.frequency = 0.35
	var l: Array[Callable] = [_suasana]
	for a: String in AREA:
		_halang[a] = []
		l.append(_cangkang.bind(a))
	l.append_array([_isi_kos, _isi_halaman, _isi_jagal, _isi_sarang])
	for a: String in AREA:
		l.append(_pasang_lampu.bind(a))
		l.append(_jalur.bind(a))
	l.append_array([_tandai, _terapkan_kualitas])
	return l


# ------------------------------------------------------------------ pembantu statis

## Material bertekstur bersama. Nama = jenis MB ("kering","basah",...) atau nama tekstur di assets/tex.
static func bahan(jenis: String) -> StandardMaterial3D:
	if jenis in ["kering", "basah", "nyala"]:
		return MB.mat(jenis)
	if _bahan.has(jenis):
		return _bahan[jenis]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	# Mipmap dibuat di sini: impor PNG bawaan tidak membuatnya, dan ubin jadi berkerlip di kejauhan.
	var gambar := (load("res://assets/tex/%s.png" % {"bata": "tanah", "logam": "grunge", "plastik": "grunge", "daging_kulit": "daging"}.get(jenis, jenis)) as Texture2D).get_image()
	gambar.decompress()
	gambar.convert(Image.FORMAT_RGBA8)
	gambar.generate_mipmaps()
	m.albedo_texture = ImageTexture.create_from_image(gambar)
	m.roughness = 0.92
	match jenis:
		"kayu", "bata":
			# Warna vertex sudah gelap; naikkan supaya hasil kali dengan tekstur tidak hitam.
			m.albedo_color = Color(2.1, 2.1, 2.1)
		"logam":
			# Tidak ada pantulan lingkungan di dalam ruangan; logam penuh akan jadi hitam pekat.
			m.metallic = 0.2
			m.roughness = 0.42
			m.metallic_specular = 0.8
			m.albedo_color = Color(1.25, 1.25, 1.25)
		"plastik":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color.a = 0.42
			m.roughness = 0.12
			m.metallic_specular = 1.0
		"darah":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.22
			m.metallic_specular = 0.7
		"lantai_kos":
			m.roughness = 0.55
		"dinding_jagal":
			m.roughness = 0.5
		"lantai_jagal", "tanah":
			m.roughness = 0.42
			m.albedo_color = Color(1.2, 1.2, 1.2)
		"daging", "daging_kulit":
			# Kekasaran ikut tekstur: urat gelap mengilap, serat terang kesat.
			m.roughness = 0.95
			m.roughness_texture = m.albedo_texture
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.metallic_specular = 0.6 if jenis == "daging_kulit" else 0.4
			var timbul := gambar.duplicate() as Image
			timbul.clear_mipmaps()
			timbul.bump_map_to_normal_map(3.0)
			timbul.generate_mipmaps()
			m.normal_enabled = true
			m.normal_texture = ImageTexture.create_from_image(timbul)
			m.uv1_triplanar = true
			m.uv1_world_triplanar = jenis == "daging_kulit"
			m.uv1_scale = Vector3.ONE * (0.45 if jenis == "daging_kulit" else 0.9)
			m.albedo_color = Color(1.0, 1.0, 1.0) if jenis == "daging_kulit" else Color(1.2, 1.2, 1.2)
	_bahan[jenis] = m
	return m


static func area_pakai(induk: Node3D, act: String, xf: Transform3D, ukuran: Vector3) -> void:
	var a := Area3D.new()
	a.collision_layer = 16
	a.collision_mask = 0
	a.monitoring = false
	a.set_meta("act", act)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = ukuran
	cs.shape = box
	a.add_child(cs)
	a.transform = xf
	induk.add_child(a)


# ------------------------------------------------------------------ peta

func area_of(p: Vector3) -> String:
	return "kos" if p.x < 150.0 else ("jagal" if p.x < 350.0 else "sarang")


func _huruf(a: String, x: int, y: int) -> String:
	var peta: Array = AREA[a].peta
	if y < 0 or y >= peta.size() or x < 0 or x >= peta[y].length():
		return "#"
	return peta[y][x]


func _sel_di(p: Vector3) -> Vector2i:
	var q: Vector3 = p - AREA[area_of(p)].o
	return Vector2i(floori(q.x / SEL), floori(q.z / SEL))


func room_at(p: Vector3) -> String:
	var a := area_of(p)
	var c := _sel_di(p)
	var k := _huruf(a, c.x, c.y)
	return "" if k == "#" else a + ":" + k


func _pusat(a: String, x: int, y: int) -> Vector3:
	return AREA[a].o + Vector3(x * SEL + 1.0, 0, y * SEL + 1.0)


func _id(a: String, x: int, y: int) -> int:
	return AREA.keys().find(a) * 10000 + y * 100 + x


## Bukaan di tepi sel: {} kalau tidak ada, selain itu {w, y0, y1, id, jenis}.
func _bukaan(a: String, x: int, y: int, arah: String) -> Dictionary:
	for p: Array in PINTU[a]:
		if p[1] == x and p[2] == y and p[3] == arah:
			return {"w": 1.9 if p[4] == "gerbang" else LEBAR_PINTU, "y0": 0.0, "y1": TINGGI_PINTU, "id": p[0], "jenis": p[4]}
	for q: Array in BUKAAN[a]:
		if q[0] == x and q[1] == y and q[2] == arah:
			return {"w": q[3], "y0": q[4], "y1": q[5], "id": "", "jenis": "lengkung" if q[4] == 0.0 else "jendela"}
	return {}


# ------------------------------------------------------------------ cangkang

## Pengumpul permukaan satu ruang, per nama tekstur.
class Kulit:
	var isi := {}

	func quad(tex: String, p: Array, n: Vector3, uv: Array, col: Color) -> void:
		if not isi.has(tex):
			isi[tex] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
		var urut := [0, 1, 2, 0, 2, 3]
		if Plane(p[0], p[1], p[2]).normal.dot(n) < 0.0:
			urut = [0, 2, 1, 0, 3, 2]
		for i: int in urut:
			isi[tex][0].append(p[i])
			isi[tex][1].append(n)
			isi[tex][2].append(col)
			isi[tex][3].append(uv[i])

	## Satu bercak dari atlas darah.png, rata di bidang XZ lokal `xf`.
	func bercak(xf: Transform3D, jari: float, col: Color, sel: int) -> void:
		var uv0 := Vector2(sel % 2, sel >> 1) * 0.5
		quad("darah", [xf * Vector3(-jari, 0, -jari), xf * Vector3(jari, 0, -jari), xf * Vector3(jari, 0, jari), xf * Vector3(-jari, 0, jari)],
			xf.basis.y.normalized(), [uv0, uv0 + Vector2(0.5, 0), uv0 + Vector2(0.5, 0.5), uv0 + Vector2(0, 0.5)], col)

	func pasang(induk: Node3D, nama: String) -> void:
		var mesh := ArrayMesh.new()
		for tex: String in isi:
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = isi[tex][0]
			arr[Mesh.ARRAY_NORMAL] = isi[tex][1]
			arr[Mesh.ARRAY_COLOR] = isi[tex][2]
			arr[Mesh.ARRAY_TEX_UV] = isi[tex][3]
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			mesh.surface_set_material(mesh.get_surface_count() - 1, Level.bahan(tex))
		var mi := MeshInstance3D.new()
		mi.name = nama
		mi.mesh = mesh
		induk.add_child(mi)


func _tex(a: String, k: String, bagian: String) -> String:
	if a == "jagal":
		return "dinding_jagal" if bagian == "dinding" else "lantai_jagal"
	if k == "h":
		return "tanah" if bagian == "lantai" else "dinding_kos"
	return {"dinding": "dinding_kos", "lantai": "lantai_kos", "plafon": "plafon"}[bagian]


func _badan(induk: Node3D, nama: String, layer: int) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = nama
	b.collision_layer = layer
	b.collision_mask = 0
	induk.add_child(b)
	return b


func _cangkang(a: String) -> void:
	var root := Node3D.new()
	root.name = a.capitalize()
	add_child(root)
	root.position = AREA[a].o
	var tembok := _badan(root, "Tembok", 1)
	_badan(root, "Perabot", 2)

	var peta: Array = AREA[a].peta
	var h: float = AREA[a].h
	var lx: float = peta[0].length() * SEL
	var lz: float = peta.size() * SEL
	_kotak(tembok, Vector3(lx * 0.5, -0.5, lz * 0.5 + 6.0), Vector3(lx + 8.0, 1.0, lz + 20.0))
	var atap := lz if a != "kos" else 20.0
	_kotak(tembok, Vector3(lx * 0.5, h + 0.5, atap * 0.5), Vector3(lx, 1.0, atap))

	var kulit := {}
	var penuh := {}  # garis → Array[Vector2] rentang dinding penuh, digabung supaya tabrakannya mulus
	for y in peta.size():
		for x: int in peta[y].length():
			var k := _huruf(a, x, y)
			if k != "#":
				if not kulit.has(k):
					kulit[k] = Kulit.new()
				if a != "sarang":
					_datar(kulit[k], a, k, x, y, h)
	for y in range(-1, peta.size()):
		for x in range(-1, peta[0].length()):
			var k := _huruf(a, x, y)
			for arah: String in ["S", "E"]:
				var k2 := _huruf(a, x, y + 1) if arah == "S" else _huruf(a, x + 1, y)
				if k != k2:
					_dinding(a, x, y, arah, k, k2, h, kulit, penuh, tembok)
	for garis: String in penuh:
		var e := garis.split(":")
		var rentang: Array = penuh[garis]
		rentang.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
		var kini: Vector2 = rentang[0]
		for i in range(1, rentang.size() + 1):
			if i < rentang.size() and rentang[i].x <= kini.y + 0.01:
				kini.y = maxf(kini.y, rentang[i].y)
				continue
			_kotak_tepi(tembok, e[0], float(e[1]), kini.x, kini.y, 0.0, 5.0 if e[2] == "h" else h)
			if i < rentang.size():
				kini = rentang[i]
	if a == "sarang":
		_kulit_daging(root)
	else:
		for k: String in kulit:
			kulit[k].pasang(root, "Ruang_" + k)


func _kotak(badan: PhysicsBody3D, pusat: Vector3, ukuran: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = ukuran
	cs.shape = box
	cs.position = pusat
	badan.add_child(cs)
	return cs


func _kotak_tepi(badan: StaticBody3D, arah: String, garis: float, s0: float, s1: float, y0: float, y1: float) -> void:
	var tengah := (s0 + s1) * 0.5
	var pj := s1 - s0
	if arah == "S":
		_kotak(badan, Vector3(tengah, (y0 + y1) * 0.5, garis), Vector3(pj, y1 - y0, TEBAL))
	else:
		_kotak(badan, Vector3(garis, (y0 + y1) * 0.5, tengah), Vector3(TEBAL, y1 - y0, pj))


func _datar(ku: Kulit, a: String, k: String, x: int, y: int, h: float) -> void:
	var x0 := x * SEL
	var z0 := y * SEL
	var col := Color(0.75, 0.95, 1.0) if a == "kos" and k == "t" else Color.WHITE
	var uv := [Vector2(x0, z0) * 0.5, Vector2(x0 + SEL, z0) * 0.5, Vector2(x0 + SEL, z0 + SEL) * 0.5, Vector2(x0, z0 + SEL) * 0.5]
	ku.quad(_tex(a, k, "lantai"), [Vector3(x0, 0, z0), Vector3(x0 + SEL, 0, z0), Vector3(x0 + SEL, 0, z0 + SEL), Vector3(x0, 0, z0 + SEL)], Vector3.UP, uv, col)
	if k != "h" or a != "kos":
		ku.quad(_tex(a, k, "plafon"), [Vector3(x0, h, z0), Vector3(x0 + SEL, h, z0), Vector3(x0 + SEL, h, z0 + SEL), Vector3(x0, h, z0 + SEL)], Vector3.DOWN, uv, Color(0.75, 0.75, 0.75) if a == "jagal" else Color.WHITE)


func _dinding(a: String, x: int, y: int, arah: String, k: String, k2: String, h: float, kulit: Dictionary, penuh: Dictionary, badan: StaticBody3D) -> void:
	var garis := (y + 1) * SEL if arah == "S" else (x + 1) * SEL
	var s0 := x * SEL if arah == "S" else y * SEL
	var buka := _bukaan(a, x, y, arah)
	# Tepi halaman ke luar berupa pagar buatan Perabot, dindingnya hanya tabrakan.
	var pagar := a == "kos" and (k == "h" or k2 == "h") and (k == "#" or k2 == "#")
	var bagian := [[0.0, SEL, 0.0, h]]
	if not buka.is_empty():
		var p0: float = SEL * 0.5 - buka.w * 0.5
		var p1: float = SEL * 0.5 + buka.w * 0.5
		bagian = [[0.0, p0, 0.0, h], [p1, SEL, 0.0, h], [p0, p1, buka.y1, h], [p0, p1, 0.0, buka.y0]]
	# Ujung dilebihkan setebal dinding supaya sudut luar tertutup rapat.
	var potong := []
	for e: Array in bagian:
		if e[1] - e[0] > 0.01 and e[3] - e[2] > 0.01:
			potong.append([s0 + e[0] - (0.08 if e[0] == 0.0 else 0.0), s0 + e[1] + (0.08 if e[1] == SEL else 0.0), e[2], e[3]])
	for e: Array in potong:
		if e[2] == 0.0 and e[3] == h:
			var kunci := "%s:%s:%s" % [arah, garis, "h" if pagar else ""]
			if not penuh.has(kunci):
				penuh[kunci] = []
			penuh[kunci].append(Vector2(e[0], e[1]))
		else:
			_kotak_tepi(badan, arah, garis, e[0], e[1], e[2], 5.0 if pagar and e[3] == h else e[3])
	if pagar or a == "sarang":
		return
	for sisi: float in [-1.0, 1.0]:
		var ruang := k if sisi < 0.0 else k2
		if ruang == "#":
			continue
		var tint: Color = CAT.get(a + ":" + ruang, Color.WHITE)
		var n := Vector3(0, 0, sisi) if arah == "S" else Vector3(sisi, 0, 0)
		for e: Array in potong:
			var p := []
			var uv := []
			# Kaki dinding diteruskan ke bawah lantai supaya cahaya luar tidak bocor di sambungannya.
			var kaki: float = e[2] if e[2] > 0.0 else -0.15
			for q: Vector2 in [Vector2(e[0], kaki), Vector2(e[1], kaki), Vector2(e[1], e[3]), Vector2(e[0], e[3])]:
				p.append(Vector3(q.x, q.y, garis + sisi * 0.08) if arah == "S" else Vector3(garis + sisi * 0.08, q.y, q.x))
				uv.append(Vector2(q.x * 0.5, 1.0 - q.y / h if a == "kos" else -q.y * 0.5))
			kulit[ruang].quad(_tex(a, ruang, "dinding"), p, n, uv, tint)
		if buka.is_empty() and _r.randf() < PERCIK.get(a + ":" + ruang, 0.0):
			var s := s0 + 1.0 + _r.randf_range(-0.25, 0.25)
			var pos := Vector3(s, _r.randf_range(0.7, 1.9), garis + sisi * 0.085) if arah == "S" else Vector3(garis + sisi * 0.085, _r.randf_range(0.7, 1.9), s)
			var arah_n := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, _r.randf() * TAU)
			kulit[ruang].bercak(Transform3D(arah_n, pos), _r.randf_range(0.35, 0.7), Color(0.30, 0.03, 0.02) * _r.randf_range(0.6, 1.2), [0, 1, 3][_r.randi() % 3])


## Kusen, kaca, dan teralis di semua bukaan satu area.
func _kusen(a: String) -> void:
	var p := Perabot.new(0, 0, AREA[a].h, 9)
	var root: Node3D = get_node(a.capitalize())
	var daftar := []
	for e: Array in PINTU[a]:
		daftar.append([e[1], e[2], e[3]])
	for e: Array in BUKAAN[a]:
		daftar.append([e[0], e[1], e[2]])
	for e: Array in daftar:
		var bk := _bukaan(a, e[0], e[1], e[2])
		if bk.jenis == "gerbang":
			continue
		if e[2] == "S":
			p.di(e[0] * SEL + 1.0, e[1] * SEL + 2.0, 0)
		else:
			p.di(e[0] * SEL + 2.0, e[1] * SEL + 1.0, 90)
		var kayu: bool = a == "kos" or bk.jenis == "kayu"
		var col := Color("6a5238") if kayu else P.KARAT
		var jenis := "kayu" if kayu else "logam"
		var lb: float = bk.w
		var tg: float = bk.y1 - bk.y0
		for x: float in [-1.0, 1.0]:
			p.b(x * (lb * 0.5 - 0.02), bk.y0, 0, 0.07, tg, TEBAL + 0.06, col, jenis)
		p.b(0, bk.y1 - 0.05, 0, lb + 0.06, 0.08, TEBAL + 0.06, col, jenis)
		if bk.y0 == 0.0:
			p.b(0, 0.0, 0, lb, 0.012, TEBAL + 0.02, P.SEMEN * 0.6)
			continue
		p.b(0, bk.y0 - 0.03, 0, lb + 0.12, 0.07, TEBAL + 0.12, col, jenis)
		var kaca := MeshInstance3D.new()
		var kotak := BoxMesh.new()
		kotak.size = Vector3(lb, tg, 0.012)
		kaca.mesh = kotak
		kaca.material_override = _kaca()
		kaca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kaca.transform = p.t.translated_local(Vector3(0, bk.y0 + tg * 0.5, 0))
		root.add_child(kaca)
		_kotak(get_node(a.capitalize() + "/Tembok"), kaca.position, (p.t.basis * Vector3(lb, tg, 0.05)).abs())
		if a == "kos":
			for i in 9:
				p.b(-lb * 0.5 + (i + 1) * lb / 10.0, bk.y0, 0.07, 0.014, tg, 0.014, P.HITAM, "logam")
			for i in 3:
				p.b(0, bk.y0 + tg * (i + 1) * 0.25, 0.07, lb, 0.02, 0.02, P.HITAM, "logam")
		else:
			p.b(0, bk.y0, 0, 0.04, tg, 0.05, col, "logam")
	p.pasang(root)


static func _kaca() -> StandardMaterial3D:
	if not _bahan.has("kaca"):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.25, 0.32, 0.34, 0.16)
		m.roughness = 0.08
		m.metallic_specular = 0.8
		_bahan["kaca"] = m
	return _bahan["kaca"]


# ------------------------------------------------------------------ kulit daging (sarang)

## Geser titik sebagai fungsi posisi saja, jadi lantai/dinding/plafon tetap rapat di sambungannya.
func _lengkung(p: Vector3, h: float) -> Vector3:
	var naik := smoothstep(0.0, 0.7, p.y)
	var q := p + Vector3(_noise.get_noise_3dv(p * 2.0), 0, _noise.get_noise_3dv(p * 2.0 + Vector3(90, 0, 0))) * 0.42 * naik
	q.y += _noise.get_noise_3dv(p * 1.6 + Vector3(0, 50, 0)) * (0.8 * smoothstep(2.4, h, p.y) + 0.06)
	if not (is_zero_approx(fmod(p.x, SEL)) or is_zero_approx(fmod(p.z, SEL))):
		return q
	var dalam := Vector2.ZERO
	for i in 8:
		var a := Vector2.from_angle(TAU * i / 8.0 + 0.01)
		var isi := _huruf("sarang", floori((p.x + a.x * 0.3) / SEL), floori((p.z + a.y * 0.3) / SEL)) != "#"
		dalam += a if isi else -a
	if dalam.length() > 1.0:
		var condong := smoothstep(1.6, h, p.y)
		dalam = dalam.normalized() * condong * 0.42
		q += Vector3(dalam.x, -condong * 0.55, dalam.y)
	return q


func _petak(st: SurfaceTool, o: Vector3, u: Vector3, v: Vector3, nv: int, n: Vector3, lewati: Rect2, h: float) -> void:
	for i in 4:
		for j in nv:
			if lewati.has_point(Vector2((i + 0.5) / 4.0, (j + 0.5) / nv)):
				continue
			var s: Array[Vector3] = []
			for c: Vector2 in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				s.append(o + u * (c.x / 4.0) + v * (c.y / nv))
			var urut := [0, 1, 2, 0, 2, 3] if Plane(s[0], s[1], s[2]).normal.dot(n) > 0.0 else [0, 2, 1, 0, 3, 2]
			for c: int in urut:
				var g := 0.55 + 0.45 * smoothstep(-0.5, 0.6, _noise.get_noise_3dv(s[c] * 3.0))
				var lemak := smoothstep(0.1, 0.45, _noise.get_noise_3dv(s[c] * 0.9 + Vector3(0, 0, 70)))
				st.set_color(Color(g, g * 0.88, g * 0.95).lerp(Color(g, g, g * 0.6), lemak))
				st.add_vertex(_lengkung(s[c], h))


func _kulit_daging(root: Node3D) -> void:
	var a := "sarang"
	var peta: Array = AREA[a].peta
	var h: float = AREA[a].h
	var ruang := {}
	for k: String in ["q", "o", "u"]:
		ruang[k] = SurfaceTool.new()
		ruang[k].begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in range(-1, peta.size()):
		for x in range(-1, peta[0].length()):
			var k := _huruf(a, x, y)
			var o := Vector3(x * SEL, 0, y * SEL)
			if k != "#":
				_petak(ruang[k], o, Vector3(SEL, 0, 0), Vector3(0, 0, SEL), 4, Vector3.UP, Rect2(), h)
				_petak(ruang[k], o + Vector3(0, h, 0), Vector3(SEL, 0, 0), Vector3(0, 0, SEL), 4, Vector3.DOWN, Rect2(), h)
			for arah: String in ["S", "E"]:
				var k2 := _huruf(a, x, y + 1) if arah == "S" else _huruf(a, x + 1, y)
				var bk := _bukaan(a, x, y, arah)
				if k == k2 or bk.get("jenis", "") == "lengkung":
					continue
				var celah := Rect2(0.25, 0.0, 0.5, 0.5) if not bk.is_empty() else Rect2()
				var o2 := o + (Vector3(0, 0, SEL) if arah == "S" else Vector3(SEL, 0, 0))
				var u := Vector3(SEL, 0, 0) if arah == "S" else Vector3(0, 0, SEL)
				var n := Vector3(0, 0, -1) if arah == "S" else Vector3(-1, 0, 0)
				if k != "#":
					_petak(ruang[k], o2, u, Vector3(0, h, 0), 8, n, celah, h)
				if k2 != "#":
					_petak(ruang[k2], o2, u, Vector3(0, h, 0), 8, -n, celah, h)
	for k: String in ruang:
		var st: SurfaceTool = ruang[k]
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.name = "Ruang_" + k
		mi.mesh = st.commit()
		mi.material_override = bahan("daging_kulit")
		root.add_child(mi)


# ------------------------------------------------------------------ pintu

func _buat_pintu(a: String) -> void:
	for e: Array in PINTU[a]:
		var id: String = e[0]
		var x: int = e[1]
		var y: int = e[2]
		var jenis: String = e[4]
		var timur: bool = e[3] == "E"
		var simpul := Node3D.new()
		simpul.name = "Pintu_" + id
		get_node(a.capitalize()).add_child(simpul)
		simpul.position = Vector3(x * SEL + (2.0 if timur else 1.0), 0, y * SEL + (1.0 if timur else 2.0))
		simpul.rotation.y = PI / 2 if timur else 0.0
		var k1 := _huruf(a, x, y)
		var k2 := _huruf(a, x + 1, y) if timur else _huruf(a, x, y + 1)
		# Daun membuka ke dalam kamar, bukan ke koridor; engsel di sisi yang paling dekat sudut.
		var ayun := 1.0 if k1 in ["c", "n"] else -1.0
		var ruang := k2 if ayun > 0.0 else k1
		var sx := x + (1 if timur and ayun > 0.0 else 0)
		var sy := y + (1 if not timur and ayun > 0.0 else 0)
		var minus := _huruf(a, sx, sy + 1) if timur else _huruf(a, sx - 1, sy)
		var plus := _huruf(a, sx, sy - 1) if timur else _huruf(a, sx + 1, sy)
		var engsel := 1.0 if minus == ruang and plus != ruang else -1.0

		var poros := Node3D.new()
		poros.position = Vector3(engsel * 0.49, 0, -0.22 if jenis == "gerbang" else 0.0)
		simpul.add_child(poros)
		var daun := Perabot.new(0, 0, 0, hash(id))
		daun.di(-engsel * 0.49, 0)
		_daun(daun, jenis, e[6], engsel, -ayun)
		daun.pasang(poros)

		# AnimatableBody3D: Gore tidak menempelkan noda pada badan jenis ini.
		var badan := AnimatableBody3D.new()
		badan.sync_to_physics = false
		badan.collision_layer = 1
		badan.collision_mask = 0
		simpul.add_child(badan)
		var lebar := 1.9 if jenis == "gerbang" else LEBAR_PINTU
		var bentuk := _kotak(badan, Vector3(0, 1.05, 0), Vector3(lebar, 2.1, 0.08))
		area_pakai(poros, "gerbang" if id == "gerbang" else "door:" + id, Transform3D(Basis.IDENTITY, Vector3(-engsel * 0.49, 1.05, 0)), Vector3(lebar, 2.0, 0.3))
		doors[id] = {"pos": simpul.global_position, "state": 2 if e[5] else 0, "area": a, "a": _id(a, x, y),
			"b": _id(a, x + 1, y) if timur else _id(a, x, y + 1), "jenis": jenis, "poros": poros, "bentuk": bentuk,
			"engsel": engsel, "sudut": engsel * ayun * deg_to_rad(98.0), "tween": null}
		_tepi["%s:%d:%d:%s" % [a, x, y, e[3]]] = id


## Daun pintu. `muka` = arah z sisi koridor, tempat pelat nomor.
func _daun(p: Perabot, jenis: String, teks: String, engsel: float, muka: float) -> void:
	var gx := -engsel * 0.4
	var hadap := Vector3(0, 0.0 if muka > 0.0 else PI, 0)
	match jenis:
		"kayu":
			var cat_: Color = [Color("7d8f86"), Color("8f8468"), Color("76808f"), Color("8c7a6c")][p.r.randi() % 4]
			p.b(0, 0.015, 0, 0.98, 2.03, 0.045, cat_, "kayu")
			for z: float in [-1.0, 1.0]:
				p.b(0, 0.18, z * 0.026, 0.66, 0.62, 0.012, cat_ * 0.72, "kayu")
				p.b(0, 0.98, z * 0.026, 0.66, 0.72, 0.012, cat_ * 0.72, "kayu")
				p.b(0, 0.03, z * 0.027, 0.96, 0.1, 0.008, cat_ * 0.45)
				p.c(gx, 0.98, z * 0.02, 0.035, 0.028, 0.05, 7, Color("a08a4a"), "logam", Vector3(z * PI / 2, 0, 0))
				p.b(gx, 0.9, z * 0.028, 0.06, 0.18, 0.01, Color("6a5c36"), "logam")
			for i in 5:
				p.b(0, 1.78 + i * 0.04, 0, 0.7, 0.02, 0.06, cat_ * 0.55, "kering", 1.0, Vector3(0.5, 0, 0))
			if teks.is_valid_int():
				p.b(0, 1.44, muka * 0.035, 0.2, 0.2, 0.012, Color("a08c5c"))
				p.tulis(teks, 0, 1.54, muka * 0.047, 0.17, Color("1c140c"), hadap)
			elif teks != "":
				p.b(0, 1.46, muka * 0.035, 0.62, 0.15, 0.012, P.PUTIH)
				p.tulis(teks, 0, 1.535, muka * 0.047, 0.1, Color("7a1f1a"), hadap)
			if teks == "7":
				# Kunci listrik Bayu: kotak hitam dengan lampu merah kecil.
				p.b(gx, 1.12, muka * 0.045, 0.11, 0.2, 0.05, P.HITAM)
				p.b(gx, 1.27, muka * 0.072, 0.02, 0.02, 0.006, Color(0.9, 0.1, 0.05), "nyala")
			if teks == "3":
				# Goresan kuku di sisi dalam.
				for i in 7:
					p.b(p.r.randf_range(-0.3, 0.3), p.r.randf_range(0.7, 1.3), -muka * 0.034, 0.012, 0.35, 0.004, Color("3a2a1c"), "kering", 1.0, Vector3(0, 0, p.r.randf_range(-0.4, 0.4)))
		"depan":
			p.b(0, 0.015, 0, 1.0, 2.05, 0.055, Color("6a4a30"), "kayu")
			for x: float in [-0.22, 0.22]:
				for z: float in [-1.0, 1.0]:
					p.b(x, 1.0, z * 0.031, 0.34, 0.85, 0.006, Color("1a2a34"), "basah")
					p.b(x, 0.15, z * 0.031, 0.34, 0.65, 0.01, Color("4a3220"), "kayu")
			# Digembok dari dalam.
			for i in 7:
				p.b(-0.34 + i * 0.11, 1.0 + 0.03 * (i % 2), -0.05, 0.09, 0.03, 0.02, P.BAJA, "logam", 1.0, Vector3(0, 0, 0.5 if i % 2 else -0.5))
			p.b(0.0, 0.86, -0.06, 0.1, 0.11, 0.04, Color("a08a3a"), "logam")
		"besi":
			p.b(0, 0.015, 0, 1.0, 2.05, 0.06, Color("6c7672"), "logam")
			for z: float in [-1.0, 1.0]:
				for y: float in [0.1, 1.0, 1.9]:
					p.b(0, y, z * 0.036, 0.96, 0.07, 0.016, P.KARAT, "logam")
				p.b(0.12, 1.5, z * 0.034, 0.34, 0.24, 0.01, Color("0c1214"), "basah")
				p.b(gx, 0.85, z * 0.06, 0.05, 0.36, 0.05, P.BAJA, "logam")
				for i in 5:
					p.b(-0.36 + i * 0.18, 0.4, z * 0.034, 0.08, 0.2, 0.006, Color("a08020"), "kering", 1.0, Vector3(0, 0, 0.6))
			p.tulis(teks, 0, 1.28, muka * 0.045, 0.11, Color("d8d0b0"), hadap, 0.9)
			if teks == "PENDINGIN":
				p.g(0.2, 0.7, muka * 0.04, Vector3(0.1, 0.16, 0.012), P.DARAH)
		"gerbang":
			for y: float in [0.08, 1.0, 1.95]:
				p.b(0, y, 0, 1.9, 0.07, 0.05, Color("2c3a34"), "logam")
			for i in 15:
				p.b(-0.9 + i * 0.128, 0.08, 0, 0.026, 2.15, 0.026, Color("2c3a34"), "logam")
			p.b(0, 0.1, 0.0, 1.86, 0.88, 0.02, Color("3a4a42"), "logam")
			# Gemboknya menggantung terbuka.
			p.b(0.86, 0.9, -0.05, 0.1, 0.11, 0.04, Color("8a7a3a"), "logam", 1.0, Vector3(0, 0, 0.5))
		"urat":
			for i in 9:
				var x := -0.5 + i * 0.125
				var pts := []
				for j in 6:
					pts.append(Vector3(x + p.r.randf_range(-0.12, 0.12), j * 0.46, p.r.randf_range(-0.06, 0.06)))
				p.s(pts, p.r.randf_range(0.05, 0.11), P.DAGING * p.r.randf_range(0.6, 1.0), "daging", 6)
			for i in 10:
				p.g(p.r.randf_range(-0.42, 0.42), p.r.randf_range(0.1, 2.0), 0, Vector3(0.2, 0.26, 0.05), Color("b08a88"), "daging", 0.35)
			for i in 5:
				p.s([Vector3(-0.55, 0.3 + i * 0.4, 0.06), Vector3(0, 0.45 + i * 0.36, 0.1), Vector3(0.55, 0.2 + i * 0.42, 0.05)], 0.025, Color("8a6a80"), "daging", 5)


func set_door(id: String, state: int, instant := false) -> void:
	if not doors.has(id) or doors[id].state == state:
		return
	var e: Dictionary = doors[id]
	var lama: int = e.state
	e.state = state
	if _astar.has_point(e.a) and _astar.has_point(e.b):
		if state == 2:
			_astar.disconnect_points(e.a, e.b)
		else:
			_astar.connect_points(e.a, e.b)
	(e.bentuk as CollisionShape3D).set_deferred("disabled", state == 1)
	if lama != 1 and state != 1:
		if not instant:
			Sfx.play("terkunci" if state == 2 else "click", e.pos)
		return
	var poros: Node3D = e.poros
	var buka := state == 1
	var sifat := "rotation:y"
	var tujuan: float = e.sudut if buka else 0.0
	var dur := 0.55
	match e.jenis:
		"gerbang":
			sifat = "position:x"
			tujuan = e.engsel * 0.49 - (1.8 if buka else 0.0)
			dur = 2.2
		"urat":
			sifat = "scale:x"
			tujuan = 0.05 if buka else 1.0
			dur = 0.8
	if e.tween:
		(e.tween as Tween).kill()
		e.tween = null
	poros.visible = true
	if instant:
		poros.set_indexed(sifat, tujuan)
		poros.visible = not (buka and e.jenis == "urat")
		return
	Sfx.play("hancur" if e.jenis == "urat" else "pintu", e.pos)
	var tw := create_tween()
	e.tween = tw
	tw.tween_property(poros, sifat, tujuan, dur).set_trans(Tween.TRANS_BACK if e.jenis == "kayu" else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if e.jenis == "urat" and buka:
		tw.tween_callback(poros.hide)


# ------------------------------------------------------------------ lampu dan suasana

func _pasang_lampu(a: String) -> void:
	var h: float = AREA[a].h
	var root: Node3D = get_node(a.capitalize())
	for e: Array in LAMPU[a]:
		var data: Array = JENIS_LAMPU[e[2]]
		var simpul := Node3D.new()
		root.add_child(simpul)
		simpul.position = Vector3(e[0], h, e[1])
		var p := Perabot.new(0, 0, 0, _r.randi())
		var bola := MB.new(1)
		var turun := 0.12
		match e[2]:
			"neon":
				p.b(0, -0.05, 0, 1.26, 0.05, 0.11, P.PUTIH)
				for x: float in [-0.6, 0.6]:
					p.b(x, -0.11, 0, 0.04, 0.07, 0.06, P.PUTIH)
				bola.cyl(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0.58, -0.085, 0)), 0.02, 0.02, 1.16, 6, Color.WHITE)
			"bohlam":
				p.s([Vector3(0, 0, 0), Vector3(0.01, -0.35, 0)], 0.008, P.HITAM)
				p.c(0.01, -0.42, 0, 0.022, 0.022, 0.08, 6, P.HITAM)
				bola.blob(Transform3D(Basis.IDENTITY, Vector3(0.01, -0.46, 0)), Vector3(0.04, 0.05, 0.04), Color.WHITE, 0.0)
				turun = 0.54
			"monitor":
				pass
			_:
				p.c(0, -0.1, 0, 0.13, 0.1, 0.1, 8, P.KARAT, "logam")
				for i in 4:
					p.b(0, -0.27, 0, 0.21, 0.012, 0.012, P.HITAM, "logam", 1.0, Vector3(0, i * PI / 4, 0))
					p.b(cos(i * PI / 2) * 0.1, -0.27, sin(i * PI / 2) * 0.1, 0.012, 0.18, 0.012, P.HITAM, "logam")
				bola.blob(Transform3D(Basis.IDENTITY, Vector3(0, -0.17, 0)), Vector3(0.075, 0.08, 0.075), Color.WHITE, 0.0)
				turun = 0.3
		p.pasang(simpul)
		var mat: StandardMaterial3D = MB.mat("nyala").duplicate()
		if not bola.is_empty():
			bola.node(simpul, mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sorot: SpotLight3D = null
		if e[3] != 2:
			sorot = SpotLight3D.new()
			sorot.position.y = -turun
			sorot.rotation.x = -PI / 2
			sorot.light_color = data[0]
			sorot.spot_range = data[2]
			sorot.spot_angle = data[3]
			sorot.spot_angle_attenuation = 0.7
			sorot.spot_attenuation = 0.9
			sorot.shadow_bias = 0.05
			sorot.distance_fade_enabled = true
			sorot.distance_fade_begin = 16.0
			sorot.distance_fade_length = 6.0
			sorot.distance_fade_shadow = 13.0
			simpul.add_child(sorot)
		_daftar_lampu(a, sorot, mat, data[0], data[1], e[3])


func _daftar_lampu(a: String, sorot: SpotLight3D, mat: StandardMaterial3D, warna: Color, e: float, mode: int) -> void:
	var l := {"area": a, "sorot": sorot, "mat": mat, "warna": warna, "e": e, "mode": mode, "f": _r.randf() * 100.0, "k": -1.0}
	_lampu.append(l)
	_nyalakan(l, _dasar(l))


func _dasar(l: Dictionary) -> float:
	return 0.0 if l.mode == 2 or (l.area == "kos" and not _listrik) else 1.0


func _nyalakan(l: Dictionary, k: float) -> void:
	if l.k == k:
		return
	l.k = k
	if l.sorot:
		l.sorot.light_energy = l.e * k * REDUP * TERANG
		l.sorot.visible = k > 0.01
	l.mat.albedo_color = Color(0.09, 0.09, 0.085).lerp((l.warna as Color) * 1.5, k)


func set_power(on: bool) -> void:
	if _listrik == on:
		return
	_listrik = on
	for l: Dictionary in _lampu:
		_nyalakan(l, _dasar(l))


func flicker(area: String, dur: float) -> void:
	_kedip[area] = maxf(_kedip.get(area, 0.0), dur)


func set_prop(nama: String, on: bool) -> void:
	if not _prop.has(nama) or _prop[nama] == on:
		return
	_prop[nama] = on
	match nama:
		"api":
			_api_lidah.amount_ratio = 1.0 if on else 0.3
		"fajar":
			_hujan.emitting = not on
			create_tween().tween_method(_atur_fajar, _k_fajar, 1.0 if on else 0.0, 5.0)
		"lift_buka":
			for g: Dictionary in _gerbang_lift:
				(g.bentuk as CollisionShape3D).set_deferred("disabled", on)
				create_tween().tween_property(g.node, "scale:x", 0.14 if on else 1.0, 1.6).set_trans(Tween.TRANS_SINE)


func _atur_fajar(k: float) -> void:
	_k_fajar = k
	_bulan.light_color = Color(0.45, 0.56, 0.85).lerp(Color(1.0, 0.72, 0.52), k)
	_bulan.light_energy = lerpf(3.4, 9.0, k)
	_area_kamera = ""


func _suasana() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.tonemap_exposure = 1.15
	_env.tonemap_white = 4.0
	_env.glow_enabled = true
	_env.glow_intensity = 0.35
	_env.glow_bloom = 0.04
	_env.glow_hdr_threshold = 1.0
	_env.fog_enabled = true
	_env.volumetric_fog_length = 28.0
	_env.volumetric_fog_ambient_inject = 0.0
	_env.volumetric_fog_gi_inject = 0.0
	_env.ssao_intensity = 2.4
	_env.ssao_radius = 0.7
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 0.88
	_env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_pakai_suasana("kos")


func _pakai_suasana(a: String) -> void:
	_area_kamera = a
	var s: Array = SUASANA[a].duplicate()
	if a == "kos" and _k_fajar > 0.0:
		for i in s.size():
			s[i] = lerp(s[i], SUASANA["fajar"][i], _k_fajar)
	_env.background_color = s[0]
	_env.ambient_light_color = s[1]
	_env.ambient_light_energy = s[2] * lerpf(TERANG, 1.0, _k_fajar)
	_env.fog_light_color = s[3]
	_env.fog_density = s[4]
	_env.volumetric_fog_density = s[4] * 0.55
	_env.volumetric_fog_albedo = Color(0.75, 0.78, 0.8) if a != "sarang" else Color(0.9, 0.5, 0.45)


func _terapkan_kualitas() -> void:
	_kualitas = Net.cfg.kualitas
	var bagus := _kualitas == 1
	_env.volumetric_fog_enabled = bagus
	_env.ssao_enabled = bagus
	for l: Dictionary in _lampu:
		if l.sorot:
			l.sorot.shadow_enabled = bagus


func _process(dt: float) -> void:
	if Net.dedicated or _env == null:
		return
	_waktu += dt
	if _kualitas != Net.cfg.kualitas:
		_terapkan_kualitas()
	var kam := get_viewport().get_camera_3d()
	if kam and area_of(kam.global_position) != _area_kamera:
		_pakai_suasana(area_of(kam.global_position))
	for a: String in _kedip:
		_kedip[a] = maxf(_kedip[a] - dt, 0.0)
	for l: Dictionary in _lampu:
		var k := _dasar(l)
		if k > 0.0:
			var acak := sin(_waktu * 37.0 + l.f) * sin(_waktu * 23.3 + l.f * 2.0) + sin(_waktu * 7.1 + l.f * 3.0)
			if _kedip.get(l.area, 0.0) > 0.0:
				k = 0.0 if acak > -0.1 else 1.15
			elif l.mode == 1 and fmod(_waktu + l.f, 7.0) < 1.4:
				# Neon rusak: lama menyala, lalu tersendat beberapa kali.
				k = 0.12 if acak > 0.25 else 0.9
		_nyalakan(l, k)
	for e: Dictionary in _ayun:
		(e.n as Node3D).rotation = Vector3(sin(_waktu * e.v + e.f) * e.a, e.y + sin(_waktu * 0.21 + e.f) * 0.12, sin(_waktu * e.v * 0.83 + e.f * 2.0) * e.a)
	for e: Dictionary in _denyut:
		var k := pow(maxf(0.0, sin(_waktu * 2.3 + e.f)), 6.0) + 0.55 * pow(maxf(0.0, sin(_waktu * 2.3 + e.f - 0.75)), 6.0)
		if e.has("n"):
			(e.n as Node3D).scale = Vector3.ONE * (1.0 + k * 0.09)
		else:
			(e.l as Light3D).light_energy = e.e * (0.62 + 0.6 * k) * 0.55 * TERANG
	_semut.uv1_offset = Vector3(randf(), randf(), 0)
	_api_cahaya.light_energy = (7.8 if _prop.api else 1.3) * (0.85 + 0.15 * sin(_waktu * 11.0) * sin(_waktu * 7.3))
	_kilatkan(dt)


func _kilatkan(dt: float) -> void:
	_petir -= dt
	if _petir > 0.0 or _area_kamera != "kos" or _prop.fajar:
		return
	_petir = randf_range(14.0, 38.0)
	var e := randf_range(14.0, 26.0)
	_kilat.visible = true
	var tw := create_tween()
	for k: float in [1.0, 0.15, 0.8, 0.05, 0.35, 0.0]:
		tw.tween_property(_kilat, "light_energy", e * k, 0.06)
	tw.tween_callback(_kilat.hide)
	get_tree().create_timer(randf_range(0.4, 1.8)).timeout.connect(Sfx.play.bind("guntur", Vector3(6, 8, 36), 0.0, 0.12, 90.0))


# ------------------------------------------------------------------ jalur

func _kena(k: Rect2, a: Vector2, e: Vector2) -> bool:
	if k.has_point(a) or k.has_point(e):
		return true
	var s0 := k.position
	var s1 := k.end
	for q: Array in [[s0, Vector2(s1.x, s0.y)], [Vector2(s1.x, s0.y), s1], [s1, Vector2(s0.x, s1.y)], [Vector2(s0.x, s1.y), s0]]:
		if Geometry2D.segment_intersects_segment(a, e, q[0], q[1]) != null:
			return true
	return false


func _bersih(a: String, p: Vector3, q: Vector3) -> bool:
	return not (_halang[a] as Array).any(func(k: Rect2) -> bool: return _kena(k, Vector2(p.x, p.z), Vector2(q.x, q.z)))


func _jalur(a: String) -> void:
	var peta: Array = AREA[a].peta
	for y in peta.size():
		for x: int in peta[y].length():
			var k := _huruf(a, x, y)
			var p := _pusat(a, x, y)
			if k != "#" and _bersih(a, p, p):
				_astar.add_point(_id(a, x, y), p)
				_sel[_id(a, x, y)] = a + ":" + k
	for y in peta.size():
		for x: int in peta[y].length():
			for arah: String in ["S", "E"]:
				var x2 := x + (1 if arah == "E" else 0)
				var y2 := y + (1 if arah == "S" else 0)
				var i := _id(a, x, y)
				var j := _id(a, x2, y2)
				if not _sel.has(i) or not _sel.has(j) or not _bersih(a, _pusat(a, x, y), _pusat(a, x2, y2)):
					continue
				var bk := _bukaan(a, x, y, arah)
				if _sel[i] != _sel[j] and (bk.is_empty() or bk.y0 > 0.0):
					continue
				if not bk.is_empty() and bk.id != "" and doors[bk.id].state == 2:
					continue
				_astar.connect_points(i, j)


## Titik jalur terdekat; utamakan yang satu ruang supaya tidak menembus dinding.
func _titik_dekat(p: Vector3) -> int:
	var a := area_of(p)
	var c := _sel_di(p)
	var ruang := room_at(p)
	if ruang != "" and _sel.has(_id(a, c.x, c.y)):
		return _id(a, c.x, c.y)
	var best := -1
	var jarak := INF
	for i: int in _sel:
		if not (_sel[i] as String).begins_with(a + ":"):
			continue
		var j := _astar.get_point_position(i).distance_squared_to(p) + (0.0 if _sel[i] == ruang else 10000.0)
		if j < jarak:
			jarak = j
			best = i
	return best


func path(a: Vector3, b: Vector3) -> PackedVector3Array:
	if area_of(a) != area_of(b):
		return PackedVector3Array()
	var p := _astar.get_point_path(_titik_dekat(a), _titik_dekat(b))
	# Sudah berada di ruas pertama: jangan mundur ke pusat sel dulu.
	if p.size() > 1:
		var a0 := Vector3(a.x, 0, a.z)
		if Geometry3D.get_closest_point_to_segment(a0, p[0], p[1]).distance_to(a0) < 0.3:
			p.remove_at(0)
	return p


func door_between(a: Vector3, b: Vector3) -> String:
	if area_of(a) != area_of(b):
		return ""
	var p := _sel_di(a)
	var q := _sel_di(b)
	var awal := p.min(q)
	match (q - p).abs():
		Vector2i(1, 0): return _tepi.get("%s:%d:%d:E" % [area_of(a), awal.x, awal.y], "")
		Vector2i(0, 1): return _tepi.get("%s:%d:%d:S" % [area_of(a), awal.x, awal.y], "")
	return ""


func random_cell(area: String) -> Vector3:
	var awal := _titik_dekat(markers["spawn_" + area])
	var antre := [awal]
	var lihat := {awal: true}
	while not antre.is_empty():
		for n: int in _astar.get_point_connections(antre.pop_back()):
			if not lihat.has(n):
				lihat[n] = true
				antre.append(n)
	return _astar.get_point_position(lihat.keys().pick_random())


func clear_line(a: Vector3, b: Vector3, mask := 1) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, mask)).is_empty()


## Seluruh lebar wajah di `at` terlihat, bukan cuma titik tengahnya.
func clear_face(dari: Vector3, at: Vector3) -> bool:
	var sisi := (at - dari).cross(Vector3.UP).normalized() * 0.35
	return clear_line(dari, at) and clear_line(dari, at + sisi) and clear_line(dari, at - sisi)


# ------------------------------------------------------------------ pemasangan ruang

func _ruang(a: String, k: String) -> Perabot:
	var peta: Array = AREA[a].peta
	var lo := Vector2i(99, 99)
	var hi := Vector2i(-1, -1)
	for y in peta.size():
		for x: int in peta[y].length():
			if peta[y][x] == k:
				lo = lo.min(Vector2i(x, y))
				hi = hi.max(Vector2i(x, y))
	var p := Perabot.new((hi.x - lo.x + 1) * SEL, (hi.y - lo.y + 1) * SEL, AREA[a].h, hash(a + k))
	p.set_meta("k", a + ":" + k)
	p.set_meta("o", Vector3(lo.x * SEL, 0, lo.y * SEL))
	return p


func _selesai(p: Perabot) -> Node3D:
	var kunci: String = p.get_meta("k")
	var a := kunci.get_slice(":", 0)
	var n := Node3D.new()
	n.name = "Isi_" + kunci.get_slice(":", 1)
	get_node(a.capitalize()).add_child(n)
	n.position = p.get_meta("o")
	p.pasang(n, get_node(a.capitalize() + "/Perabot"))
	var xf := n.global_transform
	for e: Array in p.solids:
		var kotak := xf * (e[0] as Transform3D) * AABB(-(e[1] as Vector3) * 0.5, e[1])
		if kotak.end.y > 0.3 and kotak.position.y < 1.6:
			(_halang[a] as Array).append(Rect2(kotak.position.x, kotak.position.z, kotak.size.x, kotak.size.z).grow(0.26))
	var titik: Array[Vector3] = []
	for s in p.spots:
		titik.append(xf * s)
	spots[kunci] = titik
	for e: Array in p.sembunyi:
		var keluar: Vector3 = e[3]
		hides[e[0]] = {"pos": xf * (e[1] as Vector3), "inside": xf * (e[2] as Vector3), "yaw": atan2(-keluar.x, -keluar.z)}
	return n


## Benda tergantung yang berayun pelan sebagai node sendiri. `p` digambar dari titik kait.
func _gantung(induk: Node3D, p: Perabot, pos: Vector3, ayun: float) -> void:
	var n := Node3D.new()
	induk.add_child(n)
	n.position = pos
	p.pasang(n)
	_ayun.append({"n": n, "a": ayun, "v": _r.randf_range(0.5, 0.9), "f": _r.randf() * 10.0, "y": _r.randf() * TAU})


func _denyutkan(induk: Node3D, p: Perabot, pos: Vector3) -> void:
	var n := Node3D.new()
	induk.add_child(n)
	n.position = pos
	p.pasang(n)
	_denyut.append({"n": n, "f": _r.randf() * 0.8})


func _cahaya(induk: Node3D, pos: Vector3, col: Color, e: float, jarak: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = e
	l.omni_range = jarak
	l.distance_fade_enabled = true
	l.distance_fade_begin = 18.0
	l.distance_fade_length = 6.0
	induk.add_child(l)
	return l


## Gerbang gunting lift, dilipat oleh set_prop("lift_buka").
func _gerbang(induk: Node3D, xf: Transform3D, lebar: float) -> void:
	var n := Node3D.new()
	n.transform = xf.translated_local(Vector3(-lebar * 0.5, 0, 0))
	induk.add_child(n)
	var p := Perabot.new(0, 0, 0, 5)
	for i in 9:
		p.b((i + 0.5) * lebar / 9.0, 0.03, 0, 0.025, 2.1, 0.025, P.BESI, "logam")
	for i in 8:
		for y in 4:
			for s: float in [-1.0, 1.0]:
				p.b((i + 1.0) * lebar / 9.0, 0.1 + y * 0.52, s * 0.015, 0.014, 0.56, 0.01, P.KARAT, "logam", 1.0, Vector3(0, 0, s * 0.42))
	p.pasang(n)
	var badan := AnimatableBody3D.new()
	badan.sync_to_physics = false
	badan.collision_layer = 2
	badan.collision_mask = 0
	badan.transform = xf
	induk.add_child(badan)
	# Sel di dalam lift bukan bagian dari jalur, terbuka maupun tertutup.
	var kurung := badan.global_transform * AABB(Vector3(-lebar * 0.5, 0, -1.7), Vector3(lebar, 2.0, 1.8))
	(_halang[area_of(badan.global_position)] as Array).append(Rect2(kurung.position.x, kurung.position.z, kurung.size.x, kurung.size.z))
	_gerbang_lift.append({"node": n, "bentuk": _kotak(badan, Vector3(0, 1.1, 0), Vector3(lebar, 2.2, 0.08))})


# ------------------------------------------------------------------ isi KOS

func _isi_kos() -> void:
	_buat_pintu("kos")
	_kusen("kos")
	_kamar_utara()
	_kamar_bayu()
	_kamar_selatan()
	_ruang_bersama()
	_isi_koridor()


func _kamar_utara() -> void:
	# 1: mahasiswa teknik, skripsinya tidak pernah selesai.
	var p := _ruang("kos", "1")
	p.tembok("U", 3.38).kasur(Color("35507a"), Color("6a6a70"))
	p.tembok("B", 1.0).lemari(1, Color("7a6248"))
	p.tembok("T", 2.75).meja_lipat(Color("a03a3a"))
	p.tembok("T", 2.75, 0.27).laptop()
	p.tembok("U", 1.35).lemari_plastik(Color("3f7a86"))
	p.tembok("U", 2.3).rak(0.75, 1.0, 3)
	p.tembok("B", 1.9).galon(false)
	p.tembok("T", 3.5).kardus(0.5, "SKRIPSI REVISI 9")
	p.tembok("B", 2.35).kipas()
	p.tembok("S", 2.7, 1.75).gantungan([Color("2a3a5a"), Color("6a6a66"), Color("7a2a2a")])
	p.tembok("B", 2.1, 1.3).poster("PERSIB\n2014", Color("2a4aa0"), Color("d8d8e0"))
	p.tembok("T", 3.0, 1.3).kalender("JUNI 2016")
	for i in 7:
		p.di(p.r.randf_range(1.2, 2.8), p.r.randf_range(1.2, 3.2), p.r.randf() * 360.0).b(0, 0, 0, 0.2, 0.004, 0.28, P.KERTAS)
	p.di(2.95, 2.45, 80).mangkuk()
	p.di(3.0, 2.2).gelas()
	p.di(2.35, 0.2, 0, 1.0).mi(3)
	p.tembok("S", 2.6).titik(0, 0.03, 0.35)
	_selesai(p)

	# 2: karyawati, kamar paling rapi. Seragamnya masih digantung untuk besok.
	p = _ruang("kos", "2")
	p.tembok("U", 3.38).kasur(Color("b56a80"), Color("d0a0a8"), true)
	p.di(3.3, 0.75, 20, 0.52).boneka(Color("a8845a"))
	p.tembok("U", 2.55).lemari_plastik(Color("c07a90"))
	p.tembok("B", 2.1).meja(1.0, 0.45, 0.72, Color("b09a86"))
	p.tembok("B", 2.1, 0.85).cermin(0.5, 0.75, true)
	for i in 6:
		p.di(0.25 + 0.05 * (i % 2), 1.75 + i * 0.09, 0, 0.72).botol([Color("a04a5a"), P.PUTIH, Color("4a6a8a")][i % 3], 0.13 + 0.03 * (i % 3))
	p.tembok("U", 1.3).lemari(2, Color("a08a72"))
	p.tembok("T", 2.9, 1.75).gantungan([Color("8a1f2a"), P.PUTIH, Color("2a2a34")])
	p.tembok("S", 2.4, 1.2).poster("SEMANGAT\nPAGI!", Color("d8c08a"), Color("a03a50"))
	p.tembok("U", 2.0, 1.35).kalender("FEBRUARI 2017")
	p.di(2.4, 2.5, 10).b(0, 0, 0, 1.1, 0.012, 0.7, Color("8a5a66"))
	p.tembok("S", 3.4).kipas(Color("b88a94"))
	p.di(2.4, 3.5, 170).sandal(Color("c0607a"))
	p.tembok("S", 2.85).titik(0, 0.03, 0.3)
	_selesai(p)

	# 3: Ratri. Barangnya sudah masuk kardus, tapi tidak pernah pindah. Coretan hari menutupi dinding.
	p = _ruang("kos", "3")
	p.tembok("U", 3.38).kasur(Color("c9a93a"), Color("a08a4a"), true)
	p.tembok("U", 1.1).kardus(0.55, "PINDAHAN")
	p.tembok("U", 1.8).kardus(0.48, "BUKU")
	p.di(1.15, 0.12, 0, 0.4).kardus(0.42, "DAPUR")
	p.tembok("U", 2.45).rak(0.7, 0.75, 2)
	p.tembok("B", 1.6).meja(0.9, 0.42, 0.7)
	p.di(0.3, 1.35, 0, 0.71).lilin()
	p.di(0.28, 1.85, 90, 0.7).buku(5)
	# Cerminnya ditutup kain.
	p.tembok("B", 1.55, 1.05).cermin(0.45, 0.65)
	p.b(0, -0.05, 0.045, 0.56, 0.78, 0.02, Color("5a4a3a"), "kering", 0.92)
	p.tembok("T", 2.9, 1.8).gantungan([Color("c9a227"), Color("c9a227"), Color("c9a227"), Color("c9a227")])
	p.tembok("S", 3.2).koper(Color("6a5a2a"))
	for i in 46:
		p.tembok("U", 0.35 + (i % 23) * 0.11, 1.42 + floorf(i / 23.0) * 0.32)
		for j in 4:
			p.b(j * 0.018 - 0.027, 0, 0.004, 0.006, 0.17, 0.003, P.HITAM, "kering", 1.0, Vector3(0, 0, p.r.randf_range(-0.12, 0.12)))
		p.b(0, 0.08, 0.005, 0.09, 0.006, 0.003, P.HITAM, "kering", 1.0, Vector3(0, 0, 0.5))
	p.tembok("U", 1.6, 2.2).tulis("NAMAKU RATRI", 0, 0, 0.012, 0.2, Color("14100c"), Vector3(0, 0, 0.03))
	p.tembok("S", 2.7, 1.6).tulis("SUDAH BAYAR LUNAS", 0, 0, 0.012, 0.12, Color("14100c"), Vector3(0, 0, -0.04))
	p.tembok("T", 1.2, 1.45).bingkai(0.3, 0.24, Color("8a7a5a"), 2)
	p.tembok("S", 2.6).titik(0, 0.03, 0.3)
	_cahaya(_selesai(p), Vector3(0.35, 0.98, 1.35), Color(1.0, 0.62, 0.25), 0.7, 3.6)

	# 4: keluarga penjual bakso. Kasur anak masih ada, anaknya tidak.
	p = _ruang("kos", "4")
	p.tembok("U", 3.38).kasur(Color("4a7a5a"), Color("8a6a3a"))
	p.tembok("U", 2.4).b(0, 0, 0.36, 0.95, 0.14, 0.62, Color("6aa0b0"))
	p.b(0.2, 0.14, 0.2, 0.36, 0.08, 0.24, P.PUTIH, "kering", 0.8)
	p.tembok("B", 1.0).lemari(3, Color("8a6a4a"))
	p.tembok("B", 2.1).rak(1.0, 1.1, 3, P.KAYU, "piring")
	p.tembok("U", 1.5, 1.25).bingkai(0.5, 0.4, Color("7a8a9a"), 3)
	p.tembok("T", 2.5).kardus(0.5, "KERUPUK")
	p.tembok("T", 3.1).kardus(0.44, "SAUS")
	p.di(1.7, 2.2, 40).boneka(Color("6a86b0"))
	for i in 9:
		p.di(p.r.randf_range(1.5, 2.6), p.r.randf_range(2.0, 3.0), p.r.randf() * 360).b(0, 0, 0, 0.07, 0.06, 0.07, Color.from_hsv(p.r.randf(), 0.6, 0.6))
	for i in 5:
		p.tembok("S", 2.5 + i * 0.22, 0.4 + p.r.randf() * 0.5).b(0, 0, 0.004, 0.12, 0.16, 0.003, P.KERTAS, "kering", 1.0, Vector3(0, 0, p.r.randf() - 0.5))
	# Garis tinggi badan anak: berhenti di yang keenam.
	for i in 6:
		p.tembok("S", 2.2, 0.62 + i * 0.075).b(0, 0, 0.004, 0.14, 0.008, 0.003, P.HITAM)
	p.di(2.8, 3.55).titik(0, 0.03, 0)
	_selesai(p)

	# 5: penulis buku harian. Dinding timur ditutup koran, semua jam menunjuk pukul sama.
	p = _ruang("kos", "5")
	p.tembok("U", 3.38).kasur(Color("7a7a82"), Color("4a4a5a"))
	p.tembok("U", 1.9).meja(1.2, 0.5, 0.74)
	p.di(2.05, 0.35, 0, 0.745).kertas("buku5", false)
	p.di(1.5, 0.2, 0, 0.74).buku(6)
	p.di(2.35, 0.3, 0, 0.74).gelas()
	p.di(2.0, 0.95, 180).kursi(Color("5a6a7a"))
	p.tembok("B", 1.0).lemari(4, Color("6a5a4a"))
	p.tembok("B", 2.1).rak(1.0, 1.7, 5)
	p.di(1.6, 2.1).buku(7)
	p.di(1.9, 2.35, 40).buku(5)
	p.tembok("T", 2.7).koper(Color("3a4a5a"))
	p.tembok("T", 3.3).kardus(0.45, "PINDAH")
	for i in 5:
		p.tembok("U", 0.7 + i * 0.42, 1.75 + 0.18 * (i % 2)).jam_dinding()
	for i in 14:
		p.tembok("T", 0.4 + (i % 5) * 0.5, 1.2 + floorf(i / 5.0) * 0.42).b(0, 0, 0.004 + 0.002 * (i % 3), 0.5, 0.42, 0.003, P.KERTAS * p.r.randf_range(0.6, 0.9), "kering", 1.0, Vector3(0, 0, p.r.randf_range(-0.1, 0.1)))
	p.di(2.6, 3.4).titik(0, 0.03, 0)
	_selesai(p)

	# 6: kosong. Plafon jebol, noda di kasur berbentuk orang.
	p = _ruang("kos", "6")
	p.tembok("U", 3.38).b(0, 0, 0.99, 0.92, 0.17, 1.88, Color("8a7a5a"))
	p.pad(0, 0.99, 0.96, 1.9, 0.35)
	p.noda(0, 0.35, 0.2, Color("2a1a0c"), 0.171)
	p.b(0, 0.17, 1.05, 0.42, 0.005, 1.1, Color("2a1a0c"), "basah", 0.7)
	p.b(-0.27, 0.17, 0.85, 0.09, 0.005, 0.7, Color("2a1a0c"), "basah", 0.8, Vector3(0, 0.25, 0))
	p.b(0.27, 0.17, 0.85, 0.09, 0.005, 0.7, Color("2a1a0c"), "basah", 0.8, Vector3(0, -0.25, 0))
	p.tembok("B", 1.2).lemari(5, Color("5a4636"))
	p.di(2.0, 1.95, 25).ember(Color("a03a30"), Color("2a1a10"))
	for i in 7:
		p.di(1.9 + p.r.randf_range(-0.6, 0.6), 2.1 + p.r.randf_range(-0.6, 0.5), p.r.randf() * 360).b(0, 0, 0, p.r.randf_range(0.1, 0.4), 0.012, p.r.randf_range(0.1, 0.3), Color("8a7a5c"), "kering", 1.0, Vector3(0.1, 0, 0.1))
	p.di(2.0, 2.0, 0, 2.785).b(0, 0, 0, 1.0, 0.01, 0.8, Color("050404"), "nyala")
	for i in 5:
		p.b(-0.4 + i * 0.2, -0.22, 0.38, 0.17, 0.24, 0.01, Color("8a7a5c"), "kering", 1.0, Vector3(0.5, 0, p.r.randf() - 0.5))
	p.juntai(Vector3(-0.3, 0, 0), Vector3(0.35, 0.0, 0.1), 0.7, 0.012, P.HITAM)
	p.tembok("U", 1.8).kardus(0.4)
	p.tembok("S", 3.1).b(0, 0, 0.16, 0.9, 1.85, 0.12, Color("9a8a6a"), "kering", 1.0, Vector3(-0.1, 0, 0))
	p.tembok("S", 2.3).titik(0, 0.03, 0.35)
	p.di(3.5, 2.6).titik(0, 0.03, 0)
	_selesai(p)


func _kamar_bayu() -> void:
	var p := _ruang("kos", "7")
	p.tembok("B", 3.35).kasur(Color("3a4a6a"), Color("5a5a5a"))
	p.tembok("U", 2.0).meja(1.7, 0.6)
	p.di(1.45, 0.35, 0, 0.74).laptop()
	p.di(1.8, 0.3, 15, 0.74).buku(5)
	p.di(2.35, 0.5, 0, 0.74).gelas()
	p.di(2.0, 1.0, 175).kursi(Color("3a3a40"))
	# Lampu belajar.
	p.di(2.7, 0.35, 0, 0.74).c(0, 0.0, 0, 0.06, 0.07, 0.02, 7, P.HITAM)
	p.s([Vector3(0, 0.02, 0), Vector3(0, 0.3, -0.04), Vector3(-0.1, 0.42, 0.08)], 0.01, P.HITAM)
	p.c(-0.1, 0.36, 0.1, 0.07, 0.03, 0.08, 7, Color("7a2a20"))
	# Dinding penyelidikan: foto, potongan koran, benang merah.
	var paku := []
	for i in 22:
		var x := 0.55 + (i % 11) * 0.44 + p.r.randf_range(-0.1, 0.1)
		var y := 1.3 + floorf(i / 11.0) * 0.52 + p.r.randf_range(-0.08, 0.1)
		if i % 3 == 0:
			p.tembok("U", x, y).b(0, -0.12, 0.004, 0.26, 0.3, 0.004, P.KERTAS * 0.8, "kering", 1.0, Vector3(0, 0, p.r.randf_range(-0.15, 0.15)))
			for j in 5:
				p.b(0, 0.1 - j * 0.045, 0.008, 0.19, 0.014, 0.002, P.HITAM)
		else:
			p.tembok("U", x, y - 0.1).bingkai(0.18, 0.22, Color("8a8a7a"), 1)
		paku.append(Vector3(x, y + 0.1, 0.12))
	p.di(0, 0)
	for i in 26:
		var a: Vector3 = p.acak(paku)
		var e: Vector3 = p.acak(paku)
		if a != e:
			p.juntai(a, e, 0.03, 0.004, Color("b01414"), "kering", 3, 3)
	p.tembok("U", 3.3, 2.4).tulis("SIAPA YANG BAYAR KAMAR 3?", 0, 0, 0.012, 0.15, Color("7a1010"))
	p.tembok("T", 3.0, 1.9).tulis("1987 > 2019 > ???", 0, 0, 0.012, 0.11, Color("14100c"))
	# Poster orang hilang di dinding barat.
	p.tembok("B", 1.4, 1.05).b(0, 0, 0.008, 0.56, 0.78, 0.008, P.PUTIH * 1.15)
	p.tulis("HILANG", 0, 0.69, 0.016, 0.15, Color("8a1010"))
	p.b(0, 0.27, 0.014, 0.32, 0.33, 0.004, Color("9a927a"))
	p.b(0, 0.27, 0.018, 0.24, 0.14, 0.003, Color("c9a227"), "kering", 0.6)
	p.c(0, 0.5, 0.0165, 0.075, 0.075, 0.003, 9, P.HITAM, "kering", Vector3(PI / 2, 0, 0))
	p.c(0, 0.48, 0.0185, 0.058, 0.058, 0.004, 9, Color("c09a78"), "kering", Vector3(PI / 2, 0, 0))
	p.b(0.075, 0.4, 0.018, 0.035, 0.12, 0.003, P.HITAM, "kering", 0.6)
	p.tulis("RATRI AYUNINGTYAS, 23 th\n14 Maret 2019", 0, 0.2, 0.016, 0.045, P.HITAM)
	p.tulis("Mbak, pulang.", 0, 0.08, 0.016, 0.06, Color("2a2a6a"), Vector3(0, 0, 0.05))
	p.pakai("poster", 0, 0.4, 0.08, Vector3(0.7, 0.95, 0.2))
	p.tembok("S", 4.6).lemari_plastik(Color("4a5a6a"))
	p.tembok("S", 5.3).kardus(0.48, "KASET")
	p.tembok("S", 1.6, 1.7).gantungan([Color("4a5a3a"), Color("3a3a4a")])
	p.tembok("T", 3.4).kardus(0.5)
	p.tembok("T", 2.5).galon(false)
	for i in 5:
		p.di(3.4 + p.r.randf_range(-0.4, 1.0), 2.2 + p.r.randf_range(-0.3, 0.8), p.r.randf() * 360).b(0, 0, 0, 0.2, 0.004, 0.28, P.KERTAS)
	p.di(3.9, 3.6).mangkuk()
	p.di(7.92, 1.05, -90).lift(1.9, 1.7, "lift_kos")
	p.di(5.9, 3.5).titik(0, 0.03, 0)
	_gerbang(_selesai(p), Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(6.26, 0, 1.05)), 1.78)


func _kamar_selatan() -> void:
	# 8: tukang pijat tua.
	var p := _ruang("kos", "8")
	p.tembok("S", 0.62).kasur(Color("8a6a4a"), Color("5a4a3a"), true)
	p.tembok("B", 1.0).meja(0.9, 0.45, 0.72)
	p.di(0.3, 0.75, 90, 0.72).radio()
	for i in 7:
		p.di(0.22 + 0.13 * (i % 2), 1.05 + i * 0.06, 0, 0.72).botol([Color("4a2a10"), Color("5a6a2a"), Color("2a4a3a")][i % 3], 0.2)
	p.tembok("T", 3.0).lemari(6)
	p.di(2.1, 2.2, 90).b(0, 0, 0, 1.6, 0.01, 0.9, Color("a08a50"))
	p.tembok("S", 2.0, 1.2).poster("TITIK\nREFLEKSI", P.KERTAS, Color("9a4a3a"), 0.6, 0.85)
	p.tembok("U", 1.0, 1.3).kalender("AGUSTUS 1998")
	p.tembok("B", 1.8, 1.35).bingkai(0.34, 0.44, Color("6a6a5a"), 1)
	p.tembok("S", 2.6).s([Vector3(0, 0, 0.3), Vector3(0, 0.85, 0.06), Vector3(0.08, 0.92, 0.06), Vector3(0.14, 0.85, 0.08)], 0.016, P.KAYU_TUA)
	p.di(1.6, 3.4).titik(0, 0.03, 0)
	_selesai(p)

	# 9: anak band.
	p = _ruang("kos", "9")
	p.tembok("S", 0.62).kasur(Color("2a2a30"), Color("6a2a2a"))
	p.tembok("S", 1.5).gitar()
	p.tembok("T", 2.4).b(0, 0, 0.22, 0.6, 0.62, 0.4, P.HITAM)
	p.c(0, 0.3, 0.425, 0.22, 0.22, 0.01, 10, Color("3a3a3c"), "kering", Vector3(PI / 2, 0, 0))
	p.pad(0, 0.22, 0.6, 0.42, 0.62)
	p.titik(0, 0.65, 0.2)
	p.tembok("T", 3.2).lemari_plastik(Color("4a4a5a"))
	p.tembok("B", 1.0).lemari(7, Color("4a4038"))
	p.tembok("B", 1.75).kardus(0.4, "KABEL")
	for i in 6:
		p.tembok(["U", "S", "T"][i % 3], [0.7, 2.3, 1.7, 1.4, 3.0, 2.4][i], 1.15 + 0.12 * (i % 2)).poster(["MELATI\nMALAM", "BURUNG\nHANTU", "KARAT", "LAMPU\nKOTA", "KONSER\nTERAKHIR", "SUNYI"][i], [P.HITAM, Color("7a1a1a"), Color("c0a030")][i % 3], [P.PUTIH, Color("d0b040"), P.HITAM][i % 3])
	for i in 7:
		p.di(p.r.randf_range(1.6, 2.4), p.r.randf_range(2.4, 3.4)).c(0, 0.032, 0, 0.032, 0.032, 0.11, 7, [Color("a02a2a"), P.BAJA][i % 2], "logam", Vector3(PI / 2, p.r.randf() * 6, 0))
	p.di(2.6, 2.7).juntai(Vector3(-1, 0.01, 0), Vector3(0.6, 0.01, -0.3), 0, 0.01, P.HITAM)
	p.di(2.5, 3.4, 30).mangkuk(Color("3a3018"))
	p.di(2.2, 3.55).titik(0, 0.03, 0)
	_selesai(p)

	# 10: penjahit. Manekinnya menghadap pintu.
	p = _ruang("kos", "a")
	p.tembok("S", 0.62).kasur(Color("a0705a"), Color("7a4a4a"), true)
	p.tembok("B", 1.0).mesin_jahit()
	p.di(1.0, 1.0, -90).kursi(Color("7a5a3a"))
	p.tembok("S", 1.75).manekin(Color("c9a227"))
	p.tembok("S", 2.4).manekin(Color("7a7068"))
	p.tembok("T", 3.0).lemari(8, Color("7a5a48"))
	p.tembok("U", 1.2, 1.75).gantungan([Color("c9a227"), Color("6a7a5a"), Color("5a5a7a"), Color("a06a5a")])
	for i in 6:
		p.di(1.2 + i * 0.28, 2.2 + p.r.randf_range(-0.3, 0.5), p.r.randf() * 360).b(0, 0, 0, 0.3, 0.012, 0.18, Color.from_hsv(p.r.randf(), 0.4, 0.5), "kering", 0.6)
	p.tembok("B", 1.0, 1.4).tulis("TERIMA JAHITAN\nSERAGAM & KEBAYA", 0, 0, 0.01, 0.09, Color("5a2a2a"))
	p.di(2.2, 3.0).titik(0, 0.03, 0)
	_selesai(p)

	# 11: kamar yang mulai berubah. Plastik di lantai, sesuatu tumbuh di sudut.
	p = _ruang("kos", "b")
	p.tembok("S", 0.62).kasur(Color("5a3a34"), Color("3a2422"))
	p.di(2.0, 2.0).b(0, 0, 0, 3.0, 0.006, 2.6, Color("5a666a"), "basah", 0.98)
	p.noda(0.2, 0.2, 0.5, P.DARAH, 0.007)
	p.di(0.35, 3.6)
	for i in 9:
		p.g(p.r.randf_range(-0.2, 0.8), p.r.randf_range(0.1, 2.6), p.r.randf_range(-0.1, 0.25), Vector3.ONE * p.r.randf_range(0.14, 0.32), [P.DAGING, P.DAGING * 0.7, P.LEMAK][i % 3], "daging", 0.35)
	p.tembok("S", 1.0, 1.6).akar(9, 1.7, 1.0)
	p.tembok("B", 3.2, 1.4).akar(9, 1.6, 1.0)
	p.tembok("B", 1.0).lemari(9, Color("6a4a3a"))
	p.tembok("T", 2.6).meja(0.9, 0.45)
	p.di(3.65, 2.4, -90, 0.74).mangkuk(P.DARAH)
	p.di(3.6, 2.75, -90, 0.74).golok(0, 0, 0)
	p.tembok("T", 2.6, 1.1).tulis("DIA LAPAR KALAU TERANG", 0, 0, 0.012, 0.13, Color("3a0808"))
	p.tembok("U", 1.0, 1.25).kalender("MARET 2019")
	p.di(2.5, 3.6).usus(0, 0)
	p.di(2.0, 3.4).titik(0, 0.03, 0)
	var n := _selesai(p)
	var bengkak := Perabot.new(0, 0, 0, 3)
	bengkak.g(0, 0, 0, Vector3(0.34, 0.42, 0.3), P.DAGING, "daging", 0.3, 2)
	_denyutkan(n, bengkak, Vector3(0.3, 1.5, 3.7))


func _ruang_bersama() -> void:
	# Ruang makan.
	var p := _ruang("kos", "D")
	p.di(2.0, 4.0).meja_makan()
	for e: Array in [[1.5, 3.25, 0, 0], [2.4, 3.2, 8, 1], [1.6, 4.78, 180, 2], [2.45, 4.8, 175, 0]]:
		p.di(e[0], e[1], e[2]).kursi([Color("2f6a4a"), Color("8a2f2f"), Color("2f4a7a")][e[3]])
	p.di(3.35, 4.3, 60).kursi(Color("8a2f2f"), true)
	p.tembok("U", 8.0).tv()
	p.di(8.0, 2.35).b(0, 0, 0, 2.2, 0.012, 1.3, Color("7a4a34"))
	p.b(0, 0.012, 0, 1.9, 0.004, 1.0, Color("a07a44"))
	p.di(7.5, 2.1, 30).b(0, 0, 0, 0.42, 0.14, 0.42, Color("6a3a5a"), "kering", 0.8)
	p.di(8.45, 2.5, 80).b(0, 0.014, 0, 0.05, 0.02, 0.16, P.HITAM)
	p.tembok("S", 8.2).sofa(1.7, Color("6a4a34"))
	p.tembok("B", 1.6).galon()
	p.tembok("U", 1.4).rak(1.4, 0.9, 2, P.KAYU, "piring")
	p.di(1.2, 0.2, 0, 0.92).rice_cooker()
	p.di(1.75, 0.2, 0, 0.92).mi(6)
	p.tembok("U", 3.2, 1.9).jam_dinding()
	p.tembok("B", 4.0, 1.3).kalender("MARET 2019")
	p.tembok("B", 5.0, 1.2).poster("PENDEKAR\nSUNYI", Color("a08a5a"), Color("4a2a1a"))
	p.tembok("S", 2.0, 1.1).bingkai(0.9, 0.55, Color("5a7a6a"), 5)
	p.tembok("S", 2.0, 1.72).tulis("PENGHUNI 2019, SEBELUM LEBARAN", 0, 0, 0.01, 0.06, P.HITAM)
	p.tembok("T", 5.2).tanaman()
	p.di(6.6, 2.7, 20).gelas()
	p.di(9.2, 3.9).titik(0, 0.03, 0)
	p.di(0.4, 5.6).titik(0, 0.03, 0)
	_layar(_selesai(p), Vector3(7.95, 0.73, 0.547), Vector2(0.5, 0.42), Color(0.55, 0.62, 0.66))

	# Dapur.
	p = _ruang("kos", "k")
	p.tembok("U", 2.9).dapur(5.0)
	p.tembok("U", 1.6, 0.81).kompor()
	p.tembok("U", 4.0, 0.81).wastafel()
	p.tembok("U", 2.6, 0.81).rice_cooker()
	p.di(2.95, 0.35, 10, 0.81).mi(5)
	p.di(3.25, 0.35, 0, 0.81).botol(Color("2a1408"), 0.28)
	p.di(3.35, 0.45, 0, 0.81).botol(Color("7a5a10"), 0.26)
	# Cobek dan ulekan.
	p.tembok("U", 4.9, 0.81).c(0, 0, 0.25, 0.13, 0.16, 0.06, 9, Color("3a3a38"))
	p.b(0.05, 0.05, 0.22, 0.04, 0.05, 0.16, Color("3a3a38"), "kering", 1.0, Vector3(0.4, 0.5, 0))
	p.tembok("U", 5.65).lpg()
	p.tembok("U", 3.2, 1.55)
	for y in 2:
		p.b(0, y * 0.4, 0.15, 2.4, 0.03, 0.26, P.KAYU, "kayu")
		for i in 8:
			p.c(-1.0 + i * 0.28, y * 0.4 + 0.03, 0.15, 0.07, [0.1, 0.05, 0.09][i % 3], [0.05, 0.16, 0.1][i % 3], 8, [P.PUTIH, Color("5a7a8a"), P.BAJA][(i + y) % 3])
	p.tembok("U", 4.4).titik(0.0, 0.83, 0.3)
	p.tembok("T", 2.4).kulkas()
	p.di(p.w - 0.08 - 0.61, 2.52, -90, 1.2).kertas("nota", true)
	p.tembok("T", 3.5).rak(1.0, 1.5, 4, P.KAYU, "gudang")
	p.tembok("T", 4.8).drum(Color("3a5a7a"))
	p.tembok("S", 1.0).meja(1.2, 0.5)
	p.di(1.2, 5.6, 0, 0.74).ember(Color("7a7a30"), Color("4a4438"))
	for i in 7:
		p.di(0.75, 5.7, 0, 0.74).c(p.r.randf_range(-0.14, 0.14), 0.0, p.r.randf_range(-0.1, 0.1), 0.03, 0.02, 0.05, 6, [Color("8a2a1a"), Color("a08a4a")][i % 2])
	p.tembok("B", 1.2).galon(false)
	p.tembok("B", 1.6).galon(false)
	p.tembok("B", 5.0).kardus(0.45, "MI GORENG")
	p.di(3.0, 1.2).noda(0, 0, 0.35, Color("1c140a"))
	p.tembok("S", 4.6, 1.3).tulis("CUCI PIRING SENDIRI!!\n(ini serius)", 0, 0, 0.01, 0.1, Color("7a1f1a"))
	p.tembok("S", 4.6).titik(0, 0.03, 0.4)
	_selesai(p)

	# Kamar mandi: dua bilik tanpa pintu, airnya hitam.
	p = _ruang("kos", "t")
	p.tembok("T", 1.0).bak_mandi(1.5, 0.75)
	for z: float in [2.4, 4.05]:
		p.di(2.95, z).b(0, 0, 0, 1.9, 1.95, 0.09, Color("8aa4a8"))
		p.pad(0, 0, 1.9, 0.09, 1.95)
	p.tembok("T", 3.25).wc_jongkok()
	p.di(2.5, 2.75).ember(Color("2f62a8"), Color("120808"))
	p.tembok("T", 5.0).bak_mandi(0.9, 0.6)
	p.tembok("B", 2.0).b(0, 0.8, 0.17, 0.5, 0.14, 0.34, P.PUTIH, "basah")
	p.b(0, 0.935, 0.18, 0.36, 0.012, 0.22, Color("120606"), "basah")
	p.s([Vector3(0, 0.8, 0.15), Vector3(0, 0.4, 0.12), Vector3(0, 0.35, 0.0)], 0.03, P.BAJA, "logam")
	p.pad(0, 0.17, 0.5, 0.34, 0.94)
	p.titik(0.18, 0.95, 0.1)
	p.tembok("B", 2.0, 1.15).cermin(0.45, 0.6, true)
	p.tembok("B", 3.6, 1.6).gantungan([Color("a08a7a"), Color("5a7a8a")])
	p.tembok("B", 4.9).ember(Color("3a7a4a"), Color("5a5a50"))
	p.di(0.5, 5.4).b(0, 0, 0, 0.5, 0.25, 0.4, Color("6a5a7a"), "kering", 0.6)
	p.di(2.3, 5.5, 160).sandal(Color("3a6aa0"))
	p.di(1.0, 3.0).saluran(0.4)
	p.di(2.6, 1.3).noda(0, 0, 0.3, Color("0c0606"))
	p.tembok("B", 1.15, 1.4).tulis("KERAN RUSAK\nJANGAN DIPAKAI", 0, 0, 0.01, 0.08, Color("7a1f1a"))
	p.di(1.2, 5.6).titik(0, 0.03, 0)
	_selesai(p)

	# Gudang dan panel listrik.
	p = _ruang("kos", "g")
	p.tembok("U", 5.0).panel_listrik()
	p.tembok("U", 1.1).rak(1.8, 1.9, 4, P.KAYU, "gudang")
	p.tembok("U", 2.9).rak(1.6, 1.4, 3, P.KAYU, "gudang")
	p.tembok("B", 2.6).b(0, 0, 0.3, 1.9, 0.9, 0.2, Color("8a7a5a"), "kering", 1.0, Vector3(-0.22, 0, 0))
	p.pad(0, 0.25, 1.9, 0.45, 0.9)
	p.tembok("B", 4.4).kardus(0.55, "NATAL")
	p.tembok("B", 5.1).kardus(0.5, "ARSIP\n1987")
	p.tembok("S", 5.0).lemari(10, P.KAYU_TUA)
	p.tembok("S", 6.0).drum(P.KARAT)
	p.tembok("S", 6.7).drum(Color("3a4a5a"))
	p.tembok("S", 4.0).tangga()
	p.tembok("T", 1.0).kardus(0.55, "BARANG KMR 3")
	p.tembok("T", 1.65).kardus(0.5, "BARANG KMR 3")
	p.di(7.9, 1.0, -90, 0.4).kardus(0.45, "KMR 3 LAGI")
	p.di(6.0, 3.9, 40).kursi(Color("7a7a7a"), true)
	for i in 4:
		p.di(1.9, 5.45, 0, i * 0.1).c(0, 0, 0, 0.27, 0.27, 0.095, 10, P.HITAM)
	p.di(1.9, 5.45).pad(0, 0, 0.5, 0.5, 0.42)
	p.tembok("B", 1.0, 1.4).tulis("SEKRING CADANGAN: 3\n(sudah dicabut, W.)", 0, 0, 0.01, 0.08, Color("5a1a14"))
	p.di(7.5, 4.6).titik(0, 0.03, 0)
	_selesai(p)

	# Lobi.
	p = _ruang("kos", "L")
	p.di(1.75, 1.7, 90).meja_resepsionis(1.8)
	p.tembok("B", 1.5, 1.35).rak_kunci()
	p.di(1.55, 1.75, -80).kursi(Color("5a4a3a"))
	p.tembok("B", 4.2).rak(1.2, 1.5, 4)
	p.tembok("T", 2.6).sofa(2.0, Color("5a2f2c"))
	p.tembok("S", 10.4).sofa(1.5, Color("5a2f2c"), false)
	p.di(10.0, 3.75, 4).b(0, 0.3, 0, 0.9, 0.04, 0.5, P.KAYU, "kayu")
	for x: float in [-0.38, 0.38]:
		p.b(x, 0, 0, 0.05, 0.3, 0.4, P.KAYU_TUA, "kayu")
	p.pad(0, 0, 0.9, 0.5, 0.35)
	p.titik(0.2, 0.36, 0)
	p.di(9.75, 3.65, 0, 0.34).buku(4)
	p.di(10.25, 3.65, 0, 0.34).gelas()
	p.tembok("S", 7.0).papan_pengumuman()
	p.tembok("U", 9.6).rak(1.6, 1.1, 3)
	p.tembok("U", 9.6, 1.5).bingkai(1.1, 0.7, Color("4a5a4a"), 0)
	p.tembok("U", 11.3).tanaman()
	p.tembok("U", 1.2, 1.9).jam_dinding()
	p.tembok("U", 2.4, 1.3).kalender("MARET 2019")
	p.tembok("S", 4.0).tanaman()
	p.tembok("S", 5.0, 2.3).tulis("SELAMAT JALAN", 0, 0, 0.012, 0.14, Color("5a3a20"))
	p.di(5.0, 5.5).b(0, 0, 0, 0.95, 0.015, 0.55, Color("4a3a2a"))
	p.di(5.0, 5.5, 180).tulis("SELAMAT DATANG", 0, 0.02, 0, 0.09, Color("a08a6a"), Vector3(-PI / 2, 0, 0))
	p.tembok("T", 4.6).mangkuk_kucing()
	# Tempat payung.
	p.tembok("S", 6.0).b(0, 0, 0.16, 0.26, 0.6, 0.26, Color("2a4a5a"), "kering", 1.05)
	for i in 3:
		p.b(-0.05 + i * 0.05, 0.3, 0.16, 0.05, 0.62, 0.05, [P.HITAM, Color("7a2a2a"), Color("2a3a6a")][i], "kering", 0.5, Vector3(0.05, 0, 0.1 * (i - 1)))
	# Jejak basah dari pintu depan ke tengah lobi. Hanya satu arah.
	for i in 9:
		p.di(5.0 + 0.09 * (1 if i % 2 else -1) + sin(i * 0.6) * 0.15, 5.0 - i * 0.28).b(0, 0.001, 0, 0.09, 0.003, 0.23, Color("14110e"), "basah", 0.8)
	p.tembok("S", 1.6).titik(0, 0.03, 0.4)
	_selesai(p)

	# Pos satpam: Pak Udin duduk di balik meja, menghadap pintu.
	p = _ruang("kos", "s")
	p.tembok("B", 1.2).lemari_senjata()
	p.di(2.65, 1.75).meja(1.6, 0.5)
	p.di(2.1, 1.8, 0, 0.74).monitor(0.4, Color(0.3, 0.42, 0.4))
	p.di(3.2, 1.8, 0, 0.74).monitor(0.4, Color(0, 0, 0), false)
	p.di(2.8, 2.1, 0, 0.74).gelas(Color("1c0f08"))
	p.di(2.6, 3.45, 180).kursi(P.HITAM)
	p.tembok("T", 3.0, 1.75).gantungan([Color("4a5a6a"), Color("2a2a2c")])
	p.tembok("S", 3.5).b(0, 0, 0.14, 0.12, 0.4, 0.12, P.HITAM, "kering", 0.5)
	p.tembok("S", 2.6, 1.7).tulis("BUKU TAMU: KOSONG SEJAK 2019\nTAPI PINTU TERUS DIKETUK", 0, 0, 0.01, 0.08, Color("3a2a1a"))
	p.tembok("U", 1.1, 1.3).kalender("MARET 2019")
	p.tembok("S", 0.8).rak(1.1, 1.2, 3)
	p.tembok("S", 0.8, 1.22).radio()
	p.di(1.5, 3.4).titik(0, 0.03, 0)
	_selesai(p)


func _isi_koridor() -> void:
	var p := _ruang("kos", "c")
	# Origin lokal koridor ada di baris 2: z=1 lorong utara, z=9 lorong selatan.
	# Sandal di depan pintu yang berpenghuni; kamar 3 punya tujuh pasang yang sama persis.
	for e: Array in [[1.75, 0.25, 1], [5.8, 0.2, 1], [13.8, 0.25, 2], [17.75, 0.25, 1], [15.7, 9.7, 1], [19.8, 9.7, 2], [23.8, 9.7, 1]]:
		for i: int in e[2]:
			p.di(e[0] + i * 0.36, e[1], 0 if e[1] < 5.0 else 180).sandal(Color.from_hsv(p.r.randf(), 0.5, 0.45))
	for i in 7:
		p.di(9.8 + (i % 4) * 0.28, 0.12 + floorf(i / 4.0) * 0.3).sandal(Color("b8962a"))
	# Jendela kamar menghadap koridor, gordennya selalu tertutup.
	for e: Array in [[2.9, 0.08, Color("5a6a8a")], [6.9, 0.08, Color("a06a7a")], [10.9, 0.08, Color("b09a3a")], [14.9, 0.08, Color("5a8a6a")], [18.9, 0.08, Color("6a6a6a")], [22.9, 0.08, Color("6a5a4a")], [29.0, 0.08, Color("2a2a30")],
			[13.1, 9.92, Color("7a5a3a")], [17.1, 9.92, Color("3a3a4a")], [21.1, 9.92, Color("a07a5a")], [25.1, 9.92, Color("5a2a26")]]:
		p.di(e[0], e[1], 0 if e[1] < 5.0 else 180).jendela_palsu(e[2])
	p.di(25.1, 9.92, 180, 0.6).akar(6, 0.9, 1.0)
	p.di(11.95, 0.08, 0, 1.3).kalender("MARET 2019")
	p.di(20.0, 0.08).rak(0.8, 0.9, 3, P.KAYU, "gudang")
	for i in 3:
		p.di(24.6 + i * 0.35, 0.08).galon(false)
	p.di(4.3, 1.92, 180).rak(1.3, 0.8, 2)
	p.di(4.0, 1.92, 180, 1.2).bingkai(0.6, 0.45, Color("6a7a8a"), 4)
	p.di(9.8, 1.92, 180).tanaman()
	p.di(11.0, 1.92, 180, 1.25).poster("AWAS\nDEMAM\nBERDARAH", P.PUTIH, Color("a02a2a"), 0.5, 0.7)
	p.di(15.6, 1.92, 180, 1.5).tulis("BUANG SAMPAH PADA TEMPATNYA", 0, 0, 0.01, 0.1, Color("3a4a2a"))
	p.di(16.4, 1.92, 180).ember(Color("4a6a3a"), Color("2a2418"))
	# Tabung pemadam.
	p.di(22.2, 1.92, 180).c(0, 0.9, 0.12, 0.07, 0.07, 0.42, 8, Color("9a1a14"), "logam")
	p.c(0, 1.32, 0.12, 0.03, 0.03, 0.08, 6, P.HITAM)
	p.di(27.0, 1.92, 180).bangku(1.3)
	p.di(0.08, 4.0, 90).rak(1.2, 1.6, 4, P.KAYU_TUA, "gudang")
	p.di(0.08, 6.4, 90).kardus(0.5, "KORAN")
	p.di(0.08, 7.0, 90).kardus(0.44)
	p.di(0.08, 1.0, 90, 1.1).cermin(0.6, 1.0, true)
	p.di(31.92, 7.0, -90).tanaman()
	p.di(31.92, 3.4, -90).bangku(1.3)
	p.di(31.92, 1.0, -90, 1.25).poster("RONDA\nMALAM\nDITIADAKAN", P.KERTAS, P.HITAM, 0.55, 0.7)
	p.di(9.9, 8.08).rak(1.4, 1.0, 3, P.KAYU, "gudang")
	p.di(12.5, 8.08, 0, 1.3).bingkai(0.5, 0.4, Color("5a5a4a"), 2)
	p.di(18.0, 8.08).lemari_plastik(Color("6a7a5a"))
	p.di(20.6, 8.08).bangku(1.4)
	p.di(22.6, 8.08, 0, 1.5).tulis("LISTRIK PADAM 22.00\nTETAP DI KAMAR", 0, 0, 0.01, 0.12, Color("7a1a14"))
	p.di(29.0, 9.92, 180).kardus(0.5)
	# Bekas seret dari kamar 11 ke gudang.
	for i in 6:
		p.di(26.6 - i * 0.28, 9.4 - i * 0.22, 40).b(0, 0.001, 0, 0.42, 0.003, 0.34, P.DARAH * (0.6 + 0.06 * i), "basah", 0.8)
	p.di(0, 0)
	for e: Array in [[Vector3(0.2, 2.7, 0.12), Vector3(31.8, 2.7, 0.12)], [Vector3(12.2, 2.7, 9.88), Vector3(31.8, 2.7, 9.88)]]:
		for i in 6:
			p.juntai((e[0] as Vector3).lerp(e[1], i / 6.0), (e[0] as Vector3).lerp(e[1], (i + 1) / 6.0), 0.06, 0.014, P.HITAM)
	for e: Vector2 in [Vector2(7.8, 1.6), Vector2(21.2, 0.4), Vector2(31.5, 5.8), Vector2(0.45, 5.4), Vector2(16.6, 8.4), Vector2(28.4, 8.4)]:
		p.titik(e.x, 0.03, e.y)
	_selesai(p)


## Layar TV kotak: semut statis yang memancar redup, ikut mati kalau listrik padam.
func _layar(induk: Node3D, pos: Vector3, ukuran: Vector2, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = ukuran
	mi.mesh = q
	mi.position = pos
	var mat: StandardMaterial3D = MB.mat("nyala").duplicate()
	mat.vertex_color_use_as_albedo = false
	var bintik := Image.create_empty(48, 40, false, Image.FORMAT_L8)
	for y in 40:
		for x in 48:
			bintik.set_pixel(x, y, Color.WHITE * (_r.randf() * (0.45 if y % 13 else 1.0)))
	mat.albedo_texture = ImageTexture.create_from_image(bintik)
	_semut = mat
	mi.material_override = mat
	induk.add_child(mi)
	var l := SpotLight3D.new()
	l.position = pos + Vector3(0, 0, 0.06)
	l.rotation.y = PI
	l.light_color = col
	l.spot_range = 5.0
	l.spot_angle = 60.0
	l.distance_fade_enabled = true
	l.distance_fade_begin = 14.0
	induk.add_child(l)
	_daftar_lampu("kos", l, mat, col, 1.2, 1)


# ------------------------------------------------------------------ halaman

func _isi_halaman() -> void:
	var p := _ruang("kos", "h")
	# Pagar: bata setengah badan, jeruji, kawat.
	for e: Array in [["B", 6.0, 3.0], ["T", 6.0, 3.0], ["S", 4.0, 2.0], ["S", 6.0, 9.0]]:
		p.tembok(e[0], e[2])
		var pj: float = e[1]
		p.b(0, 0, -0.02, pj, 0.95, 0.2, Color("7a6a5c"), "bata")
		p.b(0, 0.95, -0.02, pj, 0.06, 0.26, P.SEMEN)
		for i in floori(pj / 0.16):
			p.b(-pj * 0.5 + (i + 0.5) * 0.16, 1.0, -0.02, 0.025, 1.25, 0.025, Color("26302c"), "logam")
		for y: float in [1.1, 2.0]:
			p.b(0, y, -0.02, pj, 0.04, 0.04, Color("26302c"), "logam")
		p.juntai(Vector3(-pj * 0.5, 2.35, -0.02), Vector3(pj * 0.5, 2.35, -0.02), 0.05, 0.012, P.KARAT, "logam", 8, 3)
	for x: float in [3.92, 6.08]:
		p.di(x, 5.95).b(0, 0, 0, 0.3, 2.4, 0.3, Color("7a6a5c"), "bata")
		p.b(0, 2.4, 0, 0.4, 0.1, 0.4, P.SEMEN)
	p.di(11.0, 1.2, 100).motor(Color("7a1a1a"))
	p.di(11.0, 2.2, 85).motor(Color("1a2a4a"))
	p.di(2.0, 3.0).jemuran(3.6)
	p.tembok("U", 3.4).tanaman(false)
	p.tembok("U", 6.6).tanaman(false)
	p.tembok("U", 8.4).bangku(1.4)
	p.tembok("T", 4.4).tanaman()
	p.tembok("T", 5.1).drum(Color("3a5a4a"))
	p.tembok("B", 5.3).kardus(0.5)
	p.tembok("S", 7.6).ember(Color("3a4a7a"), Color("0c1014"))
	p.di(8.0, 4.0).noda(0, 0, 0.9, Color("0c1014"))
	p.di(3.4, 4.6).noda(0, 0, 0.7, Color("0c1014"))
	p.di(5.0, 2.2).noda(0, 0, 0.8, Color("0a0d12"))
	# Muka bangunan lantai dua, papan nama, dan atap teras.
	p.di(6.0, 0.0, 0, 2.8).b(0, 0, -0.02, 13.0, 3.2, 0.2, Color("8a8670"))
	p.di(6.0, 0.0, 0, 6.0).b(0, 0, 0.3, 13.6, 0.18, 1.6, Color("5a2f22"), "bata")
	for i in 5:
		p.di(1.4 + i * 2.3, 0.08, 0, 3.75)
		p.b(0, 0, 0.0, 1.2, 1.5, 0.06, P.KAYU_TUA, "kayu")
		p.b(0, 0.06, 0.03, 1.08, 1.38, 0.02, Color("0a0e12"), "basah")
		for j in 6:
			p.b(-0.45 + j * 0.18, 0.06, 0.06, 0.016, 1.38, 0.016, P.HITAM, "logam")
	p.di(6.0, 0.08, 0, 2.55).b(0, 0, 0.7, 5.0, 0.07, 1.4, Color("6a3a2a"), "bata", 1.0, Vector3(0.12, 0, 0))
	for x: float in [4.0, 8.0]:
		p.di(x, 1.35).c(0, 0, 0, 0.05, 0.05, 2.5, 7, P.BAJA, "logam")
		p.pad(0, 0, 0.12, 0.12, 2.5)
	p.di(5.0, 0.14, 0, 2.95).b(0, 0, 0, 3.4, 0.62, 0.06, Color("c9b27a"))
	p.tulis("KOS NOMOR 7", 0, 0.38, 0.04, 0.34, Color("6a1a14"))
	p.tulis("terima putra/putri   MASIH ADA KAMAR", 0, 0.11, 0.04, 0.13, Color("2a2018"))
	# Dunia di luar pagar: jalan, tembok tetangga, tiang listrik. Hanya siluet.
	p.di(6.0, 11.0).b(0, -0.06, 0, 60.0, 0.05, 9.5, Color("20201f"), "basah")
	p.di(6.0, 16.0).b(0, 0, 0, 60.0, 4.2, 1.0, Color("2c2a28"), "bata")
	p.di(-0.9, 3.0).b(0, 0, 0, 1.4, 4.6, 7.0, Color("34302c"), "bata")
	p.di(12.95, 3.0).b(0, 0, 0, 1.4, 5.4, 7.0, Color("2f2c2c"), "bata")
	for e: Array in [[-5.0, 15.0, 5.5], [2.0, 15.4, 6.8], [10.0, 15.2, 5.0], [18.0, 15.0, 7.5]]:
		p.di(e[0], e[1] + 3.0).b(0, 0, 0, 6.5, e[2], 4.0, Color("17171a"))
		p.b(0, e[2], 0, 7.4, 1.6, 4.8, Color("1c1413"), "kering", 0.35)
	p.di(8.6, 7.4).c(0, 0, 0, 0.11, 0.08, 6.2, 7, P.SEMEN)
	p.b(0, 5.7, 0, 1.4, 0.08, 0.08, P.KAYU_TUA)
	p.s([Vector3(0, 5.2, 0), Vector3(-0.6, 5.5, -0.5), Vector3(-1.1, 5.45, -0.9)], 0.035, P.BESI, "logam")
	p.b(-1.2, 5.38, -0.98, 0.34, 0.07, 0.2, P.BESI, "logam")
	p.b(-1.2, 5.36, -0.98, 0.26, 0.03, 0.14, Color(1.0, 0.66, 0.3), "nyala")
	for i in 4:
		p.juntai(Vector3(-0.6 + i * 0.4, 5.8, 0), Vector3(-26, 6.4, 1.0), 0.7, 0.012, P.HITAM)
		p.juntai(Vector3(-0.6 + i * 0.4, 5.8, 0), Vector3(24, 6.4, 1.0), 0.7, 0.012, P.HITAM)
	p.di(7.2, 5.4).titik(0, 0.03, 0)
	var n := _selesai(p)

	var jalan := SpotLight3D.new()
	jalan.position = Vector3(7.4, 5.3, 6.4)
	jalan.rotation.x = deg_to_rad(-72)
	jalan.light_color = Color(1.0, 0.62, 0.28)
	jalan.light_energy = 5.0
	jalan.spot_range = 11.0
	jalan.spot_angle = 52.0
	n.add_child(jalan)

	_bulan = SpotLight3D.new()
	_bulan.position = Vector3(9.0, 15.0, 9.0)
	n.add_child(_bulan)
	_bulan.look_at(n.global_transform * Vector3(5.5, 0, 2.0))
	_bulan.spot_range = 26.0
	_bulan.spot_angle = 32.0
	_bulan.spot_attenuation = 0.4

	_kilat = SpotLight3D.new()
	_kilat.position = Vector3(8.0, 4.6, 9.0)
	n.add_child(_kilat)
	_kilat.look_at(n.global_transform * Vector3(6.0, 0.8, -2.0))
	_kilat.light_color = Color(0.72, 0.82, 1.0)
	_kilat.spot_range = 30.0
	_kilat.spot_angle = 48.0
	_kilat.spot_attenuation = 0.3
	_kilat.visible = false
	# Dua cahaya ini berbayang di kualitas apa pun: tanpa itu sinarnya menembus tembok ke lobi.
	_bulan.shadow_enabled = true
	_kilat.shadow_enabled = true
	_atur_fajar(0.0)

	_hujan = GPUParticles3D.new()
	_hujan.position = Vector3(6.0, 7.5, 4.8)
	_hujan.amount = 900
	_hujan.lifetime = 0.75
	_hujan.preprocess = 0.8
	_hujan.visibility_aabb = AABB(Vector3(-9, -8, -6), Vector3(18, 9, 12))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(8.0, 0.6, 4.6)
	pm.direction = Vector3(0.06, -1, 0)
	pm.spread = 1.5
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = 9.5
	pm.initial_velocity_max = 11.0
	_hujan.process_material = pm
	var garis := QuadMesh.new()
	garis.size = Vector2(0.012, 0.42)
	var gm := StandardMaterial3D.new()
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(0.62, 0.70, 0.82, 0.22)
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	gm.roughness = 0.2
	garis.material = gm
	_hujan.draw_pass_1 = garis
	_hujan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(_hujan)


# ------------------------------------------------------------------ isi JAGAL

func _isi_jagal() -> void:
	_buat_pintu("jagal")
	_kusen("jagal")
	var h: float = AREA.jagal.h

	# Ruang lift.
	var p := _ruang("jagal", "e")
	p.di(0.08, 3.0, 90).lift(1.9, 1.7, "lift_jagal")
	p.tembok("U", 1.3).kardus(0.55)
	p.tembok("U", 2.0).drum(P.KARAT)
	p.tembok("T", 1.0).lemari(11, Color("4f6266"), true)
	p.tembok("T", 3.0).bangku(1.6)
	p.tembok("T", 4.6).drum(Color("4a5a4a"), "jeroan")
	p.di(6.6, 5.45, 90).troli()
	p.tembok("S", 4.0, 1.7).tulis("RUMAH JAGAL MELATI\nberdiri 1961", 0, 0, 0.012, 0.2, Color("3a2a20"))
	p.tembok("S", 6.4, 1.5).tulis("YANG TURUN HARAP DIHITUNG", 0, 0, 0.012, 0.13, Color("6a1410"))
	p.tembok("S", 1.0).tangga(2.6)
	p.di(4.0, 3.0).saluran(3.6)
	p.di(3.2, 4.0).noda(0, 0, 0.5)
	p.tembok("S", 4.0).titik(0, 0.03, 0.4)
	_gerbang(_selesai(p), Transform3D(Basis(Vector3.UP, PI / 2), Vector3(1.74, 0, 3.0)), 1.78)

	# Ruang gantung: karkas dan dua meja panjang sebagai pilar yang bisa diputari dari semua sisi.
	p = _ruang("jagal", "j")
	for z: float in [2.0, 4.0, 6.0]:
		p.di(8.0, z).rel_kait(15.4, 9)
	p.di(8.0, 4.0).saluran(14.0)
	p.di(5.0, 6.0).meja_potong(3.2, 0.7)
	p.di(13.0, 2.0, 180).meja_potong(3.2, 0.7)
	p.tembok("B", 1.2).drum(Color("5a3a34"), "jeroan")
	p.tembok("B", 7.0).drum(P.KARAT, "jeroan")
	p.tembok("U", 7.0).lemari(12, Color("5a6a62"), true)
	p.tembok("U", 4.0, 1.9).celemek_gantung(4)
	p.tembok("U", 11.0, 2.2).tulis("CUCI TANGAN SEBELUM DAN SESUDAH", 0, 0, 0.012, 0.16, Color("3a3a34"))
	p.tembok("S", 11.0).drum(BESI_BIRU)
	p.tembok("S", 13.0).kardus(0.6, "GARAM")
	p.tembok("S", 13.8).kardus(0.6, "GARAM")
	for i in 9:
		p.di(1.8 + i * 1.6, [2.0, 4.0, 6.0][i % 3] + p.r.randf_range(-0.3, 0.3)).noda(0, 0, p.r.randf_range(0.35, 0.7))
	p.di(10.2, 5.4).usus(0, 0)
	p.di(5.7, 2.6).titik(0, 0.03, 0)
	p.di(15.4, 6.6).titik(0, 0.03, 0)
	var kait: Array[Vector2] = [Vector2(2, 2), Vector2(6, 2), Vector2(10, 2), Vector2(4, 4), Vector2(8, 4), Vector2(12, 4), Vector2(2, 6), Vector2(8, 6), Vector2(10, 6), Vector2(14, 6)]
	for e in kait:
		p.di(e.x, e.y).pad(0, 0, 0.5, 0.42, 1.7, 0.55)
	var n := _selesai(p)
	for i in kait.size():
		var kk := Perabot.new(0, 0, 0, 40 + i)
		# Makin dalam ruangan, makin tidak mirip sapi.
		kk.karkas(i in [5, 9])
		_gantung(n, kk, Vector3(kait[i].x, h - 0.2, kait[i].y), 0.025)

	# Ruang potong: ban berjalan di utara, tiga meja di selatan, semuanya pulau yang bisa diputari.
	p = _ruang("jagal", "h")
	p.di(8.0, 2.0).ban_berjalan(9.4)
	for i in 6:
		p.di(4.2 + i * 1.5, 2.0, p.r.randf_range(-40, 40), 0.62).potongan([2, 0, 3, 1, 2, 0][i])
	p.di(4.0, 6.0).meja_potong(1.4)
	p.di(8.0, 6.0, 180).meja_potong(1.4)
	p.di(12.0, 6.0).meja_potong(1.4)
	p.tembok("U", 1.0).lemari(13, Color("5a5f52"), true)
	p.tembok("U", 6.5).gergaji()
	p.tembok("U", 13.0).gergaji()
	# Meja kecil di pojok terjauh: kunci kantor tergeletak di sini.
	p.tembok("T", 1.0).meja(0.9, 0.45, 0.74, P.KAYU_TUA)
	p.spots.clear()
	p.tembok("T", 3.0).lemari_arsip()
	p.tembok("T", 5.0).lemari(14, Color("4f6266"), true)
	p.tembok("T", 6.6).drum(P.KARAT, "jeroan")
	p.tembok("T", 7.3).drum(BESI_BIRU, "jeroan")
	for x: float in [3.5, 4.5, 8.2, 12.3]:
		p.di(x, 6.0).rantai(0, 0, 1.75)
	p.di(8.0, 4.0).saluran(9.0)
	p.tembok("U", 9.6, 2.2).tulis("BERSIH ITU IBADAH", 0, 0, 0.012, 0.24, Color("4a1a14"))
	p.tembok("S", 3.0, 1.2)
	for i in 5:
		p.b(-0.6 + i * 0.3, 0.3, 0.03, 0.05, 0.02, 0.05, P.BESI, "logam")
		p.b(-0.6 + i * 0.3, -0.12, 0.04, [0.05, 0.12, 0.06, 0.15, 0.04][i], 0.42, 0.012, P.BAJA, "logam", 0.7)
	for e: Vector2 in [Vector2(4.6, 5.0), Vector2(8.0, 6.9), Vector2(12.4, 4.9), Vector2(6.4, 3.2)]:
		p.di(e.x, e.y).noda(0, 0, p.r.randf_range(0.5, 0.9))
	p.di(9.6, 6.8).usus(0, 0)
	p.di(10.0, 5.2).titik(0, 0.03, 0)
	for x: float in [4.4, 8.4]:
		p.di(x, 6.0).titik(0, 0.88, -0.15)
	_selesai(p)

	# Ruang kontrol: Wiryo tinggal di sini puluhan tahun.
	p = _ruang("jagal", "w")
	p.tembok("U", 3.2).konsol(3.4)
	for i in 5:
		p.tembok("U", 1.8 + i * 0.66, 1.3).monitor(0.5, [Color(0.28, 0.46, 0.42), Color(0.32, 0.42, 0.44), Color(0, 0, 0)][i % 3], i % 3 != 2)
	p.tembok("U", 3.2, 1.25).b(0, 0, 0.2, 3.6, 0.05, 0.4, P.BESI, "logam")
	p.tembok("U", 6.0).lemari_arsip(true)
	p.tembok("U", 6.5).lemari_arsip()
	p.tembok("T", 2.6).kasur(Color("6a6a58"), Color("4a4438"), true)
	p.tembok("T", 4.6).meja(0.8, 0.45)
	p.di(7.6, 4.45, -90, 0.74).rice_cooker()
	p.di(7.6, 4.8, 0, 0.74).gelas()
	p.tembok("T", 4.6, 1.4).bingkai(0.36, 0.3, Color("9a8a5a"), 3)
	p.di(4.4, 1.5, 170).kursi(Color("3a2f28"), true)
	p.tembok("B", 1.2).galon()
	# Hitungan malam: enam puluh dua garis.
	p.tembok("B", 3.0, 1.0)
	for i in 62:
		p.b(-1.1 + (i % 21) * 0.11, 0.7 - floorf(i / 21.0) * 0.3, 0.004, 0.012, 0.22, 0.003, Color("3a0c0a"), "kering", 1.0, Vector3(0, 0, p.r.randf_range(-0.1, 0.1)))
	p.tulis("MALAM KE-62", 0, 1.1, 0.012, 0.18, Color("3a0c0a"))
	p.tembok("B", 5.0, 1.3).kalender("NOV 1987")
	p.tembok("S", 0.6).kardus(0.5, "KASET")
	p.di(5.4, 5.6).titik(0, 0.03, 0)
	_selesai(p)

	# Ruang karyawan.
	p = _ruang("jagal", "p")
	p.tembok("U", 1.9).loker(8, 5)
	p.tembok("U", 5.6).rak_senapan()
	p.tembok("B", 3.0).loker(4, 2)
	p.di(2.0, 1.83).bangku(1.4)
	p.tembok("S", 1.6).meja(1.4, 0.55)
	p.di(1.3, 5.6, 0, 0.74).mangkuk()
	p.di(1.7, 5.7, 0, 0.74).gelas()
	p.di(2.0, 5.55, 0, 0.74).buku(3)
	p.di(1.6, 4.95, 5).kursi(Color("5a4a3a"))
	p.tembok("S", 3.0, 1.25).kertas("jadwal", true, 0.42, 0.55)
	p.tembok("S", 3.0, 1.9).tulis("JADWAL JAGA", 0, 0, 0.012, 0.1, P.HITAM)
	p.tembok("S", 6.8, 1.9).celemek_gantung(3)
	for i in 3:
		p.tembok("S", 6.4 + i * 0.36)
		for x: float in [-0.07, 0.07]:
			p.b(x, 0, 0.2, 0.1, 0.07, 0.27, Color("2a3a2a"), "basah")
			p.b(x, 0.05, 0.12, 0.1, 0.3, 0.11, Color("2a3a2a"), "basah")
	p.tembok("T", 0.9, 1.3).poster("HATI-HATI\nLANTAI LICIN", Color("c9a227"), P.HITAM, 0.5, 0.6)
	p.tembok("T", 5.0).kardus(0.5, "SARUNG TANGAN")
	p.di(4.2, 3.6).noda(0, 0, 0.35)
	p.di(6.9, 0.9).titik(0, 0.03, 0)
	p.di(3.6, 5.6).titik(0, 0.03, 0)
	_selesai(p)

	# Ruang mesin, katup 1.
	p = _ruang("jagal", "r")
	p.tembok("T", 3.2).generator()
	p.tembok("S", 2.0).katup("katup1", "1")
	p.tembok("S", 4.2).drum(P.KARAT)
	p.tembok("S", 4.9).drum(Color("7a6a2a"))
	p.tembok("U", 6.4).rak(1.8, 1.7, 4, P.BESI, "gudang")
	p.tembok("U", 0.8).lemari_arsip()
	p.di(0, 0).pipa(Vector3(0.1, 2.9, 0.3), Vector3(7.9, 2.9, 0.3), 0.07)
	p.pipa(Vector3(0.1, 2.7, 0.55), Vector3(7.9, 2.7, 0.55), 0.05, Color("4a5a5a"))
	p.pipa(Vector3(0.1, 3.05, 5.7), Vector3(7.9, 3.05, 5.7), 0.1, Color("7a2a20"))
	p.pipa(Vector3(0.25, 0.0, 4.6), Vector3(0.25, 3.3, 4.6), 0.08)
	p.di(3.8, 2.4).noda(0, 0, 0.6, Color("0c0a08"))
	p.tembok("U", 4.6, 1.9).tulis("KATUP 1 > CUCI > KANDANG > PENDINGIN", 0, 0, 0.012, 0.12, Color("5a4a1a"), Vector3.ZERO, 1.8)
	p.di(5.4, 4.6).titik(0, 0.03, 0)
	_selesai(p)

	_isi_pendingin()

	# Kantor Wiryo.
	p = _ruang("jagal", "x")
	p.di(5.2, 2.7, 180).meja(1.7, 0.75)
	p.di(5.0, 2.45, 180, 0.74).mesin_tik()
	p.di(5.75, 2.3, 0, 0.745).kertas("catatan", false)
	p.di(4.55, 2.2, 0, 0.74).buku(4)
	p.di(4.45, 2.6, 0, 0.74).gelas()
	p.di(5.3, 3.35, 170).kursi(Color("4a3224"))
	p.tembok("S", 3.6).lemari_arsip(true)
	p.tembok("S", 3.1).lemari_arsip()
	p.tembok("S", 6.9).rak(1.6, 1.9, 5)
	p.tembok("T", 1.0).lemari(15, P.KAYU_TUA)
	p.tembok("B", 2.6).sofa(1.3, Color("3a4434"))
	p.tembok("U", 1.0).tanaman()
	p.tembok("B", 2.6, 1.4).bingkai(0.8, 0.55, Color("8a7a5a"), 6)
	p.tembok("B", 2.6, 1.3).tulis("KARYAWAN MELATI, 1986", 0, 0, 0.012, 0.06, P.HITAM)
	p.tembok("S", 5.0, 2.2).jam_dinding()
	p.tembok("U", 5.0, 1.4).kalender("NOV 1987")
	for i in 11:
		p.di(p.r.randf_range(1.6, 7.0), p.r.randf_range(0.5, 3.4), p.r.randf() * 360).b(0, 0.001, 0, 0.2, 0.004, 0.28, P.KERTAS * p.r.randf_range(0.6, 0.95))
	p.di(4.4, 0.6).titik(0, 0.03, 0)
	_cahaya(_selesai(p), Vector3(4.6, 1.15, 2.3), Color(1.0, 0.7, 0.36), 0.6, 3.0)

	# Ruang cuci, katup 2.
	p = _ruang("jagal", "y")
	p.tembok("U", 1.4).bak_cuci()
	p.tembok("U", 9.0).bak_cuci()
	p.tembok("U", 11.0).bak_cuci()
	p.tembok("S", 10.0).katup("katup2", "2")
	p.tembok("T", 3.0).lemari(16, Color("5a6a6a"), true)
	p.di(6.0, 4.0).meja_potong(1.4, 0.6)
	p.tembok("S", 3.0).drum(BESI_BIRU)
	p.tembok("S", 3.7).drum(BESI_BIRU, "jeroan")
	p.tembok("B", 4.0).rak(1.6, 1.6, 4, P.BESI, "gudang")
	p.di(12.0, 4.0, 90).troli(false)
	p.di(0, 0).juntai(Vector3(0.1, 2.5, 2.0), Vector3(13.9, 2.5, 2.0), 0.08, 0.012, P.BAJA, "logam", 10)
	p.juntai(Vector3(0.1, 2.5, 4.0), Vector3(13.9, 2.5, 4.0), 0.08, 0.012, P.BAJA, "logam", 10)
	for i in 9:
		# Cucian yang dijemur. Sebagian kain, sebagian kulit.
		var kulit := i % 3 == 1
		p.di(0.9 + i * 1.5, 2.0 if i % 2 else 4.0).b(0, 1.15, 0, 0.8, 1.28, 0.03, Color("a88468") if kulit else P.PUTIH * 0.75, "basah" if kulit else "kering", 0.85, Vector3(0.03, 0, 0))
		p.b(0.05, 1.2, 0.02, 0.45, 0.6, 0.006, P.DARAH, "basah", 0.5)
		if kulit:
			for x: float in [-1.0, 1.0]:
				p.b(x * 0.3, 0.85, 0, 0.16, 0.4, 0.025, Color("a88468"), "basah", 1.2)
	p.di(7.0, 3.0).saluran(11.0)
	p.di(4.0, 5.0).noda(0, 0, 0.6)
	p.di(9.3, 2.6).noda(0, 0, 0.8)
	p.tembok("S", 7.0, 1.9).tulis("AIR PANAS. AIR DINGIN. AIR.", 0, 0, 0.012, 0.16, Color("3a4a4a"))
	p.di(0, 0).pipa(Vector3(0.1, 3.1, 5.7), Vector3(13.9, 3.1, 5.7), 0.1, Color("7a2a20"))
	p.di(13.4, 5.3).titik(0, 0.03, 0)
	p.di(1.0, 5.4).titik(0, 0.03, 0)
	_selesai(p)

	# Kandang, katup 3. Terlalu kecil untuk sapi.
	p = _ruang("jagal", "v")
	p.tembok("U", 1.6).kandang(1.3, 1.1)
	p.tembok("U", 4.6).kandang(1.3, 1.1)
	p.tembok("T", 2.6).kandang(1.2, 1.1)
	p.tembok("S", 1.2).kandang(1.3, 1.0)
	p.tembok("S", 3.4).katup("katup3", "3")
	p.tembok("T", 5.2).drum(P.KARAT, "jeroan")
	p.di(3.0, 3.2).jerami(0, 0, 1.6)
	p.di(4.4, 4.2).jerami(0, 0, 0.8)
	# Isi kandang: piring, boneka, kaus kuning.
	p.tembok("U", 1.6).c(0.3, 0.05, 0.6, 0.09, 0.11, 0.04, 8, P.BAJA, "logam")
	p.b(-0.25, 0.05, 0.5, 0.4, 0.06, 0.3, Color("c9a227"), "kering", 0.7, Vector3(0, 0.5, 0))
	p.di(4.75, 0.55, 20, 0.05).boneka(Color("7a5a4a"))
	p.di(5.4, 2.6).usus(0, 0, 0.08)
	p.tembok("U", 3.1, 1.7).tulis("ISI: 0\nISI: 0\nISI: 14", 0, 0, 0.012, 0.13, Color("3a2a1c"))
	p.di(2.0, 4.0).rantai(0, 0, 1.9)
	p.di(2.2, 4.4).noda(0, 0, 0.5)
	p.di(4.3, 4.6).titik(0, 0.03, 0)
	_selesai(p)

	# Tungku.
	p = _ruang("jagal", "t")
	p.di(5.92, 3.0, -90).tungku()
	p.tembok("U", 3.6).tuas()
	p.tembok("U", 1.4).drum(Color("4a3a2a"))
	p.tembok("U", 2.1).drum(P.KARAT)
	p.tembok("S", 1.0).kardus(0.6, "ABU 1988-2018")
	p.tembok("S", 1.75).kardus(0.55, "ABU 2019")
	p.tembok("S", 3.0).b(-0.2, 0, 0.12, 0.05, 1.5, 0.05, P.KAYU, "kayu", 1.0, Vector3(-0.1, 0, 0.05))
	p.b(-0.23, 0, 0.2, 0.26, 0.34, 0.03, P.BESI, "logam", 0.8, Vector3(-0.1, 0, 0.05))
	for i in 9:
		p.di(p.r.randf_range(2.6, 4.0), p.r.randf_range(1.6, 4.6)).noda(0, 0, p.r.randf_range(0.1, 0.35), Color("1a1512"))
	p.tembok("B", 1.2, 1.6).tulis("JANGAN DIBUKA\nSELAMA MASIH ADA SUARA", 0, 0, 0.012, 0.11, Color("6a1410"), Vector3.ZERO, 1.7)
	p.di(1.0, 4.4).titik(0, 0.03, 0)
	n = _selesai(p)
	_api_cahaya = _cahaya(n, Vector3(3.9, 1.0, 3.0), Color(1.0, 0.42, 0.12), 1.3, 7.5)
	_api_lidah = _buat_api()
	_api_lidah.position = Vector3(4.38, 0.62, 3.0)
	n.add_child(_api_lidah)

	# Koridor. Origin lokal ada di baris 3: z=3 lorong utara, z=11 lorong selatan.
	p = _ruang("jagal", "n")
	p.di(0, 0)
	for e: Array in [[Vector3(0.1, 3.15, 2.3), Vector3(39.9, 3.15, 2.3), 0.1], [Vector3(0.1, 3.0, 2.55), Vector3(39.9, 3.0, 2.55), 0.05], [Vector3(0.1, 3.15, 11.7), Vector3(39.9, 3.15, 11.7), 0.09], [Vector3(17.7, 3.05, 4.2), Vector3(17.7, 3.05, 11.7), 0.07], [Vector3(33.7, 3.05, 4.2), Vector3(33.7, 3.05, 11.7), 0.07]]:
		p.pipa(e[0], e[1], e[2])
	p.di(20.0, 3.0).saluran(38.0)
	p.di(20.0, 11.0).saluran(38.0)
	p.di(11.0, 2.08).lemari(17, Color("5a6a5a"), true)
	p.di(27.0, 11.92, 180).lemari(18, Color("4f5a66"), true)
	p.di(17.92, 6.0, -90).lemari(19, Color("66604f"), true)
	p.di(0.42, 2.66).troli()
	p.di(12.5, 2.08).drum(P.KARAT, "jeroan")
	p.di(29.5, 3.92, 180).drum(BESI_BIRU)
	p.di(30.2, 3.92, 180).drum(P.KARAT)
	p.di(14.4, 3.92, 180, 1.9).celemek_gantung(3)
	p.di(8.6, 3.92, 180).bangku(1.5)
	p.di(0.08, 11.0, 90).kardus(0.5, "ES")
	p.di(20.0, 11.92, 180).bangku(1.6)
	p.di(29.2, 10.08).drum(P.KARAT)
	p.di(16.08, 8.0, 90, 1.4).poster("SUDAH\nCUCI\nPISAU?", P.PUTIH, Color("7a1a1a"), 0.55, 0.75)
	p.di(32.08, 6.0, 90).drum(P.KARAT, "jeroan")
	p.di(33.92, 9.0, -90).bangku(1.4)
	for e: Array in [[20.0, 3.92, 180, "< GANTUNG      POTONG >"], [26.0, 10.08, 0, "< PENDINGIN    CUCI"], [2.5, 3.92, 180, "KARYAWAN / MESIN"], [36.0, 3.92, 180, "KONTROL"], [12.5, 10.08, 0, "< LIFT      TUNGKU >"]]:
		p.di(e[0], e[1], e[2], 2.3).b(0, -0.09, 0.012, 2.1, 0.26, 0.02, Color("2f4a3c"))
		p.tulis(e[3], 0, 0.04, 0.026, 0.15, P.PUTIH)
	for i in 12:
		p.di(p.r.randf_range(1.0, 39.0), [3.0, 11.0][i % 2] + p.r.randf_range(-0.5, 0.5)).noda(0, 0, p.r.randf_range(0.2, 0.6))
	# Jejak seret panjang menuju pendingin.
	for i in 12:
		p.di(12.0 + i * 0.95, 10.75 + sin(i * 0.7) * 0.12, 90).b(0, 0.012, 0, 0.35, 0.003, 1.1, P.DARAH, "basah", 0.95)
	for e: Vector2 in [Vector2(10.2, 3.5), Vector2(28.2, 10.4), Vector2(16.5, 7.4), Vector2(39.4, 3.5)]:
		p.di(e.x, e.y).titik(0, 0.03, 0)
	_selesai(p)


func _isi_pendingin() -> void:
	var h: float = AREA.jagal.h
	var p := _ruang("jagal", "f")
	var kait: Array[Vector2] = []
	for z: float in [2.0, 4.0]:
		p.di(6.0, z).rel_kait(11.6, 3)
		for i in 5:
			kait.append(Vector2(2.0 + i * 2.0, z))
	for e in kait:
		p.di(e.x, e.y).pad(0, 0, 0.42, 0.36, 1.9, 0.6)
	# Kipas pendingin.
	p.tembok("B", 1.4).b(0, 1.9, 0.3, 1.6, 0.7, 0.55, P.BAJA, "logam")
	for x: float in [-0.4, 0.4]:
		p.c(x, 2.25, 0.57, 0.24, 0.24, 0.03, 10, P.HITAM, "kering", Vector3(PI / 2, 0, 0))
	p.tembok("B", 4.6).rak(1.8, 1.7, 3, P.BESI, "gudang")
	p.di(2.4, 5.6, 90).troli(false)
	p.tembok("S", 9.0).lemari_arsip()
	# Bunga es di lantai dan plafon.
	for i in 14:
		p.di(p.r.randf_range(0.6, 11.0), p.r.randf_range(0.4, 5.6)).noda(0, 0, p.r.randf_range(0.2, 0.5), Color("8a9aa2"))
	for i in 9:
		var pj := 0.4 * p.r.randf_range(0.4, 1.0)
		p.tembok("U", 0.8 + i * 1.4, p.h - pj).c(0, 0, 0.06, 0.0, 0.05, pj, 5, Color("a8bcc4"), "basah")
	p.tembok("U", 4.0, 1.6).tulis("JANGAN DIHITUNG", 0, 0, 0.012, 0.2, Color("4a5a60"))
	# Dinding timur jebol: jalan ke sarang.
	p.tembok("T", 3.0).lubang("lubang", Vector2(0.72, 0.98), Color(0, 0, 0, 0))
	p.tembok("T", 4.9, 1.0).akar(8, 1.6, 1.0)
	p.tembok("T", 1.0, 1.4).akar(8, 1.6, 1.0)
	p.tembok("S", 12.6, 1.0).akar(7, 1.5, 1.0)
	p.tembok("U", 12.8, 1.2).akar(7, 1.5, 1.0)
	p.di(13.2, 5.4).usus(0, 0)
	p.di(6.8, 5.6).titik(0, 0.03, 0)
	var n := _selesai(p)
	for i in kait.size():
		var b := Perabot.new(0, 0, 0, 70 + i)
		b.bungkusan()
		_gantung(n, b, Vector3(kait[i].x, h - 0.2, kait[i].y), 0.018)
	var gumpal := Perabot.new(0, 0, 0, 8)
	gumpal.g(0, 0, 0, Vector3(0.3, 0.34, 0.24), P.DAGING, "daging", 0.3, 2)
	_denyutkan(n, gumpal, Vector3(13.75, 2.4, 2.0))
	_denyut.append({"l": _cahaya(n, Vector3(12.9, 1.2, 3.0), Color(1.0, 0.16, 0.1), 0.9, 3.6), "e": 0.9, "f": 0.0})


func _buat_api() -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = 160
	g.amount_ratio = 0.3
	g.lifetime = 0.9
	g.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 4, 4))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.02, 0.05, 0.5)
	pm.direction = Vector3(-0.25, 1, 0)
	pm.spread = 14.0
	pm.gravity = Vector3(0, 1.2, 0)
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 1.6
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	var kurva := Curve.new()
	kurva.add_point(Vector2(0, 0.6))
	kurva.add_point(Vector2(0.3, 1.0))
	kurva.add_point(Vector2(1, 0.0))
	var kt := CurveTexture.new()
	kt.curve = kurva
	pm.scale_curve = kt
	var gr := Gradient.new()
	gr.set_color(0, Color(0.95, 0.36, 0.07, 0.45))
	gr.set_color(1, Color(0.45, 0.03, 0.0, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	g.process_material = pm
	var bulat := GradientTexture2D.new()
	bulat.gradient = Gradient.new()
	bulat.gradient.set_color(0, Color.WHITE)
	bulat.gradient.set_color(1, Color(1, 1, 1, 0))
	bulat.fill = GradientTexture2D.FILL_RADIAL
	bulat.fill_from = Vector2(0.5, 0.5)
	bulat.fill_to = Vector2(0.5, 0.0)
	bulat.width = 16
	bulat.height = 16
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.vertex_color_use_as_albedo = true
	fm.albedo_texture = bulat
	fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fm.billboard_keep_scale = true
	var lidah := QuadMesh.new()
	lidah.size = Vector2(0.36, 0.56)
	lidah.material = fm
	g.draw_pass_1 = lidah
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return g


# ------------------------------------------------------------------ isi SARANG

func _isi_sarang() -> void:
	_buat_pintu("sarang")
	var h: float = AREA.sarang.h

	# Terowongan: sisa kos yang ikut tertelan.
	var p := _ruang("sarang", "q")
	for e: Array in [[1.0, 6.0, 0], [1.0, 4.0, 0], [5.0, 3.0, 0], [8.0, 5.0, 90], [11.0, 5.0, 90]]:
		p.di(e[0], e[1], e[2]).rusuk(1.75, 3.0)
	for i in 18:
		p.di([0.2, 1.8][i % 2], 0.6 + i * 0.52, 0, p.r.randf_range(0.2, 2.6)).g(0, 0, 0, Vector3.ONE * p.r.randf_range(0.14, 0.3), [P.DAGING, P.DAGING * 0.65, P.LEMAK * 0.8][i % 3], "daging", 0.35)
	for i in 6:
		p.di(1.0, 1.0 + i * 1.5).juntai(Vector3(-0.8, 3.2, 0), Vector3(0.8, 3.0, 0.5), p.r.randf_range(0.3, 0.9), 0.05, P.DAGING * 0.8, "daging", 6, 6)
	# Pintu kamar 3 dan sandal kuning, setengah dicerna.
	p.di(0.18, 4.9, 90).b(0, 0.25, 0.02, 0.95, 1.95, 0.06, Color("8f8468"), "kayu", 1.0, Vector3(-0.08, 0, 0.18))
	p.tulis("3", -0.02, 1.62, 0.1, 0.2, Color("1c140c"), Vector3(-0.08, 0, 0.18))
	for i in 7:
		p.g(p.r.randf_range(-0.6, 0.6), 0.3 + i * 0.32, 0.03, Vector3(0.2, 0.16, 0.12), P.DAGING * 0.8, "daging", 0.3)
	p.di(1.45, 7.6, 200).sandal(Color("b8962a"))
	p.di(1.5, 5.6, 20).sandal(Color("b8962a"))
	p.di(5.5, 4.4, 60).sandal(Color("b8962a"))
	p.di(0.4, 0.4).kuncup(0.8)
	p.di(3.0, 0.25).kuncup(0.6)
	p.di(5.6, 0.35).kuncup(0.75)
	p.di(9.0, 4.32, 0, 1.0).akar(9, 1.5, 1.0)
	p.di(6.6, 5.7, 180, 1.2).akar(9, 1.5, 1.0)
	p.di(1.3, 2.6).titik(0, 0.05, 0)
	p.di(7.0, 4.6).titik(0, 0.05, 0)
	var n := _selesai(p)
	for e: Vector3 in [Vector3(1.6, 2.4, 5.2), Vector3(3.4, 3.1, 1.0), Vector3(9.0, 3.0, 5.0)]:
		_gumpalan(n, e, 0.33)
		_denyut.append({"l": _cahaya(n, e - Vector3(0, 0.6, 0), Color(1.0, 0.56, 0.42), 1.0, 6.0), "e": 1.0, "f": 0.3})

	# Arena.
	p = _ruang("sarang", "o")
	# Empat sudut sengaja kosong: di situ tali Ibu berdiri (Boss.SUDUT).
	for i in 22:
		var a := TAU * i / 22.0 + p.r.randf_range(-0.1, 0.1)
		# Mulut terowongan di barat dan selaput di utara dibiarkan bersih.
		if absf(angle_difference(a, PI)) < 0.32 or absf(angle_difference(a, -PI / 2)) < 0.28:
			continue
		p.di(clampf(7.0 + cos(a) * 9.0, 0.3, 13.7), clampf(7.0 + sin(a) * 9.0, 0.3, 13.7), p.r.randf() * 360)
		if i % 3 == 0:
			p.kuncup(p.r.randf_range(0.7, 1.3))
		else:
			p.g(0, 0.15, 0, Vector3(p.r.randf_range(0.3, 0.6), p.r.randf_range(0.25, 0.5), p.r.randf_range(0.3, 0.6)), P.DAGING * p.r.randf_range(0.6, 1.0), "daging", 0.35)
	for e: Array in [[0.15, 2.5, 90], [0.15, 11.0, 90], [13.85, 3.0, -90], [13.85, 7.0, -90], [13.85, 11.0, -90], [3.0, 13.85, 180], [7.0, 13.85, 180], [11.0, 13.85, 180], [3.4, 0.15, 0], [10.6, 0.15, 0]]:
		p.di(e[0], e[1], e[2]).rusuk(1.3, 3.0)
	p.di(7.0, 7.0)
	for i in 14:
		var a := TAU * i / 14.0
		p.juntai(Vector3(cos(a) * 1.2, h + 0.1, sin(a) * 1.2), Vector3(cos(a) * 6.8, h - 1.3, sin(a) * 6.8), p.r.randf_range(-0.2, 0.7), 0.09, P.DAGING * p.r.randf_range(0.55, 0.9), "daging", 7, 6)
	for i in 9:
		var a := TAU * i / 9.0 + 0.3
		p.s([Vector3(cos(a) * 2.2, 0.0, sin(a) * 2.2), Vector3(cos(a + 0.2) * 3.6, 0.04, sin(a + 0.2) * 3.6), Vector3(cos(a) * 5.2, 0.02, sin(a) * 5.2), Vector3(cos(a + 0.1) * 6.8, 0.1, sin(a + 0.1) * 6.8)], 0.09, Color("8a6a80"), "daging", 6, 0.04)
	for i in 8:
		p.di(p.r.randf_range(1.5, 12.5), p.r.randf_range(1.5, 12.5)).noda(0, 0, p.r.randf_range(0.4, 0.9), P.DARAH, 0.04)
	for e: Vector2 in [Vector2(1.0, 4.2), Vector2(12.9, 5.0), Vector2(9.0, 12.9), Vector2(1.0, 9.6)]:
		p.di(e.x, e.y).titik(0, 0.05, 0)
	n = _selesai(p)
	for e: Vector3 in [Vector3(0.5, 2.0, 4.0), Vector3(13.5, 2.2, 5.0), Vector3(4.0, 2.6, 13.5), Vector3(10.0, 2.4, 13.5), Vector3(3.6, 2.6, 0.5), Vector3(13.4, 1.6, 9.6)]:
		_gumpalan(n, e, 0.52)
	for e: Vector3 in [Vector3(3.0, 2.8, 3.4), Vector3(11.0, 2.8, 3.4), Vector3(3.0, 2.8, 10.8), Vector3(11.0, 2.8, 10.8)]:
		_denyut.append({"l": _cahaya(n, e, Color(1.0, 0.52, 0.40), 1.9, 9.0), "e": 1.9, "f": 0.1})

	# Ruang tubuh: rak di kedua sisi, lorong di tengah. Isinya lewat set_bodies.
	p = _ruang("sarang", "u")
	for e: Array in [[5.0, 1.02, 9.9], [2.0, 4.98, 3.9], [8.0, 4.98, 3.9]]:
		p.di(e[0], e[1])
		for y: float in [0.12, 1.12]:
			p.b(0, y, 0, e[2], 0.07, 1.82, P.KAYU_TUA, "kayu")
		var m := ceili(e[2] / 1.9)
		for i in m + 1:
			for z: float in [-0.86, 0.86]:
				p.b(-e[2] * 0.5 + 0.05 + i * (e[2] - 0.1) / m, 0, z, 0.08, 1.2, 0.08, P.KAYU_TUA, "kayu")
		p.pad(0, 0, e[2], 1.86, 1.4)
	for i in 8:
		p.di(p.r.randf_range(0.5, 9.5), p.r.randf_range(2.3, 3.7)).noda(0, 0, p.r.randf_range(0.15, 0.4), Color("16040a"), 0.04)
	for i in 7:
		p.di(0.7 + i * 1.4, 0.15, 0, 2.4).akar(6, 1.2, 1.0)
	# Celah di dinding timur dengan cahaya dingin dari baliknya.
	p.tembok("T", 3.0).lubang("lubang_balik", Vector2(0.42, 1.0), Color(0.42, 0.66, 0.95))
	p.di(5.0, 5.4).titik(0, 0.05, 0)
	n = _selesai(p)
	var biru := SpotLight3D.new()
	biru.position = Vector3(9.75, 1.3, 3.0)
	biru.rotation.y = PI / 2
	biru.light_color = Color(0.5, 0.72, 1.0)
	biru.light_energy = 1.9
	biru.spot_range = 7.0
	biru.spot_angle = 48.0
	n.add_child(biru)
	for x: float in [2.4, 7.0]:
		_denyut.append({"l": _cahaya(n, Vector3(x, 3.1, 3.0), Color(1.0, 0.45, 0.36), 1.0, 5.5), "e": 1.0, "f": 0.5})


func _gumpalan(induk: Node3D, pos: Vector3, jari: float) -> void:
	var g := Perabot.new(0, 0, 0, _r.randi())
	g.g(0, 0, 0, Vector3(jari, jari * 1.2, jari * 0.9), Color("e0a8a0"), "daging", 0.25, 2)
	for i in 4:
		var a := i * 1.6
		g.s([Vector3.ZERO, Vector3(cos(a), sin(a) * 1.2, 0.2) * jari, Vector3(cos(a + 0.4) * 2.1, sin(a + 0.4) * 2.3, -0.1) * jari], jari * 0.12, Color("8a6a80"), "daging", 6, 0.015)
	_denyutkan(induk, g, pos)


## Isi rak dari barat ke timur; urutan daftar dipertahankan, jadi yang terakhir ada di ujung dekat celah.
func set_bodies(list: Array) -> void:
	if _tubuh:
		_tubuh.queue_free()
		_tubuh = null
	if Net.dedicated:
		return
	_tubuh = Node3D.new()
	get_node("Sarang/Isi_u").add_child(_tubuh)
	var slot := []  # [x, tingkat, utara]
	for i in 18:
		var x := 0.36 + i * 0.546
		for utara: bool in [true, false]:
			for tingkat in 2:
				# Sisi selatan bolong di tengah untuk pintu masuk.
				if utara or x < 3.9 or x > 6.1:
					slot.append([x, tingkat, utara])
	var hias := MB.new(3)
	for i in mini(list.size(), slot.size()):
		# Kalau tubuhnya sedikit, sebar rata supaya baris tetap sampai ke ujung.
		var e: Array = slot[roundi(i * (slot.size() - 1.0) / maxi(list.size() - 1, 1))] if list.size() <= slot.size() else slot[i]
		var arah := 1.0 if e[2] else -1.0
		var kaki := Vector3(e[0], 0.2 + e[1], 1.9 if e[2] else 4.1)
		var body := Body.new()
		_tubuh.add_child(body)
		body.build(list[i].look)
		body.anim = Body.A.SLEEP
		body.animate(1.0)
		# Pose tidur: pinggul di titik asal, kaki ke arah -Z.
		body.position = kaki - Vector3(0, 0, arah * 0.92)
		body.rotation.y = PI if e[2] else 0.0
		# Label kardus menggantung dari jempol kaki, menghadap lorong.
		hias.box(Transform3D(Basis.IDENTITY, kaki + Vector3(0, 0.02, arah * 0.07)), Vector3(0.24, 0.15, 0.006), P.KERTAS)
		var l := Label3D.new()
		l.text = list[i].label
		l.font_size = 32
		l.outline_size = 0
		l.pixel_size = 0.0013
		l.width = 0.23 / l.pixel_size
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.modulate = Color("1a0f0a")
		l.shaded = true
		l.double_sided = false
		l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		l.position = kaki + Vector3(0, 0.02, arah * 0.075)
		l.rotation.y = 0.0 if e[2] else PI
		_tubuh.add_child(l)
		var darah: Color = list[i].blood
		hias.cyl(Transform3D(Basis.IDENTITY, kaki + Vector3(0, -0.008, -arah * 0.9)), 0.26, 0.24, 0.006, 9, darah)
		hias.box(Transform3D(Basis.IDENTITY, kaki + Vector3(0.18, -0.1, arah * 0.035)), Vector3(0.05, 0.22, 0.004), darah, 1.6)
	hias.node(_tubuh, MB.mat("basah"))


# ------------------------------------------------------------------ penanda

func _tandai() -> void:
	var o: Vector3 = AREA.jagal.o
	var s: Vector3 = AREA.sarang.o
	markers = {
		"spawn_kos": Vector3(5, 0, 17), "ratri_kamar": Vector3(9, 0, 3), "panel": Vector3(27, 0, 7), "lift_kos": Vector3(29, 0, 1),
		"kaset1": Vector3(26.1, 0.76, 0.5), "poster": Vector3(25, 0, 1.4), "gerbang": Vector3(5, 0, 25), "luar": Vector3(5, 0, 23),
		"udin": Vector3(30.6, 0, 17.21),
		"spawn_jagal": o + Vector3(5, 0, 21), "kaset2": o + Vector3(12.9, 0.76, 20.35), "wiryo": o + Vector3(35, 0, 3.2),
		"tungku": o + Vector3(37, 0, 21), "jagal_boss": o + Vector3(23, 0, 5), "lubang": o + Vector3(31, 0, 13),
		"kunci": o + Vector3(31.7, 0.76, 1.0), "ratri_kantor": o + Vector3(15, 0, 21),
		"spawn_sarang": s + Vector3(1, 0, 18.6), "boss": s + Vector3(19, 0, 13), "kaset3": s + Vector3(15.8, 0.05, 2.5),
	}
