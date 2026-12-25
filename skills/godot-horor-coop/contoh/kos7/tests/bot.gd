extends Node
## Bot tes: memainkan game lewat jalur kode yang sama dengan pemain (interaksi, tembakan, item).
## godot --headless --path . res://tests/bot.tscn -- --solo --tamat=subuh|pulang|kamar3 [--cepat=5]
## Klien: --join=127.0.0.1:7777 --nama=A [--auto-start] [--ikut]; server: --server --cepat=5

var ending := "subuh"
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
var oleh := "daging"
var tolong := false
var santai := 0.0    # diam dulu sekian detik setelah sekring pertama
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
var kill_ratri := false
var bunuh := 3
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
		if a.begins_with("--santai="): santai = float(a.get_slice("=", 1))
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
		if a == "--tembak-ratri": kill_ratri = true
		if a.begins_with("--jawab="): jawab = int(a.get_slice("=", 1))
		if a == "--lewati": lewat = true
		if a.begins_with("--bunuh="): bunuh = int(a.get_slice("=", 1))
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
		if Game.inst and Game.inst.players.has(Net.my_id()):
			var q: Player = Game.inst.players[Net.my_id()]
			say("di %s frozen %s ditarik %s sembunyi %d senjata %d, musuh %s" % [q.global_position, q.frozen, q.ditarik(), q.hiding, q.weapon, Game.inst.enemies.values().map(func(e: Enemy) -> String: return "%s %s %s beku %.1f" % [e.kind, e.state, e.global_position, e._beku])])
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
		say("stage %d area %s | %s | hp %s | musuh %d | ratri mati %d ff %d" % [last_stage, last_area, g.W.obj, g.P.values().map(func(x: Dictionary) -> String: return "%s:%d/%d" % [x.name, x.hp, x.deaths]), g.enemies.size(), g.W.mati_ratri, g.W.teman_tembak])
	if g.multiplayer.is_server() and not g.P.is_empty():
		nasib(g)
	if Net.dedicated:
		return
	if g.W.stage == Story.TAMAT and (g.gagal or g.hud._akhir != null and g.hud._akhir.has_meta("buruk")):
		for b: Button in g.hud.find_children("*", "Button", true, false):
			if b.text.begins_with("Ulangi") and not b.disabled and ulang > 0:
				ulang -= 1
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
		if g.hud.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains(Story.JUDUL_LAIN if ending == "lain" else ending.to_upper().replace("KAMAR3", "KAMAR 3")) and l.is_visible_in_tree()):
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
	step(g, p)
	if shots != "":
		var aim_at: Vector3 = g.ratri.global_position
		for e: Enemy in g.enemies.values():
			if g.level.clear_line(p.eye(), e.global_position + Vector3(0, 1, 0)):
				aim_at = e.global_position
		if g.boss:
			aim_at = g.boss.global_position
		if g.W.stage == Story.GILIRAN and g.enemies.is_empty():
			return
		if g.W.stage == Story.SUNYI and g.W.area == "kos":
			aim_at = g.level.markers.ratri_kamar - Vector3(0, 1, 0)
		var d := aim_at + Vector3(0, 1.2, 0) - p.eye()
		p.yaw = atan2(-d.x, -d.z)
		p.pitch = asin(d.normalized().y) if g.W.stage == Story.SUNYI else 0.0
		p.light_on = p.putus == 0 or shot_n % 6 < 3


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
			g.damage_player(id, 10.0, buntung, Vector3.FORWARD, "daging")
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
	if kill_ratri and g.W.stage == Story.DERET and g.W.mati_ratri < bunuh and randf() < 0.7:
		for e: Enemy in g.enemies.values():
			if e.kind == "peniru" and not e.revealed:
				tembak_dekat(g, p, e.global_position)
				return
	# safe hanya diketahui server; klien cukup mencoba terus
	if kill_ratri and not (g.multiplayer.is_server() and (g.safe or g.ratri.invul)) and not g.ratri.dead and g.W.stage in range(Story.SENJATA, Story.SUNYI):
		tembak_dekat(g, p, g.ratri.global_position)
		return
	if fight(p):
		return
	if santai > 0.0 and g.flags.has("dapat_sekring"):
		santai -= 0.5
		return
	match int(g.W.stage):
		Story.BANGUN:
			if g.W.obj.contains("mengetuk") and int(g.W.doors.kos_3) == 2:
				use(p, "door:kos_3")
		Story.SENJATA:
			if g.W.senjata.has(Net.my_id()):
				go(p, g.ratri.global_position + Vector3(1.4, 0, 0))
			else:
				use(p, "senjata")
		Story.SUNYI:
			if g.W.area == "kos" and int(g.W.doors.kos_3) == 1:
				go(p, g.level.markers.ratri_kamar + Vector3(0, 0, 0.75))
			elif g.W.area == "kos" and g.W.obj != "":
				use(p, "door:kos_3")
		Story.GILIRAN:
			# lewat input, bukan teleport: pintunya harus terjangkau dari dalam kamar
			Input.action_release("maju")
			Input.action_release("pakai")
			if g.W.obj != "" and int(g.W.doors.kos_3) == 2:
				var d: Vector3 = (g.level.doors.kos_3.pos + Vector3(0, 1.1, 0) - p.eye()).normalized()
				p.yaw = atan2(-d.x, -d.z)
				p.pitch = asin(d.y)
				var dekat := p._cari_act() == "door:kos_3"
				Input.action_press("pakai" if dekat else "maju")
				if dekat and not missing.has("ketuk"):
					missing["ketuk"] = true
					say("ketuk dari dalam: %s di %s" % [p.global_position.snapped(Vector3.ONE * 0.1), g.level.room_at(p.global_position)])
		Story.LARI: use(p, "gerbang")
		Story.SEKRING, Story.DERET:
			if g.W.sekring + g.W.terpasang >= 3:
				use(p, "panel")
				return
			for id: int in g.W.items:
				if g.W.items[id].t == "sekring":
					use(p, "item:%d" % id)
					return
		Story.KAMAR7, Story.TUBUH, Story.KATUP:
			for id: int in g.W.items:
				if g.W.items[id].t.begins_with("kaset") and act_area("item:%d" % id):
					use(p, "item:%d" % id)
					return
			if g.W.stage == Story.KAMAR7:
				go(p, g.level.markers.kaset1)
			elif g.W.stage == Story.TUBUH:
				go(p, g.level.markers.kaset3)
			else:
				if not g.W.rak.has(Net.my_id()):
					use(p, "rak")
					return
				for k: String in ["katup1", "katup2", "katup3"]:
					if not g.W.katup.has(k):
						use(p, k)
						return
		Story.LIFT: use(p, "lift_kos")
		Story.SEMBUNYI:
			if p.hiding >= 0:
				say("sembunyi di lemari %d, keluar" % p.hiding)
				g.send_use("keluar_lemari")
				return
			if g.talking:
				return
			for id: int in g.W.items:
				if g.W.items[id].t == "kunci":
					if not hid:
						for n: int in g.level.hides:
							if g.level.area_of(g.level.hides[n].pos) == "jagal":
								hid = use(p, "lemari:%d" % n)
								return
					use(p, "item:%d" % id)
					return
			if not g.W.kunci_loker:
				return
			if int(g.W.doors.karyawan) == 2:
				use(p, "door:karyawan")
			elif g.W.lucut:
				use(p, "rak")
			else:
				go(p, g.level.markers.ratri_kantor)
		Story.KONTROL: go(p, g.level.markers.wiryo + Vector3(0.8, 0, 0))
		Story.PENDINGIN: use(p, "lubang")
		Story.IBU:
			if g.level.room_at(p.global_position) != "sarang:o":
				go(p, g.level.markers.boss + Vector3(0, 0, 5.2))
				return
			for want: String in ["jantung", "tali"]:
				for a: Area3D in g.boss.find_children("*", "Area3D", true, false):
					if a.get_meta("tipe", "") == "b" and str(a.get_meta("id")).begins_with(want) and a.collision_layer != 0 and a.is_visible_in_tree():
						arm(p)
						var at: Vector3 = a.find_children("*", "CollisionShape3D", true, false)[0].global_position
						var d: Vector3 = ((at - g.level.markers.boss) * Vector3(1, 0, 1)).normalized()
						go(p, at + d * (3.0 if want == "jantung" else -1.6))
						p.bot_shoot(at if want == "jantung" else Vector3(at.x, 1.4, at.z))
						if clock2 <= 0.0:
							clock2 = 8.0
							var q := PhysicsRayQueryParameters3D.create(p.eye(), at if want == "jantung" else Vector3(at.x, 1.4, at.z), 1 | 2 | 8 | 32)
							q.collide_with_areas = true
							var r := p.get_world_3d().direct_space_state.intersect_ray(q)
							say("boss %s %s ammo %s jeda %.2f isi %.2f sinar %s" % [want, g.boss.snap().slice(3), p.ammo, p._jeda, p._isi_t, r.get("collider")])
						return
		Story.PILIHAN:
			if g.W.area == "sarang":
				use(p, "lubang_balik")
			elif g.W.area == "jagal":
				if ending == "subuh":
					use(p, "tuas")
				elif ending == "kamar3" and not g.W.kunci_ratri:
					go(p, g.level.markers.tungku)
					if g._can_give_key():
						g.send_use("ratri")
				else:
					use(p, "lift_jagal")
			elif g.W.area == "kos":
				use(p, "gerbang")
