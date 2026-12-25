extends Node
## Tes UI: tiap layar punya fokus awal, semua kontrolnya terjangkau dari papan tuts, dan kuncinya bekerja.
## XDG_DATA_HOME=/tmp/x godot --headless --path . res://tests/ui.tscn   (XDG supaya setelan pemain tidak tersentuh)

var gagal := 0


func cek(ok: bool, apa: String) -> void:
	print(("ok    " if ok else "GAGAL ") + apa)
	gagal += int(not ok)


func terjangkau(layar: String) -> void:
	for i in 4:
		await get_tree().process_frame
	var awal := get_viewport().gui_get_focus_owner()
	cek(awal != null, layar + ": ada fokus awal")
	if awal == null:
		return
	var antre: Array[Control] = [awal]
	for c in antre:
		# kiri dan kanan di penggeser mengubah nilainya, bukan memindahkan pilihan
		for sisi: Side in [SIDE_TOP, SIDE_BOTTOM] if c is Range else [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
			var t := c.find_valid_focus_neighbor(sisi)
			if t and t not in antre:
				antre.append(t)
	var luput := get_tree().root.find_children("*", "Control", true, false).filter(func(c: Control) -> bool:
		return c.focus_mode == Control.FOCUS_ALL and c.is_visible_in_tree() and not c.is_queued_for_deletion() and c not in antre)
	cek(luput.is_empty(), "%s: %d kontrol terjangkau, luput %s" % [layar, antre.size(), luput.map(func(c: Control) -> String: return c.accessibility_name)])


func tekan(nama: String) -> void:
	for b: Button in get_tree().root.find_children("*", "Button", true, false):
		if b.accessibility_name == nama and b.is_visible_in_tree() and not b.is_queued_for_deletion():
			b.pressed.emit()
			return
	cek(false, "kunci '%s' ada" % nama)


func _ready() -> void:
	var m: Node = load("res://main.tscn").instantiate()
	m.name = "Main"
	get_tree().root.add_child.call_deferred(m)
	await get_tree().process_frame
	await terjangkau("menu")
	var isian: LineEdit = get_tree().root.find_children("*", "LineEdit", true, false)[0]
	isian.text = "Citra"
	tekan("Setelan")
	await terjangkau("setelan")
	var kualitas := int(Net.cfg.kualitas)
	tekan("Kualitas gambar")
	cek(int(Net.cfg.kualitas) == 1 - kualitas, "saklar mengubah kualitas")
	for s: HSlider in get_tree().root.find_children("*", "HSlider", true, false):
		cek(s.accessibility_name != "Resolusi", "resolusi terkunci, tidak ada di setelan: %s" % s.accessibility_name)
		if s.accessibility_name == "Volume":
			var tengah: float = s._nilai_di(Setelan.Meter.PIRING * Vector2(0.5, 0.2))
			cek(absf(tengah - 0.5) < 0.01, "jarum volume mengikuti mouse")
	for e: LineEdit in get_tree().root.find_children("*", "LineEdit", true, false):
		if e.accessibility_name != "FPS":
			continue
		e.text = "60"
		e.grab_focus()
		for k in [KEY_7, KEY_5]:
			var ev := InputEventKey.new()
			ev.keycode = k
			ev.unicode = k
			ev.pressed = true
			get_viewport().push_input(ev)
		cek(e.text == "75", "mengetik FPS dari papan tuts mengganti angka lama: %s" % e.text)
		for n: Array in [["75", 75], ["144", 144], ["3", 10], ["9999", 1000], ["abc", 1000], ["", 1000], ["0", 1000]]:
			e.text = n[0]
			tekan("Terapkan FPS")
			cek(Net.cfg.fps == n[1] and Engine.max_fps == n[1] and e.text == str(n[1]), "FPS diketik '%s': batas %d" % [n[0], Engine.max_fps])
		tekan("FPS maksimal")
		cek(Net.cfg.fps == 0 and Engine.max_fps == 0 and e.text == "", "FPS Maks: tanpa batas")
		tekan("Terapkan FPS")
		cek(Engine.max_fps == 0, "Terapkan dengan kotak kosong tetap Maks")
		e.text = "60"
		e.text_submitted.emit("60")
		cek(Engine.max_fps == 60, "Enter di kotak FPS ikut menerapkan")
	tekan("Kembali")
	await terjangkau("menu lagi")
	cek(Net.my_name == "Citra", "nama yang diketik tidak hilang setelah buka setelan")
	tekan("Gabung server")
	await terjangkau("sambung")
	tekan("Batal")
	await terjangkau("batal sambung")
	Net.host(7873)
	await terjangkau("lobi")
	tekan("Hardcore")
	cek(Net.tingkat == 2 and int(Net.cfg.tingkat) == 2, "tingkat kesulitan bisa dipilih di lobi")
	tekan("Normal")
	tekan("Mulai")
	while Game.inst == null or Game.inst.hud == null or not Game.inst.players.has(1):
		await get_tree().process_frame
	var hud := Game.inst.hud
	hud.set_prompt("Buka pintu")
	cek(hud._prompt.visible and hud._prompt_teks.teks == "Buka pintu", "petunjuk tombol tampil")
	for t: String in ["Pendek.", "Tujuan yang sangat panjang supaya kertasnya harus melipat tulisan menjadi beberapa baris sekaligus."]:
		hud._tampil_tujuan(t)
		cek(hud._obj.size.x >= 100 and hud._obj.size.x <= 430 and hud._obj.size.y >= 45, "kertas tujuan muat: %s" % hud._obj.size)
	var p: Player = Game.inst.players[1]
	p.frozen = false
	hud.fade(1.0, 0.0)
	Input.action_press("tembak")
	var ayun := p._jeda
	for i in 5:
		await get_tree().physics_frame
	cek(p._sibuk() and p._jeda <= ayun, "klik saat layar hitam tidak mengayun senjata")
	Input.action_release("tembak")
	hud.fade(0.0, 0.0)
	for i in 5:
		await get_tree().physics_frame
	cek(not p._sibuk(), "pemain bebas lagi setelah layar terang")
	var panah := func() -> bool: return Game.inst.level._panah.any(func(n: Node3D) -> bool: return n.visible)
	cek(not Game.inst.level._panah.is_empty() and not panah.call(), "panah hijau padam sebelum telepon diangkat")
	Game.inst.W.props["panah"] = true
	Game.inst._sync_w()
	cek(panah.call(), "panah hijau menyala setelah disuruh")
	# tangan kosong: tidak ada yang menyala dan tidak ada yang terayun
	var tombol_senter := InputEventAction.new()
	tombol_senter.action = "senter"
	tombol_senter.pressed = true
	Input.action_press("tembak")
	p._unhandled_input(tombol_senter)
	for i in 3:
		await get_tree().physics_frame
	Input.action_release("tembak")
	cek(not p.light_on and not p._lampu.visible, "F tidak menyalakan apa-apa sebelum senter ditemukan")
	cek(p._jeda <= 0.0 and not p._vm._kiri.visible and not p._vm._lengan_ka.visible, "klik dengan tangan kosong tidak mengayun, dan kedua tangan memang kosong")
	Game.inst.P[1].senter = true
	Game.inst._sync_p()
	p._unhandled_input(tombol_senter)
	for i in 3:
		await get_tree().process_frame
	cek(p.light_on and p._lampu.visible and p._vm._kiri.visible, "setelah senter ditemukan F menyalakannya")
	cek(not panah.call(), "panah hijau padam setelah semua orang memegang senter")
	# Benda yang diambil harus pindah dari tempatnya ke tangan, saat itu juga.
	var lv := Game.inst.level
	var tampak := func(nama: String) -> int: return lv._lepas[nama].filter(func(n: Node3D) -> bool: return n.visible).size()
	cek(tampak.call("senter") == 4, "senter yang diambil hilang dari raknya")
	cek(tampak.call("kapak") == 1 and tampak.call("kaca_pecah") == 0, "kotak kapak utuh sebelum dipecahkan")
	Game.inst.W.stage = maxi(Game.inst.W.stage, Story.KAPAK)
	Game.inst._use("kapak")
	await get_tree().process_frame
	cek(tampak.call("kapak") == 0 and tampak.call("kaca_pecah") == 1, "kacanya pecah dan kapaknya hilang dari kotak")
	cek(p._vm._ada and p._vm._pivot[0].visible and p._vm._lengan_ka.visible, "kapak langsung terlihat di tangan")
	p._vm.putus = 2
	p._vm.animate(0.016, 0.0, 0.0, Vector2.ZERO, 0.0, true)
	cek(p._vm._kiri.visible and not p._vm._pivot[0].visible, "satu tangan: senter yang tersendat tetap dipegang")
	p._vm.putus = 0
	p._segar()
	Input.action_press("tembak")
	p._jeda = 0.0
	for i in 3:
		await get_tree().physics_frame
	cek(p._jeda > 0.0, "klik dengan kapak mengayun")
	Input.action_release("tembak")
	Game.inst.P[1].bawa = true
	Game.inst._sync_p()
	await get_tree().process_frame
	cek(not p.light_on and p._vm._jeriken.visible and not p._vm._kiri.visible, "memeluk jeriken mematikan senter")
	p._vm.putus = 3
	p._vm.animate(0.016, 0.0, 0.0, Vector2.ZERO, 0.0, false)
	cek(p._vm._kepal_jeriken[0].visible and not p._vm._kepal_jeriken[1].visible and not p._vm._lengan_ka.visible, "satu tangan: tangan yang putus tidak ikut memeluk jeriken")
	p._vm.putus = 0
	p._segar()
	p._unhandled_input(tombol_senter)
	for i in 3:
		await get_tree().process_frame
	cek(not Game.inst.P[1].bawa and Game.inst.W.items.values().any(func(it: Dictionary) -> bool: return it.t == "solar" and absf(it.p.y) < 0.005), "F menaruh jeriken tepat di lantai")
	var g := Game.inst
	g.talking = false
	g.story.quiet = false
	g.wulan.mode = "diam"
	cek(not g.bark("WULAN", "Udah? Beneran udah?"), "Wulan tidak berkomentar sebelum ikut pemain")
	g.wulan.mode = "ikut"
	cek(g.bark("WULAN", "Udah? Beneran udah?"), "Wulan berkomentar setelah ikut pemain")
	g.talking = false
	p.owned[1] = true
	p.weapon = 0
	var hasil := [-9]
	var coba := func(tombol: String) -> void:
		hasil[0] = -9
		(func() -> void: hasil[0] = await g.tanya(["Satu", "Dua"], 1.0)).call()
		for i in 4:
			await get_tree().process_frame
		if tombol != "":
			var ev := InputEventAction.new()
			ev.action = tombol
			ev.pressed = true
			Input.parse_input_event(ev)
		await get_tree().create_timer(1.8).timeout
	await coba.call("senjata2")
	cek(hasil[0] == 1 and p.weapon == 0 and hud._pilih_no == 0, "tombol 2 menjawab pilihan kedua tanpa mengganti senjata")
	await coba.call("")
	cek(hasil[0] == -1 and not g.talking, "tidak menjawab dihitung diam dan cerita lanjut")
	g.adegan = true
	Input.action_press("lewati")
	var terlewat := false
	var batas := Time.get_ticks_msec() + 1300
	while Time.get_ticks_msec() < batas:   # cerita yang jalan di belakang bisa langsung menutup adegannya, jadi dipantau tiap frame
		await get_tree().process_frame
		terlewat = terlewat or g.lewati
	Input.action_release("lewati")
	cek(terlewat and not hud._lewat.visible, "tahan spasi melewati adegan")
	g.adegan = true
	g.lewati = true
	var mulai := g.now
	await g.wait(30.0)
	cek(g.now - mulai < 1.0, "wait langsung selesai saat dilewati")
	g.adegan = false
	cek(not g.lewati, "berhenti melewati begitu adegan habis")
	g.talking = false
	g.story.quiet = false
	g.story.chat(1)
	for i in 4:
		await get_tree().process_frame
	cek(hud._pilih_baris.size() == 3, "mengajak Wulan bicara menawarkan topik")
	hud._pilih_jawaban(0)
	await get_tree().create_timer(2.6).timeout
	cek(g.story._chat_i.get("ataskampung", 0) == 1, "Wulan menjawab topik yang dipilih")
	cek(Game.pemenang(3, {}) == -1 and Game.pemenang(3, {1: 2, 5: 2, 7: 0}) == 2 and range(20).all(func(_i: int) -> bool: return Game.pemenang(3, {1: 0, 2: 2}) in [0, 2]), "suara terbanyak menang, seri diundi di antara yang seri")
	for n: String in ["swing", "tebas", "bacok", "cakar", "pukul"]:
		cek(Sfx.stream(n) != null, "suara serangan ada: " + n)
	# satu tangan: senter dan senjata bergantian, shotgun tidak bisa
	g.story.quiet = true
	p.owned = [true, true, true]
	p.weapon = 2
	p.battery = 100.0
	for part in [3, 2, 3]:    # dua luka di tangan yang sama, bukan di tangan mana saja
		cek(g.P[1].putus == 0, "tangan masih utuh sebelum luka kedua")
		g._luka_tangan(1, part, 1.0)
	g._sync_p()
	cek(p.putus == 3 and p.weapon == 1, "tangan kanan putus, shotgun dilepas")
	p._ganti(2)
	cek(p.weapon == 1, "shotgun ditolak dengan satu tangan")
	p.light_on = true
	p._jeda = 0.0
	p.ammo[1] = 5
	p._tembak()
	cek(not p.light_on and p.ammo[1] == 5, "menembak sambil memegang senter menyimpan senternya dulu")
	g._luka_tangan(1, 2, 9.0)
	cek(g.P[1].putus == 3, "tangan kedua tidak bisa putus")
	g.P[1].putus = 0
	g._sync_p()
	cek(p.putus == 0 and p.body.mask == 0, "tangan utuh lagi")
	# Wulan ikut bersembunyi
	var lemari: Array = g.level.hides.keys().filter(func(n: int) -> bool: return g.level.area_of(g.level.hides[n].pos) == "atas")
	lemari.sort_custom(func(a: int, b: int) -> bool: return g.level.hides[a].pos.distance_to(g.level.hides[lemari[0]].pos) < g.level.hides[b].pos.distance_to(g.level.hides[lemari[0]].pos))
	g.talking = false
	g.wulan.global_position = Enemy._flat(g.level.hides[lemari[0]].pos)
	g.wulan.follow()
	p.hide_in(lemari[0])
	var batas_r := Time.get_ticks_msec() + 9000
	while Time.get_ticks_msec() < batas_r and g.wulan.lemari < 0 and not g.wulan.meringkuk:
		await get_tree().process_frame
	cek(g.wulan.lemari != lemari[0] and (g.wulan.lemari >= 0 or g.wulan.meringkuk), "Wulan ikut sembunyi (lemari %d, meringkuk %s)" % [g.wulan.lemari, g.wulan.meringkuk])
	if g.wulan.lemari >= 0:
		cek(not g.wulan.body.visible and g.prompt("lemari:%d" % g.wulan.lemari) == "Sudah ada orang", "lemarinya terisi dan badannya tidak terlihat")
	p.unhide()
	await get_tree().create_timer(0.5).timeout
	cek(g.wulan.lemari < 0 and g.wulan.body.visible and not g.wulan.meringkuk, "Wulan keluar lagi setelah pemain keluar")
	# kamera ditarik
	p.tarik(p.global_position + Vector3(0, 1.4, 60), p.global_position + Vector3(0, 1.4, 1), 0.2, 0.5, 0.6, g.wulan)
	cek(p._sibuk() and p._cam2 != null and p._cam2.current, "yang jauh melihat lewat kamera di lokasi")
	cek(hud._kejut == 0.0, "jumpscare: belum pecah selama sosoknya masih berlari")
	await get_tree().create_timer(0.3).timeout
	cek(hud._kejut > 0.0, "jumpscare: pecah begitu ia sampai")
	await get_tree().create_timer(0.7).timeout
	cek(not p.ditarik() and p._cam.current and p._cam2 == null, "kendali dan kamera kembali")
	hud._buka_menu()
	await terjangkau("jeda")
	tekan("Lanjut")
	cek(hud._menu == null, "Lanjut menutup jeda")
	hud.death(true, 5.0)
	await get_tree().process_frame
	cek(hud._mati_buku.is_visible_in_tree(), "halaman mati tampil")
	hud.death(false, 0.0)
	Engine.time_scale = 12.0
	var naskah := FileAccess.get_file_as_string("res://scripts/story.gd")
	cek(naskah.count("await _end(") - naskah.count("await _end(a[0]") == Story.GAMBAR.size(), "tiap ending yang tamat punya gambar")
	for n: int in Story.GAMBAR.values():
		cek(ResourceLoader.exists("res://assets/akhir_%d.png" % n), "gambar tamat %d ada" % n)
	hud.ending("CONTOH JUDUL", ["Baris contoh."], 1)
	while get_viewport().gui_get_focus_owner() == null:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	await terjangkau("layar akhir")
	hud._buka_menu()
	await terjangkau("jeda di layar akhir")
	tekan("Lanjut")
	await get_tree().process_frame
	var fokus := get_viewport().gui_get_focus_owner() as Button
	cek(fokus != null and fokus.text.begins_with("Ulangi") and not fokus.disabled, "fokus kembali ke tombol ulang setelah jeda ditutup")
	# Teman yang terputus sambil membawa jeriken: jerikennya tertinggal, kalau tidak solarnya tidak pernah genap.
	var solar := func() -> int: return g.W.items.values().filter(func(i: Dictionary) -> bool: return i.t == "solar").size()
	g.P[2] = g.P[1].duplicate()
	g.P[2].merge({"name": "Teman", "i": 1, "bawa": true}, true)
	g._sync_p()
	await get_tree().process_frame
	var tadi: int = solar.call()
	g._on_left(2)
	cek(solar.call() == tadi + 1 and not g.P.has(2), "jeriken teman yang terputus tertinggal di lantai")
	# Peluru nyasar di tengah perkelahian tidak boleh membunuh Wulan dan memindahkan jalur cerita.
	g.safe = false
	var w := g.wulan
	w.dead = false
	w.invul = false
	w.hp = 100.0
	var musuh := g.spawn_enemy("apung", w.global_position + Vector3(4, 0, 0))
	for i in 30:
		w.hit(0, 34.0, Vector3.FORWARD, 1)
	cek(not w.dead and w.hp >= 5.0, "peluru nyasar saat ada monster tidak membunuh Wulan")
	g._gone(musuh.id, 0, Vector3.ZERO, false)
	g.safe = true
	# Pilihan yang tidak bisa dibatalkan baru aktif setelah dijelaskan.
	g.W.stage = Story.PILIHAN
	g.W.area = "galeri"
	cek(not g._bisa_memilih() and g.hold_time("pintu_air") == 0.0, "pilihan terakhir belum aktif sebelum ditawarkan")
	g.W.ditawari = true
	cek(g._bisa_memilih(), "pilihan terakhir aktif setelah ditawarkan")
	print("LULUS" if gagal == 0 else "GAGAL %d" % gagal)
	get_tree().quit(gagal)
