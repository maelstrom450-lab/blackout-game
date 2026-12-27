extends SceneTree
## Draws the picture of the opening, pixel by pixel, and writes game/opening.png:
## godot --headless --path . -s res://design/make_opening.gd
## Rain, scarf and flicker are added by game/opening.gd. The signs it prints belong in SIGNS there.

const W := 320
const H := 136
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const SKY := ["05050d", "090919", "100d27", "191139", "28164b", "3d1b58", "57215f", "742a62", "93395f"]
var img: Image
var rng := RandomNumberGenerator.new()
var placed: Array = []

func px(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < W and y < H:
		img.set_pixel(x, y, c)

func rect(x: int, y: int, w: int, h: int, c: Color) -> void:
	for j in h:
		for i in w:
			px(x + i, y + j, c)

func dith(x: int, y: int) -> float:
	return (BAYER[(y & 3) * 4 + (x & 3)] + 0.5) / 16.0

## Light around something, in dithered steps so it stays pixel art.
func glow(cx: float, cy: float, r: float, c: Color, power: float) -> void:
	for y in range(int(cy - r), int(cy + r) + 1):
		for x in range(int(cx - r), int(cx + r) + 1):
			if x < 0 or y < 0 or x >= W or y >= H: continue
			var k := 1.0 - Vector2(x - cx, (y - cy) * 1.25).length() / r
			if k <= 0.0: continue
			var s := floorf(k * k * 5.0 + dith(x, y)) / 5.0 * power
			if s > 0.0:
				px(x, y, img.get_pixel(x, y).lerp(c, minf(s, 0.9)))

func sign_up(x: int, y: int, w: int, h: int, c: Color) -> void:
	placed.append([x, y, w, h])
	glow(x + w / 2.0, y + h / 2.0, h * 0.95, c, 0.34)
	rect(x - 1, y - 1, w + 2, h + 2, Color("0b0a18"))
	for j in range(0, h, 4):
		for b in 3:
			for i in w:
				if rng.randf() < 0.62 or i == b: px(x + i, y + j + b, c if rng.randf() < 0.8 else c.lightened(0.5))

func _init() -> void:
	rng.seed = 77
	img = Image.create(W, H, false, Image.FORMAT_RGB8)
	var n := FastNoiseLite.new()
	n.seed = 5
	n.frequency = 0.035
	n.fractal_octaves = 3
	# Sky
	for y in H:
		for x in W:
			var t := y / 92.0 * 8.2 - absf(x - 205) / 320.0 * 3.4
			var cloud := n.get_noise_2d(x * 0.55, y * 2.6)
			t += cloud * 3.2 * clampf(1.3 - y / 110.0, 0.0, 1.0)
			px(x, y, Color(SKY[clampi(int(floorf(t + dith(x, y))), 0, 8)]))
	# Moon behind the clouds
	for y in range(6, 62):
		for x in range(228, 284):
			var d := Vector2(x - 256, y - 33).length()
			if d < 22.0:
				var cloud := n.get_noise_2d(x * 0.55, y * 2.6)
				var lit := 1.0 - (Vector2(x - 250, y - 28).length() / 30.0) + n.get_noise_2d(x * 3.0 + 400, y * 3.0) * 0.5
				var c: Color = [Color("4a3a70"), Color("6a5690"), Color("8f7cb0"), Color("b8a6cc")][clampi(int(lit * 3.4 + dith(x, y) * 0.8), 0, 3)]
				if cloud > 0.02 + dith(x, y) * 0.14: c = c.lerp(Color("28164b"), 0.72)
				px(x, y, c)
	glow(256, 33, 46, Color("6a4a90"), 0.16)
	# Far city
	var x := -3
	while x < W:
		var w := rng.randi_range(5, 12)
		var h := rng.randi_range(10, 30) + int(10 * exp(-pow((x - 215) / 60.0, 2)))
		rect(x, 98 - h, w, 60, Color("2a1a4c"))
		rect(x, 98 - h, 1, 60, Color("3b235c"))
		if rng.randf() < 0.3: rect(x + w / 2, 98 - h - rng.randi_range(3, 7), 1, 8, Color("2a1a4c"))
		for j in range(100 - h, 100, 3):
			for i in range(x + 2, x + w - 1, 2):
				if rng.randf() < 0.05: px(i, j, Color("9a5a7a"))
		x += w
	# The tower that owned the lights: stepped, huge, dead
	for s: Array in [[66, 72, 30], [54, 58, 44], [42, 42, 60], [30, 27, 75], [18, 16, 86], [8, 9, 93]]:
		var l := 214 - int(s[0] / 2)
		rect(l, s[1], s[0], s[2], Color("15102e"))
		rect(l, s[1], s[0], 1, Color("46306e"))
		rect(l + s[0] - 1, s[1], 1, s[2], Color("5a3a78"))
		rect(l + s[0] - 4, s[1] + 1, 3, s[2], Color("1f1740"))
	for j in range(20, 98, 3):
		var half := 6 if j < 28 else 12 if j < 43 else 18 if j < 59 else 24
		for i in range(214 - half, 214 + half, 3):
			px(i, j, Color("241b48"))
	rect(213, 20, 2, 76, Color("0a0818"))
	rect(214, 1, 1, 9, Color("2a2050"))
	px(214, 1, Color("ff4a4a"))
	glow(214, 1, 6, Color("ff4a4a"), 0.5)
	# Middle city, mostly dark
	x = 60
	var signs: Array = []
	while x < W:
		var w := rng.randi_range(9, 19)
		var h := rng.randi_range(18, 40)
		var top := 118 - h
		rect(x, top, w, 80, Color("110e28"))
		rect(x, top, w, 1, Color("33265a"))
		rect(x + w - 1, top, 1, 80, Color("0b0a1c"))
		if rng.randf() < 0.45: rect(x + 2, top - 3, rng.randi_range(3, 6), 3, Color("110e28"))
		if rng.randf() < 0.35:
			var a := x + rng.randi_range(2, w - 3)
			rect(a, top - 9, 1, 9, Color("1c1638"))
			px(a, top - 9, Color("c03a48"))
		for j in range(top + 3, 130, 3):
			for i in range(x + 2, x + w - 2, 3):
				var r := rng.randf()
				rect(i, j, 2, 1, Color("1d1a3c") if r > 0.045 else Color(["3fc8e8", "e85aa0", "ffb84a"][rng.randi() % 3]).darkened(0.15))
		if rng.randf() < 0.42 and not (x > 128 and x < 176): signs.append([x + rng.randi_range(1, w - 5), top + 5, 3, rng.randi_range(9, 16), Color(["ff3f98", "35d8f0", "8a5cff", "ff5a48"][rng.randi() % 4])])
		x += w
	for s: Array in signs: sign_up(s[0], s[1], s[2], s[3], s[4])
	# Fog between the streets
	for y in range(100, 126):
		for i in range(60, W):
			if dith(i, y) < 0.34 + n.get_noise_2d(i * 0.8, y * 3.0) * 0.7 - absf(y - 112) / 34.0: px(i, y, img.get_pixel(i, y).lerp(Color("4a2560"), 0.5))
	# The one quarter that is still lit
	glow(158, 104, 46, Color("ff9a3c"), 0.62)
	for b: Array in [[136, 100, 9], [145, 94, 8], [153, 89, 10], [163, 96, 8], [171, 101, 10]]:
		rect(b[0], b[1], b[2], 40, Color("3a1c22"))
		rect(b[0], b[1], b[2], 1, Color("ffb45a"))
		for j in range(b[1] + 2, 128, 3):
			for i in range(b[0] + 1, b[0] + b[2] - 1, 2):
				if rng.randf() < 0.78: px(i, j, Color(["ffd27a", "ffb347", "ff8a3c", "fff0b8"][rng.randi() % 4]))
	rect(157, 80, 1, 9, Color("5a2a24"))
	rect(156, 78, 3, 3, Color("ffe9a8"))
	glow(157, 79, 13, Color("ffd27a"), 0.7)
	# Near roofs
	x = 84
	while x < W + 10:
		var w := rng.randi_range(16, 32)
		var top := rng.randi_range(114, 126)
		rect(x, top, w, 40, Color("08081a"))
		rect(x, top, w, 1, Color("2b2450") if x < 120 or x > 190 else Color("8a4a34"))
		for j in range(top + 3, H, 4):
			for i in range(x + 3, x + w - 3, 5):
				rect(i, j, 3, 2, Color("12122a") if rng.randf() > 0.07 else Color("2fa8c0"))
		match rng.randi() % 3:
			0:
				rect(x + 4, top - 6, 7, 5, Color("08081a"))
				rect(x + 4, top - 7, 7, 1, Color("2b2450"))
				rect(x + 5, top - 1, 1, 2, Color("08081a"))
				rect(x + 9, top - 1, 1, 2, Color("08081a"))
			1:
				rect(x + 6, top - 12, 1, 12, Color("0c0c20"))
				rect(x + 3, top - 10, 7, 1, Color("0c0c20"))
				rect(x + 4, top - 7, 5, 1, Color("0c0c20"))
			2:
				rect(x + 5, top - 3, 9, 3, Color("08081a"))
		x += w
	sign_up(290, 101, 4, 22, Color("ff3f98"))
	sign_up(244, 108, 14, 5, Color("35d8f0"))
	sign_up(199, 98, 3, 16, Color("8a5cff"))
	sign_up(268, 92, 3, 14, Color("ff5a48"))
	sign_up(309, 92, 3, 12, Color("35d8f0"))
	# A patrol craft and its light
	for k in 40:
		for i in range(-int(k * 0.32), int(k * 0.32) + 1):
			var at := Vector2i(118 + i - int(k * 0.25), 37 + k)
			if dith(at.x, at.y) < 0.4 * (1.0 - k / 42.0): px(at.x, at.y, img.get_pixel(at.x, at.y).lerp(Color("a8c8e8"), 0.42))
	rect(113, 34, 12, 2, Color("07070f"))
	rect(116, 32, 6, 2, Color("0d0d1c"))
	px(113, 34, Color("ff4a4a"))
	px(124, 35, Color("7ff0ff"))
	px(118, 36, Color("eaf6ff"))
	_cliff(n)
	_lamp()
	_hero(76, 48)
	img.save_png("res://game/opening.png")
	print("SIGNS ", placed)
	quit()

func _cliff(n: FastNoiseLite) -> void:
	var top := func(i: int) -> int: return 85 + int(n.get_noise_2d(i * 3.0, 900) * 5.0) - (int((60 - i) * 0.13) if i < 60 else 0) if i < 66 else 86 + int(i > 103) + int(i > 107) * 2
	var slabs := FastNoiseLite.new()
	slabs.seed = 11
	slabs.noise_type = FastNoiseLite.TYPE_CELLULAR
	slabs.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	slabs.frequency = 0.075
	slabs.fractal_type = FastNoiseLite.FRACTAL_NONE
	var cell := func(i: int, y: int) -> float: return slabs.get_noise_2d(i * 1.5 + y * 0.5 + n.get_noise_2d(i * 3.0, y * 3.0) * 7.0, y * 0.62)
	for i in range(0, 116):
		for y in range(top.call(i), H):
			var edge := 111.0 - (y - 86) * 0.4 + floorf(n.get_noise_2d(y * 3.2, 300) * 9.0)
			if i > edge: continue
			var v: float = cell.call(i, y)
			var c: Color = [Color("06060d"), Color("0a0a15"), Color("0f0e1e"), Color("151329")][clampi(int((v + 1.0) * 2.0), 0, 3)]
			if y > 104 + dith(i, y) * 26: c = c.lerp(Color("05050c"), 0.6)
			if cell.call(i + 1, y) != v: c = Color("030308")
			elif cell.call(i - 1, y) != v and y < 126: c = c.lerp(Color("46325e"), 0.5 if i < 80 else 0.8)
			if y == top.call(i): c = Color("5a3c74") if i % 7 else Color("3a2a58")
			elif y == int(top.call(i)) + 1: c = Color("2b2148")
			if i > edge - 1.0: c = Color("a8604a") if y < 108 else Color("5a3448") if y < 122 else Color("2c2038")
			elif i > edge - 3.0: c = c.lerp(Color("5a3448"), 0.45)
			px(i, y, c)
	for i in range(0, 104, 2):  # wet grass
		if rng.randf() < 0.55:
			for k in rng.randi_range(1, 4): px(i - int(k > 2), int(top.call(i)) - k, Color("1a1630") if k < 3 else Color("4a3468"))

## A street lamp up here that went out with all the others.
func _lamp() -> void:
	for k in 46: px(24 + k / 14, 80 - k, Color("0a0a16"))
	for k in 46: px(25 + k / 14, 80 - k, Color("33284f") if k % 9 else Color("4a3a68"))
	rect(27, 33, 12, 2, Color("0a0a16"))
	rect(27, 32, 12, 1, Color("4a3a68"))
	rect(35, 35, 5, 2, Color("15142a"))
	px(37, 37, Color("3a3a5a"))

func _hero(ox: int, oy: int) -> void:
	var key := {"K": "04040a", "H": "17121f", "h": "3a2a44", "C": "12132a", "c": "20223f", "d": "2f3358", "O": "ff9a5a", "P": "b0527a", "S": "8a5a4c", "s": "c98a68", "G": "ffd27a", "W": "7a1c34", "w": "b8304a", "M": "c8d4e8", "m": "6a7690", "n": "3a4258", "B": "0a0a14", "b": "2a2a40"}
	var rows := [
		".............HHHH.........",
		"...........HHHHHhH........",
		"..........HHHHHHHhP.......",
		"..........HHHHHHHHO.......",
		"..........HHHHHKGGG.......",
		"..........HHHHHSssO.......",
		"...........HHHSSsO........",
		"............KKSsO.........",
		"......WWWWWWWWWWww........",
		"......WWWWWWWWWWWwO.......",
		"......WCWWWWWWWCccO.......",
		"......CCCCCCCCCCccdO......",
		".....CCCCCCCCCCCCnmMO.....",
		".....CCCKCCCCCCCCnmMO.....",
		".....CCCKCCCCCCcCnmMO.....",
		".....CCKKCCCCCCcCnmmO.....",
		".....CCKCCCCCCCcdKnnO.....",
		".....CCKCCCCCCCcdKmMO.....",
		".....CCKCCCCCCCcdKmMO.....",
		"......CKKKKKKKKKKKmMO.....",
		"......cCCCCCGGCCcdnmO.....",
		"......KCCCCCCCCCcdmMM.....",
		"......KCCCCCCCCCcdnmM.....",
		".....CCCCCCKCCCCcdOn......",
		"....CCCCCCCKCCCCccO.......",
		"...CCCCCCCCKCCCCccdO......",
		"..CCcCCCCCKKCCCCCcdO......",
		".CCcCCCCCCKKCCCCCcdO......",
		"CCcCCCCCCKBKBCCCCcdO......",
		"CcCCCC.CKBBKBBCCCcO.......",
		".CC.....BBBKBBbCCO........",
		"........BBB.BBbO..........",
		"........BBB.BBbO..........",
		"........BBb.BBbO..........",
		"........BBb.BBbO..........",
		".......BBBb.BBBbO.........",
		".......BBBBKBBBBbO........",
		"......KKKKKKKKKKKK........"]
	for y in rows.size():
		for x in (rows[y] as String).length():
			var c: String = rows[y][x]
			if key.has(c): px(ox + x, oy + y, Color(key[c]))
	# The big blade across the back
	for k in 27:
		var x := ox + 17 - int(k * 0.52)
		var y := oy + 3 + k
		if k < 6:
			px(x, y, Color("5a3428"))
			px(x + 1, y, Color("8a5a40"))
		elif k == 6:
			for i in range(-3, 5): px(x + i, y + int(i > 1), Color("9aa8c4") if i < 3 else Color("ff9a5a"))
		else:
			px(x - 1, y, Color("39415c"))
			px(x, y, Color("6d7a9c"))
			px(x + 1, y, Color("aab8d8"))
			px(x + 2, y, Color("e8f0ff") if k % 5 else Color("ffc890"))