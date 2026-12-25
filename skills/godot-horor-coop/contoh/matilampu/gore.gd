class_name Gore
extends Node3D
## Darah, potongan tubuh, dan mayat. Murni kosmetik dan lokal di tiap client.

const MERAH := Color(0.45, 0.01, 0.01)
const GELAP := Color(0.09, 0.01, 0.015)
const TERANG := Color(0.85, 0.03, 0.02)

const MAX_NODA := 1500
const MAX_TETES := 400
const MAX_RIGID := 90
const MAX_KABUT := 48
const GRAVITASI := 13.0

const NODA_SHADER := "
shader_type spatial;
render_mode cull_back;
uniform sampler2D tex : filter_nearest_mipmap, repeat_disable;
varying flat vec4 warna;
varying flat float sel;
void vertex() {
	warna = COLOR;
	sel = INSTANCE_CUSTOM.x;
}
void fragment() {
	if (sel > 3.5) {
		vec2 d = UV - 0.5;
		float r = length(d) * 2.0 * (1.0 + 0.22 * sin(atan(d.y, d.x) * 5.0 + sel * 40.0));
		ALPHA = step(r, 0.9);
		ALBEDO = mix(vec3(0.004), warna.rgb, smoothstep(0.3, 0.75, r));
		ROUGHNESS = 1.0;
	} else {
		vec4 t = texture(tex, (UV * 0.98 + 0.01 + vec2(mod(sel, 2.0), floor(sel / 2.0))) * 0.5);
		ALPHA = t.a;
		ALBEDO = warna.rgb * t.r * t.r;
		ROUGHNESS = 0.38;
		SPECULAR = 0.45;
	}
	ALPHA_SCISSOR_THRESHOLD = 0.45;
}
"
const KABUT_SHADER := "
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
varying flat vec4 warna;
varying flat float sel;
void vertex() {
	warna = COLOR;
	sel = INSTANCE_CUSTOM.x;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}
void fragment() {
	vec4 t = texture(tex, (UV + vec2(mod(sel, 2.0), floor(sel / 2.0))) * 0.5, 2.0);
	ALBEDO = warna.rgb;
	ALPHA = t.a * warna.a * (1.0 - smoothstep(0.25, 0.5, length(UV - 0.5)));
	ROUGHNESS = 1.0;
}
"

static var inst: Gore
static var _mesh := {}

var _noda: MultiMesh
var _noda_n := 0                                  # total yang pernah dibuat; indeks = n % MAX_NODA
var _tumbuh: Array[Array] = []                    # [nomor noda, dari:Transform3D, ke:Transform3D, t, lama]
var _tetes: MultiMesh
var _p := PackedVector3Array()
var _asal := PackedVector3Array()                 # titik raycast terakhir
var _v := PackedVector3Array()
var _c := PackedColorArray()                      # a = 0 berarti tidak meninggalkan noda
var _u := PackedFloat32Array()                    # ukuran
var _umur := PackedFloat32Array()
var _kabut: MultiMesh
var _kn := 0
var _kd: Array[Array] = []                        # [indeks, pos, ukuran, warna, t, lama]
var _semprot: Array[Array] = []                   # [node, warna, t, lama]
var _mayat: Array[Array] = []                     # tiap isi = satu kelompok RigidBody3D
var _potong: Array[RigidBody3D] = []
var _tik := 0
var _ray := PhysicsRayQueryParameters3D.new()


func _enter_tree() -> void:
	inst = self


func _exit_tree() -> void:
	if inst == self:
		inst = null


func _ready() -> void:
	set_physics_process(not Net.dedicated)
	if Net.dedicated:
		return
	_ray.collision_mask = 3
	var tex: Texture2D = load("res://assets/tex/darah.png")
	var bidang := QuadMesh.new()
	bidang.material = _shader(NODA_SHADER, tex)
	_noda = _multi(bidang, MAX_NODA, true)
	var tb := MB.new(5)
	tb.blob(Transform3D.IDENTITY, Vector3(0.5, 0.5, 0.5), Color.WHITE, 0.1, 0)
	_tetes = _multi(tb.mesh(MB.mat("basah")), MAX_TETES, false)
	var asap := QuadMesh.new()
	asap.material = _shader(KABUT_SHADER, tex)
	_kabut = _multi(asap, MAX_KABUT, true)
	for i in MAX_KABUT:
		_kabut.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
	_kabut.visible_instance_count = MAX_KABUT


func _shader(kode: String, tex: Texture2D) -> ShaderMaterial:
	var s := Shader.new()
	s.code = kode
	var m := ShaderMaterial.new()
	m.shader = s
	m.set_shader_parameter("tex", tex)
	return m


func _multi(m: Mesh, n: int, custom: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = custom
	mm.mesh = m
	mm.instance_count = n
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Tiga area berjauhan; AABB tetap mencegah engine menghitung ulang tiap noda baru.
	mi.custom_aabb = AABB(Vector3(-50, -30, -50), Vector3(700, 80, 150))
	add_child(mi)
	return mm


# ------------------------------------------------------------------ darah

func burst(pos: Vector3, dir: Vector3, n: int, col: Color) -> void:
	if Net.dedicated or n <= 0:
		return
	for i in clampi(n / 10, 1, 4):
		_puff(pos + _acak() * 0.08, randf_range(0.35, 0.6) * (1.0 + n * 0.008), col, 0.85, 0.32)
	for i in int(n * 1.5):
		# Sebagian besar menyembur keluar searah peluru, sisanya balik ke penembak dan ke atas.
		var arah := dir if randf() < 0.72 else -dir * 0.45
		var v := arah * randf_range(1.5, 9.0) + _acak() * randf_range(0.4, 3.4) + Vector3(0, randf_range(0.0, 2.6), 0)
		_drop(pos + _acak() * 0.05, v, col, randf_range(0.014, 0.028) if randf() < 0.8 else randf_range(0.028, 0.045))


func fountain(node: Node3D, col: Color, dur: float) -> void:
	if Net.dedicated or node == null:
		return
	if _semprot.size() >= 14:
		_semprot.pop_front()
	_semprot.append([node, col, 0.0, dur])


## Genangan: satu bidang utama dan beberapa lidah yang menyusul, semuanya melebar pelan.
func pool(pos: Vector3, size: float, col: Color) -> void:
	if Net.dedicated or not is_inside_tree():
		return
	for i in 1 + int(size * 3.0):
		var off := Vector3.ZERO if i == 0 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * size * 0.42
		var h := _cast(pos + off * 0.3 + Vector3(0, 0.25, 0), pos + off - Vector3(0, 3.0, 0))
		if h.is_empty() or h.normal.y < 0.6:
			continue
		var s := size * (randf_range(1.15, 1.35) if i == 0 else randf_range(0.4, 0.75))
		var xf := _tempel(h.position, h.normal, Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU), s, s * randf_range(0.8, 1.1))
		_grow(_stain(xf.scaled_local(Vector3(0.12, 0.12, 1)), col, 2), xf, randf_range(5.0, 11.0))


func hole(pos: Vector3, normal: Vector3) -> void:
	if Net.dedicated:
		return
	var s := randf_range(0.05, 0.075)
	_stain(_tempel(pos, normal, Vector3.UP, s, s), Color(0.3, 0.29, 0.27), 4.0 + randf() * 0.9)
	_puff(pos + normal * 0.08, 0.35, Color(0.5, 0.48, 0.44), 0.5, 0.55)
	for i in 4:
		_drop(pos + normal * 0.03, normal * randf_range(1.0, 3.5) + _acak() * 1.6, Color(0.42, 0.4, 0.37, 0.0), randf_range(0.01, 0.022))


func _acak() -> Vector3:
	return Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))


func _cast(a: Vector3, b: Vector3) -> Dictionary:
	_ray.from = a
	_ray.to = b
	return get_world_3d().direct_space_state.intersect_ray(_ray)


func _drop(pos: Vector3, vel: Vector3, col: Color, size: float) -> void:
	if _p.size() >= MAX_TETES:
		var i := randi() % MAX_TETES
		_p[i] = pos
		_asal[i] = pos
		_v[i] = vel
		_c[i] = col
		_u[i] = size
		_umur[i] = 0.0
		return
	_p.append(pos)
	_asal.append(pos)
	_v.append(vel)
	_c.append(col)
	_u.append(size)
	_umur.append(0.0)


func _buang(i: int) -> void:
	var z := _p.size() - 1
	_p[i] = _p[z]
	_asal[i] = _asal[z]
	_v[i] = _v[z]
	_c[i] = _c[z]
	_u[i] = _u[z]
	_umur[i] = _umur[z]
	_p.resize(z)
	_asal.resize(z)
	_v.resize(z)
	_c.resize(z)
	_u.resize(z)
	_umur.resize(z)


## Transform bidang yang menempel di permukaan, sumbu X (arah lidah tekstur) mengikuti `along`.
func _tempel(pos: Vector3, n: Vector3, along: Vector3, sx: float, sy: float) -> Transform3D:
	var x := along - n * along.dot(n)
	if x.length_squared() < 0.0004:
		x = n.cross(Vector3.RIGHT if absf(n.x) < 0.8 else Vector3.UP)
	x = x.normalized()
	# Jarak dari permukaan diacak tipis supaya noda bertumpuk tidak berkedip (z-fighting).
	return Transform3D(Basis(x * sx, n.cross(x) * sy, n), pos + n * randf_range(0.004, 0.011))


func _stain(xf: Transform3D, col: Color, sel: float) -> int:
	var i := _noda_n % MAX_NODA
	_noda_n += 1
	_noda.set_instance_transform(i, xf)
	_noda.set_instance_color(i, col.srgb_to_linear())
	_noda.set_instance_custom_data(i, Color(sel, 0, 0, 0))
	_noda.visible_instance_count = mini(_noda_n, MAX_NODA)
	return _noda_n - 1


func _grow(nomor: int, ke: Transform3D, lama: float) -> void:
	if _tumbuh.size() > 60:
		_tumbuh.pop_front()
	_tumbuh.append([nomor, _noda.get_instance_transform(nomor % MAX_NODA), ke, 0.0, lama])


func _hit_wall(i: int, h: Dictionary) -> void:
	var col := _c[i]
	# Pintu bergerak: noda yang menempel di sana akan tertinggal melayang.
	if col.a < 0.5 or h.collider is AnimatableBody3D or h.collider.has_meta("tanpa_noda"):
		return
	var n: Vector3 = h.normal
	var v := _v[i]
	var geser := v - n * v.dot(n)
	var s := _u[i] * randf_range(8.0, 17.0)
	var laju := geser.length()
	if laju > 3.0 and randf() < 0.7:
		_stain(_tempel(h.position, n, geser, s * (1.0 + minf(laju * 0.16, 1.4)), s), col, 1)
	else:
		_stain(_tempel(h.position, n, _acak(), s, s), col, 0 if randf() < 0.7 else 3)
	# Di dinding, tetes besar meleleh turun.
	if absf(n.y) < 0.4 and _u[i] > 0.024 and randf() < 0.6:
		var p := s * randf_range(1.5, 4.5)
		var lebar := s * randf_range(0.22, 0.4)
		var a := _tempel(h.position, n, Vector3.DOWN, s * 0.3, lebar)
		var b := _tempel(h.position + Vector3.DOWN * p * 0.45, n, Vector3.DOWN, p, lebar)
		_grow(_stain(a, col, 2), b, randf_range(1.5, 5.0))


func _puff(pos: Vector3, size: float, col: Color, alpha: float, lama: float) -> void:
	_kd.append([_kn % MAX_KABUT, pos, size, Color(col.srgb_to_linear(), alpha), 0.0, lama])
	_kabut.set_instance_custom_data(_kn % MAX_KABUT, Color([0, 2, 3][randi() % 3], 0, 0, 0))
	_kn += 1
	if _kd.size() > MAX_KABUT:
		_kd.pop_front()


# ------------------------------------------------------------------ potongan

func sever(body: Body, part: int, dir: Vector3, col: Color) -> void:
	if Net.dedicated or body == null or not body.is_inside_tree():
		return
	if part < 1 or part > 5:
		burst(body.part_pos(0), dir, 40, col)
		return
	if not body.claim(part):
		return
	body.blood = col
	var rb := body.piece(part)
	body.set_mask(body.mask | (1 << part), false)
	add_child(rb)
	rb.global_transform = rb.get_meta("xf")
	rb.reset_physics_interpolation()
	rb.linear_velocity = dir * randf_range(2.0, 4.5) + Vector3(0, randf_range(1.8, 3.8), 0) + _acak()
	rb.angular_velocity = _acak() * 11.0
	rb.set_meta("sendi", [])
	rb.set_meta("genang", 0.4)
	_masuk([rb], false)
	var at := rb.global_position
	burst(at, dir, 45 if part != 1 else 60, col)
	burst(at, Vector3.UP, 20 if part != 1 else 40, col)
	chunks(at, dir, 3, col)
	fountain(body.stump(part), col, 5.0)
	fountain(rb.get_meta("cap"), col, 1.6)


func chunks(pos: Vector3, dir: Vector3, n: int, col: Color) -> void:
	if Net.dedicated or not is_inside_tree():
		return
	for i in mini(n, 16):
		var j := randi() % 7
		var rb := RigidBody3D.new()
		rb.collision_layer = 32
		rb.collision_mask = 3
		rb.mass = 0.6
		rb.angular_damp = 3.0
		rb.linear_damp = 0.2
		var mi := MeshInstance3D.new()
		mi.mesh = _gumpal(j, col)
		var s := randf_range(0.75, 1.5)
		mi.scale = Vector3.ONE * s
		rb.add_child(mi)
		var cs := CollisionShape3D.new()
		var bola := SphereShape3D.new()
		bola.radius = 0.035 * s
		cs.shape = bola
		rb.add_child(cs)
		rb.set_meta("col", col)
		rb.set_meta("part", -1)
		rb.set_meta("sendi", [])
		add_child(rb)
		rb.global_position = pos + _acak() * 0.09
		rb.reset_physics_interpolation()
		rb.linear_velocity = dir * randf_range(0.8, 5.0) + _acak() * 2.2 + Vector3(0, randf_range(1.0, 3.8), 0)
		rb.angular_velocity = _acak() * 14.0
		_masuk([rb], false)


## Dipanggil Body.ragdoll: mayat ikut dihitung dalam batas dan bisa ditembaki.
func adopt(rbs: Array[RigidBody3D]) -> void:
	rbs[0].set_meta("genang", 1.2)
	_masuk(rbs, true)


func _masuk(rbs: Array, mayat: bool) -> void:
	for rb: RigidBody3D in rbs:
		rb.set_meta("grup", rbs)
		rb.set_meta("umur", 0.0)
		rb.set_meta("hp", {0: 6, 1: 2, -1: 1}.get(rb.get_meta("part"), 3))
		if not mayat:
			_potong.append(rb)
	if mayat:
		_mayat.append(rbs)
	var n := _potong.size()
	for g in _mayat:
		n += g.size()
	# Remah dibuang lebih dulu; mayat utuh baru dikorbankan kalau remah sudah sedikit.
	while n > MAX_RIGID:
		if _potong.size() > 30 or _mayat.size() < 2:
			_hapus(_potong.pop_front())
			n -= 1
		else:
			var g: Array = _mayat.pop_front()
			n -= g.size()
			for rb: RigidBody3D in g:
				_hapus(rb)


func _hapus(rb: RigidBody3D) -> void:
	if is_instance_valid(rb):
		rb.collision_layer = 0
		rb.queue_free()


func hit_gib(rb: RigidBody3D, pos: Vector3, dir: Vector3) -> void:
	if Net.dedicated or not is_instance_valid(rb) or rb.is_queued_for_deletion() or not rb.has_meta("hp"):
		return
	var col: Color = rb.get_meta("col")
	for o: RigidBody3D in rb.get_meta("grup"):
		if is_instance_valid(o):
			o.freeze = false
			o.sleeping = false
			o.set_meta("umur", 0.8)
	var hp: int = rb.get_meta("hp") - 1
	rb.set_meta("hp", hp)
	burst(pos, dir, 14, col)
	if hp <= 0:
		_hancur(rb, dir, col)
		return
	rb.apply_impulse(dir * rb.mass * 2.6 + Vector3(0, rb.mass * 0.9, 0), pos - rb.global_position)
	Sfx.play("daging%d" % (randi() % 3), pos, -4.0)
	var sendi: Array = rb.get_meta("sendi")
	if not sendi.is_empty() and randf() < (0.3 if rb.get_meta("part") == 0 else 0.6):
		_lepas(sendi.pick_random(), col)
		chunks(pos, dir, 2, col)


## Putus satu sendi mayat dan buka penutup luka di kedua sisinya.
func _lepas(j: PinJoint3D, col: Color) -> void:
	if not is_instance_valid(j) or j.is_queued_for_deletion():
		return
	for n: NodePath in [j.node_a, j.node_b]:
		var rb := j.get_node_or_null(n)
		if rb:
			rb.get_meta("sendi").erase(j)
	var caps: Array = j.get_meta("caps")
	for c: MeshInstance3D in caps:
		if is_instance_valid(c):
			c.visible = true
	fountain(caps[0], col, 1.8)
	burst(j.global_position, Vector3.UP, 16, col)
	j.queue_free()


func _hancur(rb: RigidBody3D, dir: Vector3, col: Color) -> void:
	var part: int = rb.get_meta("part")
	var pos := rb.global_position
	var bentuk := rb.find_child("*", false, false)
	for c in rb.get_children():
		if c is CollisionShape3D:
			bentuk = c
			break
	if bentuk is CollisionShape3D:
		pos = bentuk.global_position
	for j: PinJoint3D in (rb.get_meta("sendi") as Array).duplicate():
		_lepas(j, col)
	_hapus(rb)
	_potong.erase(rb)
	for g in _mayat:
		g.erase(rb)
	if part < 0:
		burst(pos, dir, 10, col)
		return
	burst(pos, dir, 30, col)
	burst(pos, Vector3.UP, 25 if part > 1 else 45, col)
	chunks(pos, dir * 0.6, 4 if part > 1 else (6 if part == 1 else 10), col)
	pool(pos, 0.5 if part > 0 else 1.0, col)
	Sfx.play("hancur", pos)


## Tujuh gumpalan: daging, daging berlemak, usus, tulang, rusuk, sobekan kulit, mata/organ.
static func _gumpal(j: int, col: Color) -> Mesh:
	var key := "%d%s" % [j, col.to_html()]
	if _mesh.has(key):
		return _mesh[key]
	var d := col.lerp(Color(0.5, 0.07, 0.07), 0.55)
	var tulang := Color(0.82, 0.76, 0.62)
	var mb := MB.new(j + 3)
	match j:
		0:
			mb.blob(Transform3D.IDENTITY, Vector3(0.06, 0.04, 0.05), d, 0.7)
		1:
			mb.blob(Transform3D.IDENTITY, Vector3(0.05, 0.045, 0.075), d.darkened(0.2), 0.6)
			mb.blob(Transform3D(Basis.IDENTITY, Vector3(0.02, 0.025, 0.02)), Vector3(0.035, 0.022, 0.04), Color(0.72, 0.55, 0.36), 0.4, 0)
		2:
			var p := PackedVector3Array()
			var q := PackedFloat32Array()
			for i in 12:
				p.append(Vector3(sin(i * 1.1) * 0.05, cos(i * 1.9) * 0.018, (i - 6) * 0.024))
				q.append(0.017 + 0.004 * sin(i * 2.6))
			mb.tube(p, q, 5, d.lerp(Color(0.62, 0.3, 0.28), 0.55))
		3:
			mb.cyl(Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -0.07)), 0.014, 0.013, 0.14, 5, tulang)
			mb.blob(Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.075)), Vector3(0.026, 0.02, 0.018), tulang, 0.2, 0)
			mb.blob(Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.06)), Vector3(0.032, 0.03, 0.035), d, 0.6)
		4:
			for i in 2:
				var x := i * 0.035 - 0.017
				mb.tube(PackedVector3Array([Vector3(x, 0, -0.08), Vector3(x, 0.035, -0.03), Vector3(x, 0.035, 0.03), Vector3(x, 0, 0.08)]), PackedFloat32Array([0.006, 0.009, 0.009, 0.005]), 4, tulang)
			mb.blob(Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0)), Vector3(0.035, 0.014, 0.05), d, 0.6)
		5:
			mb.blob(Transform3D.IDENTITY, Vector3(0.075, 0.014, 0.055), d.lightened(0.12), 0.9)
		_:
			mb.blob(Transform3D.IDENTITY, Vector3(0.045, 0.035, 0.035), d.darkened(0.35), 0.25)
			mb.tube(PackedVector3Array([Vector3(0.02, 0.02, 0), Vector3(0.05, 0.05, 0.01), Vector3(0.09, 0.04, 0.02)]), PackedFloat32Array([0.012, 0.01, 0.007]), 5, d)
	_mesh[key] = mb.mesh(MB.mat("basah"))
	return _mesh[key]


# ------------------------------------------------------------------ simulasi

func _physics_process(dt: float) -> void:
	_tik += 1
	_sim_semprot(dt)
	_sim_rigid(dt)
	_sim_tetes(dt)
	_sim_tumbuh(dt)
	_sim_kabut(dt)


func _sim_tetes(dt: float) -> void:
	var g := GRAVITASI * dt
	for i in range(_p.size() - 1, -1, -1):
		var v := _v[i]
		v.y -= g
		_v[i] = v
		var p := _p[i] + v * dt
		_p[i] = p
		_umur[i] += dt
		# Raycast bergantian tiap dua tik: biaya separuh, jalurnya tetap tersambung lewat _asal.
		if (i + _tik) % 2 == 0:
			var h := _cast(_asal[i], p)
			_asal[i] = p
			if not h.is_empty():
				_hit_wall(i, h)
				_buang(i)
				continue
			if _umur[i] > 3.0:
				_buang(i)
				continue
	var n := _p.size()
	for i in n:
		var v := _v[i]
		var l := v.length()
		var s := _u[i]
		var y := v / l if l > 0.1 else Vector3.UP
		var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.UP).normalized()
		_tetes.set_instance_transform(i, Transform3D(Basis(x * s, y * s * (1.0 + minf(l * 0.22, 1.8)), x.cross(y) * s), _p[i]))
		_tetes.set_instance_color(i, _c[i])
	_tetes.visible_instance_count = n


func _sim_semprot(dt: float) -> void:
	for i in range(_semprot.size() - 1, -1, -1):
		var f := _semprot[i]
		f[2] += dt
		if not is_instance_valid(f[0]) or f[2] > f[3] or not (f[0] as Node3D).is_visible_in_tree():
			_semprot.remove_at(i)
			continue
		var node: Node3D = f[0]
		var sisa: float = 1.0 - f[2] / f[3]
		var denyut := pow(maxf(sin(f[2] * 11.0), 0.0), 2.0)
		var arah := node.global_basis.y.normalized()
		var n := int(denyut * 4.0 * sisa + randf() * 1.3)
		for k in n:
			_drop(node.global_position + arah * 0.04, arah * randf_range(1.2, 4.6) * (0.35 + denyut * 0.65) * (0.4 + 0.6 * sisa) + _acak() * 0.55, f[1], randf_range(0.013, 0.032))


func _sim_rigid(dt: float) -> void:
	for g in _mayat:
		for rb: RigidBody3D in g:
			_urus(rb, dt)
	for i in range(_potong.size() - 1, -1, -1):
		if _potong[i].global_position.y < -30.0:
			_hapus(_potong[i])
			_potong.remove_at(i)
		else:
			_urus(_potong[i], dt)


func _urus(rb: RigidBody3D, dt: float) -> void:
	if rb.freeze:
		return
	var umur: float = rb.get_meta("umur") + dt
	rb.set_meta("umur", umur)
	if umur < 1.4 and randf() < 0.3 and rb.linear_velocity.length_squared() > 3.0:
		_drop(rb.global_position, rb.linear_velocity * 0.35 + _acak() * 0.6, rb.get_meta("col"), randf_range(0.014, 0.034))
	if umur > 1.2 and rb.has_meta("genang") and rb.linear_velocity.length_squared() < 0.6:
		pool(rb.global_position, rb.get_meta("genang"), rb.get_meta("col"))
		rb.remove_meta("genang")
	# Fisika berhenti total setelah diam; tembakan berikutnya mencairkan lagi lewat hit_gib.
	if umur > 7.0:
		rb.freeze = true


func _sim_tumbuh(dt: float) -> void:
	for i in range(_tumbuh.size() - 1, -1, -1):
		var e := _tumbuh[i]
		e[3] += dt
		if e[3] >= e[4] or e[0] < _noda_n - MAX_NODA:
			_tumbuh.remove_at(i)
			continue
		# Cukup tiap beberapa tik; gerakannya pelan.
		if (_tik + i) % 4 == 0:
			var a: Transform3D = e[1]
			var b: Transform3D = e[2]
			var k := 1.0 - pow(1.0 - e[3] / e[4], 2.5)
			_noda.set_instance_transform(e[0] % MAX_NODA, Transform3D(a.basis.x.lerp(b.basis.x, k), a.basis.y.lerp(b.basis.y, k), a.basis.z, a.origin.lerp(b.origin, k)))


func _sim_kabut(dt: float) -> void:
	for i in range(_kd.size() - 1, -1, -1):
		var e := _kd[i]
		e[4] += dt
		var k: float = minf(e[4] / e[5], 1.0)
		var c: Color = e[3]
		c.a *= 1.0 - k
		var s: float = e[2] * (0.35 + 0.65 * sqrt(k)) if k < 1.0 else 0.0001
		_kabut.set_instance_transform(e[0], Transform3D(Basis.from_scale(Vector3.ONE * s), e[1] + Vector3(0, -0.15 * k * k, 0)))
		_kabut.set_instance_color(e[0], c)
		if k >= 1.0:
			_kd.remove_at(i)
