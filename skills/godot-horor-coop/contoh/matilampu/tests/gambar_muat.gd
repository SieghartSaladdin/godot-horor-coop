extends Control
## Membuat assets/muat.png: gambar pembuka mesin sekaligus latar layar muat (scripts/pemuat.gd).
## LAYAR=1920x1080 tests/diam.sh res://tests/gambar_muat.tscn


func _ready() -> void:
	theme = Konsol.tema()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_LINEAR
	draw.connect(_gambar)
	var papan := MenuMeja.Tanda.new()
	papan.process_mode = PROCESS_MODE_DISABLED    # kaca keduanya tetap padam
	var kredit := Konsol.Kredit.new()
	for d: Array in [[papan, -186.0], [kredit, 118.0]]:
		add_child(d[0])
		(d[0] as Control).position = size / 2.0 + Vector2(-(d[0] as Control).size.x / 2.0, d[1])
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://assets/muat.png")
	get_tree().quit()


func _gambar() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var r := Pemuat.DERET
	r.position += size / 2.0
	Konsol.lekuk(self, r)
	for i in Pemuat.LAMPU:
		Konsol.lampu(self, r.position + Vector2(r.size.x * (i + 0.5) / Pemuat.LAMPU, r.size.y / 2.0), 9.0, Konsol.AMBER, 0.0)
	draw_string(Konsol.huruf("baca"), Vector2(0, size.y / 2.0 + 262), "Sedang memuat. Pertama kali dibuka memang lebih lama.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Konsol.REDUP)
