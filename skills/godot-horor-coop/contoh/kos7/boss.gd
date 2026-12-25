class_name Boss
extends Node3D
## "Ibu": gumpalan daging di tengah arena. Empat tali menghidupinya; setelah putus semua, jantungnya bisa dibuka.

signal cords_cut
signal died

const R := 3.0          # jarak terdekat makhluk lain ke pusat badan
const TINGGI := 4.2     # plafon sarang
const PUSAT := Vector3(0, 1.7, 0)
const JANTUNG := Vector3(-0.86, 1.55, 2.4)
const SUDUT: Array[Vector3] = [Vector3(-5.4, 0, -5.4), Vector3(5.4, 0, -5.4), Vector3(5.4, 0, 5.4), Vector3(-5.4, 0, 5.4)]
const HP_TALI := 220.0
const HP_JANTUNG := 900.0
const TANDA := 1.2
const DAGING := Color(0.45, 0.13, 0.12)
const PUCAT := Color(0.62, 0.4, 0.34)
const LEBAM := Color(0.24, 0.06, 0.09)

const SHADER := "shader_type spatial;
uniform sampler2D tex : source_color, filter_nearest_mipmap, repeat_enable, hint_default_white;
uniform float amp = 0.05;
uniform float beat = 0.0;
uniform float glow = 0.0;
uniform vec3 pusat = vec3(0.0);
void vertex() {
	vec3 d = VERTEX - pusat;
	float l = max(length(d), 0.01);
	float w = 1.0 - smoothstep(1.5, 4.5, l);
	VERTEX += d / l * (sin(TIME * 1.7 + dot(VERTEX, vec3(1.3, 0.9, 1.7))) * amp + beat * 0.08) * w;
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = c * texture(tex, UV).rgb;
	ROUGHNESS = 0.5;
	SPECULAR = 0.45;
	EMISSION = c * glow;
}"

var awake := false
var dead := false
var open := false
var cords: Array[float] = [1.0, 1.0, 1.0, 1.0]   # sisa HP 0..1
var heart := 1.0

var _srv := false
var _mul := 1.0
var _n := 1
var _acc := 0.0
var _hit_t := 3.0
var _call_t := 8.0
var _scream_t := 12.0
var _strikes: Array[Dictionary] = []
var _baru := true

var _areas := {}
var _solid: StaticBody3D
var _root: Node3D
var _skin: ShaderMaterial
var _heart_mat: ShaderMaterial
var _heart: Node3D
var _light: OmniLight3D
var _petals: Array[Node3D] = []
var _whole: Array[Node3D] = []
var _stumps: Array[Node3D] = []
var _eyes: Array[Node3D] = []
var _people: Array[Body] = []
var _beat_t := 0.0
var _beat := 0.0
var _open_k := 0.0
var _lid := 0.12


func setup(n_players: int) -> void:
	_srv = multiplayer.is_server()
	_n = n_players
	_mul = 1.0 + 0.5 * (n_players - 1)
	_solid = StaticBody3D.new()
	_solid.collision_layer = 2
	_solid.collision_mask = 0
	add_child(_solid)
	_solid.add_child(_shape(_cyl_shape(2.2, 3.6), Vector3(0, 1.8, 0)))
	for i in 4:
		_solid.add_child(_shape(_cyl_shape(0.22, TINGGI), SUDUT[i] + Vector3(0, TINGGI * 0.5, 0)))
	_area("kulit", [
		_shape(_ball(2.3), PUSAT), _shape(_ball(1.15), Vector3(1.5, 0.9, 1.2)), _shape(_ball(1.15), Vector3(-1.7, 0.9, -1.0)),
		_shape(_ball(1.2), Vector3(0.4, 3.1, -0.4)),
	])
	for i in 4:
		_area("tali%d" % i, [_shape(_cyl_shape(0.5, TINGGI), SUDUT[i] + Vector3(0, TINGGI * 0.5, 0))])
	_area("jantung", [_shape(_ball(0.62), JANTUNG + Vector3(-0.06, 0, 0.2))])
	_areas.jantung.collision_layer = 0
	if not Net.dedicated:
		_build()


func _area(part: String, shapes: Array) -> void:
	var a := Area3D.new()
	a.collision_layer = 8
	a.collision_mask = 0
	a.set_meta("tipe", "b")
	a.set_meta("id", part)
	a.set_meta("part", 0)
	for s: CollisionShape3D in shapes:
		a.add_child(s)
	add_child(a)
	_areas[part] = a


static func _shape(s: Shape3D, at: Vector3) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	c.shape = s
	c.position = at
	return c


static func _ball(r: float) -> SphereShape3D:
	var s := SphereShape3D.new()
	s.radius = r
	return s


static func _cyl_shape(r: float, h: float) -> CylinderShape3D:
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = h
	return s


# ------------------------------------------------------------------ rupa

static func _mat(shader: Shader, amp: float, pusat: Vector3) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("amp", amp)
	m.set_shader_parameter("pusat", pusat)
	m.set_shader_parameter("tex", MB.mat("basah").albedo_texture)
	return m


func _build() -> void:
	var sh := Shader.new()
	sh.code = SHADER
	_skin = _mat(sh, 0.06, PUSAT)
	_heart_mat = _mat(sh, 0.02, Vector3.ZERO)
	var r := RandomNumberGenerator.new()
	r.seed = 62
	_root = Node3D.new()
	add_child(_root)

	var m := MB.new(62)
	m.blob(Transform3D(Basis(), PUSAT), Vector3(2.3, 1.85, 2.3), DAGING, 0.16, 3)
	m.blob(Transform3D(Basis(), Vector3(0.4, 3.1, -0.4)), Vector3(1.25, 1.1, 1.2), LEBAM, 0.2, 2)
	for i in 13:
		var a := TAU * i / 13.0 + r.randf() * 0.3
		var d := Vector3(cos(a), 0, sin(a))
		if d.dot(_flat(JANTUNG).normalized()) > 0.86:
			continue
		var s := r.randf_range(0.55, 1.05)
		m.blob(Transform3D(Basis(Vector3.UP, a), d * r.randf_range(1.75, 2.1) + Vector3(0, r.randf_range(0.4, 2.6), 0)), Vector3(s, s * r.randf_range(0.7, 1.2), s), [DAGING, PUCAT, LEBAM][i % 3], 0.24, 2)
	# selang ke plafon dan akar ke lantai
	for i in 16:
		var a := TAU * i / 16.0 + r.randf() * 0.3
		var d := Vector3(cos(a), 0, sin(a))
		var far := r.randf_range(2.4, 5.6)
		m.tube(PackedVector3Array([d * 0.9 + Vector3(0, 3.0, 0), d * lerpf(1.2, far, 0.4) + Vector3(0, 3.35, 0), d * lerpf(1.2, far, 0.8) + Vector3(0, 3.8, 0), d * far + Vector3(0, TINGGI + 0.1, 0)]),
			PackedFloat32Array([0.24, 0.13, 0.1, 0.2]), 6, [LEBAM, DAGING, PUCAT][i % 3])
	for i in 14:
		var a := TAU * (i + 0.5) / 14.0 + r.randf() * 0.25
		var d := Vector3(cos(a), 0, sin(a))
		var far := r.randf_range(2.9, 4.3)
		var side := d.cross(Vector3.UP) * r.randf_range(-0.5, 0.5)
		m.tube(PackedVector3Array([d * 1.5 + Vector3(0, 0.7, 0), d * 2.2 + side * 0.4 + Vector3(0, 0.22, 0), d * lerpf(2.2, far, 0.6) + side + Vector3(0, 0.07, 0), d * far + side * 1.4 + Vector3(0, 0.0, 0)]),
			PackedFloat32Array([0.32, 0.2, 0.1, 0.03]), 6, [DAGING, LEBAM][i % 2])
	# lengan-lengan yang menggapai keluar
	for i in 11:
		var a := TAU * i / 11.0 + 0.2
		var d := Vector3(cos(a), 0, sin(a))
		if d.dot(_flat(JANTUNG).normalized()) > 0.8:
			continue
		var y := r.randf_range(0.8, 2.7)
		_arm(m, d * 1.95 + Vector3(0, y, 0), (d + Vector3(r.randf_range(-0.5, 0.5), r.randf_range(-0.5, 0.7), r.randf_range(-0.5, 0.5))).normalized(), r)
	m.node(_root, _skin)

	# orang-orang yang setengah tertelan: kakinya di dalam gumpalan, kepala dan tangannya di luar
	var arah: Array[Vector3] = [Vector3(1, 0.25, 0.35), Vector3(-1, 0.45, 0.15), Vector3(0.75, 0.75, -0.6), Vector3(-0.5, 0.1, -1), Vector3(0.55, -0.05, 0.95), Vector3(-0.75, 0.95, 0.5)]
	for i in arah.size():
		var b := Body.new()
		_root.add_child(b)
		var g := ["pendek", "panjang", "botak", "kuncir"]
		b.build({"t": "orang", "seed": 900 + i, "kulit": PUCAT.lerp(DAGING, r.randf() * 0.5), "baju": LEBAM, "celana": LEBAM, "rambut": Color(0.05, 0.03, 0.03), "gaya": g[i % 4], "jaket": false})
		b.set_hit_owner("b", "kulit")
		b.anim = [Body.A.TALK, Body.A.AIM, Body.A.COWER][i % 3]
		var up := arah[i].normalized()
		var side := up.cross(Vector3.UP).normalized()
		b.transform = Transform3D(Basis(side, up, side.cross(up)), PUSAT + up * 1.45)
		_people.append(b)

	for i in 9:
		var a := r.randf() * TAU
		var d := Vector3(cos(a), r.randf_range(-0.2, 0.9), sin(a)).normalized()
		var s := r.randf_range(0.14, 0.34)
		var e := Node3D.new()
		e.position = PUSAT + d * Vector3(2.3, 1.85, 2.3)
		_root.add_child(e)
		var em := MB.new(i)
		em.blob(Transform3D.IDENTITY, Vector3.ONE * s, Color(0.85, 0.8, 0.68), 0.02, 2)
		em.blob(Transform3D(Basis(), Vector3(0, 0, -s * 0.62)), Vector3(0.55, 0.55, 0.45) * s, Color(0.5, 0.12, 0.06), 0.02, 1)
		em.blob(Transform3D(Basis(), Vector3(0, 0, -s * 0.86)), Vector3(0.28, 0.34, 0.24) * s, Color(0.02, 0.0, 0.0), 0.0, 1)
		em.node(e, MB.mat("basah"))
		_eyes.append(e)

	_build_heart()
	for i in 4:
		_build_cord(i, r)


func _arm(m: MB, at: Vector3, d: Vector3, r: RandomNumberGenerator) -> void:
	var elbow := at + d * 0.5
	var turn := (d + Vector3(r.randf_range(-0.7, 0.7), r.randf_range(-0.9, 0.5), r.randf_range(-0.7, 0.7))).normalized()
	var wrist := elbow + turn * 0.4
	m.tube(PackedVector3Array([at, elbow, wrist]), PackedFloat32Array([0.09, 0.06, 0.04]), 6, PUCAT)
	var side := turn.cross(Vector3.UP).normalized()
	for f in 4:
		var s := side * (f - 1.5) * 0.028
		m.tube(PackedVector3Array([wrist + s, wrist + turn * 0.1 + s * 1.6, wrist + turn * 0.17 + s * 2.0 + Vector3(0, -0.05, 0)]), PackedFloat32Array([0.02, 0.014, 0.006]), 4, PUCAT)


func _build_heart() -> void:
	var out := _flat(JANTUNG).normalized()
	_heart = Node3D.new()
	_heart.position = JANTUNG
	_root.add_child(_heart)
	var m := MB.new(7)
	var c := Color(0.9, 0.2, 0.1)
	m.blob(Transform3D(Basis(Vector3.FORWARD, 0.35), Vector3.ZERO), Vector3(0.42, 0.55, 0.4), c, 0.14, 2)
	m.blob(Transform3D(Basis(), Vector3(0.16, 0.34, 0)), Vector3(0.24, 0.2, 0.24), c.darkened(0.2), 0.1, 1)
	for i in 5:
		var a := TAU * i / 5.0
		var d := Vector3(cos(a), sin(a), 0)
		m.tube(PackedVector3Array([d * 0.3, d * 0.62 + out * 0.1, d * 0.9 - out * 0.5]), PackedFloat32Array([0.09, 0.07, 0.1]), 6, Color(0.55, 0.08, 0.1))
	m.node(_heart, _heart_mat)
	_light = OmniLight3D.new()
	_light.light_color = Color(1, 0.22, 0.1)
	_light.light_energy = 0.0
	_light.omni_range = 9.0
	_light.position = out * 0.7
	_heart.add_child(_light)
	# kelopak daging yang menutup jantung
	var face := Basis.looking_at(-out)   # +Z lokal = keluar
	for i in 5:
		var arm := Node3D.new()
		arm.transform = Transform3D(face * Basis(Vector3.BACK, TAU * i / 5.0), JANTUNG - out * 0.1)
		_root.add_child(arm)
		var hinge := Node3D.new()
		hinge.position = Vector3(0, 0.78, 0)
		arm.add_child(hinge)
		var p := MB.new(70 + i)
		p.blob(Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, -0.42, 0.42)), Vector3(0.48, 0.62, 0.17), [DAGING, LEBAM, PUCAT][i % 3], 0.16, 2)
		p.node(hinge, MB.mat("basah"))
		_petals.append(hinge)


func _build_cord(i: int, r: RandomNumberGenerator) -> void:
	var at := SUDUT[i]
	var in_ := -at.normalized()
	var whole := Node3D.new()
	var stump := Node3D.new()
	_root.add_child(whole)
	_root.add_child(stump)
	stump.visible = false
	var m := MB.new(300 + i)
	var glow := MB.new(400 + i)
	var pts := PackedVector3Array()
	var rad := PackedFloat32Array()
	for k in 9:
		var y := TINGGI * k / 8.0
		pts.append(at + Vector3(sin(k * 1.1 + i) * 0.09, y, cos(k * 0.9 + i) * 0.09))
		rad.append(0.3 + 0.09 * sin(k * 2.1 + i) + (0.16 if k in [0, 8] else 0.0))
	m.tube(pts, rad, 8, DAGING)
	for k in 3:
		var a := TAU * k / 3.0 + i
		var twist := PackedVector3Array()
		var tebal := PackedFloat32Array()
		for j in 8:
			twist.append(at + Vector3(cos(a + j * 0.7) * 0.34, TINGGI * j / 7.0, sin(a + j * 0.7) * 0.34))
			tebal.append(0.055)
		m.tube(twist, tebal, 5, [LEBAM, PUCAT, LEBAM][k])
	# urat di plafon menuju badan
	m.tube(PackedVector3Array([at + Vector3(0, 4.1, 0), at + in_ * 2.0 + Vector3(0, 3.75, 0), at + in_ * 4.5 + Vector3(0, 3.7, 0), in_ * -0.9 + Vector3(0, 3.3, 0)]), PackedFloat32Array([0.3, 0.17, 0.15, 0.3]), 7, DAGING)
	for k in 5:
		var a := r.randf() * TAU
		glow.blob(Transform3D(Basis(), at + Vector3(cos(a) * 0.3, 0.7 + k * 0.55, sin(a) * 0.3)), Vector3.ONE * r.randf_range(0.08, 0.15), Color(0.95, 0.62, 0.2), 0.12, 1)
	m.node(whole, MB.mat("basah"))
	glow.node(whole, MB.mat("nyala"))
	var l := OmniLight3D.new()
	l.name = "Lampu"
	l.light_color = Color(1, 0.6, 0.22)
	l.light_energy = 0.9
	l.omni_range = 4.0
	l.position = at + in_ * 0.7 + Vector3(0, 1.8, 0)
	whole.add_child(l)
	var s := MB.new(500 + i)
	s.tube(PackedVector3Array([at, at + Vector3(0.05, 0.35, 0), at + in_ * 0.2 + Vector3(0, 0.62, 0)]), PackedFloat32Array([0.45, 0.32, 0.2]), 8, DAGING)
	s.blob(Transform3D(Basis(), at + in_ * 0.2 + Vector3(0, 0.62, 0)), Vector3(0.2, 0.09, 0.2), Color(0.75, 0.7, 0.58), 0.2, 1)
	s.tube(PackedVector3Array([at + Vector3(0, 4.2, 0), at + Vector3(0.1, 3.7, 0.05), at + Vector3(-0.04, 3.2, 0.1)]), PackedFloat32Array([0.42, 0.24, 0.05]), 7, LEBAM)
	s.node(stump, MB.mat("basah"))
	_whole.append(whole)
	_stumps.append(stump)


func _process(dt: float) -> void:
	if dead or _solid == null:
		return
	if _srv and awake:
		_acc += dt
		if not Net.dedicated or _acc >= 0.033:
			_think(_acc)
			_acc = 0.0
	if not Net.dedicated and not dead:
		_show(dt)


func _show(dt: float) -> void:
	_beat_t -= dt
	_beat = maxf(0.0, _beat - dt * 3.2)
	if _beat_t <= 0.0:
		_beat_t = lerpf(0.55, 1.05, heart) if open else (1.3 if awake else 2.4)
		_beat = 1.0
		if awake:
			Sfx.play("jantung", position + JANTUNG, 2.0 if open else -5.0)
	_skin.set_shader_parameter("beat", _beat)
	_heart_mat.set_shader_parameter("beat", _beat * 0.7)
	_open_k = move_toward(_open_k, 1.0 if open else 0.0, dt * 0.8)
	_heart_mat.set_shader_parameter("glow", (0.8 + 1.6 * _beat) * _open_k)
	_light.light_energy = _open_k * (1.6 + 2.6 * _beat)
	for i in _petals.size():
		_petals[i].rotation.x = -ease(_open_k, 0.4) * 2.0 + sin(_beat_t * 3.0 + i) * 0.03
	_heart.scale = Vector3.ONE * (1.0 + 0.1 * _beat)
	for i in 4:
		if cords[i] > 0.0:
			(_whole[i].get_node("Lampu") as OmniLight3D).light_energy = 0.35 + 0.35 * cords[i] + 0.5 * _beat
	_lid = move_toward(_lid, 1.0 if awake else 0.12, dt * 0.7)
	var near: Player = null
	var nd := 20.0
	for p: Player in Game.inst.living():
		var d := p.global_position.distance_to(position)
		if d < nd:
			nd = d
			near = p
	for e in _eyes:
		if near and awake:
			var b := Basis.looking_at(near.eye() - e.global_position)
			e.quaternion = e.quaternion.slerp(b.get_rotation_quaternion(), minf(1.0, dt * 3.0))
		e.scale = Vector3(1.0, _lid, 1.0)
	for i in _people.size():
		_people[i].look_target = null
		if near and awake and i % 2 == 0:
			_people[i].look_target = near.eye()
		_people[i].animate(dt)


# ------------------------------------------------------------------ server

func _think(dt: float) -> void:
	for s: Dictionary in _strikes.duplicate():
		s.t -= dt
		if s.t <= 0.0:
			_strikes.erase(s)
			_stab(s.p)
	if Game.inst.safe:
		return
	_hit_t -= dt
	_call_t -= dt
	_scream_t -= dt
	var near := Game.inst.living().filter(func(p: Player) -> bool: return p.global_position.distance_to(position) < 13.0)
	if _hit_t <= 0.0 and not near.is_empty():
		_hit_t = randf_range(2.4, 3.6) if open else randf_range(4.0, 6.0)
		var p: Player = near.pick_random()
		_aim_at(p.global_position)
		if open:
			_aim_at(p.global_position + Vector3(randf_range(1.6, 2.8), 0, 0).rotated(Vector3.UP, randf() * TAU))
	if _call_t <= 0.0:
		_call_t = randf_range(7.0, 10.0) if open else randf_range(11.0, 15.0)
		if Game.inst.enemies.size() < 4 + _n:
			var at := position + Vector3(R + 0.5, 0, 0).rotated(Vector3.UP, randf() * TAU)
			Game.inst.spawn_enemy("rayap" if randf() < 0.6 else "daging", at)
			Game.inst.fx_all("burst", [at + Vector3(0, 0.3, 0), Vector3.UP, 24, Gore.MERAH])
	if _scream_t <= 0.0:
		_scream_t = randf_range(9.0, 13.0) if open else randf_range(14.0, 22.0)
		Game.inst.sfx_all("ibu", position + PUSAT, 5.0)


func _aim_at(at: Vector3) -> void:
	at.y = 0.0
	_strikes.append({"p": at, "t": TANDA})
	_mark.rpc(at)


func _stab(at: Vector3) -> void:
	for p in Game.inst.living():
		var d := Enemy._flat(p.global_position - at)
		if d.length() < 1.5:
			Game.inst.damage_player(p.pid, 30.0, 0, d.normalized() if d.length() > 0.05 else Vector3.DOWN, "ibu")
	var r := Game.inst.ratri
	if not (r.dead or r.down or r.invul) and Enemy._flat(r.global_position - at).length() < 1.5:
		Game.inst.damage_ratri(30.0, 0, Vector3.DOWN, 0)


func hit(part: String, dmg: float, _pos: Vector3) -> void:
	if dead or not awake:
		return
	if part == "jantung" and open:
		heart = maxf(0.0, heart - dmg / (HP_JANTUNG * _mul))
		if heart <= 0.0:
			_die.rpc()
			died.emit()
	elif part.begins_with("tali"):
		var i := int(part.trim_prefix("tali"))
		if i < 0 or i > 3 or cords[i] <= 0.0:
			return
		cords[i] = maxf(0.0, cords[i] - dmg / (HP_TALI * _mul))
		if cords[i] <= 0.0:
			_cut.rpc(i, true)
			if cords.max() <= 0.0:
				cords_cut.emit()


func open_heart() -> void:
	_open.rpc()


# ------------------------------------------------------------------ efek di semua client

@rpc("authority", "call_local", "reliable")
func _cut(i: int, loud: bool) -> void:
	cords[i] = 0.0
	_areas["tali%d" % i].collision_layer = 0
	(_solid.get_child(i + 1) as CollisionShape3D).set_deferred("disabled", true)
	if Net.dedicated:
		return
	_whole[i].visible = false
	_stumps[i].visible = true
	if not loud:
		return
	var g := Game.inst.gore
	var at := position + SUDUT[i]
	for y: float in [0.8, 1.8, 2.9]:
		g.chunks(at + Vector3(0, y, 0), -SUDUT[i].normalized(), 7, Gore.MERAH)
		g.burst(at + Vector3(0, y, 0), -SUDUT[i].normalized(), 40, Gore.MERAH)
	g.pool(at - SUDUT[i].normalized() * 0.5, 2.0, Gore.MERAH)
	for y: float in [0.65, 3.2]:
		var n := Node3D.new()
		n.position = SUDUT[i] + Vector3(0, y, 0)
		_root.add_child(n)
		g.fountain(n, Gore.MERAH, 7.0)
	Sfx.play("putus", at + Vector3.UP, 6.0)
	Sfx.play("ibu", position + PUSAT, 4.0)


@rpc("authority", "call_local", "reliable")
func _open() -> void:
	open = true
	_areas.jantung.collision_layer = 8
	if not Net.dedicated:
		Game.inst.gore.burst(position + JANTUNG, _flat(JANTUNG).normalized(), 60, Gore.MERAH)
		Sfx.play("hancur", position + JANTUNG, 3.0)


@rpc("authority", "call_local", "reliable")
func _mark(at: Vector3) -> void:
	if Net.dedicated or dead:
		return
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.9, 0.04, 0.02, 0.0)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.36
	tm.outer_radius = 1.5
	tm.rings = 28
	tm.ring_segments = 4
	ring.mesh = tm
	ring.material_override = m
	ring.position = at - position + Vector3(0, 0.03, 0)
	ring.scale.y = 0.15
	add_child(ring)
	var disc := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 1.4
	dm.bottom_radius = 1.4
	dm.height = 0.02
	dm.radial_segments = 20
	disc.mesh = dm
	disc.material_override = m
	disc.scale = Vector3(0.05, 1, 0.05)
	ring.add_child(disc)
	var t := create_tween()
	t.tween_property(m, "albedo_color:a", 0.45, 0.25)
	t.parallel().tween_property(disc, "scale", Vector3.ONE, TANDA - 0.1)
	t.tween_callback(_spear.bind(at))
	t.tween_interval(0.12)
	t.tween_callback(ring.queue_free)


## Tentakel dari plafon menghunjam titik `at`.
func _spear(at: Vector3) -> void:
	if dead:
		return
	var m := MB.new(int(at.x * 10.0))
	var pts := PackedVector3Array()
	var rad := PackedFloat32Array()
	for k in 7:
		pts.append(Vector3(sin(k * 1.3) * 0.12 * k / 3.0, k * 0.75, cos(k * 1.1) * 0.1 * k / 3.0))
		rad.append(0.03 + 0.075 * k)
	m.tube(pts, rad, 7, LEBAM)
	for k in 4:
		m.cyl(Transform3D(Basis(Vector3(1, 0, 0.4 * k - 0.6).normalized(), 2.0 + k), pts[k + 1]), 0.05, 0.0, 0.3, 5, Color(0.75, 0.7, 0.58))
	var n := m.node(self, MB.mat("basah"))
	n.position = at - position + Vector3(0, 4.6, 0)
	var t := create_tween()
	t.tween_property(n, "position:y", -0.15, 0.1)
	t.tween_callback(_slam.bind(at))
	t.tween_interval(0.5)
	t.tween_property(n, "position:y", 4.8, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	t.tween_callback(n.queue_free)


func _slam(at: Vector3) -> void:
	Sfx.play("hantam", at, 4.0)
	Game.inst.gore.burst(at + Vector3(0, 0.1, 0), Vector3.UP, 26, Gore.MERAH)


@rpc("authority", "call_local", "reliable")
func _die() -> void:
	_corpse()
	if Net.dedicated:
		return
	var g := Game.inst.gore
	var c := position + PUSAT
	for i in 10:
		var d := Vector3(0, 0.45, 1).rotated(Vector3.UP, TAU * i / 10.0).normalized()
		g.chunks(c + d * 1.4, d, 8, Gore.MERAH)
		g.burst(c + d * 1.6, d, 40, Gore.MERAH)
		g.pool(_flat(position + d * randf_range(1.5, 4.0)), randf_range(1.6, 3.0), Gore.MERAH)
	Sfx.play("hancur", c, 8.0)
	Sfx.play("ibu", c, 8.0)
	Sfx.play("hantam", c, 6.0)


## Bangkai: gumpalan yang kempis di tempatnya.
func _corpse() -> void:
	dead = true
	heart = 0.0
	_strikes.clear()
	for a: Area3D in _areas.values():
		a.collision_layer = 0
	_solid.collision_layer = 0
	if Net.dedicated:
		return
	for b in _people:
		b.queue_free()
	_people.clear()
	_heart.visible = false
	for p in _petals:
		p.visible = false
	for w in _whole:
		w.visible = false
	for s in _stumps:
		s.visible = true
	_skin.set_shader_parameter("amp", 0.0)
	_skin.set_shader_parameter("beat", 0.0)
	var t := create_tween()
	t.tween_property(_root, "scale", Vector3(1.15, 0.42, 1.15), 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


# ------------------------------------------------------------------ jaringan

func snap() -> PackedFloat32Array:
	return PackedFloat32Array([int(awake), int(open), int(dead), cords[0], cords[1], cords[2], cords[3], heart])


func apply_snap(s: PackedFloat32Array) -> void:
	awake = s[0] > 0.5
	heart = s[7]
	for i in 4:
		if s[3 + i] > 0.0:
			cords[i] = s[3 + i]
	# perubahan besar datang lewat rpc beserta efeknya; snap pertama untuk yang baru masuk
	if not _baru:
		return
	_baru = false
	for i in 4:
		if s[3 + i] <= 0.0 and cords[i] > 0.0:
			_cut(i, false)
	if s[1] > 0.5 and not open:
		open = true
		_open_k = 1.0
		_areas.jantung.collision_layer = 8
	if s[2] > 0.5 and not dead:
		_corpse()
