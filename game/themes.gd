class_name Themes
extends RefCounted
## Furniture, clutter and wall pieces that belong to one place only, for areas whose shared set of parts didn't fit their story.
## Only for the eye. Everything goes through Detail, so a whole area stays cheap to draw.

## What stands on walls, at their feet and hangs on them. "often" fills more walls, "line" colors the cable along the top.
const KITS := {
	"substation": {"top": ["insulator", "insulator", "cables", "insulator", "fan"], "foot": ["spool", "coil", "tools", "spool", "bucket"], "wall": ["switchgear", "switchgear", "bolt", "breakers"], "often": true},
	"exchange": {"top": ["cables", "insulator", "cables", "spool"], "foot": ["spool", "handset", "coil", "handset", "tools"], "wall": ["breakers", "sign"], "line": "a8582c"},
	"coldracks": {"top": ["strip", "fan", "cables", "fan"], "foot": ["files", "spool", "case"], "wall": ["drawers", "screen"]},
	"glasscore": {"top": ["aerial", "cables", "dish", "deadlamp"], "foot": ["handset", "coil", "spool"], "wall": ["wave", "screen"]},
	"foundry": {"top": ["pipes", "chimney", "fan", "chimney", "tank"], "foot": ["ingots", "ingots", "ladle", "coal", "tools"], "wall": ["furnace", "furnace", "gloves", "chains"], "often": true},
	"reactor": {"top": ["stack", "pipes", "stack", "valve", "tank"], "foot": ["cask", "cask", "tools", "coil"], "wall": ["trefoil", "meter", "gauge", "trefoil"]},
	"spire": {"top": ["dish", "dish", "aerial", "strip", "dish"], "foot": ["spool", "case", "spool", "handset"], "wall": ["screen", "wave", "wave", "panel"]},
	"hush": {"top": ["wedges", "wedges", "cotton", "wedges"], "foot": ["cotton", "speaker", "clock", "cotton"], "wall": ["horn", "crack", "ear"]},
	"bottom": {"top": ["cables", "deadlamp", "deadlamp", "cables"], "foot": ["bulbs", "bulbs", "coil", "deadlamp"], "wall": ["fuses", "fuses", "crack"], "line": "24272c"},
	"archive": {"top": ["books", "files", "strip", "strip", "papers"], "foot": ["books", "files", "papers", "globe", "files"], "wall": ["drawers", "drawers", "sign", "bookcase", "bookcase"], "often": true},
	"theatre": {"top": ["stones", "spotlight", "spotlight", "candles"], "foot": ["trunk", "mask", "books", "trunk"], "wall": ["sconce", "playbill", "playbill"]},
}
## The Blocks, by the rank of the district.
const DISTRICTS := {
	2: {"top": ["cooler", "cooler", "cables", "mast"], "foot": ["fruit", "bags", "fruit", "bottles"], "wall": ["awning", "awning", "roller", "poster"], "often": true},
	3: {"top": ["fan", "cables", "tank", "hatch"], "foot": ["reel", "bundles", "reel", "inks"], "wall": ["frontpage", "frontpage", "meter", "duct"], "often": true},
	4: {"top": ["cooler", "hatch", "books", "mast"], "foot": ["books", "satchel", "globe", "satchel"], "wall": ["blackboard", "lockers", "lockers", "drawing"], "often": true},
	5: {"top": ["camera", "hatch", "camera", "cooler"], "foot": ["rope", "moneybag", "rope", "plant"], "wall": ["column", "deposit", "deposit", "column"], "often": true},
	6: {"top": ["books", "files", "strip", "books"], "foot": ["books", "globe", "books", "files"], "wall": ["bookcase", "bookcase", "drawers", "sign"], "often": true},
	13: {"top": ["beams", "chimney", "beams", "stones"], "foot": ["ash", "ash", "tools", "bags", "ash"], "wall": ["scorched", "scorched", "crack"], "often": true},
	14: {"top": ["beams", "cooler", "hatch", "beams"], "foot": ["dummy", "bags", "dummy", "ash", "box"], "wall": ["display", "display", "scorched", "poster"], "often": true},
	15: {"top": ["fan", "beams", "cooler", "pipes"], "foot": ["drip", "ash", "drip", "case", "bin"], "wall": ["lightbox", "curtain", "curtain", "scorched"], "often": true},
	16: {"top": ["cables", "insulator", "beams", "cables"], "foot": ["handset", "spool", "handset", "ash", "coil"], "wall": ["jacks", "jacks", "scorched", "breakers"], "often": true},
	19: {"top": ["dish", "aerial", "cables", "strip"], "foot": ["speaker", "microphone", "spool", "microphone", "case"], "wall": ["onair", "foam", "foam", "wave"], "often": true},
	20: {"top": ["insulator", "insulator", "cables", "insulator"], "foot": ["spool", "coil", "tools", "spool"], "wall": ["switchgear", "bolt", "breakers", "switchgear"], "often": true},
	21: {"top": ["pipes", "valve", "tank", "fan"], "foot": ["tools", "bucket", "barrel", "tools"], "wall": ["dials", "dials", "gauge", "bolt"], "often": true},
	24: {"top": ["pipes", "valve", "cables", "deadlamp"], "foot": ["bucket", "barrel", "coil"], "wall": ["outlet", "outlet", "crack"], "often": true},
	10: {"top": ["cooler", "candles", "hatch"], "foot": ["suitcases", "palm", "suitcases"], "wall": ["door", "door", "sconce", "mirror"], "often": true},
}
const WOOD := Color("7d5535")
const DARK := Color("23272e")
const STEEL := Color("8a96a2")
const BRASS := Color("c8a04a")


static func kit(arena: Arena, at: Vector2) -> Dictionary:
	if arena.districts:
		return DISTRICTS.get(Scenery._district(arena, at), {})
	return KITS.get(str(arena.data.get("look", "")), {})


## The color of a wall, which a district can have for itself.
static func wall_color(arena: Arena, at: Vector2, usual: Color) -> Color:
	for d in arena.districts:
		if d.rect.has_point(at) and d.get("wall", "") != "":
			return Color(str(d.wall))
	return usual


static func dress(parent: Node3D, arena: Arena) -> void:
	var d := Detail.new()
	match str(arena.data.get("look", "")):
		"blocks", "canal", "burnt", "live":
			for part in arena.districts:
				_district_floor(d, parent, arena, part)
		"reactor":
			for i in arena.spawns.size():
				if i % 2 == 0:
					_core_hatch(d, arena, arena.spawns[i].pos)
		"bottom":
			for s in arena.spawns:
				_footprints(d, arena, s.pos)
		"hush":
			for i in arena.spawns.size():
				if i % 2:
					Dressing._rug(parent, arena, arena.spawns[i].pos, Color("4a4a64"))
	d.build(parent, false)


# --- Low cover ------------------------------------------------------------------

## A row of something along one low wall. Places are counted along it, so every piece works both ways round.
class Row:
	var d := Detail.new()
	var middle: Vector2
	var along: bool
	var long: float
	var wide: float

	func _init(r: Rect2) -> void:
		middle = r.get_center()
		along = r.size.x >= r.size.y
		long = maxf(r.size.x, r.size.y)
		wide = minf(r.size.x, r.size.y)

	func at(k: float, side: float, up: float) -> Vector3:
		return Vector3(middle.x + (k if along else side), up, middle.y + (side if along else k))

	## `size` is along the row, up, across.
	func box(k: float, side: float, bottom: float, size: Vector3, color: Color) -> void:
		d.box(at(k, side, bottom + size.y / 2.0), size if along else Vector3(size.z, size.y, size.x), color)

	func lit(k: float, side: float, bottom: float, size: Vector3, color: Color, power := 1.6) -> void:
		d.lit(at(k, side, bottom + size.y / 2.0), size if along else Vector3(size.z, size.y, size.x), color, power)

	## Middles of pieces about this long, from one end to the other.
	func steps(length: float) -> Array[float]:
		var out: Array[float] = []
		var count := maxi(1, int(long / length))
		for i in count:
			out.append((i + 0.5) * long / count - long / 2.0)
		return out

	func pick(k: float) -> int:
		return absi(hash(middle + Vector2(k * 3.0, 1.0)))


## Draws one low wall. False when this place has nothing of its own for it.
static func low(parent: Node3D, r: Rect2, arena: Arena) -> bool:
	var row := Row.new(r)
	var crate: bool = r in arena.crates
	match str(arena.data.get("look", "")):
		"blocks":
			match Scenery._district(arena, r.get_center()):
				2: _groceries(row)
				3: _press(row)
				4: _desks(row)
				5: _teller(row)
				6: _reading(row) if crate else _shelf(row)
				_: return false
		"canal":
			if Scenery._district(arena, r.get_center()) != 10:
				return false
			_front_desk(row)
		"burnt":
			match Scenery._district(arena, r.get_center()):
				13:
					if crate:
						Scenery._wrecks(parent, r)
					else:
						_fallen(row)
				14: _counter(row)
				15: _gurneys(row)
				16: _switchboards(row)
				_: return false
		"live":
			match Scenery._district(arena, r.get_center()):
				19: _mixing_desk(row)
				20:
					if crate:
						_batteries(row)
					else:
						_transformers(row)
				21: _shaft(row)
				_: return false
		"substation":
			if crate:
				_batteries(row)
			else:
				_transformers(row)
		"foundry":
			if crate:
				return false
			_moulds(row)
		"reactor": _casks(row)
		"hush": _mattresses(row)
		"bottom": _fuse_bank(row)
		"theatre":
			if not crate:
				return false
			_costumes(row)
		"tickets":
			if not crate:
				return false
			_luggage(row)
		_: return false
	row.d.build(parent, true)
	return true


## A shop shelf with tins and packets on both sides.
static func _groceries(row: Row) -> void:
	row.box(0, 0, 0, Vector3(row.long - 0.3, 0.12, 1.3), Color("4a4e54"))
	row.box(0, 0, 0.12, Vector3(row.long - 0.4, 0.96, 0.1), Color("c8c4b8"))
	for up: float in [0.16, 0.6]:
		row.box(0, 0, up - 0.04, Vector3(row.long - 0.4, 0.05, 1.14), Color("d8d4c8"))
		for k in row.steps(0.42):
			for side: float in [-0.36, 0.36]:
				var pick := row.pick(k + side + up * 7.0)
				if pick % 5 == 0:
					continue  # sold out long ago
				var color := [Color("c84a3a"), Color("e0b040"), Color("4a8ab8"), Color("5a9a58"), Color("d8d0c0")][pick / 5 % 5] as Color
				if pick % 3:
					row.box(k, side, up, Vector3(0.3, 0.26 + pick % 3 * 0.05, 0.24), color)
				else:
					for j: float in [-0.09, 0.09]:
						row.d.rod(row.at(k + j, side, up + 0.12), 0.075, 0.24, color)
	row.box(0, 0, 1.08, Vector3(row.long - 0.3, 0.12, 0.3), Color("b8452e"))


## A printing press: paper runs over the rollers and ends in a stack.
static func _press(row: Row) -> void:
	var lie := "z" if row.along else "x"
	row.box(0, 0, 0, Vector3(row.long - 0.3, 0.5, row.wide * 0.62), Color("3f5a58"))
	row.box(0, 0, 0.5, Vector3(row.long - 0.5, 0.06, row.wide * 0.55), Color("e8e2d0"))
	for k in row.steps(1.9):
		for side: float in [-1.0, 1.0]:
			row.box(k, side * row.wide * 0.31, 0, Vector3(0.7, 1.05, 0.12), Color("56706c"))
		row.d.rod(row.at(k, 0, 0.76), 0.24, row.wide * 0.58, Color("d8d2c0") if row.pick(k) % 2 else Color("2a2c34"), lie)
		row.d.rod(row.at(k + 0.4, 0, 0.62), 0.12, row.wide * 0.58, STEEL, lie)
	for side: float in [-1.0, 1.0]:  # newspapers, tied up
		row.box(side * (row.long / 2.0 - 0.42), 0, 0.56, Vector3(0.44, 0.3, 0.62), Color("d8d0bc"))
		row.box(side * (row.long / 2.0 - 0.42), 0, 0.86, Vector3(0.3, 0.012, 0.44), Color("4a4a4c"))


## School desks with their chairs. One has been knocked over.
static func _desks(row: Row) -> void:
	for k in row.steps(1.35):
		var pick := row.pick(k)
		row.box(k, -0.2, 0.62, Vector3(1.0, 0.07, 0.66), Color("b98a50"))
		row.box(k, -0.2, 0.48, Vector3(0.84, 0.12, 0.5), Color("5a6a70"))
		for x: float in [-0.42, 0.42]:
			row.box(k + x, -0.2, 0, Vector3(0.05, 0.62, 0.54), Color("4a545c"))
		if pick % 4 == 0:
			row.box(k, 0.62, 0.0, Vector3(0.5, 0.42, 0.07), Color("c8603a"))
			row.box(k, 0.46, 0.0, Vector3(0.5, 0.07, 0.42), Color("c8603a"))
		else:
			row.box(k, 0.52, 0.4, Vector3(0.5, 0.06, 0.44), Color("c8603a"))
			row.box(k, 0.74, 0.46, Vector3(0.5, 0.44, 0.06), Color("c8603a"))
			row.box(k, 0.52, 0, Vector3(0.4, 0.4, 0.06), Color("4a545c"))
		if pick % 3:
			row.box(k + 0.16, -0.24, 0.69, Vector3(0.34, 0.02 + pick % 4 * 0.05, 0.26), [Color("e8e2d0"), Color("3a5a8a"), Color("8a3a34")][pick / 4 % 3] as Color)


## A long bookcase, open on both sides. Somebody still puts the books back.
static func _shelf(row: Row) -> void:
	row.box(0, 0, 0, Vector3(row.long - 0.1, 0.12, 1.1), Color("4a3626"))
	row.box(0, 0, 0.12, Vector3(row.long - 0.16, 0.98, 0.1), Color("5a4430"))
	for up: float in [0.52, 1.02]:
		row.box(0, 0, up, Vector3(row.long - 0.1, 0.07, 1.06), Color("6e5238"))
	for k in row.steps(0.3):
		for side: float in [-0.3, 0.3]:
			for shelf in 2:
				var pick := row.pick(k * 3.0 + side + shelf * 7.0)
				if pick % 8:
					row.box(k, side, 0.13 + shelf * 0.46, Vector3(0.24, 0.24 + pick % 4 * 0.035, 0.36), [Color("8a3a34"), Color("3a5a7a"), Color("5a7a4a"), Color("b8924a"), Color("6a4a70"), Color("d0c4a8")][pick / 8 % 6] as Color)


## A reading table with a green lamp for everybody. The lamps are off, as only nodes may glow here.
static func _reading(row: Row) -> void:
	row.box(0, 0, 0.66, Vector3(row.long - 0.4, 0.1, row.wide - 1.5), Color("7a5636"))
	for k: float in [-0.38, 0.38]:
		row.box(k * row.long, 0, 0, Vector3(0.3, 0.66, row.wide - 2.2), Color("5a3e28"))
	for k in row.steps(1.9):
		var pick := row.pick(k)
		row.box(k, 0, 0.76, Vector3(0.08, 0.34, 0.08), BRASS)
		row.box(k, 0, 1.08, Vector3(0.56, 0.14, 0.26), Color("2f7a54"))
		for side: float in [-1.0, 1.0]:
			row.box(k, side * (row.wide / 2.0 - 0.45), 0.0, Vector3(0.56, 0.44, 0.5), Color("6a4a30"))
			if (pick + int(side)) % 3:
				row.box(k + 0.1, side * 0.6, 0.76, Vector3(0.5, 0.05 + pick % 3 * 0.05, 0.36), Color("e8e0cc") if pick % 2 else Color("8a3a34"))


## A marble counter with brass rails and glass between the tellers. No lights: here only nodes may glow.
static func _teller(row: Row) -> void:
	row.box(0, 0, 0, Vector3(row.long - 0.3, 0.16, 1.4), Color("4a4650"))
	row.box(0, 0, 0.16, Vector3(row.long - 0.45, 0.66, 1.16), Color("8a7a70"))
	row.box(0, 0, 0.82, Vector3(row.long - 0.2, 0.1, 1.5), Color("d8d2cc"))
	for k in row.steps(2.0):
		row.box(k, 0.59, 0.24, Vector3(1.5, 0.48, 0.03), Color("a89484"))
		row.box(k - 0.95, 0, 0.92, Vector3(0.08, 0.62, 0.08), BRASS)
		row.box(k, 0, 0.98, Vector3(1.6, 0.46, 0.03), Color("7f98a4"))
	row.box(0, 0, 1.5, Vector3(row.long - 0.3, 0.07, 0.1), BRASS)


## The hotel's front desk: dark wood, a bell, the guest book and pigeonholes for the keys.
static func _front_desk(row: Row) -> void:
	row.box(0, 0, 0, Vector3(row.long - 0.3, 0.88, 1.2), Color("6a3a2a"))
	row.box(0, 0, 0.88, Vector3(row.long - 0.15, 0.1, 1.42), Color("9a6440"))
	row.box(0, 0.61, 0.1, Vector3(row.long - 0.5, 0.06, 0.04), BRASS)
	for k in row.steps(1.6):
		row.box(k, 0.6, 0.24, Vector3(1.2, 0.5, 0.04), Color("82492f"))
		match row.pick(k) % 3:
			0:
				row.d.rod(row.at(k, 0.3, 1.03), 0.13, 0.1, BRASS)
				row.d.rod(row.at(k, 0.3, 1.1), 0.03, 0.06, BRASS)
			1:
				row.box(k, 0.2, 0.98, Vector3(0.6, 0.05, 0.42), Color("e8dfc8"))
				row.box(k, 0.2, 1.03, Vector3(0.03, 0.01, 0.42), Color("8a3a34"))
			2:
				row.box(k, -0.35, 0.98, Vector3(0.9, 0.42, 0.24), Color("7a4a32"))
				for x: float in [-0.28, 0.0, 0.28]:
					row.box(k + x, -0.22, 1.04, Vector3(0.2, 0.28, 0.02), Color("2c1a14"))
					row.box(k + x, -0.2, 1.1, Vector3(0.05, 0.12, 0.02), BRASS)


## A wall that came down in the fire: broken bricks and black beams.
static func _fallen(row: Row) -> void:
	row.box(0, 0, 0, Vector3(row.long - 0.2, 0.34, row.wide * 0.7), Color("3a3230"))
	for k in row.steps(0.55):
		var pick := row.pick(k)
		var side := (pick % 7 - 3) * 0.13
		row.d.box(row.at(k, side, 0.46 + pick % 3 * 0.1), Vector3(0.5, 0.3, 0.38), [Color("6a463c"), Color("50403c"), Color("7a5244")][pick % 3] as Color, pick % 11 * 0.3, 0.2)
	for k in row.steps(2.4):
		row.d.box(row.at(k, 0, 0.82), Vector3(2.1, 0.16, 0.18), Color("1c1816"), row.pick(k) % 9 * 0.35, 0.0)
		row.lit(k, 0.3, 0.42, Vector3(0.24, 0.05, 0.2), Color("ff6a24"), 1.3)


## Glass counters. What was for sale has melted, mostly.
static func _counter(row: Row) -> void:
	row.box(0, 0, 0, Vector3(row.long - 0.2, 0.5, 1.2), Color("5a4238"))
	row.box(0, 0, 0.5, Vector3(row.long - 0.3, 0.38, 1.06), Color("7f949c"))
	row.box(0, 0, 0.88, Vector3(row.long - 0.15, 0.06, 1.26), Color("b8a078"))
	for k in row.steps(1.1):
		var pick := row.pick(k)
		row.box(k, 0.54, 0.54, Vector3(0.05, 0.34, 0.04), Color("b8a078"))
		if pick % 3 == 0:
			row.box(k, -0.1, 0.94, Vector3(0.44, 0.34, 0.36), Color("3a3836"))
			row.box(k, 0.09, 1.04, Vector3(0.34, 0.12, 0.03), Color("a8b89a"))
		elif pick % 3 == 1:
			for x: float in [-0.2, 0.05, 0.28]:
				row.d.rod(row.at(k + x, 0.1, 1.03), 0.06, 0.18, [Color("c86a8a"), Color("d8b060"), Color("6a9ab0")][(pick / 3 + int(x * 10)) % 3] as Color)
		else:
			row.box(k, 0, 0.94, Vector3(0.6, 0.02, 0.5), Color("241f1d"))


## Beds on wheels, still waiting for a room.
static func _gurneys(row: Row) -> void:
	for k in row.steps(2.0):
		for x: float in [-0.7, 0.7]:
			for side: float in [-0.32, 0.32]:
				row.box(k + x, side, 0.0, Vector3(0.08, 0.55, 0.08), STEEL)
		row.box(k, 0, 0.55, Vector3(1.8, 0.1, 0.86), Color("9aa8ac"))
		row.box(k, 0, 0.65, Vector3(1.74, 0.16, 0.8), Color("d8e0dc") if row.pick(k) % 3 else Color("6a5a50"))
		row.box(k - 0.62, 0, 0.8, Vector3(0.4, 0.1, 0.6), Color("eef4f0"))
		row.box(k + 0.3, 0, 0.8, Vector3(0.9, 0.04, 0.84), Color("5a9a90") if row.pick(k) % 2 else Color("8a7ab0"))
		for side: float in [-0.44, 0.44]:
			row.box(k, side, 0.86, Vector3(1.1, 0.05, 0.05), STEEL)


## Where the operators sat: a slope full of sockets, with cords hanging out.
static func _switchboards(row: Row) -> void:
	row.box(0, 0, 0, Vector3(row.long - 0.2, 0.7, 1.3), Color("5c3c28"))
	row.box(0, -0.35, 0.7, Vector3(row.long - 0.3, 0.6, 0.4), Color("2c2622"))
	row.box(0, 0.25, 0.7, Vector3(row.long - 0.2, 0.06, 0.8), Color("8a5c3a"))
	for k in row.steps(0.3):
		for up: float in [0.86, 1.02, 1.18]:
			var pick := row.pick(k + up)
			if pick % 5 == 0:
				row.lit(k, -0.14, up, Vector3(0.09, 0.07, 0.03), Color("ffc45a"), 1.6)
			else:
				row.box(k, -0.14, up, Vector3(0.09, 0.07, 0.03), BRASS)
		if row.pick(k) % 3 == 0:
			row.box(k, 0.05, 0.76, Vector3(0.04, 0.04, 0.4), Color("a8443a"))


## A desk with more sliders than anyone needs, all of them moving a little.
static func _mixing_desk(row: Row) -> void:
	row.box(0, 0, 0, Vector3(row.long - 0.3, 0.62, 1.1), Color("3a3240"))
	row.box(0, 0.05, 0.62, Vector3(row.long - 0.2, 0.12, 1.3), Color("241f2a"))
	row.box(0, -0.5, 0.74, Vector3(row.long - 0.3, 0.36, 0.14), Color("4a4054"))
	for k in row.steps(0.24):
		var pick := row.pick(k)
		row.box(k, 0.15, 0.74, Vector3(0.03, 0.01, 0.7), Color("6a6078"))
		row.box(k, (pick % 9 - 4) * 0.07 + 0.15, 0.75, Vector3(0.12, 0.06, 0.1), Color("e8e0ec"))
		row.lit(k, -0.42, 0.8, Vector3(0.1, 0.05 + pick % 4 * 0.06, 0.03), Color("6fffa0") if pick % 4 < 3 else Color("ff5a6a"), 1.6)


## The turbine shaft, turning since the lights went out everywhere else.
static func _shaft(row: Row) -> void:
	var lie := "x" if row.along else "z"
	for k in row.steps(2.6):
		row.box(k, 0, 0, Vector3(0.7, 0.62, 1.3), Color("5a5648"))
		row.d.rod(row.at(k, 0, 0.66), 0.46, 0.5, Color("c8902c"), lie)
		row.lit(k, 0.62, 0.3, Vector3(0.4, 0.06, 0.05), Color("ffd070"), 1.5)
	row.d.rod(row.at(0, 0, 0.66), 0.26, row.long - 0.2, Color("a8b0b8"), lie)
	for k in row.steps(1.3):
		row.d.rod(row.at(k, 0, 0.66), 0.34, 0.12, Color("70787f"), lie)


## Transformers with cooling fins, and three insulators each.
static func _transformers(row: Row) -> void:
	for k in row.steps(2.0):
		row.box(k, 0, 0, Vector3(1.8, 0.12, 1.6), Color("4a4e52"))
		row.box(k, 0, 0.12, Vector3(1.3, 0.72, 1.0), Color("6a7a74"))
		for i in 7:
			row.box(k - 0.6 + i * 0.2, 0, 0.18, Vector3(0.06, 0.58, 1.46), Color("7f918a"))
		row.box(k, 0, 0.84, Vector3(1.4, 0.07, 1.1), Color("52605c"))
		for x: float in [-0.42, 0.0, 0.42]:
			_insulator(row.d, row.at(k + x, 0, 0.91), 0.42)
		row.box(k, 0.74, 0.34, Vector3(0.36, 0.3, 0.03), Color("e8c030"))
		row.box(k, 0.76, 0.4, Vector3(0.07, 0.18, 0.02), Color("16181c"))


static func _insulator(d: Detail, at: Vector3, tall: float) -> void:
	d.rod(at + Vector3(0, tall / 2.0, 0), 0.045, tall, Color("9a5a40"))
	for i in 4:
		d.rod(at + Vector3(0, tall * (0.14 + i * 0.22), 0), 0.12 - i * 0.012, 0.045, Color("b8704e"))
	d.rod(at + Vector3(0, tall + 0.03, 0), 0.05, 0.06, STEEL)


## Two shelves of batteries. A few still hold a charge.
static func _batteries(row: Row) -> void:
	for up: float in [0.0, 0.52]:
		row.box(0, 0, up, Vector3(row.long - 0.3, 0.08, 1.5), Color("4a545e"))
		for k in row.steps(0.62):
			for side: float in [-0.4, 0.4]:
				var pick := row.pick(k * 5.0 + side + up)
				row.box(k, side, up + 0.08, Vector3(0.5, 0.36, 0.62), Color("2c333c") if pick % 4 else Color("3a5a74"))
				row.box(k - 0.12, side, up + 0.44, Vector3(0.08, 0.05, 0.08), Color("c8352f"))
				row.box(k + 0.12, side, up + 0.44, Vector3(0.08, 0.05, 0.08), STEEL)
				if pick % 3 == 0:
					row.lit(k, signf(side) * 0.715, up + 0.24, Vector3(0.22, 0.05, 0.01), Color("6fe0ff"))
	for end: float in [-1.0, 1.0]:
		row.box(end * (row.long / 2.0 - 0.18), 0, 0, Vector3(0.08, 1.12, 1.5), Color("5c6874"))


## Casting moulds on a line. The metal in them set long ago, except in one.
static func _moulds(row: Row) -> void:
	row.box(0, 0, 0, Vector3(row.long - 0.3, 0.42, 1.1), Color("3a3532"))
	for side: float in [-0.66, 0.66]:
		row.box(0, side, 0.3, Vector3(row.long - 0.2, 0.14, 0.12), Color("7a5a44"))
	for k in row.steps(1.0):
		row.box(k, 0, 0.42, Vector3(0.8, 0.4, 1.06), Color("6e6058"))
		var hot := row.pick(k) % 6 == 0
		if hot:
			row.lit(k, 0, 0.81, Vector3(0.52, 0.03, 0.74), Color("e8380a"), 0.8)
		else:
			row.box(k, 0, 0.79, Vector3(0.52, 0.05, 0.74), Color("8a8580"))


## Fuel casks, ribbed, with a band that is still warm.
static func _casks(row: Row) -> void:
	for k in row.steps(1.9):
		row.box(k, 0, 0, Vector3(1.7, 0.1, 1.7), Color("4c564a"))
		var at := row.at(k, 0, 0)
		row.d.rod(at + Vector3(0, 0.5, 0), 0.7, 0.8, Color("a8ac98"))
		for up: float in [0.16, 0.32, 0.7, 0.86]:
			row.d.rod(at + Vector3(0, up, 0), 0.76, 0.06, Color("7c8274"))
		row.d.rod(at + Vector3(0, 0.51, 0), 0.72, 0.1, Color("d8b030"))
		row.d.rod(at + Vector3(0, 0.94, 0), 0.5, 0.1, Color("5a6254"))
		for i in 3:  # the sign everyone knows
			var turn := i * TAU / 3.0
			row.d.lit(at + Vector3(sin(turn) * 0.24, 1.0, cos(turn) * 0.24), Vector3(0.14, 0.02, 0.14), Color("b8ff70"), 1.4)


## Mattresses stacked against the noise.
static func _mattresses(row: Row) -> void:
	for k in row.steps(2.0):
		for i in 4:
			var pick := row.pick(k * 9.0 + i)
			var tone := [Color("8a8aa4"), Color("74748e"), Color("9c98a8")][pick % 3] as Color
			row.box(k + (pick % 5 - 2) * 0.03, (pick / 5 % 5 - 2) * 0.03, i * 0.25, Vector3(1.75, 0.2, 1.5), tone)
			row.box(k + (pick % 5 - 2) * 0.03, (pick / 5 % 5 - 2) * 0.03, i * 0.25 + 0.08, Vector3(1.79, 0.035, 1.54), tone.darkened(0.35))
		for x: float in [-0.5, 0.0, 0.5]:
			for z: float in [-0.4, 0.4]:
				row.box(k + x, z, 0.95, Vector3(0.07, 0.015, 0.07), Color("4a4a60"))


## Knife switches in a row, every one of them pulled down.
static func _fuse_bank(row: Row) -> void:
	row.box(0, 0, 0, Vector3(row.long - 0.3, 0.86, 1.2), Color("6a6e76"))
	row.box(0, 0, 0.86, Vector3(row.long - 0.2, 0.08, 1.34), Color("8e939c"))
	for k in row.steps(0.7):
		for side: float in [-0.61, 0.61]:
			row.box(k, side, 0.14, Vector3(0.5, 0.62, 0.03), Color("d0d0c8"))
			row.box(k, side * 1.05, 0.2, Vector3(0.08, 0.26, 0.05), Color("3a2c28"))
			row.box(k, side * 1.03, 0.58, Vector3(0.2, 0.05, 0.03), Color("b07a48"))
		row.d.rod(row.at(k, 0, 0.98), 0.07, 0.1, Color("4a4e56"))


## A rail of costumes between two travelling trunks.
static func _costumes(row: Row) -> void:
	for end: float in [-1.0, 1.0]:
		var k := end * (row.long / 2.0 - 0.45)
		_trunk(row.d, row.at(k, 0, 0), Vector3(0.78, 0.62, 1.2) if row.along else Vector3(1.2, 0.62, 0.78), Color("6a3a2a") if end > 0 else Color("3a4a5a"))
		row.box(end * (row.long / 2.0 - 0.95), 0, 0, Vector3(0.06, 1.3, 0.06), BRASS)
	if row.long < 3.0:
		return
	row.box(0, 0, 1.27, Vector3(row.long - 1.9, 0.05, 0.05), BRASS)
	for i in int((row.long - 2.1) / 0.24):
		var k := i * 0.24 - (row.long - 2.1) / 2.0 + 0.12
		var pick := row.pick(k)
		row.box(k, 0, 1.24 - (0.7 + pick % 4 * 0.1), Vector3(0.16, 0.7 + pick % 4 * 0.1, 0.62), [Color("a8283a"), Color("d8b050"), Color("3a4a8a"), Color("5a2a5a"), Color("d8d0c4")][pick / 4 % 5] as Color)


static func _trunk(d: Detail, at: Vector3, size: Vector3, color: Color) -> void:
	d.box(at + Vector3(0, size.y / 2.0, 0), size, color)
	d.box(at + Vector3(0, size.y * 0.7, 0), Vector3(size.x + 0.03, 0.04, size.z + 0.03), BRASS)
	for x: float in [-0.3, 0.3]:
		d.box(at + Vector3(size.x * x, size.y / 2.0, 0), Vector3(0.07, size.y + 0.02, size.z + 0.02), color.darkened(0.45))
	d.box(at + Vector3(0, size.y * 0.7, size.z / 2.0), Vector3(0.12, 0.14, 0.05), BRASS)


## Bags nobody came back for.
static func _luggage(row: Row) -> void:
	for k in row.steps(1.0):
		for side: float in ([-0.45, 0.45] if row.wide <= 2.0 else [-1.4, -0.5, 0.5, 1.4]):
			var pick := row.pick(k + side * 3.0)
			var color := [Color("8a4a34"), Color("3f5a78"), Color("9a7a48"), Color("5a6a4a"), Color("7a3a4a")][pick % 5] as Color
			var at := row.at(k, side, 0)
			_trunk(row.d, at, Vector3(0.82, 0.38, 0.62), color)
			if pick % 3:
				_trunk(row.d, at + Vector3(0.04, 0.4, 0), Vector3(0.62, 0.3, 0.46), color.lerp(WOOD, 0.5).lightened(0.12))
			if pick % 7 == 0:
				row.d.rod(at + Vector3(0, 0.76, 0), 0.2, 0.05, Color("3a3430"))  # someone's hat
				row.d.rod(at + Vector3(0, 0.84, 0), 0.12, 0.14, Color("3a3430"))


# --- Floors ---------------------------------------------------------------------

## True when a flat thing of this size lies on open, dry floor.
static func _clear(arena: Arena, r: Rect2) -> bool:
	for list: Array in [arena.water, arena.pits, arena.low]:
		if list.any(func(o: Rect2) -> bool: return o.intersects(r)):
			return false
	for x in range(ceili(r.size.x) + 1):
		for y in range(ceili(r.size.y) + 1):
			if not arena.is_open(arena.cell(r.position + Vector2(minf(x, r.size.x), minf(y, r.size.y)))):
				return false
	return true


static func _district_floor(d: Detail, parent: Node3D, arena: Arena, part: Dictionary) -> void:
	var r: Rect2 = part.rect
	for y in int(r.size.y / 9.0):
		for x in int(r.size.x / 9.0):
			var at := r.position + Vector2(x + 0.5, y + 0.5) * 9.0
			var pick := absi(hash(at))
			match part.rank:
				2:  # a delivery bay painted on the floor
					if pick % 3 == 0 and _clear(arena, Rect2(at - Vector2(1.7, 1.1), Vector2(3.4, 2.2))):
						for i in 5:
							d.box(Vector3(at.x - 1.4 + i * 0.7, 0.018, at.y), Vector3(0.12, 0.008, 2.1), Color("c8a84a"), 0.5)
				3:  # a sheet of newsprint that ran off the press
					if pick % 2 == 0 and _clear(arena, Rect2(at - Vector2(2.4, 0.6), Vector2(4.8, 1.2))):
						d.box(Vector3(at.x, 0.02, at.y), Vector3(4.6, 0.01, 0.95), Color("d8d2c0"))
						for i in 6:
							d.box(Vector3(at.x - 1.9 + i * 0.76, 0.028, at.y - 0.22), Vector3(0.6, 0.006, 0.2), Color("3a3a3e"))
							for j in 3:
								d.box(Vector3(at.x - 1.9 + i * 0.76, 0.028, at.y + 0.04 + j * 0.12), Vector3(0.56, 0.006, 0.05), Color("8a867c"))
				4:  # hopscotch, in chalk
					if pick % 3 == 0 and _clear(arena, Rect2(at - Vector2(2.4, 0.8), Vector2(4.8, 1.6))):
						for i in 6:
							for side: float in ([-0.36, 0.36] if i % 3 == 2 else [0.0]):
								_outline(d, Vector2(at.x - 1.9 + i * 0.72, at.y + side), Vector2(0.68, 0.68), 0.05, Color("e8e4dc"))
				6:  # a round of stars, for story hour
					if pick % 3 == 0 and _clear(arena, Rect2(at - Vector2(1.9, 1.9), Vector2(3.8, 3.8))):
						_outline(d, at, Vector2(3.4, 3.4), 0.12, Color("c8a860"))
						for i in 8:
							d.box(Vector3(at.x + cos(i * 0.785) * 1.1, 0.018, at.y + sin(i * 0.785) * 1.1), Vector3(0.36, 0.008, 0.36), [Color("a84a44"), Color("4a7a9a"), Color("6a9a5a")][i % 3] as Color, i * 0.6)
				5:  # brass set into the marble
					if (x + y) % 2 == 0 and _clear(arena, Rect2(at - Vector2(1.6, 1.6), Vector2(3.2, 3.2))):
						_outline(d, at, Vector2(3.0, 3.0), 0.1, BRASS)
						d.box(Vector3(at.x, 0.018, at.y), Vector3(1.5, 0.008, 1.5), Color("9a8ea0"), PI / 4.0)
						d.box(Vector3(at.x, 0.024, at.y), Vector3(0.7, 0.008, 0.7), BRASS, PI / 4.0)
				13, 16:  # still warm
					if pick % 2 == 0 and _clear(arena, Rect2(at - Vector2(1.2, 1.2), Vector2(2.4, 2.4))):
						for i in 7:
							var out := Vector2.RIGHT.rotated(i * 0.9 + pick) * (0.25 + i * 0.13)
							d.box(Vector3(at.x + out.x, 0.02, at.y + out.y), Vector3(0.7, 0.01, 0.5), Color("1a1614"), i * 1.3)
							if i % 2 == 0:
								d.lit(Vector3(at.x + out.x, 0.03, at.y + out.y), Vector3(0.2, 0.008, 0.05), Color("ff6420"), 0.9)
				14:  # a shop carpet
					if pick % 2 == 0 and _clear(arena, Rect2(at - Vector2(2.2, 1.3), Vector2(4.4, 2.6))):
						d.box(Vector3(at.x, 0.006, at.y), Vector3(4.2, 0.01, 2.4), Color("6a3440"))
						_outline(d, at, Vector2(3.8, 2.0), 0.08, Color("b09058"))
				15:  # follow the line to your ward
					if _clear(arena, Rect2(at - Vector2(4.4, 0.4), Vector2(8.8, 0.8))):
						for i in 3:
							d.box(Vector3(at.x, 0.016, at.y - 0.25 + i * 0.25), Vector3(8.6, 0.008, 0.12), [Color("c84a44"), Color("4a8ab8"), Color("d8b040")][i] as Color)
				19:
					if pick % 2 == 0 and _clear(arena, Rect2(at - Vector2(1.9, 1.3), Vector2(3.8, 2.6))):
						d.box(Vector3(at.x, 0.012, at.y), Vector3(3.6, 0.01, 2.4), Color("3a2a54"))
						_outline(d, at, Vector2(3.3, 2.1), 0.08, Color("b86ad0"))
				20, 21:  # keep out of the box
					if pick % 2 == 0 and _clear(arena, Rect2(at - Vector2(1.7, 1.7), Vector2(3.4, 3.4))):
						for i in 12:
							for side: float in [-1.5, 1.5]:
								var stripe := Color("e0b030") if i % 2 else Color("1c1e22")
								d.box(Vector3(at.x - 1.375 + i * 0.25, 0.016, at.y + side), Vector3(0.25, 0.008, 0.2), stripe)
								d.box(Vector3(at.x + side, 0.016, at.y - 1.375 + i * 0.25), Vector3(0.2, 0.008, 0.25), stripe)
						if part.rank == 20:
							d.lit(Vector3(at.x, 0.02, at.y), Vector3(0.7, 0.01, 0.7), Color("7fa8ff"), 1.0)
				10:
					if _clear(arena, Rect2(at - Vector2(2.7, 1.8), Vector2(5.4, 3.6))):
						RoomBuilder.box(parent, Rect2(at - Vector2(2.7, 1.8), Vector2(5.4, 3.6)), 0.0, 0.022, Color("b08a4a"))
						Surface.box(parent, Rect2(at - Vector2(2.5, 1.6), Vector2(5.0, 3.2)), 0.022, 0.006, "tiles", Color("7a2434"), 0.4, 0.0, 0.3)


static func _outline(d: Detail, at: Vector2, size: Vector2, line: float, color: Color) -> void:
	for side: float in [-0.5, 0.5]:
		d.box(Vector3(at.x, 0.018, at.y + side * size.y), Vector3(size.x + line, 0.008, line), color)
		d.box(Vector3(at.x + side * size.x, 0.018, at.y), Vector3(line, 0.008, size.y + line), color)


## A bolted hatch over a fuel channel, with light in the gap.
static func _core_hatch(d: Detail, arena: Arena, at: Vector2) -> void:
	if not _clear(arena, Rect2(at - Vector2(1.6, 1.6), Vector2(3.2, 3.2))):
		return
	var here := Vector3(at.x, 0, at.y)
	d.rod(here + Vector3(0, 0.006, 0), 1.6, 0.012, Color("2a3028"))
	for i in 24:
		var turn := i * TAU / 24.0
		var out := Vector3(sin(turn), 0, cos(turn))
		if i % 2:
			d.box(here + out * 1.42 + Vector3(0, 0.016, 0), Vector3(0.24, 0.008, 0.24), Color("d8b030"), turn)
		d.lit(here + out * 1.12 + Vector3(0, 0.018, 0), Vector3(0.16, 0.008, 0.16), Color("8fe858"), 0.7)
	d.rod(here + Vector3(0, 0.018, 0), 0.96, 0.03, Color("5c6856"))
	for i in 3:
		d.box(here + Vector3(0, 0.036, 0), Vector3(1.6, 0.01, 0.1), Color("434d40"), i * PI / 3.0)


## Bare feet, going one way only.
static func _footprints(d: Detail, arena: Arena, from: Vector2) -> void:
	var way := Vector2.RIGHT.rotated((absi(hash(from)) % 8) * PI / 4.0)
	for i in 16:
		var at := from + way * (i * 0.55 - 4.0) + way.orthogonal() * ((0.15 if i % 2 else -0.15) + sin(i * 0.7) * 0.3)
		if not _clear(arena, Rect2(at - Vector2(0.2, 0.2), Vector2(0.4, 0.4))):
			continue
		var turn := -way.angle()
		d.box(Vector3(at.x, 0.012, at.y), Vector3(0.2, 0.006, 0.1), Color("6e727a"), turn + (0.2 if i % 2 else -0.2))
		d.box(Vector3(at.x + way.x * 0.15, 0.012, at.y + way.y * 0.15), Vector3(0.07, 0.006, 0.12), Color("6e727a"), turn + (0.2 if i % 2 else -0.2))


# --- On top of walls and at their feet --------------------------------------------

static func thing(d: Detail, what: String, at: Vector3, pick: int, wall: Color) -> void:
	var turn := (pick % 13) * 0.24
	match what:
		"insulator":
			d.box(at + Vector3(0, 0.05, 0), Vector3(1.3, 0.1, 0.5), Color("4a545e"))
			for x: float in [-0.45, 0.0, 0.45]:
				_insulator(d, at + Vector3(x, 0.1, 0), 0.5)
			d.box(at + Vector3(0, 0.66, 0), Vector3(1.2, 0.04, 0.05), Color("c88a50"))
		"beams":  # what held the roof up
			for i in 3:
				d.box(at + Vector3(i * 0.22 - 0.22, 0.12 + i * 0.09, 0), Vector3(1.5 - i * 0.2, 0.14, 0.16), Color("221c1a").lightened(i * 0.03), turn + i * 0.7, 0.0)
		"ash":
			d.rod(at + Vector3(0, 0.05, 0), 0.44, 0.1, Color("6a6462"))
			d.rod(at + Vector3(0.05, 0.13, 0), 0.27, 0.1, Color("827c78"))
			if pick % 3 == 0:
				d.lit(at + Vector3(0.08, 0.18, 0.04), Vector3(0.14, 0.04, 0.1), Color("ff6a24"), 1.5)
		"dummy":  # a shop dummy that stood too close
			d.rod(at + Vector3(0, 0.03, 0), 0.24, 0.06, STEEL)
			d.rod(at + Vector3(0, 0.36, 0), 0.03, 0.62, STEEL)
			d.box(at + Vector3(0, 0.9, 0), Vector3(0.4, 0.56, 0.24), Color("d0b4a0") if pick % 2 else Color("4a3c36"), turn)
			d.rod(at + Vector3(0, 1.28, 0), 0.1, 0.24, Color("d0b4a0"))
		"drip":  # nobody at the other end
			d.box(at + Vector3(0, 0.05, 0), Vector3(0.44, 0.05, 0.06), STEEL, turn)
			d.box(at + Vector3(0, 0.05, 0), Vector3(0.06, 0.05, 0.44), STEEL, turn)
			d.rod(at + Vector3(0, 0.78, 0), 0.022, 1.46, STEEL)
			d.box(at + Vector3(0, 1.48, 0), Vector3(0.4, 0.04, 0.04), STEEL, turn)
			d.box(at + Vector3(0.13, 1.28, 0), Vector3(0.18, 0.3, 0.07), Color("c8e8d8"), turn)
		"microphone":
			d.rod(at + Vector3(0, 0.03, 0), 0.2, 0.05, DARK)
			d.rod(at + Vector3(0, 0.66, 0), 0.025, 1.24, STEEL)
			d.rod(at + Vector3(0, 1.36, 0), 0.09, 0.24, Color("d0d4dc"))
			d.lit(at + Vector3(0, 1.22, 0), Vector3(0.12, 0.03, 0.12), Color("ff5a6a"), 1.6)
		"spool":
			for side: float in [-0.2, 0.2]:
				d.rod(at + Vector3(0, 0.32, side), 0.32, 0.06, WOOD, "z")
			d.rod(at + Vector3(0, 0.32, 0), 0.22, 0.36, [Color("2c3038"), Color("a83a34"), Color("3a6a9a")][pick % 3] as Color, "z")
		"ingots":
			for i in 5:
				d.box(at + Vector3((i % 3) * 0.26 - 0.26 + (i / 3) * 0.13, 0.07 + (i / 3) * 0.14, 0), Vector3(0.22, 0.13, 0.5), Color("b0a69c").darkened(i % 2 * 0.14))
		"ladle":
			d.rod(at + Vector3(0, 0.24, 0), 0.26, 0.42, Color("5a4a42"))
			d.rod(at + Vector3(0, 0.45, 0), 0.21, 0.03, Color("8a827c"))
			d.box(at + Vector3(0.5, 0.4, 0), Vector3(0.6, 0.05, 0.05), Color("8a5a3a"))
		"coal":
			for i in 9:
				var big := 0.14 + (pick / (i + 2)) % 4 * 0.03
				d.box(at + Vector3(sin(i * 1.7) * 0.3, big * 0.45 + (0.12 if i < 3 else 0.0), cos(i * 1.7) * 0.24), Vector3.ONE * big, Color("2a2826").lightened(i % 3 * 0.05), i * 1.1, 0.4)
		"chimney":
			d.rod(at + Vector3(0, 0.6, 0), 0.26, 1.2, Color("7a4a38"))
			for up: float in [0.1, 0.7, 1.18]:
				d.rod(at + Vector3(0, up, 0), 0.31, 0.08, Color("4a3630"))
			d.rod(at + Vector3(0, 1.23, 0), 0.2, 0.03, Color("120e0c"))
		"stack":  # a cooling tower, small
			for ring: Array in [[0.1, 0.52], [0.3, 0.44], [0.5, 0.38], [0.7, 0.36], [0.9, 0.4]]:
				d.rod(at + Vector3(0, ring[0], 0), ring[1], 0.21, Color("a8ac9c").darkened(ring[0] * 0.12))
			d.lit(at + Vector3(0, 1.01, 0), Vector3(0.36, 0.02, 0.36), Color("8fe858"), 0.8)
		"cask":
			d.rod(at + Vector3(0, 0.34, 0), 0.27, 0.68, Color("d8b030"))
			for up: float in [0.08, 0.34, 0.62]:
				d.rod(at + Vector3(0, up, 0), 0.29, 0.05, Color("2a2e28"))
			d.lit(at + Vector3(0, 0.69, 0), Vector3(0.16, 0.02, 0.16), Color("b8ff70"), 1.2)
		"dish":  # turned to the sky, listening
			d.rod(at + Vector3(0, 0.26, 0), 0.07, 0.52, DARK)
			for i in 4:
				d.rod(at + Vector3(0, 0.5 + i * 0.055, 0), 0.2 + i * 0.13, 0.06, Color("d0b8bc").darkened(0.24 - i * 0.07))
			d.rod(at + Vector3(0, 0.7, 0), 0.52, 0.02, Color("b89ca2"))
			d.rod(at + Vector3(0, 0.715, 0), 0.26, 0.015, Color("8e747a"))
			d.rod(at + Vector3(0, 0.86, 0), 0.025, 0.36, STEEL)
			d.lit(at + Vector3(0, 1.06, 0), Vector3(0.08, 0.08, 0.08), Color("ff5a6c"), 2.0)
		"aerial":
			for i in 3:
				d.rod(at + Vector3(i * 0.4 - 0.4, 0.5 + i % 2 * 0.25, 0), 0.025, 1.0 + i % 2 * 0.5, STEEL)
				d.lit(at + Vector3(i * 0.4 - 0.4, 1.02 + i % 2 * 0.5, 0), Vector3(0.06, 0.06, 0.06), Color("ff5a6c"), 2.2)
			d.box(at + Vector3(0, 0.6, 0), Vector3(0.9, 0.03, 0.03), STEEL)
		"handset":  # off the hook
			d.box(at + Vector3(0, 0.1, 0), Vector3(0.36, 0.2, 0.3), Color("8a2a34"), turn)
			d.box(at + Vector3(0.3, 0.04, 0.12), Vector3(0.34, 0.07, 0.09), DARK, turn + 0.9)
		"wedges":  # sound foam
			for i in 6:
				var k := at + Vector3((i % 3) * 0.34 - 0.34, 0, (i / 3) * 0.34 - 0.17)
				d.box(k + Vector3(0, 0.06, 0), Vector3(0.32, 0.12, 0.32), Color("6a6a88"))
				d.box(k + Vector3(0, 0.16, 0), Vector3(0.32, 0.12, 0.19), Color("8a8aac"))
				d.box(k + Vector3(0, 0.26, 0), Vector3(0.32, 0.1, 0.08), Color("a8a8cc"))
		"cotton":
			for i in 7:
				d.box(at + Vector3(sin(i * 1.9) * 0.2, 0.08 + i % 3 * 0.07, cos(i * 1.9) * 0.15), Vector3(0.22, 0.16, 0.2), Color("d8d8e4").darkened(i % 3 * 0.07), i * 0.8, i * 0.4)
		"speaker":  # lying on its face
			d.box(at + Vector3(0, 0.17, 0), Vector3(0.5, 0.34, 0.8), Color("34343f"), turn)
			d.box(at + Vector3(0, 0.345, 0), Vector3(0.36, 0.01, 0.5), Color("50505e"), turn)
		"clock":  # stopped
			d.rod(at + Vector3(0, 0.05, 0), 0.28, 0.08, Color("6a5a48"))
			d.rod(at + Vector3(0, 0.095, 0), 0.24, 0.02, Color("dcd8cc"))
			d.box(at + Vector3(0.06, 0.11, 0), Vector3(0.16, 0.01, 0.03), DARK)
			d.box(at + Vector3(0, 0.11, -0.05), Vector3(0.03, 0.01, 0.12), DARK)
		"bulbs":
			for i in 8:
				var k := at + Vector3(sin(i * 2.2) * 0.28, 0.06, cos(i * 2.2) * 0.2)
				d.box(k, Vector3(0.12, 0.12, 0.12), Color("b8bcc4").darkened(i % 3 * 0.15), i * 0.7, 0.6)
				d.box(k + Vector3(0.09, -0.01, 0.02), Vector3(0.08, 0.06, 0.06), Color("8a7448"), i * 0.7)
		"deadlamp":
			d.rod(at + Vector3(0, 0.04, 0), 0.2, 0.08, DARK)
			d.rod(at + Vector3(0, 0.36, 0), 0.03, 0.6, Color("5a5e66"))
			d.rod(at + Vector3(0, 0.72, 0), 0.24, 0.16, Color("70747c"))
			d.rod(at + Vector3(0, 0.82, 0), 0.15, 0.06, Color("5a5e66"))
		"files":
			for i in 3:
				d.box(at + Vector3((i % 2) * 0.5 - 0.25, 0.16 + (i / 2) * 0.32, 0), Vector3(0.44, 0.3, 0.36), Color("a88a5c").darkened(i % 2 * 0.12), turn * 0.2)
				d.box(at + Vector3((i % 2) * 0.5 - 0.25, 0.18 + (i / 2) * 0.32, 0.185), Vector3(0.2, 0.1, 0.02), Color("e8e0cc"), turn * 0.2)
		"globe":
			d.rod(at + Vector3(0, 0.04, 0), 0.2, 0.08, WOOD)
			d.rod(at + Vector3(0, 0.16, 0), 0.03, 0.2, BRASS)
			for ring: Array in [[0.28, 0.14], [0.37, 0.21], [0.46, 0.23], [0.55, 0.21], [0.64, 0.14]]:
				d.rod(at + Vector3(0, ring[0], 0), ring[1], 0.095, Color("3a7a9a") if int(ring[0] * 100) % 2 else Color("5a9468"))
		"trunk":
			_trunk(d, at, Vector3(0.72, 0.42, 0.46), [Color("6a3a2a"), Color("3a4a5a"), Color("5a2a3a")][pick % 3] as Color)
		"mask":  # one laughs, one doesn't
			d.box(at + Vector3(0, 0.03, 0), Vector3(0.34, 0.06, 0.42), Color("e0d8c8"), turn, 0.2)
			for x: float in [-0.08, 0.08]:
				d.box(at + Vector3(x, 0.07, -0.05), Vector3(0.07, 0.03, 0.05), DARK, turn, 0.2)
			d.box(at + Vector3(0.36, 0.03, 0.06), Vector3(0.32, 0.06, 0.4), Color("a83a48"), turn + 0.8, 0.2)
		"spotlight":
			d.box(at + Vector3(0, 0.04, 0), Vector3(0.44, 0.08, 0.44), DARK)
			d.rod(at + Vector3(0, 0.34, 0), 0.03, 0.56, DARK)
			d.box(at + Vector3(0, 0.66, 0.04), Vector3(0.34, 0.32, 0.5), Color("3a3438"), 0.0, 0.5)
			if pick % 3 == 0:
				d.lit(at + Vector3(0, 0.54, 0.28), Vector3(0.24, 0.2, 0.05), Color("ffd8a0"), 1.6)
		"fruit":
			d.box(at + Vector3(0, 0.13, 0), Vector3(0.62, 0.26, 0.42), Color("9a774c"))
			for i in 8:
				d.box(at + Vector3((i % 4) * 0.14 - 0.21, 0.29, (i / 4) * 0.17 - 0.09), Vector3(0.12, 0.11, 0.12), [Color("c84a30"), Color("d89a30"), Color("6a9a3a")][pick % 3] as Color, i * 0.6)
		"reel":  # newsprint
			d.rod(at + Vector3(0, 0.34, 0), 0.34, 0.68, Color("e0dac8"))
			d.rod(at + Vector3(0, 0.69, 0), 0.08, 0.02, WOOD)
		"bundles":
			for i in 4:
				d.box(at + Vector3((i % 2) * 0.44 - 0.22, 0.12 + (i / 2) * 0.24, 0), Vector3(0.38, 0.22, 0.46), Color("d0c8b4").darkened(i % 2 * 0.08), sin(pick + i) * 0.1)
				d.box(at + Vector3((i % 2) * 0.44 - 0.22, 0.12 + (i / 2) * 0.24, 0), Vector3(0.39, 0.225, 0.03), Color("4a4438"))
		"inks":
			for i in 3:
				d.rod(at + Vector3(i * 0.32 - 0.32, 0.17, i % 2 * 0.12), 0.13, 0.34, [Color("3ab0c8"), Color("c83a80"), Color("d8c030")][i])
				d.rod(at + Vector3(i * 0.32 - 0.32, 0.35, i % 2 * 0.12), 0.14, 0.03, DARK)
		"satchel":
			d.box(at + Vector3(0, 0.17, 0), Vector3(0.42, 0.34, 0.22), [Color("3a6aa0"), Color("b0483a"), Color("5a8a4a")][pick % 3] as Color, turn, 0.15)
			d.box(at + Vector3(0, 0.16, 0.12), Vector3(0.28, 0.18, 0.06), Color("d8c8a0"), turn, 0.15)
		"rope":
			for x: float in [-0.5, 0.5]:
				d.rod(at + Vector3(x, 0.03, 0), 0.14, 0.05, BRASS)
				d.rod(at + Vector3(x, 0.4, 0), 0.03, 0.74, BRASS)
				d.rod(at + Vector3(x, 0.79, 0), 0.055, 0.07, BRASS)
			for i in 5:
				d.box(at + Vector3(i * 0.2 - 0.4, 0.66 - (4 - (i - 2) * (i - 2)) * 0.035, 0), Vector3(0.22, 0.05, 0.05), Color("a8283a"))
		"moneybag":
			for x: float in [-0.18, 0.2]:
				d.box(at + Vector3(x, 0.16, 0), Vector3(0.34, 0.32, 0.3), Color("b8a888"), turn + x)
				d.box(at + Vector3(x, 0.36, 0), Vector3(0.14, 0.1, 0.14), Color("9a8a6c"), turn + x)
		"suitcases":
			_trunk(d, at, Vector3(0.7, 0.36, 0.44), [Color("8a4a34"), Color("3f5a78"), Color("7a3a4a")][pick % 3] as Color)
			_trunk(d, at + Vector3(0.05, 0.38, 0), Vector3(0.5, 0.26, 0.36), Color("a88450"))
		"palm":
			d.rod(at + Vector3(0, 0.18, 0), 0.22, 0.36, BRASS)
			d.rod(at + Vector3(0, 0.6, 0), 0.05, 0.6, WOOD)
			for i in 8:
				var out := Vector3(sin(i * PI / 4.0), 0, cos(i * PI / 4.0))
				d.box(at + out * 0.24 + Vector3(0, 0.94 - i % 2 * 0.08, 0), Vector3(0.12, 0.03, 0.52), Color("4a9a5a").darkened(i % 3 * 0.12), i * PI / 4.0, 0.35)


# --- On walls -------------------------------------------------------------------

## `at` is on the face of the wall, `along` says which way it runs.
static func hang(d: Detail, what: String, at: Vector2, along: bool, pick: int, wall: Color) -> void:
	var put := func(up: float, wide: float, high: float, out: float, color: Color, shift := 0.0, power := 0.0) -> void:
		var here := Vector3(at.x + (shift if along else out / 2.0), up, at.y + (out / 2.0 if along else shift))
		var size := Vector3(wide, high, out) if along else Vector3(out, high, wide)
		if power > 0.0:
			d.lit(here, size, color, power)
		else:
			d.box(here, size, color)
	match what:
		"scorched":  # a window the fire came out of
			put.call(0.72, 0.9, 0.8, 0.05, Color("0e0c0c"))
			for i in 3:
				put.call(1.2 + i * 0.12, 1.3 - i * 0.24, 0.13, 0.035, Color("1c1816").lightened(i * 0.03))
			for x: float in [-0.48, 0.48]:
				put.call(0.72, 0.09, 0.86, 0.08, Color("3a2c26"), x)
			put.call(0.7, 0.9, 0.07, 0.08, Color("3a2c26"))
			if pick % 3 == 0:
				put.call(0.38, 0.6, 0.05, 0.07, Color("ff6420"), 0.0, 1.5)
		"display":  # a shop window, and someone who never left it
			put.call(0.72, 1.5, 1.16, 0.06, Color("b8a078"))
			put.call(0.72, 1.36, 1.02, 0.07, Color("241c22"))
			for x: float in [-0.34, 0.3]:
				put.call(0.66, 0.24, 0.5, 0.14, [Color("a83a50"), Color("4a7a8a"), Color("b08a3a")][(pick + int(x * 9)) % 3] as Color, x)
				put.call(1.02, 0.14, 0.18, 0.14, Color("d0b4a0"), x)
			put.call(1.2, 1.2, 0.04, 0.09, Color("ffc890"), 0.0, 1.2)
		"lightbox":  # an X-ray, still lit
			put.call(0.95, 0.86, 0.66, 0.08, STEEL)
			put.call(0.95, 0.74, 0.54, 0.09, Color("a8e8f0"), 0.0, 1.0)
			put.call(0.95, 0.05, 0.42, 0.1, Color("24404a"))
			for i in 4:
				put.call(1.08 - i * 0.09, 0.34 - i * 0.02, 0.035, 0.1, Color("24404a"))
		"curtain":  # around a bed
			put.call(1.3, 1.5, 0.05, 0.3, STEEL)
			for i in 7:
				put.call(0.72, 0.2, 1.08 - (pick >> i) % 3 * 0.12, 0.2 + i % 2 * 0.08, Color("7ab0a4") if i % 2 else Color("8cc4b6"), i * 0.21 - 0.63)
		"jacks":  # one wall of sockets for one part of town
			put.call(0.72, 1.4, 1.2, 0.12, Color("5c3c28"))
			put.call(0.78, 1.26, 0.94, 0.13, Color("241f1c"))
			for i in 8:
				for j in 5:
					var on := (pick >> (i + j)) % 6 == 0
					put.call(0.42 + j * 0.18, 0.06, 0.06, 0.15, Color("ffc45a") if on else BRASS, i * 0.15 - 0.525, 1.7 if on else 0.0)
			for i in 3:
				put.call(0.6 + i * 0.14, 0.5, 0.035, 0.19, [Color("a8443a"), Color("4a7a5a"), Color("c0a060")][i] as Color, (pick >> i) % 5 * 0.12 - 0.24)
		"onair":
			put.call(1.0, 1.1, 0.42, 0.1, Color("2a1c24"))
			put.call(1.0, 0.98, 0.3, 0.11, Color("ff3a58"), 0.0, 1.5)
			for i in 5:
				put.call(1.0, 0.1, 0.17, 0.12, Color("fff0f0"), i * 0.18 - 0.36, 1.2)
		"foam":  # nothing said in here gets out
			for i in 5:
				for j in 4:
					put.call(0.24 + j * 0.3, 0.27, 0.27, 0.06 + (i + j) % 2 * 0.07, Color("4a4058") if (i + j) % 2 else Color("5c506c"), i * 0.3 - 0.6)
		"dials":
			put.call(0.76, 1.4, 1.0, 0.14, Color("7a705a"))
			for i in 3:
				put.call(0.94, 0.34, 0.34, 0.16, Color("e8e0c8"), i * 0.44 - 0.44)
				put.call(0.97, 0.03, 0.16, 0.17, Color("b8342a"), i * 0.44 - 0.44 + (pick >> i) % 3 * 0.05 - 0.05)
				put.call(0.5, 0.2, 0.1, 0.17, Color("ffd070") if (pick >> i) % 3 else Color("ff5a3a"), i * 0.44 - 0.44, 1.5)
		"outlet":  # a pipe out of the wall, and what came out of it
			put.call(0.86, 0.66, 0.66, 0.2, Color("6a706a"))
			put.call(0.86, 0.46, 0.46, 0.22, Color("0c1412"))
			put.call(0.36, 0.34, 0.66, 0.05, Color("2f8a70"))
			put.call(0.12, 0.7, 0.2, 0.056, Color("38a084"))
		"switchgear":
			put.call(0.66, 1.3, 1.3, 0.3, Color("7a8890"))
			for x: float in [-0.32, 0.32]:
				put.call(0.62, 0.56, 1.06, 0.33, Color("5e6c76"), x)
				put.call(1.0, 0.3, 0.18, 0.35, Color("16202a"), x)
				put.call(0.99, 0.05 + (pick + int(x * 4)) % 3 * 0.07, 0.05, 0.36, Color("ffb13c") if pick % 3 else Color("6fe0ff"), x, 1.5)
				put.call(0.6, 0.05, 0.2, 0.4, Color("d83a30"), x + 0.14)
		"breakers":
			put.call(0.8, 1.1, 0.8, 0.1, Color("4a565e"))
			for i in 8:
				put.call(0.98 if i < 4 else 0.62, 0.12, 0.22, 0.15, Color("d0d4d4") if (pick >> i) % 3 else Color("d83a30"), (i % 4) * 0.25 - 0.375)
		"bolt":  # high voltage
			put.call(0.9, 0.56, 0.56, 0.03, Color("e8c030"))
			put.call(1.0, 0.09, 0.22, 0.045, Color("16181c"), 0.05)
			put.call(0.9, 0.2, 0.06, 0.045, Color("16181c"))
			put.call(0.79, 0.09, 0.2, 0.045, Color("16181c"), -0.05)
		"furnace":  # an open door and cold ash. One in a few still has embers
			put.call(0.62, 1.4, 1.24, 0.28, Color("6a463a"))
			put.call(1.28, 1.56, 0.14, 0.34, Color("8a6450"))
			put.call(0.56, 0.82, 0.76, 0.3, Color("100c0a"))
			put.call(0.24, 0.8, 0.14, 0.36, Color("8c867e"))
			put.call(0.6, 0.1, 0.8, 0.56, Color("4a3a34"), 0.5)
			if pick % 3 == 0:
				for i in 4:
					put.call(0.33, 0.1, 0.06, 0.34, Color("ff6a1c"), i * 0.18 - 0.27, 1.6)
		"gloves":
			put.call(1.16, 1.0, 0.05, 0.08, Color("4a3a34"))
			for i in 3:
				put.call(0.94, 0.17, 0.32, 0.08, Color("c89a5a").darkened(i * 0.12), i * 0.32 - 0.32)
				put.call(0.9, 0.06, 0.12, 0.08, Color("c89a5a").darkened(i * 0.12), i * 0.32 - 0.21)
		"chains":
			for i in 3:
				for j in 5 + (pick >> i) % 3:
					put.call(1.3 - j * 0.14, 0.05 if j % 2 else 0.09, 0.12, 0.08, Color("8a7a70"), i * 0.22 - 0.22)
		"trefoil":
			put.call(0.92, 0.6, 0.6, 0.03, Color("e8c030"))
			put.call(0.92, 0.1, 0.1, 0.05, Color("16181c"))
			put.call(0.78, 0.13, 0.16, 0.045, Color("16181c"))
			for x: float in [-0.16, 0.16]:
				put.call(1.03, 0.16, 0.13, 0.045, Color("16181c"), x)
		"wave":  # one signal, still going
			put.call(0.88, 0.96, 0.56, 0.07, Color("2a2026"))
			for i in 11:
				put.call(0.88 + sin(i * 1.3 + pick) * 0.14, 0.055, 0.05 + absf(sin(i * 0.9 + pick)) * 0.1, 0.085, Color("ff6f7f"), i * 0.078 - 0.39, 1.5)
		"horn":  # a loudspeaker, stuffed
			put.call(1.02, 0.5, 0.4, 0.16, Color("5a5a6e"))
			put.call(1.02, 0.3, 0.24, 0.22, Color("d8d8e4"))
		"ear":  # nothing to hear
			put.call(0.92, 0.52, 0.52, 0.03, Color("8f8fb0"))
			put.call(0.92, 0.16, 0.3, 0.045, Color("2a2a38"))
			put.call(0.92, 0.56, 0.06, 0.05, Color("b84a5a"))
		"fuses":
			put.call(0.82, 0.7, 0.84, 0.1, Color("5a5e66"))
			put.call(0.82, 0.58, 0.72, 0.11, Color("1c1e22"))
			for i in 6:
				put.call(1.02 - (i / 3) * 0.32, 0.09, 0.22, 0.15, Color("c8c4b8") if (pick >> i) % 4 else Color("6a5a3c"), (i % 3) * 0.18 - 0.18)
			put.call(0.82, 0.05, 0.84, 0.44, Color("6a6e76"), 0.37)
		"drawers":  # a card catalogue
			put.call(0.66, 1.2, 1.24, 0.24, Color("6a4c34"))
			for i in 4:
				for j in 4:
					var open := (pick >> (i + j)) % 7 == 0
					put.call(0.2 + j * 0.3, 0.25, 0.24, 0.4 if open else 0.27, Color("94703f") if not open else Color("a88450"), i * 0.28 - 0.42)
					put.call(0.2 + j * 0.3, 0.08, 0.04, 0.42 if open else 0.29, BRASS, i * 0.28 - 0.42)
		"bookcase":
			put.call(0.68, 1.5, 1.32, 0.2, Color("4a3626"))
			for j in 3:
				put.call(0.16 + j * 0.42, 1.4, 0.05, 0.28, Color("7a5a3c"))
				for i in 10:
					var dice := absi(hash(at + Vector2(i, j)))
					if dice % 6:
						put.call(0.33 + j * 0.42 - dice % 3 * 0.02, 0.1, 0.3 - dice % 3 * 0.04, 0.26, [Color("9a4a40"), Color("4a6a96"), Color("8a8450"), Color("b08a58"), Color("5a7a64")][dice / 6 % 5] as Color, i * 0.135 - 0.61)
		"playbill":
			put.call(0.86, 0.7, 0.96, 0.04, BRASS)
			put.call(0.86, 0.6, 0.86, 0.05, Color("d8c8a8"))
			put.call(1.0, 0.4, 0.3, 0.06, [Color("a8283a"), Color("3a4a7a"), Color("2a2430")][pick % 3] as Color)
			for i in 3:
				put.call(0.72 - i * 0.09, 0.44 - i * 0.1, 0.04, 0.06, Color("3a2c28"))
		"awning":  # over a window with something left in it
			put.call(0.58, 1.3, 0.72, 0.05, Color("1a222b"))
			put.call(0.36, 1.1, 0.18, 0.08, Color("9a774c"))
			var stripe := [Color("c8483a"), Color("3f8a5a"), Color("d09a3a"), Color("3a78a8")][pick % 4] as Color
			for i in 7:
				put.call(1.14, 0.22, 0.09, 0.62, stripe if i % 2 else Color("e8e0d0"), i * 0.22 - 0.66)
				put.call(1.05, 0.22, 0.14, 0.64, stripe.darkened(0.2) if i % 2 else Color("c8c0b0"), i * 0.22 - 0.66)
		"roller":  # a shutter with someone's name on it
			for i in 7:
				put.call(0.12 + i * 0.16, 1.4, 0.13, 0.06, Color("7a828a").darkened(i % 2 * 0.12))
			var tag := Detail.NEON[pick % 4]
			for i in 5:
				put.call(0.56 + sin(i * 2.1 + pick) * 0.12, 0.2, 0.12, 0.075, tag.lerp(Color("7a828a"), 0.25), i * 0.2 - 0.4)
		"frontpage":
			put.call(0.82, 0.8, 1.06, 0.03, Color("e0dac8"))
			put.call(1.22, 0.66, 0.14, 0.04, Color("2a2a2e"))
			put.call(0.96, 0.66, 0.26, 0.04, Color("7a7a78"))
			for i in 4:
				for x: float in [-0.18, 0.18]:
					put.call(0.74 - i * 0.1, 0.3, 0.045, 0.04, Color("8a867c"), x)
		"blackboard":
			put.call(0.86, 1.5, 0.84, 0.05, WOOD)
			put.call(0.86, 1.4, 0.74, 0.06, Color("2c4a3c"))
			for i in 4:
				put.call(1.1 - i * 0.14, 0.5 + (pick >> i) % 4 * 0.16, 0.035, 0.07, Color("d8e0d4"), -0.18)
			put.call(0.46, 1.4, 0.04, 0.12, WOOD)
		"lockers":
			for i in 4:
				put.call(0.62, 0.34, 1.22, 0.22 if (pick >> i) % 5 else 0.16, Color("4a7a94") if (pick >> i) % 5 else Color("1c262e"), i * 0.36 - 0.54)
				put.call(1.04, 0.2, 0.05, 0.235, Color("24343e"), i * 0.36 - 0.54)
				put.call(0.62, 0.04, 0.12, 0.25, STEEL, i * 0.36 - 0.44)
		"drawing":  # a house, a sun, and nobody in front of it
			put.call(0.88, 0.7, 0.54, 0.03, Color("f0ece0"))
			put.call(0.8, 0.24, 0.2, 0.04, Color("c85a3a"), -0.08)
			put.call(0.94, 0.3, 0.07, 0.04, Color("8a3a34"), -0.08)
			put.call(1.02, 0.12, 0.12, 0.04, Color("e8c030"), 0.22)
			put.call(0.67, 0.6, 0.06, 0.04, Color("5a9a4a"))
		"column":
			put.call(0.1, 0.8, 0.2, 0.36, Color("cfc8c0"))
			put.call(0.72, 0.52, 1.2, 0.26, Color("b8b0aa"))
			for x: float in [-0.16, 0.0, 0.16]:
				put.call(0.72, 0.05, 1.1, 0.28, Color("8c8480"), x)
			put.call(1.36, 0.8, 0.18, 0.36, Color("cfc8c0"))
		"deposit":
			put.call(0.7, 1.4, 1.16, 0.08, Color("3a3640"))
			for i in 5:
				for j in 4:
					var open := (pick >> (i + j * 2)) % 9 == 0
					put.call(0.27 + j * 0.28, 0.24, 0.24, 0.09 if open else 0.12, Color("141218") if open else Color("a89468").darkened((pick >> i) % 3 * 0.08), i * 0.27 - 0.54)
		"door":  # a room, its number, and shoes nobody collected
			put.call(0.64, 0.94, 1.28, 0.05, BRASS.darkened(0.35))
			put.call(0.62, 0.8, 1.2, 0.07, Color("7a3a2c"))
			for up: float in [0.36, 0.88]:
				put.call(up, 0.56, 0.38, 0.096, Color("93503a"))
			put.call(1.14, 0.2, 0.1, 0.1, BRASS)
			put.call(0.6, 0.06, 0.06, 0.13, BRASS, 0.3)
			for x: float in [-0.06, 0.08]:
				put.call(0.05, 0.1, 0.1, 0.42, Color("1c1816"), x - 0.56)
		"mirror":
			put.call(0.84, 0.84, 1.0, 0.06, BRASS)
			put.call(0.84, 0.7, 0.86, 0.07, Color("8fa4b4"))
			put.call(0.98, 0.08, 0.4, 0.075, Color("c0d0dc"), 0.14)
