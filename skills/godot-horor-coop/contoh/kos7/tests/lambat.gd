extends Node
## Mode ramai: setelah bab diulang, pemain yang komputernya lambat harus kembali dengan senjata dan pelurunya sendiri.
## Server:  godot --headless --path . res://tests/lambat.tscn -- --server --port=7895
## Klien:   ... -- --join=127.0.0.1:7895 --nama=A --auto-start [--macet=8]     Status keluar klien 0 = LULUS.
## Penyusul: ... -- --join=127.0.0.1:7895 --nama=B --susul, dijalankan setelah A mulai main; harus langsung bersenjata.

const BAB := 7
var macet := 0.0
var server := false
var susul := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--server": server = true
		if a == "--susul": susul = true
		if a.begins_with("--macet="): macet = float(a.get_slice("=", 1))
	Story.mulai = BAB
	var m: Node = load("res://main.tscn").instantiate()
	m.name = "Main"
	get_tree().root.add_child.call_deferred(m)
	if server:
		await _sampai(func() -> bool: return Game.inst and Game.inst.P.size() == 2 and Net.titik.get("P", {}).size() == 2)
		await get_tree().create_timer(3.0).timeout
		Game.inst.bisa_ulang = true
		Net.ulangi()
		return
	if susul:
		await _sampai(func() -> bool: return _aku() != null)
		await get_tree().create_timer(2.0).timeout
		var b := _aku().bekal()
		var lengkap: bool = b.owned == [true, true, true] and b.reserve[1] + b.ammo[1] > 0 and b.reserve[2] + b.ammo[2] > 0
		print("[lambat] menyusul: %s %s %s %s" % [b.owned, b.ammo, b.reserve, "LULUS" if lengkap else "GAGAL"])
		get_tree().quit(int(not lengkap))
		return
	await _sampai(func() -> bool: return not Net.bekal.is_empty() and _aku() != null)
	# Peluru ditandai supaya ketahuan kalau yang kembali bekal baku, bukan bekal sendiri.
	_aku().ammo[1] = 7
	Net.bekal = _aku().bekal()
	var dulu: Dictionary = Net.bekal.duplicate(true)
	await Net.restarted
	if macet > 0.0:
		OS.delay_msec(int(macet * 1000))
	await get_tree().create_timer(12.0 - macet).timeout
	await _sampai(func() -> bool: return _aku() != null)
	await get_tree().create_timer(1.0).timeout
	var kini := _aku().bekal()
	var sama: bool = kini.owned == dulu.owned and kini.ammo == dulu.ammo and kini.reserve == dulu.reserve
	print("[lambat] macet %.0f dtk, sebelum %s %s %s, sesudah %s %s %s" % [macet, dulu.owned, dulu.ammo, dulu.reserve, kini.owned, kini.ammo, kini.reserve])
	print("[lambat] ", "LULUS" if sama else "GAGAL")
	get_tree().quit(int(not sama))


func _aku() -> Player:
	return Game.inst.players.get(Net.my_id()) if Game.inst and is_instance_valid(Game.inst) else null


func _sampai(syarat: Callable) -> void:
	while not syarat.call():
		await get_tree().process_frame
