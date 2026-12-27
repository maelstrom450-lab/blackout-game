class_name MapMaker
extends RefCounted
## Builds a dungeon layout from a seed: rooms split by walls, doors between them,
## enemies that get tougher with distance from the entrance, and a boss in the farthest room.

const SMALLEST := 5


## Returns rows and spawns in the same form as a hand-made map.
static func make(settings: Dictionary, ranks: Array) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(settings.seed)
	var n := int(settings.size)
	var cells: Array[PackedStringArray] = []
	for y in n:
		var row := PackedStringArray()
		for x in n:
			row.append("#" if x == 0 or y == 0 or x == n - 1 or y == n - 1 else ".")
		cells.append(row)
	var rooms: Array[Rect2i] = []
	var walls: Array[Rect2i] = []
	_split(Rect2i(1, 1, n - 2, n - 2), rng, rooms, walls)
	for w in walls:
		for x in range(w.position.x, w.end.x):
			for y in range(w.position.y, w.end.y):
				cells[y][x] = "#"
	for w in walls:
		_open_doors(cells, w, rng)
	var distance := _distances(cells, _middle(rooms[0]))
	rooms.sort_custom(func(a: Rect2i, b: Rect2i) -> bool: return distance[_middle(a)] < distance[_middle(b)])
	var start := _middle(rooms[0])
	cells[start.y][start.x] = "@"
	var last := _middle(rooms[-1])
	cells[last.y][last.x] = "B"
	var spawns := {"B": {"tier": "boss", "rank": int(ranks[1]), "count": 1, "name": settings.boss}}
	for i in range(1, rooms.size() - 1):
		var share := i / float(rooms.size() - 1)
		var letter := char(97 + i) if i < 26 else char(913 + i)
		var at := _middle(rooms[i])
		spawns[letter] = _group(rng, share, ranks)
		cells[at.y][at.x] = letter
		_add_cover(cells, rooms[i], rng)
	var rows: Array[String] = []
	for row in cells:
		rows.append("".join(row))
	return {"rows": rows, "spawns": spawns, "last_room": rooms[-1]}


static func _middle(r: Rect2i) -> Vector2i:
	@warning_ignore("integer_division")
	return r.position + r.size / 2


static func _split(area: Rect2i, rng: RandomNumberGenerator, rooms: Array[Rect2i], walls: Array[Rect2i]) -> void:
	var across := area.size.x > area.size.y or (area.size.x == area.size.y and rng.randf() < 0.5)
	var length := area.size.x if across else area.size.y
	if length < SMALLEST * 2 + 1 or (length < SMALLEST * 3 and rng.randf() < 0.15):
		rooms.append(area)
		return
	var cut := rng.randi_range(SMALLEST, length - SMALLEST - 1)
	if across:
		walls.append(Rect2i(area.position.x + cut, area.position.y, 1, area.size.y))
		_split(Rect2i(area.position, Vector2i(cut, area.size.y)), rng, rooms, walls)
		_split(Rect2i(area.position + Vector2i(cut + 1, 0), Vector2i(length - cut - 1, area.size.y)), rng, rooms, walls)
	else:
		walls.append(Rect2i(area.position.x, area.position.y + cut, area.size.x, 1))
		_split(Rect2i(area.position, Vector2i(area.size.x, cut)), rng, rooms, walls)
		_split(Rect2i(area.position + Vector2i(0, cut + 1), Vector2i(area.size.x, length - cut - 1)), rng, rooms, walls)


## Each dividing wall gets one or two doors where both sides are open floor.
static func _open_doors(cells: Array[PackedStringArray], w: Rect2i, rng: RandomNumberGenerator) -> void:
	var side := Vector2i(1, 0) if w.size.x == 1 else Vector2i(0, 1)
	var options: Array[Vector2i] = []
	for x in range(w.position.x, w.end.x):
		for y in range(w.position.y, w.end.y):
			var a := Vector2i(x, y) + side
			var b := Vector2i(x, y) - side
			if cells[a.y][a.x] == "." and cells[b.y][b.x] == ".":
				options.append(Vector2i(x, y))
	for i in (2 if options.size() > 12 else 1):
		if options:
			var door: Vector2i = options.pop_at(rng.randi_range(0, options.size() - 1))
			cells[door.y][door.x] = ","


## Steps from the start to every reachable cell.
static func _distances(cells: Array[PackedStringArray], start: Vector2i) -> Dictionary:
	var out := {start: 0}
	var queue: Array[Vector2i] = [start]
	while queue:
		var c: Vector2i = queue.pop_front()
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var o := c + d
			if not out.has(o) and cells[o.y][o.x] != "#":
				out[o] = out[c] + 1
				queue.append(o)
	return out


static func _group(rng: RandomNumberGenerator, share: float, ranks: Array) -> Dictionary:
	var rank := clampi(roundi(lerpf(ranks[0], ranks[1], share)), int(ranks[0]), int(ranks[1]))
	var roll := rng.randf()
	var style := "mixed"
	if roll < 0.15 and share > 0.4:
		return {"tier": "elite", "rank": rank, "count": 1, "style": style}
	if roll < 0.45:
		return {"tier": "grunt", "rank": rank, "count": 2, "style": style}
	if roll < 0.75:
		return {"tier": "regular", "rank": rank, "count": 1, "style": style}
	return {"tier": "regular", "rank": maxi(int(ranks[0]), rank - 1), "count": 2, "style": style}


static func _add_cover(cells: Array[PackedStringArray], room: Rect2i, rng: RandomNumberGenerator) -> void:
	for i in rng.randi_range(0, 2):
		var x := rng.randi_range(room.position.x + 1, room.end.x - 3)
		var y := rng.randi_range(room.position.y + 1, room.end.y - 2)
		if cells[y][x] == "." and cells[y][x + 1] == ".":
			cells[y][x] = "="
			cells[y][x + 1] = "="
