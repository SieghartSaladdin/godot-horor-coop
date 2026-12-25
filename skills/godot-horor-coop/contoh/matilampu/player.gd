class_name Player
extends CharacterBody3D
## Satu pemain. Pemilik (mine) berwenang atas gerak, senjata, peluru, dan baterainya; peer lain hanya mengikuti state 20 Hz.

const TINGGI := 1.7
const RENDAH := 1.0
const MATA := 1.56
const MATA_RENDAH := 0.86
const JALAN := 3.0
const LARI := 5.0
const JONGKOK := 1.5
const JARAK := [2.1, 70.0, 40.0]
const JANGKAU := 2.6
const MASK_TEMBAK := 1 | 2 | 8 | 32
const DETIK_SENTER := 360.0
const DETIK_BIASA := 5.0
const TOLEH := deg_to_rad(35.0)   # batas menoleh di dalam lemari

var pid := 0
var mine := false
var body: Body
var dead := false
var yaw := 0.0
var pitch := 0.0
var weapon := 0
var owned := [false, false, false]
var ammo := [0, 0, 0]
var reserve := [0, 0, 0]
var battery := 100.0
var light_on := false
var punya_senter := false
var bawa := false          # memeluk jeriken: dua tangan penuh
var kedip := 0.0           # sisa detik senter tersendat karena naskah
var low_ammo := false
var stamina := 1.0         # 0..1
var crouching := false
var armed := true
var hiding := -1             # indeks Level.hides, -1 = tidak bersembunyi
var frozen := false:
	set(v):
		if frozen and not v:
			_tangkap_mouse()
		frozen = v

var _look := {}
var _kapsul: CapsuleShape3D
var _bentuk: CollisionShape3D
var _kepala: Node3D
var _cam: Camera3D
var _vm: Senjata
var _lampu: SpotLight3D
var _mata: OmniLight3D      # penglihatan yang sudah terbiasa gelap: cukup untuk melihat kaki sendiri
var _biasa := 0.0          # 0 baru saja silau, 1 mata sudah menyesuaikan
var _label: Label3D
var _pegang: Node3D
var _pegang_w := -1
var _senter_tangan: Node3D
var _kisi: MeshInstance3D
var _abaikan: Array[RID] = []

var _jeda := 0.0
var _mau_tembak := 0.0
var _isi_t := 0.0
var _kunci := false        # tombol yang masih ditekan dari menu/catatan jangan ikut menembak atau memakai
var _tahan := 0.0
var _tahan_act := ""
var _capek := false
var _langkah := 0.0
var _rekoil := 0.0
var _miring := 0.0
var _kedip := 0.0
var _kaget := 0.0
var _detak := 0.0
var _senter_lama := false
var _yaw_lama := 0.0
var _pitch_lama := 0.0
var _kirim_t := 0.0

var _net_pos := Vector3.ZERO
var _net_vel := Vector3.ZERO
var _net_yaw := 0.0
var _net_pitch := 0.0
var _net_umur := 0.0
var _pos_akhir := Vector3.INF
var _basi := 0.0           # sisa waktu mengabaikan state lama setelah dipindah Game
var _aksi_t := 0.0

var _mayat := Vector3.ZERO
var sisa := 0.0            # detik tersisa untuk ditolong
var putus := 0             # tangan yang hilang: 0 lengkap, 2 kiri, 3 kanan
var _bantu: Area3D

var _tarik_t := 0.0        # adegan jumpscare: kamera sedang ditarik
var _tarik_at := Vector3.ZERO
var _tarik_geser := Vector3.ZERO    # letak kamera dari wajahnya
var _tarik_lebar := 0.6
var _tarik_orang := false
var _tarik_sembunyi: Player
var _tarik_siapa: Node3D    # Enemy, atau Wulan
var _tarik_ramah := false
var _tarik_maju := 0.0              # sisa waktu sosoknya masih berlari; suaranya pecah begitu habis
var _cam2: Camera3D        # kamera di lokasi kejadian, untuk yang tidak bisa melihatnya langsung
var _lampu2: SpotLight3D


func setup(id: int, look: Dictionary) -> void:
	pid = id
	mine = not Net.dedicated and id == Net.my_id()
	_look = look
	collision_layer = 4
	collision_mask = 3
	_kapsul = CapsuleShape3D.new()
	_kapsul.radius = 0.27
	_bentuk = CollisionShape3D.new()
	_bentuk.shape = _kapsul
	add_child(_bentuk)
	_atur_jongkok(false)
	_kepala = Node3D.new()
	_kepala.position.y = MATA
	add_child(_kepala)
	_pasang_body()
	_bantu = Enemy.use_area("tolong:%d" % id)
	_bantu.collision_layer = 0
	add_child(_bantu)
	if Net.dedicated:
		return

	_lampu = SpotLight3D.new()
	_lampu.spot_range = 20.0
	_lampu.spot_angle = 46.0
	_lampu.spot_angle_attenuation = 0.9
	_lampu.spot_attenuation = 0.45
	_lampu.light_color = Color(1, 0.93, 0.78)
	_lampu.shadow_enabled = true
	_lampu.shadow_bias = 0.04
	_lampu.visible = false
	_kepala.add_child(_lampu)
	if mine:
		_lampu.light_cull_mask = 0xFFFFFFFF & ~Senjata.LAPIS
		_lampu.top_level = true
		_cam = Camera3D.new()
		_cam.fov = 75.0
		_cam.near = 0.05
		_cam.far = 90.0
		_kepala.add_child(_cam)
		_cam.make_current()
		_mata = OmniLight3D.new()
		_mata.light_color = Color(0.62, 0.72, 0.92)
		_mata.light_specular = 0.0
		_mata.omni_range = 4.2
		_mata.omni_attenuation = 0.8
		_mata.light_cull_mask = 0xFFFFFFFF & ~Senjata.LAPIS
		_kepala.add_child(_mata)
		_vm = Senjata.new()
		_cam.add_child(_vm)
		_vm.setup(look)
		_segar()
		_tangkap_mouse()
	else:
		# Senter orang lain dipasang di depan dadanya; badan pemain tidak ikut membayanginya.
		_lampu.position = Vector3(-0.18, -0.25, -0.3)
		_lampu.shadow_caster_mask = 0xFFFFFFFF & ~4
		_label = Label3D.new()
		_label.text = str(look.get("nama", Net.names.get(id, "")))
		_label.position.y = 2.0
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.pixel_size = 0.002
		_label.font_size = 40
		_label.outline_size = 10
		_label.modulate = Color(0.85, 0.85, 0.8, 0.8)
		_label.visibility_range_end = 10.0
		add_child(_label)


func _pasang_body() -> void:
	if body:
		body.queue_free()
	body = Body.new()
	add_child(body)
	body.build(_look)
	body.set_hit_owner("p", pid)
	body.visible = not mine
	if putus > 0:
		body.set_mask(1 << putus, false)
	_abaikan = [get_rid()]
	for a: Area3D in body.find_children("*", "Area3D", true, false):
		_abaikan.append(a.get_rid())
	if mine or Net.dedicated:
		return
	_lapis_teman(body)
	_pegang_w = -1
	_senter_tangan = null


## Lapis visual badan teman, supaya tidak dibayangi senternya sendiri.
func _lapis_teman(n: Node) -> void:
	for m: VisualInstance3D in n.find_children("*", "VisualInstance3D", true, false):
		m.layers = 4


## Senjata di tangan pemain lain; -1 = tangan kosong. Body menekuk lengan hanya kalau tangannya berisi.
func _isi_tangan(w: int) -> void:
	if w == _pegang_w:
		return
	if _pegang_w >= 0:
		_pegang.queue_free()
	_pegang_w = w
	if w >= 0:
		_pegang = Senjata.model(w)
		_lapis_teman(_pegang)
		body.hand(putus == 3).add_child(_pegang)


## Senter teman di tangan kirinya, atau di tangan yang tersisa. Shotgun dan jeriken memakai dua tangan.
func _isi_senter(on: bool) -> void:
	if on == (_senter_tangan != null):
		return
	if not on:
		_senter_tangan.queue_free()
		_senter_tangan = null
		return
	_senter_tangan = Senjata.model_senter()
	_lapis_teman(_senter_tangan)
	body.hand(putus != 2).add_child(_senter_tangan)


func _hitbox(ada: bool) -> void:
	for a: Area3D in body.find_children("*", "Area3D", true, false):
		a.collision_layer = 8 if ada else 0


## Tangan orang pertama mengikuti apa yang benar-benar dimiliki: kosong, senter, senjata, atau jeriken.
func _segar() -> void:
	if _vm:
		_vm.pakai(weapon if armed and owned[weapon] else -1, punya_senter, bawa)


func atur_bawaan(senter: bool, jeriken: bool) -> void:
	if senter == punya_senter and jeriken == bawa:
		return
	punya_senter = senter
	bawa = jeriken
	if not senter or jeriken:
		light_on = false
	_isi_t = 0.0
	_segar()


func eye() -> Vector3:
	return (_cam if _cam and not dead else _kepala).global_position


func aim() -> Vector3:
	return -(_cam if _cam and not dead else _kepala).global_basis.z


func give(item: String, n: int) -> void:
	match item:
		"peluru": reserve[1] += n
		"selongsong": reserve[2] += n
		"baterai": battery = minf(100.0, battery + n)
		"senter": battery = maxf(battery, 80.0)
		"kapak", "pistol", "shotgun":
			var w: int = ["kapak", "pistol", "shotgun"].find(item)
			if not owned[w]:
				owned[w] = true
				ammo[w] = Senjata.MAG[w]
				_segar()    # kapak nomornya sama dengan pilihan awal, jadi _ganti di bawah tidak menggambarnya
			_ganti(w)


# ------------------------------------------------------------------ mati, hidup, sakit

## Terbaring sampai ditolong. Kameranya menggantung di atas badan sendiri.
func tumbang(lama: float) -> void:
	if dead:
		return
	if mine and _tarik_t > 0.0:
		_lepas_tarik()
	unhide()
	dead = true
	sisa = lama
	velocity = Vector3.ZERO
	_isi_t = 0.0
	_mayat = global_position
	collision_layer = 0
	_hitbox(false)
	_bantu.collision_layer = 0 if mine else 16
	body.anim = Body.A.DOWN
	body.speed = 0.0
	if Net.dedicated:
		return
	body.visible = true
	_lampu.visible = false
	if mine:
		_vm.visible = false
		_cam.top_level = true
		if Game.inst.hud:
			Game.inst.hud.set_prompt("")
			Game.inst.hud.hold = 0.0
	else:
		_isi_tangan(-1)
		_isi_senter(false)


func bangkit() -> void:
	if not dead:
		return
	dead = false
	collision_layer = 4
	stamina = 1.0
	_bantu.collision_layer = 0
	_atur_jongkok(false)
	_kepala.position.y = MATA
	_pindah()
	_pasang_body()
	if mine:
		_cam.top_level = false
		_cam.transform = Transform3D.IDENTITY
		_vm.visible = true
		_segar()
		_tangkap_mouse()


func hilang() -> void:
	body.visible = false
	_bantu.collision_layer = 0


func atur_putus(n: int, efek := true) -> void:
	if n == putus:
		return
	if not mine and not Net.dedicated:
		_isi_tangan(-1)    # dipasang lagi di tangan yang tersisa
		_isi_senter(false)
	putus = n
	if _vm:
		_vm.putus = n
	if n == 0:
		if not dead:
			_pasang_body()
	elif efek:
		Sfx.play("putus", global_position + Vector3.UP)
		Game.inst.gore.sever(body, n, global_basis.x * (-1.0 if n == 2 else 1.0), Gore.GELAP)
		body.set_mask(body.mask | 1 << n, false)
	else:
		body.set_mask(body.mask | 1 << n, false)
	if not mine:
		return
	if n > 0 and weapon == 2:
		weapon = 1 if owned[1] else 0
	_isi_t = 0.0
	_segar()
	if n > 0 and efek and punya_senter and Game.inst.hud:
		Game.inst.hud.toast("Tanganmu putus.")
		Game.inst.hud.toast("Pegang senter atau senjata, pilih satu.")


func bekal() -> Dictionary:
	return {"owned": owned.duplicate(), "ammo": ammo.duplicate(), "reserve": reserve.duplicate(), "battery": battery, "weapon": weapon}


func pulihkan(b: Dictionary) -> void:
	owned = b.owned.duplicate()
	ammo = b.ammo.duplicate()
	reserve = b.reserve.duplicate()
	battery = maxf(b.battery, 40.0)
	weapon = b.weapon
	_segar()


# ------------------------------------------------------------------ jumpscare utama: kamera ditarik

func ditarik() -> bool:
	return _tarik_t > 0.0


## Semua melihat dari mata pemain yang diterjang (`kam`). Selama `maju` sosoknya berlari mendekat, lalu begitu sampai
## suaranya pecah dan wajahnya memenuhi layar selama `lama`.
func tarik(at: Vector3, kam: Vector3, maju: float, lama: float, lebar: float, siapa: Node3D = null, ramah := false) -> void:
	if not mine:
		return
	_lepas_tarik()
	_tarik_t = maju + lama
	_tarik_maju = maju
	_tarik_at = at
	_tarik_siapa = siapa
	_tarik_orang = siapa != null
	_tarik_ramah = ramah
	for p: Player in Game.inst.players.values():    # kameranya ada di dalam kepala teman yang diterjang
		if p != self and p.body and p.eye().distance_to(kam) < 0.6:
			p.body.visible = false
			_tarik_sembunyi = p
	_tarik_lebar = lebar
	_tarik_geser = Enemy._flat(kam - at).normalized() * lebar * (0.55 if siapa else 1.5)
	_vm.visible = false
	var dari := eye()
	var v := (at - dari).normalized()
	_cam2 = Camera3D.new()
	_cam2.near = 0.05
	_cam2.far = 90.0
	_cam2.fov = 75.0
	add_child(_cam2)
	_cam2.top_level = true
	_cam2.global_position = kam
	if dari.distance_to(kam) < 0.1:    # kepalanya sendiri: tersentak menoleh, bukan pindah kamera
		_cam2.global_basis = _cam.global_basis.orthonormalized()
	else:
		_cam2.look_at(at)
	_cam2.make_current()
	if not dead and hiding < 0 and dari.distance_to(at) < 12.0 and Game.inst.level.clear_face(dari, at):
		yaw = atan2(-v.x, -v.z)    # begitu dilepas, pemain sudah menghadap monsternya
		pitch = asin(clampf(v.y, -1.0, 1.0))
	_lampu2 = SpotLight3D.new()
	_lampu2.light_color = Color(1, 0.9, 0.78)
	_lampu2.light_energy = 3.5
	_lampu2.spot_range = maxf(12.0, lebar * 4.0)
	_lampu2.spot_angle = 38.0
	_lampu2.spot_attenuation = 0.5
	_lampu2.shadow_enabled = false
	_lampu2.light_cull_mask = 0xFFFFFFFF & ~Senjata.LAPIS
	_cam2.add_child(_lampu2)
	if siapa and siapa.body:
		siapa.body.terkam = kam
	if maju <= 0.0:
		_pecah()


func _pecah() -> void:
	_kaget = 1.0
	if not _tarik_orang:    # monster besar cuma diperlihatkan; kagetnya sudah lewat
		return
	Sfx.kejut("sentak" if _tarik_ramah else "kaget")
	if Game.inst.hud:
		Game.inst.hud.hentak()
	if is_instance_valid(_tarik_siapa) and _tarik_siapa.body and not _tarik_ramah:
		_tarik_siapa.body.menjerit = true
	_lampu2.light_energy = 1.7
	_lampu2.spot_range = _tarik_lebar * 3.0    # hanya wajahnya yang terang, ruangan di belakangnya gelap
	_lampu2.spot_angle = 55.0
	_lampu2.spot_attenuation = 1.0
	_lampu2.position = Vector3(0.1, -0.35, 0.0) * _tarik_lebar    # dari bawah dagu
	_lampu2.rotation.x = 0.45


func _lepas_tarik() -> void:
	_tarik_t = 0.0
	if is_instance_valid(_tarik_siapa) and _tarik_siapa.body:
		_tarik_siapa.body.terkam = null
		_tarik_siapa.body.menjerit = false
	if is_instance_valid(_tarik_sembunyi) and _tarik_sembunyi.body:
		_tarik_sembunyi.body.visible = _tarik_sembunyi.hiding < 0
	_tarik_sembunyi = null
	_vm.visible = not dead and hiding < 0
	if _cam2:
		_cam2.queue_free()
		_cam2 = null
		_lampu2 = null
		_cam.make_current()


func _urus_tarik(dt: float) -> void:
	_tarik_t -= dt
	# Sosoknya bisa lenyap di tengah jalan kalau adegannya dilewati; jangan menatap tempat kosong.
	if _tarik_t <= 0.0 or (_tarik_orang and (not is_instance_valid(_tarik_siapa) or _tarik_siapa.is_queued_for_deletion())):
		_lepas_tarik()
		return
	if _tarik_orang and _tarik_siapa.body:    # kepalanya ikut bergerak waktu berlari dan terbelah
		_tarik_at = _tarik_siapa.body.wajah()
		_tarik_siapa.body.terkam = _cam2.global_position
	var lagi := _tarik_maju > 0.0
	_tarik_maju -= dt
	if lagi and _tarik_maju <= 0.0:
		_pecah()
	var v := _tarik_at - _cam2.global_position
	if _tarik_maju > 0.0:
		if v.length() > 0.05:
			_cam2.global_basis = Basis(_cam2.global_basis.get_rotation_quaternion().slerp(Basis.looking_at(v).get_rotation_quaternion(), 1.0 - exp(-dt * 30.0)))
		return
	_kaget = maxf(0.0, _kaget - dt / 0.6)
	var t := Time.get_ticks_msec() * 0.001
	_cam2.global_position = _cam2.global_position.lerp(_tarik_at + _tarik_geser, 1.0 - exp(-dt * 38.0))
	_cam2.fov = move_toward(lerpf(_cam2.fov, 58.0, 1.0 - exp(-dt * 30.0)), 48.0, dt * 4.0)
	_cam2.look_at(_tarik_at)
	_cam2.rotation += Vector3(sin(t * 61.0), sin(t * 73.0 + 1.0), sin(t * 53.0 + 2.0)) * (0.012 + 0.07 * _kaget * _kaget)


## Efek layar darah dan suaranya sudah ditangani Game; di sini hanya kamera yang tersentak.
func hurt(dmg: float, dir: Vector3) -> void:
	if not mine or dead:
		return
	var k := clampf(dmg / 40.0, 0.25, 1.0)
	var samping := dir.dot(_kepala.global_basis.x)
	_miring = (samping if absf(samping) > 0.2 else 0.5) * 0.16 * k
	_rekoil += 0.05 * k


## Hentakan kamera saat dikejutkan; kendali tetap di tangan pemain.
func scare(from: Vector3) -> void:
	if not mine or dead:
		return
	_kaget = 1.0
	_miring += 0.09 * signf((from - global_position).dot(_kepala.global_basis.x))


func shot_fx(w: int, kena := false) -> void:
	if mine or dead or Net.dedicated or w < 0 or w > 2:
		return
	_aksi_t = 0.45
	if w == 0:
		if not kena:
			Sfx.play("swing", eye())
		return
	Sfx.play("pistol" if w == 1 else "shotgun", eye(), 4.0, 0.05, 70.0)
	_isi_tangan(w)
	Senjata.kilat(_pegang, Senjata.MONCONG[w], w)


# ------------------------------------------------------------------ lemari & tangan kosong

func hide_in(n: int) -> void:
	if dead or n == hiding or not Game.inst.level.hides.has(n):
		return
	var h: Dictionary = Game.inst.level.hides[n]
	hiding = n
	global_position = h.inside
	velocity = Vector3.ZERO
	yaw = h.yaw
	pitch = 0.0
	collision_layer = 0
	_isi_t = 0.0
	_atur_jongkok(false)
	_hitbox(false)
	_pindah()
	if Net.dedicated:
		return
	_lampu.visible = false
	if not mine:
		body.visible = false
		_label.visible = false
		return
	_senter_lama = light_on
	light_on = false
	_kunci = true
	_vm.visible = false
	_kepala.position.y = 1.4
	# Daun pintu lemari ada di antara mata dan ruangan: potong dengan bidang dekat, gambar kisi-kisi sendiri.
	_cam.near = 0.4
	_kisi = _buat_kisi()
	add_child(_kisi)
	_kisi.top_level = true
	_kisi.global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position + Vector3(0, 1.4, 0))


func unhide() -> void:
	if hiding < 0:
		return
	var h: Dictionary = Game.inst.level.hides[hiding]
	hiding = -1
	global_position = h.pos
	yaw = h.yaw
	pitch = 0.0
	collision_layer = 4
	_pindah()
	if not mine:
		body.visible = true
	_hitbox(not mine)
	if Net.dedicated:
		return
	if not mine:
		_label.visible = true
		return
	light_on = _senter_lama and punya_senter and battery > 0.0
	_kunci = true
	_vm.visible = true
	_segar()
	_cam.near = 0.05
	_kisi.queue_free()


func disarm() -> void:
	armed = false
	_isi_t = 0.0
	_segar()


func rearm() -> void:
	armed = true
	_segar()


## Pintu lemari dari dalam: bilah mendatar di depan mata, di kiri-kanan-atas-bawahnya papan utuh.
static func _buat_kisi() -> MeshInstance3D:
	var m := MB.new(9)
	var gelap := Color(0.035, 0.026, 0.022)
	var bidang := func(a0: float, a1: float, t0: float, t1: float, c: Color) -> void:
		for i in 4:
			var a := lerpf(a0, a1, i / 4.0)
			var b := lerpf(a0, a1, (i + 1) / 4.0)
			var kiri := Vector3.FORWARD.rotated(Vector3.UP, a) * 2.0 / maxf(cos(a), cos(0.62))
			var kanan := Vector3.FORWARD.rotated(Vector3.UP, b) * 2.0 / maxf(cos(b), cos(0.62))
			var bawah := Vector3(0, 2.0 * tan(deg_to_rad(t0)), 0)
			var atas := Vector3(0, 2.0 * tan(deg_to_rad(t1)), 0)
			m.quad(kiri + bawah, kanan + bawah, kanan + atas, kiri + atas, c, (kiri + kanan) * 4.0)
	bidang.call(-0.62, 0.62, 27.0, 80.0, gelap)
	bidang.call(-0.62, 0.62, -80.0, -33.0, gelap)
	bidang.call(0.62, 2.2, -80.0, 80.0, gelap)
	bidang.call(-2.2, -0.62, -80.0, 80.0, gelap)
	for i in 7:
		var t := -26.5 + i * 8.0
		bidang.call(-0.62, 0.62, t, t + 2.1, gelap)
		bidang.call(-0.62, 0.62, t + 2.1, t + 2.7, gelap * 2.4)
	var mat: StandardMaterial3D = MB.mat("nyala").duplicate()
	mat.no_depth_test = true
	mat.render_priority = 100
	mat.disable_fog = true
	var mi := MeshInstance3D.new()
	mi.mesh = m.mesh(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ------------------------------------------------------------------ tiap frame

func _process(dt: float) -> void:
	if body == null:
		return
	if _tarik_t > 0.0:
		_urus_tarik(dt)
	if dead:
		sisa = maxf(0.0, sisa - dt)
		if not Net.dedicated:
			body.animate(dt)
		if mine:
			_penonton(dt)
		return
	if mine:
		_kendali(dt)
	else:
		_ikuti(dt)
	_arahkan()
	var mata := 1.4 if hiding >= 0 else (MATA_RENDAH if crouching else MATA)
	_kepala.position.y = lerpf(_kepala.position.y, mata, 1.0 - exp(-dt * 11.0))
	if Net.dedicated:
		return
	var laju := Vector2(velocity.x, velocity.z).length()
	_bunyi_langkah(laju, dt)
	if mine:
		_tampilan(laju, dt)
		_senter(dt)
		_interaksi(dt)
		_kirim(dt)
	elif hiding < 0:
		_badan(laju, dt)


func _arahkan() -> void:
	rotation.y = yaw
	_kepala.rotation.x = pitch


func _sibuk() -> bool:
	return frozen or _tarik_t > 0.0 or (Game.inst.hud != null and (Game.inst.hud.note_open or Game.inst.hud.tertutup()))


func _tangkap_mouse() -> void:
	# Jendela tes otomatis dibuka tanpa fokus dan tidak boleh merebut mouse.
	if mine and not DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	if mine:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(ev: InputEvent) -> void:
	if not mine:
		return
	if dead:
		if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			yaw = wrapf(yaw - ev.screen_relative.x * deg_to_rad(float(Net.cfg.sens) * 0.5), -PI, PI)
		return
	if _sibuk():
		return
	if ev is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var g: Vector2 = ev.screen_relative * deg_to_rad(float(Net.cfg.sens) * 0.5)
			yaw = wrapf(yaw - g.x, -PI, PI)
			pitch = clampf(pitch - g.y, -1.5, 1.5)
			if hiding >= 0:
				var luar: float = Game.inst.level.hides[hiding].yaw
				yaw = luar + clampf(angle_difference(luar, yaw), -TOLEH, TOLEH)
				pitch = clampf(pitch, -TOLEH, TOLEH)
	elif hiding >= 0:
		return
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var arah := 1 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else 2
		for i in [1, 2]:
			var w: int = (weapon + arah * i) % 3
			if owned[w] and not (w == 2 and putus > 0):
				_ganti(w)
				break
	elif ev.is_action_pressed("senter"):
		if bawa:
			Game.inst.send_use("taruh")
			return
		if not punya_senter:
			Game.inst.hud.toast("Tanganmu kosong. Tidak ada senter.")
			return
		light_on = not light_on and battery > 0.0
		if putus > 0:    # tangannya tinggal satu: senter dan senjata bergantian
			_isi_t = 0.0
			_segar()
		Sfx.play("click", null, -8.0)
	elif ev.is_action_pressed("isi"):
		_isi_ulang()
	else:
		for w in 3:
			if ev.is_action_pressed("senjata%d" % (w + 1)):
				_ganti(w)


# ------------------------------------------------------------------ gerak pemilik

func _kendali(dt: float) -> void:
	var sibuk := _sibuk()
	if sibuk:
		_kunci = true
	elif not Input.is_action_pressed("tembak") and not Input.is_action_pressed("pakai"):
		_kunci = false
	if hiding >= 0:
		stamina = minf(1.0, stamina + dt / 8.0)
		_detak -= dt
		if _detak <= 0.0:
			_detak = 1.5
			Sfx.play("jantung", null, -12.0, 0.03)
		return

	var arah := Vector2.ZERO if sibuk else Input.get_vector("kiri", "kanan", "maju", "mundur")
	var mau_jongkok := Input.is_action_pressed("jongkok") and not sibuk
	if mau_jongkok != crouching and (mau_jongkok or _bisa_berdiri()):
		_atur_jongkok(mau_jongkok)

	var lari := not sibuk and Input.is_action_pressed("lari") and arah != Vector2.ZERO and arah.y < 0.1 and not crouching and not _capek and not bawa
	if lari and velocity.length() > JALAN * 0.8:
		stamina = maxf(0.0, stamina - dt / 6.0)
		_capek = stamina <= 0.0
	else:
		stamina = minf(1.0, stamina + dt / 8.0)
		_capek = _capek and stamina < 0.25

	var tuju := Basis(Vector3.UP, yaw) * Vector3(arah.x, 0, arah.y) * (JONGKOK if crouching else (LARI if lari else (JALAN * 0.78 if bawa else JALAN)))
	var datar := Vector3(velocity.x, 0, velocity.z)
	# Makin tajam beloknya makin kuat dorongannya, supaya berkelit terasa langsung.
	datar = datar.move_toward(tuju, (14.0 + 4.0 * datar.distance_to(tuju)) * dt)
	velocity = Vector3(datar.x, 0.0 if is_on_floor() else velocity.y - 18.0 * dt, datar.z)
	move_and_slide()
	_lolos_sudut(tuju, dt)

	_jeda = maxf(0.0, _jeda - dt)
	_mau_tembak -= dt
	if not _kunci and Input.is_action_just_pressed("tembak"):
		_mau_tembak = 0.18
	if _mau_tembak > 0.0 and _jeda <= 0.0 and not sibuk:
		_mau_tembak = 0.0
		_tembak()
	if _isi_t > 0.0:
		_isi_t -= dt
		if _isi_t <= 0.0:
			var n := mini(Senjata.MAG[weapon] - ammo[weapon], reserve[weapon])
			ammo[weapon] += n
			reserve[weapon] -= n
	low_ammo = (owned[1] or owned[2]) and ammo[1] + reserve[1] + 2 * (ammo[2] + reserve[2]) < 12


## Tersangkut kusen atau sudut meja padahal di sebelahnya lowong: geser ke sisi yang lowong.
func _lolos_sudut(tuju: Vector3, dt: float) -> void:
	if not is_on_wall() or tuju == Vector3.ZERO or get_real_velocity().dot(tuju) > 0.5 * tuju.length_squared():
		return
	var maju := tuju.normalized()
	var samping := maju.cross(Vector3.UP)
	var dari := global_transform.translated(Vector3(0, 0.04, 0))
	for g: float in [0.1, -0.1, 0.2, -0.2, 0.3, -0.3]:
		if not test_move(dari, samping * g) and not test_move(dari.translated(samping * g), maju * 0.3):
			move_and_collide(samping * signf(g) * minf(absf(g), tuju.length() * dt))
			return


func _atur_jongkok(ya: bool) -> void:
	crouching = ya
	_kapsul.height = RENDAH if ya else TINGGI
	_bentuk.position.y = _kapsul.height * 0.5


func _bisa_berdiri() -> bool:
	var s := CylinderShape3D.new()
	s.radius = 0.25
	s.height = TINGGI - RENDAH - 0.05
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = s
	q.transform.origin = global_position + Vector3(0, (TINGGI + RENDAH) * 0.5, 0)
	q.collision_mask = 3
	q.exclude = _abaikan
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _bunyi_langkah(laju: float, dt: float) -> void:
	if laju < 0.4:
		return
	var lari := laju > 3.8
	var lama := floori(_langkah)
	_langkah += laju * dt / (0.62 if crouching else (1.3 if lari else 0.85))
	if floori(_langkah) == lama:
		return
	var nama := "langkah%d" % (randi() % 3)
	if Game.inst.level.area_of(global_position) != "atas":
		nama = "becek%d" % (randi() % 2)
	Sfx.play(nama, null if mine else global_position, -24.0 if crouching else (-7.0 if lari else -13.0), 0.12, 18.0)
	if mine:
		step_noise.rpc_id(1, 1.2 if crouching else (11.0 if lari else 4.5))


@rpc("any_peer", "call_local", "unreliable")
func step_noise(radius: float) -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == pid and not dead and is_finite(radius):
		Game.inst.noise(global_position, clampf(radius, 0.0, 12.0))


# ------------------------------------------------------------------ kamera, senter, viewmodel

func _tampilan(laju: float, dt: float) -> void:
	var putar := Vector2(angle_difference(_yaw_lama, yaw), pitch - _pitch_lama) / maxf(dt, 0.001)
	_yaw_lama = yaw
	_pitch_lama = pitch
	var k := clampf(laju / LARI, 0.0, 1.0)
	_rekoil *= exp(-dt * 9.0)
	_miring *= exp(-dt * 5.0)
	_cam.position = Vector3(sin(_langkah * PI) * 0.018 * k, -absf(sin(_langkah * PI)) * 0.04 * k, 0)
	_cam.rotation = Vector3(_rekoil, 0, _miring - sin(_langkah * PI) * 0.006 * k)
	var t := Time.get_ticks_msec() * 0.001
	if hiding >= 0:
		_cam.rotation.x += sin(t * 1.9) * 0.006
	_kaget = maxf(0.0, _kaget - dt / 0.6)
	_cam.fov = 75.0 + 20.0 * _kaget * _kaget
	_cam.rotation += Vector3(sin(t * 61.0), sin(t * 73.0 + 1.0), sin(t * 53.0 + 2.0)) * 0.03 * _kaget * _kaget
	_vm.animate(dt, _langkah, k, putar, _terang() if _lampu.visible else 0.0, light_on)


## Terang senter 0..1: penuh sampai baterai 15%, lalu meredup dan berkedip.
func _terang() -> float:
	if battery >= 15.0:
		return 1.0
	return lerpf(0.3, 1.0, battery / 15.0) * (0.12 if _kedip > 0.0 else 1.0)


func _tersendat() -> bool:
	return kedip > 0.0 and sin(kedip * 41.0) + sin(kedip * 17.0) < 0.9


func _senter(dt: float) -> void:
	kedip -= dt
	_biasa = 0.0 if light_on and kedip <= 0.0 else minf(1.0, _biasa + dt / DETIK_BIASA)
	_mata.light_energy = 0.2 * smoothstep(0.0, 1.0, _biasa)
	Game.inst.level.mata = _biasa
	if not light_on and battery < 12.0:    # baterai lemah pulih sedikit kalau diistirahatkan, supaya tidak pernah buntu
		battery += dt * 0.5
	if light_on:
		battery = maxf(0.0, battery - 100.0 / DETIK_SENTER * dt)
		_kedip -= dt
		if battery < 15.0 and _kedip < -0.1 and randf() < dt * 2.5:
			_kedip = randf_range(0.04, 0.22)
		if battery <= 0.0:
			light_on = false
			Sfx.play("click", null, -6.0)
	_lampu.visible = light_on and not _tersendat() and _tarik_t <= 0.0
	_lampu.light_energy = 4.8 * _terang()
	# Berkas sedikit tertinggal dari pandangan, seperti dipegang tangan.
	var q := _lampu.global_basis.get_rotation_quaternion().slerp(_cam.global_basis.get_rotation_quaternion(), 1.0 - exp(-dt * 16.0))
	_lampu.global_transform = Transform3D(Basis(q), _cam.global_transform * Vector3(-0.14, -0.12, 0.0))


# ------------------------------------------------------------------ senjata

func _ganti(w: int) -> void:
	if not owned[w] or not armed or bawa:
		return
	if putus > 0 and w == 2:
		if Game.inst.hud:
			Game.inst.hud.toast("Shotgun butuh dua tangan.")
		return
	if putus > 0 and light_on:
		light_on = false
	elif w == weapon:
		return
	weapon = w
	_isi_t = 0.0
	_jeda = 0.3
	_segar()
	Sfx.play("click", null, -12.0)


## Dengan satu tangan, menyerang berarti menyimpan senternya dulu.
func _tangan_penuh() -> bool:
	if putus == 0 or not light_on or not armed:
		return false
	_ganti(weapon)
	return true


func _isi_ulang() -> void:
	if weapon == 0 or not armed or bawa or _isi_t > 0.0 or ammo[weapon] >= Senjata.MAG[weapon] or reserve[weapon] <= 0:
		return
	if _tangan_penuh():
		return
	_isi_t = Senjata.ISI[weapon]
	_vm.isi()
	Sfx.play("reload")


func _sinar(dari: Vector3, ke: Vector3, mask: int, area: bool, badan := true, kecuali: Array[RID] = _abaikan) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(dari, ke, mask, kecuali)
	q.collide_with_areas = area
	q.collide_with_bodies = badan
	q.hit_from_inside = area and not badan
	return get_world_3d().direct_space_state.intersect_ray(q)


func _tembak() -> void:
	if bawa:
		Game.inst.send_use("taruh")
		_jeda = 0.4
		return
	if _isi_t > 0.0 or _jeda > 0.0 or not armed or not owned[weapon] or hiding >= 0 or _tangan_penuh():
		return
	if weapon > 0:
		if ammo[weapon] <= 0:
			_jeda = 0.25
			Sfx.play("click")
			_isi_ulang()
			return
		ammo[weapon] -= 1
	_jeda = Senjata.JEDA[weapon]
	var dari := eye()
	var arah := aim()
	var kena: Array[Dictionary] = []
	match weapon:
		0:
			var r := _tebas(dari, arah)
			if not r.is_empty():
				kena.append(r)
		1: kena.append(_sinar(dari, dari + _sebar(arah, 0.003 + velocity.length() * 0.003) * JARAK[1], MASK_TEMBAK, true))
		2:
			for i in 8:
				kena.append(_sinar(dari, dari + _sebar(arah, 0.055) * JARAK[2], MASK_TEMBAK, true))
	var hits := []
	for r in kena:
		if r.is_empty() or not is_instance_valid(r.collider):
			continue
		var c: Object = r.collider
		if c is RigidBody3D:
			Game.inst.gore.hit_gib(c, r.position, arah)
		elif c is Area3D:
			hits.append([c.get_meta("tipe", ""), c.get_meta("id", 0), c.get_meta("part", 0), r.position, r.normal])
		else:
			hits.append(["w", 0, 0, r.position, r.normal])

	_vm.tembak()
	if weapon > 0 or kena.is_empty():    # kapak yang kena apa pun cukup berbunyi benturannya
		Sfx.play(["swing", "pistol", "shotgun"][weapon])
	_rekoil += [0.0, 0.022, 0.06][weapon]
	_miring += [0.0, 0.0, 0.012][weapon]
	Game.inst.send_shot(weapon, dari, arah, hits)


static func _sebar(arah: Vector3, r: float) -> Vector3:
	var b := Basis.looking_at(arah, Vector3.UP if absf(arah.y) < 0.99 else Vector3.RIGHT)
	var p := Vector2.from_angle(randf() * TAU) * r * sqrt(randf())
	return (arah + b.x * p.x + b.y * p.y).normalized()


## Kipas ray. Yang tepat di titik bidik menang; kalau meleset, daging terdekat; terakhir dinding di titik bidik.
func _tebas(dari: Vector3, arah: Vector3) -> Dictionary:
	var b := Basis.looking_at(arah, Vector3.UP if absf(arah.y) < 0.99 else Vector3.RIGHT)
	var daging := {}
	var dinding := {}
	for sudut: Vector2 in [Vector2.ZERO, Vector2(8, 0), Vector2(-8, 0), Vector2(0, -9), Vector2(16, 2), Vector2(-16, -2), Vector2(24, 4), Vector2(-24, -4), Vector2(9, -14), Vector2(-9, -18)]:
		var d := b * Basis.from_euler(Vector3(deg_to_rad(sudut.y), deg_to_rad(sudut.x), 0)) * Vector3.FORWARD
		var r := _sinar(dari, dari + d * JARAK[0], MASK_TEMBAK, true)
		if r.is_empty():
			continue
		if not (r.collider is Area3D or r.collider is RigidBody3D):
			if sudut == Vector2.ZERO:
				dinding = r
			continue
		if sudut == Vector2.ZERO:
			return r
		if daging.is_empty() or dari.distance_squared_to(r.position) < dari.distance_squared_to(daging.position):
			daging = r
	return dinding if daging.is_empty() else daging


## Untuk tes otomatis: arahkan bidikan ke `at` lalu tembak lewat jalur yang sama dengan pemain.
func bot_shoot(at: Vector3) -> void:
	if not mine or dead or at.distance_squared_to(eye()) < 0.01:
		return
	_rekoil = 0.0
	_cam.transform = Transform3D.IDENTITY
	var d := (at - eye()).normalized()
	yaw = atan2(-d.x, -d.z)
	pitch = asin(d.y)
	_arahkan()
	_tembak()


# ------------------------------------------------------------------ interaksi

func _interaksi(dt: float) -> void:
	var hud: Hud = Game.inst.hud
	if hud == null:
		return
	var act := "" if _sibuk() else ("keluar_lemari" if hiding >= 0 else _cari_act())
	var teks := "Keluar" if act == "keluar_lemari" else ("" if act == "" else Game.inst.prompt(act))
	hud.set_prompt(teks)
	if act != _tahan_act or not Input.is_action_pressed("pakai") or _kunci or teks == "":
		_tahan = 0.0
	_tahan_act = act
	if teks != "" and not _kunci:
		var lama := Game.inst.hold_time(act)
		if lama <= 0.0:
			if Input.is_action_just_pressed("pakai"):
				Game.inst.send_use(act)
		elif Input.is_action_pressed("pakai"):
			_tahan += dt / lama
			if _tahan >= 1.0:
				_tahan = 0.0
				_kunci = true
				Game.inst.send_use(act)
	hud.hold = _tahan
	Game.inst.level.tarik = [act, _tahan]


## Area interaksi yang ditatap. Daun pintu adalah dinding yang areanya menempel di permukaannya,
## jadi area boleh sedikit di belakang dinding, tapi tidak setebal tembok (0,16).
func _cari_act() -> String:
	var dari := eye()
	var ke := dari + aim() * JANGKAU
	var tembok := _sinar(dari, ke, 1, false)
	var batas := JANGKAU if tembok.is_empty() else dari.distance_to(tembok.position) + 0.1
	var kecuali: Array[RID] = _abaikan.duplicate()
	for _i in 4:
		var r := _sinar(dari, ke, 16, true, false, kecuali)
		if r.is_empty() or dari.distance_to(r.position) > batas:
			return ""
		var act: String = r.collider.get_meta("act", "")
		if act != "" and Game.inst.prompt(act) != "":
			return act
		kecuali.append(r.rid)
	return ""


# ------------------------------------------------------------------ jaringan

func _kirim(dt: float) -> void:
	_kirim_t += dt
	if _kirim_t < 0.05:
		return
	_kirim_t = fmod(_kirim_t, 0.05)
	var tanda := int(light_on) | int(low_ammo) << 1 | int(crouching) << 2 | int(armed and owned[weapon]) << 3 | int(bawa) << 4
	var s := PackedFloat32Array([global_position.x, global_position.y, global_position.z, yaw, pitch, velocity.x, velocity.z, tanda, weapon, hiding])
	for id in multiplayer.get_peers():
		if id == 1 or Game.inst.players.has(id):
			_state.rpc_id(id, s)


@rpc("any_peer", "unreliable_ordered")
func _state(s: PackedFloat32Array) -> void:
	if mine or dead or multiplayer.get_remote_sender_id() != pid or s.size() != 10:
		return
	for f in s:
		if not is_finite(f):
			return
	var pos := Vector3(s[0], s[1], s[2])
	var lemari := int(s[9])
	if _basi > 0.0 and (lemari != hiding or pos.distance_to(global_position) > 6.0):
		return
	if lemari < 0:
		unhide()
	elif lemari != hiding:
		unhide()
		hide_in(lemari)
	_basi = 0.0
	_net_umur = 0.0
	_net_pos = pos
	_net_yaw = s[3]
	_net_pitch = clampf(s[4], -1.5, 1.5)
	_net_vel = Vector3(s[5], 0, s[6]).limit_length(LARI)
	var tanda := int(s[7])
	light_on = tanda & 1
	low_ammo = tanda & 2
	crouching = tanda & 4
	armed = tanda & 8
	weapon = clampi(int(s[8]), 0, 2)


func _pindah() -> void:
	_net_pos = global_position
	_net_vel = Vector3.ZERO
	_net_yaw = yaw
	_net_pitch = pitch
	_pos_akhir = global_position
	_basi = 1.5


func _ikuti(dt: float) -> void:
	_basi -= dt
	_net_umur += dt
	# Game memindahkan pemain dengan menulis global_position; state lama yang masih di jalan tidak boleh menariknya balik.
	if not global_position.is_equal_approx(_pos_akhir):
		_pindah()
	velocity = _net_vel if _net_umur < 0.4 else Vector3.ZERO
	var tuju := _net_pos + velocity * minf(_net_umur, 0.12)
	var k := 1.0 - exp(-dt * 14.0)
	global_position = tuju if global_position.distance_squared_to(tuju) > 9.0 else global_position.lerp(tuju, k)
	_pos_akhir = global_position
	yaw = lerp_angle(yaw, _net_yaw, k)
	pitch = lerpf(pitch, _net_pitch, k)


func _badan(laju: float, dt: float) -> void:
	_aksi_t -= dt
	body.speed = laju
	if _aksi_t > 0.0:
		body.anim = Body.A.ATTACK if weapon == 0 else Body.A.AIM
	elif bawa or (armed and weapon > 0 and laju < 3.8):
		body.anim = Body.A.AIM
	else:
		body.anim = Body.A.WALK if laju > 0.3 else Body.A.IDLE
	body.look_target = _kepala.global_position + aim() * 5.0
	body.crouch = lerpf(body.crouch, 1.0 if crouching else 0.0, 1.0 - exp(-dt * 11.0))
	body.animate(dt)
	_label.position.y = 2.0 - body.crouch * (MATA - MATA_RENDAH)
	_isi_tangan(3 if bawa else (weapon if armed and not (putus > 0 and light_on) else -1))
	_isi_senter(light_on and not bawa and not (armed and weapon == 2 and putus == 0))
	kedip -= dt
	_lampu.visible = light_on and not _tersendat() and body.visible    # padam juga waktu matanya dipinjam jumpscare
	_lampu.light_energy = 5.0


# ------------------------------------------------------------------ kamera saat terbaring

func _penonton(dt: float) -> void:
	var pusat := _mayat + Vector3(0, 0.5, 0)
	var arah := Basis.from_euler(Vector3(-0.62, yaw, 0))
	var ke := pusat + arah.z * 2.3
	var r := _sinar(pusat, ke, 1, false)
	if not r.is_empty():
		ke = r.position - arah.z * 0.15
	var k := 1.0 - exp(-dt * 7.0)
	_lampu.visible = _tarik_t <= 0.0 and punya_senter    # senternya jatuh di dekat badan
	_lampu.light_energy = 2.2
	_lampu.global_transform = _cam.global_transform
	_cam.global_transform = Transform3D(Basis(_cam.global_basis.get_rotation_quaternion().slerp(arah.get_rotation_quaternion(), k)), _cam.global_position.lerp(ke, k))
