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
		for sisi in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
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
		cek(s.accessibility_name != "Resolusi", "setelan %s bukan resolusi" % s.accessibility_name)
	cek(not Net.cfg.has("resolusi") and is_equal_approx(get_window().scaling_3d_scale, clampf(720.0 / get_window().size.y, 0.25, 1.0)), "resolusi lama di setelan.cfg diabaikan")
	for e: LineEdit in get_tree().root.find_children("*", "LineEdit", true, false):
		if e.accessibility_name != "FPS":
			continue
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
	Input.action_press("tembak")
	for i in 3:
		await get_tree().physics_frame
	cek(p._jeda > 0.0, "klik biasa tetap mengayun")
	Input.action_release("tembak")
	var g := Game.inst
	g.talking = false
	g.story.quiet = false
	g.ratri.mode = "diam"
	cek(not g.bark("RATRI", "Udah? Beneran udah?"), "Ratri tidak berkomentar sebelum ikut pemain")
	g.ratri.mode = "ikut"
	cek(g.bark("RATRI", "Udah? Beneran udah?"), "Ratri berkomentar setelah ikut pemain")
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
	cek(hud._pilih_baris.size() == 3, "mengajak Ratri bicara menawarkan topik")
	hud._pilih_jawaban(0)
	await get_tree().create_timer(2.6).timeout
	cek(g.story._chat_i.get("kosbayu", 0) == 1, "Ratri menjawab topik yang dipilih")
	cek(Game.pemenang(3, {}) == -1 and Game.pemenang(3, {1: 2, 5: 2, 7: 0}) == 2 and range(20).all(func(_i: int) -> bool: return Game.pemenang(3, {1: 0, 2: 2}) in [0, 2]), "suara terbanyak menang, seri diundi di antara yang seri")
	for n: String in ["swing", "tebas", "bacok", "cakar", "pukul", "sentak", "terjang"]:
		cek(Sfx.stream(n) != null, "suara ada: " + n)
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
	# Ratri ikut bersembunyi
	var lemari: Array = g.level.hides.keys().filter(func(n: int) -> bool: return g.level.area_of(g.level.hides[n].pos) == "kos")
	lemari.sort_custom(func(a: int, b: int) -> bool: return g.level.hides[a].pos.distance_to(g.level.hides[lemari[0]].pos) < g.level.hides[b].pos.distance_to(g.level.hides[lemari[0]].pos))
	g.talking = false
	g.ratri.global_position = Enemy._flat(g.level.hides[lemari[0]].pos)
	g.ratri.follow()
	p.hide_in(lemari[0])
	var batas_r := Time.get_ticks_msec() + 9000
	while Time.get_ticks_msec() < batas_r and g.ratri.lemari < 0 and not g.ratri.meringkuk:
		await get_tree().process_frame
	cek(g.ratri.lemari != lemari[0] and (g.ratri.lemari >= 0 or g.ratri.meringkuk), "Ratri ikut sembunyi (lemari %d, meringkuk %s)" % [g.ratri.lemari, g.ratri.meringkuk])
	if g.ratri.lemari >= 0:
		cek(not g.ratri.body.visible and g.prompt("lemari:%d" % g.ratri.lemari) == "Sudah ada orang", "lemarinya terisi dan badannya tidak terlihat")
	p.unhide()
	await get_tree().create_timer(0.5).timeout
	cek(g.ratri.lemari < 0 and g.ratri.body.visible and not g.ratri.meringkuk, "Ratri keluar lagi setelah pemain keluar")
	# kamera ditarik
	p.tarik(p.global_position + Vector3(0, 1.4, 60), p.global_position + Vector3(0, 1.4, 1), 0.2, 0.5, 0.6, g.ratri)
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
	print("LULUS" if gagal == 0 else "GAGAL %d" % gagal)
	get_tree().quit(gagal)
