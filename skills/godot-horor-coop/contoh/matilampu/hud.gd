class_name Hud
extends CanvasLayer
## Tampilan di layar pemain selama bermain: alat ukur meja kontrol, pita telex, dan jendela lampu tanda.
## Gambarnya dari Alat, gayanya dari Konsol.

const TOKOH := {"WULAN": Color("f0cf62"), "DARMO": Color("a9cc93"), "KANTOR": Color("b9c3d6"), "WARGA": Color("8fd0c4")}
const SENJATA := ["Kapak", "Pistol", "Shotgun"]
const SEKARAT := 35.0      # di bawah ini jantung berdetak dan air di gelas duga memerah
const TEPI := 24.0

var hold := 0.0
var note_open := false
var fade_ke := 0

var _mat: ShaderMaterial
var _alat: Control
var _badan: Control
var _meter: Control
var _laras: Control
var _isi_laras: Alat.Penghitung
var _cadangan: Alat.Penghitung
var _regu: Control
var _obj: Alat.Telegram
var _obj_tunggu := ""
var _prompt: Control
var _prompt_tuts: Alat.Tuts
var _prompt_teks: Konsol.Ukir
var _toast: VBoxContainer
var _hitam: ColorRect
var _narasi: Label
var _sub: VBoxContainer
var _sub_nama: Alat.Interkom
var _sub_alas: PanelContainer
var _sub_teks: RichTextLabel
var _mati: Control
var _mati_buku: Control
var _mati_detik: Alat.Penghitung
var _bilah: Control
var _sorot_t := 0.0
var _jatuh := false
var _catatan: Control
var _akhir: Control
var _menu: Control

var _pilih: VBoxContainer
var _pilih_no := 0
var _pilih_baris: Array[Alat.Jawaban] = []
var _pilih_sisa := 0.0
var _pilih_lama := 1.0
var _pilih_lampu: Alat.Deret
var _lewat: HBoxContainer
var _lewat_tuts: Alat.Tuts
var _lewat_teks: Konsol.Ukir
var _lewat_suara: Alat.Deret
var _lewat_tahan := 0.0
var _lewat_kirim := false

var _tw_jeda: Tween
var _tw_hitam: Tween
var _tw_narasi: Tween
var _tw_sub: Tween
var _tw_obj: Tween
var _t := 0.0
var _nyawa := 1.0          # yang tampak di gelas duga, mengejar darah yang sebenarnya
var _napas := 0.0          # terang pipa napas; padam kalau tidak dipakai
var _putar := 0.0          # posisi kenop pemilih senjata
var _bekal := []           # senjata dan peluru terakhir, untuk tahu kapan pelatnya perlu terang lagi
var _bekal_t := 0.0
var _badan_t := 0.0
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
	_alat.draw.connect(_gambar_alat)
	_badan = _pojok(Vector2(82, 140), Control.PRESET_BOTTOM_LEFT, Vector2(TEPI, -TEPI), _gambar_badan)
	_meter = _pojok(Vector2(108, 88), Control.PRESET_BOTTOM_LEFT, Vector2(TEPI + 92, -TEPI), _gambar_meter)
	_laras = _pojok(Vector2(250, 88), Control.PRESET_BOTTOM_RIGHT, Vector2(-TEPI, -TEPI), _gambar_laras)
	_regu = _pojok(Vector2(230, 200), Control.PRESET_TOP_RIGHT, Vector2(-TEPI, 28), _gambar_regu)
	_isi_laras = Alat.Penghitung.new(2, 26)
	_isi_laras.position = Vector2(84, 40)
	_laras.add_child(_isi_laras)
	_cadangan = Alat.Penghitung.new(2, 18)
	_cadangan.position = Vector2(166, 51)
	_laras.add_child(_cadangan)

	_obj = Alat.Telegram.new()
	_obj.modulate.a = 0.0
	_obj.position = Vector2(TEPI, TEPI)
	_alat.add_child(_obj)

	_prompt = HBoxContainer.new()
	_alat.add_child(_prompt)
	_taruh(_prompt, 0.6)
	_prompt.add_theme_constant_override("separation", 7)
	_prompt_tuts = Alat.Tuts.new("E", 18)
	_prompt.add_child(_prompt_tuts)
	_prompt_teks = Konsol.Ukir.new("", 18)
	_prompt.add_child(_prompt_teks)
	_prompt.hide()

	_toast = VBoxContainer.new()
	_alat.add_child(_toast)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_toast.position += Vector2(-TEPI, -70)
	_toast.add_theme_constant_override("separation", 5)

	_hitam = ColorRect.new()
	_hitam.color = Color.BLACK
	_hitam.modulate.a = 0.0
	add_child(_hitam)
	_hitam.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_narasi = _ketikan(_penuh(), "", 24)
	_narasi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_narasi.offset_left = 200
	_narasi.offset_right = -200
	_narasi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_narasi.modulate.a = 0.0

	_sub = VBoxContainer.new()
	_penuh().add_child(_sub)
	_taruh(_sub, 1.0)
	_sub.offset_top = -100
	_sub.offset_bottom = -100
	_sub.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_sub.add_theme_constant_override("separation", 3)
	_sub.modulate.a = 0.0
	_sub_nama = Alat.Interkom.new()
	_sub.add_child(_sub_nama)
	# Alas gelap: tulisannya harus terbaca di depan senter teman maupun di layar hitam.
	_sub_alas = PanelContainer.new()
	_sub_alas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var alas := Konsol.kotak(Color(0.03, 0.04, 0.04, 0.74), 16, 5)
	alas.set_corner_radius_all(4)
	_sub_alas.add_theme_stylebox_override("panel", alas)
	_sub.add_child(_sub_alas)
	_sub_teks = RichTextLabel.new()
	_sub_teks.add_theme_constant_override("outline_size", 6)
	_sub_teks.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.03, 0.9))
	_sub_teks.bbcode_enabled = true
	_sub_teks.fit_content = true
	_sub_teks.scroll_active = false
	_sub_teks.autowrap_mode = TextServer.AUTOWRAP_OFF
	_sub_alas.add_child(_sub_teks)

	# Pilihan jawaban: deretan tuts di atas subtitle. Di atas layar hitam juga, karena ada pertanyaan dalam gelap.
	_pilih = VBoxContainer.new()
	_penuh().add_child(_pilih)
	_taruh(_pilih, 1.0)
	_pilih.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_pilih.add_theme_constant_override("separation", 6)
	_pilih.hide()

	_lewat = HBoxContainer.new()
	_penuh().add_child(_lewat)
	_taruh(_lewat, 1.0)
	_lewat.offset_top = -TEPI
	_lewat.offset_bottom = -TEPI
	_lewat.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_lewat.add_theme_constant_override("separation", 6)
	_lewat_tuts = Alat.Tuts.new("Spasi", 13)
	_lewat.add_child(_lewat_tuts)
	_lewat_teks = Konsol.Ukir.new("", 13)
	_lewat.add_child(_lewat_teks)
	_lewat_suara = Alat.Deret.new(1, Konsol.HIJAU)
	_lewat.add_child(_lewat_suara)
	_lewat.hide()

	_mati = _penuh()
	var gelap := ColorRect.new()
	gelap.color = Color(0.04, 0.0, 0.0, 0.15)
	_mati.add_child(gelap)
	gelap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Jatuh: papan tanda bahaya di atas, supaya badan sendiri dan teman yang datang tetap kelihatan.
	_mati_buku = Control.new()
	_mati_buku.custom_minimum_size = Vector2(440, 104)
	_mati.add_child(_mati_buku)
	_taruh(_mati_buku, 0.035)
	_mati_buku.draw.connect(_gambar_mati)
	_mati_detik = Alat.Penghitung.new(2, 38)
	_mati_detik.position = Vector2(346, 18)
	_mati_detik.warna = Color("ff8a70")
	_mati_buku.add_child(_mati_detik)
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
	for i in opsi.size():
		var j := Alat.Jawaban.new(i + 1, str(opsi[i]))
		_pilih.add_child(j)
		_pilih_baris.append(j)
	_pilih_lampu = Alat.Deret.new(12)
	_pilih.add_child(_pilih_lampu)
	if ramai:
		Konsol.tulisan(_pilih, "Suara terbanyak yang dipakai", 15, Konsol.REDUP).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pilih.modulate.a = 0.0
	_pilih.create_tween().tween_property(_pilih, "modulate:a", 1.0, 0.2)
	Sfx.play("click", null, -14.0)


## Nama tiap pemilih ditempel di belakang jawabannya.
func hitungan(no: int, suara: Dictionary) -> void:
	if no != _pilih_no:
		return
	for i in _pilih_baris.size():
		var nama := PackedStringArray()
		for id: int in suara:
			if suara[id] == i and Game.inst.P.size() > 1:
				nama.append(str(Game.inst.P.get(id, {}).get("name", "?")))
		_pilih_baris[i].suara = nama


func tutup_pilihan(no: int, menang: int) -> void:
	if no != _pilih_no:
		return
	_pilih_no = 0
	for i in _pilih_baris.size():
		_pilih_baris[i].dipilih = i == menang
		_pilih_baris[i].modulate.a = 1.0 if i == menang else 0.25
	_pilih_lampu.nyala = 0.0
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
	for j in _pilih_baris.size():
		_pilih_baris[j].dipilih = j == i
		_pilih_baris[j].modulate.a = 1.0 if j == i else 0.55
	Sfx.play("saklar", null, -10.0)
	Game.inst.kirim_suara(_pilih_no, i)


func tawar_lewat(jalan: bool, mau: int, perlu: int) -> void:
	_lewat.visible = jalan
	_lewat_teks.teks = "Tahan: lewati adegan" if mau == 0 else "Lewati adegan, %d dari %d setuju" % [mau, perlu]
	_lewat_suara.visible = mau > 0
	_lewat_suara.n = perlu
	_lewat_suara.custom_minimum_size.x = perlu * Alat.Deret.JARAK
	_lewat_suara.nyala = mau
	if not jalan or mau == 0:
		_lewat_kirim = false
		_lewat_tahan = 0.0


func _proses_pilihan(dt: float) -> void:
	var bebas := _menu == null and not note_open
	_pilih.visible = bebas and _pilih.get_child_count() > 0
	if _pilih.visible:    # selalu tepat di atas subtitle, berapa pun baris subtitlenya
		_pilih.offset_bottom = _sub.offset_bottom - maxf(_sub.size.y, 66.0) - 16.0
		_pilih.offset_top = _pilih.offset_bottom
	if _pilih_no > 0:
		_pilih_sisa -= dt
		var k := clampf(_pilih_sisa / _pilih_lama, 0.0, 1.0)
		_pilih_lampu.nyala = k * _pilih_lampu.n
		_pilih_lampu.warna = Konsol.AMBER if k > 0.3 else Konsol.MERAH
	var tekan := bebas and Input.is_action_pressed("lewati")
	if _akhir:
		_lewat_tuts.isi = 1.0 if tekan else 0.0
		_lewat.modulate.a = 0.6 if bebas else 0.0
		if tekan and _tw_jeda and _tw_jeda.is_valid():
			_tw_jeda.custom_step(dt * 8.0)
		return
	if not _lewat.visible:
		return
	_lewat_tahan = minf(_lewat_tahan + dt / 0.7, 1.0) if tekan or _lewat_kirim else 0.0
	_lewat_tuts.isi = _lewat_tahan
	_lewat.modulate.a = 0.0 if not bebas else (1.0 if tekan or _lewat_kirim else 0.62)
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
	_toast.add_child(Alat.Tanda.new(text.trim_suffix(".")))


func note(title: String, text: String) -> void:
	if _catatan:
		_catatan.free()
	note_open = true
	_tutup_kertas = false
	_abai = 0.25
	_catatan = _penuh()
	var redup := ColorRect.new()
	redup.color = Color(0, 0, 0, 0.6)
	_catatan.add_child(redup)
	redup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var f := Konsol.huruf("ketik")
	var tinggi := func(uk: int, lebar: float) -> float: return f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, lebar, uk).y
	var lebar := 528.0 if tinggi.call(18, 528.0) < 470.0 else 760.0    # yang panjang melebarkan kertasnya dulu
	var ukuran := 20
	while ukuran > 13 and tinggi.call(ukuran, lebar) > 470.0:
		ukuran -= 1
	var judul: float = 0.0 if title == "" else Konsol.huruf("ketik_tebal").get_multiline_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, lebar, 23).y + 18.0
	var k := Konsol.telex(Vector2(lebar + 112, clampf(tinggi.call(ukuran, lebar) + judul + 100.0, 260.0, 630.0)))
	_catatan.add_child(k)
	k.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	k.offset_top -= 12
	k.offset_bottom -= 12
	k.modulate = Color(0.72, 0.71, 0.66)    # kertas di ruang gelap, bukan layar putih
	k.draw.connect(func() -> void: Alat.pelat(k, Rect2(k.size.x * 0.5 - 130, -16, 260, 34), Konsol.BAJA))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	k.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 56
	v.offset_right = -56
	v.offset_top = 48
	if title != "":
		Konsol.tulisan(v, title, 23, Konsol.TINTA, "ketik_tebal", false).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Konsol.tulisan(v, text, ukuran, Konsol.TINTA.darkened(0.3), "ketik", false).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var kaki := HBoxContainer.new()
	kaki.add_theme_constant_override("separation", 6)
	_catatan.add_child(kaki)
	kaki.add_child(Alat.Tuts.new("E", 16))
	kaki.add_child(Konsol.Ukir.new("Tutup", 16))
	_taruh(kaki, 1.0)
	kaki.grow_vertical = Control.GROW_DIRECTION_BEGIN
	kaki.offset_top = -14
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


## Narasi di layar hitam diketik seperti buku catatan gardu, tanpa suara supaya kalimatnya yang terdengar.
func black_text(lines: Array, per: float) -> void:
	fade(1.0, minf(0.4, per * 0.25) * (1.0 - _hitam.modulate.a))
	_ulang(_tw_narasi)
	_narasi.modulate.a = 0.0
	var pudar := minf(0.9, per * 0.25)
	_tw_narasi = create_tween()
	for l: Variant in lines:
		var s := str(l)
		_tw_narasi.tween_callback(func() -> void:
			_narasi.text = s
			_narasi.visible_ratio = 0.0
			_narasi.modulate.a = 1.0)
		_tw_narasi.tween_property(_narasi, "visible_ratio", 1.0, minf(per * 0.35, s.length() * 0.028))
		_tw_narasi.tween_interval(maxf(per - pudar - minf(per * 0.35, s.length() * 0.028), 0.0))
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
	_lewat_suara.hide()
	_lewat.show()
	_atur_beku()
	fade(1.0, 2.0 * (1.0 - _hitam.modulate.a))
	_ulang(_tw_sub)
	create_tween().tween_property(_sub, "modulate:a", 0.0, 1.0)
	await _jeda(2.4)
	Sfx.loop("")   # sesudah jeda: sinkronisasi W tepat setelah tamat menyalakan ambience lagi
	Sfx.play("akhir", null, -2.0, 0.0)

	# Bait ditaruh di tengah layar, atau di tengah ruang di bawah gambarnya.
	var ruang_bait := Control.new()
	_akhir.add_child(ruang_bait)
	ruang_bait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var foto: Control
	if Story.GAMBAR.has(title):
		foto = _foto_akhir(load("res://assets/akhir_%d.png" % Story.GAMBAR[title]))
		ruang_bait.offset_top = foto.offset_bottom
		ruang_bait.offset_bottom = -56    # tombol percepat
		create_tween().tween_property(foto, "modulate:a", 1.0, 2.5)
		await _jeda(1.8)
	var muat := 2 if foto else 4
	var bait := VBoxContainer.new()
	bait.add_theme_constant_override("separation", 22)
	ruang_bait.add_child(bait)
	bait.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	bait.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bait.grow_vertical = Control.GROW_DIRECTION_BOTH
	for i in lines.size():
		var s := str(lines[i])
		if bait.get_child_count() == 0:
			# Bait disusun utuh dulu supaya baris yang sudah tampil tidak bergeser.
			for j in range(i, lines.size()):
				if str(lines[j]) == "" or bait.get_child_count() == muat:
					break
				var l := _ketikan(bait, str(lines[j]), 23)
				l.custom_minimum_size.x = 820
				l.visible_ratio = 0.0
				l.set_meta("i", j)
			bait.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		var habis := true
		for l: Label in bait.get_children():
			if l.get_meta("i") == i:
				create_tween().tween_property(l, "visible_ratio", 1.0, clampf(s.length() * 0.035, 0.4, 2.4))
				await _jeda(2.2 + s.length() * 0.045)
			habis = habis and l.get_meta("i") <= i
		if habis and bait.get_child_count() > 0:
			await _jeda(1.2)
			var t := create_tween()
			t.tween_property(bait, "modulate:a", 0.0, 1.3)
			if foto and i == lines.size() - 1:
				t.parallel().tween_property(foto, "modulate:a", 0.0, 1.3)
			t.tween_interval(0.5)
			await t.finished
			for l in bait.get_children():
				l.free()
			bait.modulate.a = 1.0
	ruang_bait.queue_free()
	if foto:
		foto.queue_free()
	_lewat.hide()

	var tutup := VBoxContainer.new()
	tutup.add_theme_constant_override("separation", 8)
	_akhir.add_child(tutup)
	tutup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tutup.offset_left = 120
	tutup.offset_right = -120
	tutup.alignment = BoxContainer.ALIGNMENT_CENTER
	var isi: Array[Control] = []
	# Judul = pelat nama mesin, dengan lampu hijau untuk tamat dan merah untuk bad ending.
	var papan := PanelContainer.new()
	papan.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var tepi := Konsol.kotak(Color.TRANSPARENT, 84, 22)
	var f := Konsol.huruf("pelat")
	tepi.content_margin_top += maxf(0.0, f.get_descent(58) - f.get_ascent(58) + 0.72 * 58)    # huruf besarnya tepat di tengah pelat, apa pun fontnya
	papan.add_theme_stylebox_override("panel", tepi)
	papan.draw.connect(func() -> void:
		Konsol.pelat(papan, Rect2(Vector2.ZERO, papan.size), Konsol.BAJA_TUA)
		for x: float in [44.0, papan.size.x - 44.0]:
			Konsol.lampu(papan, Vector2(x, papan.size.y * 0.5), 9.0, Konsol.MERAH if buruk > 0 else Konsol.HIJAU, 1.0))
	tutup.add_child(papan)
	var judul := Konsol.tulisan(papan, title, 58, Konsol.GADING, "pelat")
	judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	judul.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	judul.custom_minimum_size.x = minf(f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x + 4, 820)
	isi.append(papan)
	var nama := ", ".join(Net.names.values().map(func(n: Variant) -> String: return str(n)))
	var kredit := ["Mati Lampu", "Dimainkan oleh " + nama, "Suara, gambar, dan bangunannya dirakit dari kode dengan Godot Engine"]
	if buruk > 0:
		kredit = ["Bad ending. Tingkat %s." % Net.TINGKAT[Net.tingkat].nama]
	for i in kredit.size():
		var ruang := Control.new()
		ruang.custom_minimum_size.y = 34 if i == 0 else 0
		tutup.add_child(ruang)
		var l := Konsol.tulisan(tutup, kredit[i], 22 if i == 0 else 18, Konsol.GADING if i == 0 else Konsol.REDUP, "baca_tebal" if i == 0 else "baca")
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		isi.append(l)
		if i == 0 and buruk == 0:
			var pembuat := Konsol.Kredit.new()
			pembuat.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			tutup.add_child(pembuat)
			isi.append(pembuat)
	var jarak := Control.new()
	jarak.custom_minimum_size.y = 34
	tutup.add_child(jarak)
	var solo := multiplayer.multiplayer_peer is OfflineMultiplayerPeer
	# Label pelatnya pendek, kalimat lengkapnya tetap menjadi teks tombol.
	var kerja := []
	if buruk == 1:
		kerja.append(["Ulangi bab", Net.ulangi, "Ulangi bab terakhir"])
	if solo or buruk > 0:
		kerja.append(["Ke menu", Net.leave, "Kembali ke menu"] if solo else ["Keluar room", Net.leave, "Keluar dari room"])
	var rak: Konsol.Papan
	if not kerja.is_empty():
		rak = Konsol.sakelar(kerja)
		rak.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tutup.add_child(rak)
		isi.append(rak)
		for i in kerja.size():
			var b := rak.kunci[i]
			b.text = kerja[i][2]
			b.accessibility_name = b.text
			b.clip_text = true
			for w in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
				b.add_theme_color_override(w, Color.TRANSPARENT)
			b.disabled = true
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not solo:
		var sela := Control.new()
		sela.custom_minimum_size.y = 10
		tutup.add_child(sela)
		isi.append(Konsol.tulisan(tutup, "Satu orang yang menekan Ulangi, semua ikut. Kalau tidak ada, semua kembali ke lobi." if buruk == 1 else "Sebentar lagi semua kembali ke lobi", 18, Konsol.REDUP))
	for c in isi:
		c.modulate.a = 0.0
		if c is Label:
			(c as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var laju := 0.45 if buruk > 0 else 1.0    # bad ending bisa dilihat berkali-kali, jadi lebih ringkas
	for i in isi.size():
		create_tween().tween_property(isi[i], "modulate:a", 1.0, (2.6 if i == 0 else 1.4) * laju)
		await _jeda((4.2 if i == 0 else (2.2 if i == isi.size() - 2 else 1.1)) * laju)
	if rak:
		for b in rak.kunci:
			b.disabled = false
			b.mouse_filter = Control.MOUSE_FILTER_STOP
	_fokus_akhir()


## Cetakan foto bertepi putih di bagian atas layar akhir.
func _foto_akhir(gambar: Texture2D) -> Control:
	var k := Panel.new()
	var tepi := Konsol.kotak(Konsol.GADING.darkened(0.12))
	tepi.shadow_color = Color(1, 0.95, 0.85, 0.05)
	tepi.shadow_size = 24
	k.add_theme_stylebox_override("panel", tepi)
	k.modulate.a = 0.0
	_akhir.add_child(k)
	k.set_anchors_preset(Control.PRESET_CENTER_TOP)
	k.offset_left = -330
	k.offset_right = 330
	k.offset_top = 34
	k.offset_bottom = 34 + 380
	var g := TextureRect.new()
	g.texture = gambar
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	k.add_child(g)
	g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	return k


func _fokus_akhir() -> void:
	if _akhir == null or _menu != null:
		return
	for b: Button in _akhir.find_children("*", "Button", true, false):
		if not b.disabled:
			b.grab_focus()
			return


# ---------- tiap frame ----------

func _process(dt: float) -> void:
	_abai -= dt
	_t += dt
	var g := Game.inst
	var saya: Player = g.players.get(Net.my_id()) if g else null
	var hp := 100.0
	if saya and g.P.has(Net.my_id()):
		hp = g.P[Net.my_id()].hp

	_luka = move_toward(_luka, 0.0, dt * 0.9)
	var mati := saya != null and saya.dead
	var parah := 0.4 if mati else (0.35 + 0.65 * (1.0 - hp / SEKARAT) if hp < SEKARAT else 0.0)
	if _sorot_t > 0.0:
		parah = 0.0
	_sekarat = move_toward(_sekarat, parah, dt * (4.0 if _sorot_t > 0.0 else 1.2))
	if hp < SEKARAT and not mati and _akhir == null:
		_detak -= dt
		if _detak <= 0.0:
			_detak = lerpf(0.62, 1.1, clampf(hp / SEKARAT, 0.0, 1.0))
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
	if _alat.visible:
		_proses_alat(dt, hp / 100.0, saya)

	if _obj_tunggu != "" and _hitam.modulate.a < 0.4 and not note_open:
		_tampil_tujuan(_obj_tunggu)
		_obj_tunggu = ""

	_obj.visible = not _jatuh
	_mati.visible = _jatuh and _sorot_t <= 0.0 and _hitam.modulate.a < 0.5 and _akhir == null
	if _jatuh:
		_sisa_mati -= dt
		_mati_detik.visible = _sisa_mati > 0.0 and g != null and g.many()
		_mati_detik.nilai = clampi(ceili(_sisa_mati), 0, 99)
		_mati_buku.queue_redraw()

	# E harus dilepas dulu, kalau tidak Player langsung membuka kertasnya lagi.
	if _tutup_kertas and not Input.is_action_pressed("pakai"):
		_tutup_catatan()
	if _beku and saya and not saya.frozen:   # Game melepas kunci saat menu masih terbuka
		_beku_awal = false
		saya.frozen = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Alat yang sedang tidak dibutuhkan diredupkan, bukan dihilangkan.
func _proses_alat(dt: float, hp: float, p: Player) -> void:
	_alat.queue_redraw()
	_regu.queue_redraw()
	_prompt_tuts.isi = hold
	var hidup := p != null and not p.dead
	_badan.visible = hidup
	_meter.visible = hidup and p.punya_senter
	_laras.visible = hidup and (p.bawa or p.armed and p.owned[p.weapon])
	if not hidup:
		return

	_badan_t = 4.0 if absf(_nyawa - hp) > 0.002 or _luka > 0.0 or p.stamina < 0.99 else _badan_t - dt
	_nyawa = move_toward(_nyawa, hp, dt * maxf(0.25, absf(_nyawa - hp) * 3.0))
	_napas = move_toward(_napas, 1.0 if p.stamina < 0.99 else 0.0, dt * 3.0)
	_terang(_badan, 1.0 if _badan_t > 0.0 or hp < 0.6 else 0.5, dt)
	_badan.queue_redraw()

	_terang(_meter, 1.0 if p.light_on or p.battery < 15.0 else 0.55, dt)
	_meter.queue_redraw()

	var w := p.weapon
	var bekal := [w, p.ammo[w], p.reserve[w], p.bawa]
	_bekal_t = 4.0 if bekal != _bekal else _bekal_t - dt
	_bekal = bekal
	_putar = move_toward(_putar, w, dt * 9.0)
	_isi_laras.visible = w > 0 and not p.bawa
	_cadangan.visible = _isi_laras.visible
	_isi_laras.nilai = p.ammo[w]
	_isi_laras.warna = Konsol.GADING if p.ammo[w] > 0 else Konsol.MERAH
	_cadangan.nilai = mini(p.reserve[w], 99)
	_cadangan.warna = Konsol.REDUP if p.reserve[w] > 0 else Konsol.MERAH
	_terang(_laras, 1.0 if _bekal_t > 0.0 or w > 0 and p.ammo[w] == 0 else 0.55, dt)
	_laras.queue_redraw()


static func _terang(c: Control, ke: float, dt: float) -> void:
	var k := move_toward(c.modulate.r, ke, dt * 2.0)
	c.modulate = Color(k, k, k)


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
	if _akhir:    # tombol layar akhir di belakangnya tidak boleh ikut terpilih
		_akhir.hide()
	_menu = _penuh()
	var redup := ColorRect.new()
	redup.color = Color(0, 0, 0, 0.65)
	_menu.add_child(redup)
	redup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	_menu.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.add_theme_constant_override("separation", 22)
	v.add_child(Setelan.papan())
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 28)
	v.add_child(h)
	var rak := Konsol.sakelar([["Lanjut", _tutup_menu], ["Keluar", Net.leave]])
	h.add_child(rak)
	var ket := VBoxContainer.new()
	ket.alignment = BoxContainer.ALIGNMENT_CENTER
	ket.add_theme_constant_override("separation", 12)
	h.add_child(ket)
	var tanda := Control.new()
	tanda.custom_minimum_size = Vector2(290, 42)
	tanda.draw.connect(func() -> void: Alat.jendela(tanda, Rect2(Vector2.ZERO, tanda.size), ["Permainan tetap jalan"], Konsol.AMBER, 1.0, 18))
	ket.add_child(tanda)
	Konsol.tulisan(ket, "Cari tempat aman dulu\nsebelum mengutak-atik setelan.", 18, Konsol.GADING)
	_atur_beku()
	rak.kunci[0].grab_focus()


func _tutup_menu() -> void:
	_menu.queue_free()
	_menu = null
	_atur_beku()
	if _akhir:
		_akhir.show()
		_fokus_akhir()


func _isi_sub(who: String, text: String) -> void:
	_sub_nama.visible = who != ""
	_sub_nama.warna = warna_tokoh(who)
	_sub_nama.teks = who
	_sub_alas.visible = text != ""
	# Dilipat di sini, bukan oleh labelnya, supaya alasnya selebar baris terpanjang.
	var f := Konsol.huruf("baca")
	var lebar := 680.0
	var baris := Alat.lipat(f, text, 22, lebar)
	while baris.size() > 1 and lebar > 200.0 and Alat.lipat(f, text, 22, lebar - 20.0).size() == baris.size():
		lebar -= 20.0    # ratakan, supaya tidak ada satu kata tertinggal di baris terakhir
	var bb := "\n".join(Alat.lipat(f, text, 22, lebar)).replace("[", "[lb]")
	if who == "":
		bb = "[i]%s[/i]" % bb
	_sub_teks.text = "" if text == "" else "[center]%s[/center]" % bb


func _tampil_tujuan(text: String) -> void:
	_ulang(_tw_obj)
	_obj.tulis(text)
	_obj.modulate = Color(0.76, 0.76, 0.76)
	_tw_obj = create_tween()
	_tw_obj.tween_interval(4.5 + text.length() * 0.03)
	_tw_obj.tween_property(_obj, "modulate", Color(0.44, 0.44, 0.44), 1.2)


## Titik bidik, dan lingkar lampu yang menyala satu per satu selama E ditahan.
func _gambar_alat() -> void:
	var g := Game.inst
	var p: Player = g.players.get(Net.my_id()) if g else null
	if p == null or p.dead:
		return
	var c := _alat.size * 0.5
	_alat.draw_circle(c, 3.2, Color(0, 0, 0, 0.55), true, -1.0, true)
	_alat.draw_circle(c, 1.8, Color(Konsol.GADING, 0.9), true, -1.0, true)
	if hold > 0.0:
		for i in 16:
			var a := -PI / 2 + TAU * i / 16.0
			var nyala := clampf(hold * 16.0 - i, 0.0, 1.0)
			_alat.draw_arc(c, 19, a + 0.05, a + TAU / 16.0 - 0.05, 4, Color(0, 0, 0, 0.6), 7.0, true)
			_alat.draw_arc(c, 19, a + 0.07, a + TAU / 16.0 - 0.07, 4, Color("3a3020").lerp(Konsol.AMBER, nyala), 4.0, true)


func _gambar_badan() -> void:
	var c := _badan
	var parah := _nyawa * 100.0 < SEKARAT
	Alat.pelat(c, Rect2(Vector2.ZERO, c.size))
	Alat.gelas_duga(c, Rect2(19, 18, 18, 86), _nyawa, clampf(_luka + (0.45 if parah else 0.0), 0.0, 1.0), _t, SEKARAT / 100.0)
	if _napas > 0.0:
		var p: Player = Game.inst.players.get(Net.my_id())
		c.draw_set_transform(Vector2(0, 18 + 86))
		Alat.tabung(c, Rect2(61, -80, 6, 80), p.stamina if p else 1.0, Konsol.GADING.darkened(1.0 - _napas))
		c.draw_set_transform(Vector2.ZERO)
	elif parah:
		Konsol.lampu(c, Vector2(64, 34), 4.5, Konsol.MERAH, 1.0 if _detak > 0.35 else 0.1)
	var w := Konsol.lebar_label("Nyawa", 12)
	Konsol.label_di(c, Vector2((c.size.x - w) * 0.5, 114), "Nyawa", 12, Konsol.PELAT_MERAH if parah else Konsol.BAKELIT)


func _gambar_meter() -> void:
	var g := Game.inst
	var p: Player = g.players.get(Net.my_id()) if g else null
	if p == null:
		return
	var c := _meter
	var isi := p.battery / 100.0
	Alat.pelat(c, Rect2(Vector2.ZERO, c.size))
	Alat.meter_gelap(c, Rect2(12, 13, 84, 44), isi, 1.0 if p.light_on else 0.0, 0.15)
	var w := Konsol.lebar_label("Senter", 12)
	Konsol.label_di(c, Vector2((c.size.x - w) * 0.5, 63), "Senter", 12)
	if isi < 0.15:
		Alat.jendela(c, Rect2(0, -38, 160, 30), ["Senter habis" if isi <= 0.0 else "Senter hampir habis"], Konsol.MERAH, _kedip(isi <= 0.0), 14)


func _gambar_laras() -> void:
	var g := Game.inst
	var p: Player = g.players.get(Net.my_id()) if g else null
	if p == null:
		return
	var c := _laras
	if p.bawa:
		var l := Konsol.lebar_label("Taruh jeriken", 16)
		var x := c.size.x - l
		Konsol.label_di(c, Vector2(x, c.size.y - 27), "Taruh jeriken", 16)
		Alat.tuts(c, Vector2(x - Alat.lebar_tuts("F", 16) - 6, c.size.y - 27), "F", 16)
		return
	var w := p.weapon
	var kiri := 0.0 if w > 0 else c.size.x - 88 - Konsol.lebar_label(SENJATA[0], 16) - 16
	Alat.pelat(c, Rect2(kiri, 0, c.size.x - kiri, c.size.y))
	Alat.pemilih(c, Vector2(kiri + 42, 54), 18.0, _putar, p.owned)
	if w == 0:
		Konsol.label_di(c, Vector2(kiri + 86, 32), SENJATA[0], 16)
		return
	Konsol.label_di(c, Vector2(84, 12), SENJATA[w], 14)
	Konsol.label_di(c, Vector2(166, 27), "Cadangan", 11)
	if p.ammo[w] == 0:
		var habis: bool = p.reserve[w] <= 0
		Alat.jendela(c, Rect2(c.size.x - 132, -40, 132, 32), ["Peluru habis" if habis else "Isi peluru"], Konsol.MERAH, _kedip(habis), 15)
		if not habis:
			Alat.tuts(c, Vector2(c.size.x - 132 - Alat.lebar_tuts("R", 17) - 6, -38), "R", 17)


## Tanda bahaya berkedip; yang sudah tidak bisa diperbaiki menyala tetap.
func _kedip(tetap: bool) -> float:
	return 1.0 if tetap or fposmod(_t, 0.8) < 0.5 else 0.25


## Teman satu regu: pelat nama dan pipa nyawa kecil. Yang jatuh jadi jendela merah dengan sisa waktu dan jaraknya.
func _gambar_regu() -> void:
	var g := Game.inst
	if g == null:
		return
	var c := _regu
	var id := Net.my_id()
	var y := 0.0
	for i: int in g.players:
		if i == id or not g.P.has(i):
			continue
		var d: Dictionary = g.P[i]
		if d.dead:
			var t: Player = g.players[i]
			var ket := "%d dtk" % ceili(t.sisa)
			if g.players.has(id):
				ket += "   %d m" % roundi(t.global_position.distance_to(g.players[id].global_position))
			Alat.jendela(c, Rect2(c.size.x - 190, y, 190, 46), ["%s jatuh" % d.name, ket], Konsol.MERAH, 0.55 + 0.45 * _kedip(false), 15)
			y += 58
			continue
		var isi: float = d.hp / 100.0
		var w := Konsol.label_di(c, Vector2(c.size.x, y), str(d.name), 14, Konsol.BAKELIT, true)
		Konsol.lampu(c, Vector2(c.size.x - w - 13, y + 11), 4.0, Konsol.HIJAU if d.hp >= SEKARAT else Konsol.MERAH, 0.75)
		Alat.tabung(c, Rect2(c.size.x - 92, y + 28, 90, 7), isi, Alat.AIR if d.hp >= SEKARAT else Color("c8301f"), 0.0, 0.0, false)
		y += 48


func _gambar_mati() -> void:
	var g := Game.inst
	if g == null:
		return
	var c := _mati_buku
	var teman := _mati_detik.visible
	Konsol.pelat(c, Rect2(Vector2.ZERO, c.size), Konsol.BAJA_TUA)
	Alat.jendela(c, Rect2(26, 16, 300 if teman else c.size.x - 52, 42), ["Kamu jatuh"], Konsol.MERAH, _kedip(_sisa_mati <= 0.0), 24)
	var ket := "Tidak ada yang sempat menolong."
	if _sisa_mati > 0.0:
		ket = "Tunggu ditolong temanmu." if g.many() else "Wulan ke sini."
	c.draw_string(Konsol.huruf("baca"), Vector2(28, 83), ket, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Konsol.GADING)
	if teman:
		c.draw_string(Konsol.huruf("pelat"), Vector2(346, 87), "DETIK", HORIZONTAL_ALIGNMENT_CENTER, _mati_detik.size.x, 13, Konsol.REDUP)


func _penuh() -> Control:
	var c := Control.new()
	add_child(c)
	c.theme = Konsol.tema()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _pojok(uk: Vector2, pojok: Control.LayoutPreset, geser: Vector2, gambar: Callable) -> Control:
	var c := Control.new()
	c.custom_minimum_size = uk
	_alat.add_child(c)
	c.set_anchors_and_offsets_preset(pojok)
	c.position += geser
	c.draw.connect(gambar)
	return c


## Kalimat yang diketik di layar hitam. Hurufnya sudah di tempatnya sejak awal, jadi baris tidak melompat.
func _ketikan(induk: Control, teks: String, uk: int) -> Label:
	var l := Konsol.tulisan(induk, teks, uk, Konsol.GADING, "ketik")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	return l


## Tambatkan ke tengah layar pada tinggi tertentu; ukurannya mengikuti isi.
func _taruh(p: Control, tinggi: float) -> void:
	for d: Array in [[SIDE_RIGHT, 0.5], [SIDE_LEFT, 0.5], [SIDE_BOTTOM, tinggi], [SIDE_TOP, tinggi]]:
		p.set_anchor_and_offset(d[0], d[1], 0.0)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH


func _jeda(dtk: float) -> Signal:
	_tw_jeda = create_tween()   # terikat ke Hud: tidak pernah selesai kalau Hud sudah dihapus
	_tw_jeda.tween_interval(dtk)
	return _tw_jeda.finished


static func _ulang(t: Tween) -> void:
	if t:
		t.kill()


static func warna_tokoh(who: String) -> Color:
	return TOKOH.get(who.to_upper(), Konsol.GADING)


static func layar_pasca() -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/layar.gdshader")
	r.material = m
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return r
