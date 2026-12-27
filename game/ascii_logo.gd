class_name AsciiLogo
extends Control
## BLACKOUT in plain characters, over a city of the same. The O is a power switch.
## The characters find their places in the dark. Then the switch goes on, and the light runs out from it.

const COLUMNS := 80  # of 8 by 10 pixels
const WIDE := 640
const TALL := 360
const TOP := 8  # the row the letters start in
const ON := 4.6  # seconds until somebody turns it back on
const LETTERS := [
	["######.", "#######", "##...##", "##...##", "######.", "##...##", "##...##", "#######", "######."],
	["##.....", "##.....", "##.....", "##.....", "##.....", "##.....", "##.....", "#######", "#######"],
	["..###..", ".#####.", "##...##", "##...##", "#######", "#######", "##...##", "##...##", "##...##"],
	[".#####.", "#######", "##...##", "##.....", "##.....", "##.....", "##...##", "#######", ".#####."],
	["##...##", "##..##.", "##.##..", "####...", "###....", "####...", "##.##..", "##..##.", "##...##"],
	["...#...", ".#.#.#.", "##.#.##", "##.#.##", "##...##", "##...##", "##...##", "#######", ".#####."],
	["##...##", "##...##", "##...##", "##...##", "##...##", "##...##", "##...##", "#######", ".#####."],
	["#######", "#######", "..###..", "..###..", "..###..", "..###..", "..###..", "..###..", "..###.."]]
const SWITCH := 5  # which letter that is
const SIGNS := {"#": "147F147F14", "%": "2313086462", "@": "324979413E", "=": "1414141414", "+": "08083E0808", "/": "2010080402", "*": "14083E0814", "|": "00007F0000", "_": "4040404040", ":": "0036360000", ".": "0060600000", "-": "0808080808"}
const NOISE := "#%@=+/*|:-"

var time := 0.0
var _cells: Array[Dictionary] = []  # {at, sign, kind, when, away}
var _signs: Dictionary = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for s: String in SIGNS:
		var img := Image.create(5, 8, false, Image.FORMAT_RGBA8)
		for x in 5:
			var column := (SIGNS[s] as String).substr(x * 2, 2).hex_to_int()
			for y in 8:
				if column >> y & 1:
					img.set_pixel(x, y, Color.WHITE)
		_signs[s] = ImageTexture.create_from_image(img)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var left := int((COLUMNS - LETTERS.size() * 9 + 2) / 2.0)
	var heart := Vector2(left + SWITCH * 9 + 3, TOP + 4)
	var filled := {}
	for n in LETTERS.size():
		for y in 9:
			for x in 7:
				if LETTERS[n][y][x] == "#":
					filled[Vector2i(left + n * 9 + x, TOP + y)] = n
	for at: Vector2i in filled:
		_put(at, "#" if rng.randf() < 0.8 else "@" if rng.randf() < 0.5 else "%", "switch" if filled[at] == SWITCH else "letter", rng, heart)
		var under := at + Vector2i(1, 1)
		if not filled.has(under):
			_put(under, ":", "shadow", rng, heart)
	# The city below
	var ground := 31
	var x := 5
	while x < COLUMNS - 8:
		var w := rng.randi_range(5, 9)
		var h := rng.randi_range(3, 7) + int(4.0 * exp(-pow((x - heart.x) / 9.0, 2)))
		for i in range(1, w):
			_put(Vector2i(x + i, ground - h - 1), "_", "wall", rng, heart)
		for j in h:
			_put(Vector2i(x, ground - 1 - j), "|", "wall", rng, heart)
			_put(Vector2i(x + w, ground - 1 - j), "|", "wall", rng, heart)
			for i in range(2, w - 1, 2):
				_put(Vector2i(x + i, ground - 1 - j), ":" if rng.randf() < 0.6 else ".", "window" if rng.randf() < 0.45 else "wall", rng, heart)
		x += w + rng.randi_range(1, 2)
	for i in range(2, COLUMNS - 2):
		_put(Vector2i(i, ground), "=" if i % 7 else "+", "wall", rng, heart)


func _put(at: Vector2i, what: String, kind: String, rng: RandomNumberGenerator, heart: Vector2) -> void:
	_cells.append({"at": Vector2(at.x * 8 + 1, at.y * 10), "sign": what, "kind": kind, "when": rng.randf_range(0.2, 3.0), "away": Vector2(at.x - heart.x, (at.y - heart.y) * 1.3).length() * 0.03 + (rng.randf() * 0.9 if kind == "window" else 0.0)})


func _draw() -> void:
	var beat := int(time * 14.0)
	for i in _cells.size():
		var c: Dictionary = _cells[i]
		var age: float = time - c.when
		if age < 0.0:
			continue
		var what: String = c.sign
		if age < 0.6 and c.kind != "wall":  # still looking for its place
			what = NOISE[absi(hash(i * 31 + beat)) % NOISE.length()]
		var row := clampf((c.at.y / 10.0 - TOP) / 9.0, 0.0, 1.0)
		var dark: Color = {"letter": Color("4a3a72"), "switch": Color("5a4684"), "shadow": Color("211a38"), "wall": Color("2a2148"), "window": Color("2a2148")}[c.kind]
		var lit: Color = {"letter": Color("fff0b8").lerp(Color("ff8a3c"), row), "switch": Color("d8fbff").lerp(Color("35d8f0"), row), "shadow": Color("7a2c44"), "wall": Color("46325e"), "window": Color("ffb347")}[c.kind]
		var on := time - ON - (0.0 if c.kind == "switch" else 0.35 + float(c.away))
		var glow := clampf(on * 5.0, 0.0, 1.0)
		if c.kind == "switch" and on > 0.0 and on < 0.4 and int(on * 22.0) % 3 == 1:
			glow = 0.15  # it catches at the second try
		var color := dark.lerp(lit, glow)
		if on > 0.0 and on < 0.25 and glow > 0.5:
			color = color.lightened(0.5 * (1.0 - on * 4.0))
		color.a = clampf(age / 0.9, 0.0, 1.0)
		if c.kind in ["letter", "switch"]:  # a glow behind it, so the letters read as one piece
			draw_rect(Rect2(c.at - Vector2(1, 1), Vector2(8, 10)), Color(color, color.a * lerpf(0.12, 0.3, glow)))
		draw_texture(_signs[what], c.at, color)
