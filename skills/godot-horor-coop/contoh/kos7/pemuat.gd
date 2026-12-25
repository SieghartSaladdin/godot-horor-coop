class_name Pemuat extends CanvasLayer
## Layar muat saat game dibuka: jendela tujuh kamar menyala satu per satu mengikuti perakitan level.
## Gambar dasarnya sama dengan gambar pembuka mesin (boot splash), jadi sambungannya tidak kelihatan.
## Gambar itu dibuat oleh tests/gambar_muat.tscn.

const KAMAR := 7
const DERET := Rect2(-322, 44, 644, 108)    # deretan jendela, dihitung dari tengah layar
const MINIMAL := 2500    # milidetik sejak game dibuka, supaya tidak cuma berkedip di komputer cepat
const TIRAI := [Color("7c3b2e"), Color("3f5a3c"), Color("6d5a2c"), Color("35506a"), Color("6b3450"), Color("4c4a2e"), Color("5d3524")]

var maju := 0.0:    # 0..1
	set(v):
		maju = v
		_isi.queue_redraw()
var _isi := TextureRect.new()


func _init() -> void:
	layer = 110    # di atas angka FPS
	_isi.texture = load("res://assets/muat.png")
	_isi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_isi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_isi.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_isi.draw.connect(func() -> void: deret(_isi, _isi.size, maju))
	var hitam := ColorRect.new()
	hitam.color = Color.BLACK
	hitam.show_behind_parent = true
	_isi.add_child(hitam)
	add_child(_isi)
	for c: Control in [_isi, hitam]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Menu di bawahnya sudah punya fokus; tanpa ini Enter memulai game yang belum kelihatan.
func _input(ev: InputEvent) -> void:
	if not ev is InputEventMouseMotion:
		get_viewport().set_input_as_handled()


static func deret(c: CanvasItem, layar: Vector2, isi: float) -> void:
	var lebar := DERET.size.x / KAMAR
	for i in KAMAR:
		_jendela(c, Rect2(layar / 2.0 + DERET.position + Vector2(lebar * i + 11.0, 0), Vector2(lebar - 22.0, DERET.size.y)), i, clampf(isi * KAMAR - i, 0.0, 1.0))


static func _jendela(c: CanvasItem, r: Rect2, i: int, k: float) -> void:
	var lampu := Color(1.0, 0.72, 0.36)
	for j in 4:    # cahayanya meleber ke tembok
		c.draw_rect(r.grow(5.0 + j * 6.0), Color(lampu, 0.035 * k))
	c.draw_rect(r.grow(5.0), Benda.KAYU.darkened(0.45).lerp(Benda.KAYU, k))
	c.draw_rect(r, Color(0.028, 0.034, 0.045).lerp(lampu, k * 0.92))
	if i == KAMAR - 1:    # satu-satunya kamar yang ada orangnya
		var s := Color(0.05, 0.03, 0.02, k * 0.85)
		var x := r.get_center().x + 4.0
		c.draw_circle(Vector2(x, r.position.y + 44.0), 10.0, s)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 5, r.position.y + 50), Vector2(x + 5, r.position.y + 50), Vector2(x + 19, r.position.y + 64), Vector2(x + 20, r.end.y), Vector2(x - 20, r.end.y), Vector2(x - 19, r.position.y + 64)]), s)
	var kain: Color = (TIRAI[i] as Color).darkened(0.8).lerp(TIRAI[i], k)
	for sisi: float in [0.0, 1.0]:
		var tepi := lerpf(r.position.x, r.end.x, sisi)
		var arah := 1.0 - 2.0 * sisi
		var buka := 17.0 + fposmod(i * 5.0 + sisi * 7.0, 9.0)
		c.draw_colored_polygon(PackedVector2Array([Vector2(tepi, r.position.y), Vector2(tepi + arah * buka, r.position.y), Vector2(tepi + arah * (buka - 8.0), r.end.y - 34.0), Vector2(tepi + arah * (buka - 3.0), r.end.y), Vector2(tepi, r.end.y)]), kain)
		for l in 2:
			c.draw_line(Vector2(tepi + arah * (5.0 + l * 6.0), r.position.y), Vector2(tepi + arah * (4.0 + l * 4.0), r.end.y), kain.darkened(0.35), 1.5)
	var kusen := Benda.KAYU.darkened(0.55).lerp(Benda.KAYU.darkened(0.15), k)
	c.draw_line(Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, r.end.y), kusen, 4.0)
	c.draw_line(Vector2(r.position.x, r.position.y + 34.0), Vector2(r.end.x, r.position.y + 34.0), kusen, 4.0)
	c.draw_rect(Rect2(r.position.x - 9.0, r.end.y + 5.0, r.size.x + 18.0, 6.0), kusen)
	c.draw_string(Hud.huruf("cat"), Vector2(r.position.x, r.end.y + 34.0), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, Hud.REDUP.darkened(0.55).lerp(Hud.KREM, k))


## Semua sudah dirakit. Tutup setelah gambarnya lancar: frame pertama di komputer baru bisa membeku beberapa detik.
func selesai() -> void:
	var lalu := Time.get_ticks_msec()
	var batas := lalu + 8000
	var lancar := 0
	while (lancar < 5 or lalu < MINIMAL) and lalu < batas:
		await get_tree().process_frame
		var kini := Time.get_ticks_msec()
		lancar = lancar + 1 if kini - lalu < 100 else 0
		lalu = kini
	set_process_input(false)
	_isi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(_isi.get_child(0) as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := create_tween()
	t.tween_property(_isi, "modulate:a", 0.0, 0.5)
	t.tween_callback(queue_free)
