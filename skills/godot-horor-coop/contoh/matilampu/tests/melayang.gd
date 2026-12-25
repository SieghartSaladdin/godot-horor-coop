extends Node3D
## Audit benda melayang: setiap perabot dipecah jadi gugus yang menyatu, lalu dicek apakah ia benar-benar berdiri di
## sesuatu, menempel di dinding, atau tergantung di plafon; juga titik item, kertas, dan tulisan.
## godot --headless --path . res://tests/melayang.tscn -- [--area=atas|galeri|dasar|atap]
## Foto dari tinggi mata: tests/diam.sh res://tests/melayang.tscn -- --area=atas --foto=/folder [--lihat=x,y,z;x,y,z]

const KULIT := 1 << 20
const BENDA := 1 << 21
const RAPAT := 0.02    # celah terbesar yang masih terlihat menempel
const TEMBUS := 0.035    # sedalam ini terbenam sudah kelihatan
## Yang memang begitu: [potongan baris level.gd, jenis temuan yang diabaikan, alasan].
const BOLEH := [
	["\"lumpur\"", "melayang tertanam tembus_dinding tembus_benda", "gundukan lumpur di lantai yang tidak rata"],
	["muka_rumah(", "tembus_dinding tembus_benda", "rumah separuh tertelan dinding lumpur"],
	["gapura(", "tembus_dinding", "tiang gapura separuh tertelan dinding lumpur"],
	["p.di(x, z).b(0, 0, 0, 0.18, h", "tembus_dinding", "tiang balai separuh tertelan dinding lumpur"],
	["P.SEMEN", "tembus_dinding tembus_benda", "tembok, pagar, dan atap luar saling bersambung; puing beton"],
	["\"bata\"", "tembus_dinding tembus_benda", "tembok luar saling bersambung"],
	["pipa(", "tembus_dinding", "pipa menembus dinding ke ruang sebelah"],
	["lift(", "tembus_benda", "gerbang gunting masuk ke ambang lift"],
	["akar(", "tembus_dinding tembus_benda", "akar menembus dinding"],
	["lubang(", "tembus_dinding tembus_benda", "bibir lubang tertanam di dinding"],
	["tumpukan_saringan(", "melayang menjorok tembus_dinding tembus_benda", "rongsokan kusut yang tersangkut di kisi"],
	["p.di(8.0, 8.0)", "melayang dinding_sebagian tembus_dinding tembus_benda", "akar Simpul yang menjalar di plafon dan lantai"],
]

## Sebuah bagian cembung: titik, arah sisi, dan arah rusuk untuk uji sumbu pemisah.
class Bagian:
	var titik := PackedVector3Array()
	var segitiga := PackedVector3Array()
	var sisi: Array[Vector3] = []
	var rusuk: Array[Vector3] = []
	var kotak: AABB


class Gugus:
	var asal := ""
	var ruang := ""
	var hadap := Basis.IDENTITY
	var bagian: Array[Bagian] = []
	var segitiga := PackedVector3Array()
	var kotak: AABB
	var badan: StaticBody3D
	var nomor := 0    # gugus dari satu penempatan yang sama bernomor sama


## Perabot yang mencatat batas tiap penempatan supaya bentuknya bisa dipisah lagi setelah digabung.
class Catat extends Perabot:
	var catatan := []    # [Transform3D, asal, {jenis: banyak titik saat itu}]
	var ikut := []    # [indeks catatan, nama, Perabot] dari lepas()
	var pohon: Node3D

	func di(x: float, z: float, rot := 0.0, y := 0.0) -> Perabot:
		super(x, z, rot, y)
		var asal := "?"
		for jejak in Engine.capture_script_backtraces():
			for i in jejak.get_frame_count():
				if jejak.get_frame_file(i).ends_with("level.gd"):
					asal = "level.gd:%d" % jejak.get_frame_line(i)
					break
		var batas := {}
		for jenis: String in _mb:
			batas[jenis] = _mb[jenis]._v.size()
		catatan.append([t, asal, batas])
		return self

	func lepas(nama: String) -> Perabot:
		var p := super(nama)
		ikut.append([catatan.size() - 1, nama, p])
		return p

	func pasang(root: Node3D, badan: StaticBody3D = null) -> void:
		super(root, badan)
		pohon = root


class Peta extends Level:
	var catat: Array[Catat] = []

	func _ruang(a: String, k: String) -> Perabot:
		var asli := super(a, k)
		var p := Catat.new(asli.w, asli.d, asli.h, asli.r.seed)
		for m in asli.get_meta_list():
			p.set_meta(m, asli.get_meta(m))
		catat.append(p)
		return p


var level: Peta
var boss: Boss
var area := ""
var foto := ""
var lihat := []
var gugus: Array[Gugus] = []
var temuan := {}    # jenis → Array[String]
var _baris := FileAccess.get_file_as_string("res://scripts/level.gd").split("\n")
var tempat := []    # titik tiap temuan, untuk difoto


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--area="): area = a.get_slice("=", 1)
		if a.begins_with("--foto="): foto = a.get_slice("=", 1)
		if a.begins_with("--lihat="):
			for s in a.get_slice("=", 1).split(";", false):
				var q := s.split_floats(",")
				lihat.append(Vector3(q[0], q[1], q[2]))
	level = Peta.new()
	add_child(level)
	level.build()
	var mayat := []
	for i in 46:
		mayat.append({"label": "NAMA %d" % i, "isi": ["", "kain", "jas"][i % 3]})
	level.set_bodies(mayat)
	boss = Boss.new()
	add_child(boss)
	boss.global_position = level.markers.boss
	boss.setup(1)
	boss.set_process(false)    # tanpa permainan yang berjalan ia tidak punya pemain untuk dicari
	_kumpulkan()
	for a: String in Level.AREA:
		if area in ["", a]:
			_kulit(level.get_node(a.capitalize()))
	for g in gugus:
		_badani(g)
	await get_tree().physics_frame
	await get_tree().physics_frame
	# Yang di luar petak ruang atau berkaki di bawah tanah hanya latar: danau, bukit, atap tetangga, bendungan.
	gugus = gugus.filter(func(g: Gugus) -> bool: return level.room_at(g.kotak.get_center()) != "" and g.kotak.position.y > -0.5)
	for g in gugus:
		_periksa(g)
	_tabrakan()
	_periksa_tulisan()
	_periksa_titik()
	var n := 0
	for jenis: String in temuan:
		n += temuan[jenis].size()
		print("-- %s: %d" % [jenis, temuan[jenis].size()])
	print("%d gugus diperiksa. %s" % [gugus.size(), "LULUS" if n == 0 else "GAGAL %d" % n])
	if foto != "":
		await _potret()
	get_tree().quit(mini(n, 1))


# ------------------------------------------------------------------ foto

## Tiap kertas, tiap temuan, dan tiap titik --lihat difoto dari tinggi mata orang yang berdiri di dekatnya.
func _potret() -> void:
	var kam := Camera3D.new()
	kam.fov = 60.0
	add_child(kam)
	kam.make_current()
	var senter := SpotLight3D.new()
	senter.spot_range = 9.0
	senter.spot_angle = 48.0
	senter.light_energy = 2.2
	senter.shadow_enabled = true
	senter.position = Vector3(0.22, -0.2, 0)
	kam.add_child(senter)
	var daftar := lihat
	if daftar.is_empty():
		daftar = tempat
		for a: Area3D in level.find_children("*", "Area3D", true, false):
			if str(a.get_meta("act", "")).begins_with("note:") and area in ["", level.area_of(a.global_position)]:
				daftar.append(a.global_position)
	for i in daftar.size():
		var at: Vector3 = daftar[i]
		var mata := _berdiri(at)
		kam.look_at_from_position(mata, at, Vector3.UP if absf(mata.direction_to(at).y) < 0.98 else Vector3.RIGHT)
		await get_tree().process_frame
		level._env.ambient_light_energy = 0.4
		level._env.fog_enabled = false
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [foto, area, i])
		print("FOTO %03d %.2f,%.2f,%.2f dari %.2f,%.2f" % [i, at.x, at.y, at.z, mata.x, mata.z])


## Tempat berdiri yang lapang dan tidak terhalang; benda di dinding jadi terlihat dari depan, bukan dari samping.
func _berdiri(at: Vector3) -> Vector3:
	for jauh: float in [0.9, 1.3, 1.8, 2.6]:
		var pilihan := Vector3.INF
		var lapang := 0.0
		for i in 16:
			var arah := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
			var q := Vector3(at.x, 1.6, at.z) + arah * jauh
			var halang := _sinar(q, at)
			if level.room_at(q) == "" or not _sinar(q, q - Vector3(0, 1.45, 0)).is_empty() or (not halang.is_empty() and (halang.position as Vector3).distance_to(at) > 0.12):
				continue
			var ruang := 0.0
			for putar: float in [-0.7, 0.0, 0.7]:
				var r := _sinar(q, q + arah.rotated(Vector3.UP, putar) * 3.0)
				ruang += 3.0 if r.is_empty() else q.distance_to(r.position)
			if ruang > lapang:
				lapang = ruang
				pilihan = q
		if pilihan != Vector3.INF:
			return pilihan
	return Vector3(at.x + 0.8, 1.6, at.z + 0.8)


func _lapor(jenis: String, asal: String, ruang: String, at: Vector3, ukuran: Vector3, ket: String) -> void:
	for sumber in asal.split(" x "):
		for e: Array in BOLEH:
			if _sumber(sumber).contains(e[0]) and jenis in (e[1] as String).split(" "):
				return
	if not temuan.has(jenis):
		temuan[jenis] = []
	temuan[jenis].append(asal)
	tempat.append(at)
	print("%s | %s | %s | di %.2f,%.2f,%.2f | ukuran %.2f,%.2f,%.2f | %s | %s" % [jenis, ruang, asal, at.x, at.y, at.z, ukuran.x, ukuran.y, ukuran.z, ket, _sumber(asal)])


## Baris level.gd yang menempatkan benda itu.
func _sumber(asal: String) -> String:
	return _baris[int(asal.get_slice(":", 1)) - 1].strip_edges() if asal.begins_with("level.gd:") else ""


# ------------------------------------------------------------------ mengurai mesh

func _kumpulkan() -> void:
	var sudah := {}
	var n := 0
	for p in level.catat:
		var ruang: String = p.get_meta("k")
		if area not in ["", ruang.get_slice(":", 0)]:
			continue
		for c in p.pohon.get_children():
			if c is MeshInstance3D:
				sudah[c] = true
		var xf := p.pohon.global_transform
		for i in p.catatan.size():
			n += 1
			var potong: Array[Bagian] = []
			var e: Array = p.catatan[i]
			for jenis: String in p._mb:
				var v: PackedVector3Array = p._mb[jenis]._v
				var dari: int = e[2].get(jenis, 0)
				var ke: int = p.catatan[i + 1][2].get(jenis, 0) if i + 1 < p.catatan.size() else v.size()
				if ke > dari:
					potong.append_array(_pecah(xf * v.slice(dari, ke)))
			# Bagian lepasan dinilai bersama perabotnya; keadaan penggantinya (kaca pecah, lubang lift) tidak.
			for l: Array in p.ikut:
				if l[0] == i and l[1] not in ["kaca_pecah", "gagang_lepas", "lift_jatuh"]:
					for mb: MB in (l[2] as Perabot)._mb.values():
						potong.append_array(_pecah(xf * mb._v))
			_tambah(potong, e[1], ruang, xf.basis * (e[0] as Transform3D).basis, n)
	# Yang tidak lewat _ruang: lampu, gerbang lift, tikar, nyala lilin. Pintu dan kusen termasuk kulit.
	for daftar: Array in level._lepas.values():
		for l: Node3D in daftar:
			for m in l.find_children("*", "MeshInstance3D", true, false):
				sudah[m] = true
	var lain := {}    # simpul induk → bagian-bagiannya
	for m: MeshInstance3D in level.find_children("*", "MeshInstance3D", true, false):
		if sudah.has(m) or area not in ["", level.area_of(m.global_position)] or _bagian_kulit(m):
			continue
		var potong: Array[Bagian] = lain.get_or_add(m.get_parent(), [] as Array[Bagian])
		potong.append_array(_pecah(m.global_transform * m.mesh.get_faces()))
	# Lampu sorot arena: rumah lampunya anak langsung Boss, akar dan kacanya tidak.
	for m in boss.get_children():
		if m is MeshInstance3D and area in ["", "dasar"]:
			n += 1
			_tambah(_pecah(m.global_transform * m.mesh.get_faces()), "lampu sorot %d" % n, "dasar:o", m.global_basis, n)
	for induk: Node3D in lain:
		n += 1
		_tambah(lain[induk], str(level.get_path_to(induk)), level.room_at(induk.global_position), induk.global_basis, n)


func _bagian_kulit(m: MeshInstance3D) -> bool:
	return m.get_parent().get_parent() == level or str(level.get_path_to(m)).contains("/Pintu_")


func _tambah(potong: Array[Bagian], asal: String, ruang: String, hadap: Basis, n: int) -> void:
	for isi: Array[Bagian] in _gabung(potong):
		var g := Gugus.new()
		g.asal = asal
		g.ruang = ruang
		g.hadap = hadap
		g.nomor = n
		g.bagian = isi
		g.kotak = isi[0].kotak
		for b in isi:
			g.kotak = g.kotak.merge(b.kotak)
			g.segitiga.append_array(b.segitiga)
		gugus.append(g)


## Pecah segitiga jadi potongan yang titik sudutnya bersambung; yang tidak cembung diurai per segitiga.
func _pecah(v: PackedVector3Array) -> Array[Bagian]:
	var induk := PackedInt32Array()
	induk.resize(v.size() / 3)
	var pemilik := {}
	for i in induk.size():
		induk[i] = i
		for k in 3:
			var q := Vector3i((v[i * 3 + k] * 5000.0).round())
			if pemilik.has(q):
				induk[_akar(induk, pemilik[q])] = _akar(induk, i)
			pemilik[q] = i
	var kel := {}
	for i in induk.size():
		var r := _akar(induk, i)
		if not kel.has(r):
			kel[r] = PackedVector3Array()
		for k in 3:
			kel[r].append(v[i * 3 + k])
	var hasil: Array[Bagian] = []
	for r: int in kel:
		var tri: PackedVector3Array = kel[r]
		if tri.size() > 900 or _cembung(tri):
			hasil.append(_bagian(tri))
		else:
			for i in range(0, tri.size(), 3):
				hasil.append(_bagian(tri.slice(i, i + 3)))
	return hasil


static func _akar(induk: PackedInt32Array, i: int) -> int:
	while induk[i] != i:
		i = induk[i]
	return i


func _cembung(tri: PackedVector3Array) -> bool:
	for i in range(0, tri.size(), 3):
		var b := Plane(tri[i], tri[i + 1], tri[i + 2])
		var lo := 0.0
		var hi := 0.0
		for q in tri:
			var s := b.distance_to(q)
			lo = minf(lo, s)
			hi = maxf(hi, s)
		if lo < -0.004 and hi > 0.004:
			return false
	return true


func _bagian(tri: PackedVector3Array) -> Bagian:
	var b := Bagian.new()
	b.segitiga = tri
	b.kotak = AABB(tri[0], Vector3.ZERO)
	var unik := {}
	for q in tri:
		unik[q.snappedf(0.0002)] = true
		b.kotak = b.kotak.expand(q)
	b.titik = PackedVector3Array(unik.keys())
	for i in range(0, tri.size(), 3):
		_arah(b.sisi, (tri[i + 1] - tri[i]).cross(tri[i + 2] - tri[i]))
		for k in 3:
			_arah(b.rusuk, tri[i + (k + 1) % 3] - tri[i + k])
	return b


static func _arah(daftar: Array[Vector3], v: Vector3) -> void:
	v = v.normalized()
	if v == Vector3.ZERO:
		return
	for u in daftar:
		if absf(u.dot(v)) > 0.9995:
			return
	daftar.append(v)


## Celah dua bagian cembung menurut sumbu pemisah; negatif = sedalam apa keduanya bertumpuk.
static func _celah(a: Bagian, b: Bagian, cukup: float) -> float:
	var sela := -INF
	var sumbu := a.sisi + b.sisi
	if a.rusuk.size() <= 5 and b.rusuk.size() <= 5:
		for u in a.rusuk:
			for v in b.rusuk:
				var c := u.cross(v)
				if c.length_squared() > 0.01:
					sumbu.append(c.normalized())
	for n in sumbu:
		var a0 := INF
		var a1 := -INF
		for q in a.titik:
			var s := n.dot(q)
			a0 = minf(a0, s)
			a1 = maxf(a1, s)
		var b0 := INF
		var b1 := -INF
		for q in b.titik:
			var s := n.dot(q)
			b0 = minf(b0, s)
			b1 = maxf(b1, s)
		sela = maxf(sela, maxf(b0 - a1, a0 - b1))
		if sela > cukup:
			return sela
	return sela


func _gabung(potong: Array[Bagian]) -> Array:
	var induk := PackedInt32Array(range(potong.size()))
	for i in potong.size():
		var besar := potong[i].kotak.grow(0.012)
		for j in i:
			if besar.intersects(potong[j].kotak) and _akar(induk, i) != _akar(induk, j) and _celah(potong[i], potong[j], 0.012) <= 0.012:
				induk[_akar(induk, j)] = _akar(induk, i)
	var kel := {}
	for i in potong.size():
		var r := _akar(induk, i)
		if not kel.has(r):
			var kosong: Array[Bagian] = []
			kel[r] = kosong
		kel[r].append(potong[i])
	return kel.values()


# ------------------------------------------------------------------ badan untuk sinar

func _trimesh(v: PackedVector3Array, lapis: int) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = lapis
	b.collision_mask = 0
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(v)
	var cs := CollisionShape3D.new()
	cs.shape = s
	b.add_child(cs)
	add_child(b)
	return b


func _kulit(root: Node3D) -> void:
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if _bagian_kulit(m):
			_trimesh(m.global_transform * m.mesh.get_faces(), KULIT)


func _badani(g: Gugus) -> void:
	g.badan = _trimesh(g.segitiga, BENDA)


func _sinar(dari: Vector3, ke: Vector3, kecuali: Gugus = null, lapis := KULIT | BENDA) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(dari, ke, lapis, [kecuali.badan.get_rid()] if kecuali else [])
	return get_world_3d().direct_space_state.intersect_ray(q)


# ------------------------------------------------------------------ pemeriksaan

## Titik-titik paling ujung ke arah `d`, ditarik sedikit ke dalam supaya sinar tidak lolos di tepi.
func _ujung(g: Gugus, d: Vector3) -> PackedVector3Array:
	var jauh := -INF
	for q in g.segitiga:
		jauh = maxf(jauh, q.dot(d))
	var unik := {}
	var t := g.kotak.get_center()
	for i in range(0, g.segitiga.size(), 3):
		var pusat := Vector3.ZERO
		var rata := true
		for k in 3:
			var q := g.segitiga[i + k]
			pusat += q / 3.0
			if q.dot(d) > jauh - 0.015:
				var geser := t - q
				geser -= d * geser.dot(d)
				unik[(q + geser.limit_length(0.006)).snappedf(0.001)] = true
			else:
				rata = false
		if rata:
			unik[pusat.snappedf(0.001)] = true
	return PackedVector3Array(unik.keys())


## [titik yang tersentuh, bagian yang tersentuh 0..1]
func _sentuh(g: Gugus, d: Vector3) -> Array:
	var rapat := 0.035 if g.ruang.begins_with("dasar") else RAPAT    # lantai lumpurnya bergelombang sampai 3 cm
	var kena := PackedVector3Array()
	var ujung := _ujung(g, d)
	# Mulai dari dalam badannya sendiri: pada kertas tipis, mundur 3 cm sudah menembus dinding di baliknya.
	var mundur := minf(0.03, (g.kotak.size * d.abs()).length() + 0.004)
	for q in ujung:
		if not _sinar(q - d * mundur, q + d * rapat, g).is_empty():
			kena.append(q)
	return [kena, float(kena.size()) / ujung.size()]


## Peta sentuh dari kisi 9x9: puing miring dan tikar di lumpur bertumpu di tengah badannya, bukan di titik terbawah.
func _peta_sentuh(g: Gugus, tengah: Vector3) -> PackedVector3Array:
	var kena := PackedVector3Array()
	for i in 81:
		var q := g.kotak.position + g.kotak.size * Vector3((i % 9 + 0.5) / 9.0, 0, (i / 9 + 0.5) / 9.0)
		var alas := _sinar(Vector3(q.x, tengah.y, q.z), Vector3(q.x, tengah.y - 3.0, q.z), g)
		if alas.is_empty():
			continue
		var y: float = alas.position.y
		var naik := PhysicsRayQueryParameters3D.create(Vector3(q.x, y - 0.1, q.z), Vector3(q.x, y + RAPAT, q.z), BENDA, [alas.rid])
		if get_world_3d().direct_space_state.intersect_ray(naik).get("collider") == g.badan:
			kena.append(Vector3(q.x, y, q.z))
	return kena


func _titik_berat(g: Gugus) -> Vector3:
	var jumlah := Vector3.ZERO
	var luas := 0.0
	for i in range(0, g.segitiga.size(), 3):
		var l := (g.segitiga[i + 1] - g.segitiga[i]).cross(g.segitiga[i + 2] - g.segitiga[i]).length()
		jumlah += (g.segitiga[i] + g.segitiga[i + 1] + g.segitiga[i + 2]) / 3.0 * l
		luas += l
	return jumlah / luas if luas > 0.0 else g.kotak.get_center()


func _periksa(g: Gugus) -> void:
	var tengah := _titik_berat(g)
	var bawah := _sentuh(g, Vector3.DOWN)
	var kecil := g.kotak.size[g.kotak.size.max_axis_index()] < 0.7
	var berdiri: bool = _seimbang(bawah[0] + _peta_sentuh(g, tengah), tengah) or bawah[1] > 0.9 and g.kotak.position.y < 0.05
	if berdiri:
		if kecil and bawah[1] > 0.0 and bawah[1] < 0.8:
			_lapor("menjorok", g.asal, g.ruang, tengah, g.kotak.size, "%d%% alasnya bertumpu" % roundi(bawah[1] * 100))
	if not berdiri:
		var punggung := _sentuh(g, -g.hadap.z.normalized())
		var atas := _sentuh(g, Vector3.UP)
		var tembus_plafon := not _sinar(tengah, Vector3(tengah.x, g.kotak.end.y + RAPAT, tengah.z), g, KULIT).is_empty()
		var ki := _sentuh(g, -g.hadap.x.normalized())
		var ka := _sentuh(g, g.hadap.x.normalized())
		if punggung[1] >= 0.9 or _sentuh(g, g.hadap.z.normalized())[1] >= 0.9 or atas[1] >= 0.5 or tembus_plafon or (ki[1] > 0.4 and ka[1] > 0.4) or _terikat(g):
			pass
		elif punggung[1] > 0.0:
			_lapor("dinding_sebagian", g.asal, g.ruang, tengah, g.kotak.size, "%d%% punggungnya menempel" % roundi(punggung[1] * 100))
		else:
			_lapor("melayang", g.asal, g.ruang, tengah, g.kotak.size, "bawah %d%% atas %d%% kiri %d%% kanan %d%%" % [bawah[1] * 100, atas[1] * 100, ki[1] * 100, ka[1] * 100])
	var dalam := 0.0
	var tertanam := 0.0
	for q in g.segitiga:
		var r := _sinar(tengah, q, null, KULIT)
		if not r.is_empty() and absf(r.normal.y) < 0.5:
			dalam = maxf(dalam, absf((q - (r.position as Vector3)).dot(r.normal)))
		r = _sinar(q + Vector3(0, 0.5, 0), q, null, KULIT)
		if not r.is_empty() and r.normal.y > 0.5:
			tertanam = maxf(tertanam, r.position.y - q.y)
	if dalam > TEMBUS:
		_lapor("tembus_dinding", g.asal, g.ruang, tengah, g.kotak.size, "%.0f cm" % (dalam * 100))
	if g.kotak.position.y < 0.2 and tertanam > 0.02 and tertanam > g.kotak.size.y * 0.6:
		_lapor("tertanam", g.asal, g.ruang, tengah, g.kotak.size, "%.0f cm di bawah lantai" % (tertanam * 100))


## Titik berat di dalam (atau hampir di tepi) bidang tumpu.
func _seimbang(kena: PackedVector3Array, tengah: Vector3) -> bool:
	if kena.is_empty():
		return false
	var p := PackedVector2Array()
	for q in kena:
		for k: Vector2 in [Vector2(0.02, 0), Vector2(-0.01, 0.017), Vector2(-0.01, -0.017)]:
			p.append(Vector2(q.x, q.z) + k)
	return Geometry2D.is_point_in_polygon(Vector2(tengah.x, tengah.z), Geometry2D.convex_hull(p))


## Bagian bangunan (papan nama gerbang, atap teras) boleh hanya bersambung ke bagian bangunan lain.
func _terikat(g: Gugus) -> bool:
	if g.kotak.size[g.kotak.size.max_axis_index()] < 2.0:
		return false
	var besar := g.kotak.grow(RAPAT)
	for lain in gugus:
		if lain.nomor != g.nomor and besar.intersects(lain.kotak):
			for u in g.bagian:
				for v in lain.bagian:
					if u.kotak.grow(RAPAT).intersects(v.kotak) and _celah(u, v, RAPAT) <= RAPAT:
						return true
	return false


func _tabrakan() -> void:
	for i in gugus.size():
		var a := gugus[i]
		for j in i:
			var b := gugus[j]
			if a.nomor == b.nomor or not a.kotak.intersects(b.kotak):
				continue
			var dalam := 0.0
			for u in a.bagian:
				if not u.kotak.intersects(b.kotak):
					continue
				for v in b.bagian:
					if u.kotak.intersects(v.kotak):
						dalam = maxf(dalam, -_celah(u, v, -TEMBUS))
			if dalam > TEMBUS:
				var irisan := a.kotak.intersection(b.kotak)
				_lapor("tembus_benda", "%s x %s" % [a.asal, b.asal], a.ruang, irisan.get_center(), irisan.size, "%.0f cm" % (dalam * 100))


func _periksa_tulisan() -> void:
	for l: Label3D in level.find_children("*", "Label3D", true, false):
		if area not in ["", level.area_of(l.global_position)]:
			continue
		var n := l.global_basis.z.normalized()
		var k := l.get_aabb()
		var lepas := 0
		for q: Vector2 in [Vector2(0.03, 0.2), Vector2(0.97, 0.2), Vector2(0.5, 0.5), Vector2(0.03, 0.8), Vector2(0.97, 0.8)]:
			var at := l.global_transform * (k.position + Vector3(k.size.x * q.x, k.size.y * q.y, 0))
			if _sinar(at + n * 0.03, at - n * 0.03).is_empty():
				lepas += 1
		if lepas:
			_lapor("tulisan", l.text.replace("\n", " "), level.room_at(l.global_position), l.global_position, k.size, "%d dari 5 titik tanpa alas" % lepas)


func _periksa_titik() -> void:
	var titik := []
	for ruang: String in level.spots:
		for q: Vector3 in level.spots[ruang]:
			titik.append(["titik " + ruang, q])
	for m: String in ["solar1", "solar2", "solar3", "kaset"]:
		titik.append([m, level.markers[m]])
	var kertas := level.find_children("*", "Area3D", true, false).filter(func(k: Area3D) -> bool: return str(k.get_meta("act", "")).begins_with("note:"))
	for e: Array in titik:
		var q: Vector3 = e[1]
		if area not in ["", level.area_of(q)]:
			continue
		var r := _sinar(q + Vector3(0, 0.06, 0), q - Vector3(0, 1.0, 0))
		var celah: float = q.y - r.position.y if not r.is_empty() else INF
		if absf(celah) > 0.012:
			_lapor("titik_item", e[0], level.room_at(q), q, Vector3.ZERO, "permukaan %.1f cm di bawahnya" % (celah * 100))
		var kotak := BoxShape3D.new()
		kotak.size = Vector3(0.18, 0.08, 0.18)
		var tanya := PhysicsShapeQueryParameters3D.new()
		tanya.shape = kotak
		tanya.transform.origin = q + Vector3(0, 0.065, 0)
		tanya.collision_mask = KULIT | BENDA
		if not get_world_3d().direct_space_state.intersect_shape(tanya, 1).is_empty():
			_lapor("titik_terhalang", e[0], level.room_at(q), q, Vector3.ZERO, "barang di sini terbenam di benda lain")
		for k: Area3D in kertas:
			if k.global_position.distance_to(q) < 0.24:
				_lapor("titik_terhalang", e[0], level.room_at(q), q, Vector3.ZERO, "menindih kertas " + str(k.get_meta("act")))
