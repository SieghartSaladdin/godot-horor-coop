extends Node
## Bot tes: memainkan game lewat jalur kode yang sama dengan pemain (interaksi, tembakan, item).
## godot --headless --path . res://tests/bot.tscn -- --solo --tamat=dijemput|pengganti|nihil|lain [--cepat=5]
## Klien: --join=127.0.0.1:7777 --nama=A [--auto-start] [--ikut]; server: --server --cepat=5

var ending := "dijemput"
var follower := false
var solo := false
var shots := ""
var t0 := Time.get_ticks_msec()
var last_stage := -1
var last_area := ""
var tried := 0.0
var clock := 0.0
var limit := 420.0
var done := false
var jatuhkan := 0        # berapa kali menjatuhkan diri
var jatuh_bab := 2
var oleh := "apung"
var tolong := false
var foto_kejut := false
var pernah_main := false
var rapuh := false
var semua := false
var minta := 1
var pergi := 0.0
var ulang := 0
var n_buruk := 0
var buntung := 0
var jeda_jatuh := 0.0
var kill_wulan := false
var jawab := -2    # -2 acak, -1 diam saja, 0.. selalu pilihan itu
var lewat := false
var no_jawab := 0
var n_jawab := 0
var hid := false
var betray := false
var again := false
var shot_t := 1.0
var shot_gap := 2.0
var shot_n := 0
var clock2 := 0.0
var missing := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tamat="): ending = a.get_slice("=", 1)
		if a.begins_with("--cepat="): Engine.time_scale = float(a.get_slice("=", 1))
		if a.begins_with("--batas="): limit = float(a.get_slice("=", 1))
		if a.begins_with("--foto="): shots = a.get_slice("=", 1)
		if a == "--ikut": follower = true
		if a.begins_with("--bab="): Story.mulai = int(a.get_slice("=", 1))
		if a.begins_with("--jatuh="): jatuhkan = int(a.get_slice("=", 1))
		if a.begins_with("--jatuh-di="): jatuh_bab = int(a.get_slice("=", 1))
		if a.begins_with("--oleh="): oleh = a.get_slice("=", 1)
		if a == "--tolong": tolong = true
		if a == "--foto-kejut": foto_kejut = true
		if a == "--rapuh": rapuh = true
		if a == "--semua": semua = true
		if a.begins_with("--minta="): minta = int(a.get_slice("=", 1))
		if a.begins_with("--pergi="): pergi = float(a.get_slice("=", 1))
		if a.begins_with("--ulang="): ulang = int(a.get_slice("=", 1))
		if a.begins_with("--buntung="): buntung = int(a.get_slice("=", 1))
		if a == "--khianat": betray = true
		if a == "--lagi": again = true
		if a.begins_with("--jeda-foto="): shot_gap = float(a.get_slice("=", 1))
		if a == "--tembak-wulan": kill_wulan = true
		if a.begins_with("--jawab="): jawab = int(a.get_slice("=", 1))
		if a == "--lewati": lewat = true
	if shots != "":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var m: Node = load("res://main.tscn").instantiate()
	m.name = "Main"
	get_tree().root.add_child.call_deferred(m)


func say(s: String) -> void:
	print("[bot %s %6.1fs] %s" % [Net.my_name, (Time.get_ticks_msec() - t0) / 1000.0, s])


func _exit_tree() -> void:
	for k: String in Sfx.hilang:
		print("TANPA DUBBING: ", k)


func act_area(act: String) -> Area3D:
	for a: Area3D in get_tree().root.find_children("*", "Area3D", true, false):
		if a.has_meta("act") and a.get_meta("act") == act:
			return a
	return null


func go(p: Player, pos: Vector3) -> void:
	p.global_position = Vector3(pos.x, 0.05, pos.z)
	p.velocity = Vector3.ZERO


func use(p: Player, act: String) -> bool:
	var g := Game.inst
	var a := act_area(act)
	if a == null:
		if not missing.has(act):
			missing[act] = true
			say("belum ada: %s" % act)
		return false
	go(p, a.global_position)
	if g.prompt(act) == "":
		return false
	g.send_use(act)
	return true


func fight(p: Player) -> bool:
	var g := Game.inst
	var best: Enemy = null
	for e: Enemy in g.enemies.values():
		if e.global_position.distance_to(p.global_position) < 16.0 and g.level.clear_line(p.eye(), e.global_position + Vector3(0, 1, 0)):
			if best == null or e.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position):
				best = e
	if best == null or not p.armed or (best.kind == "peniru" and not best.chasing):
		return false
	arm(p)
	p.bot_shoot(best.body.part_pos([0, 0, 1, 4].pick_random()))
	return true


func arm(p: Player) -> void:
	for w: int in [2, 1]:
		if p.owned[w] and not (w == 2 and p.putus > 0):
			p.weapon = w
			p.ammo[w] = maxi(p.ammo[w], 3)
			return


func snap_shot() -> void:
	if shots == "" or Engine.get_process_frames() < 5:
		return
	if foto_kejut:
		var me: Player = Game.inst.players.get(Net.my_id()) if Game.inst else null
		if me == null or not me.ditarik():
			shot_t = 0.12
			return
	shot_t -= get_process_delta_time()
	if shot_t > 0.0:
		return
	shot_t = shot_gap
	shot_n += 1
	say("foto %02d fps %d" % [shot_n, Performance.get_monitor(Performance.TIME_FPS)])
	get_viewport().get_texture().get_image().save_png("%s_%02d.png" % [shots, shot_n])


func _process(dt: float) -> void:
	snap_shot()
	if done:
		return
	if (Time.get_ticks_msec() - t0) / 1000.0 > limit:
		say("GAGAL: lewat batas waktu, stage %s obj '%s'" % [Game.inst.W.stage if Game.inst else -1, Game.inst.W.obj if Game.inst else ""])
		done = true
		get_tree().quit(1)
		return
	if pergi > 0.0 and Game.inst and Game.inst.W.stage == jatuh_bab:
		pergi -= dt
		if pergi <= 0.0:
			say("keluar di tengah permainan")
			get_tree().quit(0)
	clock += dt
	clock2 -= dt
	if clock < 0.5:
		return
	clock = 0.0
	var g := Game.inst
	if Net.dedicated:    # server tes selesai begitu semua pemainnya pulang
		if pernah_main and Net.names.is_empty():
			done = true
			get_tree().quit(0)
		pernah_main = pernah_main or g != null
	if g == null:
		return
	if g.W.stage != last_stage or g.W.area != last_area:
		last_stage = g.W.stage
		last_area = g.W.area
		say("stage %d area %s | %s | hp %s | musuh %d | wulan mati %d ff %d" % [last_stage, last_area, g.W.obj, g.P.values().map(func(x: Dictionary) -> String: return "%s:%d/%d" % [x.name, x.hp, x.deaths]), g.enemies.size(), g.W.mati_wulan, g.W.teman_tembak])
	if g.multiplayer.is_server() and not g.P.is_empty():
		nasib(g)
	if Net.dedicated:
		return
	if g.W.stage == Story.TAMAT and (g.gagal or g.hud._akhir != null and g.hud._akhir.has_meta("buruk")):
		for b: Button in g.hud.find_children("*", "Button", true, false):
			if b.text.begins_with("Ulangi") and not b.disabled and ulang > 0:
				ulang -= 1
				jatuhkan = 0
				n_buruk += 1
				say("bad ending '%s' tampil, mengulang" % g.hud._akhir.get_meta("buruk"))
				b.pressed.emit()
				return
			if b.text.begins_with("K") and not b.disabled and ulang == 0 and not done:
				say("LULUS: bad ending '%s' tampil, tombol: %s" % [g.hud._akhir.get_meta("buruk"), g.hud.find_children("*", "Button", true, false).map(func(x: Button) -> String: return x.text)])
				done = true
				get_tree().quit(0)
		return
	if g.W.stage == Story.TAMAT:
		if g.hud.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains(Story.JUDUL_LAIN if ending == "lain" else ending.to_upper()) and l.is_visible_in_tree()):
			say("LULUS: ending %s tampil, setelah %d bad ending (%d pertanyaan, akrab %d, jawab %d)" % [ending, n_buruk, n_jawab, g.W.akrab, g.W.jawab])
			if again:
				done = true
				Story.mulai = 0
				while Game.inst != null: await get_tree().process_frame
				say("kembali ke lobi, minta mulai lagi")
				await get_tree().create_timer(3.0).timeout
				if not follower: Net.request_start()
				while Game.inst == null or Game.inst.P.is_empty(): await get_tree().process_frame
				say("LULUS: main lagi, node %s stage %d pemain %d" % [Game.inst.get_path(), Game.inst.W.stage, Game.inst.P.size()])
				get_tree().quit(0)
				return
			done = true
			await get_tree().create_timer(2.0).timeout
			get_tree().quit(0)
		return
	if g.hud._pilih_no > 0 and g.hud._pilih_no != no_jawab:
		no_jawab = g.hud._pilih_no
		n_jawab += 1
		if jawab != -1:
			g.hud._pilih_jawaban(mini(jawab, g.hud._pilih_baris.size() - 1) if jawab >= 0 else randi() % g.hud._pilih_baris.size())
	if lewat and g.hud._lewat.visible:
		g.minta_lewat()
	var p: Player = g.players.get(Net.my_id())
	if p == null or not g.P.has(Net.my_id()) or g.P[Net.my_id()].dead or p.frozen or p.ditarik():
		return
	if tolong:
		for id: int in g.P:
			if g.P[id].dead:
				go(p, g.players[id].global_position + Vector3(0.8, 0, 0))
				g.send_use("tolong:%d" % id)
				say("menolong %s" % g.P[id].name)
				return
	if follower:
		var lead: Array = g.living().filter(func(q: Player) -> bool: return q != p)
		if not lead.is_empty() and p.global_position.distance_to(lead[0].global_position) > 4.0:
			go(p, lead[0].global_position + Vector3(0.6, 0, 0))
		if betray and not lead.is_empty() and g.W.teman_tembak < 1 and p.armed:
			arm(p)
			go(p, lead[0].global_position + Vector3(0, 0, 1.4))
			p.bot_shoot(lead[0].global_position + Vector3(0, 1.1, 0))
			return
		fight(p)
		return
	if tolong and jatuhkan > 0 and g.P.values().any(func(x: Dictionary) -> bool: return x.jatuh > 0) and g.P.values().all(func(x: Dictionary) -> bool: return not x.dead):
		jatuhkan = 0
		say("yang jatuh sudah berdiri lagi: %s" % [g.P.values().map(func(x: Dictionary) -> String: return "%s hp %d, jatuh %d" % [x.name, x.hp, x.jatuh])])
	if jatuhkan > 0 and g.W.stage == jatuh_bab:    # tunggu sampai jatah tolongnya habis
		return
	step(g, p)
	if shots != "":
		var aim_at: Vector3 = g.wulan.global_position
		for e: Enemy in g.enemies.values():
			if g.level.clear_line(p.eye(), e.global_position + Vector3(0, 1, 0)):
				aim_at = e.global_position
		if g.boss:
			aim_at = g.boss.global_position
		var d := aim_at + Vector3(0, 1.2, 0) - p.eye()
		p.yaw = atan2(-d.x, -d.z)
		p.pitch = 0.0
		p.light_on = p.punya_senter and p.putus == 0 and shot_n % 6 < 4


func tembak_dekat(g: Game, p: Player, at: Vector3) -> void:
	arm(p)
	for i in 8:
		var c := at + Vector3(1.2, 0, 0).rotated(Vector3.UP, TAU * i / 8.0)
		if g.level.room_at(c) != "" and g.level.clear_line(c + Vector3(0, 1.6, 0), at + Vector3(0, 1.1, 0)):
			go(p, c)
			break
	p.bot_shoot(at + Vector3(0, 1.1, 0))


## Hanya di server: bot tidak bisa berkelit, jadi kebal kecuali --rapuh, dan jatuh hanya kalau disuruh.
func nasib(g: Game) -> void:
	jeda_jatuh -= 0.5
	var id: int = g.P.keys()[0]
	if not rapuh:
		for i: int in g.P:
			g._kebal[i] = g.now + 5.0
	if g.safe or g.P[id].dead or g.P.size() < minta:
		return
	if buntung > 0 and not g.W.senjata.is_empty():
		g._kebal.erase(id)
		for i in 2:
			g.damage_player(id, 10.0, buntung, Vector3.FORWARD, "apung")
		say("tangan putus: %d, senjata %d" % [g.players[id].putus, g.players[id].weapon])
		buntung = 0
	if jatuhkan > 0 and jeda_jatuh <= 0.0 and g.W.stage == jatuh_bab:
		jatuhkan -= 1
		jeda_jatuh = 6.0
		say("menjatuhkan %s, sisa %d" % [g.P[id].name, jatuhkan])
		for i: int in (g.P.keys() if semua else [id]):
			g._kebal.erase(i)
			g.damage_player(i, 900.0, 0, Vector3.FORWARD, oleh if oleh != "teman" else str(g.P.keys()[1]))


func step(g: Game, p: Player) -> void:
	# safe hanya diketahui server; klien cukup mencoba terus
	if kill_wulan and not (g.multiplayer.is_server() and (g.safe or g.wulan.invul)) and not g.wulan.dead and g.W.stage in range(Story.KAPAK, Story.ATAP) and g.W.senjata.has(Net.my_id()) and not g.W.lucut:
		tembak_dekat(g, p, g.wulan.global_position)
		return
	# Di Hardcore berempat monsternya datang lebih cepat daripada bisa dihabisi: begitu liftnya siap, turun.
	if g.W.stage == Story.NYALA and g.W.props.get("lift_buka", false):
		use(p, "lift_atas")
		return
	if fight(p):
		return
	var aku := Net.my_id()
	match int(g.W.stage):
		Story.GELAP:
			if g.W.props.get("telepon", false):
				p.light_on = p.punya_senter    # tanpa senter F tidak boleh menyalakan apa-apa
				use(p, "telepon")
			elif int(g.W.doors.alat) != 2 and not p.punya_senter:
				use(p, "rak_senter")
			elif p.punya_senter:
				p.light_on = true
				if "koridor" in g.W.obj:
					go(p, Vector3(5, 0, 15))    # ia baru datang setelah dicari
		Story.KAPAK:
			if not g.W.kapak.has(aku):
				use(p, "kapak")
			elif int(g.W.doors.depan) == 2:
				use(p, "rantai")
			elif not missing.has("puncak"):
				missing["puncak"] = true
				go(p, g.level.markers.puncak)
			elif not g.W.senjata.has(aku):
				use(p, "senjata")
			elif g.W.obj != "":
				go(p, g.level.markers.pos)
		Story.SOLAR:
			if g.P[aku].bawa or g.W.solar >= 3:
				use(p, "genset")
				return
			for id: int in g.W.items:
				if g.W.items[id].t == "solar":
					use(p, "item:%d" % id)
					return
		Story.NYALA: use(p, "lift_atas")
		Story.HANYUT:
			if int(g.W.doors.saringan) == 2:
				if not hid:
					for n: int in g.level.hides:
						if g.level.area_of(g.level.hides[n].pos) == "galeri":
							hid = use(p, "lemari:%d" % n)
							return
				if p.hiding >= 0:
					say("sembunyi di lemari %d, keluar" % p.hiding)
					g.send_use("keluar_lemari")
					return
				use(p, "engkol")
			elif not g.W.rak.has(aku):
				use(p, "rongsok")
			else:
				go(p, g.level.markers.lorong)
		Story.DUGA:
			p.light_on = true
			for k: String in ["duga1", "duga2", "duga3"]:
				if not g.W.duga.has(k):
					use(p, k)
					return
		Story.KONTROL:
			for id: int in g.W.items:
				if g.W.items[id].t == "kaset" and act_area("item:%d" % id):
					use(p, "item:%d" % id)
					return
			go(p, g.level.markers.kontrol + Vector3(0.8, 0, 0.4))
		Story.TURUN: use(p, "lubang")
		Story.SIMPUL: _lawan_simpul(g, p)
		Story.SENSUS: go(p, g.level.markers.balai)
		Story.PILIHAN:
			if g.W.area == "dasar":
				use(p, "lubang_balik")
			elif g.W.area == "atas":
				use(p, "gerbang")
			elif g.W.obj == "":
				return
			elif g.W.senter_wulan:
				use(p, "saklar")
			elif ending == "dijemput":
				go(p, g.wulan.global_position + Vector3(0.9, 0, 0))
				if g._bisa_kasih_senter(aku):
					g.send_use("wulan")
			else:
				use(p, "pintu_air" if ending == "nihil" else "lift_galeri")
		Story.ATAP:
			if not g.adegan:
				p.light_on = not p.light_on


func _lawan_simpul(g: Game, p: Player) -> void:
	if g.level.room_at(p.global_position) != "dasar:o":
		go(p, g.level.markers.boss + Vector3(0, 0, 5.2))
		return
	for want: String in ["jantung", "tali"]:
		for a: Area3D in g.boss.find_children("*", "Area3D", true, false):
			if a.get_meta("tipe", "") != "b" or not str(a.get_meta("id")).begins_with(want) or a.collision_layer == 0 or not a.is_visible_in_tree():
				continue
			arm(p)
			var at: Vector3 = a.find_children("*", "CollisionShape3D", true, false)[0].global_position
			var d: Vector3 = ((at - g.level.markers.boss) * Vector3(1, 0, 1)).normalized()
			go(p, at + d * (3.0 if want == "jantung" else -1.6))
			p.bot_shoot(at if want == "jantung" else Vector3(at.x, 1.4, at.z))
			return
