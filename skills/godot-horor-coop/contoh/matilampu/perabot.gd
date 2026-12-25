class_name Perabot
extends RefCounted
## Isi satu ruangan: semua bentuk digabung per jenis material, tabrakan/titik item/teks/interaksi dikumpulkan
## lalu dipasang sekali. Koordinat lokal perabot: punggung di z=0, menghadap +Z, tengah di x=0, alas di y=0.

const KAYU := Color("7a5636")
const KAYU_TUA := Color("4a3222")
const PUTIH := Color("cfcabb")
const BESI := Color("6d7073")
const BAJA := Color("8d9294")
const HITAM := Color("1c1c1e")
const KARAT := Color("6b3a22")
const DARAH := Color("4a0a0a")
const DAGING := Color("d09c94")
const LEMAK := Color("b79a7c")
const TULANG := Color("c9bd9e")
const KARDUS := Color("94734a")
const KERTAS := Color("d8d2bd")
const SEMEN := Color("77756e")
const LUMPUR := Color("3a3226")
const PENDAR := Color(0.30, 0.95, 0.50)    # cat glow-in-the-dark: satu-satunya petunjuk sebelum ada senter

var w: float
var d: float
var h: float
var t := Transform3D.IDENTITY
var solids := []  # [Transform3D pusat, Vector3 ukuran]
var spots := PackedVector3Array()
var acts := []  # [act, Vector3 pusat, Vector3 ukuran, Basis]
var teks_ := []
var bercak := []  # [Transform3D, jari-jari, warna, sel atlas, bahan]
var panah_ := []  # Transform3D; dipisah dari ruangannya karena baru menyala setelah disuruh
var sembunyi := []  # [nomor, lantai depan, lantai dalam, arah keluar]
var lepasan := []  # [nama, Perabot]: bagian yang bisa hilang atau berganti, jadi simpul sendiri di Level
var r := RandomNumberGenerator.new()
var _mb := {}


func _init(w_ := 0.0, d_ := 0.0, h_ := 0.0, seed_ := 1) -> void:
	w = w_
	d = d_
	h = h_
	r.seed = seed_


# ------------------------------------------------------------------ penempatan

func di(x: float, z: float, rot := 0.0, y := 0.0) -> Perabot:
	t = Transform3D(Basis(Vector3.UP, deg_to_rad(rot)), Vector3(x, y, z))
	return self


## Tempel ke dinding: sisi "U" utara, "S" selatan, "B" barat, "T" timur; `s` jarak sepanjang dinding.
func tembok(sisi: String, s: float, y := 0.0) -> Perabot:
	match sisi:
		"U": return di(s, 0.08, 0, y)
		"S": return di(s, d - 0.08, 180, y)
		"B": return di(0.08, s, 90, y)
	return di(w - 0.08, s, -90, y)


## Perabot kedua di tempat yang sama. Level menyalakan dan memadamkannya lewat `nama`.
func lepas(nama: String) -> Perabot:
	var p := Perabot.new(w, d, h, hash(nama))
	p.t = t
	lepasan.append([nama, p])
	return p


func m(jenis: String) -> MB:
	if not _mb.has(jenis):
		_mb[jenis] = MB.new(r.randi())
	return _mb[jenis]


## Kotak: (x,z) pusat, y alas.
func b(x: float, y: float, z: float, wx: float, hy: float, dz: float, col: Color, jenis := "kering", taper := 1.0, rot := Vector3.ZERO) -> void:
	m(jenis).box(t * Transform3D(Basis.from_euler(rot), Vector3(x, y + hy * 0.5, z)), Vector3(wx, hy, dz), col, taper)


func c(x: float, y: float, z: float, r0: float, r1: float, hy: float, sisi: int, col: Color, jenis := "kering", rot := Vector3.ZERO) -> void:
	m(jenis).cyl(t * Transform3D(Basis.from_euler(rot), Vector3(x, y, z)), r0, r1, hy, sisi, col)


func g(x: float, y: float, z: float, jari: Vector3, col: Color, jenis := "basah", amp := 0.18, detail := 1) -> void:
	m(jenis).blob(t * Transform3D(Basis.IDENTITY, Vector3(x, y, z)), jari, col, amp, detail)


func s(pts: Array, jari: float, col: Color, jenis := "kering", sisi := 5, ujung := -1.0) -> void:
	var p := PackedVector3Array()
	var q := PackedFloat32Array()
	for i in pts.size():
		p.append(t * (pts[i] as Vector3))
		q.append(lerpf(jari, ujung if ujung >= 0.0 else jari, float(i) / maxi(pts.size() - 1, 1)))
	m(jenis).tube(p, q, sisi, col)


## Kabel/tali/usus yang melengkung turun di antara dua titik.
func juntai(a: Vector3, e: Vector3, turun: float, jari: float, col: Color, jenis := "kering", ruas := 6, sisi := 4) -> void:
	var pts := []
	for i in ruas + 1:
		var k := float(i) / ruas
		pts.append(a.lerp(e, k) - Vector3(0, sin(k * PI) * turun, 0))
	s(pts, jari, col, jenis, sisi)


func pad(x: float, z: float, wx: float, dz: float, hy: float, y := 0.0) -> void:
	# Kasur dan benda rendah lain tidak menghalangi: pemain tidak bisa melangkah naik dan akan terjebak.
	if y + hy < 0.35:
		return
	solids.append([t * Transform3D(Basis.IDENTITY, Vector3(x, y + hy * 0.5, z)), Vector3(wx, hy, dz)])


func titik(x: float, y: float, z: float) -> void:
	spots.append(t * Vector3(x, y, z))


func pakai(act: String, x: float, y: float, z: float, ukuran: Vector3) -> void:
	acts.append([act, t * Vector3(x, y, z), ukuran, t.basis])


## `nyala` = cat berpendar: tetap terbaca dalam gelap total.
func tulis(isi: String, x: float, y: float, z: float, tinggi: float, col: Color, rot := Vector3.ZERO, lebar := 0.0, nyala := false) -> void:
	teks_.append([isi, t * Transform3D(Basis.from_euler(rot), Vector3(x, y, z)), tinggi, col, lebar, nyala])


func acak(a: Array) -> Variant:
	return a[r.randi() % a.size()]


## Pasang semuanya ke pohon. Mengembalikan node ruang.
func pasang(root: Node3D, badan: StaticBody3D = null) -> void:
	for jenis: String in _mb:
		if _mb[jenis].is_empty():
			continue
		var mi: MeshInstance3D = _mb[jenis].node(root, Level.bahan(jenis))
		if jenis in ["lumpur", "plastik"]:
			# Jaringan lunak: rata-ratakan normal di titik yang sama supaya tidak bersegi seperti kristal.
			var st := SurfaceTool.new()
			st.create_from(mi.mesh, 0)
			st.generate_normals()
			mi.mesh = st.commit()
			mi.mesh.surface_set_material(0, Level.bahan(jenis))
	if not bercak.is_empty():
		var ku := Level.Kulit.new()
		for e: Array in bercak:
			ku.bercak(e[0], e[1], e[2], e[3], e[4])
		ku.pasang(root, "Noda")
	for e: Array in teks_:
		var l := Label3D.new()
		l.text = e[0]
		l.transform = e[1]
		l.font_size = 40
		l.outline_size = 0
		l.pixel_size = e[2] / 40.0
		l.modulate = e[3]
		l.shaded = not e[5]
		l.double_sided = false
		l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		l.visibility_range_end = 18.0
		if e[4] > 0.0:
			l.width = e[4] / l.pixel_size
			l.autowrap_mode = TextServer.AUTOWRAP_WORD
		root.add_child(l)
	if badan:
		for e: Array in solids:
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = e[1]
			cs.shape = box
			badan.add_child(cs)
			cs.global_transform = root.global_transform * (e[0] as Transform3D)
	for e: Array in acts:
		Level.area_pakai(root, e[0], Transform3D(e[3], e[1]), e[2])


# ------------------------------------------------------------------ kamar

func kasur(sprei: Color, selimut: Color, dipan := false) -> void:
	var y := 0.0
	if dipan:
		y = 0.3
		for x: float in [-0.44, 0.44]:
			for z: float in [0.1, 1.86]:
				b(x, 0, z, 0.07, 0.3, 0.07, KAYU_TUA)
		b(0, 0.2, 0.98, 0.98, 0.1, 1.94, KAYU, "kayu")
		b(0, 0.3, 0.03, 0.98, 0.5, 0.05, KAYU, "kayu")
	b(0, y, 0.99, 0.92, 0.17, 1.88, Color("a89a7a"))
	b(0, y + 0.165, 1.0, 0.94, 0.025, 1.84, sprei, "kering", 0.97)
	for i in 3:
		b(r.randf_range(-0.2, 0.2), y + 0.18, r.randf_range(0.6, 1.7), r.randf_range(0.4, 0.7), 0.018, 0.05, sprei * 0.85, "kering", 0.6, Vector3(0, r.randf_range(-0.9, 0.9), 0))
	b(0.03, y + 0.18, 0.28, 0.56, 0.12, 0.34, PUTIH, "kering", 0.78, Vector3(0, 0.12, 0))
	b(-0.1, y + 0.18, 1.45, 0.78, 0.055, 0.72, selimut, "kering", 0.9, Vector3(0, 0.22, 0))
	b(-0.22, y + 0.21, 1.2, 0.5, 0.09, 0.28, selimut * 1.1, "kering", 0.7, Vector3(0.1, -0.3, 0.05))
	c(0.34, y + 0.26, 0.55, 0.085, 0.085, 0.75, 7, sprei.lerp(PUTIH, 0.4), "kering", Vector3(PI / 2, 0.05, 0))
	pad(0, 0.99, 0.96, 1.9, y + 0.2)
	titik(0.0, y + 0.19, 0.85)


## Lemari plastik susun.
func lemari_plastik(col: Color) -> void:
	b(0, 0, 0.21, 0.56, 1.16, 0.4, col * 0.75)
	for i in 5:
		var keluar := 0.09 if i == 3 else 0.0
		b(0, 0.05 + i * 0.22, 0.4 + keluar * 0.5, 0.5, 0.19, 0.04 + keluar, col, "kering", 0.97)
		b(0, 0.13 + i * 0.22, 0.43 + keluar, 0.14, 0.03, 0.03, PUTIH)
		if keluar > 0.0:
			b(0.1, 0.22 + i * 0.22, 0.42, 0.26, 0.05, 0.12, Color("b04a5a"), "kering", 0.7, Vector3(0.3, 0.2, 0))
	pad(0, 0.22, 0.56, 0.42, 1.16)
	titik(0.0, 1.16, 0.2)


## Lemari berongga tempat sembunyi. Pintunya berkisi: dari dalam pemain bisa mengintip keluar.
func lemari(n: int, col := KAYU, besi := false) -> void:
	var lb := 0.8 if besi else 0.92
	var dl := 0.62
	var tg := 1.95
	var j := "logam" if besi else "kayu"
	b(0, 0, 0.02, lb, tg, 0.03, col * 0.7, j)
	for x: float in [-1.0, 1.0]:
		b(x * (lb * 0.5 - 0.015), 0, dl * 0.5, 0.03, tg, dl, col * 0.85, j)
		b(x * (lb * 0.5 - 0.055), 0.05, dl - 0.015, 0.08, tg - 0.08, 0.03, col, j)
		b(x * 0.06, 1.0 if besi else 0.95, dl + 0.012, 0.022, 0.16, 0.025, BAJA, "logam")
	b(0, 0, dl * 0.5, lb, 0.05, dl, col * 0.6, j)
	b(0, tg - 0.03, dl * 0.5, lb + 0.04, 0.05, dl + 0.04, col, j)
	b(0, 0.05, dl - 0.015, lb - 0.18, 0.95, 0.025, col * 0.9, j)
	b(0, 1.81, dl - 0.015, lb - 0.18, 0.1, 0.03, col, j)
	b(0, 0.05, dl - 0.012, 0.035, tg - 0.1, 0.035, col * 0.75, j)
	for i in 11:
		b(0, 1.02 + i * 0.073, dl - 0.015, lb - 0.18, 0.042, 0.01, col * 0.95, j, 1.0, Vector3(0.6, 0, 0))
	for i in 3:
		b(-0.24 + i * 0.1, 0.95, 0.12, 0.06, 0.75, 0.14, Color.from_hsv(r.randf(), 0.3, 0.35) if not besi else Color("a39a86"), "kering", 0.6)
	if besi:
		b(0, 0.7, dl + 0.001, lb - 0.2, 0.07, 0.006, Color("a08020"))
	else:
		b(-0.1, tg + 0.02, 0.28, 0.55, 0.2, 0.36, KARDUS)
	pad(0, dl * 0.5, lb, dl, tg)
	pakai("lemari:%d" % n, 0, 1.0, dl - 0.05, Vector3(lb + 0.04, 1.8, 0.44))
	sembunyi.append([n, t * Vector3(0, 0, dl + 0.46), t * Vector3(0, 0, 0.3), t.basis.z])


func meja(wx := 1.0, dz := 0.5, hy := 0.74, col := KAYU) -> void:
	b(0, hy - 0.035, dz * 0.5, wx, 0.035, dz, col, "kayu")
	for x: float in [-1.0, 1.0]:
		for z: float in [0.05, dz - 0.05]:
			b(x * (wx * 0.5 - 0.05), 0, z, 0.05, hy - 0.035, 0.05, col * 0.7, "kayu")
	b(0, hy - 0.12, 0.04, wx - 0.1, 0.08, 0.02, col * 0.8, "kayu")
	pad(0, dz * 0.5, wx, dz, hy)
	titik(wx * 0.28, hy, dz * 0.55)


func meja_lipat(col: Color) -> void:
	b(0, 0.24, 0.25, 0.62, 0.025, 0.42, col)
	b(0, 0.262, 0.25, 0.5, 0.004, 0.3, col.lerp(Color.WHITE, 0.4))
	for x: float in [-0.25, 0.25]:
		for z: float in [0.09, 0.41]:
			c(x, 0, z, 0.014, 0.014, 0.25, 4, BAJA, "logam")
	pad(0, 0.25, 0.62, 0.42, 0.27)
	titik(0.12, 0.266, 0.25)


func kursi(col: Color, rebah := false) -> void:
	var simpan := t
	if rebah:
		t = t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, -0.03, 0.75))
	else:
		pad(0, 0.24, 0.4, 0.4, 0.88)
	b(0, 0.42, 0.24, 0.42, 0.035, 0.42, col)
	for x: float in [-0.18, 0.18]:
		b(x, 0, 0.42, 0.04, 0.42, 0.04, col * 0.85, "kering", 0.8)
		b(x, 0, 0.05, 0.04, 0.88, 0.04, col * 0.85)
	for i in 3:
		b(0, 0.56 + i * 0.11, 0.045, 0.36, 0.07, 0.025, col)
	t = simpan


func bangku(wx: float, col := KAYU) -> void:
	b(0, 0.4, 0.17, wx, 0.05, 0.32, col, "kayu")
	for x: float in [-1.0, 1.0]:
		b(x * (wx * 0.5 - 0.12), 0, 0.17, 0.06, 0.4, 0.28, col * 0.7, "kayu")
	pad(0, 0.17, wx, 0.34, 0.45)
	titik(wx * 0.25, 0.45, 0.17)


func kipas(col := Color("5b7d86")) -> void:
	c(0, 0, 0.22, 0.19, 0.16, 0.05, 8, col)
	c(0, 0.05, 0.22, 0.018, 0.018, 0.9, 5, BAJA, "logam")
	b(0, 0.92, 0.18, 0.12, 0.14, 0.18, col)
	c(0, 0.99, 0.28, 0.21, 0.21, 0.015, 10, BESI, "logam", Vector3(PI / 2, 0, 0))
	c(0, 0.99, 0.36, 0.05, 0.05, 0.02, 6, col, "kering", Vector3(PI / 2, 0, 0))
	for i in 3:
		var a := TAU * i / 3.0
		b(sin(a) * 0.1, 0.99 + cos(a) * 0.1 - 0.075, 0.33, 0.09, 0.15, 0.01, col.lerp(PUTIH, 0.5), "kering", 0.7, Vector3(0, 0.3, -a))
	for i in 4:
		b(0, 0.985, 0.355, 0.42, 0.008, 0.008, PUTIH, "kering", 1.0, Vector3(0, 0, PI * i / 4.0))


func galon(dispenser := true) -> void:
	var y := 0.0
	if dispenser:
		b(0, 0, 0.17, 0.3, 0.86, 0.32, PUTIH)
		b(0, 0.55, 0.335, 0.24, 0.2, 0.01, HITAM)
		b(-0.06, 0.62, 0.35, 0.03, 0.04, 0.05, Color("a02020"))
		b(0.06, 0.62, 0.35, 0.03, 0.04, 0.05, Color("2040a0"))
		pad(0, 0.17, 0.3, 0.32, 1.2)
		y = 0.86
	c(0, y, 0.17, 0.09, 0.135, 0.06, 8, Color("3f7fa8"))
	c(0, y + 0.06, 0.17, 0.135, 0.135, 0.27, 8, Color("4f93bd"))
	c(0, y + 0.33, 0.17, 0.135, 0.1, 0.05, 8, Color("3f7fa8"))


func rice_cooker() -> void:
	c(0, 0, 0.17, 0.13, 0.15, 0.2, 9, PUTIH)
	c(0, 0.2, 0.17, 0.15, 0.09, 0.06, 9, Color("b8b4a6"))
	c(0, 0.26, 0.17, 0.025, 0.02, 0.03, 5, HITAM)
	b(0, 0.06, 0.32, 0.08, 0.07, 0.03, Color("8c2f2f"))


func mi(n := 4) -> void:
	for i in n:
		b(r.randf_range(-0.02, 0.02), i * 0.032, 0.09, 0.14, 0.03, 0.11, acak([Color("c9a227"), Color("b5432c"), Color("3f8a4a")]), "kering", 0.92, Vector3(0, r.randf_range(-0.3, 0.3), 0))


func mangkuk(isi := Color("7a5a2a")) -> void:
	c(0, 0, 0, 0.035, 0.075, 0.055, 8, PUTIH)
	c(0, 0.05, 0, 0.064, 0.064, 0.008, 8, isi, "basah")


func gelas(col := Color("5e3a22")) -> void:
	c(0, 0, 0, 0.03, 0.036, 0.09, 7, PUTIH)
	c(0, 0.085, 0, 0.03, 0.03, 0.008, 7, col, "basah")


func botol(col: Color, tinggi := 0.24) -> void:
	c(0, 0, 0, 0.035, 0.035, tinggi * 0.65, 6, col, "basah")
	c(0, tinggi * 0.65, 0, 0.035, 0.013, tinggi * 0.2, 6, col, "basah")
	c(0, tinggi * 0.85, 0, 0.015, 0.015, tinggi * 0.12, 5, PUTIH)


func sandal(col: Color) -> void:
	for x: float in [-0.07, 0.07]:
		var a := r.randf_range(-0.35, 0.35)
		b(x, 0, 0.14, 0.09, 0.022, 0.25, col, "kering", 0.92, Vector3(0, a, 0))
		b(x - 0.02, 0.022, 0.1, 0.014, 0.025, 0.11, HITAM, "kering", 1.0, Vector3(0, a + 0.35, 0))
		b(x + 0.02, 0.022, 0.1, 0.014, 0.025, 0.11, HITAM, "kering", 1.0, Vector3(0, a - 0.35, 0))


func kalender(bulan := "AGUSTUS 2026") -> void:
	b(0, 0, 0.008, 0.34, 0.5, 0.012, KERTAS)
	b(0, 0.27, 0.016, 0.3, 0.2, 0.006, Color("35607a"))
	b(0.02, 0.3, 0.02, 0.18, 0.09, 0.004, Color("5a7a45"), "kering", 0.2)
	tulis(bulan, 0, 0.235, 0.022, 0.035, Color("8a1f1f"))
	for y in 4:
		for x in 7:
			b(-0.12 + x * 0.04, 0.04 + y * 0.042, 0.015, 0.022, 0.02, 0.004, Color("8a1f1f") if x == 0 else HITAM)


func poster(judul: String, dasar: Color, tinta: Color, wx := 0.46, hy := 0.62) -> void:
	b(0, 0, 0.006, wx, hy, 0.01, dasar, "kering", 1.0, Vector3(0, 0, r.randf_range(-0.04, 0.04)))
	b(0, hy * 0.3, 0.013, wx * 0.5, hy * 0.42, 0.004, tinta, "kering", 0.45)
	c(0, hy * 0.7, 0.012, wx * 0.13, wx * 0.13, 0.006, 8, tinta.lerp(dasar, 0.3), "kering", Vector3(PI / 2, 0, 0))
	tulis(judul, 0, hy * 0.14, 0.02, 0.06, tinta, Vector3.ZERO, wx)


func palang_p3k() -> void:
	b(0, 0, 0.006, 0.4, 0.5, 0.01, PUTIH)
	b(0, 0.18, 0.014, 0.08, 0.24, 0.006, Color("a02020"))
	b(0, 0.26, 0.014, 0.24, 0.08, 0.0055, Color("a02020"))
	tulis("P3K", 0, 0.09, 0.014, 0.09, Color("a02020"))


func bingkai(wx: float, hy: float, isi: Color, orang := 1) -> void:
	b(0, 0, 0.012, wx, hy, 0.022, KAYU_TUA)
	b(0, 0.025, 0.024, wx - 0.05, hy - 0.05, 0.004, isi)
	var jarak := minf(wx * 0.26, (wx - 0.06) / orang)    # banyak orang tetap muat di dalam bingkai
	for i in orang:
		var x := (i - (orang - 1) * 0.5) * jarak
		b(x, 0.03, 0.028, jarak * 0.77, hy * 0.36, 0.003, Color.from_hsv(r.randf(), 0.4, 0.35), "kering", 0.6)
		c(x, 0.03 + hy * 0.36 + jarak * 0.2, 0.027, jarak * 0.27, jarak * 0.27, 0.004, 7, Color("a5805f"), "kering", Vector3(PI / 2, 0, 0))


func gantungan(warna: Array) -> void:
	b(0, 0, 0.02, 0.2 * warna.size() + 0.1, 0.05, 0.03, KAYU)
	for i in warna.size():
		var x := (i - (warna.size() - 1) * 0.5) * 0.2
		var p := r.randf_range(0.5, 0.75)
		b(x, 0.012, 0.05, 0.025, 0.025, 0.06, KAYU)
		b(x, -p + 0.03, 0.07, 0.24, p, 0.07, warna[i], "kering", 0.45, Vector3(0, 0, r.randf_range(-0.05, 0.05)))
		b(x, -p * 0.45, 0.075, 0.34, 0.16, 0.05, (warna[i] as Color) * 0.88, "kering", 0.7)


func kardus(sz := 0.45, tulisan := "") -> void:
	var a := r.randf_range(-0.15, 0.15)
	b(0, 0, sz * 0.4, sz, sz * 0.72, sz * 0.75, KARDUS, "kering", 1.0, Vector3(0, a, 0))
	b(0, sz * 0.72, sz * 0.4, sz * 0.12, 0.006, sz * 0.76, Color("b59a66"), "kering", 1.0, Vector3(0, a, 0))
	if tulisan != "":
		var muka := sz * 0.375 + 0.004
		tulis(tulisan, sin(a) * muka, sz * 0.36, sz * 0.4 + cos(a) * muka, 0.09, HITAM, Vector3(0, a, 0), sz)
	pad(0, sz * 0.4, sz, sz * 0.8, sz * 0.72)


func buku(n: int, tegak := false) -> void:
	var y := 0.0
	for i in n:
		var col := Color.from_hsv(r.randf(), 0.45, r.randf_range(0.2, 0.5))
		var tb := r.randf_range(0.02, 0.045)
		if tegak:
			b((i - n * 0.5) * 0.042, 0, 0.1, 0.036, r.randf_range(0.17, 0.25), 0.15, col)
		else:
			b(0, y, 0.1, 0.16, tb, 0.21, col, "kering", 1.0, Vector3(0, r.randf_range(-0.4, 0.4), 0))
			y += tb


func rak(wx: float, hy: float, tingkat: int, col := KAYU, isi := "buku") -> void:
	for x: float in [-1.0, 1.0]:
		b(x * (wx * 0.5 - 0.02), 0, 0.16, 0.035, hy, 0.3, col, "kayu")
	for i in tingkat + 1:
		var y := i * (hy - 0.03) / tingkat
		b(0, y, 0.16, wx - 0.04, 0.03, 0.3, col, "kayu")
		if i == tingkat:
			break
		var x := -wx * 0.5 + 0.14
		while x < wx * 0.5 - 0.12:
			var k := r.randf()
			match isi:
				"buku":
					b(x, y + 0.03, 0.15, 0.04, r.randf_range(0.16, 0.26), 0.17, Color.from_hsv(r.randf(), 0.45, 0.35), "kering", 1.0, Vector3(0, 0, 0.0 if k > 0.15 else 0.25))
					x += 0.05 if k > 0.2 else 0.12
				"gudang":
					if k < 0.55:
						b(x + 0.08, y + 0.03, 0.16, r.randf_range(0.14, 0.26), r.randf_range(0.09, 0.22), 0.22, acak([KARDUS, KARDUS * 0.75, KARDUS * 1.1, Color("5a6a7a"), Color("7a3a34"), Color("8a8a7a")]), "kering", 1.0, Vector3(0, r.randf_range(-0.2, 0.2), 0))
					elif k < 0.85:
						c(x + 0.06, y + 0.03, 0.16, 0.08, 0.08, 0.19, 7, acak([BESI, KARAT, Color("395a48")]))
					x += 0.3
				"piring":
					if k < 0.6:
						for j in 4:
							c(x + 0.05, y + 0.03 + j * 0.018, 0.16, 0.06, 0.1, 0.02, 8, PUTIH)
					else:
						c(x + 0.05, y + 0.03, 0.16, 0.09, 0.11, 0.13, 8, BAJA, "logam")
					x += 0.25
	pad(0, 0.16, wx, 0.32, hy)
	titik(0.0, hy, 0.16)


func jendela_palsu(gorden: Color, wx := 1.1) -> void:
	b(0, 0.95, 0.02, wx + 0.12, 1.1, 0.04, KAYU_TUA, "kayu")
	b(0, 1.0, 0.045, wx, 1.0, 0.01, Color("10151a"), "basah")
	for i in 6:
		b((i - 2.5) * wx / 6.0, 1.01, 0.052, wx / 7.0, 0.98, 0.012, gorden * (0.8 + 0.25 * (i % 2)), "kering", 1.0, Vector3(0, 0.25 if i % 2 else -0.25, 0))
	b(0, 1.47, 0.065, wx, 0.03, 0.02, KAYU_TUA)
	b(0, 1.0, 0.065, 0.03, 1.0, 0.02, KAYU_TUA)


func cermin(wx := 0.4, hy := 0.6, retak := false) -> void:
	b(0, 0, 0.012, wx, hy, 0.02, KAYU_TUA)
	b(0, 0.03, 0.024, wx - 0.06, hy - 0.06, 0.004, Color("2a3638"), "basah")
	if retak:
		for i in 6:
			b(0.03, hy * 0.55, 0.028, 0.006, hy * 0.3, 0.002, BAJA, "kering", 0.3, Vector3(0, 0, i * 1.1))


func laptop() -> void:
	b(0, 0, 0.13, 0.33, 0.018, 0.23, HITAM)
	b(0, 0.015, 0.01, 0.33, 0.22, 0.012, HITAM, "kering", 1.0, Vector3(-0.25, 0, 0))
	b(0, 0.019, 0.12, 0.28, 0.004, 0.1, BESI)


func koper(col: Color) -> void:
	pad(0, 0.12, 0.46, 0.22, 0.62)
	b(0, 0, 0.12, 0.46, 0.62, 0.22, col, "kering", 0.96)
	for x: float in [-0.13, 0.13]:
		b(x, 0, 0.12, 0.03, 0.63, 0.235, col * 0.6)
	b(0, 0.62, 0.1, 0.14, 0.05, 0.03, HITAM)


func lilin(api := true) -> void:
	c(0, 0, 0, 0.05, 0.055, 0.015, 7, PUTIH)
	c(0, 0.015, 0, 0.018, 0.016, 0.09, 6, Color("d8cba0"))
	if api:
		c(0, 0.11, 0, 0.012, 0.0, 0.04, 5, Color(1.0, 0.72, 0.25), "nyala")
	else:
		c(0, 0.105, 0, 0.002, 0.002, 0.014, 4, HITAM)


## Genangan/percikan rata di permukaan mendatar, digambar dari atlas darah.png.
func noda(x: float, z: float, jari: float, col := DARAH, y := 0.0) -> void:
	for i in 2:
		var pusat := Vector3(x + r.randf_range(-0.3, 0.3) * jari, y + 0.005 + bercak.size() % 7 * 0.0006, z + r.randf_range(-0.3, 0.3) * jari)
		bercak.append([t * Transform3D(Basis(Vector3.UP, r.randf() * TAU), pusat), jari * (1.5 - i * 0.3), col * r.randf_range(0.8, 1.15), 2 if i == 0 else r.randi() % 2, "noda_kering" if col == LUMPUR else "darah"])


# ------------------------------------------------------------------ ruang bersama mess

func tv() -> void:
	b(0, 0, 0.25, 1.3, 0.45, 0.45, KAYU, "kayu")
	for x: float in [-0.32, 0.32]:
		b(x, 0.05, 0.48, 0.55, 0.34, 0.02, KAYU_TUA, "kayu")
	b(0, 0.45, 0.25, 0.72, 0.56, 0.42, HITAM)
	b(0, 0.5, 0.06, 0.45, 0.4, 0.1, HITAM)
	b(0.3, 0.54, 0.465, 0.07, 0.36, 0.01, BESI)
	b(-0.04, 0.54, 0.463, 0.56, 0.4, 0.004, Color("10181a"), "basah")
	juntai(Vector3(-0.1, 1.0, 0.2), Vector3(-0.35, 1.35, 0.1), -0.02, 0.006, BAJA, "logam", 2)
	juntai(Vector3(0.1, 1.0, 0.2), Vector3(0.35, 1.35, 0.1), -0.02, 0.006, BAJA, "logam", 2)
	pad(0, 0.25, 1.3, 0.47, 0.45)
	pad(0, 0.25, 0.72, 0.42, 1.0)
	titik(0.52, 0.45, 0.3)


func sofa(wx: float, col: Color, sobek := true) -> void:
	b(0, 0.1, 0.4, wx, 0.3, 0.72, col * 0.8)
	b(0, 0.3, 0.13, wx, 0.55, 0.22, col, "kering", 0.95, Vector3(-0.12, 0, 0))
	var n := roundi(wx / 0.65)
	for i in n:
		b((i - (n - 1) * 0.5) * (wx - 0.3) / n, 0.38, 0.47, (wx - 0.34) / n, 0.13, 0.56, col, "kering", 0.93)
	for x: float in [-1.0, 1.0]:
		b(x * (wx * 0.5 - 0.08), 0.1, 0.42, 0.17, 0.5, 0.74, col * 0.92, "kering", 0.92)
		b(x * (wx * 0.5 - 0.1), 0, 0.7, 0.06, 0.1, 0.06, KAYU_TUA)
	if sobek:
		b(-wx * 0.2, 0.508, 0.5, 0.2, 0.012, 0.07, Color("b8a878"), "kering", 0.6, Vector3(0, 0.5, 0))
	pad(0, 0.4, wx, 0.76, 0.52)
	pad(0, 0.12, wx, 0.22, 0.9)
	titik(wx * 0.2, 0.51, 0.5)


func meja_makan() -> void:
	b(0, 0.7, 0, 1.45, 0.05, 0.8, KAYU, "kayu")
	b(0, 0.75, 0, 1.3, 0.006, 0.7, Color("8a4a3f"))
	for x: float in [-0.64, 0.64]:
		for z: float in [-0.33, 0.33]:
			b(x, 0, z, 0.07, 0.7, 0.07, KAYU_TUA, "kayu")
	pad(0, 0, 1.45, 0.8, 0.75)
	titik(-0.2, 0.756, 0.2)
	var simpan := t
	for p: Vector2 in [Vector2(-0.42, -0.2), Vector2(0.1, -0.22), Vector2(0.45, 0.18)]:
		t = simpan * Transform3D(Basis.IDENTITY, Vector3(p.x, 0.757, p.y))
		c(0, 0, 0, 0.07, 0.115, 0.018, 9, PUTIH)
		c(0.01, 0.016, 0, 0.06, 0.03, 0.02, 6, Color("4d5a2c"), "basah")
	t = simpan * Transform3D(Basis.IDENTITY, Vector3(-0.1, 0.757, 0.0))
	# Tudung saji: yang di bawahnya jangan dibuka.
	c(0.22, 0, 0.0, 0.2, 0.12, 0.1, 10, Color("a33d4a"))
	c(0.22, 0.1, 0.0, 0.12, 0.02, 0.05, 10, Color("b8505c"))
	t = simpan


func kulkas() -> void:
	b(0, 0, 0.3, 0.52, 0.04, 0.5, HITAM)
	b(0, 0.04, 0.3, 0.58, 1.5, 0.55, Color("a8b0a4"))
	b(0, 1.07, 0.59, 0.57, 0.46, 0.04, Color("b8c0b2"))
	b(0, 0.06, 0.59, 0.57, 0.99, 0.04, Color("b8c0b2"))
	for y: float in [0.8, 1.1]:
		b(-0.23, y, 0.63, 0.03, 0.2, 0.03, BAJA, "logam")
	b(0.1, 0.0, 0.62, 0.4, 0.012, 0.3, Color("2a2a1a"), "basah")
	for i in 5:
		b(r.randf_range(-0.15, 0.22), r.randf_range(0.4, 0.95), 0.615, 0.05, 0.05, 0.012, Color.from_hsv(r.randf(), 0.6, 0.6))
	b(0.1, 1.54, 0.3, 0.3, 0.12, 0.3, KARDUS)
	pad(0, 0.32, 0.58, 0.6, 1.55)


func dapur(wx: float) -> void:
	b(0, 0, 0.27, wx, 0.76, 0.5, Color("8f948a"))
	b(0, 0.76, 0.29, wx, 0.05, 0.56, Color("5f655f"), "basah")
	var n := floori(wx / 0.6)
	for i in n:
		b((i - (n - 1) * 0.5) * wx / n, 0.08, 0.53, wx / n - 0.05, 0.6, 0.02, KAYU, "kayu")
	pad(0, 0.29, wx, 0.58, 0.81)


func lpg() -> void:
	c(0, 0, 0.16, 0.13, 0.13, 0.05, 8, Color("4d8a3a"))
	c(0, 0.05, 0.16, 0.14, 0.14, 0.2, 8, Color("5d9c44"))
	c(0, 0.25, 0.16, 0.14, 0.07, 0.06, 8, Color("5d9c44"))
	c(0, 0.3, 0.16, 0.08, 0.08, 0.05, 8, Color("4d8a3a"))


func wastafel(piring := true, air := false) -> void:
	b(0, 0, 0.27, 0.5, 0.012, 0.38, BAJA, "logam")
	b(0, 0.012, 0.27, 0.4, 0.004, 0.28, Color("0c0a0a"), "basah")
	s([Vector3(0, 0, 0.06), Vector3(0, 0.22, 0.06), Vector3(0, 0.26, 0.12), Vector3(0, 0.2, 0.2)], 0.014, BAJA, "logam")
	if air:
		b(0, 0.016, 0.2, 0.012, 0.185, 0.012, Color("8ca6b2"), "basah")
	if piring:
		for i in 4:
			c(r.randf_range(-0.03, 0.03), 0.015 + i * 0.012, 0.28, 0.05, 0.09, 0.016, 8, PUTIH)


func ember(col: Color, isi := Color("20262a")) -> void:
	c(0, 0, 0.15, 0.1, 0.14, 0.24, 9, col)
	c(0, 0.241, 0.15, 0.122, 0.122, 0.002, 9, isi, "basah")
	s([Vector3(-0.135, 0.23, 0.15), Vector3(-0.1, 0.33, 0.15), Vector3(0.1, 0.33, 0.15), Vector3(0.135, 0.23, 0.15)], 0.005, BAJA, "logam")


func bak_mandi(wx := 1.0, dz := 0.75) -> void:
	var ubin := Color("7fa0a6")
	for x: float in [-1.0, 1.0]:
		b(x * (wx * 0.5 - 0.05), 0, dz * 0.5, 0.1, 0.78, dz, ubin)
	b(0, 0, dz - 0.05, wx, 0.78, 0.1, ubin)
	b(0, 0, 0.05, wx, 0.78, 0.1, ubin)
	b(0, 0.765, dz * 0.5, wx - 0.2, 0.02, dz - 0.2, Color("150a0a"), "basah")
	s([Vector3(0, 1.05, 0.0), Vector3(0, 1.05, 0.14), Vector3(0, 0.98, 0.16)], 0.018, BAJA, "logam")
	b(0, 0.785, 0.16, 0.014, 0.195, 0.014, Color("8ca6b2"), "basah")
	b(-0.1, 0.02, dz + 0.003, wx * 0.5, 0.765, 0.004, Color("587478"), "basah", 0.7)    # luapannya
	# Gayung biru di bibir bak.
	c(wx * 0.3, 0.78, dz - 0.14, 0.055, 0.07, 0.09, 8, Color("2f62a8"))
	b(wx * 0.3 + 0.13, 0.84, dz - 0.14, 0.16, 0.015, 0.025, Color("2f62a8"))
	pad(0, dz * 0.5, wx, dz, 0.8)


func wc_jongkok() -> void:
	b(0, 0, 0.45, 0.62, 0.14, 0.82, Color("93aeb0"))
	b(0, 0.14, 0.45, 0.4, 0.03, 0.6, PUTIH, "basah")
	c(0, 0.155, 0.36, 0.1, 0.12, 0.02, 9, Color("0d0808"), "basah")
	b(0, 0.17, 0.62, 0.12, 0.004, 0.22, Color("5a4a2a"), "basah")
	for x: float in [-0.15, 0.15]:
		b(x, 0.17, 0.5, 0.09, 0.02, 0.26, PUTIH)


func jam_dinding() -> void:
	c(0, 0, 0.0, 0.16, 0.16, 0.035, 12, KAYU_TUA, "kering", Vector3(PI / 2, 0, 0))
	c(0, 0, 0.03, 0.14, 0.14, 0.01, 12, KERTAS, "kering", Vector3(PI / 2, 0, 0))
	for i in 12:
		b(sin(i * TAU / 12) * 0.115, cos(i * TAU / 12) * 0.115 - 0.01, 0.043, 0.01, 0.02, 0.004, HITAM, "kering", 1.0, Vector3(0, 0, -i * TAU / 12))
	# Berhenti jam 00.10, saat listrik dimatikan.
	b(0.003, 0.0, 0.046, 0.013, 0.075, 0.004, HITAM, "kering", 1.0, Vector3(0, 0, -0.087))
	b(0.048, -0.0275, 0.049, 0.008, 0.11, 0.004, HITAM, "kering", 1.0, Vector3(0, 0, -1.047))


func tanaman(mati := true) -> void:
	c(0, 0, 0.33, 0.13, 0.18, 0.28, 8, Color("7a3f2a"))
	c(0, 0.262, 0.33, 0.16, 0.16, 0.02, 8, Color("2a1d14"))
	for i in 7:
		var a := i * 0.9
		var u := r.randf_range(0.35, 0.65)
		s([Vector3(0, 0.26, 0.33), Vector3(cos(a) * 0.12, 0.3 + u, 0.33 + sin(a) * 0.12), Vector3(cos(a) * 0.32, 0.25 + u * (0.6 if mati else 1.1), 0.33 + sin(a) * 0.3)], 0.022, Color("5a4a26") if mati else Color("2f4f2a"), "kering", 4, 0.004)


func lemari_senjata() -> void:
	b(0, 0, 0.22, 1.0, 1.85, 0.04, Color("3d4a3c"), "logam")
	b(0, 0, 0.05, 1.0, 1.85, 0.08, Color("3d4a3c"), "logam")
	for x: float in [-0.49, 0.49]:
		b(x, 0, 0.22, 0.03, 1.85, 0.42, Color("3d4a3c"), "logam")
	for y: float in [0.0, 0.62, 1.18, 1.82]:
		b(0, y, 0.22, 0.98, 0.03, 0.42, Color("35402f"), "logam")
	b(0, 0.05, 0.245, 0.9, 1.75, 0.01, HITAM)
	for i in 3:
		var x := -0.28 + i * 0.28
		b(x, 0.8, 0.27, 0.16, 0.03, 0.035, HITAM, "logam", 1.0, Vector3(0, 0, 0.1))
		b(x - 0.06, 0.71, 0.27, 0.035, 0.1, 0.03, KAYU_TUA, "kering", 1.0, Vector3(0, 0, 0.2))
		b(x, 1.21, 0.32, 0.12, 0.08, 0.14, Color("8a6a2a"))
	b(-0.68, 0.02, 0.6, 0.42, 1.8, 0.03, Color("46553f"), "logam", 1.0, Vector3(0, 0.6, 0))
	tulis("SENJATA\nHANYA PETUGAS", 0, 1.68, 0.27, 0.07, Color("c9a227"))
	pad(0, 0.22, 1.0, 0.44, 1.85)
	pakai("senjata", 0, 1.0, 0.28, Vector3(1.0, 1.3, 0.5))


func monitor(wx := 0.42, col := Color(0.35, 0.55, 0.5), menyala := true) -> void:
	b(0, 0, 0.18, wx, wx * 0.8, 0.34, Color("8a8676"))
	b(0, wx * 0.09, 0.35, wx * 0.82, wx * 0.6, 0.008, Color("0c1012"), "basah")
	if menyala:
		var g_ := lepas("nyala_kontrol")
		g_.b(0, wx * 0.09, 0.354, wx * 0.82, wx * 0.6, 0.008, col, "nyala")
		for i in 5:
			g_.b(r.randf_range(-0.05, 0.05), wx * (0.15 + i * 0.1), 0.36, wx * 0.7, 0.008, 0.002, col * 0.45, "nyala")


func radio() -> void:
	b(0, 0, 0.08, 0.34, 0.19, 0.12, Color("6a2f24"))
	c(-0.08, 0.1, 0.13, 0.065, 0.065, 0.015, 8, HITAM, "kering", Vector3(PI / 2, 0, 0))
	b(0.09, 0.1, 0.145, 0.12, 0.05, 0.005, Color("b8a868"))
	juntai(Vector3(0.14, 0.19, 0.08), Vector3(0.3, 0.6, 0.06), 0, 0.004, BAJA, "logam", 1)


func ban(n := 3) -> void:
	for i in n:
		c(0, i * 0.2, 0, 0.3, 0.3, 0.18, 12, HITAM)
		c(0, i * 0.2 + 0.181, 0, 0.17, 0.17, 0.003, 10, Color("050505"))
	pad(0, 0, 0.6, 0.6, n * 0.2)


func tangga(panjang := 2.2) -> void:
	var simpan := t
	t = t * Transform3D(Basis(Vector3.RIGHT, -0.24), Vector3(0, 0, 0.56))
	for x: float in [-0.2, 0.2]:
		b(x, 0, 0, 0.04, panjang, 0.06, KAYU, "kayu")
	for i in 7:
		b(0, 0.2 + i * 0.3, 0, 0.4, 0.035, 0.04, KAYU)
	t = simpan


## Lift barang: kurungan besi dua sisi. Pintunya dipasang Level supaya bisa digeser.
func lift(lebar: float, dalam: float, act: String) -> void:
	var atas := act == "lift_atas"
	var k := lepas("lift_utuh" if atas else "lift_remuk")    # kabin yang di atas jatuh; tinggal porosnya
	if not atas:
		k.t = t * Transform3D(Basis(Vector3.BACK, 0.09), Vector3(0, -0.09, 0))
	for x: float in [-1.0, 1.0]:
		k.b(x * (lebar * 0.5 - 0.03), 0, dalam * 0.5, 0.05, 2.5, dalam, KARAT, "logam")
		pad(x * (lebar * 0.5 - 0.03), dalam * 0.5, 0.06, dalam, 2.6)
		for i in 5:
			k.b(x * (lebar * 0.5 - 0.065), 0.0, 0.2 + i * (dalam - 0.4) / 4.0, 0.03, 2.4, 0.06, BESI, "logam")
	k.b(0, 0, dalam * 0.5, lebar, 0.03, dalam, BESI, "logam")
	if atas:
		k.b(0, 2.42, dalam * 0.5, lebar, 0.12, dalam, KARAT, "logam")
	else:
		k.b(-lebar * 0.3, 2.42, dalam * 0.5, lebar * 0.4, 0.12, dalam, KARAT, "logam")
	b(0, 2.15, dalam - 0.04, lebar, 0.3, 0.1, KARAT, "logam")
	for x: float in [-1.0, 1.0]:
		b(x * (lebar * 0.5 - 0.032), 0, dalam - 0.04, 0.07, 2.16, 0.09, KARAT * 0.9, "logam")
	tulis("LIFT BARANG  MAKS 500 KG", 0, 2.32, dalam + 0.02, 0.09, Color("c9a227"))
	tulis("ORANG DILARANG IKUT", 0, 2.21, dalam + 0.02, 0.06, Color("e8d8b0"))
	if atas:
		lepas("lampu_lift").b(0, 2.38, dalam * 0.5, 0.25, 0.03, 0.12, Color.WHITE, "nyala")
	else:
		k.b(-0.5, 2.39, dalam * 0.5, 0.25, 0.03, 0.12, HITAM)
	# Bekas seretan yang masuk, tidak ada yang keluar.
	for x: float in [-0.12, 0.1]:
		k.b(x, 0.032, dalam * 0.55, 0.06, 0.003, dalam * 0.8, LUMPUR, "basah", 0.8, Vector3(0, x, 0))
	var gelap := Color(0.004, 0.004, 0.005)
	if not atas:
		# Kabel putus, dan poros di atasnya dengan tangga perawatan.
		k.s([Vector3(-0.7, 2.53, 0.9), Vector3(-0.85, 2.75, 0.8), Vector3(-0.5, 2.68, 1.1), Vector3(-0.3, 2.45, 1.3)], 0.02, HITAM, "logam")
		k.s([Vector3(-0.5, 2.53, 0.6), Vector3(-0.3, 2.7, 0.7), Vector3(-0.15, 2.3, 0.8), Vector3(-0.12, 1.7, 0.8)], 0.02, HITAM, "logam")
		b(0.6, h - 0.012, 0.75, 1.1, 0.012, 1.4, gelap, "nyala")
		juntai(Vector3(0.9, h, 1.1), Vector3(0.95, 1.9, 1.15), 0, 0.02, HITAM, "logam", 1)
		for x: float in [-1.0, 1.0]:
			b(0.6 + x * 0.2, 0, 0.09, 0.04, h, 0.04, BESI, "logam")
			b(0.6 + x * 0.2, 1.9, 0.035, 0.03, 0.03, 0.07, BESI, "logam")
		for i in 11:
			b(0.6, 0.25 + i * 0.29, 0.09, 0.38, 0.03, 0.03, BESI, "logam")
	if atas:
		for i in 2:
			k.juntai(Vector3(-0.2 + i * 0.4, 2.5, dalam * 0.5), Vector3(-0.2 + i * 0.4, h, dalam * 0.5), 0, 0.02, HITAM, "logam", 1)
		var g_ := lepas("lift_jatuh")
		g_.b(0, 0.0, dalam * 0.5 - 0.03, lebar, 0.012, dalam - 0.06, gelap, "nyala")
		g_.b(0, 0.0, 0.01, lebar, 2.43, 0.02, gelap, "nyala")
		g_.b(0, 2.42, dalam * 0.5 - 0.05, lebar, 0.02, dalam - 0.1, gelap, "nyala")
		for x: float in [-1.0, 1.0]:
			g_.b(x * (lebar * 0.5 - 0.02), 0, dalam * 0.5 - 0.05, 0.04, 2.43, dalam - 0.1, gelap, "nyala")
			g_.b(x * (lebar * 0.5 - 0.06), 0, 0.5, 0.05, 2.42, 0.06, BESI, "logam")    # rel
			g_.juntai(Vector3(x * 0.2, 2.42, dalam * 0.5), Vector3(x * 0.26, 0.9 + x * 0.35, dalam * 0.5 + 0.1), 0, 0.02, HITAM, "logam", 1)
		for i in 5:
			g_.b(-lebar * 0.4 + i * lebar * 0.2, 0.012, dalam - 0.09, 0.14, 0.02, 0.1, KARAT, "logam", 0.6, Vector3(0.2, i * 0.7, 0.1))
	b(lebar * 0.5 + 0.075, 1.0, dalam - 0.02, 0.16, 0.3, 0.08, BESI, "logam")
	for y: float in [1.08, 1.2]:
		c(lebar * 0.5 + 0.075, y, dalam + 0.02, 0.025, 0.025, 0.02, 7, Color("a02a1a"), "kering", Vector3(PI / 2, 0, 0))
	pakai(act, 0.05, 1.15, dalam + 0.1, Vector3(lebar + 0.3, 2.0, 0.3))


func drum(col: Color) -> void:
	c(0, 0, 0.3, 0.28, 0.28, 0.85, 10, col, "logam")
	for y: float in [0.0, 0.28, 0.56, 0.815]:
		c(0, y, 0.3, 0.292, 0.292, 0.03, 10, col * 0.8, "logam")
	pad(0, 0.3, 0.56, 0.56, 0.87)


func loker(n: int, buka := -1) -> void:
	for i in n:
		var x := (i - (n - 1) * 0.5) * 0.4
		b(x, 0, 0.22, 0.39, 1.85, 0.42, Color("4f6266") * (1.0 if i % 2 else 0.9), "logam")
		if i == buka:
			b(x, 0.05, 0.432, 0.34, 1.75, 0.006, HITAM)
			b(x - 0.18, 0.05, 0.6, 0.02, 1.75, 0.35, Color("4f6266"), "logam")
			b(x, 0.9, 0.44, 0.24, 0.75, 0.05, PUTIH, "kering", 0.5)
			b(x + 0.02, 1.0, 0.468, 0.16, 0.3, 0.006, DARAH, "basah", 0.6)
		else:
			b(x, 0.04, 0.437, 0.35, 1.77, 0.02, Color("5c7276"), "logam")
			for k in 3:
				b(x, 1.5 + k * 0.05, 0.45, 0.2, 0.015, 0.006, HITAM)
			b(x + 0.12, 0.95, 0.455, 0.03, 0.08, 0.02, BAJA, "logam")
		tulis(str(i + 14), x, 1.72, 0.452, 0.06, PUTIH)
	pad(0, 0.22, n * 0.4, 0.44, 1.85)


func pipa(a: Vector3, e: Vector3, jari := 0.07, col := KARAT) -> void:
	s([a, e], jari, col, "logam", 7)
	var n := maxi(1, floori(a.distance_to(e) / 2.0))
	var arah := (e - a).normalized()
	for i in n:
		var p := a.lerp(e, (i + 0.5) / n)
		s([p - arah * 0.05, p + arah * 0.05], jari * 1.35, col * 0.85, "logam", 7)
		if absf(arah.y) < 0.1:
			b(p.x, p.y, p.z, 0.016, h - t.origin.y - p.y, 0.016, BESI, "logam")    # batang gantungan ke plafon


func generator() -> void:
	b(0, 0, 0.55, 2.0, 0.14, 0.95, SEMEN)
	b(-0.25, 0.14, 0.55, 1.3, 0.8, 0.75, Color("4d5f50"), "logam", 0.95)
	c(0.36, 0.55, 0.55, 0.36, 0.36, 0.51, 12, BESI, "logam", Vector3(0, 0, -PI / 2))
	c(0.87, 0.55, 0.55, 0.14, 0.14, 0.08, 9, BAJA, "logam", Vector3(0, 0, -PI / 2))
	for i in 6:
		b(-0.75 + i * 0.2, 0.3, 0.935, 0.1, 0.45, 0.02, HITAM)
	s([Vector3(-0.5, 0.9, 0.5), Vector3(-0.5, 1.6, 0.5), Vector3(-0.5, h, 0.3)], 0.08, KARAT, "logam", 7)
	b(-0.1, 0.95, 0.5, 0.4, 0.25, 0.2, BESI, "logam")
	for i in 3:
		c(-0.22 + i * 0.13, 1.1, 0.6, 0.045, 0.045, 0.015, 8, PUTIH, "kering", Vector3(PI / 2, 0, 0))
	pad(0, 0.55, 2.0, 0.95, 0.94)
	titik(0.24, 0.94, 0.6)


func konsol(wx: float) -> void:
	b(0, 0, 0.3, wx, 0.72, 0.55, Color("4a524e"), "logam")
	b(0, 0.7, 0.36, wx, 0.07, 0.62, Color("5c6660"), "logam", 1.0, Vector3(0.16, 0, 0))
	var g_ := lepas("nyala_kontrol")
	for i in floori(wx / 0.1):
		var x := -wx * 0.5 + 0.07 + i * 0.1
		b(x, 0.76, 0.4, 0.035, 0.03, 0.035, acak([Color("a02a1a"), Color("a08a20"), PUTIH, HITAM]), "kering", 0.8)
		if i % 3 == 0:
			b(x, 0.74, 0.52, 0.026, 0.02, 0.026, HITAM)
			g_.b(x, 0.742, 0.52, 0.02, 0.022, 0.02, acak([Color(0.9, 0.15, 0.1), Color(0.2, 0.8, 0.3)]), "nyala")
	# Mikrofon interkom.
	c(-wx * 0.15, 0.775, 0.3, 0.06, 0.05, 0.03, 8, HITAM)
	juntai(Vector3(-wx * 0.15, 0.8, 0.3), Vector3(-wx * 0.15, 1.1, 0.48), -0.05, 0.01, BAJA, "logam", 4)
	g(-wx * 0.15, 1.11, 0.5, Vector3(0.035, 0.035, 0.05), HITAM, "kering", 0.0, 0)
	pad(0, 0.31, wx, 0.6, 0.85)
	titik(wx * 0.32, 0.797, 0.2)


func lemari_arsip(buka := false) -> void:
	b(0, 0, 0.28, 0.46, 1.32, 0.52, Color("5c6450"), "logam")
	for i in 4:
		var k := 0.26 if buka and i == 2 else 0.0
		b(0, 0.04 + i * 0.32, 0.55 + k * 0.5, 0.42, 0.29, 0.03 + k, Color("6c755d"), "logam")
		b(0, 0.2 + i * 0.32, 0.575 + k, 0.14, 0.03, 0.02, BAJA, "logam")
		if k > 0.0:
			for j in 6:
				b(-0.15 + j * 0.06, 0.24 + i * 0.32, 0.68, 0.05, 0.16, 0.18, KERTAS * 0.85, "kering", 1.0, Vector3(0, 0, 0.15))
	pad(0, 0.3, 0.46, 0.58, 1.32)
	titik(0.0, 1.32, 0.28)


func mesin_tik() -> void:
	b(0, 0, 0.17, 0.36, 0.1, 0.32, Color("2c3a34"), "kering", 0.9)
	b(0, 0.1, 0.1, 0.34, 0.07, 0.12, Color("2c3a34"))
	c(-0.21, 0.19, 0.09, 0.025, 0.025, 0.42, 7, HITAM, "kering", Vector3(0, 0, -PI / 2))
	b(0, 0.18, 0.08, 0.21, 0.2, 0.005, KERTAS, "kering", 1.0, Vector3(-0.15, 0, 0))
	for y in 3:
		for x in 8:
			b(-0.13 + x * 0.037, 0.085, 0.21 + y * 0.035, 0.02, 0.025, 0.02, PUTIH)


func saluran(panjang: float) -> void:
	b(0, 0.001, 0, panjang, 0.008, 0.26, Color("120606"), "basah")
	for i in floori(panjang / 0.12):
		b(-panjang * 0.5 + (i + 0.5) * 0.12, 0.009, 0, 0.025, 0.012, 0.28, KARAT, "logam")


func rantai(x: float, z: float, bawah: float) -> void:
	var y := h - 0.05
	var i := 0
	while y > bawah:
		b(x, y - 0.075, z, 0.035 if i % 2 else 0.012, 0.07, 0.012 if i % 2 else 0.035, KARAT, "logam")
		y -= 0.06
		i += 1
	s([Vector3(x, bawah + 0.02, z), Vector3(x + 0.05, bawah - 0.08, z), Vector3(x, bawah - 0.14, z), Vector3(x - 0.05, bawah - 0.08, z)], 0.014, BAJA, "logam", 5, 0.004)


## Kertas yang bisa dibaca. Datar di atas permukaan (tepi belakangnya di z=0 seperti perabot lain), atau tegak di dinding.
func kertas(n: String, tegak: bool, wx := 0.21, hy := 0.29) -> void:
	if tegak:
		b(0, 0, 0.01, wx, hy, 0.008, KERTAS * 1.12, "kering", 1.0, Vector3(0, 0, 0.03))
		for i in 7:
			b(-0.01, hy * (0.82 - i * 0.1), 0.0155, wx * (0.75 if i % 3 else 0.5), 0.006, 0.002, HITAM)
		pakai("note:" + n, 0, hy * 0.5, 0.06, Vector3(maxf(wx, 0.4), maxf(hy, 0.4), 0.14))
	else:
		var z := hy * 0.5 + 0.05
		b(0, 0, z, wx, 0.004, hy, KERTAS * 1.12, "kering", 1.0, Vector3(0, 0.2, 0))
		for i in 7:
			b(-0.01, 0.004, z + hy * (-0.36 + i * 0.11), wx * (0.75 if i % 3 else 0.5), 0.002, 0.006, HITAM, "kering", 1.0, Vector3(0, 0.2, 0))
		pakai("note:" + n, 0, 0.08, z, Vector3(0.4, 0.2, 0.4))


# ------------------------------------------------------------------ PLTA

## Panah pendar di lantai, menunjuk ke +Z.
func panah() -> void:
	panah_.append(t)


## Panah jalur kedua, dinyalakan lewat prop bernama `nama`.
func panah_lain(nama: String) -> void:
	var g_ := lepas(nama)
	g_.b(0, 0.012, -0.14, 0.09, 0.004, 0.42, PENDAR * 0.55, "nyala")
	for s_: float in [-1.0, 1.0]:
		g_.b(s_ * 0.085, 0.012, 0.12, 0.09, 0.004, 0.27, PENDAR * 0.55, "nyala", 1.0, Vector3(0, s_ * -0.72, 0))


## Kotak lampu petunjuk dengan aki sendiri.
func tanda(teks: String, wx := 0.7) -> void:
	b(0, 0, 0.05, wx, 0.24, 0.08, Color("20302a"))
	b(0, 0.02, 0.092, wx - 0.04, 0.2, 0.004, Color(0.03, 0.30, 0.13), "nyala")
	tulis(teks, 0, 0.12, 0.097, 0.13, Color(0.75, 1.0, 0.82), Vector3.ZERO, 0.0, true)


func telepon() -> void:
	b(0, 1.12, 0.03, 0.34, 0.52, 0.05, KAYU_TUA, "kayu")
	b(0, 1.18, 0.1, 0.24, 0.32, 0.1, Color("6a1a14"))
	c(0, 1.33, 0.15, 0.07, 0.07, 0.02, 10, PUTIH, "kering", Vector3(PI / 2, 0, 0))
	c(0, 1.33, 0.168, 0.03, 0.03, 0.01, 8, HITAM, "kering", Vector3(PI / 2, 0, 0))
	for x: float in [-0.07, 0.07]:
		b(x, 1.49, 0.12, 0.02, 0.035, 0.08, BAJA, "logam")
	var g_ := lepas("gagang")
	g_.b(0, 1.52, 0.13, 0.28, 0.045, 0.06, HITAM)
	for x: float in [-0.12, 0.12]:
		g_.c(x, 1.47, 0.13, 0.036, 0.03, 0.06, 8, HITAM)
	g_.juntai(Vector3(-0.12, 1.47, 0.14), Vector3(0.06, 1.19, 0.12), 0.3, 0.008, HITAM)
	g_ = lepas("gagang_lepas")
	g_.b(-0.14, 0.62, 0.1, 0.045, 0.28, 0.06, HITAM)
	for y: float in [0.64, 0.88]:
		g_.c(-0.12, y, 0.1, 0.03, 0.036, 0.06, 8, HITAM, "kering", Vector3(0, 0, -PI / 2))
	g_.s([Vector3(0.06, 1.19, 0.12), Vector3(0.0, 1.02, 0.13), Vector3(-0.1, 0.98, 0.11), Vector3(-0.14, 0.9, 0.1)], 0.008, HITAM)
	tulis("RUANG KONTROL", 0, 1.72, 0.012, 0.06, PUTIH)
	pakai("telepon", 0, 1.35, 0.14, Vector3(0.7, 0.9, 0.4))


## Senter dinas, rebah sejajar sumbu X.
func senter(x: float, y: float, z: float, col := BAJA) -> void:
	var putar := Vector3(0, 0, PI / 2)
	c(x, y, z, 0.024, 0.024, 0.2, 8, col, "logam", putar)
	c(x - 0.19, y, z, 0.024, 0.042, 0.05, 8, col, "logam", putar)
	c(x - 0.235, y, z, 0.044, 0.044, 0.02, 8, HITAM, "logam", putar)
	b(x - 0.08, y + 0.02, z, 0.03, 0.012, 0.018, Color("a02a1a"))


func rak_senter() -> void:
	b(0, 0.85, 0.02, 1.5, 0.95, 0.04, KAYU_TUA, "kayu")
	for y: float in [0.92, 1.2, 1.48]:
		b(0, y, 0.12, 1.46, 0.03, 0.22, KAYU, "kayu")
	for i in 7:
		if i in [1, 6]:
			b(-0.36 + (i % 3) * 0.48 - 0.1, 0.96 + (i / 3) * 0.28, 0.11, 0.2, 0.004, 0.03, HITAM)
			continue
		lepas("senter").senter(-0.36 + (i % 3) * 0.48, 0.985 + (i / 3) * 0.28, 0.13, [BAJA, Color("4a5a3a"), Color("8a8a80")][i % 3])
	# Pengisi daya beraki: titik hijau kecil inilah yang terlihat dari pintu.
	b(0.9, 1.1, 0.08, 0.2, 0.3, 0.14, Color("2f3a38"), "logam")
	for i in 3:
		b(0.84 + i * 0.06, 1.3, 0.155, 0.025, 0.025, 0.006, Color(0.25, 1.0, 0.45), "nyala")
	tulis("SENTER", 0, 1.93, 0.03, 0.17, PENDAR, Vector3.ZERO, 0.0, true)
	tulis("kembalikan ke tempatnya", 0, 1.73, 0.046, 0.06, PENDAR * 0.8, Vector3.ZERO, 0.0, true)
	pakai("rak_senter", 0, 1.25, 0.2, Vector3(1.6, 1.1, 0.5))


func kotak_kapak() -> void:
	b(0, 0.95, 0.09, 0.56, 0.95, 0.18, Color("8a1a14"), "logam")
	b(0, 1.0, 0.182, 0.46, 0.8, 0.006, Color("160b0a"))
	var g_ := lepas("kapak")
	g_.c(0.02, 1.06, 0.2, 0.014, 0.014, 0.66, 6, Color("9a6a30"), "kering", Vector3(0, 0, 0.12))
	g_.b(-0.12, 1.58, 0.2, 0.2, 0.11, 0.025, Color("a83020"), "logam", 1.0, Vector3(0, 0, 0.12))
	g_.b(-0.23, 1.55, 0.2, 0.035, 0.15, 0.012, BAJA, "logam", 1.0, Vector3(0, 0, 0.12))
	g_.b(0, 0.99, 0.215, 0.5, 0.82, 0.004, Color("9ab0b4"), "plastik")
	g_ = lepas("kaca_pecah")
	for x: float in [-0.08, 0.1]:
		g_.b(x, 1.12 + x, 0.2, 0.03, 0.03, 0.03, BAJA, "logam")    # cantelannya kosong
	for i in 6:
		g_.b(-0.21 + i * 0.084, 0.99, 0.215, 0.08, [0.16, 0.07, 0.12, 0.05, 0.1, 0.2][i], 0.004, Color("9ab0b4"), "plastik", 0.12)
		g_.b(-0.2 + i * 0.09, 0.004, 0.3 + (i * 7 % 5) * 0.05, 0.05, 0.004, 0.03, Color("9ab0b4"), "basah", 0.4, Vector3(0, i * 1.3, 0))
	tulis("PECAHKAN SAAT DARURAT", 0, 1.85, 0.186, 0.04, PUTIH)
	pakai("kapak", 0, 1.4, 0.2, Vector3(0.7, 1.1, 0.4))


func lemari_pistol() -> void:
	var hijau := Color("3d4a3c")
	b(0, 0.9, 0.02, 0.8, 0.7, 0.04, hijau, "logam")
	b(0, 0.93, 0.043, 0.74, 0.64, 0.006, HITAM)
	for x: float in [-0.385, 0.385]:
		b(x, 0.9, 0.14, 0.03, 0.7, 0.28, hijau, "logam")
	for y: float in [0.9, 1.57]:
		b(0, y, 0.141, 0.8, 0.03, 0.28, hijau, "logam")
	b(0, 1.13, 0.14, 0.74, 0.02, 0.22, hijau * 1.2, "logam")
	for i in 4:
		var x := -0.27 + i * 0.18
		b(x, 1.313, 0.065, 0.02, 0.02, 0.05, BAJA, "logam")
		var g_ := lepas("pistol")
		g_.b(x, 1.33, 0.085, 0.14, 0.03, 0.03, Color("4a4a50"), "logam")
		g_.b(x - 0.05, 1.25, 0.085, 0.035, 0.1, 0.028, KAYU_TUA)
		g_.b(x, 0.93, 0.17, 0.12, 0.07, 0.1, Color("8a6a2a"))
	b(-0.55, 0.92, 0.385, 0.36, 0.66, 0.02, Color("46553f"), "logam", 1.0, Vector3(0, 0.6, 0))
	tulis("INVENTARIS JAGA", 0, 1.68, 0.02, 0.07, Color("c9a227"))
	pakai("senjata", 0, 1.22, 0.3, Vector3(0.95, 0.8, 0.4))


## Mesin diesel darurat dengan corong isi di depan.
func genset() -> void:
	generator()
	c(-0.62, 0.94, 0.72, 0.05, 0.05, 0.16, 8, Color("a08a20"), "logam")
	c(-0.62, 1.1, 0.72, 0.05, 0.13, 0.12, 10, Color("a08a20"), "logam")
	b(1.25, 0.9, 0.08, 0.36, 0.55, 0.16, BESI, "logam")
	b(1.15, 1.3, 0.165, 0.07, 0.07, 0.01, HITAM)
	b(1.35, 1.3, 0.165, 0.07, 0.07, 0.01, HITAM)
	lepas("genset_mati").b(1.15, 1.31, 0.175, 0.05, 0.05, 0.02, Color(0.9, 0.12, 0.08), "nyala")
	lepas("genset_hidup").b(1.35, 1.31, 0.175, 0.05, 0.05, 0.02, Color(0.2, 0.95, 0.3), "nyala")
	# Takaran tangki di badan mesin: satu ruas per jeriken.
	b(-0.25, 0.42, 0.95, 0.18, 0.4, 0.03, HITAM)
	for i in 3:
		b(-0.25, 0.45 + i * 0.12, 0.967, 0.13, 0.09, 0.006, Color("2a2418"))
		lepas("solar").b(-0.25, 0.45 + i * 0.12, 0.972, 0.13, 0.09, 0.006, Color(1.0, 0.62, 0.12), "nyala")
	# Tali penarik starternya.
	c(0.87, 0.55, 0.55, 0.1, 0.1, 0.14, 9, HITAM, "logam", Vector3(0, 0, -PI / 2))
	s([Vector3(1.0, 0.62, 0.6), Vector3(1.03, 0.66, 0.78), Vector3(1.02, 0.52, 0.86)], 0.008, PUTIH)
	b(1.02, 0.48, 0.86, 0.12, 0.035, 0.035, Color("a02a1a"))
	c(1.25, 1.06, 0.16, 0.05, 0.05, 0.04, 9, Color("2a6a34"), "kering", Vector3(PI / 2, 0, 0))
	tulis("SOLAR 60 LITER = 3 JERIKEN", 0.55, 1.9, 0.03, 0.1, Color("d8c060"))
	pakai("genset", -0.3, 0.95, 0.85, Vector3(1.5, 1.2, 0.8))


func tuas(judul: String, act: String, col := Color("a81a14")) -> void:
	b(0, 0, 0.12, 0.5, 1.0, 0.24, BESI, "logam")
	b(0, 0.95, 0.13, 0.54, 0.06, 0.28, Color("a08a20"), "logam")
	var g_ := lepas("tuas_" + act)
	if act == "engkol":
		c(0, 0.6, 0.2, 0.05, 0.05, 0.08, 9, BAJA, "logam", Vector3(PI / 2, 0, 0))
		for i in 14:
			var a := TAU * i / 14.0
			g_.b(cos(a) * 0.24, 0.6 + sin(a) * 0.24 - 0.018, 0.3, 0.115, 0.036, 0.036, col, "logam", 1.0, Vector3(0, 0, a + PI / 2))
		for i in 3:
			g_.b(0, 0.6 - 0.012, 0.3, 0.46, 0.024, 0.024, BESI, "logam", 1.0, Vector3(0, 0, i * PI / 3))
		g_.c(0, 0.6, 0.26, 0.045, 0.045, 0.07, 9, BAJA, "logam", Vector3(PI / 2, 0, 0))
		g_.c(0.24, 0.6, 0.31, 0.022, 0.026, 0.12, 8, HITAM, "kering", Vector3(PI / 2, 0, 0))
	else:
		b(0, 0.68, 0.245, 0.09, 0.32, 0.01, HITAM)
		g_.s([Vector3(0, 0.84, 0.235), Vector3(0, 1.09, 0.5)], 0.024, BAJA, "logam", 6)
		g_.g(0, 1.11, 0.52, Vector3(0.055, 0.055, 0.055), col, "basah", 0.0)
	tulis(judul, 0, 1.7, 0.03, 0.09, Color("d8c060"))
	pad(0, 0.13, 0.54, 0.28, 1.0)
	pakai(act, 0, 1.05, 0.25, Vector3(0.7, 0.9, 0.5))


## Papan duga muka air: enamel putih bergaris hitam. Terbaca hanya kalau disenteri.
## Muka airnya tepat di garis tengah; angkanya diisi Level.set_duga.
func papan_duga(act: String, nomor: String) -> void:
	var angka := lepas(act)
	b(0, 0.25, 0.03, 0.34, 2.1, 0.04, PUTIH * 1.1)
	for i in 21:
		var tebal := i % 5 == 0
		b(-0.11 if not tebal else -0.07, 0.3 + i * 0.095, 0.053, 0.1 if not tebal else 0.18, 0.018, 0.004, HITAM)
		if tebal:
			angka.tulis("", 0.1, 0.31 + i * 0.095, 0.062, 0.11, Color("a01a14"))
	b(0, 0.25, 0.056, 0.35, 1.0, 0.004, Color("1a2622"), "basah", 0.98)
	b(0, 2.42, 0.03, 0.5, 0.2, 0.03, Color("2f4a5a"))
	tulis("DUGA " + nomor, 0, 2.52, 0.048, 0.13, PUTIH)
	pakai(act, 0, 1.45, 0.14, Vector3(0.8, 1.5, 0.4))


## Generator air berdiri: hanya kepalanya yang muncul di lantai aula.
func turbin(nomor: String) -> void:
	c(0, 0, 0, 2.35, 2.3, 0.9, 24, Color("35505a"), "logam")
	c(0, 0.9, 0, 2.1, 1.7, 0.4, 24, Color("3f5e68"), "logam")
	c(0, 1.3, 0, 0.75, 0.6, 0.75, 16, BAJA, "logam")
	c(0, 2.05, 0, 0.2, 0.2, 0.25, 10, KARAT, "logam")
	for i in 16:
		var a := TAU * i / 16.0
		b(cos(a) * 2.22, 0.88, sin(a) * 2.22, 0.09, 0.08, 0.09, BAJA, "logam", 1.0, Vector3(0, -a, 0))
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		b(cos(a) * 1.9, 1.02, sin(a) * 1.9, 0.5, 0.16, 0.05, HITAM, "logam", 1.0, Vector3(0, PI / 2 - a, 0))
	b(0, 0.26, 2.28, 1.24, 0.48, 0.15, Color("2c3f47"), "logam")    # pelat datar: badan mesinnya melengkung
	tulis("UNIT " + nomor, 0, 0.5, 2.36, 0.34, Color("d8d2bd"))
	pad(0, 0, 4.2, 3.3, 1.6)
	pad(0, 0, 3.3, 4.2, 1.6)


## Peti yang tersangkut di kisi; di atasnya barang pemain yang ikut hanyut. Model shotgunnya dipasang Level.
func peti_hanyut() -> void:
	b(0, 0, 0.62, 0.95, 0.36, 0.42, KAYU_TUA, "basah")
	for x: float in [-0.4, 0.0, 0.4]:
		b(x, 0.005, 0.836, 0.07, 0.35, 0.014, KAYU * 0.8, "basah")
	b(0, 0.36, 0.62, 0.99, 0.025, 0.46, KAYU * 0.8, "basah")
	lepas("rongsok").senter(-0.12, 0.427, 0.76)


## Kisi penahan sampah. Yang tersangkut bukan cuma ranting. Batangnya sendiri dipasang Level supaya bisa diangkat.
func tumpukan_saringan(wx: float) -> void:
	for i in 26:
		var x := r.randf_range(-wx * 0.5, wx * 0.5) if i % 2 else r.randf_range(-1.6, 1.6)
		s([Vector3(x, 0.02, r.randf_range(0.2, 0.7)), Vector3(x + r.randf_range(-0.4, 0.4), r.randf_range(0.1, 0.5), 0.3), Vector3(x + r.randf_range(-0.7, 0.7), r.randf_range(0.0, 0.7), r.randf_range(0.1, 0.4))], r.randf_range(0.015, 0.05), KAYU_TUA * r.randf_range(0.5, 1.1), "basah", 5, 0.006)
	for i in 7:
		b(r.randf_range(-wx * 0.45, wx * 0.45) if i % 2 else [-1.4, -0.95, 0.9, 1.35][i / 2], r.randf_range(0.0, 0.25) if i % 2 else 0.0, r.randf_range(0.25, 0.7), 0.34, 0.16, 0.24, Color.from_hsv(r.randf(), 0.35, 0.3), "basah", 0.7, Vector3(r.randf() - 0.5, r.randf() * 3.0, r.randf() - 0.5))
	for i in 5:
		c(r.randf_range(-wx * 0.4, wx * 0.4), r.randf_range(0.05, 0.3), r.randf_range(0.3, 0.8), 0.13, 0.05, 0.12, 9, Color("c9a227"), "basah", Vector3(r.randf() - 0.5, 0, r.randf() - 0.5))


func ranjang_susun(atas: Color, bawah: Color, gulung := false) -> void:
	for x: float in [-0.46, 0.46]:
		for z: float in [0.05, 1.93]:
			b(x, 0, z, 0.05, 1.75, 0.05, BESI, "logam")
	for e: Array in [[0.34, bawah], [1.3, atas]]:
		b(0, e[0], 0.99, 0.94, 0.05, 1.9, BESI, "logam")
		if gulung:
			c(-0.42, e[0] + 0.22, 0.32, 0.17, 0.17, 0.84, 9, Color("8a8266"), "kering", Vector3(0, 0, -PI / 2))
			for x: float in [-0.2, 0.2]:
				c(x - 0.015, e[0] + 0.22, 0.32, 0.175, 0.175, 0.03, 9, KAYU_TUA, "kering", Vector3(0, 0, -PI / 2))
			b(0.05, e[0] + 0.05, 1.72, 0.5, 0.09, 0.3, e[1])
			continue
		b(0, e[0] + 0.05, 0.99, 0.88, 0.11, 1.84, Color("8a8266"))
		b(0.02, e[0] + 0.15, 0.28, 0.5, 0.09, 0.3, PUTIH * 0.85, "kering", 0.8)
		b(-0.05, e[0] + 0.155, 1.3, 0.82, 0.05, 1.0, e[1], "kering", 0.92, Vector3(0, 0.1, 0))
	for i in 4:
		b(0.3, 0.55 + i * 0.22, 1.97, 0.3, 0.03, 0.03, BESI, "logam")
	b(0.15, 0.36, 1.96, 0.035, 0.97, 0.05, BESI, "logam")
	pad(0, 0.99, 0.98, 1.96, 1.5)


## Baju selam kanvas dan helm kuningan, menggantung seperti orang yang lupa dibangunkan.
func baju_selam(isi := true) -> void:
	b(0, 2.32, 0.1, 0.7, 0.05, 0.05, BESI, "logam")
	for x: float in [-0.28, 0.28]:
		b(x, 2.32, 0.04, 0.04, 0.05, 0.08, BESI, "logam")
	s([Vector3(0, 2.38, 0.1), Vector3(0, 2.37, 0.18), Vector3(0, 2.28, 0.24), Vector3(0, 2.2 if not isi else 2.12, 0.24)], 0.012, BAJA, "logam")
	if not isi:
		return
	t = t * Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0))
	var kanvas := Color("6a6450")
	b(0, 0.95, 0.24, 0.52, 0.72, 0.3, kanvas, "basah", 1.1)
	for x: float in [-1.0, 1.0]:
		b(x * 0.13, 0.12, 0.24, 0.2, 0.86, 0.24, kanvas * 0.9, "basah")
		b(x * 0.13, 0.0, 0.3, 0.2, 0.13, 0.36, Color("4a4238"), "logam")
		b(x * 0.35, 0.85, 0.24, 0.15, 0.78, 0.18, kanvas * 0.95, "basah", 0.9, Vector3(0, 0, x * -0.1))
		b(x * 0.395, 0.74, 0.24, 0.1, 0.14, 0.13, Color("4a3a28"), "basah", 0.85)
	c(0, 1.64, 0.24, 0.26, 0.2, 0.08, 12, Color("8a6a2a"), "logam")
	g(0, 1.86, 0.24, Vector3(0.2, 0.2, 0.2), Color("a07c34"), "logam", 0.0, 2)
	c(0, 1.86, 0.4, 0.09, 0.09, 0.06, 10, Color("6a5020"), "logam", Vector3(PI / 2, 0, 0))
	c(0, 1.86, 0.455, 0.07, 0.07, 0.008, 10, Color("0a1012"), "basah", Vector3(PI / 2, 0, 0))
	pad(0, 0.24, 0.8, 0.44, 1.9)


# ------------------------------------------------------------------ kampung di dasar

## Muka rumah yang separuh tertelan lumpur. `buka` = pintunya menganga.
func muka_rumah(cat_: Color, buka := false, wx := 3.4) -> void:
	b(0, 0, 0.06, wx, 2.5, 0.12, cat_ * 0.75, "kayu")
	for i in floori(wx / 0.28):
		b(-wx * 0.5 + 0.14 + i * 0.28, 0, 0.125, 0.012, 2.5, 0.01, HITAM)
	b(-wx * 0.22, 0, 0.13, 0.86, 2.0, 0.03, Color("050607"), "nyala")
	if buka:
		b(-wx * 0.22 - 0.42, 0, 0.5, 0.05, 1.95, 0.78, cat_ * 0.5, "kayu")
	else:
		b(-wx * 0.22, 0, 0.15, 0.82, 1.96, 0.04, cat_ * 0.5, "kayu")
		b(-wx * 0.22 + 0.3, 0.95, 0.18, 0.04, 0.12, 0.03, KARAT, "logam")
	b(wx * 0.22, 0.95, 0.14, 0.95, 0.9, 0.03, Color("060a0c"), "basah")
	for i in 5:
		b(wx * 0.22 - 0.36 + i * 0.18, 0.95, 0.165, 0.03, 0.9, 0.03, cat_ * 0.45, "kayu")
	b(0, 2.38, 0.42, wx + 0.5, 0.07, 1.05, Color("8a8078"), "genteng", 1.0, Vector3(0.38, 0, 0))
	for i in 9:
		g(r.randf_range(-wx * 0.5, wx * 0.5), r.randf_range(-0.05, 0.12), r.randf_range(0.15, 0.4), Vector3(0.36, 0.2, 0.26), Color("a09a8a"), "lumpur", 0.3)
	pad(0, 0.1, wx, 0.3, 2.5)


func sumur() -> void:
	c(0, 0, 0, 0.72, 0.68, 0.72, 14, SEMEN * 0.8, "basah")
	c(0, 0.722, 0, 0.54, 0.54, 0.006, 14, Color("020304"), "nyala")
	for x: float in [-0.7, 0.7]:
		b(x, 0, 0, 0.09, 1.9, 0.09, KAYU_TUA, "kayu")
	c(-0.75, 1.85, 0, 0.05, 0.05, 1.5, 7, KAYU_TUA, "kayu", Vector3(0, 0, -PI / 2))
	s([Vector3(0.1, 1.85, 0), Vector3(0.12, 0.9, 0.05)], 0.012, Color("7a6a4a"))
	c(0.12, 0.72, 0.05, 0.12, 0.14, 0.2, 8, Color("5a6a70"), "logam")
	pad(0, 0, 1.4, 1.4, 1.0)


## Tiang teplok; `nyala` = lampunya masih hidup.
func tiang_teplok(nyala := true) -> void:
	b(0, 0, 0, 0.1, 2.3, 0.1, KAYU_TUA, "kayu")
	b(0.18, 2.16, 0, 0.4, 0.05, 0.05, KAYU_TUA, "kayu")
	c(0.34, 1.98, 0, 0.07, 0.05, 0.16, 7, Color(1.0, 0.72, 0.36) if nyala else Color("20262a"), "nyala" if nyala else "basah")
	c(0.34, 1.94, 0, 0.08, 0.08, 0.04, 7, KARAT, "logam")
	pad(0, 0, 0.16, 0.16, 2.2)


func gapura(teks: String, wx := 3.4) -> void:
	for x: float in [-1.0, 1.0]:
		b(x * wx * 0.5, 0, 0, 0.4, 2.7, 0.4, Color("8a8478"), "basah", 0.9)
		pad(x * wx * 0.5, 0, 0.4, 0.4, 2.7)
	b(0, 2.6, 0, wx + 0.6, 0.5, 0.22, Color("6a7a5a"), "basah")
	tulis(teks, 0, 2.86, 0.125, 0.26, Color("d8c88a"))


func tikar(col: Color, nama := "") -> void:
	b(0, 0.02, 0, 0.8, 0.012, 1.7, col, "kering")
	for i in 6:
		b(0, 0.033, -0.75 + i * 0.3, 0.78, 0.002, 0.03, col * 0.6)
	b(0, 0.03, -0.7, 0.44, 0.08, 0.26, PUTIH * 0.7, "kering", 0.8)
	if nama != "":
		# Berdiri di sudut tikar, di samping kaki.
		b(0.22, 0.03, 0.8, 0.34, 0.1, 0.02, KERTAS)
		tulis(nama, 0.22, 0.085, 0.812, 0.036, HITAM, Vector3.ZERO, 0.33)


## Celah di dinding dengan bibir lumpur. Kedalamannya dipalsukan: cakram gelap bertingkat di dalam gundukan.
func lubang(act: String, jari: Vector2, cahaya: Color) -> void:
	var cy := jari.y + 0.12
	for i in 20:
		var k := 1.0 - i * 0.0425
		var col := Color("12100c").lerp(Color("020202"), i / 19.0)
		if cahaya.a > 0.0:
			col = Color("12100c").lerp(cahaya, pow(i / 19.0, 1.6))
		m("nyala").cyl(t * Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(jari.x, jari.y, 1.0)), Vector3(0, cy, 0.04 + i * 0.004)), k, k, 0.003, 16, col)
	for i in 17:
		var a := TAU * i / 17.0
		var q := r.randf_range(0.17, 0.27)
		g(cos(a) * (jari.x + 0.07), maxf(cy + sin(a) * (jari.y + 0.05), 0.05), 0.08, Vector3(q, q, q * 0.8), Color("a89c88") * r.randf_range(0.6, 1.0), "lumpur", 0.3)
	akar(9, 1.6, cy, jari * 1.08)
	if cahaya.a == 0.0:
		for i in 12:
			b(r.randf_range(-1.1, 1.1), 0, r.randf_range(0.25, 0.8), 0.16, 0.05, 0.14, SEMEN, "kering", 1.0, Vector3(r.randf_range(-0.3, 0.3), r.randf() * 3, 0))
	noda(0, 0.6, 0.6, LUMPUR)
	pakai(act, 0, cy, 0.25, Vector3(jari.x * 2.2, jari.y * 2.1, 0.6))


## Akar pohon yang menembus dinding, menjalar dari satu titik, atau dari bibir lubang selebar `bibir`.
func akar(n: int, panjang: float, y := 0.0, bibir := Vector2.ZERO) -> void:
	for i in n:
		var a := (i + r.randf()) / n * (TAU if y > 0.0 else PI)
		var pts := []
		var p := Vector3(cos(a) * bibir.x, y + sin(a) * bibir.y, 0.03)
		for k in 6:
			pts.append(p)
			a += r.randf_range(-0.5, 0.5)
			p += Vector3(cos(a), sin(a), 0.0) * panjang / 6.0
			p = Vector3(p.x, maxf(p.y, 0.02), 0.03 + 0.03 * (k % 2))
		s(pts, 0.035, KAYU_TUA * r.randf_range(0.7, 1.2), "kering", 5, 0.005)
