class_name Hud
extends CanvasLayer
## Tulisan di atas shader layar: tujuan, tulisan E, ucapan, jeda, dan layar akhir. Tetap jalan saat permainan dijeda.

var tamat := false
var _tujuan := _label(24)
var _e := _label(26)
var _ucap := _label(24)
var _toast := _label(22)
var _besar := _label(40)
var _titik := _label(20)
var _gelap := ColorRect.new()


func _ready() -> void:
	layer = 2
	process_mode = PROCESS_MODE_ALWAYS
	_gelap.color = Color(0, 0, 0, 0.6)
	_gelap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gelap.hide()
	add_child(_gelap)
	_pasang(_tujuan, 0.04, 0.05)
	_pasang(_titik, 0.48, 0.0)
	_pasang(_e, 0.56, 0.0)
	_pasang(_toast, 0.68, 0.0)
	_pasang(_ucap, 0.78, 0.0)
	_pasang(_besar, 0.32, 0.0)
	_titik.text = "·"


static func _label(uk: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", uk)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	return l


func _pasang(l: Label, atas: float, kiri: float) -> void:
	l.anchor_left = maxf(kiri, 0.12) if kiri == 0.0 else kiri
	l.anchor_right = 0.88
	l.anchor_top = atas
	l.anchor_bottom = atas
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if kiri == 0.0:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)


func tujuan(t: String) -> void:
	_tujuan.text = t


func petunjuk(t: String) -> void:
	_e.text = t


func toast(t: String) -> void:
	_sebentar(_toast, t, 4.0)


func ucap(siapa: String, t: String) -> void:
	_sebentar(_ucap, "%s: %s" % [siapa, t], 2.0 + t.length() * 0.05)


func _sebentar(l: Label, t: String, detik: float) -> void:
	l.text = t
	await get_tree().create_timer(detik, false).timeout
	if l.text == t:
		l.text = ""


func akhir(judul: String, isi: String) -> void:
	tamat = true
	_tujuan.text = ""
	_besar.text = "%s\n%s\n\nE  Main lagi      Q  Keluar" % [judul, isi]
	await get_tree().create_timer(1.2).timeout
	_jeda(true)


func _jeda(ya: bool) -> void:
	get_tree().paused = ya
	_gelap.visible = ya
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if ya else Input.MOUSE_MODE_CAPTURED


func _unhandled_input(e: InputEvent) -> void:
	if not tamat and e.is_action_pressed("ui_cancel"):
		_jeda(not get_tree().paused)
		_besar.text = "JEDA\n\nEsc  Lanjut      Q  Keluar" if get_tree().paused else ""
	elif get_tree().paused and e is InputEventKey and e.pressed and e.physical_keycode == KEY_Q:
		get_tree().quit()
	elif get_tree().paused and tamat and e.is_action_pressed("pakai"):
		_jeda(false)
		get_tree().reload_current_scene()
