class_name Pemuat extends CanvasLayer
## Layar muat saat game dibuka. Gambarnya sama dengan gambar pembuka mesin (boot splash), jadi sambungannya tidak kelihatan.
## Yang digambar di sini cuma lampunya. Gambarnya dibuat oleh tests/gambar_muat.tscn.

const LAMPU := 12
const DERET := Rect2(-278, 34, 556, 52)    # cekungan lampu, dihitung dari tengah layar
const MINIMAL := 3500    # milidetik sejak game dibuka, supaya nama pembuatnya sempat terbaca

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
	_isi.draw.connect(_gambar)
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


func _gambar() -> void:
	var t := _isi.size / 2.0 + DERET.position
	for i in LAMPU:
		var p := t + Vector2(DERET.size.x * (i + 0.5) / LAMPU, DERET.size.y / 2.0)
		Konsol.lampu(_isi, p, 9.0, Konsol.AMBER, clampf(maju * LAMPU - i, 0.0, 1.0))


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
