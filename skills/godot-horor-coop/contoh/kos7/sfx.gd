extends Node
## Autoload: semua bunyi. Diam total di server dedicated dan mode headless.

const SUARA := {"RATRI": "ratri", "WIRYO": "wiryo", "BAYU": "bayu", "IBU": "ibu_"}

var aktif := false
var _cache := {}
var _p3: Array[AudioStreamPlayer3D] = []
var _p2: Array[AudioStreamPlayer] = []
var _n3 := 0
var _n2 := 0
var _amb: AudioStreamPlayer
var _amb_name := ""
var _durasi := {}              # kunci rekaman → detik; dipakai server untuk menunggu dialog selesai
var _dub3: AudioStreamPlayer3D
var _dub2: AudioStreamPlayer
var hilang := {}               # kalimat tanpa rekaman, dibaca bot tes
var _ucapan := 0   # nomor ucapan terakhir; yang lama berhenti kalau nomornya basi, sama seperti subtitle


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists("res://assets/dub/durasi.json"):
		_durasi = (load("res://assets/dub/durasi.json") as JSON).data
	aktif = not Net.dedicated and DisplayServer.get_name() != "headless"
	if not aktif:
		return
	for i in 24:
		var p := AudioStreamPlayer3D.new()
		p.attenuation_filter_cutoff_hz = 3500.0
		p.panning_strength = 1.3
		add_child(p)
		_p3.append(p)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_p2.append(p)
	_dub3 = AudioStreamPlayer3D.new()
	_dub3.unit_size = 7.0      # dialog cerita harus tetap terdengar dari ruang sebelah
	_dub3.panning_strength = 0.8
	add_child(_dub3)
	_dub2 = AudioStreamPlayer.new()
	add_child(_dub2)
	_buat_bus()
	apply_volume()
	stream("sentak")
	stream("kaget")    # dimuat dari awal: jumpscare pertama tidak boleh menunggu disk
	Net.finished.connect(_hening)


func apply_volume() -> void:
	if aktif:
		AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Net.cfg.volume, 0.0001)))


func play(name: String, pos = null, vol_db := 0.0, pitch_rand := 0.08, max_dist := 30.0) -> void:
	_bunyi(name, pos, vol_db, 1.0 + randf_range(-pitch_rand, pitch_rand), max_dist)


## Jumpscare: semua bunyi lain diputus di frame yang sama supaya hentakannya sendirian, lalu suasana kembali pelan.
func kejut(suara := "kaget") -> void:
	if not aktif:
		return
	for p: Node in _p2 + _p3 + [_dub2, _dub3]:
		p.stop()
	_ucapan += 1
	if _amb:
		_amb.volume_linear = 0.0
		_geser(_amb, db_to_linear(-8.0), 3.0)
	play(suara, null, 0.0, 0.0)


func loop(name: String, vol_db := -8.0) -> void:
	if not aktif:
		return
	var tujuan := db_to_linear(vol_db)
	if name == _amb_name:
		if _amb:
			_geser(_amb, tujuan)
		return
	_amb_name = name
	if _amb:
		_geser(_amb, 0.0).tween_callback(_amb.queue_free)
		_amb = null
	var s := stream(name) if name != "" else null
	if s:
		_amb = AudioStreamPlayer.new()
		_amb.stream = s
		_amb.volume_linear = 0.0
		add_child(_amb)
		_amb.play()
		_geser(_amb, tujuan)


static func kunci_dub(who: String, text: String) -> String:
	return who.to_lower().replace(" ", "_") + "_" + text.md5_text().left(12)


## Lama rekaman, 0 kalau kalimat ini belum direkam.
func durasi_dub(who: String, text: String) -> float:
	var d: float = _durasi.get(kunci_dub(who, text), 0.0)
	if d == 0.0 and who != "":
		hilang[who + " | " + text] = true
	return d


## Interkom dan kaset terdengar sempit, sarang bergema.
func _buat_bus() -> void:
	for b: Array in [["Interkom", 450.0, 2600.0, 0.35], ["Kaset", 260.0, 3600.0, 0.12], ["Gua", 0.0, 0.0, 0.0]]:
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, b[0])
		if b[1] > 0.0:
			var hp := AudioEffectHighPassFilter.new()
			hp.cutoff_hz = b[1]
			AudioServer.add_bus_effect(i, hp)
			var lp := AudioEffectLowPassFilter.new()
			lp.cutoff_hz = b[2]
			AudioServer.add_bus_effect(i, lp)
			var ds := AudioEffectDistortion.new()
			ds.mode = AudioEffectDistortion.MODE_OVERDRIVE
			ds.drive = b[3]
			AudioServer.add_bus_effect(i, ds)
		else:
			var rv := AudioEffectReverb.new()
			rv.room_size = 0.9
			rv.damping = 0.35
			rv.wet = 0.45
			AudioServer.add_bus_effect(i, rv)


## Putar rekaman; false kalau belum ada, supaya gumaman lama yang jalan.
func _dubbing(who: String, text: String, pos, nada: float, di_sarang: bool) -> bool:
	var path := "res://assets/dub/%s.mp3" % kunci_dub(who, text)
	if not ResourceLoader.exists(path):
		return false
	_dub3.stop()
	_dub2.stop()
	var bus := "Master"
	if who == "IBU" or (who == "BAYU" and di_sarang):
		bus = "Gua"
	elif who == "BAYU":
		bus = "Kaset"
	elif pos == null and who in ["WIRYO", "RATRI"]:
		bus = "Interkom"
	var p: Node = _dub3 if pos is Vector3 else _dub2
	if pos is Vector3:
		_dub3.global_position = pos
	p.stream = load(path)
	p.pitch_scale = nada
	p.bus = bus
	p.volume_db = 2.0    # puncak rekaman 0.8, jadi 2 dB belum pecah
	p.play()
	return true


func voice(who: String, text: String, pos = null, nada := 1.0, di_sarang := false) -> void:
	if aktif and _dubbing(who, text, pos, nada, di_sarang):
		_ucapan += 1    # hentikan gumaman yang masih jalan
		return
	var suku: String = SUARA.get(who.to_upper(), "")
	if not aktif or suku == "":
		return
	_ucapan += 1
	var no := _ucapan
	for l: Array in irama(text, suku == "ibu_"):
		if l[0] >= 0:
			_bunyi(suku + str(l[0]), pos, -3.0, l[2], 26.0)
		await get_tree().create_timer(l[1]).timeout
		if _ucapan != no:
			return


## Ritme ucapan: daftar [suku kata 0..5 atau -1 untuk jeda, detik sampai langkah berikutnya, nada].
static func irama(text: String, lambat := false) -> Array:
	var o := []
	var lalu := -1
	var tempo := 0.27 if lambat else 0.105
	for kata in text.split(" ", false):
		var vokal := 0
		for c in kata.to_lower():
			vokal += int(c in "aiueo")
		for i in clampi(vokal, 1, 1 if lambat else 5):
			var s := randi() % 6
			if s == lalu:
				s = (s + 1 + randi() % 5) % 6
			lalu = s
			o.append([s, tempo * randf_range(0.85, 1.2), randf_range(0.94, 1.06)])
		var jeda := 0.05
		if kata.ends_with("...") or kata.ends_with("…"):
			jeda = 0.6
		elif kata[-1] in ".!?":
			jeda = 0.4
			o[-1][2] *= 1.12 if kata[-1] == "?" else 0.9
		elif kata[-1] in ",;:":
			jeda = 0.22
		o.append([-1, jeda, 1.0])
	return o


func stream(name: String) -> AudioStream:
	if not _cache.has(name):
		var path := "res://assets/audio/%s.wav" % name
		var s: AudioStreamWAV = load(path) if ResourceLoader.exists(path) else null
		if s == null:
			push_warning("Suara tidak ada: " + name)
		elif name.begins_with("loop_"):
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = roundi(s.get_length() * s.mix_rate) - 1   # inklusif: lewat satu sampel saja sudah meletup
		_cache[name] = s
	return _cache[name]


func _bunyi(name: String, pos, vol_db: float, pitch: float, max_dist: float) -> void:
	if not aktif:
		return
	var s := stream(name)
	if s == null:
		return
	if pos is Vector3:
		var p := _p3[_n3]
		for i in _p3.size():   # cari yang menganggur mulai dari yang paling lama dipakai
			var q := _p3[(_n3 + i) % _p3.size()]
			if not q.playing:
				p = q
				break
		_n3 = (_p3.find(p) + 1) % _p3.size()
		p.global_position = pos
		p.max_distance = max_dist
		p.unit_size = max_dist * 0.15
		p.stream = s
		p.volume_db = vol_db
		p.pitch_scale = pitch
		p.play()
	else:
		var p := _p2[_n2]
		for i in _p2.size():
			var q := _p2[(_n2 + i) % _p2.size()]
			if not q.playing:
				p = q
				break
		_n2 = (_p2.find(p) + 1) % _p2.size()
		p.stream = s
		p.volume_db = vol_db
		p.pitch_scale = pitch
		p.play()


func _geser(p: AudioStreamPlayer, ke: float, lama := 2.0) -> Tween:
	if p.has_meta("tw"):
		(p.get_meta("tw") as Tween).kill()
	var t := create_tween()
	t.tween_property(p, "volume_linear", ke, lama)
	p.set_meta("tw", t)
	return t


func bungkam() -> void:
	_ucapan += 1
	if aktif:
		_dub3.stop()
		_dub2.stop()


func _hening() -> void:
	bungkam()
	for p in _p3:
		p.stop()
	for p in _p2:
		p.stop()
