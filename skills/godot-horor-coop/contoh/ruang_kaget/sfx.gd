extends Node
## Autoload: bunyi ringkas. Nama yang belum punya berkas diam. Semua dimuat dari awal: kejutan pertama tidak boleh menunggu disk.

var _bunyi := {
	"kaget": load("res://assets/audio/kaget.wav"),
	"sentak": load("res://assets/audio/sentak.wav"),
	"langkah": _derau(0.1, 0.25, false),
}
var _keras := AudioStreamPlayer.new()
var _dunia := AudioStreamPlayer3D.new()
var _latar := AudioStreamPlayer.new()


func _ready() -> void:
	for p: Node in [_keras, _dunia, _latar]: add_child(p)
	_dunia.unit_size = 4.5
	_latar.stream = _derau(6.0, 0.03, true)
	_latar.volume_db = -14.0
	latar(true)


func play(nama: String, pos = null, vol_db := 0.0) -> void:
	if not _bunyi.has(nama):
		return
	var p: Node = _keras if pos == null else _dunia
	if pos != null:
		_dunia.position = pos
	p.stream = _bunyi[nama]
	p.volume_db = vol_db
	p.play()


## Suara lain diputus di frame yang sama supaya hentakannya sendirian.
func kejut(nama: String) -> void:
	_dunia.stop()
	latar(false)
	play(nama)


func latar(nyala: bool) -> void:
	if nyala != _latar.playing:
		_latar.playing = nyala


## Langkah: ketukan pendek yang meluruh. Angin: naik turun, kosong di kedua ujungnya supaya sambungannya tidak meletup.
static func _derau(detik: float, halus: float, angin: bool) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = 22050
	var n := int(detik * s.mix_rate)
	var isi := PackedByteArray()
	isi.resize(n * 2)
	var y := 0.0
	for i in n:
		y = lerpf(y, randf_range(-1.0, 1.0), halus)
		isi.encode_s16(i * 2, int(y * (sin(PI * i / n) if angin else exp(-i / 350.0)) * 32000.0))
	s.data = isi
	if angin:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = n - 1
	return s
