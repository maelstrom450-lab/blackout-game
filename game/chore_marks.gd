class_name ChoreMarks
extends Node3D
## The spots you have to click in a place with a few things to do, each under a pointer while it is still to be done.

var main: GameMain
var _arena: Arena
var _things: Dictionary = {}  # mark -> [[node, tip, stays]]


## `makes` gives what stands on each spot: mark to a function of its index that returns [Detail, height of the pointer, whether it stays].
static func make(for_main: GameMain, parent: Node3D, makes: Dictionary) -> ChoreMarks:
	var v := ChoreMarks.new()
	v.main = for_main
	v._arena = for_main.sim.arena
	parent.add_child(v)
	for mark: String in makes:
		v._things[mark] = v._arena.marks[mark].map(func(m: Dictionary) -> Array: return v._stand(m, (makes[mark] as Callable).call(m.index)))
	return v


func _stand(m: Dictionary, what: Array) -> Array:
	var node := Node3D.new()
	node.position = CoastView._v(m.pos, 0.0)
	add_child(node)
	var tip := MeshInstance3D.new()
	tip.mesh = RoadView._cone(4)
	tip.scale = Vector3(0.44, 0.5, 0.44)
	tip.rotation_degrees.x = 180
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ffd27a")
	tip.material_override = mat
	RoomBuilder._glow(tip, Color("ffd27a"), 2.0)
	node.add_child(tip)
	(what[0] as Detail).build(node, true)
	return [node, tip, what[1], what[2]]


func _process(_delta: float) -> void:
	if main == null or main.sim.arena != _arena:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var place := main.sim.place
	var done := Chores.is_done(main.sim)
	for mark: String in _things:
		var due: bool = not done and Chores.steps(main.sim)[place.step].mark == mark
		for i: int in _things[mark].size():
			var t: Array = _things[mark][i]
			var left: bool = due and not i in place.did
			(t[0] as Node3D).visible = left or t[3]
			(t[1] as Node3D).visible = left
			(t[1] as Node3D).position.y = t[2] + sin(now * 3.0 + i) * 0.12
