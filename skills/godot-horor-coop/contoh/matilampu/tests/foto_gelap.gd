extends Node
## Bukti gelap: foto dari titik dan arah kamera yang sama, senter mati lalu nyala, plus terang rata-ratanya.
## tests/diam.sh res://tests/foto_gelap.tscn -- --solo --ke=/folder [--area=rute|galeri|dasar|atap]

const TITIK := {
	# Rute pemain dari bangun sampai rak senter. [nama, kaki, titik yang dilihat]
	"rute": [["1_bangun", Vector3(3.4, 0, 3.4), Vector3(3.0, 1.0, 6.0)], ["2_koridor", Vector3(4.2, 0, 7.0), Vector3(9.8, 1.2, 7.0)], ["3_telepon", Vector3(9.6, 0, 7.2), Vector3(15.0, 0.6, 7.6)],
		["4_ruang_makan", Vector3(15.0, 0, 8.8), Vector3(11.0, 0.8, 14.0)], ["5_belok", Vector3(11.0, 0, 13.0), Vector3(10.0, 0.4, 16.0)], ["6_lorong_selatan", Vector3(10.0, 0, 15.0), Vector3(3.0, 1.0, 15.2)],
		["7_pintu", Vector3(3.6, 0, 14.9), Vector3(3.0, 1.0, 17.0)], ["8_rak", Vector3(3.0, 0, 16.7), Vector3(3.0, 1.1, 19.6)], ["9_puncak", Vector3(23, 0, 21.4), Vector3(34, 1.2, 22.6)]],
	"galeri": [["1_jatuh", Vector3(235, 0, 4.2), Vector3(228, 1.0, 7.0)], ["2_lorong", Vector3(228, 0, 7.0), Vector3(218, 1.0, 7.2)], ["3_aula", Vector3(217, 0, 3.0), Vector3(203, 1.2, 5.0)],
		["4_engkol", Vector3(204, 0, 5.0), Vector3(201, 1.1, 5.0)], ["5_saringan", Vector3(207, 0, 19.0), Vector3(207, 1.0, 22.0)], ["6_kontrol", Vector3(223, 0, 4.8), Vector3(224.4, 1.2, 1.0)], ["7_duga", Vector3(223, 0, 9.4), Vector3(223, 1.2, 14.0)]],
	"dasar": [["1_datang", Vector3(405.4, 0, 25.6), Vector3(405, 1.0, 16)], ["2_jalan", Vector3(404, 0, 18), Vector3(405, 1.2, 12)], ["3_alun", Vector3(414.5, 0, 14), Vector3(422, 1.8, 16)], ["4_balai", Vector3(421, 0, 11.4), Vector3(421, 1.2, 8.0)], ["5_dalam", Vector3(421, 0, 7.2), Vector3(423, 0.3, 3.0)]],
	"atap": [["1_atap", Vector3(605.6, 0, 3.6), Vector3(605, 2.0, -20)]],
}
var ke := "/tmp"
var area := "rute"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ke="): ke = a.get_slice("=", 1)
		if a.begins_with("--area="): area = a.get_slice("=", 1)
	var m: Node = load("res://main.tscn").instantiate()
	m.name = "Main"
	get_tree().root.add_child.call_deferred(m)
	while Game.inst == null or Game.inst.hud == null or not Game.inst.players.has(1):
		await get_tree().process_frame
	var g := Game.inst
	await get_tree().create_timer(1.0).timeout
	g.pindah_jalur()
	g.story.set_process(false)
	g.hud.fade(0.0, 0.0)
	g.hud.hide()
	g.safe = true
	var tujuan: Vector3 = TITIK[area][0][1]
	g.W.area = g.level.area_of(tujuan)
	g.W.props["lilin_padam"] = "--lilin" not in OS.get_cmdline_user_args()
	g.W.power = false
	g._sync_w()
	if area == "rute":
		g.set_door("mess", 1)
		g.set_door("alat", 1)
	elif area == "galeri":
		g.set_door("aula", 1)
		g.set_door("duga1", 1)
		g.set_door("saringan", 1)
	elif area == "dasar":
		g.set_door("balai", 1)
	var p: Player = g.players[1]
	p.frozen = true
	for t: Array in TITIK[area]:
		var terang := []
		# Sebelum telepon diangkat penuntunnya dering dan lampu merah telepon; panah baru menyala sesudahnya.
		var sebelum: bool = t[0] in ["1_bangun", "2_koridor"]
		g.level.set_prop("telepon", sebelum)
		g.level.set_prop("panah", not sebelum and area in ["rute", "galeri"])
		for nyala: bool in [false, true]:
			p.punya_senter = nyala
			p.light_on = nyala
			p._segar()
			p.global_position = t[1] + Vector3(0, 0.05, 0)
			var d: Vector3 = (t[2] - (t[1] + Vector3(0, Player.MATA, 0))).normalized()
			p.yaw = atan2(-d.x, -d.z)
			p.pitch = asin(d.y)
			p._biasa = 0.0 if nyala else 1.0
			await get_tree().create_timer(1.2).timeout
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_png("%s/%s_%s_%s.png" % [ke, area, t[0], "nyala" if nyala else "mati"])
			terang.append(_terang(img))
		print("GELAP %s %s: mati rata %.1f p95 %.0f | nyala rata %.1f p95 %.0f | %.1fx" % [area, t[0], terang[0][0], terang[0][1], terang[1][0], terang[1][1], terang[1][0] / maxf(terang[0][0], 0.1)])
	get_tree().quit()


## [rata-rata, persentil 95] terang layar 0..255.
static func _terang(img: Image) -> Array:
	img.convert(Image.FORMAT_L8)
	img.resize(160, 90, Image.INTERPOLATE_BILINEAR)
	var b := img.get_data()
	b.sort()
	var n := 0
	for v in b:
		n += v
	return [float(n) / b.size(), b[int(b.size() * 0.95)]]
