extends Node
## Muat semua skrip supaya setiap Parse Error muncul, juga di file tanpa class_name. Keluar 1 kalau ada yang rusak.
## godot --headless --path . --import && godot --headless --path . res://tests/cek.tscn

var n := 0
var rusak := 0


func _ready() -> void:
	_telusuri("res://")
	print("CEK %d skrip, rusak %d" % [n, rusak])
	get_tree().quit(mini(rusak, 1))


func _telusuri(folder: String) -> void:
	for d in DirAccess.get_directories_at(folder):
		if not d.begins_with("."):
			_telusuri(folder.path_join(d))
	for f in DirAccess.get_files_at(folder):
		if f.ends_with(".gd"):
			n += 1
			var s: GDScript = load(folder.path_join(f))
			if s == null or not s.can_instantiate():
				rusak += 1
				print("RUSAK ", folder.path_join(f))
