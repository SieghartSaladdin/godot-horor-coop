class_name Level
extends Node3D
## Empat area dari peta ASCII: dinding, pintu, lampu, perabot, tabrakan, pathfinding, suasana.

const P := preload("res://scripts/perabot.gd")
const SEL := 2.0
const TEBAL := 0.16
const LEBAR_PINTU := 1.1
const TINGGI_PINTU := 2.1
const BESI_BIRU := Color("3a5a6a")
const LUAR := ["h", "z"]    # huruf ruang tanpa plafon

const AREA := {
	"atas": {"o": Vector3(0, 0, 0), "h": 2.8, "peta": [
		"mmmmbbbjjjkkkkgggg",
		"mmmmbbbjjjkkkkgggg",
		"mmmmbbbjjjkkkkgggg",
		"cccccccccccccccccc",
		"ooooDDDDDDDccclllc",
		"ooooDDDDDDDccclllc",
		"ooooDDDDDDDccclllc",
		"cccccccccccccccccc",
		"aaaaiiipppLLLL####",
		"aaaaiiipppLLLL####",
		"hhhhhhhhhhhhhhhhss",
		"hhhhhhhhhhhhhhhhss",
		"hhhhhhhhhhhhhhhhss"]},
	"galeri": {"o": Vector3(200, 0, 0), "h": 3.4, "peta": [
		"tttttttttnwwwwnvvvvv",
		"tttttttttnwwwwnvvvvv",
		"tttttttttnwwwwnvvvvv",
		"tttttttttnnnnnnnnnnn",
		"tttttttttnrrrrnuuuun",
		"nnnnnnnnnnrrrrnuuuun",
		"neeenxxxxnrrrrnuuuun",
		"neeenxxxxnnnnnnnnnnn",
		"neeenxxxxnffffffnyyy",
		"nnnnnnnnnnffffffnyyy",
		"qqqqqqqq#nffffffnyyy",
		"qqqqqqqq#nnnnnnnnnnn"]},
	"dasar": {"o": Vector3(400, 0, 0), "h": 4.2, "peta": [
		"########uuuuuu#",
		"########uuuuuu#",
		"########uuuuuu#",
		"########uuuuuu#",
		"#######oooooooo",
		"#######oooooooo",
		"#qqqqqqoooooooo",
		"#qqqqqqoooooooo",
		"#qq####oooooooo",
		"#qq####oooooooo",
		"#qq####oooooooo",
		"#qqqq##oooooooo",
		"#qqqq##########",
		"#qqqq##########"]},
	"atap": {"o": Vector3(600, 0, 0), "h": 4.0, "peta": ["zzzzz", "zzzzz", "zzzzz"]},
}

## [id, x, y, arah, jenis, terkunci, tulisan]
const PINTU := {
	"atas": [
		["mess", 1, 2, "S", "kayu", false, "KAMAR REGU"], ["mandi", 5, 2, "S", "kayu", false, "KAMAR MANDI"],
		["bilik", 8, 2, "S", "kayu", false, "BILIK 2"], ["dapur", 11, 2, "S", "kayu", false, "DAPUR"],
		["genset", 15, 2, "S", "besi", true, "RUANG GENSET"],
		["kantor", 2, 6, "S", "kayu", false, "KANTOR"],
		["alat", 1, 7, "S", "kayu", true, "RUANG ALAT"], ["gudang", 5, 7, "S", "kayu", false, "GUDANG"],
		["klinik", 8, 7, "S", "kayu", false, "KLINIK"],
		["depan", 11, 9, "S", "depan", true, ""], ["pos", 15, 11, "E", "kayu", false, "POS JAGA"],
		["gerbang", -1, 11, "E", "gerbang", true, ""],
	],
	"galeri": [
		["selam", 17, 2, "S", "besi", false, "GUDANG SELAM"], ["kontrol", 11, 2, "S", "besi", true, "RUANG KONTROL"],
		["aula", 4, 4, "S", "besi", false, "AULA TURBIN"], ["duga1", 11, 3, "S", "besi", false, "RUANG DUGA 1"],
		["duga2", 16, 3, "S", "besi", false, "RUANG DUGA 2"], ["duga2b", 16, 6, "S", "besi", false, "RUANG DUGA 2"],
		["duga3", 16, 9, "E", "besi", false, "RUANG DUGA 3"], ["sumur", 12, 7, "S", "besi", true, "SUMUR PIPA"],
		["arsip", 6, 8, "S", "besi", true, "ARSIP"], ["liftg", 2, 8, "S", "besi", false, "LIFT"],
		["saringan", 3, 9, "S", "jeruji", true, ""],
	],
	"dasar": [["balai", 10, 3, "S", "akar", true, ""]],
	"atap": [],
}
## Bukaan tanpa daun: [x, y, arah, lebar, tinggi bawah, tinggi atas]. Bawah > 0 berarti jendela berkaca.
const BUKAAN := {
	"atas": [
		[7, 3, "S", 1.6, 0.0, 2.35], [5, 6, "S", 1.6, 0.0, 2.35], [13, 5, "E", 1.8, 0.0, 2.4],
		[11, 7, "S", 1.6, 0.0, 2.35], [12, 7, "S", 1.6, 0.0, 2.35],
		[0, 9, "S", 1.5, 0.85, 2.15], [3, 9, "S", 1.5, 0.85, 2.15], [5, 9, "S", 1.5, 0.85, 2.15], [8, 9, "S", 1.5, 0.85, 2.15],
		[10, 9, "S", 1.5, 0.85, 2.15], [12, 9, "S", 1.5, 0.85, 2.15], [13, 9, "S", 1.5, 0.85, 2.15], [15, 10, "E", 1.4, 0.9, 2.1],
	],
	"galeri": [
		[8, 1, "E", 1.7, 0.0, 2.6],
		[12, 2, "S", 1.6, 0.9, 2.1], [10, 2, "S", 1.6, 0.9, 2.1],
	],
	"dasar": [[6, 6, "E", 2.0, 0.0, 4.2], [6, 7, "E", 2.0, 0.0, 4.2]],
	"atap": [],
}
const CAT := {
	"atas:b": Color(0.78, 0.92, 0.95), "atas:k": Color(1.0, 0.92, 0.80), "atas:g": Color(0.68, 0.68, 0.64), "atas:o": Color(0.92, 0.96, 0.88),
	"atas:a": Color(0.80, 0.84, 0.80), "atas:i": Color(0.72, 0.72, 0.70), "atas:p": Color(0.94, 1.0, 1.0), "atas:h": Color(0.72, 0.74, 0.76),
	"atas:s": Color(0.86, 0.92, 0.84), "atas:l": Color(0.74, 0.74, 0.72),
	"galeri:w": Color(0.84, 0.92, 0.86), "galeri:t": Color(0.82, 0.86, 0.88), "galeri:v": Color(0.70, 0.78, 0.78), "galeri:q": Color(0.62, 0.70, 0.66),
	"galeri:f": Color(0.60, 0.62, 0.58), "galeri:x": Color(0.92, 0.88, 0.78), "galeri:n": Color(0.84, 0.86, 0.84),
}
## Peluang satu petak dinding berbekas telapak lumpur.
const PERCIK := {"atas:b": 0.35, "atas:c": 0.08, "galeri:t": 0.12, "galeri:n": 0.16, "galeri:v": 0.2, "galeri:e": 0.3, "galeri:f": 0.5, "galeri:q": 0.45, "galeri:y": 0.2}
## [x, z, jenis, mode] relatif area; mode: 0 normal, 1 berkedip, 2 mati.
const LAMPU := {
	"atas": [
		[7, 7, "neon", 2], [19, 7, "neon", 0], [31, 7, "neon", 1], [5, 15, "neon", 1], [17, 15, "neon", 2], [25, 11, "neon", 0], [35, 11, "neon", 2],
		[4, 3, "bohlam", 2], [11, 3, "bohlam", 1], [17, 3, "bohlam", 2], [24, 3, "bohlam", 0], [32, 3, "kapal", 0],
		[4, 11, "neon", 0], [12, 11, "neon", 2], [19, 11, "neon", 1], [31, 11, "kapal", 0],
		[4, 18, "bohlam", 0], [11, 18, "bohlam", 2], [17, 18, "bohlam", 0], [24, 18, "neon", 0], [34, 23, "bohlam", 0],
	],
	"galeri": [
		[35, 3.6, "merah", 0], [31, 7, "kapal", 1], [19, 9, "merah", 0], [29, 13, "merah", 0], [37, 15, "kapal", 2], [24, 15, "kapal", 1],
		[16.4, 1, "kapal", 2], [2.0, 5, "merah", 0], [16.4, 8.6, "merah", 1], [9, 11, "kapal", 1], [1, 15, "merah", 2], [9, 17, "kapal", 2],
		[7, 19, "merah", 0], [19, 21, "kapal", 2], [33, 19, "merah", 0], [8, 22, "dingin", 0], [23, 3.4, "monitor", 0], [25, 4, "neon", 2], [26, 19, "merah", 1], [5, 15, "bohlam", 1],
	],
	"dasar": [],
	"atap": [],
}
const JENIS_LAMPU := {
	"neon": [Color(0.80, 0.95, 0.86), 3.0, 7.0, 66.0], "bohlam": [Color(1.0, 0.74, 0.42), 2.6, 6.0, 62.0],
	"kapal": [Color(1.0, 0.70, 0.40), 2.8, 7.5, 58.0], "merah": [Color(1.0, 0.20, 0.12), 1.7, 6.5, 56.0],
	"dingin": [Color(0.55, 0.80, 1.0), 3.0, 8.0, 66.0], "monitor": [Color(0.45, 0.85, 0.80), 1.6, 7.0, 64.0],
}
## Suasana per area: [langit, ambient, energi ambient, kabut, kepadatan kabut]
const SUASANA := {
	"atas": [Color(0.010, 0.014, 0.026), Color(0.42, 0.53, 0.82), 0.075, Color(0.010, 0.013, 0.020), 0.024],
	"galeri": [Color(0.004, 0.005, 0.006), Color(0.46, 0.60, 0.66), 0.10, Color(0.010, 0.014, 0.016), 0.028],
	"dasar": [Color(0.004, 0.006, 0.005), Color(0.52, 0.62, 0.50), 0.095, Color(0.013, 0.018, 0.014), 0.030],
	"atap": [Color(0.012, 0.016, 0.028), Color(0.44, 0.55, 0.82), 0.16, Color(0.012, 0.016, 0.026), 0.006],
	"fajar": [Color(0.62, 0.52, 0.50), Color(0.86, 0.80, 0.82), 0.42, Color(0.36, 0.33, 0.34), 0.012],
}

static var _bahan := {}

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
var _prop := {"fajar": false, "lift_buka": false, "lilin_padam": false, "telepon": false, "air_naik": false, "jendela_padam": false, "galeri_padam": false, "tv": false, "panah": false, "panah_saringan": false, "semua_lampu": false, "gagang": false, "tuas_engkol": false, "tuas_pintu_air": false, "tuas_saklar": false}
var _kedip := {}  # area → sisa detik
var _ayun := []
var _lilin := []    # [cahaya, energi]
var _lilin_awal: Node3D
var _telepon: Node3D
var _panah: Array[Node3D] = []
var tarik := ["", 0.0]    # [act, 0..1] tuas yang sedang ditahan pemain ini
var _tuas := {"engkol": 0.0, "pintu_air": 0.0, "saklar": 0.0}
var _lepas := {}    # nama bagian perabot → Array simpulnya, lihat Perabot.lepas
var _gerbang_lift := []
var _tubuh: Node3D
var _noise := FastNoiseLite.new()
var _r := RandomNumberGenerator.new()
var _waktu := 0.0
var _kualitas := -1
var _area_kamera := ""
var _env: Environment
var _hujan := {}    # area → partikel
var _bulan: SpotLight3D
var _kilat: SpotLight3D
var _petir := 9.0
var _semut: Array[StandardMaterial3D] = []
var _tv: Node3D
var _air: Node3D
var _jendela: Node3D
var _gembok: Node3D    # gerbang; menggantung terbuka waktu fajar
var _k_fajar := 0.0
var mata := 1.0:    # seberapa terbiasa mata pemain dengan gelap; diisi Player
	set(v):
		mata = v
		if _env and _k_fajar <= 0.0:
			_env.ambient_light_energy = SUASANA[_area_kamera][2] * lerpf(0.5, 1.0, smoothstep(0.0, 1.0, v)) if SUASANA.has(_area_kamera) else _env.ambient_light_energy


func build() -> void:
	for l in langkah():
		l.call()


## Perakitannya dalam potongan yang harus dipanggil berurutan; layar muat menggambar kemajuannya di antaranya.
func langkah() -> Array[Callable]:
	var l: Array[Callable] = [_suasana]
	for a: String in AREA:
		l.append(_cangkang.bind(a))
		l.append(_buat_pintu.bind(a))
	for a: String in ["atas", "galeri"]:
		l.append(_kusen.bind(a))
	l.append_array([_isi_mess, _isi_tengah, _isi_selatan, _isi_koridor, _isi_halaman, _isi_galeri, _isi_duga, _isi_dasar, _isi_atap])
	for a: String in AREA:
		l.append(_pasang_lampu.bind(a))
		l.append(_jalur.bind(a))
	l.append(_awal)
	return l


## Keadaan awal benda yang bisa berubah.
func _awal() -> void:
	_tandai()
	set_ambil(0, 0, 0)
	set_solar(0)
	_tampil("panah_saringan", false)
	set_duga([])
	set_lift(true)
	_tampil("genset_hidup", _listrik)
	_tampil("genset_mati", not _listrik)
	_tampil("gagang_lepas", false)
	_terapkan_kualitas()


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
	var gambar := (load("res://assets/tex/%s.png" % {"bata": "tanah", "logam": "grunge", "plastik": "grunge", "lumpur_kulit": "lumpur", "noda_kering": "darah"}.get(jenis, jenis)) as Texture2D).get_image()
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
			m.roughness = 0.6    # lebih licin dari ini, senter menghapus tulisan di pintu besi
			m.metallic_specular = 0.4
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
		"noda_kering":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.metallic_specular = 0.2
		"lantai_mess":
			m.roughness = 0.55
		"dinding_beton":
			m.roughness = 0.6
		"lantai_beton", "tanah", "genteng":
			m.roughness = 0.42
			m.albedo_color = Color(1.2, 1.2, 1.2)
		"lumpur", "lumpur_kulit":
			# Kekasaran rata: kalau ikut tekstur, tiap piksel gelapnya berkelip di bawah senter.
			m.roughness = 0.7
			m.metallic_specular = 0.2
			var timbul := gambar.duplicate() as Image
			timbul.clear_mipmaps()
			timbul.bump_map_to_normal_map(1.8)
			timbul.generate_mipmaps()
			m.normal_enabled = true
			m.normal_texture = ImageTexture.create_from_image(timbul)
			m.uv1_triplanar = true
			m.uv1_world_triplanar = jenis == "lumpur_kulit"
			m.uv1_scale = Vector3.ONE * (0.45 if jenis == "lumpur_kulit" else 0.9)
			m.albedo_color = Color(1.0, 1.0, 1.0) if jenis == "lumpur_kulit" else Color(1.2, 1.2, 1.2)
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
	return "atas" if p.x < 150.0 else ("galeri" if p.x < 350.0 else ("dasar" if p.x < 550.0 else "atap"))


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
			return {"w": 1.9 if p[4] in ["gerbang", "jeruji"] else LEBAR_PINTU, "y0": 0.0, "y1": TINGGI_PINTU, "id": p[0], "jenis": p[4]}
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
	func bercak(xf: Transform3D, jari: float, col: Color, sel: int, tex := "darah") -> void:
		var uv0 := Vector2(sel % 2, sel >> 1) * 0.5
		quad(tex, [xf * Vector3(-jari, 0, -jari), xf * Vector3(jari, 0, -jari), xf * Vector3(jari, 0, jari), xf * Vector3(-jari, 0, jari)],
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
	if a == "atap":
		return "genteng"
	if a == "galeri" or k == "h":
		return "lantai_beton" if bagian == "lantai" else "dinding_beton"
	return {"dinding": "dinding_mess", "lantai": "lantai_mess", "plafon": "plafon"}[bagian]


func _badan(induk: Node3D, nama: String, layer: int) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = nama
	b.collision_layer = layer
	b.collision_mask = 0
	induk.add_child(b)
	return b


func _cangkang(a: String) -> void:
	_halang[a] = []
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
	var atap: float = {"atas": 20.0, "atap": 0.0}.get(a, lz)
	if atap > 0.0:
		_kotak(tembok, Vector3(lx * 0.5, h + 0.5, atap * 0.5), Vector3(lx, 1.0, atap))

	var kulit := {}
	var penuh := {}  # garis → Array[Vector2] rentang dinding penuh, digabung supaya tabrakannya mulus
	for y in peta.size():
		for x: int in peta[y].length():
			var k := _huruf(a, x, y)
			if k != "#":
				if not kulit.has(k):
					kulit[k] = Kulit.new()
				if a != "dasar":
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
	if a == "dasar":
		_kulit_lumpur(root)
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
	var col := Color(0.75, 0.95, 1.0) if a == "atas" and k == "b" else Color.WHITE
	var uv := [Vector2(x0, z0) * 0.5, Vector2(x0 + SEL, z0) * 0.5, Vector2(x0 + SEL, z0 + SEL) * 0.5, Vector2(x0, z0 + SEL) * 0.5]
	ku.quad(_tex(a, k, "lantai"), [Vector3(x0, 0, z0), Vector3(x0 + SEL, 0, z0), Vector3(x0 + SEL, 0, z0 + SEL), Vector3(x0, 0, z0 + SEL)], Vector3.UP, uv, col)
	if k not in LUAR:
		ku.quad(_tex(a, k, "plafon"), [Vector3(x0, h, z0), Vector3(x0 + SEL, h, z0), Vector3(x0 + SEL, h, z0 + SEL), Vector3(x0, h, z0 + SEL)], Vector3.DOWN, uv, Color(0.75, 0.75, 0.75) if a == "galeri" else Color.WHITE)


func _dinding(a: String, x: int, y: int, arah: String, k: String, k2: String, h: float, kulit: Dictionary, penuh: Dictionary, badan: StaticBody3D) -> void:
	var garis := (y + 1) * SEL if arah == "S" else (x + 1) * SEL
	var s0 := x * SEL if arah == "S" else y * SEL
	var buka := _bukaan(a, x, y, arah)
	# Tepi luar ruang terbuka berupa pagar buatan Perabot, dindingnya hanya tabrakan.
	var pagar := (k in LUAR or k2 in LUAR) and (k == "#" or k2 == "#")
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
	if pagar or a == "dasar":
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
				uv.append(Vector2(q.x * 0.5, 1.0 - q.y / h if a == "atas" and ruang != "h" else -q.y * 0.5))
			kulit[ruang].quad(_tex(a, ruang, "dinding"), p, n, uv, tint)
		if buka.is_empty() and _r.randf() < PERCIK.get(a + ":" + ruang, 0.0):
			var s := s0 + 1.0 + _r.randf_range(-0.25, 0.25)
			var pos := Vector3(s, _r.randf_range(0.7, 1.9), garis + sisi * 0.085) if arah == "S" else Vector3(garis + sisi * 0.085, _r.randf_range(0.7, 1.9), s)
			var arah_n := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, _r.randf() * TAU)
			kulit[ruang].bercak(Transform3D(arah_n, pos), _r.randf_range(0.35, 0.7), Color(0.10, 0.09, 0.06) * _r.randf_range(0.6, 1.2), [0, 1, 3][_r.randi() % 3], "noda_kering")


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
		if bk.jenis in ["gerbang", "jeruji"]:
			continue
		if e[2] == "S":
			p.di(e[0] * SEL + 1.0, e[1] * SEL + 2.0, 0)
		else:
			p.di(e[0] * SEL + 2.0, e[1] * SEL + 1.0, 90)
		var kayu: bool = a == "atas" or bk.jenis == "kayu"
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
		if a == "atas":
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


# ------------------------------------------------------------------ kulit lumpur (dasar)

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
		var isi := _huruf("dasar", floori((p.x + a.x * 0.3) / SEL), floori((p.z + a.y * 0.3) / SEL)) != "#"
		dalam += a if isi else -a
	if dalam.length() > 1.0:
		var condong := smoothstep(1.6, h, p.y)
		dalam = dalam.normalized() * condong * 0.42
		q += Vector3(dalam.x, -condong * 0.55, dalam.y)
	return q


## Tinggi lantai dasar yang bergelombang; barang di sana harus terletak di lumpurnya, bukan di y=0.
func _lumpur(p: Vector3) -> float:
	return _lengkung((p - AREA.dasar.o) * Vector3(1, 0, 1), AREA.dasar.h).y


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
				st.set_color(Color(g, g * 0.96, g * 0.9).lerp(Color(g * 0.8, g, g * 0.8), lemak))
				st.add_vertex(_lengkung(s[c], h))


func _kulit_lumpur(root: Node3D) -> void:
	var a := "dasar"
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
		mi.material_override = bahan("lumpur_kulit")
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
		var ayun := 1.0 if k1 in ["c", "n", "h"] else -1.0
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
		var lebar := 1.9 if jenis in ["gerbang", "jeruji"] else LEBAR_PINTU
		var bentuk := _kotak(badan, Vector3(0, 1.05, 0), Vector3(lebar, 2.1, 0.08))
		area_pakai(poros, "gerbang" if id == "gerbang" else ("rantai" if id == "depan" else "door:" + id), Transform3D(Basis.IDENTITY, Vector3(-engsel * 0.49, 1.05, -poros.position.z)), Vector3(lebar, 2.0, 0.3))
		doors[id] = {"pos": simpul.global_position, "state": 2 if e[5] else 0, "area": a, "a": _id(a, x, y),
			"b": _id(a, x + 1, y) if timur else _id(a, x, y + 1), "jenis": jenis, "poros": poros, "bentuk": bentuk,
			"engsel": engsel, "sudut": engsel * ayun * deg_to_rad(98.0), "tween": null}
		if id == "depan":
			doors[id].rantai = _rantai(simpul)
		elif id == "gerbang":
			_gembok = Node3D.new()
			_gembok.position = Vector3(-engsel * 0.49 + 0.86, 1.01, 0.06)
			poros.add_child(_gembok)
			var gb := Perabot.new()
			gb.b(0, -0.11, 0, 0.1, 0.11, 0.04, Color("8a7a3a"), "logam")
			gb.s([Vector3(-0.03, 0, 0), Vector3(-0.03, 0.05, 0), Vector3(0.03, 0.05, 0), Vector3(0.03, 0, 0)], 0.008, Perabot.BAJA, "logam")
			gb.pasang(_gembok)
		_tepi["%s:%d:%d:%s" % [a, x, y, e[3]]] = id


## Rantai dan gembok pintu depan, dari kusen ke kusen di sisi dalam. Hilang begitu diputus, jadi bukan bagian daunnya.
func _rantai(induk: Node3D) -> Node3D:
	var n := Node3D.new()
	induk.add_child(n)
	var p := Perabot.new()
	for x: float in [-0.56, 0.56]:
		p.b(x, 0.97, -0.1, 0.07, 0.09, 0.02, P.BESI, "logam")
		p.c(x, 1.01, -0.16, 0.014, 0.014, 0.06, 6, P.BAJA, "logam", Vector3(PI / 2, 0, 0))
	for i in 15:
		var x := -0.56 + i * 0.08
		var y := 0.93 + 0.08 * pow(x / 0.56, 2.0)
		p.b(x, y, -0.14, 0.1, 0.034, 0.012, P.BAJA, "logam", 1.0, Vector3(PI / 2 if i % 2 else 0.0, 0, x * 0.3))
	p.b(0, 0.8, -0.15, 0.1, 0.11, 0.04, Color("a08a3a"), "logam")
	p.s([Vector3(-0.03, 0.91, -0.15), Vector3(-0.03, 0.96, -0.15), Vector3(0.03, 0.96, -0.15), Vector3(0.03, 0.91, -0.15)], 0.008, P.BAJA, "logam")
	p.pasang(n)
	return n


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
				p.b(0, 1.46, muka * 0.035, maxf(0.62, teks.length() * 0.07), 0.15, 0.012, P.PUTIH)
				p.tulis(teks, 0, 1.535, muka * 0.047, 0.1, Color("7a1f1a"), hadap)
		"depan":
			p.b(0, 0.015, 0, 1.0, 2.05, 0.055, Color("6a4a30"), "kayu")
			for x: float in [-0.22, 0.22]:
				for z: float in [-1.0, 1.0]:
					p.b(x, 1.0, z * 0.031, 0.34, 0.85, 0.006, Color("1a2a34"), "basah")
					p.b(x, 0.15, z * 0.031, 0.34, 0.65, 0.01, Color("4a3220"), "kayu")
			for z: float in [-1.0, 1.0]:
				p.c(gx, 1.18, z * 0.024, 0.035, 0.028, 0.05, 7, Color("a08a4a"), "logam", Vector3(z * PI / 2, 0, 0))
				p.b(gx, 1.1, z * 0.036, 0.06, 0.18, 0.01, Color("6a5c36"), "logam")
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
		"gerbang":
			for y: float in [0.08, 1.0, 1.95]:
				p.b(0, y, 0, 1.9, 0.07, 0.05, Color("2c3a34"), "logam")
			for i in 15:
				p.b(-0.9 + i * 0.128, 0.08, 0, 0.026, 2.15, 0.026, Color("2c3a34"), "logam")
			p.b(0, 0.1, 0.0, 1.86, 0.88, 0.02, Color("3a4a42"), "logam")
		"jeruji":
			for i in 13:
				p.c(-0.9 + i * 0.15, 0.0, 0, 0.022, 0.022, 2.5, 6, P.KARAT, "logam")
			for y: float in [0.1, 1.2, 2.3]:
				p.b(0, y, 0, 1.9, 0.07, 0.05, P.KARAT, "logam")
		"akar":
			for i in 11:
				var x := -0.52 + i * 0.104
				var pts := []
				for j in 6:
					pts.append(Vector3(x + p.r.randf_range(-0.12, 0.12), j * 0.46, p.r.randf_range(-0.08, 0.08)))
				p.s(pts, p.r.randf_range(0.03, 0.09), P.KAYU_TUA * p.r.randf_range(0.7, 1.3), "kering", 6)
			for i in 5:
				p.s([Vector3(-0.55, 0.3 + i * 0.4, 0.06), Vector3(0, 0.45 + i * 0.36, 0.1), Vector3(0.55, 0.2 + i * 0.42, 0.05)], 0.03, P.KAYU_TUA, "kering", 5)


func set_door(id: String, state: int, instant := false) -> void:
	if not doors.has(id) or doors[id].state == state:
		return
	var e: Dictionary = doors[id]
	var lama: int = e.state
	e.state = state
	if e.has("rantai"):
		e.rantai.visible = state == 2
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
		"jeruji":
			sifat = "position:y"
			tujuan = 2.05 if buka else 0.0
			dur = 3.0
		"akar":
			sifat = "scale:x"
			tujuan = 0.05 if buka else 1.0
			dur = 0.8
	if e.tween:
		(e.tween as Tween).kill()
		e.tween = null
	poros.visible = true
	if instant:
		poros.set_indexed(sifat, tujuan)
		poros.visible = not (buka and e.jenis == "akar")
		return
	Sfx.play("hancur" if e.jenis == "akar" else "pintu", e.pos)
	var tw := create_tween()
	e.tween = tw
	tw.tween_property(poros, sifat, tujuan, dur).set_trans(Tween.TRANS_BACK if e.jenis == "kayu" else Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if e.jenis == "akar" and buka:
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
		var sorot := SpotLight3D.new()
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
	if l.area == "galeri" and _prop.semua_lampu:
		return 1.6
	return 0.0 if l.mode == 2 or (l.area == "atas" and not _listrik) or (l.area == "galeri" and _prop.galeri_padam) else 1.0


func _nyalakan(l: Dictionary, k: float) -> void:
	if l.k == k:
		return
	l.k = k
	if l.sorot:
		l.sorot.light_energy = l.e * k
		l.sorot.visible = k > 0.01
	l.mat.albedo_color = Color(0.09, 0.09, 0.085).lerp((l.warna as Color) * 1.5, k)


func _tampil(nama: String, on: bool) -> void:
	for n: Node3D in _lepas[nama]:
		n.visible = on


## Benda yang sudah diambil hilang dari tempatnya: `kapak`, `pistol`, `senter` = berapa orang yang sudah mengambil.
func set_ambil(kapak: int, pistol: int, senter: int) -> void:
	_tampil("kapak", kapak == 0)
	_tampil("kaca_pecah", kapak > 0)
	for e: Array in [["pistol", pistol], ["senter", senter]]:
		var semua: Array = _lepas[e[0]]
		for i in semua.size():
			semua[i].visible = i >= e[1]


func set_solar(jeriken: int) -> void:
	for i in 3:
		_lepas.solar[i].visible = i < jeriken


## Angka papan duga. Tiap papan yang dibaca, airnya sudah turun lagi: papan yang belum dibaca ikut berganti.
func set_duga(dibaca: Array) -> void:
	for act: String in ["duga1", "duga2", "duga3"]:
		var ke: int = dibaca.find(act)
		var muka: int = [94, 88, 81][ke if ke >= 0 else mini(dibaca.size(), 2)]
		var baris := 0
		for l in _lepas[act][0].get_children():
			(l as Label3D).text = str(muka - 2 + baris)
			baris += 1


## Senter dan shotgun di atas peti hanyut; tiap pemain melihat miliknya sendiri.
func set_rongsok(ada: bool) -> void:
	_tampil("rongsok", ada)


## Tuas mengikuti tombol yang ditahan, kembali kalau dilepas, dan tinggal di bawah kalau sudah selesai.
func _gerakkan_tuas(dt: float) -> void:
	for act: String in _tuas:
		var k: float = _tuas[act]
		if _prop["tuas_" + act]:
			k = move_toward(k, 1.0, dt)
		elif tarik[0] == act and tarik[1] > 0.0:
			k = tarik[1]
		else:
			k = move_toward(k, 0.0, dt * 1.5)
		if k == _tuas[act]:
			continue
		_tuas[act] = k
		var n: Node3D = _lepas["tuas_" + act][0]
		var t: Transform3D = n.get_meta("t")
		var poros := Vector3(0, 0.6, 0.3) if act == "engkol" else Vector3(0, 0.84, 0.235)
		var putar := Basis(Vector3.BACK, -TAU * 3.0 * k) if act == "engkol" else Basis(Vector3.RIGHT, deg_to_rad(75.0) * k)
		n.transform = t * Transform3D(putar, poros) * Transform3D(Basis.IDENTITY, -poros) * t.affine_inverse()


## Kabin lift di atas: utuh, atau tinggal lubang porosnya.
func set_lift(utuh: bool) -> void:
	_tampil("lift_utuh", utuh)
	_tampil("lampu_lift", utuh)
	_tampil("lift_jatuh", not utuh)


func set_power(on: bool) -> void:
	if _listrik == on:
		return
	_listrik = on
	_tampil("genset_hidup", on)
	_tampil("genset_mati", not on)
	for l: Dictionary in _lampu:
		_nyalakan(l, _dasar(l))


func flicker(area: String, dur: float) -> void:
	_kedip[area] = maxf(_kedip.get(area, 0.0), dur)


func set_prop(nama: String, on: bool) -> void:
	if not _prop.has(nama) or _prop[nama] == on:
		return
	_prop[nama] = on
	match nama:
		"fajar":
			_hujan.atas.emitting = not on
			_gembok.rotation.z = 0.5 if on else 0.0
			create_tween().tween_method(_atur_fajar, _k_fajar, 1.0 if on else 0.0, 5.0)
		"lift_buka":
			for g: Dictionary in _gerbang_lift:
				(g.bentuk as CollisionShape3D).set_deferred("disabled", on)
				create_tween().tween_property(g.node, "scale:x", 0.14 if on else 1.0, 1.6).set_trans(Tween.TRANS_SINE)
		"tv":
			_tv.visible = on
		"lilin_padam":
			_lilin_awal.visible = not on
		"gagang":
			_tampil("gagang", not on)
			_tampil("gagang_lepas", on)
		"panah":
			for n in _panah:
				n.visible = on
		"panah_saringan":
			_tampil("panah_saringan", on)
		"galeri_padam":
			_tampil("nyala_kontrol", not on)
		"jendela_padam":
			_jendela.visible = not on
		"air_naik":
			create_tween().tween_property(_air, "position:y", -0.06 if on else -1.9, 75.0 if on else 0.1)


func _atur_fajar(k: float) -> void:
	_k_fajar = k
	_bulan.light_color = Color(0.45, 0.56, 0.85).lerp(Color(1.0, 0.72, 0.52), k)
	_bulan.light_energy = lerpf(2.6, 9.0, k)
	_area_kamera = ""


func _suasana() -> void:
	_r.seed = 7
	_noise.seed = 77
	_noise.frequency = 0.35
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
	_pakai_suasana("atas")


func _pakai_suasana(a: String) -> void:
	_area_kamera = a
	var s: Array = SUASANA[a].duplicate()
	if a == "atas" and _k_fajar > 0.0:
		for i in s.size():
			s[i] = lerp(s[i], SUASANA["fajar"][i], _k_fajar)
	_env.background_color = s[0]
	_env.ambient_light_color = s[1]
	_env.ambient_light_energy = s[2]
	_env.fog_light_color = s[3]
	_env.fog_density = s[4]
	_env.volumetric_fog_density = s[4] * 0.55
	_env.volumetric_fog_albedo = Color(0.75, 0.78, 0.8)
	for k: String in _hujan:
		_hujan[k].visible = k == a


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
	for e: Array in _lilin:
		(e[0] as Light3D).light_energy = e[1] * (0.86 + 0.14 * sin(_waktu * 11.0 + e[2]) * sin(_waktu * 7.3 + e[2]))
	for m in _semut:
		m.uv1_offset = Vector3(randf(), randf(), 0)
	_gerakkan_tuas(dt)
	_telepon.visible = _prop.telepon and fmod(_waktu, 0.8) < 0.45
	_kilatkan(dt)


func _kilatkan(dt: float) -> void:
	_petir -= dt
	if _petir > 0.0 or _area_kamera != "atas" or _prop.fajar:
		return
	_petir = randf_range(14.0, 38.0)
	var e := randf_range(14.0, 26.0)
	_kilat.visible = true
	var tw := create_tween()
	for k: float in [1.0, 0.15, 0.8, 0.05, 0.35, 0.0]:
		tw.tween_property(_kilat, "light_energy", e * k, 0.06)
	tw.tween_callback(_kilat.hide)
	get_tree().create_timer(randf_range(0.4, 1.8)).timeout.connect(Sfx.play.bind("guntur", Vector3(16, 8, 46), 0.0, 0.12, 90.0))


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


## Selebar wajah terlihat dari `dari`, bukan cuma titik tengahnya: kusen pintu bisa menutupi separuh.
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
	for e: Array in p.lepasan:
		var bagian := Node3D.new()
		n.add_child(bagian)
		(e[1] as Perabot).pasang(bagian)
		bagian.set_meta("t", (e[1] as Perabot).t)
		_lepas.get_or_add(e[0], []).append(bagian)
	var xf := n.global_transform
	for e: Array in p.solids:
		var kotak := xf * (e[0] as Transform3D) * AABB(-(e[1] as Vector3) * 0.5, e[1])
		if kotak.end.y > 0.3 and kotak.position.y < 1.6:
			(_halang[a] as Array).append(Rect2(kotak.position.x, kotak.position.z, kotak.size.x, kotak.size.z).grow(0.26))
	if not p.panah_.is_empty():
		var mb := MB.new(6)
		for x: Transform3D in p.panah_:
			mb.box(x * Transform3D(Basis.IDENTITY, Vector3(0, 0.014, -0.14)), Vector3(0.09, 0.004, 0.42), P.PENDAR * 0.55)
			for s: float in [-1.0, 1.0]:
				mb.box(x * Transform3D(Basis.from_euler(Vector3(0, s * -0.72, 0)), Vector3(s * 0.085, 0.014, 0.12)), Vector3(0.09, 0.004, 0.27), P.PENDAR * 0.55)
		var panah := mb.node(n, MB.mat("nyala"))
		panah.visible = false
		_panah.append(panah)
	var titik: Array[Vector3] = []
	for s in p.spots:
		var q := xf * s
		if a == "dasar" and s.y < 0.1:
			q.y = _lumpur(q)
		titik.append(q)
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


## Lampu statis; `api` = nyalanya bergoyang.
func _cahaya(induk: Node3D, pos: Vector3, col: Color, e: float, jarak: float, api := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = e
	l.omni_range = jarak
	l.distance_fade_enabled = true
	l.distance_fade_begin = 20.0
	l.distance_fade_length = 6.0
	induk.add_child(l)
	if api:
		_lilin.append([l, e, _r.randf() * 10.0])
	return l


# ------------------------------------------------------------------ isi ATAS

func _isi_mess() -> void:
	# Kamar regu: tempat semua orang terbangun. Satu-satunya terang adalah lilin yang hampir habis.
	var p := _ruang("atas", "m")
	for i in 4:
		p.tembok("U", 0.8 + i * 1.75).ranjang_susun([Color("5a4a6a"), Color("3a5a4a"), Color("6a4a3a"), Color("4a5a6a")][i], [Color("6a5a3a"), Color("5a3a3a"), Color("3a4a5a"), Color("4a4a3a")][i])
	p.tembok("T", 3.4).loker(4)
	p.tembok("B", 4.2).meja(1.1, 0.55)
	p.di(0.2, 4.2, 90, 0.74).lilin(false)
	p.di(0.48, 4.22, 30, 0.74).gelas()
	p.di(1.3, 4.2, 200).kursi(Color("5a4a3a"))
	p.tembok("B", 2.6, 1.3).kalender("AGUSTUS 2026")
	p.tembok("S", 5.0, 1.75).gantungan([Color("8a8a30"), Color("8a8a30"), Color("3a4a5a")])
	p.di(5.4, 5.2, 10).koper(Color("4a3a2a"))
	p.di(6.2, 5.3, -20).koper(Color("2a3a4a"))
	p.tembok("S", 3.0, 2.2).tanda("KELUAR")
	p.di(3.0, 4.2).panah()
	p.di(4.9, 3.6, 70).sandal(Color("3a5a8a"))
	p.tembok("B", 4.55, 0.74).kertas("tugas", false)
	p.di(0.38, 5.25).titik(0, 0, 0)
	var n := _selesai(p)
	_lilin_awal = Node3D.new()
	n.add_child(_lilin_awal)
	_cahaya(_lilin_awal, Vector3(0.35, 1.15, 4.2), Color(1.0, 0.66, 0.32), 1.5, 6.5, true).shadow_enabled = true    # tanpa bayangan sinarnya menembus tembok
	var api := MB.new(4)
	api.cyl(Transform3D(Basis.IDENTITY, Vector3(0.2, 0.87, 4.2)), 0.014, 0.0, 0.05, 5, Color(1.0, 0.72, 0.25))
	api.node(_lilin_awal, MB.mat("nyala"))

	# Kamar mandi: semua keran terbuka, bak meluap.
	p = _ruang("atas", "b")
	p.tembok("U", 1.0).bak_mandi(1.7, 0.9)
	p.tembok("U", 4.9).wc_jongkok()
	p.b(-0.85, 0, 0.6, 0.06, 1.9, 1.2, Color("8a9a9a"))
	p.pad(-0.85, 0.6, 0.08, 1.2, 1.9)
	p.tembok("T", 3.2).dapur(1.8)
	p.tembok("T", 3.2, 0.81).wastafel(false, true)
	p.tembok("T", 3.2, 1.25).cermin(0.9, 0.7, true)
	p.di(2.0, 3.0).noda(0, 0, 1.1, Color("10181a"))
	p.di(3.0, 4.6).noda(0, 0, 0.8, Color("10181a"))
	p.tembok("B", 3.4).ember(Color("3a5a8a"))
	p.di(0.9, 4.8, 40).sandal(Color("8a5a2a"))
	p.di(4.6, 2.2).titik(0, 0, 0)
	_selesai(p)

	# Bilik 2: ditinggalkan regu sebelumnya. Kasurnya masih digulung rapi.
	p = _ruang("atas", "j")
	p.tembok("U", 0.8).ranjang_susun(Color("4a4a4a"), Color("4a4a4a"), true)
	p.tembok("U", 5.2).ranjang_susun(Color("4a4a4a"), Color("4a4a4a"), true)
	p.tembok("U", 3.0).meja(1.0, 0.5)
	p.tembok("U", 3.0, 0.74).kertas("regu_lama", false)
	p.tembok("U", 3.0, 1.4).bingkai(0.5, 0.38, Color("6a7a7a"), 4)
	p.tembok("T", 4.4).lemari(1)
	p.tembok("B", 4.6).lemari_plastik(Color("7a5a8a"))
	p.di(2.6, 4.2, 15).koper(Color("5a2a2a"))
	p.titik(0.8, 0, 0.5)
	_selesai(p)

	# Dapur.
	p = _ruang("atas", "k")
	p.tembok("U", 3.4).dapur(4.4)
	p.tembok("U", 2.2, 0.81).wastafel()
	p.tembok("U", 3.4, 0.81).rice_cooker()
	p.tembok("U", 4.4, 0.81).mi(6)
	p.titik(0.6, 0, 0.25)
	p.tembok("U", 6.6).kulkas()
	p.tembok("U", 1.55, 0.81).b(0, 0, 0.28, 0.56, 0.1, 0.36, P.BAJA, "logam")    # kompor dua tungku
	for x: float in [-0.14, 0.14]:
		p.c(x, 0.1, 0.27, 0.07, 0.07, 0.02, 8, P.HITAM)
		p.c(x, 0.05, 0.47, 0.022, 0.022, 0.025, 7, P.HITAM, "kering", Vector3(PI / 2, 0, 0))
	p.s([Vector3(-0.26, 0.05, 0.2), Vector3(-0.42, 0.06, 0.2), Vector3(-0.47, -0.15, 0.2), Vector3(-0.6, -0.46, 0.16)], 0.01, Color("a05020"))
	p.tembok("U", 0.95).lpg()
	p.di(3.6, 3.6).meja_makan()
	p.di(3.6, 2.75, 0).kursi(Color("6a4a3a"))
	p.di(2.6, 4.5, 200).kursi(Color("6a4a3a"), true)
	p.tembok("T", 3.6).rak(1.6, 1.7, 3, P.KAYU_TUA, "piring")
	p.tembok("B", 3.4).galon()
	p.tembok("B", 4.6).kardus(0.5, "BERAS")
	p.tembok("T", 5.1, 1.2).kertas("jatah", true)
	p.di(6.6, 4.8).titik(0, 0, 0)
	_selesai(p)

	# Ruang genset.
	p = _ruang("atas", "g")
	p.tembok("U", 3.6).genset()
	p.tembok("U", 6.6).drum(Color("7a5a2a"))
	p.tembok("U", 7.3).drum(Color("3a4a3a"))
	p.tembok("B", 3.0).rak(1.6, 1.8, 3, P.BESI, "gudang")
	p.tembok("T", 3.6).loker(3, 1)
	p.pipa(Vector3(-3.52, 2.0, 0.2), Vector3(2.32, 2.0, 0.2), 0.05)
	p.di(4.0, 3.4).noda(0, 0, 0.8, Color("080808"))
	p.tembok("B", 4.9).ember(Color("6a2a2a"), Color("0a0a0a"))
	p.di(6.4, 4.6).titik(0, 0, 0)
	_selesai(p)


func _isi_tengah() -> void:
	# Kantor: arsip dinas dan foto peresmian.
	var p := _ruang("atas", "o")
	p.di(3.6, 2.2).meja(1.8, 0.8, 0.76, P.KAYU_TUA)
	p.di(3.2, 2.5, 0, 0.76).mesin_tik()
	p.di(3.72, 2.42, 0, 0.76).kertas("surat_dinas", false)
	p.di(3.6, 1.4).kursi(Color("3a3a3a"))
	for i in 4:
		p.tembok("U", 5.4 + i * 0.5).lemari_arsip(i == 2)
	p.tembok("U", 3.0, 1.3).bingkai(1.3, 0.8, Color("5a6a6a"), 7)
	p.b(0, -0.14, 0.012, 0.9, 0.1, 0.01, Color("a08a4a"))
	p.tulis("PERESMIAN 17 AGUSTUS 1983", 0, -0.09, 0.02, 0.055, P.HITAM)
	p.tembok("B", 2.4).rak(1.8, 1.9, 4, P.KAYU_TUA)
	p.tembok("B", 4.6).sofa(1.5, Color("4a3a2a"))
	p.tembok("T", 4.2).tanaman()
	p.di(6.2, 3.6).titik(0, 0, 0)
	_selesai(p)

	# Ruang makan: jalur dari utara ke selatan sengaja kosong.
	p = _ruang("atas", "D")
	p.di(10.2, 3.0).meja_makan()
	p.di(12.0, 3.0).meja_makan()
	for e: Array in [[9.82, 2.3, 0], [10.5, 2.3, 5], [11.8, 2.25, -8], [10.2, 3.75, 180], [12.2, 3.8, 170], [12.8, 4.9, 60]]:
		p.di(e[0], e[1], e[2]).kursi(Color("5a4232"))
	p.tembok("B", 3.4).tv()
	p.tembok("T", 3.0, 1.9).jam_dinding()
	p.tembok("U", 10.6, 1.2).poster("LISTRIK UNTUK RAKYAT", Color("b8a878"), Color("6a2a1a"), 0.7, 0.9)
	p.tembok("U", 12.2, 1.2).poster("UTAMAKAN SELAMAT", Color("9ab0a8"), Color("2a4a3a"), 0.6, 0.85)
	p.tembok("S", 9.4).rak(2.0, 0.9, 2, P.KAYU)
	p.tembok("S", 12.4).galon()
	for e: Array in [[7.0, 0.9, 0], [6.4, 2.9, -45], [4.4, 4.0, -45], [3.0, 5.2, 0]]:
		p.di(e[0], e[1], e[2]).panah()
	p.di(1.2, 5.0).titik(0, 0, 0)
	p.di(13.2, 5.2).titik(0, 0, 0)
	_tv = _layar(_selesai(p), Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.546, 0.74, 3.44)), Vector2(0.56, 0.4), Color(0.62, 0.76, 0.86), 6.0)[0]
	_tv.visible = false

	# Ruang lift.
	p = _ruang("atas", "l")
	p.tembok("U", 3.0).lift(2.6, 1.8, "lift_atas")
	p.tembok("S", 1.4).drum(P.BESI)
	p.tembok("S", 4.6).kardus(0.6, "SUKU CADANG")
	p.tembok("T", 4.4).rak(1.4, 1.7, 3, P.BESI, "gudang")
	p.tembok("B", 5.0, 1.2).kertas("lift", true)
	p.di(5.0, 3.2).titik(0, 0, 0)
	var n := _selesai(p)
	_gerbang(n, Transform3D(Basis.IDENTITY, Vector3(3.0, 0, 1.86)), 2.48)
	var mat: StandardMaterial3D = MB.mat("nyala").duplicate()
	(_lepas.lampu_lift[0].get_child(0) as MeshInstance3D).material_override = mat
	_daftar_lampu("atas", null, mat, Color(0.9, 0.55, 0.25), 1.0, 0)


func _isi_selatan() -> void:
	# Ruang alat: rak senter tepat di seberang pintu, tiga titik hijaunya terlihat begitu pintu dibuka.
	var p := _ruang("atas", "a")
	p.tembok("S", 3.0).rak_senter()
	p.tembok("T", 2.0).meja(1.8, 0.6, 0.85, P.KAYU_TUA)
	p.tembok("T", 1.6, 0.85).kardus(0.3)
	p.titik(0.45, 0, 0.3)
	p.tembok("U", 6.4).rak(2.0, 1.8, 3, P.BESI, "gudang")
	p.tembok("B", 2.6, 1.75).gantungan([Color("b8a020"), Color("b8a020"), Color("b8a020"), Color("b8a020")])
	p.tembok("U", 0.9).tangga()
	p.di(5.4, 3.2).titik(0, 0, 0)
	var n := _selesai(p)
	_cahaya(n, Vector3(2.1, 1.35, 3.6), Color(0.35, 1.0, 0.5), 0.42, 3.2).shadow_enabled = true

	p = _ruang("atas", "i")
	p.tembok("S", 1.0).rak(1.7, 1.9, 4, P.BESI, "gudang")
	p.tembok("S", 5.0).rak(1.7, 1.9, 4, P.BESI, "gudang")
	p.tembok("T", 1.4).kardus(0.6, "HELM")
	p.tembok("T", 1.4, 0.432).kardus(0.45, "SEPATU")
	p.tembok("B", 1.0).drum(Color("4a5a6a"))
	p.di(3.0, 2.6).titik(0, 0, 0)
	p.di(1.6, 2.2).titik(0, 0, 0)
	_selesai(p)

	p = _ruang("atas", "p")
	p.tembok("B", 2.0, 0.0).kasur(P.PUTIH, Color("6a8a8a"), true)
	p.tembok("S", 1.0).lemari_plastik(P.PUTIH)
	p.tembok("T", 2.6).lemari(2, P.PUTIH * 0.8)
	p.tembok("T", 1.0, 1.1).palang_p3k()
	p.tembok("S", 4.6).meja(1.1, 0.5)
	p.titik(0.0, 0.74, 0.25)
	p.tembok("S", 4.9, 0.74).kertas("klinik", false)
	p.di(4.0, 2.0).titik(0, 0, 0)
	_selesai(p)

	# Lobi: pintu keluar dirantai dari dalam. Kapak daruratnya tepat di sampingnya.
	p = _ruang("atas", "L")
	p.tembok("B", 2.4).kotak_kapak()
	p.tembok("T", 1.6).sofa(1.9, Color("3a5a5a"))
	p.di(6.0, 1.9).meja(1.2, 0.7, 0.8, P.KAYU_TUA)
	p.spots.resize(p.spots.size() - 1)    # mejanya penuh oleh maket, tidak ada tempat untuk barang
	# Maket lembah sebelum digenangi: rumah-rumah kecil, dan satu tembok yang belum ada airnya.
	p.di(6.0, 2.25, 0, 0.8).b(0, 0, 0, 1.1, 0.05, 0.6, Color("4a5a3a"))
	for i in 9:
		p.b(p.r.randf_range(-0.45, 0.3), 0.05, p.r.randf_range(-0.22, 0.22), 0.06, 0.05, 0.05, Color("7a4a3a"), "kering", 0.7)
	p.b(0.46, 0.05, 0, 0.05, 0.2, 0.58, P.SEMEN)
	p.tembok("T", 3.4, 1.2).kertas("maket", true)
	p.tembok("U", 1.0).tanaman()
	p.di(1.4, 0.8).titik(0, 0, 0)
	_selesai(p)


func _isi_koridor() -> void:
	var p := _ruang("atas", "c")
	# Telepon dinas: lampu merahnya berkedip saat berdering.
	p.di(9.6, 1.92, 180).telepon()
	for e: Array in [[4.6, 1.0, 90], [7.2, 1.0, 90], [12.2, 1.0, 90], [15.0, 1.0, 0], [11.0, 8.7, -45], [8.4, 9.0, -90], [5.6, 9.0, -90], [3.0, 9.2, 0]]:
		p.di(e[0], e[1], e[2]).panah()
	p.di(3.0, 9.92, 180, 2.2).tanda("RUANG ALAT", 1.2)
	p.di(15.0, 1.92, 180, 2.45).tanda("KE RUANG ALAT", 1.5)
	p.di(23.0, 9.92, 180, 2.45).tanda("PINTU DEPAN", 1.2)
	p.di(27.92, 7.0, -90, 1.9).tanda("LIFT", 0.6)
	p.di(29.0, 0.08, 0, 2.2).tanda("GENSET", 0.8)
	p.di(6.0, 0.08, 0, 1.2).poster("AIR ADALAH KAWAN", Color("8aa0a8"), Color("1a3a5a"), 0.6, 0.85)
	p.di(18.0, 1.92, 180, 1.1).kertas("pengumuman", true, 0.34, 0.48)
	p.di(20.6, 0.08).bangku(1.4)
	p.di(18.4, 9.92, 180).bangku(1.4)
	p.di(35.7, 1.0, -90).drum(P.BESI)
	p.di(35.7, 6.0, -90).kardus(0.6)
	p.di(27.92, 6.95, -90).rak(1.6, 1.1, 2, P.KAYU_TUA, "gudang")
	p.di(24.0, 2.3).kardus(0.5, "ARSIP 83")
	p.di(33.0, 9.0).titik(0, 0, 0)
	p.di(26.0, 1.4).titik(0, 0, 0)
	p.di(1.0, 8.4).titik(0, 0, 0)
	for x in 6:
		p.di(3.0 + x * 6.0, 0.4, 0, 2.6).pipa(Vector3(-3, 0, 0), Vector3(3, 0, 0), 0.04, P.BESI)
	var n := _selesai(p)
	_telepon = Node3D.new()
	n.add_child(_telepon)
	_telepon.visible = false
	var titik := MB.new(5)
	titik.box(Transform3D(Basis.IDENTITY, Vector3(9.6, 1.6, 1.845)), Vector3(0.05, 0.05, 0.05), Color(1.0, 0.12, 0.06))
	titik.node(_telepon, MB.mat("nyala"))
	_cahaya(_telepon, Vector3(9.6, 1.6, 1.6), Color(1.0, 0.14, 0.08), 2.2, 7.5).shadow_enabled = true


## Layar bersemut menghadap +Z lokal. Hasilnya [node, lampu, material].
func _layar(induk: Node3D, xf: Transform3D, ukuran: Vector2, col: Color, e: float) -> Array:
	var n := Node3D.new()
	n.transform = xf
	induk.add_child(n)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = ukuran
	mi.mesh = q
	var mat: StandardMaterial3D = MB.mat("nyala").duplicate()
	mat.vertex_color_use_as_albedo = false
	var bintik := Image.create_empty(48, 40, false, Image.FORMAT_L8)
	for y in 40:
		for x in 48:
			bintik.set_pixel(x, y, Color.WHITE * (_r.randf() * (0.45 if y % 13 else 1.0)))
	mat.albedo_texture = ImageTexture.create_from_image(bintik)
	_semut.append(mat)
	mi.material_override = mat
	n.add_child(mi)
	var l := SpotLight3D.new()
	l.position = Vector3(0, 0, 0.06)
	l.rotation.y = PI
	l.light_color = col
	l.light_energy = e
	l.spot_range = 7.0
	l.spot_angle = 60.0
	l.distance_fade_enabled = true
	l.distance_fade_begin = 14.0
	n.add_child(l)
	return [n, l, mat]


# ------------------------------------------------------------------ puncak bendungan

func _hujankan(area: String, induk: Node3D, pos: Vector3, luas: Vector3, jumlah: int) -> void:
	var g := GPUParticles3D.new()
	g.position = pos
	g.amount = jumlah
	g.lifetime = 0.75
	g.preprocess = 0.8
	g.visibility_aabb = AABB(-luas - Vector3(1, 8, 1), luas * 2.0 + Vector3(2, 9, 2))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = luas
	pm.direction = Vector3(0.06, -1, 0)
	pm.spread = 1.5
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = 9.5
	pm.initial_velocity_max = 11.0
	g.process_material = pm
	var garis := QuadMesh.new()
	garis.size = Vector2(0.012, 0.42)
	var gm := StandardMaterial3D.new()
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(0.62, 0.70, 0.82, 0.22)
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	gm.roughness = 0.2
	gm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA    # tetes di depan mata tidak jadi batang putih
	gm.distance_fade_min_distance = 0.8
	gm.distance_fade_max_distance = 2.5
	garis.material = gm
	g.draw_pass_1 = garis
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	induk.add_child(g)
	_hujan[area] = g


func _isi_halaman() -> void:
	var p := _ruang("atas", "h")
	# Sisi danau: tembok pembatas setinggi dada dan pagar besi.
	p.tembok("S", 16.0).b(0, 0, 0.0, 32.0, 0.95, 0.28, P.SEMEN)
	p.b(0, 0.95, 0.0, 32.2, 0.08, 0.36, P.SEMEN * 1.15)
	for i in 17:
		p.b(-16.0 + i * 2.0, 1.03, 0.0, 0.05, 0.55, 0.05, P.BESI, "logam")
	for y: float in [1.28, 1.55]:
		p.b(0, y, 0.0, 32.0, 0.035, 0.035, P.BESI, "logam")
	# Sisi barat: gerbang ke jalan desa.
	p.di(-7.0, 3.0, 0, -0.06).b(0, 0, 0, 14.0, 0.05, 7.0, P.SEMEN * 0.6)
	for s: float in [1.0, 5.0]:
		p.tembok("B", s).b(0, 0, -0.04, 2.0, 2.5, 0.24, Color("7a7468"), "bata")
		p.b(0, 2.5, -0.04, 2.1, 0.08, 0.32, P.SEMEN)
	p.di(0.0, 3.0, 90, 2.55).b(0, 0, 0, 2.6, 0.5, 0.1, Color("2f4a5a"))
	p.tulis("PLTA KEDUNG WENGI", 0, 0.25, 0.06, 0.2, Color("d8d2b0"))
	# Dinding utara di ujung timur, dan muka gedung di atas jendela.
	p.di(30.0, 0.0).b(0, 0, -0.02, 4.0, 2.8, 0.2, P.SEMEN * 0.8, "bata")
	p.di(15.0, 0.025, 0, 2.8).b(0, 0, 0, 34.4, 1.1, 0.15, P.SEMEN * 0.75)    # tidak menjorok ke dalam: alasnya sebidang plafon
	p.di(18.0, -10.0, 0, 2.95).b(0, 0, 0, 36.6, 0.25, 20.6, P.SEMEN * 0.5)
	p.di(34.0, 3.0, 0, 2.85).b(0, 0, 0, 4.4, 0.2, 6.4, P.SEMEN * 0.5)
	p.di(23.0, 0.1, 0, 2.5).b(0, 0, 0.5, 3.2, 0.1, 1.1, P.SEMEN * 0.8)
	for x: float in [6.0, 14.0, 27.0]:
		p.di(x, 5.4).c(0, 0, 0, 0.07, 0.05, 4.6, 7, P.BESI, "logam")
		p.b(0, 4.5, -0.45, 0.07, 0.06, 1.0, P.BESI, "logam")
		p.b(0, 4.42, -0.95, 0.24, 0.08, 0.34, P.BESI, "logam")
		p.pad(0, 0, 0.16, 0.16, 2.5)
	p.di(17.4, 0.9, 90).drum(Color("5a3a2a"))
	p.di(18.1, 0.6, 90).drum(Color("3a4a5a"))
	p.di(8.6, 0.5).bangku(1.6)
	p.di(10.6, 5.3, 200).kardus(0.6)
	p.di(2.6, 0.7, 20).ban()
	p.tembok("S", 20.0, 1.05).tulis("DILARANG MEMANCING", 0, -0.45, 0.16, 0.16, Color("c8c0a0"))
	for i in 14:
		p.di(1.5 + i * 2.2, p.r.randf_range(1.2, 4.8)).noda(0, 0, p.r.randf_range(0.5, 1.0), Color("0a0e14"))
	# Telapak kaki basah menuju pintu depan. Tidak ada yang kembali ke danau.
	for i in 9:
		p.di(22.6 + (i % 2) * 0.35 + i * 0.05, 5.4 - i * 0.5).b(0, 0.004, 0, 0.1, 0.004, 0.24, Color("05080a"), "basah")
	# Danau dan bukit: hanya siluet.
	p.di(16.0, 40.0, 0, -1.9).b(0, 0, 0, 160.0, 0.05, 68.0, Color("0c1420"), "basah")
	for e: Array in [[-30.0, 62.0, 40.0, 9.0], [0.0, 70.0, 46.0, 12.0], [34.0, 66.0, 40.0, 8.0], [58.0, 60.0, 36.0, 11.0]]:
		p.di(e[0], e[1], 0, -2.0).g(0, 0, 0, Vector3(e[2] * 0.5, e[3], 9.0), Color("0a0e12"), "kering", 0.25, 2)
	p.di(12.0, 3.0).titik(0, 0, 0)
	p.di(26.0, 2.0).titik(0, 0, 0)
	p.di(4.4, 4.4).titik(0, 0, 0)
	var n := _selesai(p)
	for x: float in [6.0, 27.0]:
		var jalan := SpotLight3D.new()
		jalan.position = Vector3(x, 4.35, 4.4)
		jalan.rotation.x = deg_to_rad(-80)
		jalan.light_color = Color(1.0, 0.66, 0.32)
		jalan.spot_range = 9.0
		jalan.spot_angle = 50.0
		jalan.distance_fade_enabled = true
		jalan.distance_fade_begin = 24.0
		n.add_child(jalan)
		var mat: StandardMaterial3D = MB.mat("nyala").duplicate()
		var bola := MB.new(1)
		bola.box(Transform3D(Basis.IDENTITY, Vector3(x, 4.41, 4.45)), Vector3(0.18, 0.02, 0.26), Color.WHITE)
		bola.node(n, mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_daftar_lampu("atas", jalan, mat, jalan.light_color, 3.6, 1 if x > 20.0 else 0)

	_bulan = SpotLight3D.new()
	_bulan.position = Vector3(20.0, 19.0, 27.0)
	n.add_child(_bulan)
	_bulan.look_at(n.global_transform * Vector3(15.0, 0, 1.0))
	_bulan.spot_range = 46.0
	_bulan.spot_angle = 34.0
	_bulan.spot_attenuation = 0.4

	_kilat = SpotLight3D.new()
	_kilat.position = Vector3(8.0, 7.0, 24.0)
	n.add_child(_kilat)
	_kilat.look_at(n.global_transform * Vector3(12.0, 0.6, -4.0))
	_kilat.light_color = Color(0.72, 0.82, 1.0)
	_kilat.spot_range = 46.0
	_kilat.spot_angle = 44.0
	_kilat.spot_attenuation = 0.3
	_kilat.visible = false
	# Dua cahaya ini berbayang di kualitas apa pun: tanpa itu sinarnya menembus tembok.
	_bulan.shadow_enabled = true
	_kilat.shadow_enabled = true
	_atur_fajar(0.0)
	# Berhenti sebelum x=32: di sana pos jaga, yang beratap.
	_hujankan("atas", n, Vector3(15.2, 7.5, 4.2), Vector3(16.2, 0.6, 4.0), 1430)

	# Pos jaga.
	p = _ruang("atas", "s")
	p.tembok("T", 1.6).lemari_pistol()
	p.tembok("T", 1.6, 1.95).b(0, 0, 0.06, 0.3, 0.1, 0.1, Color("20302a"))    # lampu daruratnya beraki sendiri
	p.b(0, 0.02, 0.112, 0.24, 0.06, 0.004, Color(1.0, 0.72, 0.42), "nyala")
	p.tembok("U", 1.2).meja(1.4, 0.6)
	p.tembok("U", 0.9, 0.74).radio()
	p.tembok("U", 1.3, 0.74).kertas("jaga", false)
	p.di(1.2, 1.3, 190).kursi(Color("3a3a3a"))
	p.tembok("S", 1.0).kasur(Color("6a6a5a"), Color("4a5a4a"))
	p.tembok("T", 4.2, 1.7).gantungan([Color("3a4a3a"), Color("8a8a30")])
	p.tembok("S", 3.2).galon(false)
	p.di(2.6, 4.2).titik(0, 0, 0)
	n = _selesai(p)
	_cahaya(n, Vector3(3.4, 1.9, 1.6), Color(1.0, 0.72, 0.42), 0.5, 2.6)


# ------------------------------------------------------------------ isi GALERI

func _isi_galeri() -> void:
	# Aula turbin: dua unit besar untuk dikelilingi, engkolnya di ujung barat.
	var p := _ruang("galeri", "t")
	p.di(5.4, 5.0).turbin("1")
	p.di(12.2, 5.0).turbin("2")
	p.tembok("B", 5.0).tuas("ENGKOL SARINGAN\nPUTAR SAMPAI PENUH", "engkol", Color("c0a030"))
	p.tembok("U", 8.8).tuas("PINTU AIR", "pintu_air")
	p.tembok("U", 1.4).lemari(3, Color("4a5a5a"), true)
	p.tembok("S", 13.0).lemari(4, Color("4a5a5a"), true)
	p.tembok("U", 14.6).rak(1.8, 1.7, 3, P.BESI, "gudang")
	p.tembok("S", 1.2).drum(Color("5a4a2a"))
	p.tembok("S", 16.4).drum(Color("3a4a4a"))
	for x: float in [5.4, 12.2]:
		p.di(x, 5.0).pipa(Vector3(0, 2.3, 0), Vector3(0, p.h, 0), 0.2, P.KARAT)
	p.di(9.0, 5.0, 0, 3.0).b(0, 0, 0, 0.3, 0.3, 9.8, Color("a08020"), "logam")
	for i in 9:
		p.di(p.r.randf_range(1.0, 17.0), [1.0, 9.0][i % 2]).noda(0, 0, p.r.randf_range(0.4, 1.0), Color("0a1012"))
	for e: Array in [[1.5, 7.0, 15], [3.4, 8.9, 80], [6.4, 9.1, 90]]:
		p.di(e[0], e[1], e[2]).panah_lain("panah_saringan")
	p.di(8.8, 1.0).titik(0, 0, 0)
	p.di(1.2, 8.0).titik(0, 0, 0)
	p.di(17.0, 5.2).titik(0, 0, 0)
	_selesai(p)

	# Ruang kontrol.
	p = _ruang("galeri", "w")
	p.tembok("U", 4.0).konsol(5.0)
	p.tembok("U", 4.05, 1.52).b(0, 0, 0.18, 3.9, 0.03, 0.36, P.BESI, "logam")
	for i in 4:
		p.tembok("U", 2.4 + i * 1.1, 1.55).monitor(0.5, Color(0.3, 0.55, 0.45), i != 1)
	p.di(4.2, 1.7, -10).kursi(Color("3a3a3a"))    # membelakangi panel, menghadap pintu
	p.tembok("T", 2.0).meja(1.2, 0.6)
	p.tembok("T", 2.0, 0.74).radio()
	p.di(7.7, 2.0, -90, 0.74).kertas("saklar", false)
	p.tembok("B", 2.0).lemari_arsip(true)
	p.tembok("B", 2.6).lemari_arsip()
	p.tembok("B", 4.4).tuas("SAKLAR UTAMA", "saklar", Color("d0d0c0"))
	p.tembok("S", 7.4, 1.9).jam_dinding()
	p.tembok("T", 4.4).galon()
	p.di(1.2, 3.4).titik(0, 0, 0)
	var n := _selesai(p)
	var layar := _layar(n, Transform3D(Basis.IDENTITY, Vector3(3.5, 1.78, 0.44)), Vector2(0.41, 0.3), Color(0.55, 0.75, 0.7), 1.0)
	_daftar_lampu("galeri", layar[1], layar[2], Color(0.55, 0.75, 0.7), 1.0, 1)

	# Gudang selam: baju-baju kanvas berjajar, satu gantungan kosong.
	p = _ruang("galeri", "v")
	for i in 5:
		p.tembok("U", 1.2 + i * 1.7).baju_selam(i != 3)
	p.tembok("T", 3.0).lemari(5, Color("4a5a5a"), true)
	p.tembok("B", 2.4).bangku(1.8)
	p.tembok("T", 4.8).rak(1.4, 1.7, 3, P.BESI, "gudang")
	p.tembok("B", 4.6).drum(Color("2a4a5a"))
	p.tembok("S", 7.6, 1.2).kertas("selam", true)
	p.di(4.0, 3.4).noda(0, 0, 1.2, Color("0a1214"))
	p.di(5.0, 4.6, 0).panah()
	p.di(7.0, 3.4).titik(0, 0, 0)
	_selesai(p)

	# Arsip.
	p = _ruang("galeri", "x")
	for z: float in [1.2, 3.0]:
		p.di(5.6, z).rak(3.6, 2.0, 4, P.BESI)
	for i in 5:
		p.tembok("U", 0.6 + i * 0.5).lemari_arsip(i == 3)
	p.tembok("B", 4.2).meja(1.2, 0.6)
	p.di(0.22, 4.2, 90, 0.74).lilin()
	p.tembok("B", 4.6, 0.74).kertas("ralat", false)
	p.di(2.8, 5.0).titik(0, 0, 0)
	p.di(6.6, 5.2).titik(0, 0, 0)
	n = _selesai(p)
	_cahaya(n, Vector3(0.6, 1.2, 4.2), Color(1.0, 0.66, 0.34), 1.0, 5.5, true)

	# Lift yang jatuh.
	p = _ruang("galeri", "e")
	p.tembok("U", 3.0).lift(2.6, 1.8, "lift_galeri")
	for i in 7:
		p.di(p.r.randf_range(1.0, 5.0), p.r.randf_range(2.2, 4.4)).b(0, 0, 0, p.r.randf_range(0.2, 0.6), 0.06, 0.2, P.SEMEN, "basah", 1.0, Vector3(0.1, p.r.randf() * 3.0, 0.1))
	p.di(3.0, 2.8).noda(0, 0, 1.4, Color("0a1012"))
	p.tembok("T", 4.6).lemari(7, Color("4a5a5a"), true)
	p.di(1.2, 4.4).titik(0, 0, 0)
	n = _selesai(p)
	_gerbang(n, Transform3D(Basis.IDENTITY, Vector3(3.0, 0, 1.86)), 2.48)

	# Sumur pipa: jalan turun ke lembah lama.
	p = _ruang("galeri", "f")
	p.tembok("T", 3.0).lubang("lubang", Vector2(0.75, 0.98), Color(0, 0, 0, 0))
	for i in 5:
		p.di(0.0, 0.7 + i * 0.35, 0, 2.6 + (i % 2) * 0.25).pipa(Vector3(0.08, 0, 0), Vector3(11.92, 0, 0), 0.07 + 0.03 * (i % 3))
	for i in 4:
		p.tembok("U", 1.5 + i * 2.4).c(0, 0, 0.2, 0.14, 0.14, p.h, 9, P.KARAT, "logam")
		p.pad(0, 0.2, 0.3, 0.3, 2.0)
	p.tembok("T", 5.0, 1.0).akar(8, 1.6, 1.0)
	p.tembok("T", 1.0, 1.4).akar(8, 1.6, 1.0)
	p.tembok("S", 10.4, 1.0).akar(7, 1.5, 1.0)
	p.tembok("U", 11.0, 1.2).akar(7, 1.5, 1.0)
	p.tembok("S", 3.0).rak(1.8, 1.7, 3, P.BESI, "gudang")
	for i in 8:
		p.di(p.r.randf_range(4.0, 11.0), p.r.randf_range(1.0, 5.0)).noda(0, 0, p.r.randf_range(0.4, 1.0), P.LUMPUR)
	p.di(6.0, 4.6).titik(0, 0, 0)
	p.di(2.4, 3.0).titik(0, 0, 0)
	n = _selesai(p)
	_cahaya(n, Vector3(10.6, 1.2, 3.0), Color(0.35, 0.62, 0.55), 0.7, 4.0)

	# Saringan: semua yang hanyut berakhir di sini.
	p = _ruang("galeri", "q")
	p.tembok("S", 8.0).b(0, 0, 0.004, 15.7, p.h, 0.006, Color(0.004, 0.005, 0.006), "nyala")    # di balik kisi hanya gelap
	p.tembok("S", 8.0).tumpukan_saringan(13.0)
	p.peti_hanyut()
	var di_peti := p.t
	p.pakai("rongsok", 0, 0.7, 0.6, Vector3(4.0, 1.3, 1.4))
	for i in 40:
		p.b(-7.8 + i * 0.4, 0, 0.0, 0.05, p.h, 0.06, P.KARAT, "logam")
	p.tembok("B", 1.2).drum(Color("3a4a4a"))
	p.tembok("T", 1.2, 1.2).kertas("saringan", true)
	p.di(8.0, 2.4).noda(0, 0, 1.6, Color("0a1214"))
	p.di(13.4, 1.6).titik(0, 0, 0)
	_selesai(p)
	var sg := Senjata.model(2)
	sg.transform = di_peti * Transform3D(Basis.from_euler(Vector3(0, PI / 2 + 0.12, PI / 2)), Vector3(0.3, 0.415, 0.54))
	_lepas.rongsok[0].add_child(sg)

	# Lorong-lorong galeri.
	p = _ruang("galeri", "n")
	for e: Array in [[0.0, 7.6, 40.0], [0.0, 11.6, 20.0], [0.0, 19.6, 20.0], [18.0, 15.6, 22.0]]:
		p.di(e[0], e[1], 0, 2.9).pipa(Vector3(0.08, 0, 0), Vector3(e[2] - 0.08, 0, 0), 0.09)
		p.pipa(Vector3(0.08, -0.24, 0.1), Vector3(e[2] - 0.08, -0.24, 0.1), 0.05, P.BESI)
	for e: Array in [[33.0, 7.0, -90], [29.4, 7.0, -90], [24.0, 7.0, -90], [19.0, 7.0, 180], [19.0, 4.0, -90]]:
		p.di(e[0], e[1], e[2]).panah()
	for e: Array in [[9.0, 10.9, 0], [9.0, 14.0, 0], [9.0, 17.0, 0], [7.7, 19.1, -60]]:
		p.di(e[0], e[1], e[2]).panah_lain("panah_saringan")
	for e: Array in [[18.08, 5.4, 90, "AULA TURBIN", 1.1], [18.08, 13.0, 90, "ARSIP", 0.7], [28.08, 9.0, 90, "DUGA 1", 0.7], [38.0, 6.08, 0, "GUDANG SELAM", 1.2]]:
		p.di(e[0], e[1], e[2], 2.5).tanda(e[3], e[4])
	p.di(7.0, 19.92, 180, 2.2).tanda("SARINGAN", 0.9)
	p.di(19.92, 3.0, -90, 2.5).tanda("KONTROL", 0.8)
	p.di(29.92, 9.0, -90, 2.5).tanda("DUGA 2", 0.7)
	p.di(33.92, 17.0, -90, 2.5).tanda("DUGA 3", 0.7)
	p.di(39.7, 13.0, -90).drum(Color("3a4a4a"))
	p.di(0.4, 13.0, 90).drum(Color("5a4a2a"))
	p.di(19.7, 23.0, -90).kardus(0.6)
	p.di(39.7, 22.9, -90).kardus(0.5)
	for i in 26:
		var titik := Vector2(p.r.randf_range(0.5, 39.5), [1.0 + 6.0, 11.0, 19.0, 15.0, 23.0][i % 5])
		if room_at(AREA.galeri.o + Vector3(titik.x, 0, titik.y)) == "galeri:n":
			p.di(titik.x, titik.y).noda(0, 0, p.r.randf_range(0.5, 1.1), Color("0a1012"))
	for e: Vector2 in [Vector2(37, 7.2), Vector2(9, 11.2), Vector2(1, 17), Vector2(25, 23), Vector2(37, 23), Vector2(29, 9)]:
		p.di(e.x, e.y).titik(0, 0, 0)
	_selesai(p)


func _isi_duga() -> void:
	var p := _ruang("galeri", "r")
	p.tembok("S", 4.0).papan_duga("duga1", "1")
	for i in 4:
		p.tembok("B", 1.0 + i * 1.3).c(0, 0, 0.24, 0.16, 0.16, p.h, 9, P.KARAT, "logam")
		p.pad(0, 0.24, 0.34, 0.34, 2.0)
	p.tembok("T", 3.0).lemari(6, Color("4a5a5a"), true)
	p.tembok("T", 4.8).rak(1.4, 1.7, 3, P.BESI, "gudang")
	p.di(2.4, 3.2).titik(0, 0, 0)
	p.di(4.0, 4.6).noda(0, 0, 1.0, Color("0a1214"))
	_selesai(p)
	p = _ruang("galeri", "u")
	p.tembok("B", 3.0).papan_duga("duga2", "2")
	p.tembok("T", 2.0).lemari(8, Color("4a5a5a"), true)
	p.tembok("T", 4.0).drum(Color("4a3a2a"))
	p.di(5.0, 3.4).noda(0, 0, 1.0, Color("0a1214"))
	p.di(6.4, 5.0).titik(0, 0, 0)
	_selesai(p)
	p = _ruang("galeri", "y")
	p.tembok("T", 3.0).papan_duga("duga3", "3")
	p.tembok("U", 4.0).rak(2.2, 1.7, 3, P.BESI, "gudang")
	p.tembok("S", 4.4).lemari(9, Color("4a5a5a"), true)
	p.di(2.8, 3.4).noda(0, 0, 1.2, Color("0a1214"))
	p.di(1.2, 4.8).titik(0, 0, 0)
	_selesai(p)


# ------------------------------------------------------------------ isi DASAR

func _isi_dasar() -> void:
	var h: float = AREA.dasar.h
	# Jalan desa: rumah-rumah yang tenggelam semalam lebih cepat dari janji.
	var p := _ruang("dasar", "q")
	var cat_ := [Color("5a6a5a"), Color("6a5a4a"), Color("4a5a6a"), Color("6a6250")]
	p.di(0.3, 5.6, 90).muka_rumah(cat_[0], true)
	p.di(3.7, 6.0, -90).muka_rumah(cat_[1])
	p.di(5.8, 0.3).muka_rumah(cat_[2])
	p.di(5.8, 3.7, 180).muka_rumah(cat_[3], true)
	p.di(4.2, 15.7, 180).muka_rumah(cat_[1], true)
	p.di(5.4, 12.6).sumur()
	p.di(2.0, 9.4).gapura("DESA KEDUNG WENGI", 3.3)
	for e: Array in [[0.7, 8.2, 0], [3.2, 3.6, 0], [9.6, 0.8, 0], [0.3, 12.6, 0]]:
		p.di(e[0], e[1], e[2]).tiang_teplok(e[1] < 13.0)
	p.di(0.9, 2.6, 100).sandal(Color("b8962a"))
	p.di(2.6, 7.6, 70).sandal(Color("8a3a3a"))
	p.di(8.0, 2.6, 80).sandal(Color("3a5a8a"))
	p.di(1.0, 14.0).kursi(P.KAYU_TUA, true)
	p.di(7.4, 14.0, 40).kardus(0.5)
	p.di(7.3, 10.5, -80).lemari_plastik(Color("4a5a6a"))
	for i in 22:
		p.di(p.r.randf_range(0.4, 3.6) if i % 2 else p.r.randf_range(4.4, 11.6), p.r.randf_range(4.0, 15.0) if i % 2 else p.r.randf_range(0.4, 3.6), p.r.randf() * 360).g(0, 0.02, 0, Vector3(p.r.randf_range(0.25, 0.6), 0.1, p.r.randf_range(0.25, 0.6)), Color("9a9080"), "lumpur", 0.3)
	p.di(2.0, 4.6).titik(0, 0, 0)
	p.di(5.0, 10.8).titik(0, 0, 0)
	p.di(9.6, 2.6).titik(0, 0, 0)
	var n := _selesai(p)
	for e: Array in [[1.04, 8.2], [3.54, 3.6], [9.94, 0.8], [0.64, 12.6]]:
		_cahaya(n, Vector3(e[0], 1.95, e[1]), Color(1.0, 0.68, 0.36), 1.5, 6.5, true)

	# Alun-alun: tengahnya milik Simpul, empat sudutnya tiang lampu sorot (Boss.SUDUT).
	p = _ruang("dasar", "o")
	for e: Array in [[0.4, 2.4, 90, 2], [15.6, 3.4, -90, 0], [15.6, 8.0, -90, 3], [15.6, 12.6, -90, 1], [3.6, 15.6, 180, 3], [8.0, 15.6, 180, 0], [12.4, 15.6, 180, 2], [0.4, 13.0, 90, 1]]:
		p.di(e[0], e[1], e[2]).muka_rumah(cat_[e[3]], p.r.randf() < 0.4, 3.2)
	for i in 26:
		var a := TAU * i / 26.0 + p.r.randf_range(-0.1, 0.1)
		p.di(clampf(8.0 + cos(a) * 9.5, 0.6, 15.4), clampf(8.0 + sin(a) * 9.5, 0.6, 15.4), p.r.randf() * 360).g(0, 0.02, 0, Vector3(p.r.randf_range(0.3, 0.7), 0.14, p.r.randf_range(0.3, 0.7)), Color("9a9080"), "lumpur", 0.3)
	p.di(8.0, 8.0)
	for i in 14:
		var a := TAU * i / 14.0
		p.juntai(Vector3(cos(a) * 1.2, h + 0.1, sin(a) * 1.2), Vector3(cos(a) * 7.6, h - 1.0, sin(a) * 7.6), p.r.randf_range(-0.2, 0.7), 0.07, P.KAYU_TUA * p.r.randf_range(0.7, 1.2), "kering", 7, 5)
	for i in 9:
		var a := TAU * i / 9.0 + 0.3
		p.s([Vector3(cos(a) * 2.2, 0.0, sin(a) * 2.2), Vector3(cos(a + 0.2) * 3.8, 0.04, sin(a + 0.2) * 3.8), Vector3(cos(a) * 5.6, 0.02, sin(a) * 5.6), Vector3(cos(a + 0.1) * 7.4, 0.08, sin(a + 0.1) * 7.4)], 0.09, P.KAYU_TUA, "kering", 6, 0.03)
	for e: Vector2 in [Vector2(1.6, 5.0), Vector2(13.4, 5.2), Vector2(10.2, 14.4), Vector2(2.0, 10.6)]:
		p.di(e.x, e.y).titik(0, 0, 0)
	_selesai(p)

	# Balai desa. Isinya lewat set_bodies.
	p = _ruang("dasar", "u")
	for x: float in [0.35, 4.0, 8.0, 11.65]:
		for z: float in [0.35, 7.6]:
			p.di(x, z).b(0, 0, 0, 0.18, h, 0.18, P.KAYU_TUA, "kayu")
	p.di(6.0, 0.4, 0, 2.5).b(0, 0, 0, 3.84, 0.5, 0.06, Color("2f4a3a"))
	p.tulis("BALAI DESA", 0, 0.25, 0.04, 0.3, Color("d8c88a"))
	# Dinding lumpurnya tidak rata, jadi daftarnya ditempel di papan berkaki.
	p.di(6.0, 0.35, 0, 1.3).kertas("daftar", true, 0.5, 0.7)
	p.b(0, -0.1, -0.02, 0.8, 0.95, 0.04, P.KAYU, "kayu")
	for x: float in [-0.37, 0.37]:
		p.b(x, -1.35, -0.02, 0.06, 2.2, 0.05, P.KAYU_TUA, "kayu")
	p.di(4.2, 4.2).tiang_teplok()
	p.tembok("T", 4.2).lubang("lubang_balik", Vector2(0.45, 1.0), Color(0.42, 0.66, 0.95))
	p.di(1.0, 4.2).titik(0, 0, 0)
	n = _selesai(p)
	_cahaya(n, Vector3(4.54, 2.0, 4.2), Color(1.0, 0.7, 0.4), 1.7, 8.0, true)
	var biru := SpotLight3D.new()
	biru.position = Vector3(11.75, 1.3, 4.2)
	biru.rotation.y = PI / 2
	biru.light_color = Color(0.5, 0.72, 1.0)
	biru.light_energy = 1.6
	biru.spot_range = 7.0
	biru.spot_angle = 48.0
	n.add_child(biru)


## Tikar berjajar di balai desa: `list` berisi {label, isi}. isi = "" tikar kosong, "kain" tubuh tertutup kain,
## "jas" jas hujan kuning yang dilipat.
func set_bodies(list: Array) -> void:
	if _tubuh:
		_tubuh.queue_free()
		_tubuh = null
	if Net.dedicated or list.is_empty():
		return
	_tubuh = Node3D.new()
	get_node("Dasar/Isi_u").add_child(_tubuh)
	var slot := []
	for x in 12:
		for z: float in [1.28, 3.02, 5.3, 7.04]:
			# Bolong di depan pintu masuk, supaya orang pertama tidak menginjak siapa pun.
			if z > 5.0 and x in [4, 5]:
				continue
			# Empat tikar di tiap petak antara dua tiang.
			slot.append(Vector2([2.17, 6.0, 9.83][x / 4] + (x % 4 - 1.5) * 0.86, z))
	slot.append(Vector2(4.71, 5.3))    # pemain keempat; jalur masuknya masih kosong di depan pintu
	var p := Perabot.new(0, 0, 0, 12)
	for i in mini(list.size(), slot.size()):
		var e: Vector2 = slot[i]
		var utara := e.y < 4.0
		# Tikar rebah mengikuti miringnya lumpur; kalau tidak, sebelah ujungnya melayang dan ujung lain tenggelam.
		var at := _tubuh.global_transform * Vector3(e.x, 0, e.y)
		var u := Vector3(0.35, 0, 0)
		var v := Vector3(0, 0, 0.75)
		var tegak := Vector3((_lumpur(at - u) - _lumpur(at + u)) / 0.7, 1, (_lumpur(at - v) - _lumpur(at + v)) / 1.5).normalized()
		p.di(e.x, e.y, 0.0 if utara else 180.0, maxf(_lumpur(at), (_lumpur(at - v) + _lumpur(at + v)) * 0.5) - 0.016)
		p.t.basis = Basis(Quaternion(Vector3.UP, tegak)) * p.t.basis
		p.tikar([Color("7a6a42"), Color("6a5a3a"), Color("7a7050")][i % 3], list[i].label)
		match list[i].isi:
			"kain":
				var kain: Color = [Color("6a5038"), Color("4a4a5a"), Color("5a3a3a"), Color("4a5a4a"), Color("7a7264")][(i * 7) % 5]
				var k := p.r.randf_range(0.82, 1.05)
				p.g(0, 0.12, -0.62, Vector3(0.13, 0.14, 0.15) * k, kain, "kering", 0.05)
				p.g(0, 0.12, -0.12, Vector3(0.24, 0.15, 0.44) * k, kain, "kering", 0.08)
				p.g(0, 0.1, 0.42, Vector3(0.17, 0.11, 0.42) * k, kain * 0.95, "kering", 0.08)
				p.g(0, 0.14, 0.8 * k, Vector3(0.12, 0.12, 0.09), kain * 0.95, "kering", 0.05)
				p.noda(0, 0.1, 0.28, Color("0c1012"), 0.035)
			"jas":
				p.b(0, 0.04, -0.1, 0.4, 0.09, 0.34, Color("b8a020"), "basah", 0.92)
				p.b(0, 0.13, -0.1, 0.3, 0.03, 0.12, Color("a08a18"), "basah")
	p.pasang(_tubuh)


# ------------------------------------------------------------------ isi ATAP

func _isi_atap() -> void:
	var p := _ruang("atap", "z")
	# Bubungan rata tempat berdiri; dua sisi genteng miring masuk ke air.
	for s: float in [-1.0, 1.0]:
		p.di(5.0, 3.0 + s * 4.6, 0, -1.3).b(0, 0, 0, 10.6, 0.16, 4.2, Color("9a8a80"), "genteng", 1.0, Vector3(s * 0.62, 0, 0))
	p.di(5.0, 3.0, 0, -2.6).b(0, 0, 0, 10.2, 2.55, 5.8, Color("6a5a4a"), "kayu")
	p.di(2.0, 2.0).b(0, 0, 0, 0.5, 1.1, 0.5, Color("7a5a4a"), "bata")
	p.pad(0, 0, 0.5, 0.5, 1.1)
	for e: Array in [[-14.0, -6.0, 20], [17.0, -9.0, -30], [24.0, 5.0, 70], [-9.0, 14.0, 110], [8.0, 18.0, 10]]:
		p.di(e[0], e[1], e[2], -1.7).b(0, 0, 0, 7.0, 0.8, 4.4, Color("7a6a60"), "genteng", 0.25)
	for i in 8:
		p.di(p.r.randf_range(-12.0, 22.0), p.r.randf_range(-12.0, 16.0), p.r.randf() * 360, -2.0).c(0, 0, 0, 0.12, 0.05, 6.0, 6, Color("1a1a16"))
	# Bendungan di hulu. Satu jendelanya menyala.
	p.di(5.0, -62.0, 0, -3.0).b(0, 0, 0, 110.0, 27.0, 6.0, Color(0.05, 0.062, 0.088), "nyala", 0.96)    # tidak ada lampu yang sampai ke sana
	p.di(5.0, -60.0, 0, 23.0).b(4.0, 0, 0, 22.0, 5.0, 5.0, Color(0.068, 0.084, 0.115), "nyala")
	var n := _selesai(p)
	_jendela = Node3D.new()
	n.add_child(_jendela)
	var j := MB.new(6)
	j.box(Transform3D(Basis.IDENTITY, Vector3(6.0, 25.6, -57.3)), Vector3(1.5, 1.2, 0.1), Color(1.6, 1.15, 0.55))
	j.node(_jendela, MB.mat("nyala"))
	_air = Node3D.new()
	_air.position.y = -1.9
	n.add_child(_air)
	var a := MB.new(7)
	a.box(Transform3D(Basis.IDENTITY, Vector3(5, -0.05, 0)), Vector3(170, 0.1, 150), Color("101a26"))
	a.node(_air, MB.mat("basah"))
	var bulan := SpotLight3D.new()
	bulan.position = Vector3(16, 16, 14)
	n.add_child(bulan)
	bulan.look_at(n.global_transform * Vector3(4, 0, 0))
	bulan.light_color = Color(0.45, 0.56, 0.85)
	bulan.light_energy = 2.2
	bulan.spot_range = 50.0
	bulan.spot_angle = 48.0
	bulan.spot_attenuation = 0.4
	_hujankan("atap", n, Vector3(5.0, 7.5, 3.0), Vector3(8.0, 0.6, 6.5), 700)


# ------------------------------------------------------------------ penanda

func _tandai() -> void:
	var g: Vector3 = AREA.galeri.o
	var s: Vector3 = AREA.dasar.o
	markers = {
		"spawn_atas": Vector3(3.4, 0, 3.4), "telepon": Vector3(9.6, 0, 7.0), "alat": Vector3(3, 0, 17.4), "rak_senter": Vector3(3, 0, 18.9),
		"tv": Vector3(10.3, 0, 11.4), "kapak": Vector3(21.2, 0, 18.4),
		"depan": Vector3(23, 0, 19.2), "luar": Vector3(23, 0, 21.6), "puncak": Vector3(14, 0, 23), "pos": Vector3(34.4, 0, 22.4), "gerbang": Vector3(1.2, 0, 23),
		"genset": Vector3(31.3, 0, 2.4), "lift_atas": Vector3(31, 0, 9), "ruang_lift": Vector3(31, 0, 11.6), "pulang": Vector3(31, 0, 11.4),
		"solar1": Vector3(26.4, 0, 5.2), "solar2": Vector3(12.8, 0, 18.8), "solar3": Vector3(4.4, 0, 24.4),
		"spawn_galeri": g + Vector3(35, 0, 4.2), "engkol": g + Vector3(1.0, 0, 5), "saringan": g + Vector3(8, 0, 21.6), "selam": g + Vector3(35, 0, 7),
		"palsu": g + Vector3(19, 0, 13), "aula": g + Vector3(17, 0, 1), "darmo": g + Vector3(24.16, 0, 1.94), "kontrol": g + Vector3(23, 0, 4.6),
		"kaset": g + Vector3(27.55, 0.74, 1.6), "buku": g + Vector3(22.4, 0.86, 0.45), "arsip": g + Vector3(13, 0, 17), "lorong": g + Vector3(13, 0, 19),
		"lubang": g + Vector3(30.6, 0, 19), "pintu_air": g + Vector3(8.8, 0, 1.0), "lift_galeri": g + Vector3(5, 0, 15.6), "naik": g + Vector3(29.6, 0, 19),
		"spawn_dasar": s + Vector3(5.4, 0, 25.6), "boss": s + Vector3(22, 0, 16), "balai": s + Vector3(21, 0, 4.2), "tikar": s + Vector3(25.6, 0, 4.2),
		"spawn_atap": Vector3(605.6, 0, 3.6),
		"barisan": [[23.6, 14.4], [21.9, 15.6], [20.4, 14.4], [18.4, 14.2], [19.6, 12.4], [18.4, 10.8], [19.6, 9.2], [18.4, 6.4], [20.6, 7.6], [22.0, 7.65], [24.6, 7.65], [26.2, 6.4],
			[28.4, 13.0], [29.6, 11.2], [28.4, 9.4], [27.0, 15.6]].map(func(e: Array) -> Vector3: return g + Vector3(e[0], 0, e[1])),
	}
