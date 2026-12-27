class_name Sculpt
extends RefCounted
## Builds the parts of a body out of simple shapes. Everything on one bone ends up in one mesh, so detail costs next to nothing to draw.

const FINISH := {"cloth": Vector2(0.92, 0.0), "skin": Vector2(0.62, 0.0), "leather": Vector2(0.5, 0.08), "metal": Vector2(0.34, 0.5), "chrome": Vector2(0.18, 0.62)}
const FORWARD := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))  # turns "up" into "ahead"

static var _material: ShaderMaterial

var pivots: Dictionary = {}  # bone to where it is joined on, while standing straight
var _bone := "torso"
var _parts: Dictionary = {}  # bone to [corners, normals, colors, finishes, indices]


## Everything after this goes onto that bone.
func on(bone: String, pivot := Vector3.INF) -> Sculpt:
	_bone = bone
	if pivot != Vector3.INF:
		pivots[bone] = pivot
	if not _parts.has(bone):
		_parts[bone] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
	return self


## A skin pulled over rings. Each ring is [height, half width, half depth, shift sideways, shift back]. `square` 2 is round, 5 nearly a box.
## `gap` leaves the front open by that many degrees, for coats.
func tube(rings: Array, color: Color, finish := "cloth", glow := 0.0, place := Transform3D.IDENTITY, sides := 8, square := 2.4, gap := 0.0) -> Sculpt:
	var loops: Array[PackedVector3Array] = []
	for r: Array in rings:
		var loop := PackedVector3Array()
		var count := sides + 1 if gap > 0.0 else sides
		for i in count:
			var turn := deg_to_rad(gap) / 2.0 + (TAU - deg_to_rad(gap)) * i / sides if gap > 0.0 else TAU * (i + 0.5) / sides
			var x := sin(turn)
			var z := -cos(turn)
			loop.append(place * Vector3(signf(x) * pow(absf(x), 2.0 / square) * float(r[1]) + (float(r[3]) if r.size() > 3 else 0.0), float(r[0]),
				signf(z) * pow(absf(z), 2.0 / square) * float(r[2]) + (float(r[4]) if r.size() > 4 else 0.0)))
		loops.append(loop)
	_wrap(loops, color, finish, glow, gap > 0.0, true)
	return self


## A box with its edges taken off.
func block(size: Vector3, at: Vector3, color: Color, finish := "cloth", glow := 0.0, turn := Vector3.ZERO) -> Sculpt:
	var place := Transform3D(Basis.from_euler(turn * PI / 180.0), at)
	var h := size / 2.0
	var cut := minf(minf(h.x, h.y), h.z) * 0.45
	var steps: Array = [[-h.y, 0.0], [h.y, 0.0]]
	if minf(minf(size.x, size.y), size.z) > 0.075:
		steps = [[-h.y, cut], [-h.y + cut, 0.0], [h.y - cut, 0.0], [h.y, cut]]
	var loops: Array[PackedVector3Array] = []
	for s: Array in steps:
		var x := h.x - float(s[1])
		var z := h.z - float(s[1])
		loops.append(PackedVector3Array([place * Vector3(-x, s[0], -z), place * Vector3(x, s[0], -z), place * Vector3(x, s[0], z), place * Vector3(-x, s[0], z)]))
	_wrap(loops, color, finish, glow, false, false)
	return self


func ball(half: Vector3, at: Vector3, color: Color, finish := "cloth", glow := 0.0, sides := 8) -> Sculpt:
	var rings: Array = []
	for i in 5:
		var tilt := PI * (i / 4.0 - 0.5)
		rings.append([at.y + sin(tilt) * half.y, maxf(0.15, cos(tilt)) * half.x, maxf(0.15, cos(tilt)) * half.z, at.x, at.z])
	return tube(rings, color, finish, glow, Transform3D.IDENTITY, sides, 2.0)


## A round bar from one point to another.
func bar(from: Vector3, to: Vector3, thick: float, color: Color, finish := "metal", glow := 0.0, thin := -1.0) -> Sculpt:
	var up := (to - from).normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.UP).normalized()
	return tube([[0.0, thick, thick], [from.distance_to(to), thin if thin >= 0.0 else thick, thin if thin >= 0.0 else thick]], color, finish, glow, Transform3D(Basis(side, up, side.cross(up)), from), 6, 2.0)


## A cable along a path, one skin from end to end.
func cord(path: Array[Vector3], thick: float, color: Color, finish := "leather", glow := 0.0) -> Sculpt:
	var loops: Array[PackedVector3Array] = []
	for i in path.size():
		var way := (path[mini(i + 1, path.size() - 1)] - path[maxi(0, i - 1)]).normalized()
		var x := way.cross(Vector3.BACK).normalized()
		var z := x.cross(way)
		var loop := PackedVector3Array()
		for j in 5:
			loop.append(path[i] + (x * sin(TAU * j / 5.0) + z * cos(TAU * j / 5.0)) * thick)
		loops.append(loop)
	_wrap(loops, color, finish, glow, false, true)
	return self


## A ring lying flat, such as a collar or a halo.
func hoop(radius: float, thick: float, at: Vector3, color: Color, finish := "metal", glow := 0.0, turn := Vector3.ZERO, sides := 14) -> Sculpt:
	var place := Transform3D(Basis.from_euler(turn * PI / 180.0), at)
	var loops: Array[PackedVector3Array] = []
	for i in 5:
		var a := TAU * i / 4.0
		var loop := PackedVector3Array()
		for j in sides:
			var t := TAU * j / sides
			loop.append(place * Vector3(sin(t) * (radius + cos(a) * thick), sin(a) * thick, cos(t) * (radius + cos(a) * thick)))
		loops.append(loop)
	_wrap(loops, color, finish, glow, false, false, false, place.basis * Vector3(0, 1, 1))
	return self


## A flat strap along a path that lies in one plane. `across` is the way its width goes, `ways` points outward at every spot of the path.
func strap(path: PackedVector3Array, ways: PackedVector3Array, across: Vector3, wide: float, thick: float, color: Color, finish := "leather", open := false) -> Sculpt:
	var loops: Array[PackedVector3Array] = []
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1)]:
		var loop := PackedVector3Array()
		for i in path.size():
			loop.append(path[i] + across * corner.x * wide / 2.0 + ways[i] * corner.y * thick)
		loops.append(loop)
	_wrap(loops, color, finish, 0.0, open, false, false, ways[0])
	return self


func _wrap(loops: Array[PackedVector3Array], color: Color, finish: String, glow: float, open: bool, smooth: bool, caps := true, hint := Vector3.ZERO) -> void:
	var p: Array = _parts[_bone]
	var count := loops[0].size()
	var shade := Color(color, clampf(glow / 6.0, 0.0, 1.0))
	var feel: Vector2 = FINISH[finish]
	var middle := Vector3.ZERO
	for loop in loops:
		for c in loop:
			middle += c / float(loops.size() * count)
	var quads := count - 1 if open else count
	# Which way is out depends on the order the rings came in.
	var side := 0.0
	var near := loops.size() / 2 - 1 if caps else 0
	var hub := Vector3.ZERO
	for c in loops[near]:
		hub += c / float(count)
	for j in quads:
		var here := (loops[near][(j + 1) % count] - loops[near][j]).cross(loops[near + 1][j] - loops[near][j])
		side += here.dot(loops[near][j] - hub if caps else hint if j == 0 else Vector3.ZERO)
	var out := -1.0 if side < 0.0 else 1.0
	if smooth:
		var first: int = p[0].size()
		for i in loops.size():
			for j in count:
				var before := loops[i][maxi(0, j - 1) if open else (j + count - 1) % count]
				var after := loops[i][mini(count - 1, j + 1) if open else (j + 1) % count]
				var n := (after - before).cross(loops[mini(i + 1, loops.size() - 1)][j] - loops[maxi(0, i - 1)][j]).normalized() * out
				_corner(p, loops[i][j], n, shade, feel)
		for i in loops.size() - 1:
			for j in quads:
				var a := first + i * count + j
				var b := first + i * count + (j + 1) % count
				_face(p, a, b, b + count, a + count)
	else:
		for i in loops.size() - 1:
			for j in quads:
				var k := (j + 1) % count
				var n := (loops[i][k] - loops[i][j]).cross(loops[i + 1][j] - loops[i][j]).normalized() * out
				var first: int = p[0].size()
				for c: Vector3 in [loops[i][j], loops[i][k], loops[i + 1][k], loops[i + 1][j]]:
					_corner(p, c, n, shade, feel)
				_face(p, first, first + 1, first + 2, first + 3)
	if open or not caps:
		return
	for end: int in [0, loops.size() - 1]:
		var n := (loops[end][1] - loops[end][0]).cross(loops[end][2] - loops[end][1]).normalized()
		if n.dot(loops[end][0] - middle) < 0.0:
			n = -n
		var first: int = p[0].size()
		for c in loops[end]:
			_corner(p, c, n, shade, feel)
		for j in range(1, count - 1):
			_triangle(p, first, first + j, first + j + 1)


func _corner(p: Array, at: Vector3, normal: Vector3, color: Color, feel: Vector2) -> void:
	p[0].append(at)
	p[1].append(normal)
	p[2].append(color)
	p[3].append(feel)


func _face(p: Array, a: int, b: int, c: int, d: int) -> void:
	_triangle(p, a, b, c)
	_triangle(p, a, c, d)


## Turned so that its front is where its normals point.
func _triangle(p: Array, a: int, b: int, c: int) -> void:
	var corners: PackedVector3Array = p[0]
	var way := (corners[b] - corners[a]).cross(corners[c] - corners[a])
	if way.dot(p[1][a] + p[1][b] + p[1][c]) > 0.0:
		p[4].append_array([a, c, b])
	else:
		p[4].append_array([a, b, c])


## One finished mesh for each bone.
func meshes() -> Dictionary:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://game/figure.gdshader")
	var out := {}
	for bone: String in _parts:
		var p: Array = _parts[bone]
		if p[4].is_empty():
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = p[0]
		arrays[Mesh.ARRAY_NORMAL] = p[1]
		arrays[Mesh.ARRAY_COLOR] = p[2]
		arrays[Mesh.ARRAY_TEX_UV] = p[3]
		arrays[Mesh.ARRAY_INDEX] = p[4]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, _material)
		out[bone] = mesh
	return out