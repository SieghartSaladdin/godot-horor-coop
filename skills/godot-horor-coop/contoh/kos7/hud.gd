class_name Hud
extends CanvasLayer
## Tampilan di layar pemain. Tema, kertas, dan kotak setelan di bagian bawah juga dipakai menu utama.

const KREM := Color("ece3cb")
const REDUP := Color("b9ae95")
const TINTA := Color("261b13")
const KERTAS := Color("cfbd92")
const PAPAN := Color("18392e")
const MERAH := Color("a5281c")
const HITAM := Color("0c0a08")
const TOKOH := {"RATRI": Color("f0bd72"), "WIRYO": Color("a9cc93"), "BAYU": Color("95bfe0"), "IBU": Color("f0806c"), "PAK UDIN": Color("b9c3d6")}
const SENJATA := ["Parang", "Pistol", "Shotgun"]

var hold := 0.0
var note_open := false
var fade_ke := 0

var _mat: ShaderMaterial
var _alat: Control
var _obj: Control
var _obj_teks: Label
var _obj_tunggu := ""
var _prompt: Control
var _prompt_teks: Benda.Pita
var _toast: VBoxContainer
var _hitam: ColorRect
var _narasi: Label
var _sub: VBoxContainer
var _sub_nama: Benda.Pita
var _sub_teks: RichTextLabel
var _mati: Control
var _mati_buku: Control
var _bilah: Control
var _sorot_t := 0.0
var _jatuh := false
var _catatan: Control
var _akhir: Control
var _menu: Control

var _pilih: VBoxContainer
var _pilih_no := 0
var _pilih_baris: Array[HBoxContainer] = []
var _pilih_sisa := 0.0
var _pilih_lama := 1.0
var _pilih_garis: ColorRect
var _pilihanku := -1
var _lewat: VBoxContainer
var _lewat_teks: Benda.Pita
var _lewat_garis: ColorRect
var _lewat_tahan := 0.0
var _lewat_kirim := false

var _tw_jeda: Tween
var _tw_hitam: Tween
var _tw_narasi: Tween
var _tw_sub: Tween
var _tw_obj: Tween
var _luka := 0.0
var _kejut := 0.0    # hentakan gambar saat jumpscare
var _sekarat := 0.0
var _detak := 0.0
var _sisa_mati := 0.0
var _abai := 0.0          # jeda setelah kertas dibuka supaya tekan E yang sama tidak langsung menutupnya
var _tutup_kertas := false
var _beku_awal := false
var _beku := false


func _ready() -> void:
	layer = 5
	var pasca := layar_pasca()
	_mat = pasca.material
	add_child(pasca)

	_alat = _penuh()
	_alat.theme = tema()
	_alat.draw.connect(_gambar_alat)

	# Tujuan: secarik kertas berselotip di pojok kiri atas.
	_obj = kertas(Vector2(200, 60))
	_obj.pivot_offset = Vector2.ZERO
	_obj.rotation_degrees = -1.6
	_obj.modulate.a = 0.0
	_alat.add_child(_obj)
	_obj.draw.connect(func() -> void: Benda.selotip(_obj, Vector2(_obj.size.x * 0.5, 1)))
	_obj_teks = _label(_obj, "", 21, TINTA)
	_obj_teks.add_theme_font_override("font", huruf("tebal"))
	_obj_teks.add_theme_constant_override("outline_size", 0)
	_obj_teks.position = Vector2(20, 18)

	_prompt = HBoxContainer.new()
	_alat.add_child(_prompt)
	_taruh(_prompt, 0.6)
	_prompt.add_theme_constant_override("separation", 6)
	_prompt.add_child(Benda.Pita.new("E", 19, Benda.PITA_MERAH))
	_prompt_teks = Benda.Pita.new("", 19)
	_prompt.add_child(_prompt_teks)
	_prompt.hide()

	_toast = VBoxContainer.new()
	_alat.add_child(_toast)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_toast.position += Vector2(-28, 40)
	_toast.add_theme_constant_override("separation", 7)

	_hitam = ColorRect.new()
	_hitam.color = Color.BLACK
	_hitam.modulate.a = 0.0
	add_child(_hitam)
	_hitam.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_narasi = _label(_penuh(), "", 27, KREM)
	_narasi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_narasi.offset_left = 200
	_narasi.offset_right = -200
	_narasi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_narasi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_narasi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_narasi.modulate.a = 0.0

	_sub = VBoxContainer.new()
	_sub.theme = tema()
	_penuh().add_child(_sub)
	_taruh(_sub, 1.0)
	_sub.offset_top = -104
	_sub.offset_bottom = -104
	_sub.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_sub.modulate.a = 0.0
	_sub_nama = Benda.Pita.new("", 15)
	_sub_nama.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_sub.add_child(_sub_nama)
	_sub_teks = RichTextLabel.new()
	_sub_teks.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_sub_teks.add_theme_constant_override("outline_size", 10)
	_sub_teks.add_theme_color_override("font_outline_color", Color(HITAM, 0.92))
	_sub_teks.bbcode_enabled = true
	_sub_teks.fit_content = true
	_sub_teks.scroll_active = false
	_sub.add_child(_sub_teks)

	# Pilihan jawaban: pita label di atas subtitle. Di atas layar hitam juga, karena ada pertanyaan dalam gelap.
	_pilih = VBoxContainer.new()
	_pilih.theme = tema()
	_penuh().add_child(_pilih)
	_taruh(_pilih, 1.0)
	_pilih.offset_top = -196
	_pilih.offset_bottom = -196
	_pilih.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_pilih.add_theme_constant_override("separation", 7)
	_pilih.hide()

	_lewat = VBoxContainer.new()
	_penuh().add_child(_lewat)
	_taruh(_lewat, 1.0)
	_lewat.offset_top = -26
	_lewat.offset_bottom = -26
	_lewat.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_lewat.add_theme_constant_override("separation", 4)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	_lewat.add_child(h)
	h.add_child(Benda.Pita.new("Spasi", 13, Benda.PITA_MERAH))
	_lewat_teks = Benda.Pita.new("", 13)
	h.add_child(_lewat_teks)
	_lewat_garis = _garis(_lewat)
	_lewat.hide()

	_mati = _penuh()
	var gelap := ColorRect.new()
	gelap.color = Color(0.04, 0.0, 0.0, 0.15)
	_mati.add_child(gelap)
	gelap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Jatuh: secarik kertas di atas, supaya badan sendiri dan teman yang datang tetap kelihatan.
	_mati_buku = kertas(Vector2(470, 118))
	_mati.add_child(_mati_buku)
	_taruh(_mati_buku, 0.035)
	_mati_buku.rotation_degrees = 1.2
	_mati_buku.draw.connect(_gambar_mati)
	_mati.hide()

	# Garis hitam atas-bawah selama kamera ditarik ke jumpscare.
	_bilah = _penuh()
	for atas: bool in [true, false]:
		var b := ColorRect.new()
		b.color = Color.BLACK
		_bilah.add_child(b)
		b.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if atas else Control.PRESET_BOTTOM_WIDE)
	_bilah.hide()

	# HUD tidak boleh menelan klik tembak.
	for c: Control in find_children("*", "Control", true, false):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE


# ---------- dipanggil modul lain ----------

func set_prompt(text: String) -> void:
	_prompt.visible = text != "" and _pilih_no == 0
	if text != "":
		_prompt_teks.teks = text


func subtitle(who: String, text: String, dur: float) -> void:
	if _akhir:
		return
	text = text.replace("[", "[lb]")
	if who == "":
		text = "[i]%s[/i]" % text
	_ulang(_tw_sub)
	_tw_sub = create_tween()
	_tw_sub.tween_property(_sub, "modulate:a", 0.0, 0.09 * _sub.modulate.a)
	_tw_sub.tween_callback(_isi_sub.bind(who, text))
	_tw_sub.tween_property(_sub, "modulate:a", 1.0, 0.14)
	_tw_sub.tween_interval(maxf(dur, 0.8))
	_tw_sub.tween_property(_sub, "modulate:a", 0.0, 0.35)


func pilihan(no: int, opsi: Array, lama: float, ramai: bool, ulang: bool) -> void:
	_kosongkan_pilihan()
	if ulang and _sub_teks.text != "":   # pertanyaannya tetap terbaca selama pemain memilih
		_ulang(_tw_sub)
		_tw_sub = create_tween()
		_tw_sub.tween_property(_sub, "modulate:a", 1.0, 0.1)
		_tw_sub.tween_interval(lama)
		_tw_sub.tween_property(_sub, "modulate:a", 0.0, 0.3)
	_pilih_no = no
	_pilih_lama = lama
	_pilih_sisa = lama
	_pilihanku = -1
	for i in opsi.size():
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		_pilih.add_child(h)
		h.add_child(Benda.Pita.new(str(i + 1), 18, Benda.PITA_MERAH))
		h.add_child(Benda.Pita.new(str(opsi[i]), 18))
		_pilih_baris.append(h)
	_pilih_garis = _garis(_pilih)
	if ramai:
		_label(_pilih, "Suara terbanyak yang dipakai", 15, KREM).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pilih.modulate.a = 0.0
	_pilih.create_tween().tween_property(_pilih, "modulate:a", 1.0, 0.2)
	Sfx.play("click", null, -14.0)


## Nama tiap pemilih ditempel di belakang jawabannya.
func hitungan(no: int, suara: Dictionary) -> void:
	if no != _pilih_no:
		return
	for i in _pilih_baris.size():
		var h := _pilih_baris[i]
		while h.get_child_count() > 2:
			h.get_child(2).free()
		for id: int in suara:
			if suara[id] == i and Game.inst.P.size() > 1:
				h.add_child(Benda.Pita.new(str(Game.inst.P.get(id, {}).get("name", "?")), 12, Benda.PITA_BIRU))


func tutup_pilihan(no: int, menang: int) -> void:
	if no != _pilih_no:
		return
	_pilih_no = 0
	for i in _pilih_baris.size():
		if i != menang:
			_pilih_baris[i].modulate.a = 0.25
	_pilih_garis.hide()
	_ulang(_tw_sub)
	_tw_sub = create_tween()
	_tw_sub.tween_property(_sub, "modulate:a", 0.0, 0.2)
	var t := _pilih.create_tween()
	t.tween_interval(0.8 if Game.inst.P.size() > 1 and menang >= 0 else 0.15)
	t.tween_property(_pilih, "modulate:a", 0.0, 0.25)
	t.tween_callback(func() -> void:
		if _pilih_no == 0:
			_kosongkan_pilihan())


func _kosongkan_pilihan() -> void:
	_pilih_baris.clear()
	for c in _pilih.get_children():
		_pilih.remove_child(c)
		c.queue_free()


func _pilih_jawaban(i: int) -> void:
	_pilihanku = i
	for j in _pilih_baris.size():
		_pilih_baris[j].modulate.a = 1.0 if j == i else 0.55
	Sfx.play("click", null, -8.0)
	Game.inst.kirim_suara(_pilih_no, i)


func tawar_lewat(jalan: bool, mau: int, perlu: int) -> void:
	_lewat.visible = jalan
	_lewat_teks.teks = "Tahan: lewati adegan" if mau == 0 else "Lewati adegan, %d dari %d setuju" % [mau, perlu]
	if not jalan or mau == 0:
		_lewat_kirim = false
		_lewat_tahan = 0.0


## Garis tipis penunjuk waktu; panjangnya diatur lewat scale.x dari tengah.
func _garis(induk: Control) -> ColorRect:
	var c := ColorRect.new()
	c.color = KREM
	c.custom_minimum_size = Vector2(0, 3)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	induk.add_child(c)
	return c


func _proses_pilihan(dt: float) -> void:
	var bebas := _menu == null and not note_open
	_pilih.visible = bebas and _pilih.get_child_count() > 0
	if _pilih_no > 0:
		_pilih_sisa -= dt
		_pilih_garis.pivot_offset = _pilih_garis.size / 2.0
		_pilih_garis.scale.x = clampf(_pilih_sisa / _pilih_lama, 0.0, 1.0)
	var tekan := bebas and Input.is_action_pressed("lewati")
	if _akhir:
		if tekan and _tw_jeda and _tw_jeda.is_valid():
			_tw_jeda.custom_step(dt * 8.0)
		return
	if not _lewat.visible:
		return
	_lewat_tahan = minf(_lewat_tahan + dt / 0.7, 1.0) if tekan or _lewat_kirim else 0.0
	_lewat_garis.pivot_offset = _lewat_garis.size / 2.0
	_lewat_garis.scale.x = _lewat_tahan
	_lewat.modulate.a = 1.0 if tekan or _lewat_kirim else 0.62
	if _lewat_tahan >= 1.0 and not _lewat_kirim:
		_lewat_kirim = true
		Game.inst.minta_lewat()


func objective(text: String) -> void:
	_obj_tunggu = text
	if text == "":
		_ulang(_tw_obj)
		_obj.modulate.a = 0.0


func toast(text: String) -> void:
	if _toast.get_child_count() >= 4:
		_toast.get_child(0).free()
	var l := Benda.Pita.new(text.trim_suffix("."), 17, Benda.PITA_BIRU)
	l.size_flags_horizontal = Control.SIZE_SHRINK_END
	_toast.add_child(l)
	var t := l.create_tween()
	t.tween_interval(2.6)
	t.tween_property(l, "modulate:a", 0.0, 0.5)
	t.tween_callback(l.queue_free)


func note(title: String, text: String) -> void:
	if _catatan:
		_catatan.free()
	note_open = true
	_tutup_kertas = false
	_abai = 0.25
	_catatan = _penuh()
	var redup := ColorRect.new()
	redup.color = Color(0, 0, 0, 0.55)
	_catatan.add_child(redup)
	redup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var f := huruf("mono")
	var ukuran := 19
	while ukuran > 12 and _tinggi(f, text, ukuran) > 470.0:
		ukuran -= 1
	var k := kertas(Vector2(580, clampf(_tinggi(f, text, ukuran) + 160.0, 330.0, 620.0)))
	_catatan.add_child(k)
	k.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	k.offset_top -= 14
	k.offset_bottom -= 14
	k.rotation_degrees = -1.1
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	k.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 50
	v.offset_right = -46
	v.offset_top = 40
	if title != "":
		var j := _label(v, title, 25, TINTA)
		j.add_theme_font_override("font", huruf("tebal"))
		j.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var isi := _label(v, text, 19, TINTA)
	isi.add_theme_font_override("font", f)
	isi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	isi.add_theme_font_size_override("font_size", ukuran)
	for l: Label in v.get_children():
		l.add_theme_constant_override("outline_size", 0)
	var kaki := Benda.Pita.new("E tutup", 16, Benda.PITA_MERAH)
	_catatan.add_child(kaki)
	kaki.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	kaki.grow_horizontal = Control.GROW_DIRECTION_BOTH
	kaki.grow_vertical = Control.GROW_DIRECTION_BEGIN
	kaki.offset_bottom = -14
	_catatan.modulate.a = 0.0
	_catatan.create_tween().tween_property(_catatan, "modulate:a", 1.0, 0.18)
	move_child(_catatan, _mati.get_index() + 1)
	_atur_beku()


func fade(to: float, dur: float) -> void:
	fade_ke += 1
	if to < 1.0:
		_ulang(_tw_narasi)
		create_tween().tween_property(_narasi, "modulate:a", 0.0, minf(dur, 0.3))
	_ulang(_tw_hitam)
	if dur <= 0.0:
		_hitam.modulate.a = to
		return
	_tw_hitam = create_tween()
	_tw_hitam.tween_property(_hitam, "modulate:a", to, dur)


## Layar sedang hitam karena adegan: pemain tidak boleh bergerak atau mengayun senjata di baliknya.
func tertutup() -> bool:
	return _hitam.modulate.a > 0.5


func black_text(lines: Array, per: float) -> void:
	fade(1.0, minf(0.4, per * 0.25) * (1.0 - _hitam.modulate.a))
	_ulang(_tw_narasi)
	_narasi.modulate.a = 0.0
	var pudar := minf(0.9, per * 0.25)
	_tw_narasi = create_tween()
	for l: Variant in lines:
		_tw_narasi.tween_callback(_narasi.set_text.bind(str(l)))
		_tw_narasi.tween_property(_narasi, "modulate:a", 1.0, pudar)
		_tw_narasi.tween_interval(per - pudar * 2.0)
		_tw_narasi.tween_property(_narasi, "modulate:a", 0.0, pudar)


func hurt(k: float) -> void:
	_luka = clampf(maxf(_luka, k), 0.0, 1.0)


func death(on: bool, secs: float) -> void:
	_jatuh = on
	_sisa_mati = secs
	if on:
		_tutup_catatan()
		_luka = 1.0
		_mati.modulate.a = 0.0
		_mati.create_tween().tween_property(_mati, "modulate:a", 1.0, 0.9)


## Jadikan layarnya adegan: garis hitam tipis, alat dan catatan disingkirkan.
func sorot(lama: float) -> void:
	_tutup_catatan()
	_sorot_t = lama
	_bilah.show()


## Gambar tersentak di frame yang sama dengan suaranya.
func hentak() -> void:
	_kejut = 1.0


func _proses_sorot(dt: float) -> void:
	if not _bilah.visible:
		return
	_sorot_t -= dt
	var tebal: float = _bilah.get_child(0).size.y
	tebal = move_toward(tebal, _bilah.size.y * 0.085 if _sorot_t > 0.0 else 0.0, dt * _bilah.size.y * 0.6)
	_bilah.get_child(0).offset_bottom = tebal
	_bilah.get_child(1).offset_top = -tebal
	_bilah.visible = tebal > 0.0 or _sorot_t > 0.0


## buruk: 0 = tamat, 1 = bad ending yang boleh diulang dari bab terakhir, 2 = bad ending tanpa ulang.
func ending(title: String, lines: Array, buruk := 0) -> void:
	if _akhir:
		return
	_tutup_catatan()
	_akhir = _penuh()
	if buruk > 0:
		_akhir.set_meta("buruk", title)
	_kosongkan_pilihan()
	_pilih_no = 0
	_lewat_teks.teks = "Tahan: percepat"
	_lewat_garis.scale.x = 0.0
	_lewat.modulate.a = 0.45
	_lewat.show()
	_atur_beku()
	fade(1.0, 2.0 * (1.0 - _hitam.modulate.a))
	_ulang(_tw_sub)
	create_tween().tween_property(_sub, "modulate:a", 0.0, 1.0)
	await _jeda(2.4)
	Sfx.loop("")   # sesudah jeda: sinkronisasi W tepat setelah tamat menyalakan ambience lagi
	Sfx.play("akhir", null, -2.0, 0.0)

	var bait := VBoxContainer.new()
	bait.add_theme_constant_override("separation", 22)
	_akhir.add_child(bait)
	bait.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	bait.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bait.grow_vertical = Control.GROW_DIRECTION_BOTH
	for i in lines.size():
		var s := str(lines[i])
		if bait.get_child_count() == 0:
			# Bait disusun utuh dulu supaya baris yang sudah tampil tidak bergeser.
			for j in range(i, lines.size()):
				if str(lines[j]) == "" or bait.get_child_count() == 4:
					break
				var l := _label(bait, str(lines[j]), 25, KREM)
				l.custom_minimum_size.x = 780
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				l.modulate.a = 0.0
				l.set_meta("i", j)
			bait.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		var habis := true
		for l: Label in bait.get_children():
			if l.get_meta("i") == i:
				create_tween().tween_property(l, "modulate:a", 1.0, 1.4)
				await _jeda(2.2 + s.length() * 0.045)
			habis = habis and l.get_meta("i") <= i
		if habis and bait.get_child_count() > 0:
			await _jeda(1.2)
			var t := create_tween()
			t.tween_property(bait, "modulate:a", 0.0, 1.3)
			t.tween_interval(0.5)
			await t.finished
			for l in bait.get_children():
				l.free()
			bait.modulate.a = 1.0
	bait.queue_free()
	_lewat.hide()

	var tutup := VBoxContainer.new()
	tutup.add_theme_constant_override("separation", 8)
	_akhir.add_child(tutup)
	tutup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tutup.offset_left = 120
	tutup.offset_right = -120
	tutup.alignment = BoxContainer.ALIGNMENT_CENTER
	var isi: Array[Control] = []
	var judul := _label(tutup, title, 64, KREM)
	judul.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	isi.append(judul)
	var nama := ", ".join(Net.names.values().map(func(n: Variant) -> String: return str(n)))
	var kredit := ["Kos Nomor 7", "Dimainkan oleh " + nama, "Suara, gambar, dan bangunannya dirakit dari kode dengan Godot Engine"]
	if buruk > 0:
		kredit = ["Bad ending. Tingkat %s." % Net.TINGKAT[Net.tingkat].nama]
	for i in kredit.size():
		var ruang := Control.new()
		ruang.custom_minimum_size.y = 46 if i == 0 else 0
		tutup.add_child(ruang)
		var l := _label(tutup, kredit[i], 22 if i == 0 else 18, KREM if i == 0 else REDUP)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		isi.append(l)
	var jarak := Control.new()
	jarak.custom_minimum_size.y = 44
	tutup.add_child(jarak)
	var solo := multiplayer.multiplayer_peer is OfflineMultiplayerPeer
	var tombol: Array[Button] = []
	var kerja := []
	if buruk == 1:
		kerja.append(["Ulangi bab terakhir", Net.ulangi])
	if solo or buruk > 0:
		kerja.append(["Kembali ke menu" if solo else "Keluar dari room", Net.leave])
	for k: Array in kerja:
		var b := Button.new()
		b.text = k[0]
		b.theme = tema()
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size.x = 260
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.disabled = true
		b.pressed.connect(k[1])
		tutup.add_child(b)
		tombol.append(b)
		isi.append(b)
	if not solo:
		isi.append(_label(tutup, "Satu orang yang menekan Ulangi, semua ikut. Kalau tidak ada, semua kembali ke lobi." if buruk == 1 else "Sebentar lagi semua kembali ke lobi", 18, KREM))
	for c in isi:
		c.modulate.a = 0.0
		if c is Label:
			(c as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var laju := 0.45 if buruk > 0 else 1.0    # bad ending bisa dilihat berkali-kali, jadi lebih ringkas
	for i in isi.size():
		create_tween().tween_property(isi[i], "modulate:a", 1.0, (2.6 if i == 0 else 1.4) * laju)
		await _jeda((4.2 if i == 0 else (2.2 if i == isi.size() - 2 else 1.1)) * laju)
	for b in tombol:
		b.disabled = false
	if not tombol.is_empty() and _menu == null:
		tombol[0].grab_focus()


# ---------- tiap frame ----------

func _process(dt: float) -> void:
	_abai -= dt
	var g := Game.inst
	var saya: Player = g.players.get(Net.my_id()) if g else null
	var hp := 100.0
	if saya and g.P.has(Net.my_id()):
		hp = g.P[Net.my_id()].hp

	_luka = move_toward(_luka, 0.0, dt * 0.9)
	var mati := saya != null and saya.dead
	var parah := 0.4 if mati else (0.35 + 0.65 * (1.0 - hp / 35.0) if hp < 35.0 else 0.0)
	if _sorot_t > 0.0:
		parah = 0.0
	_sekarat = move_toward(_sekarat, parah, dt * (4.0 if _sorot_t > 0.0 else 1.2))
	if hp < 35.0 and not mati and _akhir == null:
		_detak -= dt
		if _detak <= 0.0:
			_detak = lerpf(0.62, 1.1, clampf(hp / 35.0, 0.0, 1.0))
			Sfx.play("jantung", null, -4.0, 0.0)
	var denyut := maxf(0.0, _detak - 0.4) * 0.35 if parah > 0.0 and not mati else 0.0
	_kejut = move_toward(_kejut, 0.18 if _sorot_t > 0.0 else 0.0, dt * 3.5)
	_mat.set_shader_parameter("kejut", _kejut)
	_mat.set_shader_parameter("luka", _luka)
	_mat.set_shader_parameter("sekarat", minf(1.0, _sekarat + denyut))

	_proses_sorot(dt)
	_alat.visible = not note_open and _menu == null and _akhir == null and _sorot_t <= 0.0
	_sub.visible = _menu == null
	_proses_pilihan(dt)
	_alat.queue_redraw()

	if _obj_tunggu != "" and _hitam.modulate.a < 0.4 and not note_open:
		_tampil_tujuan(_obj_tunggu)
		_obj_tunggu = ""

	_obj.visible = not _jatuh
	_mati.visible = _jatuh and _sorot_t <= 0.0 and _hitam.modulate.a < 0.5 and _akhir == null
	if _jatuh:
		_sisa_mati -= dt
		_mati_buku.queue_redraw()

	# E harus dilepas dulu, kalau tidak Player langsung membuka kertasnya lagi.
	if _tutup_kertas and not Input.is_action_pressed("pakai"):
		_tutup_catatan()
	if _beku and saya and not saya.frozen:   # Game melepas kunci saat menu masih terbuka
		_beku_awal = false
		saya.frozen = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(ev: InputEvent) -> void:
	if ev.is_echo():
		return
	if ev.is_action_pressed("menu"):
		if _menu:
			_tutup_menu()
		elif note_open:
			_tutup_kertas = true
		else:
			_buka_menu()
		get_viewport().set_input_as_handled()
	elif ev.is_action_pressed("pakai") and note_open and _menu == null and _abai <= 0.0:
		_tutup_kertas = true
		get_viewport().set_input_as_handled()
	elif _pilih_no > 0 and _pilih.visible and _menu == null:    # di menu, angka dipakai mengetik FPS
		for i in _pilih_baris.size():   # selama ada pilihan, 1 2 3 menjawab, bukan mengganti senjata
			if ev.is_action_pressed("senjata%d" % (i + 1)):
				_pilih_jawaban(i)
				get_viewport().set_input_as_handled()


# ---------- bagian dalam ----------

func _atur_beku() -> void:
	var perlu := note_open or _menu != null or _akhir != null
	if perlu == _beku:
		return
	_beku = perlu
	var saya: Player = Game.inst.players.get(Net.my_id()) if Game.inst else null
	if saya:
		if perlu:
			_beku_awal = saya.frozen
		saya.frozen = perlu or _beku_awal
	if perlu:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif not DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS):   # jendela tes tanpa fokus
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _tutup_catatan() -> void:
	_tutup_kertas = false
	if not note_open:
		return
	note_open = false
	_catatan.queue_free()
	_catatan = null
	_atur_beku()


func _buka_menu() -> void:
	_menu = _penuh()
	_menu.theme = tema()
	var redup := ColorRect.new()
	redup.color = Color(0, 0, 0, 0.6)
	_menu.add_child(redup)
	redup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	_menu.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.offset_top = 50
	v.offset_bottom = 50
	v.add_theme_constant_override("separation", 22)
	v.add_child(Benda.radio())
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	v.add_child(h)
	var rak := Benda.rak([["Lanjut", _tutup_menu], ["Keluar", Net.leave]])
	h.add_child(rak)
	var ket := VBoxContainer.new()
	ket.alignment = BoxContainer.ALIGNMENT_CENTER
	ket.add_theme_constant_override("separation", 10)
	h.add_child(ket)
	ket.add_child(Benda.Pita.new("Permainan tetap jalan", 17, Benda.PITA_MERAH))
	_label(ket, "Cari tempat aman dulu\nsebelum mengutak-atik radio.", 17, KREM)
	_atur_beku()
	rak.kunci[0].grab_focus()


func _tutup_menu() -> void:
	_menu.queue_free()
	_menu = null
	_atur_beku()


func _isi_sub(who: String, bb: String) -> void:
	_sub_nama.visible = who != ""
	_sub_nama.teks = who
	_sub_nama.warna = warna_tokoh(who).darkened(0.62)
	_sub_teks.autowrap_mode = TextServer.AUTOWRAP_OFF
	_sub_teks.custom_minimum_size.x = 0
	_sub_teks.text = "[center]%s[/center]" % bb
	if _sub_teks.get_content_width() > 860:
		_sub_teks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_sub_teks.custom_minimum_size.x = 860


func _tampil_tujuan(text: String) -> void:
	_ulang(_tw_obj)
	_obj_teks.autowrap_mode = TextServer.AUTOWRAP_OFF
	_obj_teks.custom_minimum_size = Vector2.ZERO
	_obj_teks.text = text
	if _obj_teks.get_minimum_size().x > 380:
		_obj_teks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_obj_teks.custom_minimum_size.x = 380
	_obj_teks.size = Vector2.ZERO
	var uk := Vector2(_obj_teks.get_combined_minimum_size().x, huruf("tebal").get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, 380, 21).y + 4) + Vector2(42, 32)
	_obj.custom_minimum_size = uk
	_obj.size = uk
	_obj.scale = Vector2.ONE * 1.3
	_obj.position = Vector2(-uk.x * 1.4, 40)
	_obj.modulate = Color.WHITE
	Sfx.play("kertas", null, -14.0)
	_tw_obj = create_tween()
	_tw_obj.tween_property(_obj, "position:x", 30.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw_obj.tween_interval(3.4)
	_tw_obj.tween_property(_obj, "scale", Vector2.ONE * 0.86, 0.6).set_trans(Tween.TRANS_SINE)
	_tw_obj.parallel().tween_property(_obj, "position", Vector2(26, 26), 0.6).set_trans(Tween.TRANS_SINE)
	_tw_obj.parallel().tween_property(_obj, "modulate", Color(0.66, 0.66, 0.66), 0.6)

func _gambar_alat() -> void:
	var g := Game.inst
	if g == null:
		return
	var uk := _alat.size
	var id := Net.my_id()
	var y := 26.0
	for i: int in g.players:
		if i == id or not g.P.has(i):
			continue
		var d: Dictionary = g.P[i]
		var tulisan := str(d.name)
		if d.dead:
			var t: Player = g.players[i]
			tulisan = "%s jatuh  %d dtk" % [d.name, ceili(t.sisa)]
			if g.players.has(id):
				tulisan += "  %d m" % roundi(t.global_position.distance_to(g.players[id].global_position))
		Benda.pita_di(_alat, Vector2(uk.x - 28, y), tulisan, 16, Benda.PITA_MERAH if d.dead else Benda.PITA_HITAM, true)
		_alat.draw_set_transform(Vector2(uk.x - 28 - 150 * 0.7, y + 31), 0.0, Vector2.ONE * 0.7)
		Benda.strip(_alat, 0.0 if d.dead else d.hp / 100.0, 5, 1)
		_alat.draw_set_transform(Vector2.ZERO)
		y += 66

	var p: Player = g.players.get(id)
	if p == null or p.dead:
		return
	var c := uk * 0.5
	_alat.draw_circle(c, 3.2, Color(0, 0, 0, 0.55), true, -1.0, true)
	_alat.draw_circle(c, 1.8, Color(KREM, 0.95), true, -1.0, true)
	if hold > 0.0:
		_alat.draw_arc(c, 17, 0, TAU, 40, Color(0, 0, 0, 0.55), 6.0, true)
		_alat.draw_arc(c, 17, -PI / 2, -PI / 2 + TAU * minf(hold, 1.0), 40, KREM, 4.0, true)

	# Strip obat goyang saat kena pukul dan berdetak saat sekarat.
	var hp: float = g.P[id].hp / 100.0 if g.P.has(id) else 1.0
	var goyang := sin(Time.get_ticks_msec() * 0.05) * 0.09 * _luka
	_alat.draw_set_transform(Vector2(30, uk.y - 86), -0.07 + goyang)
	Benda.strip(_alat, hp)
	_alat.draw_set_transform(Vector2.ZERO)
	if p.stamina < 0.99:
		_alat.draw_line(Vector2(34, uk.y - 14), Vector2(180, uk.y - 14), Color(0, 0, 0, 0.6), 5.0)
		_alat.draw_line(Vector2(34, uk.y - 14), Vector2(34 + 146 * p.stamina, uk.y - 14), KREM, 3.0)
	var bat := p.battery / 100.0
	_alat.draw_set_transform(Vector2(200, uk.y - 60), 0.05)
	Benda.baterai(_alat, bat, p.light_on)
	_alat.draw_set_transform(Vector2.ZERO)
	if bat < 0.15:
		Benda.pita_di(_alat, Vector2(200, uk.y - 92), "Senter habis" if bat <= 0.0 else "Senter hampir habis", 14, Benda.PITA_MERAH)

	if not p.armed:
		return
	var w := p.weapon
	if w == 0:
		Benda.pita_di(_alat, Vector2(uk.x - 28, uk.y - 48), SENJATA[0], 17, Benda.PITA_HITAM, true)
		return
	_alat.draw_set_transform(Vector2(uk.x - 26, uk.y - 82))
	Benda.peluru(_alat, w, p.ammo[w], Senjata.MAG[w])
	_alat.draw_set_transform(Vector2.ZERO)
	Benda.pita_di(_alat, Vector2(uk.x - 28, uk.y - 42), "%s  cadangan %d" % [SENJATA[w], p.reserve[w]], 15, Benda.PITA_HITAM, true)
	if p.ammo[w] == 0:
		Benda.pita_di(_alat, Vector2(uk.x - 28, uk.y - 118), "R isi peluru" if p.reserve[w] > 0 else "Peluru habis", 15, Benda.PITA_MERAH, true)


func _gambar_mati() -> void:
	var g := Game.inst
	if g == null:
		return
	var c := _mati_buku
	var teman := g.many()
	c.draw_string(huruf("tebal"), Vector2(30, 48), "Kamu jatuh", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, MERAH.darkened(0.15))
	var ket := "Tidak ada yang sempat menolong."
	if _sisa_mati > 0.0:
		ket = "Tunggu ditolong temanmu." if teman else "Ratri ke sini."
		if teman:
			c.draw_string(huruf("tebal"), Vector2(c.size.x - 100, 56), str(ceili(_sisa_mati)), HORIZONTAL_ALIGNMENT_RIGHT, 72, 44, TINTA)
	c.draw_string(huruf("serif"), Vector2(30, 86), ket, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, TINTA)


func _penuh() -> Control:
	var c := Control.new()
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Tambatkan ke tengah layar pada tinggi tertentu; ukurannya mengikuti isi.
func _taruh(p: Control, tinggi: float) -> void:
	for d: Array in [[SIDE_RIGHT, 0.5], [SIDE_LEFT, 0.5], [SIDE_BOTTOM, tinggi], [SIDE_TOP, tinggi]]:
		p.set_anchor_and_offset(d[0], d[1], 0.0)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH

func _jeda(dtk: float) -> Signal:
	_tw_jeda = create_tween()   # terikat ke Hud: tidak pernah selesai kalau Hud sudah dihapus
	_tw_jeda.tween_interval(dtk)
	return _tw_jeda.finished


static func _tinggi(f: Font, text: String, uk: int) -> float:
	return f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, 476, uk).y


static func _ulang(t: Tween) -> void:
	if t:
		t.kill()


static func warna_tokoh(who: String) -> Color:
	return TOKOH.get(who.to_upper(), KREM)


# ---------- gaya bersama ----------

static var _tema: Theme
static var _huruf := {}
static var _serat: ImageTexture


static func huruf(jenis: String) -> Font:
	if _huruf.is_empty():
		var serif := ["Georgia", "Noto Serif", "DejaVu Serif", "Liberation Serif", "Times New Roman", "serif"]
		for d: Array in [["serif", serif, 400], ["tebal", serif, 700],
				["mono", ["Courier New", "Liberation Mono", "Nimbus Mono PS", "DejaVu Sans Mono", "monospace"], 400],
				["cat", ["Arial Narrow", "Liberation Sans Narrow", "Noto Sans", "Liberation Sans", "DejaVu Sans", "Arial", "sans-serif"], 800]]:
			var f := SystemFont.new()
			f.font_names = PackedStringArray(d[1])
			f.font_weight = d[2]
			_huruf[d[0]] = f
		var miring := FontVariation.new()
		miring.base_font = _huruf.serif
		miring.variation_transform = Transform2D(Vector2(1, 0.2), Vector2(0, 1), Vector2.ZERO)
		_huruf.miring = miring
	return _huruf[jenis]


static func kotak(warna: Color, kiri_kanan := 0, atas_bawah := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = warna
	s.content_margin_left = kiri_kanan
	s.content_margin_right = kiri_kanan
	s.content_margin_top = atas_bawah
	s.content_margin_bottom = atas_bawah
	return s


static func tema() -> Theme:
	if _tema:
		return _tema
	var t := Theme.new()
	t.default_font = huruf("serif")
	t.default_font_size = 20
	t.set_color("font_color", "Label", KREM)
	t.set_color("font_outline_color", "Label", Color(HITAM, 0.85))
	t.set_constant("outline_size", "Label", 5)
	t.set_color("default_color", "RichTextLabel", KREM)
	t.set_font("normal_font", "RichTextLabel", huruf("serif"))
	t.set_font("bold_font", "RichTextLabel", huruf("tebal"))
	t.set_font("italics_font", "RichTextLabel", huruf("miring"))
	for n in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		t.set_font_size(n, "RichTextLabel", 22)

	var dasar := kotak(Benda.PITA_HITAM, 18, 9)
	dasar.border_width_top = 2
	dasar.border_color = Color(1, 1, 1, 0.2)
	var sorot := dasar.duplicate() as StyleBoxFlat
	sorot.bg_color = Benda.PITA_MERAH
	var tekan := dasar.duplicate() as StyleBoxFlat
	tekan.bg_color = MERAH.darkened(0.25)
	var padam := dasar.duplicate() as StyleBoxFlat
	padam.border_color = Color(KREM, 0.1)
	var fokus := StyleBoxFlat.new()
	fokus.draw_center = false
	fokus.border_color = KREM
	fokus.set_border_width_all(3)
	fokus.set_expand_margin_all(3)
	for x: Array in [["normal", dasar], ["hover", sorot], ["pressed", tekan], ["disabled", padam], ["focus", fokus]]:
		t.set_stylebox(x[0], "Button", x[1])
	for n in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(n, "Button", KREM)
	t.set_color("font_disabled_color", "Button", REDUP)

	var kolom := kotak(Color(TINTA, 0.0), 4, 3)
	kolom.border_width_bottom = 2
	kolom.border_color = Color(TINTA, 0.6)
	var isian := kotak(Color(1, 0.97, 0.85, 0.5), 4, 3)
	isian.border_width_bottom = 3
	isian.border_color = MERAH
	t.set_font("font", "LineEdit", huruf("mono"))
	t.set_stylebox("normal", "LineEdit", kolom)
	t.set_stylebox("focus", "LineEdit", isian)
	t.set_color("font_color", "LineEdit", TINTA)
	t.set_color("caret_color", "LineEdit", MERAH)
	t.set_color("font_placeholder_color", "LineEdit", Color(TINTA, 0.72))
	t.set_color("selection_color", "LineEdit", Color(MERAH, 0.4))
	t.set_color("font_selected_color", "LineEdit", TINTA)

	_tema = t
	return t


static func layar_pasca() -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/layar.gdshader")
	r.material = m
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return r


## Lembar kertas tua dengan tepi sobek, noda, dan bekas lipatan tengah.
static func kertas(uk: Vector2) -> Control:
	if _serat == null:
		var n := FastNoiseLite.new()
		n.frequency = 0.02
		n.fractal_octaves = 5
		var g := Image.create(128, 128, false, Image.FORMAT_RGB8)
		for y in 128:
			for x in 128:
				g.set_pixel(x, y, KERTAS.lerp(Color("8a6636"), clampf(n.get_noise_2d(x, y) * 0.9 + 0.12, 0.0, 0.5)))
		_serat = ImageTexture.create_from_image(g)
	var c := Control.new()
	c.custom_minimum_size = uk
	c.size = uk
	c.pivot_offset = uk / 2
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	c.draw.connect(func() -> void:
		var acak := RandomNumberGenerator.new()
		acak.seed = 7
		var s := c.size
		var tepi := PackedVector2Array()
		for sisi: Array in [[Vector2.ZERO, Vector2(s.x, 0)], [Vector2(s.x, 0), s], [s, Vector2(0, s.y)], [Vector2(0, s.y), Vector2.ZERO]]:
			var ruas := clampi(int((sisi[0] as Vector2).distance_to(sisi[1]) / 14.0), 3, 24)   # ruas lebih pendek dari sobekannya = poligon gagal
			for i in ruas:
				tepi.append((sisi[0] as Vector2).lerp(sisi[1], float(i) / ruas) + Vector2(acak.randf_range(-2.5, 2.5), acak.randf_range(-2.5, 2.5)))
		var uv := PackedVector2Array()
		var bayang := PackedVector2Array()
		for p in tepi:
			uv.append(p / s)
			bayang.append(p + Vector2(7, 9))
		c.draw_colored_polygon(bayang, Color(0, 0, 0, 0.45))
		c.draw_polygon(tepi, PackedColorArray([Color.WHITE]), uv, _serat)
		c.draw_line(Vector2(s.x / 2, 3), Vector2(s.x / 2 + 2, s.y - 3), Color(TINTA, 0.16), 2.0)
		c.draw_line(Vector2(s.x / 2 + 2, 3), Vector2(s.x / 2 + 4, s.y - 3), Color(1, 1, 1, 0.2), 1.0))
	return c


static func _label(induk: Node, text: String, uk: int, warna: Color) -> Label:
	var l := Label.new()
	l.theme = tema()
	l.text = text
	l.add_theme_font_size_override("font_size", uk)
	l.add_theme_color_override("font_color", warna)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	induk.add_child(l)
	return l
