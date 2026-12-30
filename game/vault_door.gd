class_name VaultDoor
extends Node3D
## The Vault of the Dims: a steel strongroom with a round door as tall as a man. Its wheel keeps trying the lock, one notch at a time.

const STEEL := Color("8d99a6")
const PLATE := Color("4a5562")
const DARK := Color("1d232b")
const BRASS := Color("c9a044")
const DOOR := Vector3(-0.45, 1.32, 0.42)  # the middle of the door, from the middle of the vault
const NOTCH := PI / 5.0

var _wheel := Node3D.new()
var _lamps: Array[Node3D] = []
var _age := 0.0


static func make(parent: Node3D, at: Vector2, color: Color) -> VaultDoor:
	var v := VaultDoor.new()
	v.position = Vector3(at.x, 0, at.y)
	parent.add_child(v)
	v._build(color)
	return v


func _build(gold: Color) -> void:
	var d := Detail.new()
	# The strongroom: plates on a plinth, ribs around it and a heavy lid.
	d.box(Vector3(0, 0.12, -0.55), Vector3(4.5, 0.24, 2.0), DARK).box(Vector3(0, 1.4, -0.6), Vector3(4.0, 2.4, 1.6), PLATE).box(Vector3(0, 2.68, -0.6), Vector3(4.4, 0.2, 1.9), STEEL.darkened(0.25)).box(Vector3(0, 2.84, -0.6), Vector3(3.6, 0.14, 1.3), PLATE.darkened(0.2))
	for x: float in [-1.95, 1.95]:
		d.box(Vector3(x, 1.4, 0.2), Vector3(0.26, 2.5, 0.26), STEEL)
	for z: float in [-1.2, -0.6, 0.0]:
		d.box(Vector3(2.03, 1.4, z), Vector3(0.12, 2.4, 0.16), STEEL.darkened(0.15))
	for x: float in [-1.95, 1.95]:  # rivets
		for i in 6:
			d.box(Vector3(x, 0.45 + i * 0.4, 0.35), Vector3(0.09, 0.09, 0.05), DARK)
	# The frame, the light that leaks out around the door, and the door in steps.
	var c := DOOR
	d.rod(Vector3(c.x, c.y, 0.24), 1.2, 0.16, STEEL.darkened(0.35), "z")
	for i in 28:
		var a := TAU * i / 28.0
		d.box(Vector3(c.x + cos(a) * 1.13, c.y + sin(a) * 1.13, 0.31), Vector3(0.2, 0.2, 0.14), STEEL.darkened(0.1) if i % 2 else STEEL.darkened(0.25))
		d.lit(Vector3(c.x + cos(a) * 1.0, c.y + sin(a) * 1.0, 0.33), Vector3(0.13, 0.13, 0.05), gold, 2.0)
	d.rod(Vector3(c.x, c.y, 0.38), 0.95, 0.18, STEEL, "z").rod(Vector3(c.x, c.y, 0.49), 0.76, 0.08, PLATE.lightened(0.1), "z").rod(Vector3(c.x, c.y, 0.55), 0.6, 0.06, STEEL.lightened(0.12), "z").rod(Vector3(c.x, c.y, 0.6), 0.3, 0.06, BRASS, "z")
	for i in 10:  # the bolts it locks with
		var a := TAU * (i + 0.5) / 10.0
		d.rod(Vector3(c.x + cos(a) * 0.86, c.y + sin(a) * 0.86, 0.5), 0.075, 0.1, BRASS, "z")
	for y: float in [0.8, 1.84]:  # two hinges as thick as an arm
		d.box(Vector3(c.x - 1.2, y, 0.42), Vector3(0.6, 0.2, 0.2), STEEL.darkened(0.2)).rod(Vector3(c.x - 1.32, y, 0.46), 0.14, 0.42, BRASS.darkened(0.2))
	# Beside it: deposit boxes, a keypad and what it thinks of you.
	for x in 2:
		for y in 4:
			var at := Vector3(1.13 + x * 0.42, 0.5 + y * 0.28, 0.24)
			d.box(at, Vector3(0.38, 0.24, 0.1), STEEL.darkened(0.12 * ((x + y) % 2))).box(at + Vector3(0, 0, 0.07), Vector3(0.1, 0.05, 0.03), BRASS)
	d.box(Vector3(1.34, 1.98, 0.25), Vector3(0.84, 0.56, 0.12), DARK).lit(Vector3(1.34, 2.1, 0.33), Vector3(0.66, 0.2, 0.03), Color("6dffb0"), 1.3)
	for i in 8:
		@warning_ignore("integer_division")
		d.lit(Vector3(1.1 + (i % 4) * 0.16, 1.88 - (i / 4) * 0.1, 0.33), Vector3(0.09, 0.05, 0.03), gold if i != 5 else Color("ff5a4a"), 1.1)
	# Yellow and black on the ground, and pipes up the side.
	for i in 11:
		d.box(Vector3(-2.0 + i * 0.4, 0.02, 0.98), Vector3(0.24, 0.03, 0.24), Color("e0b030") if i % 2 else Color("15171b"), 0.6)
	for z: float in [-0.95, -0.3]:
		d.rod(Vector3(2.18, 1.3, z), 0.07, 2.6, BRASS.darkened(0.35))
	d.build(self, true)
	# The wheel.
	_wheel.position = c + Vector3(0, 0, 0.3)
	add_child(_wheel)
	var w := Detail.new()
	for i in 20:
		var a := TAU * i / 20.0
		w.rod(Vector3(cos(a) * 0.46, sin(a) * 0.46, 0), 0.055, 0.1, BRASS, "z").box(Vector3(cos(a) * 0.46, sin(a) * 0.46, 0), Vector3(0.12, 0.12, 0.07), BRASS)
	for i in 5:
		for k in 5:
			w.box(Vector3(cos(TAU * i / 5.0), sin(TAU * i / 5.0), 0) * (0.08 + k * 0.09), Vector3(0.1, 0.1, 0.07), BRASS.lightened(0.1))
		w.rod(Vector3(cos(TAU * i / 5.0), sin(TAU * i / 5.0), 0) * 0.6, 0.065, 0.12, Color("a83a30"), "z")
	w.rod(Vector3(0, 0, 0.03), 0.13, 0.16, STEEL.lightened(0.2), "z")
	w.build(_wheel, true)
	for x: float in [-1.75, 1.75]:  # two lamps that turn on the roof
		var lamp := Node3D.new()
		lamp.position = Vector3(x, 2.95, -0.1)
		add_child(lamp)
		var l := Detail.new()
		l.rod(Vector3.ZERO, 0.17, 0.12, DARK).lit(Vector3(0, 0.16, 0), Vector3(0.2, 0.22, 0.2), Color("ffa030"), 1.6).box(Vector3(0.12, 0.17, 0), Vector3(0.05, 0.26, 0.26), DARK)
		l.build(lamp, false)
		_lamps.append(lamp)
	RoomBuilder._lamp(self, Vector2(DOOR.x, 1.6), gold, 6.0, 2.2, false)


func _process(delta: float) -> void:
	_age += delta
	# Two notches one way, one back, with a rest in between.
	var step := fmod(_age / 1.4, 3.0)
	var done := floorf(_age / 4.2)
	var part := smoothstep(0.0, 0.35, fmod(step, 1.0))
	_wheel.rotation.z = -NOTCH * (done + (part if step < 1.0 else 1.0 + part if step < 2.0 else 2.0 - part))
	for i in _lamps.size():
		_lamps[i].rotation.y = _age * 2.6 + i * PI
