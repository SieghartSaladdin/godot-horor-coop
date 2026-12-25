extends Node
## Autoload: sambungan, lobi, konfigurasi. Server dedicated: godot --headless -- --server [--port=7778]

signal lobby_changed
signal failed(msg: String)
signal started
signal finished
signal restarted
signal joined(id: int)
signal left(id: int)

const PORT := 7778
const MAX := 4
const VERSION := "1.5"
const CFG := "user://setelan.cfg"
## tolong = detik untuk menolong yang jatuh ke-1, ke-2, dan seterusnya. wulan = kapan jatahnya menolong pemain tunggal.
## lebih/jeda = jumlah dan jarak kemunculan monster, indra = jarak pandangnya.
const TINGKAT: Array[Dictionary] = [
	{"nama": "Normal", "ket": "Kalau gagal, ulang dari awal bab.", "tolong": [45.0, 30.0, 15.0], "wulan": "bab", "lebih": 0, "jeda": 1.0, "pukul": 1.0, "indra": 1.0, "barang": 1.0},
	{"nama": "Hard", "ket": "Monster lebih galak, peluru dikit.", "tolong": [30.0, 20.0, 10.0], "wulan": "sekali", "lebih": 1, "jeda": 0.8, "pukul": 1.3, "indra": 1.0, "barang": 0.7},
	{"nama": "Hardcore", "ket": "Kalau gagal, ulang dari nol.", "tolong": [20.0, 0.0], "wulan": "", "lebih": 2, "jeda": 0.65, "pukul": 1.6, "indra": 1.35, "barang": 0.45},
]
const KEYS := {
	"maju": KEY_W, "mundur": KEY_S, "kiri": KEY_A, "kanan": KEY_D, "lari": KEY_SHIFT, "jongkok": KEY_CTRL,
	"senter": KEY_F, "isi": KEY_R, "pakai": KEY_E, "senjata1": KEY_1, "senjata2": KEY_2, "senjata3": KEY_3, "menu": KEY_ESCAPE, "lewati": KEY_SPACE,
}

var my_name := "Pemain"
var names := {}
var dedicated := false
var in_game := false
var tingkat := 0
var titik := {}    # server: keadaan di awal bab terakhir; kosong = mulai dari bab pertama
var bekal := {}    # senjata dan peluru sendiri saat titik itu dicatat
var cfg := {"nama": "Pemain", "ip": "127.0.0.1", "volume": 0.8, "sens": 0.25, "kualitas": 1, "tingkat": 0, "fps": 60, "lihat_fps": true}
const BARIS := 360.0    # tinggi gambar 3D. Sengaja tidak bisa dipilih: lebih tajam dari ini sosoknya jadi jelas dan tidak seram


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a: String in KEYS:
		InputMap.add_action(a)
		var k := InputEventKey.new()
		k.physical_keycode = KEYS[a]
		InputMap.action_add_event(a, k)
	InputMap.add_action("tembak")
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("tembak", m)

	var f := ConfigFile.new()
	if f.load(CFG) == OK:
		for k: String in cfg:
			cfg[k] = f.get_value("setelan", k, cfg[k])
	my_name = cfg.nama
	tingkat = clampi(int(cfg.tingkat), 0, TINGKAT.size() - 1)

	multiplayer.peer_disconnected.connect(_on_left)
	multiplayer.connected_to_server.connect(func() -> void: _register.rpc_id(1, my_name, VERSION))
	multiplayer.connection_failed.connect(func() -> void: _drop("Tidak bisa tersambung. Cek IP, Tailscale, dan apakah server menyala atau sudah penuh."))
	multiplayer.server_disconnected.connect(func() -> void: _drop("Sambungan ke server terputus."))

	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--tingkat="):
			tingkat = clampi(int(a.get_slice("=", 1)), 0, TINGKAT.size() - 1)
	if args.has("--server") or OS.has_feature("dedicated_server"):
		dedicated = true
		var port := PORT
		for a in args:
			if a.begins_with("--port="):
				port = int(a.get_slice("=", 1))
		if not host(port):
			printerr("Gagal membuka port %d/udp" % port)
			get_tree().quit(1)


## Gambar 3D 360 baris dan batas FPS. Tulisan dan menu selalu setajam layar.
func terap_gambar() -> void:
	var w := get_window()
	var tinggi := float(w.size.y)
	RenderingServer.global_shader_parameter_set("baris", minf(BARIS, tinggi))
	w.scaling_3d_scale = clampf(720.0 / tinggi, 0.25, 1.0)
	Engine.max_fps = maxi(int(cfg.fps), 0)    # 0 = tanpa batas
	# VSync menahan FPS di Hz layar, jadi angka yang lebih tinggi dari itu hanya tercapai tanpa VSync.
	var vsync := Engine.max_fps > 0 and Engine.max_fps <= DisplayServer.screen_get_refresh_rate()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)


## Pemain melihat pingnya sendiri ke server, tuan rumah melihat ping tiap teman.
func ping() -> String:
	var p := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if p == null or p.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return ""
	var t := ""
	for id in multiplayer.get_peers():
		var k := p.get_peer(id) if multiplayer.is_server() or id == 1 else null
		if k:
			var ms := "%d ms" % k.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
			t += "    " + (ms if id == 1 else "%s %s" % [names.get(id, "?"), ms])
	return t


func save_cfg() -> void:
	cfg.nama = clean(str(cfg.nama))
	my_name = cfg.nama
	var f := ConfigFile.new()
	for k: String in cfg:
		f.set_value("setelan", k, cfg[k])
	f.save(CFG)


## Nama datang dari jaringan: buang kode BBCode dan karakter kontrol, batasi panjang.
static func clean(s: String) -> String:
	var o := ""
	for c in s.strip_edges():
		if c.unicode_at(0) >= 32 and c not in ["[", "]"]:
			o += c
	o = o.left(16).strip_edges()
	return o if o != "" else "Pemain"


func my_id() -> int:
	return multiplayer.get_unique_id()


## Lobi untuk satu orang, supaya tingkat kesulitannya bisa dipilih dulu.
func sendiri() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	names = {1: my_name}
	lobby_changed.emit()


func solo() -> void:
	sendiri()
	request_start()


## Tuan rumah yang memilih; di server tanpa pemain, siapa pun di lobi.
func boleh_pilih() -> bool:
	return multiplayer.is_server() or not names.has(1)


func pilih_tingkat(t: int) -> void:
	if multiplayer.is_server():
		if not in_game:
			if not dedicated:
				cfg.tingkat = t
				save_cfg()
			_set_tingkat.rpc(t)
	elif boleh_pilih():
		_minta_tingkat.rpc_id(1, t)


@rpc("any_peer", "reliable")
func _minta_tingkat(t: int) -> void:
	if multiplayer.is_server() and dedicated and names.has(multiplayer.get_remote_sender_id()):
		pilih_tingkat(clampi(t, 0, TINGKAT.size() - 1))


@rpc("authority", "call_local", "reliable")
func _set_tingkat(t: int) -> void:
	tingkat = t
	lobby_changed.emit()


## Setelah bad ending: rakit ulang permainan dari awal bab terakhir, tanpa lewat lobi.
func ulangi() -> void:
	if not multiplayer.is_server():
		_minta_ulang.rpc_id(1)
	elif in_game and Game.inst and Game.inst.bisa_ulang:
		_log("mengulang dari bab terakhir")
		_ulang.rpc()


@rpc("any_peer", "reliable")
func _minta_ulang() -> void:
	if multiplayer.is_server() and names.has(multiplayer.get_remote_sender_id()):
		ulangi()


@rpc("authority", "call_local", "reliable")
func _ulang() -> void:
	restarted.emit()


func host(port := PORT) -> bool:
	var p := ENetMultiplayerPeer.new()
	if p.create_server(port, MAX if dedicated else MAX - 1) != OK:
		failed.emit("Port %d sudah dipakai program lain." % port)
		return false
	multiplayer.multiplayer_peer = p
	names = {} if dedicated else {1: my_name}
	_log("server buka di port %d/udp, menunggu pemain" % port)
	lobby_changed.emit()
	return true


func join(ip: String, port := PORT) -> void:
	var p := ENetMultiplayerPeer.new()
	if p.create_client(ip, port) != OK:
		failed.emit("Alamat IP tidak valid.")
		return
	multiplayer.multiplayer_peer = p
	names = {}
	await get_tree().create_timer(8.0, true, false, true).timeout    # waktu nyata, tidak ikut Engine.time_scale
	if multiplayer.multiplayer_peer == p and p.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTING:
		_drop("Server tidak menjawab. Cek IP, Tailscale, dan apakah server menyala.")


func leave() -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	names = {}
	if in_game:
		in_game = false
		finished.emit()
	lobby_changed.emit()


func request_start() -> void:
	if multiplayer.is_server():
		_do_start()
	else:
		_ask_start.rpc_id(1)


## Server: akhiri permainan, semua kembali ke lobi.
func end_game() -> void:
	if in_game:
		_finish.rpc()


func _drop(msg: String) -> void:
	leave()
	failed.emit(msg)


func _log(s: String) -> void:
	if dedicated:
		print("[%s] %s" % [Time.get_time_string_from_system(), s])


func _do_start() -> void:
	if in_game or names.is_empty():
		return
	_log("permainan mulai (%s): %s" % [TINGKAT[tingkat].nama, ", ".join(names.values())])
	titik = {}
	_start.rpc()


func _on_left(id: int) -> void:
	if not multiplayer.is_server() or not names.has(id):
		return
	_log("%s keluar" % names[id])
	names.erase(id)
	_names.rpc(names)
	left.emit(id)
	if names.is_empty() and in_game:
		_log("semua pemain keluar, kembali ke lobi")
		in_game = false
		finished.emit()


@rpc("any_peer", "reliable")
func _register(n: String, v: String) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if v != VERSION:
		_rejected.rpc_id(id, "Versi game berbeda. Server: %s, kamu: %s." % [VERSION, v.left(12)])
		await get_tree().create_timer(1.0).timeout
		if multiplayer.get_peers().has(id):
			multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	names[id] = clean(n)
	_log("%s masuk (%d/%d)" % [names[id], names.size(), MAX])
	_names.rpc(names)
	_set_tingkat.rpc_id(id, tingkat)
	if in_game:
		_start.rpc_id(id)
	joined.emit(id)


@rpc("authority", "reliable")
func _rejected(msg: String) -> void:
	_drop.call_deferred(msg)


@rpc("authority", "call_local", "reliable")
func _names(n: Dictionary) -> void:
	names = n
	lobby_changed.emit()


@rpc("any_peer", "reliable")
func _ask_start() -> void:
	if multiplayer.is_server() and names.has(multiplayer.get_remote_sender_id()):
		_do_start()


@rpc("authority", "call_local", "reliable")
func _start() -> void:
	in_game = true
	bekal = {}
	started.emit()


@rpc("authority", "call_local", "reliable")
func _finish() -> void:
	in_game = false
	finished.emit()
