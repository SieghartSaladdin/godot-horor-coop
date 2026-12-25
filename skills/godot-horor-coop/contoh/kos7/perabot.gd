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

var w: float
var d: float
var h: float
var t := Transform3D.IDENTITY
var solids := []  # [Transform3D pusat, Vector3 ukuran]
var spots := PackedVector3Array()
var acts := []  # [act, Vector3 pusat, Vector3 ukuran, Basis]
var teks_ := []
var bercak := []  # [Transform3D, jari-jari, warna, sel atlas]
var sembunyi := []  # [nomor, lantai depan, lantai dalam, arah keluar]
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


func tulis(isi: String, x: float, y: float, z: float, tinggi: float, col: Color, rot := Vector3.ZERO, lebar := 0.0) -> void:
	teks_.append([isi, t * Transform3D(Basis.from_euler(rot), Vector3(x, y, z)), tinggi, col, lebar])


func acak(a: Array) -> Variant:
	return a[r.randi() % a.size()]


## Pasang semuanya ke pohon. Mengembalikan node ruang.
func pasang(root: Node3D, badan: StaticBody3D = null) -> void:
	for jenis: String in _mb:
		if _mb[jenis].is_empty():
			continue
		var mi: MeshInstance3D = _mb[jenis].node(root, Level.bahan(jenis))
		if jenis in ["daging", "plastik"]:
			# Jaringan lunak: rata-ratakan normal di titik yang sama supaya tidak bersegi seperti kristal.
			var st := SurfaceTool.new()
			st.create_from(mi.mesh, 0)
			st.generate_normals()
			mi.mesh = st.commit()
			mi.mesh.surface_set_material(0, Level.bahan(jenis))
	if not bercak.is_empty():
		var ku := Level.Kulit.new()
		for e: Array in bercak:
			ku.bercak(e[0], e[1], e[2], e[3])
		ku.pasang(root, "Noda")
	for e: Array in teks_:
		var l := Label3D.new()
		l.text = e[0]
		l.transform = e[1]
		l.font_size = 40
		l.outline_size = 0
		l.pixel_size = e[2] / 40.0
		l.modulate = e[3]
		l.shaded = true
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
	titik(0.0, y + 0.24, 0.85)


## Lemari plastik susun: benda paling kos sedunia.
func lemari_plastik(col: Color) -> void:
	b(0, 0, 0.21, 0.56, 1.16, 0.4, col * 0.75)
	for i in 5:
		var keluar := 0.09 if i == 3 else 0.0
		b(0, 0.05 + i * 0.22, 0.4 + keluar * 0.5, 0.5, 0.19, 0.04 + keluar, col, "kering", 0.97)
		b(0, 0.13 + i * 0.22, 0.43 + keluar, 0.14, 0.03, 0.03, PUTIH)
		if keluar > 0.0:
			b(0.1, 0.22 + i * 0.22, 0.42, 0.26, 0.05, 0.12, Color("b04a5a"), "kering", 0.7, Vector3(0.3, 0.2, 0))
	pad(0, 0.22, 0.56, 0.42, 1.16)
	titik(0.0, 1.18, 0.2)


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
	titik(wx * 0.28, hy + 0.02, dz * 0.55)


func meja_lipat(col: Color) -> void:
	b(0, 0.24, 0.25, 0.62, 0.025, 0.42, col)
	b(0, 0.262, 0.25, 0.5, 0.004, 0.3, col.lerp(Color.WHITE, 0.4))
	for x: float in [-0.25, 0.25]:
		for z: float in [0.09, 0.41]:
			c(x, 0, z, 0.014, 0.014, 0.25, 4, BAJA, "logam")
	pad(0, 0.25, 0.62, 0.42, 0.27)
	titik(0.12, 0.28, 0.25)


func kursi(col: Color, rebah := false) -> void:
	var simpan := t
	if rebah:
		t = t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.2, 0.75))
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
	titik(wx * 0.25, 0.47, 0.17)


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


func kalender(bulan := "MARET 2019") -> void:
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


func bingkai(wx: float, hy: float, isi: Color, orang := 1) -> void:
	b(0, 0, 0.012, wx, hy, 0.022, KAYU_TUA)
	b(0, 0.025, 0.024, wx - 0.05, hy - 0.05, 0.004, isi)
	for i in orang:
		var x := (i - (orang - 1) * 0.5) * wx * 0.26
		b(x, 0.03, 0.028, wx * 0.2, hy * 0.36, 0.003, Color.from_hsv(r.randf(), 0.4, 0.35), "kering", 0.6)
		c(x, hy * 0.55, 0.027, wx * 0.07, wx * 0.07, 0.004, 7, Color("a5805f"), "kering", Vector3(PI / 2, 0, 0))


func gantungan(warna: Array) -> void:
	b(0, 0, 0.02, 0.2 * warna.size() + 0.1, 0.05, 0.03, KAYU)
	for i in warna.size():
		var x := (i - (warna.size() - 1) * 0.5) * 0.2
		var p := r.randf_range(0.5, 0.75)
		b(x, -p + 0.03, 0.07, 0.24, p, 0.07, warna[i], "kering", 0.45, Vector3(0, 0, r.randf_range(-0.05, 0.05)))
		b(x, -p * 0.45, 0.075, 0.34, 0.16, 0.05, (warna[i] as Color) * 0.88, "kering", 0.7)


func kardus(sz := 0.45, tulisan := "") -> void:
	var a := r.randf_range(-0.15, 0.15)
	b(0, 0, sz * 0.4, sz, sz * 0.72, sz * 0.75, KARDUS, "kering", 1.0, Vector3(0, a, 0))
	b(0, sz * 0.72, sz * 0.4, sz * 0.12, 0.006, sz * 0.76, Color("b59a66"), "kering", 1.0, Vector3(0, a, 0))
	if tulisan != "":
		tulis(tulisan, 0.0, sz * 0.36, sz * 0.8 + 0.02, 0.09, HITAM, Vector3(0, a, 0), sz)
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
	titik(0.0, hy + 0.02, 0.16)


func jendela_palsu(gorden: Color, wx := 1.1) -> void:
	b(0, 0.95, 0.02, wx + 0.12, 1.1, 0.04, KAYU_TUA, "kayu")
	b(0, 1.0, 0.045, wx, 1.0, 0.01, Color("10151a"), "basah")
	for i in 6:
		b((i - 2.5) * wx / 6.0, 1.01, 0.052, wx / 7.0, 0.98, 0.012, gorden * (0.8 + 0.25 * (i % 2)), "kering", 1.0, Vector3(0, 0.25 if i % 2 else -0.25, 0))
	b(0, 1.47, 0.065, wx, 0.03, 0.02, KAYU_TUA)
	b(0, 1.0, 0.065, 0.03, 1.0, 0.02, KAYU_TUA)


func cermin(wx := 0.4, hy := 0.6, retak := false) -> void:
	b(0, 0, 0.012, wx, hy, 0.02, KAYU_TUA)
	b(0, 0.03, 0.024, wx - 0.06, hy - 0.06, 0.004, Color("9db1b3"), "logam")
	if retak:
		for i in 6:
			b(0.03, hy * 0.55, 0.028, 0.006, hy * 0.3, 0.002, HITAM, "kering", 0.3, Vector3(0, 0, i * 1.1))


func laptop() -> void:
	b(0, 0, 0.13, 0.33, 0.018, 0.23, HITAM)
	b(0, 0.015, 0.01, 0.33, 0.22, 0.012, HITAM, "kering", 1.0, Vector3(-0.25, 0, 0))
	b(0, 0.019, 0.12, 0.28, 0.004, 0.1, BESI)


func boneka(col: Color) -> void:
	g(0, 0.12, 0.1, Vector3(0.09, 0.11, 0.08), col, "kering", 0.05)
	g(0, 0.28, 0.1, Vector3(0.085, 0.08, 0.08), col, "kering", 0.05)
	for x: float in [-1.0, 1.0]:
		g(x * 0.065, 0.355, 0.1, Vector3(0.03, 0.03, 0.02), col * 0.8, "kering", 0.0, 0)
		g(x * 0.1, 0.14, 0.13, Vector3(0.035, 0.06, 0.035), col * 0.9, "kering", 0.0, 0)
		g(x * 0.05, 0.04, 0.18, Vector3(0.04, 0.035, 0.07), col * 0.9, "kering", 0.0, 0)
		b(x * 0.03, 0.29, 0.175, 0.015, 0.018, 0.012, HITAM)
	b(0, 0.255, 0.18, 0.02, 0.012, 0.012, KARAT)


func gitar() -> void:
	var simpan := t
	t = t * Transform3D(Basis.from_euler(Vector3(-0.16, 0, 0)), Vector3(0, 0, 0.2))
	c(0, 0.17, 0, 0.17, 0.17, 0.08, 10, Color("8a4f22"), "basah", Vector3(PI / 2, 0, 0))
	c(0, 0.41, 0, 0.13, 0.13, 0.08, 10, Color("8a4f22"), "basah", Vector3(PI / 2, 0, 0))
	c(0, 0.31, 0.081, 0.045, 0.045, 0.004, 8, HITAM, "kering", Vector3(PI / 2, 0, 0))
	b(0, 0.5, 0.075, 0.05, 0.5, 0.03, KAYU_TUA)
	b(0, 1.0, 0.07, 0.075, 0.13, 0.025, KAYU_TUA)
	t = simpan


func koper(col: Color) -> void:
	b(0, 0, 0.12, 0.46, 0.62, 0.22, col, "kering", 0.96)
	for x: float in [-0.13, 0.13]:
		b(x, 0, 0.12, 0.03, 0.63, 0.235, col * 0.6)
	b(0, 0.62, 0.1, 0.14, 0.05, 0.03, HITAM)


func mesin_jahit() -> void:
	meja(1.0, 0.48, 0.72)
	b(0, 0.72, 0.24, 0.42, 0.04, 0.17, HITAM)
	b(0.15, 0.76, 0.24, 0.07, 0.2, 0.1, HITAM, "basah")
	b(-0.02, 0.92, 0.24, 0.36, 0.08, 0.09, HITAM, "basah")
	b(-0.17, 0.78, 0.24, 0.05, 0.16, 0.07, HITAM, "basah")
	c(0.2, 0.9, 0.24, 0.07, 0.07, 0.02, 8, BAJA, "logam", Vector3(0, 0, -PI / 2))
	b(-0.12, 0.765, 0.3, 0.5, 0.012, 0.36, Color("a88a20"), "kering", 0.9, Vector3(0.05, 0.2, 0))
	b(-0.3, 0.45, 0.5, 0.34, 0.32, 0.015, Color("a88a20"), "kering", 1.0, Vector3(0.05, 0, 0.1))


func manekin(baju: Color) -> void:
	c(0, 0, 0.25, 0.17, 0.15, 0.03, 8, KAYU_TUA)
	c(0, 0.03, 0.25, 0.02, 0.02, 0.8, 5, KAYU_TUA)
	c(0, 0.8, 0.25, 0.17, 0.12, 0.22, 8, baju)
	c(0, 1.02, 0.25, 0.12, 0.18, 0.25, 8, baju)
	c(0, 1.27, 0.25, 0.18, 0.05, 0.1, 8, baju * 0.95)
	c(0, 1.37, 0.25, 0.05, 0.045, 0.09, 7, LEMAK)
	for i in 7:
		b(r.randf_range(-0.12, 0.12), r.randf_range(0.95, 1.25), 0.42, 0.006, 0.006, 0.05, BAJA, "logam")
	pad(0, 0.25, 0.34, 0.34, 1.5)


func lilin() -> void:
	c(0, 0, 0, 0.05, 0.055, 0.015, 7, PUTIH)
	c(0, 0.015, 0, 0.018, 0.016, 0.09, 6, Color("d8cba0"))
	c(0, 0.11, 0, 0.012, 0.0, 0.04, 5, Color(1.0, 0.72, 0.25), "nyala")


## Kertas yang bisa dibaca. Dipanggil di atas permukaan (datar) atau di dinding (tegak).
func kertas(n: String, tegak: bool, wx := 0.21, hy := 0.29) -> void:
	if tegak:
		b(0, 0, 0.01, wx, hy, 0.008, KERTAS * 1.12, "kering", 1.0, Vector3(0, 0, 0.03))
		for i in 7:
			b(-0.01, hy * (0.82 - i * 0.1), 0.0155, wx * (0.75 if i % 3 else 0.5), 0.006, 0.002, HITAM)
		pakai("note:" + n, 0, hy * 0.5, 0.06, Vector3(maxf(wx, 0.4), maxf(hy, 0.4), 0.14))
	else:
		b(0, 0, 0, wx, 0.012, hy, KERTAS * 1.12, "kering", 1.0, Vector3(0, 0.2, 0))
		for i in 7:
			b(-0.01, 0.012, hy * (-0.36 + i * 0.11), wx * (0.75 if i % 3 else 0.5), 0.002, 0.006, HITAM, "kering", 1.0, Vector3(0, 0.2, 0))
		pakai("note:" + n, 0, 0.08, 0, Vector3(0.4, 0.2, 0.4))


## Genangan/percikan rata di permukaan mendatar, digambar dari atlas darah.png.
func noda(x: float, z: float, jari: float, col := DARAH, y := 0.0) -> void:
	for i in 2:
		var pusat := Vector3(x + r.randf_range(-0.3, 0.3) * jari, y + 0.005 + bercak.size() % 7 * 0.0006, z + r.randf_range(-0.3, 0.3) * jari)
		bercak.append([t * Transform3D(Basis(Vector3.UP, r.randf() * TAU), pusat), jari * (1.5 - i * 0.3), col * r.randf_range(0.8, 1.15), 2 if i == 0 else r.randi() % 2])


func usus(x: float, z: float, y := 0.03) -> void:
	var pts := []
	var p := Vector3(x, y, z)
	var a := r.randf() * TAU
	for i in 11:
		pts.append(p + Vector3(0, 0.02 * (i % 2), 0))
		a += r.randf_range(-1.4, 1.4)
		p += Vector3(cos(a), 0, sin(a)) * 0.09
	s(pts, 0.026, DAGING.lerp(LEMAK, 0.3), "daging", 6)


# ------------------------------------------------------------------ ruang bersama kos

func tv() -> void:
	b(0, 0, 0.25, 1.3, 0.45, 0.45, KAYU, "kayu")
	for x: float in [-0.32, 0.32]:
		b(x, 0.05, 0.48, 0.55, 0.34, 0.02, KAYU_TUA, "kayu")
	b(0, 0.45, 0.25, 0.72, 0.56, 0.42, HITAM)
	b(0, 0.5, 0.06, 0.45, 0.4, 0.1, HITAM)
	b(0.3, 0.54, 0.465, 0.07, 0.36, 0.01, BESI)
	juntai(Vector3(-0.1, 1.0, 0.2), Vector3(-0.35, 1.35, 0.1), -0.02, 0.006, BAJA, "logam", 2)
	juntai(Vector3(0.1, 1.0, 0.2), Vector3(0.35, 1.35, 0.1), -0.02, 0.006, BAJA, "logam", 2)
	pad(0, 0.25, 1.3, 0.47, 0.45)
	pad(0, 0.25, 0.72, 0.42, 1.0)
	titik(0.52, 0.47, 0.3)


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
	titik(wx * 0.2, 0.53, 0.5)


func meja_makan() -> void:
	b(0, 0.7, 0, 1.45, 0.05, 0.8, KAYU, "kayu")
	b(0, 0.75, 0, 1.3, 0.006, 0.7, Color("8a4a3f"))
	for x: float in [-0.64, 0.64]:
		for z: float in [-0.33, 0.33]:
			b(x, 0, z, 0.07, 0.7, 0.07, KAYU_TUA, "kayu")
	pad(0, 0, 1.45, 0.8, 0.75)
	titik(-0.2, 0.78, 0.2)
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


func kompor() -> void:
	b(0, 0, 0.25, 0.68, 0.09, 0.38, BESI, "logam")
	for x: float in [-0.17, 0.17]:
		c(x, 0.09, 0.25, 0.05, 0.05, 0.02, 7, HITAM)
		for i in 4:
			b(x + cos(i * PI / 2) * 0.08, 0.11, 0.25 + sin(i * PI / 2) * 0.08, 0.09, 0.012, 0.012, HITAM, "kering", 1.0, Vector3(0, -i * PI / 2, 0))
		c(x, 0.03, 0.45, 0.022, 0.022, 0.02, 6, HITAM, "kering", Vector3(PI / 2, 0, 0))
	# Panci gosong milik Ratri.
	c(-0.17, 0.125, 0.25, 0.12, 0.13, 0.14, 9, Color("2a2522"), "logam")
	c(-0.17, 0.25, 0.25, 0.115, 0.115, 0.012, 9, HITAM)
	b(-0.36, 0.2, 0.25, 0.14, 0.02, 0.03, HITAM)


func lpg() -> void:
	c(0, 0, 0.16, 0.13, 0.13, 0.05, 8, Color("4d8a3a"))
	c(0, 0.05, 0.16, 0.14, 0.14, 0.2, 8, Color("5d9c44"))
	c(0, 0.25, 0.16, 0.14, 0.07, 0.06, 8, Color("5d9c44"))
	c(0, 0.3, 0.16, 0.08, 0.08, 0.05, 8, Color("4d8a3a"))


func wastafel() -> void:
	b(0, 0, 0.27, 0.5, 0.012, 0.38, BAJA, "logam")
	b(0, 0.012, 0.27, 0.4, 0.004, 0.28, Color("0c0a0a"), "basah")
	s([Vector3(0, 0, 0.06), Vector3(0, 0.22, 0.06), Vector3(0, 0.26, 0.12), Vector3(0, 0.2, 0.2)], 0.014, BAJA, "logam")
	for i in 4:
		c(r.randf_range(-0.13, 0.13), 0.015 + i * 0.012, 0.28, 0.05, 0.09, 0.016, 8, PUTIH)


func ember(col: Color, isi := Color("20262a")) -> void:
	c(0, 0, 0.15, 0.1, 0.14, 0.24, 9, col)
	c(0, 0.205, 0.15, 0.125, 0.125, 0.01, 9, isi, "basah")


func bak_mandi(wx := 1.0, dz := 0.75) -> void:
	var ubin := Color("7fa0a6")
	for x: float in [-1.0, 1.0]:
		b(x * (wx * 0.5 - 0.05), 0, dz * 0.5, 0.1, 0.78, dz, ubin)
	b(0, 0, dz - 0.05, wx, 0.78, 0.1, ubin)
	b(0, 0, 0.05, wx, 0.78, 0.1, ubin)
	b(0, 0.6, dz * 0.5, wx - 0.2, 0.02, dz - 0.2, Color("150a0a"), "basah")
	s([Vector3(0, 1.05, 0.0), Vector3(0, 1.05, 0.14), Vector3(0, 0.98, 0.16)], 0.018, BAJA, "logam")
	b(0, 0.62, 0.16, 0.012, 0.36, 0.012, Color("1a0a0a"), "basah")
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


func panel_listrik() -> void:
	b(0, 1.0, 0.07, 0.62, 0.85, 0.14, BESI, "logam")
	b(0, 1.05, 0.145, 0.54, 0.75, 0.01, Color("2b2d2e"))
	# Pintu terbuka 115 derajat, berputar di engsel sudut kiri depan kotak.
	var buka := deg_to_rad(115.0)
	var arah := Vector3(cos(buka), 0, sin(buka))
	var engsel := Vector3(-0.315, 0, 0.145)
	var daun := engsel + arah * 0.3
	b(daun.x, 1.0, daun.z, 0.6, 0.85, 0.018, BESI, "logam", 1.0, Vector3(0, -buka, 0))
	var pegangan := engsel + arah * 0.53 + Vector3(-arah.z, 0, arah.x) * 0.02
	b(pegangan.x, 1.38, pegangan.z, 0.03, 0.1, 0.03, HITAM, "logam", 1.0, Vector3(0, -buka, 0))
	for y: float in [1.1, 1.66]:
		c(engsel.x, y, engsel.z, 0.012, 0.012, 0.1, 6, BAJA, "logam")
	for i in 3:
		var x := -0.16 + i * 0.16
		b(x, 1.42, 0.16, 0.1, 0.22, 0.03, PUTIH)
		b(x, 1.47, 0.177, 0.05, 0.12, 0.004, HITAM)
	for i in 6:
		b(-0.2 + i * 0.08, 1.18, 0.165, 0.05, 0.1, 0.04, HITAM)
	b(0.2, 1.72, 0.156, 0.04, 0.04, 0.02, Color(0.9, 0.12, 0.08), "nyala")
	for i in 5:
		juntai(Vector3(-0.2 + i * 0.1, 1.85, 0.06), Vector3(-0.35 + i * 0.16, h, 0.05), -0.05, 0.012, acak([HITAM, Color("7a2020"), Color("a08a20")]), "kering", 4)
	juntai(Vector3(-0.16, 1.42, 0.17), Vector3(0.2, 1.08, 0.17), 0.16, 0.008, Color("8a2020"))
	b(0, 0.68, 0.008, 0.5, 0.2, 0.012, Color("c9a227"))
	tulis("BAHAYA\nLISTRIK 380 V", 0, 0.78, 0.017, 0.055, HITAM)
	pakai("panel", 0, 1.4, 0.16, Vector3(0.75, 1.0, 0.34))


func meja_resepsionis(wx: float) -> void:
	b(0, 0, 0.3, wx, 1.0, 0.5, KAYU, "kayu")
	b(0, 1.0, 0.3, wx + 0.1, 0.05, 0.62, KAYU_TUA, "basah")
	b(0, 0.12, 0.56, wx - 0.2, 0.75, 0.02, KAYU_TUA, "kayu")
	tulis("KOS NOMOR 7", 0, 0.55, 0.575, 0.15, Color("c9a65a"))
	tulis("tamu harap lapor", 0, 0.38, 0.575, 0.07, Color("a58a55"))
	pad(0, 0.3, wx + 0.1, 0.62, 1.05)
	titik(wx * 0.3, 1.07, 0.35)
	var simpan := t
	t = simpan * Transform3D(Basis(Vector3.UP, 0.3), Vector3(-wx * 0.25, 1.05, 0.28))
	b(0, 0, 0, 0.34, 0.025, 0.24, Color("5a2f2f"))
	b(0, 0.025, 0, 0.32, 0.01, 0.22, KERTAS)
	t = simpan * Transform3D(Basis(Vector3.UP, PI), Vector3(0.05, 1.05, 0.2))
	b(0, 0, 0, 0.2, 0.07, 0.2, Color("7a2020"))
	b(0, 0.075, 0, 0.25, 0.04, 0.06, Color("7a2020"), "kering", 1.0, Vector3(0, 0.2, 0))
	t = simpan


func rak_kunci() -> void:
	b(0, 0, 0.02, 0.8, 0.55, 0.03, KAYU, "kayu")
	for i in 11:
		var x := -0.3 + (i % 6) * 0.12
		var y := 0.36 if i < 6 else 0.12
		b(x, y, 0.045, 0.02, 0.02, 0.03, BAJA, "logam")
		tulis(str(i + 1), x, y + 0.075, 0.04, 0.05, PUTIH)
		# Kunci 3 dan 7 tidak ada di tempatnya.
		if i != 2 and i != 6:
			b(x, y - 0.08, 0.05, 0.025, 0.08, 0.008, Color("a08a4a"), "logam", 1.0, Vector3(0, 0, r.randf_range(-0.15, 0.15)))


func jam_dinding() -> void:
	c(0, 0, 0.0, 0.16, 0.16, 0.035, 12, KAYU_TUA, "kering", Vector3(PI / 2, 0, 0))
	c(0, 0, 0.03, 0.14, 0.14, 0.01, 12, KERTAS, "kering", Vector3(PI / 2, 0, 0))
	for i in 12:
		b(sin(i * TAU / 12) * 0.115, cos(i * TAU / 12) * 0.115 - 0.01, 0.043, 0.01, 0.02, 0.004, HITAM, "kering", 1.0, Vector3(0, 0, -i * TAU / 12))
	# Berhenti jam sepuluh lewat sedikit, jam listrik dimatikan.
	b(-0.03, 0.0, 0.046, 0.013, 0.075, 0.004, HITAM, "kering", 1.0, Vector3(0, 0, 1.0))
	b(0.01, 0.0, 0.049, 0.008, 0.11, 0.004, HITAM, "kering", 1.0, Vector3(0, 0, -0.2))


func papan_pengumuman() -> void:
	b(0, 1.0, 0.02, 1.3, 0.9, 0.035, KAYU_TUA, "kayu")
	b(0, 1.04, 0.04, 1.22, 0.82, 0.008, Color("7a5f3a"))
	for i in 6:
		b(r.randf_range(-0.5, -0.3) if i < 3 else r.randf_range(0.3, 0.5), 1.1 + (i % 3) * 0.24, 0.048, 0.16, 0.2, 0.004, KERTAS * r.randf_range(0.75, 1.0), "kering", 1.0, Vector3(0, 0, r.randf_range(-0.12, 0.12)))
	var simpan := t
	t = t * Transform3D(Basis.IDENTITY, Vector3(0, 1.22, 0.045))
	kertas("pengumuman", true, 0.34, 0.48)
	t = simpan


func tanaman(mati := true) -> void:
	c(0, 0, 0.2, 0.13, 0.18, 0.28, 8, Color("7a3f2a"))
	c(0, 0.25, 0.2, 0.16, 0.16, 0.02, 8, Color("2a1d14"))
	for i in 7:
		var a := i * 0.9
		var u := r.randf_range(0.35, 0.65)
		s([Vector3(0, 0.26, 0.2), Vector3(cos(a) * 0.12, 0.3 + u, 0.2 + sin(a) * 0.12), Vector3(cos(a) * 0.32, 0.25 + u * (0.6 if mati else 1.1), 0.2 + sin(a) * 0.3)], 0.022, Color("5a4a26") if mati else Color("2f4f2a"), "kering", 4, 0.004)


func mangkuk_kucing() -> void:
	c(0, 0, 0.12, 0.09, 0.075, 0.05, 9, Color("a03a3a"))
	c(0, 0.045, 0.12, 0.062, 0.062, 0.008, 9, Color("3a2a1c"))
	tulis("UANG MUKA", 0, 0.026, 0.215, 0.035, PUTIH)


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
	b(0, wx * 0.09, 0.352, wx * 0.82, wx * 0.6, 0.008, col if menyala else Color("0c1012"), "nyala" if menyala else "basah")
	if menyala:
		for i in 5:
			b(r.randf_range(-0.05, 0.05), wx * (0.15 + i * 0.1), 0.358, wx * 0.7, 0.008, 0.002, col * 0.45, "nyala")


func radio() -> void:
	b(0, 0, 0.08, 0.34, 0.19, 0.12, Color("6a2f24"))
	c(-0.08, 0.1, 0.13, 0.065, 0.065, 0.015, 8, HITAM, "kering", Vector3(PI / 2, 0, 0))
	b(0.09, 0.1, 0.145, 0.12, 0.05, 0.005, Color("b8a868"))
	juntai(Vector3(0.14, 0.19, 0.08), Vector3(0.3, 0.6, 0.06), 0, 0.004, BAJA, "logam", 1)


func motor(col: Color) -> void:
	for z: float in [-0.6, 0.6]:
		c(-0.04, 0.27, z, 0.27, 0.27, 0.08, 12, HITAM, "kering", Vector3(0, 0, -PI / 2))
		c(-0.045, 0.27, z, 0.15, 0.15, 0.09, 8, BAJA, "logam", Vector3(0, 0, -PI / 2))
	b(0, 0.28, 0.02, 0.2, 0.26, 0.42, BESI, "logam")
	b(0, 0.5, 0.32, 0.24, 0.16, 0.75, col, "basah", 0.85, Vector3(0.12, 0, 0))
	b(0, 0.66, 0.28, 0.24, 0.09, 0.66, HITAM, "kering", 0.88)
	b(0, 0.36, -0.36, 0.34, 0.56, 0.08, col, "basah", 0.7, Vector3(-0.3, 0, 0))
	b(0, 0.85, -0.42, 0.2, 0.16, 0.16, col, "basah", 0.8)
	b(0, 0.88, -0.51, 0.13, 0.1, 0.02, Color("a8a48a"), "basah")
	b(0, 0.99, -0.38, 0.62, 0.025, 0.03, HITAM)
	for x: float in [-0.25, 0.25]:
		juntai(Vector3(x, 1.0, -0.38), Vector3(x * 1.2, 1.2, -0.36), 0, 0.007, HITAM, "kering", 1)
		b(x * 1.2, 1.17, -0.36, 0.1, 0.07, 0.015, HITAM)
		b(x * 0.35, 0.26, -0.56, 0.03, 0.5, 0.04, BAJA, "logam", 1.0, Vector3(-0.3, 0, 0))
	b(0, 0.6, 0.72, 0.16, 0.06, 0.05, Color("8a1515"), "basah")
	b(0, 0.42, 0.78, 0.2, 0.1, 0.01, HITAM)
	tulis("B 1407 KS", 0, 0.47, 0.79, 0.045, PUTIH)
	pad(0, 0, 0.5, 1.7, 1.0)


func jemuran(panjang: float) -> void:
	for z: float in [-1.0, 1.0]:
		c(0, 0, z * panjang * 0.5, 0.035, 0.03, 1.9, 6, KARAT, "logam")
		b(0, 1.85, z * panjang * 0.5, 0.7, 0.04, 0.04, KARAT, "logam")
		pad(0, z * panjang * 0.5, 0.1, 0.1, 1.9)
	for x: float in [-0.3, 0.3]:
		juntai(Vector3(x, 1.88, -panjang * 0.5), Vector3(x, 1.88, panjang * 0.5), 0.1, 0.006, PUTIH)
		var z := -panjang * 0.5 + 0.4
		while z < panjang * 0.5 - 0.3:
			var tinggi := r.randf_range(0.5, 0.95)
			var col: Color = acak([Color("c9a227"), PUTIH, Color("56708a"), Color("7a3f4a"), Color("4a5a4a")])
			b(x, 1.78 - tinggi, z, 0.025, tinggi, r.randf_range(0.35, 0.55), col, "kering", 0.85, Vector3(0, 0, r.randf_range(-0.05, 0.05)))
			z += r.randf_range(0.6, 0.95)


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
	for x: float in [-1.0, 1.0]:
		b(x * (lebar * 0.5 - 0.03), 0, dalam * 0.5, 0.05, 2.5, dalam, KARAT, "logam")
		pad(x * (lebar * 0.5 - 0.03), dalam * 0.5, 0.06, dalam, 2.6)
		for i in 5:
			b(x * (lebar * 0.5 - 0.065), 0.0, 0.2 + i * (dalam - 0.4) / 4.0, 0.03, 2.4, 0.06, BESI, "logam")
	b(0, 0, dalam * 0.5, lebar, 0.03, dalam, BESI, "logam")
	b(0, 2.42, dalam * 0.5, lebar, 0.12, dalam, KARAT, "logam")
	b(0, 2.15, dalam - 0.04, lebar, 0.3, 0.1, KARAT, "logam")
	tulis("LIFT BARANG  MAKS 500 KG", 0, 2.32, dalam + 0.02, 0.09, Color("c9a227"))
	tulis("ORANG DILARANG IKUT", 0, 2.21, dalam + 0.02, 0.06, Color("a83a2a"))
	b(0, 2.38, dalam * 0.5, 0.25, 0.03, 0.12, Color(0.9, 0.55, 0.25), "nyala")
	# Bekas seretan yang masuk, tidak ada yang keluar.
	for x: float in [-0.12, 0.1]:
		b(x, 0.032, dalam * 0.55, 0.06, 0.003, dalam * 0.8, DARAH, "basah", 0.8, Vector3(0, x, 0))
	for i in 2:
		juntai(Vector3(-0.2 + i * 0.4, 2.5, dalam * 0.5), Vector3(-0.2 + i * 0.4, h, dalam * 0.5), 0, 0.02, HITAM, "logam", 1)
	b(lebar * 0.5 + 0.12, 1.0, dalam - 0.02, 0.16, 0.3, 0.08, BESI, "logam")
	for y: float in [1.08, 1.2]:
		c(lebar * 0.5 + 0.12, y, dalam + 0.02, 0.025, 0.025, 0.02, 7, Color("a02a1a"), "kering", Vector3(PI / 2, 0, 0))
	pakai(act, 0.05, 1.15, dalam + 0.1, Vector3(lebar + 0.3, 2.0, 0.3))


# ------------------------------------------------------------------ rumah jagal

## Karkas tergantung terbalik; asal (0,0,0) di kait, badan menjuntai ke bawah.
func karkas(orang := false) -> void:
	c(0, -0.45, 0, 0.012, 0.012, 0.5, 5, BESI, "logam")
	s([Vector3(0, -0.45, 0), Vector3(0.06, -0.52, 0), Vector3(0.05, -0.62, 0), Vector3(-0.03, -0.62, 0)], 0.014, BAJA, "logam", 5, 0.005)
	var kaki := 0.55
	for x: float in [-1.0, 1.0]:
		s([Vector3(x * 0.03, -0.52, 0), Vector3(x * 0.1, -0.52 - kaki * 0.5, 0.02), Vector3(x * 0.13, -0.62 - kaki, 0)], 0.045, LEMAK if orang else DAGING, "daging", 6, 0.12)
	var y := -0.62 - kaki
	g(0, y - 0.28, 0, Vector3(0.25, 0.42, 0.2), DAGING, "daging", 0.12, 2)
	g(0.02, y - 0.72, 0.02, Vector3(0.27, 0.34, 0.22), DAGING * 0.9, "daging", 0.15, 2)
	# Rongga terbuka dengan rusuk.
	g(0, y - 0.6, 0.16, Vector3(0.11, 0.4, 0.09), Color("1d0406"), "basah", 0.05)
	for i in 6:
		for x: float in [-1.0, 1.0]:
			var yy := y - 0.38 - i * 0.085
			s([Vector3(x * 0.07, yy, 0.235), Vector3(x * 0.17, yy - 0.02, 0.21), Vector3(x * 0.25, yy - 0.05, 0.08)], 0.013, TULANG, "basah", 4, 0.008)
	for i in 3:
		g(r.randf_range(-0.18, 0.18), y - r.randf_range(0.1, 0.8), 0.13, Vector3(0.09, 0.13, 0.06), LEMAK, "basah", 0.2)
	if orang:
		for x: float in [-1.0, 1.0]:
			s([Vector3(x * 0.24, y - 0.85, 0), Vector3(x * 0.3, y - 1.1, 0.04), Vector3(x * 0.27, y - 1.35, 0.07)], 0.055, LEMAK, "basah", 6, 0.025)
	else:
		for x: float in [-1.0, 1.0]:
			s([Vector3(x * 0.2, y - 0.95, 0.02), Vector3(x * 0.19, y - 1.2, 0.06)], 0.075, DAGING, "daging", 6, 0.04)
	b(0, y - 1.08, 0.02, 0.1, 0.08, 0.1, TULANG, "basah", 0.7)


## Tubuh terbungkus plastik di ruang pendingin; asal di kait.
func bungkusan() -> void:
	var plastik := Color(0.80, 0.88, 0.92)
	c(0, -0.5, 0, 0.012, 0.012, 0.55, 5, BESI, "logam")
	for x: float in [-0.07, 0.07]:
		s([Vector3(x * 0.4, -0.6, 0), Vector3(x, -1.0, 0.02), Vector3(x * 1.2, -1.4, 0)], 0.05, LEMAK * 0.8, "kering", 6, 0.085)
	g(0, -1.7, 0, Vector3(0.17, 0.36, 0.12), LEMAK * 0.75, "kering", 0.1)
	g(0, -2.2, 0.02, Vector3(0.09, 0.13, 0.1), LEMAK * 0.7, "kering", 0.05)
	g(0, -0.75, 0, Vector3(0.12, 0.2, 0.11), plastik, "plastik", 0.1)
	g(0, -1.25, 0, Vector3(0.2, 0.55, 0.17), plastik, "plastik", 0.14, 2)
	g(0, -1.8, 0.01, Vector3(0.24, 0.42, 0.18), plastik, "plastik", 0.12, 2)
	g(0, -2.24, 0.02, Vector3(0.12, 0.15, 0.13), plastik, "plastik", 0.1)
	for i in 5:
		var y := -0.9 - i * 0.27
		s([Vector3(-0.21, y, 0.04), Vector3(-0.1, y - 0.03, 0.185), Vector3(0.1, y + 0.02, 0.19), Vector3(0.22, y, 0.04)], 0.012, Color("8a9294"), "basah", 4)
	# Wajah yang menekan plastik dari dalam, dan darah yang mengumpul di bawah.
	for x: float in [-0.045, 0.045]:
		g(x, -2.27, 0.135, Vector3(0.02, 0.012, 0.012), Color("4a3c3c"), "kering", 0.1)
	g(0, -2.17, 0.14, Vector3(0.03, 0.03, 0.012), Color("3a1c1c"), "kering", 0.2)
	g(0.02, -2.36, 0.02, Vector3(0.08, 0.05, 0.08), DARAH, "basah", 0.1)


func rel_kait(panjang: float, n: int) -> void:
	b(0, h - 0.18, 0, panjang, 0.09, 0.07, KARAT, "logam")
	for i in ceili(panjang / 2.0) + 1:
		b(-panjang * 0.5 + i * panjang / ceili(panjang / 2.0), h - 0.12, 0, 0.05, 0.12, 0.05, BESI, "logam")
	for i in n:
		var x := -panjang * 0.5 + (i + 0.5) * panjang / n + r.randf_range(-0.2, 0.2)
		s([Vector3(x, h - 0.18, 0), Vector3(x, h - 0.5, 0), Vector3(x + 0.06, h - 0.6, 0), Vector3(x + 0.04, h - 0.7, 0), Vector3(x - 0.04, h - 0.68, 0)], 0.013, BAJA, "logam", 4, 0.004)


func meja_potong(wx := 1.7, dz := 0.75) -> void:
	b(0, 0.8, 0, wx, 0.05, dz, BAJA, "logam")
	for z: float in [-1.0, 1.0]:
		b(0, 0.85, z * (dz * 0.5 - 0.02), wx, 0.04, 0.03, BAJA, "logam")
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b(x * (wx * 0.5 - 0.07), 0, z * (dz * 0.5 - 0.07), 0.05, 0.8, 0.05, BESI, "logam")
	b(0, 0.25, 0, wx - 0.1, 0.03, dz - 0.1, BESI, "logam")
	noda(-0.15, 0, 0.45, DARAH, 0.851)
	g(-0.3, 0.92, 0.02, Vector3(0.28, 0.1, 0.17), DAGING, "daging", 0.25)
	g(0.12, 0.89, -0.1, Vector3(0.12, 0.06, 0.1), LEMAK, "basah", 0.25)
	s([Vector3(-0.1, 0.9, 0.12), Vector3(0.14, 0.9, 0.2), Vector3(0.36, 0.88, 0.15)], 0.03, TULANG, "basah", 5, 0.02)
	golok(0.5, 0.86, 0.05)
	pad(0, 0, wx, dz, 0.86)
	titik(wx * 0.36, 0.88, -0.15)


func golok(x: float, y: float, z: float) -> void:
	b(x, y, z, 0.3, 0.012, 0.13, BAJA, "logam", 0.95, Vector3(0, 0.5, 0))
	b(x + 0.18, y, z - 0.12, 0.15, 0.025, 0.035, KAYU_TUA, "kering", 1.0, Vector3(0, 0.5, 0))
	b(x - 0.02, y + 0.012, z + 0.03, 0.22, 0.002, 0.05, DARAH, "basah", 0.9, Vector3(0, 0.5, 0))


func ban_berjalan(panjang: float) -> void:
	b(0, 0.55, 0, panjang, 0.07, 0.6, Color("26231f"), "basah")
	for z: float in [-0.33, 0.33]:
		b(0, 0.5, z, panjang, 0.16, 0.05, BESI, "logam")
	var n := floori(panjang / 0.35)
	for i in n:
		c(-panjang * 0.5 + (i + 0.5) * panjang / n, 0.53, -0.3, 0.035, 0.035, 0.6, 6, BAJA, "logam", Vector3(PI / 2, 0, 0))
	for i in ceili(panjang / 1.6) + 1:
		var x := -panjang * 0.5 + 0.1 + i * (panjang - 0.2) / ceili(panjang / 1.6)
		b(x, 0, 0, 0.07, 0.5, 0.6, KARAT, "logam")
	pad(0, 0, panjang, 0.72, 0.66)


## Potongan di atas ban: jelas bukan sapi.
func potongan(jenis: int) -> void:
	match jenis:
		0:  # kaki bersepatu
			s([Vector3(-0.25, 0.08, 0), Vector3(0, 0.09, 0.03), Vector3(0.24, 0.06, 0)], 0.075, LEMAK, "basah", 7, 0.045)
			b(0.3, 0.0, 0, 0.12, 0.1, 0.24, Color("2f4a6a"), "kering", 0.85)
			g(-0.27, 0.08, 0, Vector3(0.03, 0.07, 0.07), DARAH, "basah", 0.2)
		1:  # lengan
			s([Vector3(-0.25, 0.05, 0), Vector3(0, 0.06, 0.05), Vector3(0.2, 0.04, -0.02)], 0.05, LEMAK, "basah", 6, 0.03)
			for i in 4:
				s([Vector3(0.22, 0.035, -0.04 + i * 0.02), Vector3(0.31, 0.06, -0.05 + i * 0.025), Vector3(0.33, 0.02, -0.05 + i * 0.025)], 0.01, LEMAK, "basah", 4)
			g(-0.27, 0.05, 0, Vector3(0.025, 0.05, 0.05), DARAH, "basah", 0.2)
		2:
			g(0, 0.09, 0, Vector3(0.22, 0.11, 0.17), DAGING, "daging", 0.3)
			usus(0.1, 0.1, 0.05)
		3:  # rusuk
			for i in 5:
				s([Vector3(-0.2 + i * 0.1, 0.02, -0.18), Vector3(-0.2 + i * 0.1, 0.16, -0.05), Vector3(-0.2 + i * 0.1, 0.12, 0.17)], 0.015, TULANG, "basah", 4)
			g(0, 0.06, -0.08, Vector3(0.24, 0.06, 0.1), DAGING, "daging", 0.25)


func drum(col: Color, isi := "") -> void:
	c(0, 0, 0.3, 0.28, 0.28, 0.85, 10, col, "logam")
	for y: float in [0.0, 0.28, 0.56, 0.82]:
		c(0, y, 0.3, 0.292, 0.292, 0.03, 10, col * 0.8, "logam")
	if isi == "jeroan":
		c(0, 0.84, 0.3, 0.26, 0.26, 0.02, 10, DARAH, "basah")
		usus(-0.1, 0.25, 0.88)
		g(0.08, 0.88, 0.36, Vector3(0.1, 0.05, 0.08), DAGING, "daging", 0.3)
	pad(0, 0.3, 0.56, 0.56, 0.87)


func gergaji() -> void:
	b(0, 0, 0.3, 0.75, 0.85, 0.5, BESI, "logam")
	b(0, 0.85, 0.32, 0.95, 0.04, 0.62, BAJA, "logam")
	b(0.32, 0.85, 0.2, 0.12, 0.95, 0.16, Color("5a6a5a"), "logam")
	b(0.05, 1.72, 0.2, 0.62, 0.22, 0.18, Color("5a6a5a"), "logam")
	b(-0.12, 0.89, 0.22, 0.02, 0.85, 0.03, BAJA, "logam")
	noda(-0.12, 0.4, 0.26, DARAH, 0.891)
	pad(0, 0.32, 0.95, 0.62, 1.5)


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


func rak_senapan() -> void:
	b(0, 0.55, 0.03, 1.2, 1.15, 0.05, Color("a58c66"), "kayu")
	b(0, 0.62, 0.12, 1.2, 0.1, 0.16, KAYU, "kayu")
	b(0, 1.35, 0.1, 1.2, 0.07, 0.1, KAYU, "kayu")
	for i in 4:
		var x := -0.42 + i * 0.28
		c(x, 1.05, 0.13, 0.018, 0.016, 0.68, 6, HITAM)
		c(x, 1.0, 0.16, 0.017, 0.017, 0.45, 6, HITAM)
		b(x, 0.98, 0.14, 0.05, 0.14, 0.06, HITAM)
		b(x, 1.14, 0.165, 0.055, 0.16, 0.05, KAYU_TUA)
		b(x, 0.7, 0.135, 0.055, 0.36, 0.05, KAYU, "kayu", 0.7)
	b(0, 0.3, 0.16, 1.1, 0.03, 0.28, KAYU, "kayu")
	for i in 5:
		b(-0.4 + i * 0.2, 0.33, 0.16, 0.13, 0.08, 0.1, Color("8a2a1f"))
	tulis("UNTUK SAPI YANG LEPAS", 0, 1.76, 0.03, 0.08, PUTIH)
	pakai("rak", 0, 1.05, 0.2, Vector3(1.3, 1.3, 0.45))


## Katup besar di pipa merah: roda jari-jari enam.
func katup(act: String, nomor: String) -> void:
	c(0, 0, 0.22, 0.13, 0.13, h, 9, Color("7a2a20"), "logam")
	for y: float in [0.55, 1.5, 2.5]:
		c(0, y, 0.22, 0.18, 0.18, 0.08, 9, KARAT, "logam")
	c(0, 1.1, 0.22, 0.2, 0.2, 0.24, 9, Color("8a3226"), "logam")
	c(0, 1.22, 0.38, 0.04, 0.04, 0.2, 6, BAJA, "logam", Vector3(PI / 2, 0, 0))
	var pts := []
	for i in 13:
		pts.append(Vector3(cos(TAU * i / 12.0) * 0.24, 1.22 + sin(TAU * i / 12.0) * 0.24, 0.56))
	s(pts, 0.024, Color("b03020"), "logam", 5)
	for i in 3:
		b(0, 1.205, 0.56, 0.46, 0.03, 0.025, Color("b03020"), "logam", 1.0, Vector3(0, 0, PI * i / 3.0))
	c(0.24, 1.62, 0.3, 0.1, 0.1, 0.05, 9, PUTIH, "kering", Vector3(PI / 2, 0, 0))
	b(0.24, 1.61, 0.353, 0.01, 0.08, 0.004, Color("a02020"), "kering", 1.0, Vector3(0, 0, -0.9))
	tulis("KATUP " + nomor, 0, 1.85, 0.37, 0.13, Color("d8c060"))
	pad(0, 0.24, 0.4, 0.44, 2.4)
	pakai(act, 0, 1.22, 0.42, Vector3(0.7, 0.8, 0.5))


func pipa(a: Vector3, e: Vector3, jari := 0.07, col := KARAT) -> void:
	s([a, e], jari, col, "logam", 7)
	var n := maxi(1, floori(a.distance_to(e) / 2.0))
	var arah := (e - a).normalized()
	for i in n:
		var p := a.lerp(e, (i + 0.5) / n)
		s([p - arah * 0.05, p + arah * 0.05], jari * 1.35, col * 0.85, "logam", 7)


func generator() -> void:
	b(0, 0, 0.55, 2.0, 0.14, 0.95, SEMEN)
	b(-0.25, 0.14, 0.55, 1.3, 0.8, 0.75, Color("4d5f50"), "logam", 0.95)
	c(0.42, 0.55, 0.55, 0.36, 0.36, 0.45, 12, BESI, "logam", Vector3(0, 0, -PI / 2))
	c(0.87, 0.55, 0.55, 0.14, 0.14, 0.08, 9, BAJA, "logam", Vector3(0, 0, -PI / 2))
	for i in 6:
		b(-0.75 + i * 0.2, 0.3, 0.935, 0.1, 0.45, 0.02, HITAM)
	s([Vector3(-0.5, 0.9, 0.5), Vector3(-0.5, 1.6, 0.5), Vector3(-0.5, h, 0.3)], 0.08, KARAT, "logam", 7)
	b(-0.1, 0.95, 0.5, 0.4, 0.25, 0.2, BESI, "logam")
	for i in 3:
		c(-0.22 + i * 0.13, 1.1, 0.6, 0.045, 0.045, 0.015, 8, PUTIH, "kering", Vector3(PI / 2, 0, 0))
	pad(0, 0.55, 2.0, 0.95, 0.94)
	titik(0.6, 0.94, 0.55)


func bak_cuci() -> void:
	b(0, 0, 0.4, 1.7, 0.12, 0.75, SEMEN)
	for x: float in [-0.8, 0.0, 0.8]:
		b(x, 0.12, 0.4, 0.09, 0.66, 0.75, SEMEN)
	for z: float in [0.05, 0.74]:
		b(0, 0.12, z, 1.7, 0.66, 0.09, SEMEN)
	b(0, 0.55, 0.4, 1.5, 0.02, 0.62, Color("3a0c0c"), "basah")
	for i in 5:
		b(r.randf_range(-0.6, 0.6), 0.55, r.randf_range(0.25, 0.55), 0.3, 0.06, 0.2, acak([PUTIH, Color("8a7a70"), Color("6a3030")]), "basah", 0.6, Vector3(0.1, r.randf() * 3, 0.1))
	for x: float in [-0.4, 0.4]:
		s([Vector3(x, 1.15, 0), Vector3(x, 1.15, 0.2), Vector3(x, 1.05, 0.22)], 0.02, BAJA, "logam")
	pad(0, 0.4, 1.7, 0.78, 0.78)
	titik(0.0, 0.8, 0.74)


func kandang(wx: float, dz: float, hy := 1.3) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [0.02, dz - 0.02]:
			b(x * (wx * 0.5 - 0.02), 0, z, 0.05, hy, 0.05, KARAT, "logam")
	for y: float in [0.0, hy - 0.05]:
		b(0, y, dz - 0.02, wx, 0.05, 0.05, KARAT, "logam")
		b(0, y, 0.02, wx, 0.05, 0.05, KARAT, "logam")
		for x: float in [-1.0, 1.0]:
			b(x * (wx * 0.5 - 0.02), y, dz * 0.5, 0.05, 0.05, dz, KARAT, "logam")
	var n := floori(wx / 0.14)
	for i in n:
		b(-wx * 0.5 + (i + 0.5) * wx / n, 0, dz - 0.02, 0.018, hy, 0.018, BESI, "logam", 1.0, Vector3(0, 0, 0.0 if i % 5 else 0.06))
	n = floori(dz / 0.14)
	for i in n:
		for x: float in [-1.0, 1.0]:
			b(x * (wx * 0.5 - 0.02), 0, (i + 0.5) * dz / n, 0.018, hy, 0.018, BESI, "logam")
	for i in floori(wx / 0.2):
		b(-wx * 0.5 + (i + 0.5) * 0.2, hy - 0.03, dz * 0.5, 0.02, 0.02, dz, BESI, "logam")
	b(0, 0, dz * 0.5, wx - 0.1, 0.05, dz - 0.1, Color("6a5a30"), "kering", 0.95)
	pad(0, dz * 0.5, wx, dz, hy)
	titik(0.0, hy + 0.02, dz - 0.2)


func jerami(x: float, z: float, jari: float) -> void:
	for i in 14:
		var a := r.randf() * TAU
		var q := sqrt(r.randf()) * jari
		b(x + cos(a) * q, r.randf() * 0.03, z + sin(a) * q, 0.35, 0.012, 0.03, Color("8a7638") * r.randf_range(0.7, 1.1), "kering", 1.0, Vector3(0, r.randf() * PI, 0))


func tungku() -> void:
	b(0, 0, 0.75, 2.6, 2.2, 1.4, Color("5a3a2e"), "bata", 0.94)
	b(0, 2.2, 0.75, 1.5, h - 2.2, 0.95, Color("4a3228"), "bata", 0.8)
	for x: float in [-1.0, 1.0]:
		b(x * 0.72, 0.45, 1.46, 0.2, 1.25, 0.12, BESI, "logam")
	b(0, 1.68, 1.46, 1.66, 0.2, 0.14, BESI, "logam")
	b(0, 0.35, 1.48, 1.66, 0.14, 0.2, BESI, "logam")
	b(0, 0.49, 1.44, 1.24, 1.2, 0.05, Color("0a0302"))
	for i in 6:
		b(-0.5 + i * 0.2, 0.49, 1.5, 0.035, 1.2, 0.035, HITAM, "logam")
	for i in 9:
		g(r.randf_range(-0.5, 0.5), 0.56, 1.44, Vector3(0.12, 0.07, 0.06), Color(0.75, 0.16, 0.03) if i % 2 else Color("1a100c"), "nyala" if i % 2 else "kering", 0.25)
	b(1.0, 0.0, 1.6, 0.5, 0.1, 0.4, Color("4a4642"), "kering", 0.4)
	for i in 4:
		s([Vector3(0.85 + i * 0.1, 0.1, 1.5), Vector3(0.95 + i * 0.08, 0.13, 1.75)], 0.018, TULANG, "kering", 4)
	pad(0, 0.75, 2.6, 1.45, 2.4)


func tuas() -> void:
	b(0, 0, 0.12, 0.42, 1.0, 0.24, BESI, "logam")
	b(0, 0.95, 0.13, 0.46, 0.06, 0.28, Color("a08a20"), "logam")
	b(0, 0.7, 0.245, 0.08, 0.28, 0.01, HITAM)
	s([Vector3(0, 0.9, 0.2), Vector3(0, 1.3, 0.42)], 0.025, BAJA, "logam", 6)
	g(0, 1.33, 0.44, Vector3(0.06, 0.06, 0.06), Color("a81a14"), "basah", 0.0)
	b(0.13, 0.55, 0.245, 0.05, 0.09, 0.01, Color("c0a040"), "logam")
	tulis("TUNGKU\nPUTAR KUNCI, TARIK TUAS", 0, 1.62, 0.03, 0.08, Color("d8c060"))
	pad(0, 0.13, 0.46, 0.28, 1.0)
	pakai("tuas", 0, 1.05, 0.25, Vector3(0.6, 0.9, 0.5))


func konsol(wx: float) -> void:
	b(0, 0, 0.3, wx, 0.72, 0.55, Color("4a524e"), "logam")
	b(0, 0.7, 0.36, wx, 0.07, 0.62, Color("5c6660"), "logam", 1.0, Vector3(0.16, 0, 0))
	for i in floori(wx / 0.1):
		var x := -wx * 0.5 + 0.07 + i * 0.1
		b(x, 0.79, 0.4, 0.035, 0.03, 0.035, acak([Color("a02a1a"), Color("a08a20"), PUTIH, HITAM]), "kering", 0.8)
		if i % 3 == 0:
			b(x, 0.76, 0.52, 0.02, 0.02, 0.02, acak([Color(0.9, 0.15, 0.1), Color(0.2, 0.8, 0.3)]), "nyala")
	# Mikrofon interkom.
	c(-wx * 0.15, 0.8, 0.3, 0.06, 0.05, 0.03, 8, HITAM)
	juntai(Vector3(-wx * 0.15, 0.82, 0.3), Vector3(-wx * 0.15, 1.1, 0.48), -0.05, 0.01, BAJA, "logam", 4)
	g(-wx * 0.15, 1.11, 0.5, Vector3(0.035, 0.035, 0.05), HITAM, "kering", 0.0, 0)
	pad(0, 0.31, wx, 0.6, 0.85)
	titik(wx * 0.32, 0.86, 0.34)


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
	titik(0.0, 1.34, 0.28)


func mesin_tik() -> void:
	b(0, 0, 0.17, 0.36, 0.1, 0.32, Color("2c3a34"), "kering", 0.9)
	b(0, 0.1, 0.1, 0.34, 0.07, 0.12, Color("2c3a34"))
	c(-0.21, 0.19, 0.09, 0.025, 0.025, 0.42, 7, HITAM, "kering", Vector3(0, 0, -PI / 2))
	b(0, 0.18, 0.08, 0.21, 0.2, 0.005, KERTAS, "kering", 1.0, Vector3(-0.15, 0, 0))
	for y in 3:
		for x in 8:
			b(-0.13 + x * 0.037, 0.085, 0.21 + y * 0.035, 0.02, 0.025, 0.02, PUTIH)


func troli(isi := true) -> void:
	b(0, 0.28, 0, 0.65, 0.42, 1.05, BESI, "logam", 1.06)
	b(0, 0.7, 0, 0.6, 0.012, 0.98, HITAM)
	for x: float in [-0.27, 0.27]:
		for z: float in [-0.42, 0.42]:
			c(x - 0.025, 0.1, z, 0.1, 0.1, 0.05, 8, HITAM, "kering", Vector3(0, 0, -PI / 2))
			b(x, 0.12, z, 0.03, 0.18, 0.03, BAJA, "logam")
	s([Vector3(-0.27, 0.6, 0.52), Vector3(-0.27, 1.0, 0.68), Vector3(0.27, 1.0, 0.68), Vector3(0.27, 0.6, 0.52)], 0.02, BAJA, "logam", 5)
	if isi:
		for i in 5:
			g(r.randf_range(-0.18, 0.18), 0.72, r.randf_range(-0.35, 0.35), Vector3(0.15, 0.1, 0.16), acak([DAGING, LEMAK, DARAH]), "daging", 0.3)
	pad(0, 0, 0.66, 1.15, 0.8)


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


func celemek_gantung(n: int) -> void:
	b(0, 0, 0.02, n * 0.4, 0.05, 0.03, KAYU_TUA)
	for i in n:
		var x := (i - (n - 1) * 0.5) * 0.38
		b(x, -1.05, 0.06, 0.34, 1.0, 0.03, Color("a39a86"), "kering", 0.6)
		b(x + 0.02, -0.95, 0.078, 0.24, 0.6, 0.006, DARAH, "basah", 0.5)


# ------------------------------------------------------------------ daging dan sarang

## Lubang di dinding dengan bibir daging. Kedalaman dipalsukan: cakram gelap bertingkat di dalam gundukan.
func lubang(act: String, jari: Vector2, cahaya: Color) -> void:
	var cy := jari.y + 0.12
	for i in 10:
		var k := 1.0 - i * 0.085
		var col := Color("2a0608").lerp(Color("050102"), i / 9.0)
		if cahaya.a > 0.0:
			col = Color("1a0608").lerp(cahaya, pow(i / 9.0, 1.6))
		m("nyala").cyl(t * Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(jari.x, jari.y, 1.0)), Vector3(0, cy, 0.04 + i * 0.008)), k, k, 0.006, 16, col)
	var n := 17
	for i in n:
		var a := TAU * i / n
		var q := r.randf_range(0.17, 0.27)
		g(cos(a) * (jari.x + 0.07), maxf(cy + sin(a) * (jari.y + 0.05), 0.05), 0.08, Vector3(q, q, q * 0.8), DAGING * r.randf_range(0.55, 1.0), "daging", 0.3)
	for i in 9:
		var a := TAU * i / 9.0 + 0.2
		s([Vector3(cos(a) * jari.x * 0.92, cy + sin(a) * jari.y * 0.92, 0.1), Vector3(cos(a) * (jari.x + 0.1), cy + sin(a) * (jari.y + 0.1), 0.24), Vector3(cos(a) * (jari.x + 0.6), maxf(cy + sin(a) * (jari.y + 0.5), 0.02), 0.06), Vector3(cos(a + 0.2) * (jari.x + 1.1), maxf(cy + sin(a + 0.2) * (jari.y + 0.9), 0.02), 0.02)], 0.055, DAGING * 0.8, "daging", 6, 0.015)
	# Pecahan ubin yang terdorong keluar.
	if cahaya.a == 0.0:
		for i in 12:
			b(r.randf_range(-1.1, 1.1), 0, r.randf_range(0.25, 0.8), 0.16, 0.03, 0.14, Color("a5a698"), "kering", 1.0, Vector3(r.randf_range(-0.3, 0.3), r.randf() * 3, 0))
	noda(0, 0.6, 0.6)
	pakai(act, 0, cy, 0.25, Vector3(jari.x * 2.2, jari.y * 2.1, 0.6))


func akar(n: int, panjang: float, y := 0.0) -> void:
	for i in n:
		var a := (i + r.randf()) / n * PI
		var pts := []
		var p := Vector3(0, 0, 0.02)
		for k in 6:
			pts.append(p)
			a += r.randf_range(-0.5, 0.5)
			p += Vector3(cos(a), sin(a) if y > 0.0 or p.y > 0.0 else absf(sin(a)), 0.0) * panjang / 6.0
			p.z = 0.02 + 0.03 * (k % 2)
		s(pts, 0.04, DAGING * 0.75, "daging", 5, 0.006)
	g(0, 0.02, 0.02, Vector3(0.16, 0.14, 0.08), DAGING, "daging", 0.3)


func rusuk(lebar: float, tinggi: float) -> void:
	for x: float in [-1.0, 1.0]:
		var pts := []
		var condong := r.randf_range(-0.25, 0.25)
		var ujung := r.randf_range(0.68, 0.86)
		for i in 9:
			var a := i / 8.0 * PI * 0.5 * ujung
			pts.append(Vector3(x * (cos(a) * lebar * 0.5 + sin(a * 2.0) * 0.12), sin(a) * tinggi, condong * sin(a)))
		s(pts, 0.17, TULANG * r.randf_range(0.5, 0.7), "basah", 7, 0.025)
		for i in 3:
			g(pts[1 + i * 2].x, pts[1 + i * 2].y, pts[1 + i * 2].z, Vector3(0.14, 0.2, 0.14) * r.randf_range(0.7, 1.2), DAGING * 0.7, "daging", 0.35)
		g(x * lebar * 0.5, 0.05, 0, Vector3(0.28, 0.25, 0.26), DAGING * 0.8, "daging", 0.3)


func kuncup(tinggi: float, col := Color("f0dcc0")) -> void:
	g(0, tinggi * 0.5, 0, Vector3(tinggi * 0.33, tinggi * 0.5, tinggi * 0.33), col, "daging", 0.12, 2)
	for i in 5:
		var a := TAU * i / 5.0
		s([Vector3(cos(a) * tinggi * 0.5, 0.02, sin(a) * tinggi * 0.5), Vector3(cos(a) * tinggi * 0.34, tinggi * 0.35, sin(a) * tinggi * 0.34), Vector3(cos(a) * tinggi * 0.1, tinggi * 1.0, sin(a) * tinggi * 0.1)], 0.035, DAGING * 0.7, "daging", 5, 0.012)


func tiang_daging(jari: float) -> void:
	var pts := []
	for i in 7:
		pts.append(Vector3(sin(i * 1.3) * 0.12, i * h / 6.0, cos(i * 1.7) * 0.12))
	s(pts, jari * 0.8, DAGING * 0.75, "daging", 9, jari * 0.65)
	g(0, 0.1, 0, Vector3(jari * 1.35, 0.45, jari * 1.35), DAGING * 0.7, "daging", 0.25, 2)
	g(0, h - 0.1, 0, Vector3(jari * 1.7, 0.6, jari * 1.7), DAGING * 0.7, "daging", 0.25, 2)
	for i in 4:
		var a := i * 1.6
		s([Vector3(cos(a) * jari * 1.2, 0.1, sin(a) * jari * 1.2), Vector3(cos(a + 1) * jari, h * 0.4, sin(a + 1) * jari), Vector3(cos(a + 2.2) * jari * 1.1, h * 0.9, sin(a + 2.2) * jari * 1.1)], 0.05, Color("8a6a80"), "daging", 5)
	pad(0, 0, jari * 1.9, jari * 1.9, h)
