class_name Opening
extends CanvasLayer
## The opening: a picture in big pixels, and the beginning of the story scrolling under it. That takes half a minute.
## Then the picture goes dark, the logo comes up, and somebody turns it back on. Any key skips all of it.
## Plays when you make a new character, and from the title screen. design/make_opening.gd draws the picture.

const WIDE := 320
const TALL := 180
const PICTURE := 136  # the text has the rest
const LINE := 12
const SCROLL := 25.0  # seconds until the last line stands still
const HOLD := 3.2  # and until the picture goes dark
const DARK := 2.6  # how long that takes
const LOGO := 29.0  # when the first characters come up
const END := 39.6
const FADE := 1.3
const TEXT := [
	"Nobody remembers who ran this city.",
	"Everybody remembers the night it stopped.",
	"",
	"The lights went out at the Spire first.",
	"Then the docks. Then street after street,",
	"until the whole Grid was dead.",
	"",
	"One district still burns: Lantern Ward.",
	"Every night the dark comes a little closer.",
	"",
	"Under the streets lie the Cold Sites.",
	"And somewhere below them, a switch.",
	"",
	"Somebody turned it off.",
	"",
	"Someone's gotta turn it back on."]
const SIGNS := [[92, 93, 3, 15], [112, 86, 3, 11], [230, 92, 3, 13], [290, 101, 4, 22], [244, 108, 14, 5], [199, 98, 3, 16], [268, 92, 3, 14], [309, 92, 3, 12]]
const HERO := Vector2i(76, 48)
## Five columns for each letter, the lowest bit on top.
const LETTERS := {
	"A": "7E1111117E", "B": "7F49494936", "C": "3E41414122", "D": "7F4141221C", "E": "7F49494941", "F": "7F09090901", "G": "3E4149497A", "H": "7F0808087F", "I": "00417F4100", "J": "2040413F01",
	"K": "7F08142241", "L": "7F40404040", "M": "7F020C027F", "N": "7F0408107F", "O": "3E4141413E", "P": "7F09090906", "Q": "3E4151215E", "R": "7F09192946", "S": "4649494931", "T": "01017F0101",
	"U": "3F4040403F", "V": "1F2040201F", "W": "3F4038403F", "X": "6314081463", "Y": "0708700807", "Z": "6151494543",
	"a": "2054545478", "b": "7F48444438", "c": "3844444420", "d": "384444487F", "e": "3854545418", "f": "087E090102", "g": "0C5252523E", "h": "7F08040478", "i": "00447D4000", "j": "2040443D00",
	"k": "7F10284400", "l": "00417F4000", "m": "7C04180478", "n": "7C08040478", "o": "3844444438", "p": "7C14141408", "q": "081414187C", "r": "7C08040408", "s": "4854545420", "t": "043F444020",
	"u": "3C4040207C", "v": "1C2040201C", "w": "3C4030403C", "x": "4428102844", "y": "0C5050503C", "z": "4464544C44", ".": "0060600000", ",": "0050300000", ":": "0036360000", "'": "0005030000"}

var after := Callable()  # what comes next, once it is over
var time := 0.0
var over := false
var _stage := Control.new()
var _strip := Control.new()
var _logo := AsciiLogo.new()
var _switch := AudioStreamPlayer.new()
var _picture: Texture2D = preload("res://game/opening.png")
var _lines: Array[ImageTexture] = []
var _hint: ImageTexture
var _music := AudioStreamPlayer.new()
var _drops: Array[Vector3] = []  # where a drop falls, and how near it is


static func play(main: Node, then := Callable()) -> Opening:
	var o := Opening.new()
	o.after = then
	main.add_child(o)
	return o


static func length() -> float:
	return END


func _ready() -> void:
	layer = 60
	var black := ColorRect.new()
	black.color = Color("030308")
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(black)  # also keeps clicks away from what is behind
	for c: Control in [_stage, _strip]:
		c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.clip_contents = true
	_stage.draw.connect(_draw_stage)
	_strip.draw.connect(_draw_text)
	add_child(_stage)
	_stage.add_child(_strip)
	_strip.position = Vector2(0, PICTURE + 1)
	_strip.size = Vector2(WIDE, TALL - PICTURE - 2)
	add_child(_logo)
	_switch.stream = load("res://game/audio/power.res")
	_switch.bus = "Effects"
	_switch.volume_db = -4.0
	add_child(_switch)
	for line: String in TEXT:
		_lines.append(write(line))
	_hint = write("Any key to skip")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 150:
		_drops.append(Vector3(rng.randf() * (WIDE + 40), rng.randf() * PICTURE, rng.randf()))
	_music.stream = load("res://game/audio/opening.res")
	_music.bus = "Ambience"
	add_child(_music)
	_music.play()


## A line in the pixel letters, white, so it can be tinted.
static func write(text: String) -> ImageTexture:
	var columns: Array[int] = []
	for letter in text:
		if letter == " ":
			columns.append_array([0, 0, 0, 0] as Array[int])
			continue
		var code: String = LETTERS[letter]
		var own: Array[int] = []
		for i in 5:
			own.append(code.substr(i * 2, 2).hex_to_int())
		while own and own[0] == 0:
			own.pop_front()
		while own and own[-1] == 0:
			own.pop_back()
		columns.append_array(own)
		columns.append(0)
	var img := Image.create(maxi(1, columns.size()), 8, false, Image.FORMAT_RGBA8)
	for x in columns.size():
		for y in 8:
			if columns[x] >> y & 1:
				img.set_pixel(x, y, Color.WHITE)
	return ImageTexture.create_from_image(img)


func _input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo()
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
	if pressed and time > 0.25:  # not the click that brought you here
		finish()


func finish() -> void:
	if over:
		return
	over = true
	if after.is_valid():
		after.call()
	var tween := create_tween().set_parallel()
	tween.tween_property(_music, "volume_db", -50.0, 0.7)
	for c in get_children():
		if c is Control:
			tween.tween_property(c, "modulate:a", 0.0, 0.45)
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(false)
	tween.chain().tween_callback(queue_free)


func _process(delta: float) -> void:
	time += minf(delta, 0.1)
	var room := _stage.get_viewport_rect().size
	var by := minf(room.x / WIDE, room.y / TALL)
	_stage.scale = Vector2(by, by)
	_stage.position = ((room - Vector2(WIDE, TALL) * by) / 2.0).floor()
	if not over:
		_stage.modulate = Color.WHITE * clampf(minf(time / 1.2, 1.0 - (time - SCROLL - HOLD) / DARK), 0.0, 1.0)
		_stage.modulate.a = 1.0
		_logo.modulate.a = clampf((length() - time) / FADE, 0.0, 1.0)
	_logo.scale = Vector2(by, by) / 2.0
	_logo.position = _stage.position
	var before := _logo.time
	_logo.time = time - LOGO
	if before < AsciiLogo.ON and _logo.time >= AsciiLogo.ON:
		_switch.play()
	if _logo.time > 0.0:
		_logo.queue_redraw()
	_stage.visible = time < 1.0 or _stage.modulate.r > 0.0
	if _stage.visible:
		_stage.queue_redraw()
		_strip.queue_redraw()
	if time >= length():
		finish()


func _dot(x: float, y: float, w: float, h: float, c: Color) -> void:
	_stage.draw_rect(Rect2(floorf(x), floorf(y), w, h), c)


func _draw_stage() -> void:
	_stage.draw_texture(_picture, Vector2.ZERO)
	var beat := floorf(time * 10.0)
	# Neon with bad contacts
	for i in SIGNS.size():
		var s: Array = SIGNS[i]
		if sin(time * 0.9 + i * 2.1) > 0.55 and fposmod(sin(beat * 12.9 + i * 78.2) * 43758.5, 1.0) < 0.45:
			_dot(s[0] - 1, s[1] - 1, s[2] + 2, s[3] + 2, Color(0.03, 0.03, 0.08, 0.72))
	if fposmod(time, 2.0) > 1.0:  # the light on top of the tower
		_dot(212, 0, 5, 4, Color(0.05, 0.04, 0.1, 0.75))
	# The scarf
	var step := floorf(time * 9.0) / 9.0
	for k in 11:
		var y := HERO.y + 8 + roundf(sin(step * 6.5 - k * 0.75) * k * 0.2 + k * 0.12)
		_dot(HERO.x + 6 - k, y, 1, 3 if k < 5 else 2, Color("7a1c34"))
		_dot(HERO.x + 6 - k, y, 1, 1, Color("b8304a"))
	# Rain, on the beat of an old machine
	var fallen := floorf(time * 20.0) / 20.0
	for d in _drops:
		var y := fposmod(d.y + fallen * (110.0 + d.z * 90.0), PICTURE + 8.0) - 6.0
		var x := fposmod(d.x - fallen * (45.0 + d.z * 40.0), WIDE + 8.0)
		for k in 4 + int(d.z * 3.0):
			if y + k >= 0.0 and y + k < PICTURE:
				_dot(x - floorf(k / 2.0), y + k, 1, 1, Color(0.62, 0.68, 0.95, 0.13 + d.z * 0.16))
	var shown := clampf(minf(time - 1.0, 6.0 - time), 0.0, 1.0) * 0.55
	if shown > 0.0:
		_stage.draw_texture(_hint, Vector2(WIDE - _hint.get_width() - 6, 6), Color(0.8, 0.76, 0.9, shown))


func _draw_text() -> void:
	var from := _strip.size.y
	var to := 16.0 - (TEXT.size() - 1) * LINE
	var top := lerpf(from, to, clampf(time / SCROLL, 0.0, 1.0))
	for i in _lines.size():
		var y := roundf(top) + i * LINE
		if TEXT[i] == "" or y < -9.0 or y > _strip.size.y:
			continue
		# Fainter towards both edges, in three plain steps.
		var near := clampf(minf(y + 5.0, _strip.size.y - y) / 11.0, 0.0, 1.0)
		var shade := 1.0 if near >= 0.95 else 0.6 if near > 0.5 else 0.3
		var color := Color("ffd27a") if i == _lines.size() - 1 else Color("ffe8c0")
		_strip.draw_texture(_lines[i], Vector2(floorf((WIDE - _lines[i].get_width()) / 2.0), y), Color(color, shade))
