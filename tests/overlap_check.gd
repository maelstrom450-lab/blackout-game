extends Node
## Lists surfaces that lie in exactly the same place in different colors, which flicker when the camera moves.
## "-- --part=0/4" does a quarter of all areas, "-- --maps=crypt" only some.

const CLOSE := 0.0008
const LEAST := 0.012  # square meters that have to overlap

var boxes: Array[Dictionary] = []


func _ready() -> void:
	var ids: Array = GameData.maps.keys()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--maps="):
			ids = arg.trim_prefix("--maps=").split(",")
		elif arg.begins_with("--part="):
			var part := arg.trim_prefix("--part=").split("/")
			ids = range(int(part[0]), ids.size(), int(part[1])).map(func(i: int) -> String: return ids[i])
	for id: String in ids:
		_look(id)
		await get_tree().process_frame
	get_tree().quit()


func _look(id: String) -> void:
	var sim := Simulation.new(4, true, false, id)
	var world := RoomBuilder.build(sim.arena)
	add_child(world)
	boxes.clear()
	_gather(world)
	var seen := {}
	var total := 0
	for axis in 3:
		total += _compare(axis, seen)
	print("AREA %s: %d boxes, %d overlaps" % [id, boxes.size(), total])
	var keys := seen.keys()
	keys.sort_custom(func(x: String, y: String) -> bool: return seen[x][0] > seen[y][0])
	for key: String in keys.slice(0, 14):
		print("  [%s] %dx %s at %s" % [id, seen[key][0], key, seen[key][1]])
	world.queue_free()


func _gather(node: Node) -> void:
	if node is GeometryInstance3D and not (node as GeometryInstance3D).is_visible_in_tree():
		return
	if node is MeshInstance3D and node.mesh:
		_add(node.mesh, node.global_transform, _color(node), node)
	elif node is MultiMeshInstance3D and node.multimesh and node.multimesh.mesh:
		var many: MultiMesh = node.multimesh
		for i in many.instance_count:
			_add(many.mesh, node.global_transform * many.get_instance_transform(i), many.get_instance_color(i) if many.use_colors else _color(node), node)
	for c in node.get_children():
		_gather(c)


func _color(node: GeometryInstance3D) -> Color:
	var m: Material = node.material_override
	if m == null and node is MeshInstance3D:
		m = node.mesh.surface_get_material(0)
	if m is ShaderMaterial and m.get_shader_parameter("base") != null:
		return m.get_shader_parameter("base")
	return (m as BaseMaterial3D).albedo_color if m is BaseMaterial3D else Color(m.get_instance_id() % 997 / 997.0, 0, 0) if m else Color.WHITE


func _add(mesh: Mesh, t: Transform3D, color: Color, node: Node) -> void:
	var kind := "box" if mesh is BoxMesh else "sheet" if mesh is PlaneMesh else "round" if mesh is CylinderMesh else ""
	if kind == "":
		return
	for i in 3:  # only what stands straight
		var c := t.basis[i]
		if [absf(c.x) > 0.001, absf(c.y) > 0.001, absf(c.z) > 0.001].count(true) != 1:
			return
	var b := t * mesh.get_aabb()
	var from: Node = node
	while from.get_parent() and from.name.begins_with("@") and from.get_script() == null and from.get_parent() != self:
		from = from.get_parent()
	boxes.append({"a": b.position, "b": b.end, "color": color, "kind": kind, "tag": "%s %s %s" % [kind, (b.size * 100.0).round() / 100.0, color.to_html(false)]})


func _compare(axis: int, seen: Dictionary) -> int:
	var u := (axis + 1) % 3
	var v := (axis + 2) % 3
	var faces := boxes.filter(func(x: Dictionary) -> bool: return x.kind == "box" or axis == 1)
	faces.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.b[axis] < y.b[axis])
	var found := 0
	var from := 0
	while from < faces.size():
		var to := from + 1
		while to < faces.size() and faces[to].b[axis] - faces[to - 1].b[axis] < CLOSE:
			to += 1
		var group := faces.slice(from, to)
		from = to
		if group.size() < 2:
			continue
		group.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.a[u] < y.a[u])
		for i in group.size():
			var one: Dictionary = group[i]
			for j in range(i + 1, group.size()):
				var two: Dictionary = group[j]
				if two.a[u] >= one.b[u]:
					break
				if absf(one.b[axis] - two.b[axis]) >= CLOSE or one.color.is_equal_approx(two.color):
					continue
				var wide: float = minf(one.b[u], two.b[u]) - two.a[u]
				var high: float = minf(one.b[v], two.b[v]) - maxf(one.a[v], two.a[v])
				if wide < 0.02 or high < 0.02 or wide * high < LEAST:
					continue
				var at := Vector3.ZERO
				at[axis] = maxf(one.b[axis], two.b[axis]) + 0.006
				at[u] = two.a[u] + wide / 2.0
				at[v] = maxf(one.a[v], two.a[v]) + high / 2.0
				if boxes.any(func(x: Dictionary) -> bool: return x.kind == "box" and at.x > x.a.x and at.y > x.a.y and at.z > x.a.z and at.x < x.b.x and at.y < x.b.y and at.z < x.b.z):
					continue  # covered by something else
				found += 1
				var key := "%s: %s | %s" % ["xyz"[axis], one.tag, two.tag]
				if not seen.has(key):
					seen[key] = [0, at.snappedf(0.01)]
				seen[key][0] += 1
	return found
