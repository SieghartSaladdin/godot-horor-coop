extends Node
## Audit tulisan: setiap Label3D dilihat lurus dari depan dan dari mata pemain; berapa persen hurufnya tertutup benda.
## Diwarnai magenta tanpa bayangan, dihitung pikselnya dengan dan tanpa uji kedalaman.

func _ready() -> void:
	var lv := Level.new()
	add_child(lv)
	lv.build()
	lv.set_process(false)
	var env: Environment = lv._env
	env.fog_enabled = false
	env.volumetric_fog_enabled = false
	env.glow_enabled = false
	env.adjustment_enabled = false
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0
	var cam := Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	cam.make_current()
	var buruk := 0
	var n := 0
	for l: Label3D in lv.find_children("*", "Label3D", true, false):
		if not l.is_inside_tree():
			continue
		var xf := l.global_transform
		var bb := l.get_aabb()
		var lebar := bb.size.x
		var muka := xf.basis.z.normalized()
		var tegak := absf(muka.y) < 0.5
		var hasil := []
		l.shaded = false
		var warna := l.modulate
		l.modulate = Color(1, 0, 1)
		var pandang := [xf.origin + muka * maxf(0.35, lebar * 0.75)]
		if tegak:
			var h := muka * Vector3(1, 0, 1)
			var p := xf.origin + h.normalized() * 1.3
			pandang.append(Vector3(p.x, 1.56, p.z))
		for c: Vector3 in pandang:
			cam.fov = 75.0
			cam.look_at_from_position(c, xf.origin, Vector3.UP if tegak else xf.basis.y)
			var hit := []
			for tembus: bool in [true, false]:
				l.no_depth_test = tembus
				for i in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				var b := img.get_data()
				var k := 0
				for i in range(0, b.size(), 3):
					if b[i] > 150 and b[i + 2] > 150 and b[i + 1] < 90:
						k += 1
				hit.append(k)
			hasil.append(100.0 * hit[1] / maxf(hit[0], 1.0) if hit[0] > 0 else -1.0)
		l.modulate = warna
		l.no_depth_test = false
		n += 1
		var jelek: bool = hasil.any(func(x: float) -> bool: return x < 90.0)
		if jelek:
			buruk += 1
		print("%s %-28s %s terlihat depan %.0f%% mata %.0f%%" % ["TERTUTUP" if jelek else "ok      ", l.text.replace("\n", " "), xf.origin.snappedf(0.01), hasil[0], hasil[1] if hasil.size() > 1 else -1.0])
	print("TULISAN %d diperiksa, %d tertutup" % [n, buruk])
	get_tree().quit()
