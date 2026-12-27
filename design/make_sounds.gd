extends SceneTree
## Makes every sound in the game from scratch and writes them to game/audio. Run it again after changing one:
## godot --headless --path . -s res://design/make_sounds.gd            (all)      -- hit swing    (only these)
## Prints how loud and how bright each one is, so they can be compared without a speaker.

const RATE := 32000
const SLOW := 16000  # for the long, dark backgrounds
const LOUD := {"opening": 0.12, "step": 0.10, "click": 0.10, "hover": 0.05, "tick": 0.14, "page": 0.14, "swing": 0.15, "swing_big": 0.2, "loot": 0.14, "raise": 0.13, "heavy": 0.3, "slam": 0.32, "shot": 0.3, "spike": 0.26, "hurt": 0.25, "death": 0.32}

var rng := RandomNumberGenerator.new()
var rate := RATE


func _init() -> void:
	var only := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://game/audio"))
	var all := {
		"swing_1": func() -> PackedFloat32Array: return whoosh(0.24, 420, 1900, 0.4),
		"swing_2": func() -> PackedFloat32Array: return whoosh(0.21, 520, 2300, 0.45),
		"swing_3": func() -> PackedFloat32Array: return whoosh(0.27, 360, 1650, 0.38),
		"swing_big_1": func() -> PackedFloat32Array: return add(whoosh(0.42, 180, 950, 0.5), whoosh(0.36, 600, 1500, 0.5), 0.0, 0.35),
		"swing_big_2": func() -> PackedFloat32Array: return add(whoosh(0.46, 150, 820, 0.52), whoosh(0.4, 500, 1300, 0.5), 0.0, 0.35),
		"hit_1": func() -> PackedFloat32Array: return blow(0.22, 170, 62, 900, 0.7),
		"hit_2": func() -> PackedFloat32Array: return blow(0.2, 190, 70, 1150, 0.75),
		"hit_3": func() -> PackedFloat32Array: return blow(0.24, 150, 55, 760, 0.65),
		"heavy_1": func() -> PackedFloat32Array: return add(blow(0.42, 130, 38, 620, 0.8), crunch(0.2, 1500), 0.012, 0.4),
		"heavy_2": func() -> PackedFloat32Array: return add(blow(0.46, 115, 34, 540, 0.8), crunch(0.24, 1250), 0.015, 0.4),
		"hurt_1": func() -> PackedFloat32Array: return add(blow(0.26, 120, 58, 420, 0.5), tone(0.2, 210, 120, 0.09), 0.0, 0.25),
		"hurt_2": func() -> PackedFloat32Array: return add(blow(0.28, 108, 52, 380, 0.5), tone(0.2, 190, 105, 0.09), 0.0, 0.25),
		"parry_1": func() -> PackedFloat32Array: return clang(0.5, 1180),
		"parry_2": func() -> PackedFloat32Array: return clang(0.46, 1390),
		"parry_3": func() -> PackedFloat32Array: return clang(0.55, 1010),
		"shot": pistol,
		"spike": func() -> PackedFloat32Array: return add(add(zap(), rise(0.26, 3400, 380, 1.4), 0.0, 0.5), blow(0.3, 170, 46, 900, 0.5), 0.0, 0.7),
		"slam": func() -> PackedFloat32Array: return add(add(blow(0.9, 105, 27, 420, 0.8), crunch(0.55, 800), 0.02, 0.5), rumble(0.9), 0.0, 0.5),
		"growl": growl,
		"death": func() -> PackedFloat32Array: return add(tone(1.5, 220, 46, 0.55), rumble(1.4), 0.0, 0.6),
		"fall": func() -> PackedFloat32Array: return add(blow(0.4, 90, 40, 300, 0.7), whoosh(0.2, 200, 600, 0.7), 0.0, 0.3),
		"step_1": func() -> PackedFloat32Array: return footstep(1.0),
		"step_2": func() -> PackedFloat32Array: return footstep(0.88),
		"step_3": func() -> PackedFloat32Array: return footstep(1.12),
		"step_4": func() -> PackedFloat32Array: return footstep(0.95),
		"mend": func() -> PackedFloat32Array: return chord([392.0, 493.9, 587.3, 784.0], 0.09, 0.75, 0.25),
		"buff": func() -> PackedFloat32Array: return add(rise(0.55, 260, 1040, 0.5), chord([1046.5, 1568.0], 0.12, 0.5, 0.18), 0.14, 0.35),
		"hex": func() -> PackedFloat32Array: return add(rise(0.7, 620, 130, 2.6), whoosh(0.6, 900, 240, 0.3), 0.0, 0.3),
		"barrier": func() -> PackedFloat32Array: return add(add(rise(0.8, 110, 220, 0.6), rise(0.8, 165.5, 331, 0.6), 0.0, 0.7), chord([1760.0, 2217.0], 0.05, 0.6, 0.12), 0.2, 0.2),
		"shout": shout,
		"rush": func() -> PackedFloat32Array: return add(whoosh(0.5, 200, 2600, 0.7), rumble(0.4), 0.0, 0.4),
		"zap": zap,
		"toxin": bubbles,
		"scan": func() -> PackedFloat32Array: return add(rise(0.5, 900, 2200, 0.2), chord([2200.0, 2200.0, 2800.0], 0.13, 0.12, 0.06), 0.1, 0.5),
		"recall": func() -> PackedFloat32Array: return add(rise(2.6, 90, 380, 1.0), rise(2.6, 135.4, 571, 1.4), 0.0, 0.5),
		"drone": rotors,
		"dispel": func() -> PackedFloat32Array: return add(whoosh(0.45, 3200, 500, 0.3), chord([1318.5, 988.0], 0.08, 0.4, 0.14), 0.03, 0.4),
		"loot": func() -> PackedFloat32Array: return add(crunch(0.09, 2600), chord([880.0, 1318.5], 0.06, 0.25, 0.07), 0.03, 0.55),
		"coins": func() -> PackedFloat32Array: return add(clang(0.2, 3300), clang(0.2, 3900), 0.05, 0.8),
		"page": func() -> PackedFloat32Array: return add(whoosh(0.2, 1400, 4200, 0.6), whoosh(0.16, 1800, 3600, 0.4), 0.13, 0.7),
		"click": func() -> PackedFloat32Array: return add(crunch(0.02, 3200), tone(0.05, 1500, 1100, 0.012), 0.0, 0.6),
		"tick": func() -> PackedFloat32Array: return add(crunch(0.03, 2400), tone(0.06, 1100, 900, 0.016), 0.0, 0.6),
		"raise": func() -> PackedFloat32Array: return chord([659.3, 987.8], 0.06, 0.28, 0.08),
		"quest": func() -> PackedFloat32Array: return chord([523.3, 659.3, 784.0], 0.1, 0.6, 0.2),
		"done": func() -> PackedFloat32Array: return chord([523.3, 659.3, 784.0, 1046.5], 0.11, 1.0, 0.32),
		"strike": func() -> PackedFloat32Array: return add(blow(0.7, 120, 32, 520, 0.8), chord([392.0, 587.3, 784.0, 1174.7, 1568.0], 0.075, 1.3, 0.4), 0.1, 0.75),
		"promotion": fanfare,
		"beacon": func() -> PackedFloat32Array: return add(rise(1.1, 130.8, 261.6, 0.4), chord([523.3, 784.0, 1046.5, 1568.0], 0.13, 1.1, 0.35), 0.35, 0.5),
		"power": func() -> PackedFloat32Array: return add(crunch(0.06, 1800), rise(0.6, 60, 120, 0.8), 0.03, 0.9),
		"door": door,
		"bell": func() -> PackedFloat32Array: return desk_bell(1.5, 1480),
		"alarm": alarm,
		"knife": func() -> PackedFloat32Array: return add(clang(0.45, 2350), whoosh(0.18, 1500, 5200, 0.6), 0.0, 0.5),
		"jingle": func() -> PackedFloat32Array: return music_box([1047.0, 1319.0, 1568.0, 1319.0, 2093.0]),
		"heart": func() -> PackedFloat32Array: return add(blow(0.2, 62, 40, 120, 0.2), blow(0.22, 55, 36, 110, 0.2), 0.24, 0.8),
	}
	for key: String in all:
		if only.is_empty() or key in only:
			_keep(key, (all[key] as Callable).call(), false)
	rate = SLOW
	var moods := {"mood_street": street, "mood_tunnel": tunnel, "mood_works": works, "mood_lab": lab, "mood_hall": hall, "mood_deep": deep}
	if only.is_empty() or "opening" in only:
		_keep("opening", opening(), false)
	for key: String in moods:
		if only.is_empty() or key in only:
			_keep(key, (moods[key] as Callable).call(), true)
	quit()


# --- Building blocks ------------------------------------------------------------------------

func blank(seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * rate))
	return out


## Lays one sound over another, some seconds in.
func add(a: PackedFloat32Array, b: PackedFloat32Array, at: float, share: float) -> PackedFloat32Array:
	var from := int(at * rate)
	if a.size() < from + b.size():
		a.resize(from + b.size())
	for i in b.size():
		a[from + i] += b[i] * share
	return a


## Noise through a moving band: what air does around a blade.
func whoosh(length: float, low: float, high: float, peak: float) -> PackedFloat32Array:
	var out := blank(length)
	var n := out.size()
	var band := 0.0
	var lows := 0.0
	for i in n:
		var x := i / float(n)
		var bow := sin(PI * pow(x, log(0.5) / log(peak)))
		var f := 2.0 * sin(PI * minf(lerpf(low, high, bow), rate * 0.16) / rate)
		lows += f * band
		var highs := rng.randf_range(-1, 1) - lows - 0.55 * band
		band += f * highs
		out[i] = band * pow(bow, 1.6)
	return out


## A body blow: a falling thump, and a short dull slap on top.
func blow(length: float, from: float, to: float, dull: float, slap: float) -> PackedFloat32Array:
	var out := blank(length)
	var phase := 0.0
	var smooth := 0.0
	var k := 1.0 - exp(-TAU * dull / rate)
	for i in out.size():
		var t := i / float(rate)
		phase += TAU * (to + (from - to) * exp(-t * 22.0)) / rate
		smooth += (rng.randf_range(-1, 1) - smooth) * k
		var body := sin(phase) * exp(-t * 5.0 / length) * minf(1.0, t * 900.0)
		out[i] = tanh((body + smooth * 3.2 * slap * exp(-t * 55.0)) * 1.5)
	return _ease_out(out)


## Grit: a burst of rough noise around one pitch.
func crunch(length: float, around: float) -> PackedFloat32Array:
	var out := blank(length)
	var band := 0.0
	var lows := 0.0
	var hold := 0.0
	var f := 2.0 * sin(PI * minf(around, rate * 0.16) / rate)
	for i in out.size():
		if i % 3 == 0:
			hold = rng.randf_range(-1, 1) * (1.0 if rng.randf() < 0.55 else 0.2)
		lows += f * band
		band += f * (hold - lows - 0.8 * band)
		out[i] = band * exp(-i / float(rate) * 5.5 / length)
	return out


func tone(length: float, from: float, to: float, fade: float) -> PackedFloat32Array:
	var out := blank(length)
	var phase := 0.0
	for i in out.size():
		var t := i / float(rate)
		phase += TAU * from * pow(to / from, t / length) / rate
		out[i] = (sin(phase) + 0.3 * sin(phase * 2.0) + 0.12 * sin(phase * 3.0)) * exp(-t / fade) * minf(1.0, t * 400.0)
	return _ease_out(out)


## Steel on steel. The overtones of a bar don't fit together, which is what makes it metal.
func clang(length: float, base: float) -> PackedFloat32Array:
	var out := blank(length)
	var parts := [[1.0, 1.0, 9.0], [1.58, 0.5, 12.0], [2.76, 0.75, 13.0], [4.12, 0.35, 19.0], [5.4, 0.4, 24.0], [8.1, 0.2, 36.0]]
	for i in out.size():
		var t := i / float(rate)
		var v := 0.0
		for p: Array in parts:
			if base * p[0] < rate * 0.45:
				v += sin(TAU * base * p[0] * t * (1.0 + 0.002 * sin(t * 40.0))) * p[1] * exp(-t * p[2])
		out[i] = v * 0.4 + rng.randf_range(-1, 1) * 0.7 * exp(-t * 240.0)
	return _ease_out(out)


## Soft bell notes one after the other.
func chord(notes: Array, apart: float, length: float, fade: float) -> PackedFloat32Array:
	var out := blank(apart * (notes.size() - 1) + length)
	for n in notes.size():
		var from := int(n * apart * rate)
		for i in int(length * rate):
			var t := i / float(rate)
			var f := TAU * float(notes[n]) * t
			out[from + i] += (sin(f + 0.9 * sin(f * 2.0) * exp(-t * 14.0)) + 0.25 * sin(f * 2.004)) * exp(-t / fade) * minf(1.0, t * 180.0) * 0.4
	return _ease_out(out)


## A gliding synth swell with a little beating in it.
func rise(length: float, from: float, to: float, wobble: float) -> PackedFloat32Array:
	var out := blank(length)
	var a := 0.0
	var b := 0.0
	for i in out.size():
		var x := i / float(out.size())
		var f := from * pow(to / from, smoothstep(0.0, 1.0, x)) * (1.0 + 0.01 * wobble * sin(TAU * 7.0 * x * length))
		a += TAU * f / rate
		b += TAU * f * 1.007 / rate
		out[i] = (sin(a) + sin(b) + 0.35 * sin(a * 2.0) + 0.2 * sin(b * 3.0)) * sin(PI * pow(x, 0.6)) * 0.4
	return out


func rumble(length: float) -> PackedFloat32Array:
	var out := blank(length)
	var a := 0.0
	var b := 0.0
	for i in out.size():
		a += (rng.randf_range(-1, 1) - a) * 0.02
		b += (a - b) * 0.04
		out[i] = b * 14.0 * exp(-i / float(rate) * 3.5 / length) * minf(1.0, i / 200.0)
	return _ease_out(out)


func _ease_out(out: PackedFloat32Array) -> PackedFloat32Array:
	var tail := mini(out.size() / 4, int(0.03 * rate))
	for i in tail:
		out[-1 - i] *= i / float(tail)
	return out


# --- One of a kind ----------------------------------------------------------------------------

func pistol() -> PackedFloat32Array:
	var out := add(blow(0.5, 240, 48, 2600, 1.0), whoosh(0.45, 1800, 300, 0.08), 0.0, 0.55)
	for i in int(0.012 * rate):
		out[i] += rng.randf_range(-1, 1) * 1.6 * (1.0 - i / (0.012 * rate))
	return add(out, rise(0.16, 2600, 420, 0.0), 0.0, 0.35)


func growl() -> PackedFloat32Array:
	var out := blank(1.1)
	var phase := 0.0
	var smooth := 0.0
	for i in out.size():
		var x := i / float(out.size())
		phase += TAU * (58.0 + 22.0 * sin(PI * x) + rng.randf_range(-9, 9)) / rate
		smooth += (rng.randf_range(-1, 1) - smooth) * 0.12
		var saw := fposmod(phase / TAU, 1.0) * 2.0 - 1.0
		out[i] = tanh((saw * (0.6 + 0.4 * sin(TAU * 27.0 * x)) + smooth * 1.1) * 1.4) * sin(PI * pow(x, 0.55)) * 0.8
	return _soften(out, 900.0)


func shout() -> PackedFloat32Array:
	var out := blank(0.8)
	var a := 0.0
	var b := 0.0
	for i in out.size():
		var x := i / float(out.size())
		var f := 118.0 + 46.0 * sin(PI * pow(x, 0.5))
		a += f / rate
		b += f * 1.5 / rate
		out[i] = tanh((fposmod(a, 1.0) + fposmod(b, 1.0) - 1.0) * 1.8) * minf(1.0, x * 22.0) * pow(1.0 - x, 1.3)
	return add(_soften(out, 1300.0), rumble(0.6), 0.0, 0.5)


func zap() -> PackedFloat32Array:
	var out := blank(0.32)
	var hold := 0.0
	var left := 0
	for i in out.size():
		if left <= 0:
			hold = rng.randf_range(-1, 1)
			left = rng.randi_range(2, 26)
		left -= 1
		var t := i / float(rate)
		out[i] = (hold * (1.0 if rng.randf() < 0.9 else 0.0) + 0.5 * sin(TAU * 110.0 * t)) * exp(-t * 11.0)
	return _ease_out(_soften(out, 5200.0))


func bubbles() -> PackedFloat32Array:
	var out := blank(0.6)
	for n in 9:
		var f := rng.randf_range(240, 620)
		out = add(out, tone(0.09, f, f * 1.9, 0.03), 0.04 + n * 0.05, 0.6)
	return out


func rotors() -> PackedFloat32Array:
	var out := blank(1.0)
	var a := 0.0
	for i in out.size():
		var x := i / float(out.size())
		a += lerpf(60.0, 190.0, minf(1.0, x * 2.2)) / rate
		out[i] = (tanh(sin(TAU * a) * 2.0) * 0.5 + 0.4 * sin(TAU * a * 4.02) + 0.2 * sin(TAU * a * 9.0)) * sin(PI * pow(x, 0.7))
	return _soften(out, 2600.0)


func fanfare() -> PackedFloat32Array:
	var out := add(chord([392.0, 523.3, 659.3, 784.0, 1046.5], 0.14, 1.6, 0.5), rise(1.9, 98, 196, 0.5), 0.0, 0.6)
	return add(out, chord([1568.0, 2093.0], 0.12, 1.0, 0.3), 0.72, 0.35)


func door() -> PackedFloat32Array:
	var out := blank(0.9)
	var smooth := 0.0
	for i in out.size():
		var t := i / float(rate)
		smooth += (rng.randf_range(-1, 1) - smooth) * 0.09
		out[i] = smooth * (1.0 + 0.5 * sin(TAU * 34.0 * t)) * minf(1.0, t * 12.0) * (1.0 if t < 0.72 else maxf(0.0, 1.0 - (t - 0.72) * 9.0))
	return add(out, blow(0.2, 120, 50, 700, 0.8), 0.7, 0.8)


func desk_bell(length: float, base: float) -> PackedFloat32Array:
	var out := blank(length)
	for i in out.size():
		var t := i / float(rate)
		out[i] = (sin(TAU * base * t) * exp(-t * 3.2) + 0.5 * sin(TAU * base * 2.71 * t) * exp(-t * 6.5) + 0.25 * sin(TAU * base * 5.2 * t) * exp(-t * 13.0) + rng.randf_range(-1, 1) * 0.35 * exp(-t * 300.0)) * 0.5
	return _ease_out(out)


func alarm() -> PackedFloat32Array:
	var out := blank(1.0)
	var a := 0.0
	for i in out.size():
		var t := i / float(rate)
		var high := fmod(t, 0.5) < 0.25
		a += (740.0 if high else 555.0) / rate
		out[i] = (tanh(sin(TAU * a) * 2.2) * 0.6 + 0.2 * sin(TAU * a * 0.5)) * minf(1.0, fmod(t, 0.25) * 90.0) * (1.0 if t < 0.85 else (1.0 - t) / 0.15)
	return _soften(out, 2400.0)


## A slightly sour little tune, a tooth of the comb at a time.
func music_box(notes: Array) -> PackedFloat32Array:
	var out := blank(0.0)
	for n in notes.size():
		out = add(out, desk_bell(0.7, float(notes[n]) * (1.0 + 0.006 * sin(n * 2.4))), n * 0.23, 0.7)
	return out


func footstep(pitch: float) -> PackedFloat32Array:
	var out := add(blow(0.12, 110.0 * pitch, 60.0 * pitch, 700.0 * pitch, 0.9), crunch(0.06, 2100.0 * pitch), 0.018, 0.35)
	return _soften(out, 2400.0)


func _soften(out: PackedFloat32Array, above: float) -> PackedFloat32Array:
	var k := 1.0 - exp(-TAU * above / rate)
	var a := 0.0
	var b := 0.0
	for i in out.size():
		a += (out[i] - a) * k
		b += (a - b) * k
		out[i] = b
	return out


# --- Backgrounds: twelve seconds that run in a circle ---------------------------------------------

const ROUND := 12.0


## Slow noise that ends where it began. Lower `above` is darker.
func air(above: float, swells: Array) -> PackedFloat32Array:
	var over := int(1.5 * rate)
	var n := int(ROUND * rate)
	var raw := blank(ROUND + 1.5)
	for i in raw.size():
		raw[i] = rng.randf_range(-1, 1)
	raw = _soften(raw, above)
	for i in over:
		var x := i / float(over)
		raw[i] = raw[i] * sqrt(x) + raw[n + i] * sqrt(1.0 - x)
	raw.resize(n)
	for i in n:
		var t := i / float(n)
		var level := 1.0
		for s: Array in swells:  # [how many in one round, how deep, where it starts]
			level *= 1.0 - s[1] * (0.5 + 0.5 * sin(TAU * (t * s[0] + s[2])))
		raw[i] *= level
	return raw


## A steady note. Its pitch is nudged so whole waves fit into one round.
func hum(pitch: float, strength: float, beats := 0.0) -> PackedFloat32Array:
	var n := int(ROUND * rate)
	var out := blank(ROUND)
	var waves := roundf(pitch * ROUND)
	for i in n:
		var t := i / float(n)
		out[i] = (sin(TAU * waves * t) + 0.4 * sin(TAU * waves * 2.0 * t) + 0.18 * sin(TAU * waves * 3.0 * t)) * strength * (1.0 - 0.5 * minf(1.0, beats) * (0.5 + 0.5 * sin(TAU * roundf(beats * ROUND) * t)))
	return out


## Puts something into the circle, running over the end back to the start.
func drop(out: PackedFloat32Array, what: PackedFloat32Array, at: float, share: float) -> PackedFloat32Array:
	var from := int(at * rate)
	for i in what.size():
		out[(from + i) % out.size()] += what[i] * share
	return out


func far(what: PackedFloat32Array, above: float) -> PackedFloat32Array:
	return _soften(what, above)


func street() -> PackedFloat32Array:
	var out := add(add(air(260, [[2, 0.5, 0.1], [3, 0.35, 0.6]]), hum(55, 0.02), 0.0, 1.0), hum(110.5, 0.008, 1.0), 0.0, 1.0)
	for at: Array in [[1.4, 300, 620], [6.2, 260, 540], [9.1, 340, 500]]:  # traffic, somewhere above
		out = drop(out, whoosh(2.6, at[1] * 0.5, at[2], 0.5), at[0], 0.10)
	out = drop(out, far(alarm(), 420), 4.4, 0.06)
	return drop(out, far(desk_bell(1.6, 620), 800), 10.4, 0.025)


func tunnel() -> PackedFloat32Array:
	var out := add(air(170, [[1, 0.5, 0.2], [4, 0.2, 0.7]]), hum(41, 0.03), 0.0, 1.0)
	for at: float in [0.9, 2.3, 4.0, 4.7, 7.1, 8.8, 10.6]:
		var f := rng.randf_range(700, 1500)
		out = drop(out, tone(0.12, f, f * 1.35, 0.03), at, 0.09)
		out = drop(out, far(tone(0.12, f, f * 1.35, 0.03), 700), at + 0.21, 0.08)
	return drop(out, far(blow(1.0, 60, 30, 200, 0.4), 300), 5.6, 0.12)


func works() -> PackedFloat32Array:
	var out := add(add(air(420, [[6, 0.35, 0.0]]), hum(60, 0.05, 0.5), 0.0, 1.0), hum(90, 0.02), 0.0, 1.0)
	for i in 6:
		out = drop(out, far(blow(0.5, 80, 34, 300, 0.6), 500), i * 2.0 + 0.3, 0.16)
	out = drop(out, far(clang(0.7, 520), 900), 3.4, 0.05)
	return drop(out, whoosh(1.4, 900, 1700, 0.3), 8.6, 0.05)


func lab() -> PackedFloat32Array:
	var out := add(add(air(900, [[1, 0.25, 0.3]]), hum(100, 0.03), 0.0, 1.0), hum(200.5, 0.012, 0.25), 0.0, 1.0)
	for at: float in [2.0, 2.18, 8.0, 8.18]:
		out = drop(out, tone(0.08, 1320, 1320, 0.05), at, 0.03)
	return drop(out, whoosh(1.8, 400, 900, 0.4), 5.0, 0.06)


func hall() -> PackedFloat32Array:
	var out := add(air(210, [[1, 0.4, 0.5], [2, 0.3, 0.1]]), hum(65.4, 0.025, 0.17), 0.0, 1.0)
	out = add(out, hum(98, 0.014, 0.08), 0.0, 1.0)
	out = drop(out, far(clang(0.9, 340), 600), 3.1, 0.05)
	return drop(out, far(door(), 420), 8.3, 0.16)


func deep() -> PackedFloat32Array:
	var out := add(add(air(120, [[1, 0.6, 0.0]]), hum(36.7, 0.06, 0.17), 0.0, 1.0), hum(55, 0.03, 0.25), 0.0, 1.0)
	out = add(out, hum(77.8, 0.012, 0.08), 0.0, 1.0)
	return drop(out, far(rise(4.0, 220, 175, 1.0), 500), 6.0, 0.03)


## The tune of the opening, for three voices like an old console had: a running pulse, a melody, and a triangle for the bass.
## Dark to begin with, warmer when the text gets to Lantern Ward, it holds its breath
## while the logo comes up, and turns to major when the light does (33.6 seconds in, see AsciiLogo.ON).
func opening() -> PackedFloat32Array:
	var out := blank(41.0)
	var bar := 2.4
	var bars := [[45, 3], [45, 3], [41, 4], [40, 4], [45, 3], [48, 4], [43, 4], [41, 4], [38, 3], [45, 3], [40, 4], [41, 4], [43, 4], [40, 4], [45, 4], [45, 4]]  # root and third
	for n in bars.size():
		var root: int = bars[n][0]
		var third: int = bars[n][1]
		var last := n == bars.size() - 1
		var hush := n in [12, 13]
		_voice(out, n * bar, bar * (1.6 if last else 0.98), root - 12, "bass", 0.5)
		var way := [0, 7, 12, 12 + third, 19, 12 + third, 12, 7]
		for i in 8:
			_voice(out, n * bar + i * bar / 8.0, 0.55 if not last else 1.4, root + 12 + int(way[i]), "run", (0.1 if n < 2 else 0.07 if hush else 0.15) * (1.0 - i * 0.07 if last else 1.0))
	var tune := [[2, 0, 2, 69], [2, 2, 2, 72], [3, 0, 3, 71], [3, 3, 1, 68], [4, 0, 4, 69], [5, 0, 2, 76], [5, 2, 2, 79], [6, 0, 3, 74], [6, 3, 1, 71], [7, 0, 2, 72], [7, 2, 2, 69],
		[8, 0, 2, 77], [8, 2, 2, 74], [9, 0, 3, 76], [9, 3, 1, 72], [10, 0, 2, 71], [10, 2, 1, 74], [10, 3, 1, 80], [11, 0, 2, 69], [11, 2, 2, 72], [12, 0, 4, 71], [13, 0, 4, 68], [14, 0, 7, 81], [14, 0, 7, 76], [14, 0, 7, 73]]  # bar, beat, beats, note
	for t: Array in tune:
		_voice(out, t[0] * bar + t[1] * 0.6, t[2] * 0.6 * 0.97, t[3], "lead", 0.17)
	return _ease_out(out)


func _voice(out: PackedFloat32Array, at: float, length: float, note: int, kind: String, loud: float) -> void:
	var pitch := 440.0 * pow(2.0, (note - 69) / 12.0)
	var from := int(at * rate)
	for i in int(length * rate):
		if from + i >= out.size():
			return
		var t := i / float(rate)
		var f := TAU * pitch * t + (sin(TAU * 5.2 * t) * 0.35 * smoothstep(0.25, 0.8, t) if kind == "lead" else 0.0)
		var v := 0.0
		for h: int in ([1, 3, 5] if kind == "bass" else [1, 2, 3, 5, 6] if kind == "run" else [1, 3, 5, 7]):
			if pitch * h < rate * 0.42:
				v += sin(f * h) / (h * h * (1 if h % 4 == 1 else -1) if kind == "bass" else float(h) * 1.15)
		var fade := exp(-t * 4.5) if kind == "run" else exp(-t * 0.6)
		out[from + i] += v * loud * fade * minf(1.0, t * 120.0) * minf(1.0, (length - t) * 25.0)


# --- Writing them down -----------------------------------------------------------------------------

func _keep(key: String, out: PackedFloat32Array, loop: bool) -> void:
	var kind := key.rstrip("_0123456789")
	var middle := 0.0
	for v in out:
		middle += v
	middle /= out.size()
	# Even loudness: the strongest tenth of a second counts, as it does for the ear.
	var window := mini(out.size(), int(rate * 0.1))
	var sum := 0.0
	var loudest := 0.0
	var peak := 0.0
	for i in out.size():
		out[i] -= middle
		peak = maxf(peak, absf(out[i]))
		sum += out[i] * out[i]
		if i >= window:
			sum -= out[i - window] * out[i - window]
		loudest = maxf(loudest, sum / window)
	var gain := minf((0.11 if loop else float(LOUD.get(kind, 0.2))) / sqrt(maxf(loudest, 1e-9)), 1.6 / maxf(peak, 1e-6))
	var data := PackedByteArray()
	data.resize(out.size() * 2)
	var turns := 0
	var clipped := 0
	for i in out.size():
		var v := out[i] * gain
		if absf(v) > 0.9:
			clipped += 1
			v = signf(v) * (0.9 + 0.09 * tanh((absf(v) - 0.9) * 8.0))
		data.encode_s16(i * 2, int(v * 32767.0))
		if i and out[i] * out[i - 1] < 0.0:
			turns += 1
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = rate
	clip.data = data
	if loop:
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = out.size()
	ResourceSaver.save(clip, "res://game/audio/%s.res" % key, ResourceSaver.FLAG_COMPRESS)
	print("%-14s %5.2f s  loudness %.3f  peak %.2f  brightness %5d Hz  squeezed %.1f%%  seam %.3f" % [key, out.size() / float(rate), sqrt(loudest) * gain, minf(peak * gain, 1.0), turns * rate / (2.0 * out.size()), 100.0 * clipped / out.size(), absf(out[0] - out[-1]) * gain])
