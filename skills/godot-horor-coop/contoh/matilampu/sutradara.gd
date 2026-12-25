## Cuplikan story.gd Mati Lampu: jumpscare yang mendekat dulu, penampakan yang hilang, dan titik gelap. Bukan file jadi.
## g = Game, g.wulan = pendamping, _palsu = Enemy yang sedang menyamar, _someone_in(ruang) = ada pemain di ruang itu.

## Sunyi total sebelum jumpscare. Kembalinya suasana yang tadi, untuk _ramai().
func _sunyi() -> String:
	var tadi: String = g.W.loop
	g.W.loop = ""
	g._sync_w()
	return tadi


func _ramai(suasana: String) -> void:
	g.W.loop = suasana
	g._sync_w()


## Mendatangi pemain diam-diam sampai persis di sebelahnya. true = sampai, atau pemain menoleh dan ia sudah di situ.
## `n` = Enemy atau Wulan. Langkahnya terdengar dan makin cepat, jadi yang lari pun tersusul.
func _mendekat(n: Node3D, detik := 12.0, langkah := "becek") -> bool:
	var s := {"n": n, "kena": false, "bunyi": 0.0, "i": 0}    # di dalam kotak, karena ia bisa lenyap di tengah jalan
	var batas := g.now + detik
	n.laju_kuntit = 1.9
	await g.until(func() -> bool:
		if not is_instance_valid(s.n) or (s.n is Enemy and not _ada(s.n)):
			return true
		var dekat: Player = null
		for p in g.living():
			if dekat == null or p.global_position.distance_to(s.n.global_position) < dekat.global_position.distance_to(s.n.global_position):
				dekat = p
		s.n.kuntit = dekat
		if dekat == null:
			return g.now > batas
		var d: float = Enemy._flat(dekat.global_position - s.n.global_position).length()
		if g.now > s.bunyi:
			s.n.laju_kuntit = minf(s.n.laju_kuntit + 0.25, 5.6)
			s.bunyi = g.now + 0.95 / s.n.laju_kuntit
			s.i += 1
			g.sfx_all("%s%d" % [langkah, s.i % 2], s.n.global_position, -9.0)
		s.kena = dekat.hiding < 0 and (d < 1.1 or (d < 1.8 and g.wulan._watched(s.n.global_position)))
		return s.kena or g.now > batas)
	if is_instance_valid(s.n):
		s.n.kuntit = null
		s.n.laju_kuntit = 1.9
	return s.kena


## Yang menyamar mendekat dalam gelap, lalu berubah persis di depan muka.
func _terbongkar() -> void:
	if not _ada(_palsu):
		return
	if _palsu.has_meta("terbongkar"):    # barangnya diambil waktu ia sudah berjalan mendekat
		await g.until(func() -> bool: return not _ada(_palsu) or _palsu.revealed)
		return
	_palsu.set_meta("terbongkar", true)
	var sampai := await _mendekat(_palsu)
	if _ada(_palsu):
		_palsu.reveal_now()
		if sampai:
			await g.kejut(_palsu, 1.8)


## Kalau si palsu tertinggal jauh, pindahkan ke belakang pemain dulu supaya kejutannya tidak meleset.
func _dekatkan(e: Enemy) -> void:
	for p in g.living():
		if p.global_position.distance_to(e.global_position) < 6.0 and g.level.clear_line(p.eye(), e.global_position + Vector3.UP * 1.4):
			return
	if not g.living().is_empty():
		var c := _di_belakang()
		e.global_position = c if c != Vector3.INF else _dark_cell(g.W.area, 3.0, 6.0)


## Menunggu sampai ada titik lowong di belakang pemain. INF kalau tiga detik tidak ada.
func _cari_belakang() -> Vector3:
	var c := _di_belakang(4.0, 7.0)    # cukup jauh supaya langkahnya sempat terdengar
	var batas := g.now + 3.0
	while c == Vector3.INF and g.now < batas:
		await g.wait(0.2)
		c = _di_belakang(2.4, 7.0)
	return c


## Titik lowong di belakang salah satu pemain, di luar pandangan semua orang. INF kalau tidak ada.
func _di_belakang(dekat := 2.4, jauh := 4.2) -> Vector3:
	var l := g.living()
	l.shuffle()
	for p in l:
		var at := Enemy._flat(p.global_position)
		for _i in 40:
			var c := at - Wulan._ahead(p).rotated(Vector3.UP, randf_range(-1.6, 1.6)) * randf_range(dekat, jauh)
			if g.level.room_at(c) != "" and Enemy.Walk.open(at, c) and not g.wulan._watched(c) and c.distance_to(g.wulan.global_position) > 0.9:
				return c
	return Vector3.INF


func _ada(e: Variant) -> bool:
	return is_instance_valid(e) and g.enemies.has(e.id)


func _mulut(e: Enemy) -> Vector3:
	return e.global_position + Vector3(0, 1.5, 0)


## Satu warga: berdiri, melihat, tidak bernama, tidak menyerang kecuali disuruh naskah.
func _warga(at: Vector3) -> Enemy:
	var r := RandomNumberGenerator.new()
	r.seed = g._next_id % 7 * 77 + 5    # tujuh rupa saja: tiap rupa baru merakit mesh dan bisa membuat permainan tersendat
	var kulit := Color(0.44, 0.47, 0.46).lerp(Color(0.36, 0.34, 0.30), r.randf())
	var look := {"t": "orang", "seed": 200 + r.randi() % 40, "kulit": kulit, "baju": Color.from_hsv(r.randf(), 0.22, r.randf_range(0.18, 0.34)), "celana": Color.from_hsv(r.randf(), 0.3, r.randf_range(0.12, 0.24)), "rambut": Color(0.05, 0.05, 0.05), "gaya": ["pendek", "panjang", "kuncir", "botak"][r.randi() % 4], "jaket": false, "nama": ""}
	var e := g.spawn_enemy("peniru", at, look)
	e.asli = true
	e.act_as = "diam"
	return e


func _dark_cell(area: String, near: float, far: float) -> Vector3:
	var best := g.level.random_cell(area)
	var score := -INF
	for _i in 24:
		var c := g.level.random_cell(area)
		var room := g.level.room_at(c)
		if room in ["atas:h", "atas:s", "dasar:u", "galeri:f", "galeri:q", "galeri:x"]:
			continue
		var d := INF
		var seen := 0.0
		for p in g.living():
			d = minf(d, c.distance_to(p.global_position))
			if g.level.clear_line(p.eye(), c + Vector3(0, 1.2, 0)):
				seen += 6.0
		var s := -seen - (near - d) * 4.0 if d < near else -seen - maxf(0.0, d - far)
		if s > score:
			score = s
			best = c
	return best


## Televisi ruang makan menyala sendiri sedetik. Ada yang berdiri di depannya.
func _televisi() -> void:
	await g.until(func() -> bool: return _someone_in("atas:D") or g.flags.has("sampai_alat"))
	if g.flags.has("sampai_alat"):
		return
	var e := _warga(g.level.markers.tv)
	await g.wait(0.5)
	g.W.props["tv"] = true
	g._sync_w()
	g.sfx_all("listrik", g.level.markers.tv, -6.0)
	await g.wait(1.5)
	g.W.props["tv"] = false
	g._sync_w()
	if _ada(e):
		g._gone.rpc(e.id, 0, Vector3.ZERO, false)
	await g.wait(1.6)
	g.W.props["tv"] = true
	g._sync_w()
	await g.wait(0.9)
	g.W.props["tv"] = false
	g._sync_w()


## Ada senter pemain yang benar-benar mengenai titik ini.
func _disorot(titik: Vector3, jarak := 9.0) -> bool:
	return g.living().any(func(p: Player) -> bool:
		var v := titik - p.eye()
		return p.light_on and v.length() < jarak and v.normalized().dot(p.aim()) > 0.94 and g.level.clear_line(p.eye(), titik))
