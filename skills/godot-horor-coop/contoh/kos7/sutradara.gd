## Cuplikan story.gd: pengatur kemunculan monster, titik gelap, penyamaran, dan titik di belakang pemain. Bukan file jadi.
## g = Game. DIR: cap = batas jumlah monster, gap = jeda kemunculan (detik), w = bobot jenis per bab. hunt = boleh memunculkan.

const DIR := {
	SEKRING: {"cap": 2, "gap": Vector2(20, 38), "w": {"daging": 6, "rayap": 2, "peniru": 1}},
	KAMAR7: {"cap": 3, "gap": Vector2(12, 22), "w": {"daging": 5, "rayap": 3}},
	KATUP: {"cap": 3, "gap": Vector2(14, 28), "w": {"daging": 5, "rayap": 4, "peniru": 2}},
	KONTROL: {"cap": 2, "gap": Vector2(16, 28), "w": {"daging": 3, "rayap": 2}},
	PENDINGIN: {"cap": 2, "gap": Vector2(14, 26), "w": {"rayap": 3, "daging": 3, "peniru": 1}},
}


## Titik lowong di belakang salah satu pemain, di luar pandangan semua orang. INF kalau tidak ada.
func _di_belakang() -> Vector3:
	var l := g.living()
	l.shuffle()
	for p in l:
		var at := Enemy._flat(p.global_position)
		for _i in 40:
			var c := at - Ratri._ahead(p).rotated(Vector3.UP, randf_range(-1.1, 1.1)) * randf_range(2.4, 4.2)
			if g.level.room_at(c) != "" and Enemy.Walk.open(at, c) and not g.ratri._watched(c) and c.distance_to(g.ratri.global_position) > 0.9:
				return c
	return Vector3.INF




func _dark_cell(area: String, near: float, far: float) -> Vector3:
	var best := g.level.random_cell(area)
	var score := -INF
	for _i in 24:
		var c := g.level.random_cell(area)
		var room := g.level.room_at(c)
		if room in ["kos:h", "kos:7", "kos:3", "sarang:u", "jagal:f"]:
			continue
		var d := INF
		var seen := 0.0
		for p in g.living():
			d = minf(d, c.distance_to(p.global_position))
			if g.level.clear_line(p.eye(), c + Vector3(0, 1.2, 0)):
				seen += 6.0
		var s := -seen - (near - d) * 4.0 if d < near else -seen - maxf(0.0, d - far)
		if s > score:
			score = s
			best = c
	return best


func _disguise(who: String, at: Vector3) -> Enemy:
	var look: Dictionary
	if who == "udin":
		look = Game.UDIN_LOOK.duplicate()
		look["nama"] = "Pak Udin"
		return g.spawn_enemy("peniru", at, look)
	if who == "ratri":
		look = Game.RATRI_LOOK.duplicate()
		look["nama"] = "Ratri"
	else:
		var p: Dictionary = g.P[int(who)]
		look = Game.LOOKS[p.i % 4].duplicate()
		look["nama"] = p.name
	return g.spawn_enemy("peniru", at, look)


func _spawn_one() -> void:
	var d: Dictionary = DIR[g.W.stage]
	var total := 0
	for k: String in d.w:
		total += d.w[k]
	var roll := randi() % total
	var kind := "daging"
	for k: String in d.w:
		roll -= d.w[k]
		if roll < 0:
			kind = k
			break
	var at := _dark_cell(g.W.area, 9.0, 24.0)
	if kind == "peniru":
		var ids: Array = g.P.keys()
		_disguise("ratri" if ids.size() == 1 or randf() < 0.3 else str(ids.pick_random()), at)
	else:
		g.spawn_enemy(kind, at)


func _process(dt: float) -> void:
	if not started or g.W.stage >= TAMAT:
		return
	if hunt and DIR.has(g.W.stage) and not g.living().is_empty():
		_spawn_t -= dt
		if _spawn_t <= 0.0:
			var d: Dictionary = DIR[g.W.stage]
			_spawn_t = randf_range(d.gap.x, d.gap.y) * g.tk().jeda / (1.0 + 0.25 * (g.P.size() - 1))
			if g.enemies.size() < d.cap + g.tk().lebih + g.P.size() - 1:
				_spawn_one()
