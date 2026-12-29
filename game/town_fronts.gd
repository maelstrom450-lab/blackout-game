class_name TownFronts
extends RefCounted
## Every building in Lantern Ward says what it is: walls of its own, a roof of its own, and something on top you know it by from two streets away.
## The open rooms are furnished for whoever works there. Nothing here blocks or changes play.

## Name: [x, y, width, height in tiles, wall kind, wall color, roof kind, roof color]
const HOUSES := {
	"theatre": [3, 3, 15, 17, "bricks", "7c3238", "roof", "4a2830"],
	"station": [20, 3, 17, 17, "tiles", "5f8078", "", ""],
	"tickets": [41, 3, 17, 8, "tiles", "c0b494", "metal", "5a6e70"],
	"clinic": [41, 12, 8, 8, "tiles", "c4d6d2", "", ""],
	"cellar": [50, 12, 8, 8, "tiles", "8fa39f", "roof", "46565a"],
	"glasshouse": [60, 3, 17, 10, "bricks", "5c7a5a", "concrete", "2c3a2c"],
	"mail": [60, 14, 17, 6, "metal", "b8862e", "metal", "4a4436"],
	"scrapyard": [3, 23, 15, 10, "metal", "8a5434", "concrete", "4c4038"],
	"workshop": [3, 34, 7, 8, "metal", "a8663a", "", ""],
	"cutler": [11, 34, 7, 8, "panels", "5a7890", "", ""],
	"butcher": [20, 35, 17, 7, "tiles", "d4c4bc", "roof", "5a3434"],
	"library": [41, 23, 17, 11, "bricks", "9a8a70", "roof", "3e4a44"],
	"reading": [41, 35, 8, 7, "bricks", "8a6a4e", "", ""],
	"gym": [50, 35, 8, 7, "bricks", "3e6a5a", "roof", "38443e"],
	"locksmith": [69, 34, 8, 8, "metal", "7c7446", "", ""],
	"chapel": [3, 45, 15, 7, "bricks", "9c98a4", "", ""],
	"morgue": [3, 53, 15, 10, "tiles", "a8bcb8", "concrete", "4c5a5c"],
	"bathhouse": [20, 45, 7, 7, "tiles", "4e8a98", "", ""],
	"pawnshop": [28, 45, 9, 7, "tiles", "8fb8c4", "roof", "3a5660"],
	"baths": [20, 53, 17, 10, "tiles", "3c7084", "tiles", "2c4e5c"],
	"market": [41, 45, 17, 9, "planks", "8a4a5c", "planks", "4a3444"],
	"engineer": [41, 55, 7, 8, "metal", "a07038", "", ""],
	"stage": [50, 55, 8, 8, "bricks", "6a3a5c", "", ""],
	"substation": [60, 45, 17, 10, "concrete", "77756c", "metal", "3c4044"],
	"rowhouse": [60, 56, 8, 7, "bricks", "8a5548", "bricks", "5c3a34"],
	"watch": [70, 56, 7, 7, "panels", "5c7058", "", ""],
}
const FLOORS := {
	"clinic": ["tiles", "b4c8c4"], "workshop": ["concrete", "6a625a"], "cutler": ["planks", "5a4a42"], "reading": ["planks", "6e4c34"], "locksmith": ["concrete", "5e5a50"],
	"chapel": ["paving", "6c6876"], "bathhouse": ["tiles", "6aa4ae"], "engineer": ["metal", "565a5e"], "stage": ["planks", "7a5038"], "watch": ["concrete", "56604f"],
}
const TOP := 1.52

var d := Detail.new()
var half := 0.0
var town: Arena


static func house_at(arena: Arena, at: Vector2) -> String:
	var tile := (at + Vector2.ONE * arena.half) / Arena.CELL
	for key: String in HOUSES:
		var h: Array = HOUSES[key]
		if Rect2(h[0], h[1], h[2], h[3]).grow(0.05).has_point(tile):
			return key
	return ""


static func dress(parent: Node3D, arena: Arena) -> void:
	var t := TownFronts.new()
	t.town = arena
	t.half = arena.half
	for key: String in HOUSES:
		t._walls(parent, key)
		if t.has_method("_" + key):
			t.call("_" + key)
	t.d.build(parent, true)


## Tiles from the corner of the map, and a height.
func _p(x: float, y: float, h := 0.0) -> Vector3:
	return Vector3(x * Arena.CELL - half, h, y * Arena.CELL - half)


## Paints what stands of this building's walls.
func _walls(parent: Node3D, key: String) -> void:
	var h: Array = HOUSES[key]
	var whole := Rect2(Vector2(h[0], h[1]) * Arena.CELL - Vector2(half, half), Vector2(h[2], h[3]) * Arena.CELL)
	for r in town.tall:
		if r in town.buildings or r in town.trains or town.is_door(r):
			continue
		var part := r.intersection(whole)
		if part.has_area():
			Surface.box(parent, part.grow(0.015), 0.0, (0.45 if RoomBuilder._hides_room(town, r) else 1.5) + 0.012, h[4], Color(str(h[5])))


## A run of things along a wall inside a room: the north wall ("n") or the west wall ("w"). `k` is tiles along it, `out` meters from it.
func _in(key: String, wall: String, k: float, out: float, up: float) -> Vector3:
	var h: Array = HOUSES[key]
	if wall == "n":
		return _p(h[0] + 1.0 + k, h[1] + 1.0, up) + Vector3(0, 0, out)
	return _p(h[0] + 1.0, h[1] + 1.0 + k, up) + Vector3(out, 0, 0)


func _put(key: String, wall: String, k: float, out: float, up: float, size: Vector3, color: Color) -> void:
	d.box(_in(key, wall, k, out, up), size if wall == "n" else Vector3(size.z, size.y, size.x), color)


func _glow(key: String, wall: String, k: float, out: float, up: float, size: Vector3, color: Color, power := 1.4) -> void:
	d.lit(_in(key, wall, k, out, up), size if wall == "n" else Vector3(size.z, size.y, size.x), color, power)


# --- The dark buildings ---------------------------------------------------------------

func _theatre() -> void:
	# The tower over the stage, with a torn curtain on its front, and a row of dead spotlights.
	var c := _p(10, 8.5)
	d.box(c + Vector3(0, TOP + 0.6, 0), Vector3(12, 1.2, 7), Color("5c2a32"))
	d.box(c + Vector3(0, TOP + 1.25, 0), Vector3(12.4, 0.14, 7.4), Color("d0a040"))
	for i in 14:
		if i != 9:
			d.box(c + Vector3(-5.6 + i * 0.86, TOP + 0.56, 3.55 + i % 2 * 0.08), Vector3(0.82, 1.06, 0.12), Color("a82838") if i % 2 else Color("8c1e30"))
	# Two masks on the roof, one of them laughing.
	for i in 2:
		var m := _p(7.2 + i * 3.6, 13.6, TOP)
		d.box(m + Vector3(0, 0.75, 0), Vector3(1.9, 1.5, 0.2), Color("f0e2c0"))
		d.box(m + Vector3(0, 0.05, 0), Vector3(1.3, 0.3, 0.12), Color("f0e2c0"))
		for x: float in [-0.45, 0.45]:
			d.box(m + Vector3(x, 1.02, 0.11), Vector3(0.42, 0.2, 0.04), Color("241820"))
		d.box(m + Vector3(0, 0.42, 0.11), Vector3(0.8, 0.12, 0.04), Color("241820"))
		for x: float in [-0.46, 0.46]:
			d.box(m + Vector3(x, 0.52 if i else 0.32, 0.11), Vector3(0.14, 0.18, 0.04), Color("241820"))
	# The canopy over the doors, with most of its bulbs still burning.
	var door := _p(18, 17, 0)
	d.box(door + Vector3(0.7, 1.62, 0), Vector3(1.6, 0.34, 6.4), Color("c8a048"))
	for i in 15:
		if i % 6 != 4:
			d.lit(door + Vector3(1.52, 1.62, -2.95 + i * 0.42), Vector3(0.08, 0.14, 0.14), Color("ffd890"), 2.4)
	for z: float in [-2.9, 2.9]:
		d.rod(door + Vector3(1.3, 0.75, z), 0.07, 1.5, Color("c8a048"))


func _tickets() -> void:
	# A clock tower: ten to nine since the lights went out.
	var c := _p(46, 7, TOP)
	d.box(c + Vector3(0, 1.0, 0), Vector3(2.4, 2.0, 2.4), Color("c8bc9c"))
	d.box(c + Vector3(0, 2.08, 0), Vector3(2.8, 0.18, 2.8), Color("5a6e70"))
	d.box(c + Vector3(0, 2.3, 0), Vector3(1.6, 0.3, 1.6), Color("5a6e70"))
	for side in 2:
		var out := Vector3(0, 0, 1.22) if side == 0 else Vector3(1.22, 0, 0)
		var flat := func(x: float, y: float, wide: float, high: float, deep: float) -> Array:
			return [c + out + (Vector3(x, 1.15 + y, deep) if side == 0 else Vector3(deep, 1.15 + y, -x)), Vector3(wide, high, 0.05) if side == 0 else Vector3(0.05, high, wide)]
		var face: Array = flat.call(0.0, 0.0, 1.5, 1.5, 0.0)
		d.lit(face[0], face[1], Color("fff0c8"), 1.1)
		for hand: Array in [[0.0, 0.25, 0.08, 0.55], [-0.2, 0.05, 0.42, 0.09]]:
			var one: Array = flat.call(hand[0], hand[1], hand[2], hand[3], 0.04)
			d.box(one[0], one[1], Color("20242a"))
	# The glass roof of the hall.
	for i in 7:
		d.box(_p(49.2 + i * 1.15, 7, TOP + 0.3), Vector3(0.16, 0.6, 7.0), Color("3c4c50"))
		if i < 6:
			d.lit(_p(49.8 + i * 1.15, 7, TOP + 0.42), Vector3(2.0, 0.06, 6.4), Color("7ab8b4") if i % 4 else Color("ffd48a"), 0.5)
	d.box(_p(52.65, 7, TOP + 0.62), Vector3(14.2, 0.1, 0.3), Color("3c4c50"))


func _cellar() -> void:
	# Shut by the city: tape, boards, and one lamp that nobody pays for.
	var c := _p(54, 15.4, TOP)
	d.box(c + Vector3(0, 0.1, 0), Vector3(4.4, 0.2, 4.4), Color("c8d4d0"))
	for size: Vector3 in [Vector3(3.2, 0.1, 1.0), Vector3(1.0, 0.1, 3.2)]:
		d.box(c + Vector3(0, 0.26, 0), size, Color("8c2c30"))
	for i in 3:
		d.box(_p(57.95, 15.4 + i * 0.6, 0.5 + i * 0.35) + Vector3(0.1, 0, 0), Vector3(0.1, 0.24, 4.2), Color("8a6a48").darkened(i * 0.08), 0.0)


func _glasshouse() -> void:
	# Panes from end to end, lit green from below, and what has grown through them.
	for i in 8:
		for j in 4:
			var at := _p(62.0 + i * 1.86, 4.9 + j * 2.05, TOP)
			var pick := absi(hash(Vector2i(i, j)))
			d.lit(at + Vector3(0, 0.36, 0), Vector3(3.3, 0.05, 3.6), [Color("5ad08a"), Color("48b078"), Color("8ae0a0")][pick % 3], 0.34 + pick % 4 * 0.09)
			d.box(at + Vector3(1.86, 0.4, 0), Vector3(0.16, 0.8, 4.0), Color("d0dcd0"))
			d.box(at + Vector3(0, 0.4, 2.0), Vector3(3.6, 0.5, 0.12), Color("d0dcd0"))
			if pick % 3 == 0:
				for k in 5:
					d.box(at + Vector3(cos(k * 1.3) * 0.5, 0.7 + k % 3 * 0.2, sin(k * 1.3) * 0.5), Vector3(0.9, 0.12, 0.34), Color("3f8a4a") if k % 2 else Color("67b050"), k * 1.3, 0.5)


func _mail() -> void:
	# A parcel nobody could deliver, and the belt it came on.
	var c := _p(65, 16.8, TOP)
	d.box(c + Vector3(0, 1.0, 0), Vector3(3.2, 2.0, 2.6), Color("b98a56"))
	d.box(c + Vector3(0, 1.01, 0), Vector3(0.5, 2.04, 2.64), Color("e4d4a0"))
	d.box(c + Vector3(0.9, 1.5, 1.32), Vector3(0.9, 0.6, 0.04), Color("f2eee0"))
	d.box(c + Vector3(-1.0, 0.6, 1.32), Vector3(0.6, 0.5, 0.04), Color("b8342c"))
	d.box(_p(71.2, 16.8, TOP + 0.3), Vector3(8.4, 0.2, 1.7), Color("2c3036"))
	for i in 8:
		d.rod(_p(69.4 + i * 0.52, 16.8, TOP + 0.42), 0.1, 1.6, Color("9aa4ac"), "z")
	for i in 4:
		var pick := absi(hash(i * 31))
		d.box(_p(69.7 + i * 1.05, 16.8, TOP + 0.52 + 0.3), Vector3(0.8 + pick % 3 * 0.15, 0.6, 0.8), [Color("a87848"), Color("d8d0bc"), Color("7a8a9a")][pick % 3], i * 0.4)
	for i in 6:  # what fell off waits at the door
		d.box(_p(62.4 + i * 0.28, 20.0, 0.16 + i % 2 * 0.3) + Vector3(0, 0, 0.35), Vector3(0.42, 0.3, 0.4), Color("b08050") if i % 3 else Color("d8d0bc"), i * 0.3)


func _scrapyard() -> void:
	# Cars, three high, and the magnet that put them there.
	var paints: Array[Color] = [Color("a84030"), Color("3f6a8a"), Color("b89a3a"), Color("6a7a5a"), Color("8a8f94"), Color("7a4a7a")]
	for i in 7:
		var pick := absi(hash(i * 17 + 3))
		var at := _p(5.6 + i % 4 * 2.7, 26.0 + i / 4 * 3.6, TOP)
		for k in 1 + pick % 3:
			var paint := paints[(pick + k * 2) % paints.size()]
			var turn := (pick + k) % 5 * 0.12 - 0.24
			d.box(at + Vector3(0, 0.3 + k * 0.72, 0), Vector3(3.4, 0.44, 1.6), paint, turn)
			d.box(at + Vector3(0.1, 0.62 + k * 0.72, 0), Vector3(1.7, 0.3, 1.4), paint.darkened(0.45), turn)
	var c := _p(14.6, 30.0, TOP)
	d.box(c + Vector3(0, 0.4, 0), Vector3(2.0, 0.8, 2.0), Color("d0982c"))
	d.box(c + Vector3(0, 1.4, 0), Vector3(0.4, 1.6, 0.4), Color("d0982c"))
	d.box(c + Vector3(-2.2, 2.2, 0), Vector3(5.6, 0.3, 0.36), Color("d0982c"))
	d.rod(c + Vector3(-4.6, 1.75, 0), 0.03, 0.9, Color("20242a"))
	d.rod(c + Vector3(-4.6, 1.25, 0), 0.75, 0.24, Color("3c4248"))
	for i in 5:
		d.rod(_p(17.98, 24.2 + i * 0.44, 0.34) + Vector3(0.24, 0, 0), 0.34, 0.24, Color("1e2024"), "x")


func _butcher() -> void:
	# The pig is the size of a van and has been smiling since before the war.
	var c := _p(30.5, 38.6, TOP)
	var pink := Color("e8909a")
	d.box(c + Vector3(0, 1.1, 0), Vector3(3.6, 1.5, 1.8), pink)
	d.box(c + Vector3(2.2, 1.3, 0), Vector3(1.3, 1.2, 1.3), pink.lightened(0.08))
	d.box(c + Vector3(2.95, 1.15, 0), Vector3(0.3, 0.5, 0.7), pink.darkened(0.2))
	for z: float in [-0.4, 0.4]:
		d.box(c + Vector3(2.1, 2.0, z), Vector3(0.3, 0.4, 0.34), pink.darkened(0.15))
		d.box(c + Vector3(2.87, 1.55, z), Vector3(0.05, 0.16, 0.14), Color("20161a"))
		for x: float in [-1.3, 1.2]:
			d.box(c + Vector3(x, 0.2, z * 1.3), Vector3(0.5, 0.5, 0.5), pink.darkened(0.1))
	for x: float in [-0.9, 0.3]:  # where the cuts are
		d.box(c + Vector3(x, 1.1, 0), Vector3(0.07, 1.54, 1.84), Color("9a3a48"))
	d.box(_p(23.6, 38.4, TOP + 0.9), Vector3(1.2, 1.8, 1.2), Color("a89a90"))
	d.box(_p(23.6, 38.4, TOP + 1.86), Vector3(1.5, 0.16, 1.5), Color("5a3434"))
	for i in 15:  # a red stripe under the edge
		d.box(_p(21.2 + i * 1.05, 42, 1.2) + Vector3(0, 0, 0.03), Vector3(1.0, 0.2, 0.05), Color("b02c34") if i % 2 else Color("f0e8e0"))


func _library() -> void:
	# A book left open, and stacks of the ones that never came back.
	var c := _p(47, 28.6, TOP)
	for side: float in [-1.0, 1.0]:
		d.box(c + Vector3(side * 1.75, 0.2, 0), Vector3(3.6, 0.3, 4.8), Color("6a3a34"))
		d.box(c + Vector3(side * 1.7, 0.45, 0), Vector3(3.3, 0.24, 4.5), Color("f0e6cc"))
		for i in 7:
			d.box(c + Vector3(side * 1.7, 0.58, -1.7 + i * 0.52), Vector3(2.5 if i % 4 != 3 else 1.5, 0.02, 0.1), Color("6a6458"))
	d.box(c + Vector3(0.3, 0.6, 1.9), Vector3(0.24, 0.05, 2.2), Color("b83a3a"))
	for i in 3:
		var at := _p(52.6 + i * 1.7, 26.4 + i % 2 * 3.8, TOP)
		for k in 3 + i % 2:
			var pick := absi(hash(Vector2i(i, k)))
			var tone := [Color("7a3b35"), Color("38586e"), Color("5d6a3a"), Color("8a703f")][pick % 4] as Color
			d.box(at + Vector3(0, 0.22 + k * 0.4, 0), Vector3(2.3, 0.36, 1.6), tone, pick % 7 * 0.09 - 0.27)
			d.box(at + Vector3(0, 0.22 + k * 0.4, 0), Vector3(2.2, 0.26, 1.66), Color("e8dec4"), pick % 7 * 0.09 - 0.27)
	for i in 6:  # pillars by the south wall
		d.rod(_p(42.6 + i * 0.95 * (1.0 if i < 3 else 1.55), 34, 0.72) + Vector3(0, 0, 0.18), 0.16, 1.44, Color("b8ac94"))


func _gym() -> void:
	var c := _p(54, 38.2, TOP + 0.9)
	d.rod(c, 0.14, 5.6, Color("c8ccd0"), "x")
	for side: float in [-1.0, 1.0]:
		for i in 3:
			d.rod(c + Vector3(side * (1.7 + i * 0.42), 0, 0), 0.9 - i * 0.2, 0.36, [Color("b8342c"), Color("26282e"), Color("d8a828")][i], "x")


func _morgue() -> void:
	# Two flues, a row of coolers that never stop, and a trolley by the door.
	for i in 2:
		var f := _p(6.6 + i * 1.7, 56.4, TOP)
		d.box(f + Vector3(0, 0.2, 0), Vector3(1.6, 0.4, 1.6), Color("8a9a98"))
		d.rod(f + Vector3(0, 1.3, 0), 0.42, 2.2, Color("b8c4c2"))
		d.rod(f + Vector3(0, 2.42, 0), 0.5, 0.12, Color("3a4448"))
		d.rod(f + Vector3(0, 2.0, 0), 0.44, 0.16, Color("5c7a78"))
	for i in 4:
		var at := _p(11.0 + i * 1.6, 60.2, TOP)
		d.box(at + Vector3(0, 0.45, 0), Vector3(2.4, 0.9, 1.8), Color("a4b4b4"))
		d.rod(at + Vector3(0, 0.92, 0), 0.66, 0.06, Color("1e262a"))
		for k in 4:
			d.box(at + Vector3(0, 0.2 + k * 0.16, 0.92), Vector3(2.0, 0.05, 0.04), Color("4c5a5c"))
		d.lit(at + Vector3(1.0, 0.75, 0.92), Vector3(0.12, 0.08, 0.05), Color("7affd0"), 2.0)
	d.box(_p(13.4, 56.2, TOP + 0.12), Vector3(5.0, 0.24, 3.4), Color("9ab0ae"))
	d.lit(_p(13.4, 56.2, TOP + 0.26), Vector3(4.6, 0.05, 3.0), Color("a8f0e4"), 0.7)
	_trolley(_p(18, 60.4) + Vector3(0.75, 0, 0), true)
	_trolley(_p(18, 55.6) + Vector3(0.7, 0, 0), true)


## A steel trolley with a sheet over somebody.
func _trolley(at: Vector3, turned: bool) -> void:
	var size := func(x: float, y: float, z: float) -> Vector3: return Vector3(z, y, x) if turned else Vector3(x, y, z)
	d.box(at + Vector3(0, 0.55, 0), size.call(1.8, 0.06, 0.7), Color("aeb8bc"))
	d.box(at + Vector3(0, 0.67, 0), size.call(1.6, 0.18, 0.5), Color("e4ecec"))
	d.box(at + (Vector3(0, 0.76, -0.62) if turned else Vector3(-0.62, 0.76, 0)), size.call(0.26, 0.16, 0.28), Color("e4ecec"))
	for x: float in [-0.75, 0.75]:
		d.box(at + (Vector3(0, 0.27, x) if turned else Vector3(x, 0.27, 0)), size.call(0.05, 0.54, 0.6), Color("7c868c"))


func _pawnshop() -> void:  # a laundrette now: a drum on the roof, and washing on a line
	var c := _p(32.4, 48.4, TOP)
	d.box(c + Vector3(0, 0.12, 0), Vector3(2.6, 0.24, 1.4), Color("4a6a74"))
	d.rod(c + Vector3(0, 1.35, 0), 1.15, 0.8, Color("c4d4d8"), "z").rod(c + Vector3(0, 1.35, 0.42), 0.95, 0.1, Color("5a7680"), "z").rod(c + Vector3(0, 1.35, 0.48), 0.72, 0.1, Color("6fe0ff"), "z")
	for x: float in [-3.4, 3.4]:
		d.rod(c + Vector3(x, 0.8, -1.0), 0.05, 1.6, Color("8a949a"))
	d.box(c + Vector3(0, 1.55, -1.0), Vector3(6.8, 0.03, 0.03), Color("d8dcd4"))
	for i in 6:
		d.box(c + Vector3(-2.8 + i * 1.1, 1.15, -1.0), Vector3(0.8, 0.75, 0.04), HallsView.CLOTHS[i % 5])


func _baths() -> void:
	# Water has come up through the roof lights, and still glows.
	for i in 4:
		var at := _p(23.2 + i * 3.5, 58.0, TOP)
		for k in 8:
			var way := TAU * k / 8.0
			d.box(at + Vector3(cos(way) * 1.75, 0.16, sin(way) * 1.75), Vector3(0.36, 0.34, 1.5), Color("c4d8d8"), -way)
		for turn in 2:
			d.lit(at + Vector3(0, 0.1 + turn * 0.01, 0), Vector3(3.2, 0.03, 2.0) if turn else Vector3(2.0, 0.03, 3.2), Color("38b8d0"), 0.4)
	d.rod(_p(28.5, 54.9, TOP + 0.35), 0.24, 26.0, Color("c08a50"), "x")
	for i in 5:
		d.rod(_p(22.4 + i * 3.0, 54.9, TOP + 0.35), 0.32, 0.3, Color("8a5c34"), "x")
	d.rod(_p(34.6, 55.6, TOP + 0.9), 0.7, 1.8, Color("5c8a94"))
	d.rod(_p(34.6, 55.6, TOP + 1.84), 0.78, 0.12, Color("c4d8d8"))


func _market() -> void:
	# The stalls moved up here when the hall was locked.
	for i in 3:
		for j in 2:
			var at := _p(44.0 + i * 5.4, 47.4 + j * 3.7, TOP)
			var tone := [Color("d8486a"), Color("3a9aa8"), Color("e0a038"), Color("7a5ab8"), Color("5aa05a"), Color("d86a38")][i + j * 3] as Color
			for k in 7:
				d.box(at + Vector3(-2.1 + k * 0.7, 1.5, 0), Vector3(0.68, 0.08, 2.9), tone if k % 2 == 0 else Color("f0e6d0"), 0.0, 0.16)
			for x: float in [-2.3, 2.3]:
				d.rod(at + Vector3(x, 0.7, 1.2), 0.05, 1.4, Color("4a3a34"))
			d.box(at + Vector3(0, 0.4, 0.5), Vector3(4.0, 0.8, 1.0), Color("6a4a38"))
			for k in 6:
				d.box(at + Vector3(-1.6 + k * 0.64, 0.88, 0.5), Vector3(0.44, 0.2, 0.6), [Color("d84a3a"), Color("e8b040"), Color("6aa84a"), Color("c8c0b0")][(k + i) % 4])
			d.lit(at + Vector3(0, 1.28, 1.3), Vector3(0.26, 0.3, 0.26), Color("ffc060"), 2.2)


func _substation() -> void:
	# Transformers with their insulators, dark, inside a line of paint that says stay out.
	for i in 3:
		var at := _p(63.6 + i * 4.6, 49.6, TOP)
		d.box(at + Vector3(0, 0.8, 0), Vector3(3.6, 1.6, 2.6), Color("5a6a66"))
		for k in 7:
			d.box(at + Vector3(-1.5 + k * 0.5, 0.75, 1.4), Vector3(0.12, 1.2, 0.24), Color("46524f"))
		for k in 3:
			for n in 4:
				d.rod(at + Vector3(-1.1 + k * 1.1, 1.7 + n * 0.2, 0), 0.26 - n * 0.03, 0.1, Color("a86a4a"))
			d.rod(at + Vector3(-1.1 + k * 1.1, 2.0, 0), 0.06, 0.9, Color("c0c8cc"))
		if i < 2:
			for k in 3:
				d.box(at + Vector3(4.6, 2.36 - k * 0.02, -0.5 + k * 0.5), Vector3(8.0, 0.05, 0.05), Color("1c1e22"))
	d.lit(_p(72.8, 49.6, TOP + 1.1) + Vector3(0, 0, 1.55), Vector3(0.2, 0.2, 0.05), Color("ff5a40"), 2.4)
	for i in 22:  # stripes along the foot of the wall you see
		d.box(_p(60.6 + i * 0.75, 55, 0.18) + Vector3(0, 0, 0.03), Vector3(0.75 * Arena.CELL, 0.3, 0.05), Color("d8a828") if i % 2 else Color("24262a"))


func _rowhouse() -> void:
	# Three narrow roofs side by side. People live here, and one of them is up late.
	for i in 3:
		var at := _p(62.1 + i * 1.95, 59.5, TOP)
		for k in 4:
			d.box(at + Vector3(0, 0.2 + k * 0.32, 0), Vector3(3.4 - k * 0.85, 0.34, 8.6), Color("7a4438").lightened(k * 0.04))
		d.box(at + Vector3(0.7, 1.3, -2.4), Vector3(0.6, 1.5, 0.6), Color("8a5548"))
		if i == 1:
			d.lit(at + Vector3(0, 0.55, 4.32), Vector3(0.8, 0.6, 0.04), Color("ffcf8a"), 1.3)
		else:
			d.box(at + Vector3(0, 0.55, 4.32), Vector3(0.8, 0.6, 0.04), Color("1c222a"))


# --- The open rooms -------------------------------------------------------------------

func _clinic() -> void:
	for i in 2:
		var at := _in("clinic", "n", 1.6 + i * 2.6, 0.62, 0.0)
		d.box(at + Vector3(0, 0.36, 0), Vector3(2.2, 0.16, 1.0), Color("c4ccd0"))
		d.box(at + Vector3(0, 0.5, 0), Vector3(2.1, 0.16, 0.94), Color("f0f4f4"))
		d.box(at + Vector3(0.35, 0.6, 0), Vector3(1.3, 0.06, 0.98), Color("5aa8a0"))
		d.box(at + Vector3(-0.8, 0.62, 0), Vector3(0.42, 0.12, 0.6), Color("ffffff"))
		d.rod(at + Vector3(-1.3, 0.8, 0), 0.03, 1.6, Color("aab4ba"))
		d.lit(at + Vector3(-1.3, 1.45, 0.06), Vector3(0.2, 0.3, 0.08), Color("d86a6a") if i else Color("8ae0f0"), 0.9)
	_glow("clinic", "w", 4.6, 0.06, 0.95, Vector3(0.24, 0.8, 0.06), Color("4aff9a"), 1.8)
	_glow("clinic", "w", 4.6, 0.06, 0.95, Vector3(0.8, 0.24, 0.06), Color("4aff9a"), 1.8)
	_put("clinic", "w", 1.2, 0.25, 0.7, Vector3(1.9, 1.4, 0.5), Color("dfe8e8"))
	for i in 3:
		_put("clinic", "w", 0.93 + i * 0.27, 0.52, 0.9, Vector3(0.44, 0.7, 0.04), Color("9adce0"))


func _workshop() -> void:
	_put("workshop", "n", 2.2, 0.42, 0.42, Vector3(4.6, 0.84, 0.8), Color("6e4c34"))
	_put("workshop", "n", 2.2, 0.42, 0.87, Vector3(4.8, 0.08, 0.9), Color("a87848"))
	d.rod(_in("workshop", "n", 1.3, 0.45, 1.02), 0.14, 0.5, Color("8a949c"), "x")
	d.lit(_in("workshop", "n", 1.9, 0.45, 0.96), Vector3(0.5, 0.06, 0.12), Color("ff7a30"), 2.6)
	for i in 5:
		_put("workshop", "w", 1.0 + i * 0.5, 0.05, 1.0, Vector3(0.1, 0.8 - i % 2 * 0.2, 0.05), Color("9aa4ac"))
		_put("workshop", "w", 1.0 + i * 0.5, 0.06, 1.36, Vector3(0.34, 0.16, 0.07), Color("c0503a") if i % 2 else Color("5a6068"))
	_put("workshop", "w", 4.6, 0.35, 0.55, Vector3(1.3, 1.1, 0.7), Color("b03028"))
	for i in 4:
		_put("workshop", "w", 4.6, 0.72, 0.2 + i * 0.24, Vector3(1.1, 0.04, 0.03), Color("e0e4e8"))


func _cutler() -> void:
	_put("cutler", "n", 2.5, 0.04, 0.95, Vector3(7.6, 0.8, 0.06), Color("3a2c28"))
	for i in 9:
		var long := 0.35 + absi(hash(i * 7)) % 4 * 0.09
		_put("cutler", "n", 0.75 + i * 0.44, 0.1, 1.2 - long / 2.0, Vector3(0.13, long, 0.03), Color("d8e2ea"))
		_put("cutler", "n", 0.75 + i * 0.44, 0.1, 1.27, Vector3(0.1, 0.2, 0.05), Color("7a4a30") if i % 3 else Color("30343c"))
	d.rod(_in("cutler", "w", 4.4, 0.55, 0.6), 0.45, 0.2, Color("9a948a"), "x")
	_put("cutler", "w", 4.4, 0.55, 0.3, Vector3(0.7, 0.6, 0.6), Color("5a4032"))
	_put("cutler", "w", 1.5, 0.35, 0.4, Vector3(2.4, 0.8, 0.66), Color("6a4a38"))
	_glow("cutler", "w", 1.5, 0.35, 0.83, Vector3(2.2, 0.05, 0.5), Color("8ad8ff"), 0.8)


func _shelf(key: String, wall: String, k: float) -> void:
	_put(key, wall, k, 0.24, 0.72, Vector3(1.9, 1.44, 0.46), Color("4e3424"))
	for row in 3:
		for i in 8:
			var pick := absi(hash(Vector3i(int(k * 10), row, i)))
			_put(key, wall, k + (i - 3.5) * 0.11, 0.44, 0.28 + row * 0.45, Vector3(0.19, 0.26 + pick % 3 * 0.04, 0.14), [Color("8a3b35"), Color("38586e"), Color("6d7a3a"), Color("a8803f"), Color("d8ccb0")][pick % 5])


func _reading() -> void:
	for i in 5:
		_shelf("reading", "n", 0.7 + i * 1.1)
	for k: float in [0.9, 4.5]:
		_shelf("reading", "w", k)
	d.rod(_in("reading", "w", 1.65, 0.5, 0.65), 0.04, 1.3, Color("8a6a3a"))
	d.lit(_in("reading", "w", 1.65, 0.5, 1.36), Vector3(0.44, 0.24, 0.44), Color("ffd890"), 1.8)


func _locksmith() -> void:
	_put("locksmith", "n", 2.6, 0.04, 0.9, Vector3(5.6, 1.0, 0.06), Color("5a4634"))
	for i in 26:
		var pick := absi(hash(i * 13))
		_put("locksmith", "n", 1.4 + i % 13 * 0.2, 0.09, 1.2 - i / 13 * 0.5, Vector3(0.07, 0.24, 0.03), Color("e0b84a") if pick % 3 else Color("c0c8d0"))
	for i in 3:
		var side := 0.9 - i * 0.15
		_put("locksmith", "w", [0.55, 1.4, 4.9][i], 0.45, side / 2.0, Vector3(side, side, 0.8), Color("4a5258").lightened(i * 0.08))
		d.rod(_in("locksmith", "w", [0.55, 1.4, 4.9][i], 0.88, side / 2.0), 0.16, 0.06, Color("c8ccd0"), "x")


func _chapel() -> void:
	# A window with no glass left in it, so they lit it from behind.
	var tones: Array[Color] = [Color("d85a6a"), Color("e8b048"), Color("5aa8e0"), Color("7ad08a"), Color("a878e0")]
	for w in 3:
		for i in 4:
			for j in 4:
				var pick := absi(hash(Vector3i(w, i, j)))
				_glow("chapel", "n", 2.7 + w * 3.8 + (i - 1.5) * 0.2, 0.05, 0.42 + j * 0.28, Vector3(0.34, 0.24, 0.05), tones[pick % tones.size()], 1.0)
		_put("chapel", "n", 2.7 + w * 3.8, 0.03, 0.84, Vector3(1.8, 1.24, 0.05), Color("2a2830"))
	_put("chapel", "w", 2.5, 0.6, 0.4, Vector3(3.0, 0.8, 1.0), Color("c4c0cc"))
	_put("chapel", "w", 2.5, 0.6, 0.83, Vector3(3.2, 0.06, 1.1), Color("e8e0f0"))
	for i in 5:
		_put("chapel", "w", 1.95 + i * 0.28, 0.6, 0.98, Vector3(0.1, 0.24 + i % 2 * 0.12, 0.1), Color("f4ecd8"))
		_glow("chapel", "w", 1.95 + i * 0.28, 0.6, 1.16 + i % 2 * 0.06, Vector3(0.07, 0.1, 0.07), Color("ffc060"), 3.0)


func _bathhouse() -> void:
	for i in 2:
		var at := _in("bathhouse", "n", 0.75 + i * 3.1, 0.1, 0.0)
		d.rod(at + Vector3(0, 0.75, 0), 0.05, 1.4, Color("c08a50"))
		d.box(at + Vector3(0, 1.4, 0.22), Vector3(0.36, 0.07, 0.4), Color("d8a868"))
		d.box(at + Vector3(0, 0.03, 0.5), Vector3(1.2, 0.06, 1.0), Color("c8e0e0"))
		d.box(at + Vector3(1.4, 0.7, 0.3), Vector3(0.08, 1.4, 0.7), Color("d8ecec"))
	for row in 3:
		_put("bathhouse", "w", 3.4, 0.25, 0.35 + row * 0.42, Vector3(2.2, 0.06, 0.5), Color("a8784a"))
		for i in 4:
			_put("bathhouse", "w", 3.0 + i * 0.27, 0.25, 0.46 + row * 0.42, Vector3(0.44, 0.17, 0.4), Color("f0f4f4") if (i + row) % 3 else Color("58b0c0"))


func _engineer() -> void:
	var at := _in("engineer", "n", 1.7, 0.65, 0.0)
	d.box(at + Vector3(0, 0.5, 0), Vector3(3.0, 1.0, 1.1), Color("c8842c"))
	d.rod(at + Vector3(-0.5, 1.05, 0), 0.4, 1.6, Color("6a747c"), "x")
	for i in 4:
		d.box(at + Vector3(0.5 + i * 0.24, 1.08, 0), Vector3(0.1, 0.2, 0.8), Color("3c444a"))
	d.lit(at + Vector3(1.2, 0.72, 0.57), Vector3(0.3, 0.14, 0.04), Color("7aff8a"), 2.0)
	for i in 3:
		d.rod(_in("engineer", "n", 4.2, 0.45, 0.1 + i * 0.19), 0.4 - i % 2 * 0.05, 0.16, [Color("c8402c"), Color("2c3038"), Color("e0a02c")][i])
	_put("engineer", "w", 5.0, 0.08, 0.9, Vector3(3.0, 1.0, 0.14), Color("3c4850"))
	for i in 10:
		_glow("engineer", "w", 4.4 + i % 5 * 0.3, 0.17, 0.75 + i / 5 * 0.36, Vector3(0.14, 0.1, 0.03), [Color("7aff8a"), Color("ffb040"), Color("ff5a40")][absi(hash(i)) % 3], 2.0)


func _stage() -> void:
	for i in 2:
		var k := 1.5 + i * 2.5
		_put("stage", "n", k, 0.35, 0.36, Vector3(2.6, 0.72, 0.66), Color("8a5a48"))
		_put("stage", "n", k, 0.05, 1.08, Vector3(2.0, 0.7, 0.05), Color("a8c4d0"))
		for j in 6:
			_glow("stage", "n", k + (j - 2.5) * 0.17, 0.09, 1.45, Vector3(0.12, 0.12, 0.06), Color("ffe0a0"), 2.4)
	_put("stage", "w", 2.6, 0.45, 1.36, Vector3(4.2, 0.06, 0.06), Color("c0c8cc"))
	for i in 11:
		_put("stage", "w", 1.7 + i * 0.18, 0.45, 0.86, Vector3(0.26, 0.92 - i % 3 * 0.12, 0.56), [Color("b02848"), Color("e0b040"), Color("3a5aa0"), Color("7a3a8a"), Color("e8e0d0"), Color("2a7a6a")][absi(hash(i * 5)) % 6])


func _watch() -> void:
	_put("watch", "n", 2.0, 0.35, 0.4, Vector3(4.4, 0.8, 0.66), Color("48523f"))
	for i in 4:
		_put("watch", "n", 1.1 + i * 0.6, 0.12, 1.12, Vector3(1.06, 0.6, 0.12), Color("1a1e22"))
		_glow("watch", "n", 1.1 + i * 0.6, 0.2, 1.12, Vector3(0.92, 0.46, 0.03), Color("5ad0a0") if i != 2 else Color("d8e0e8"), 0.8 if i != 2 else 0.4)
	for i in 3:
		_put("watch", "w", 0.5 + i * 0.5, 0.3, 0.7, Vector3(0.92, 1.4, 0.56), Color("5c6a52").lightened(i % 2 * 0.06))
		_put("watch", "w", 0.65 + i * 0.5, 0.6, 0.75, Vector3(0.08, 0.2, 0.04), Color("c8ccc0"))