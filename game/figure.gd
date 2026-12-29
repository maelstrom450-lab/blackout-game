class_name Figure
extends Node3D
## A jointed body made by Wardrobe, and how it moves: walking, breathing, fighting and falling over.
## People reach for what they hold, so arms always follow the weapon. Beasts, crawlers and machines move in ways of their own.

const ARM := 0.33  # shoulder to elbow, and elbow to hand
const THIGH := 0.44

var plan: Dictionary
var bones: Dictionary = {}
var _battle := 0.0
var _speed := 0.0
var _phase := 0.0
var _time := 0.0
var _wide := 1.0
var _meshes: Array[MeshInstance3D] = []
var _alone := false
var _lit := 0.0
var _seen: VisibleOnScreenNotifier3D
var dazed := false
var move := ""  # the one under way, see Gestures
var _move_time := 0.0
var _move_long := 1.0
var _now: Dictionary = {}  # its pose this frame
var _fading := 0.0  # seconds left of a held move that was let go
var _faded: Dictionary = {}


## `made` is what Wardrobe returns.
func _init(made: Dictionary, stands_alone := false) -> void:
	plan = made
	_alone = stands_alone
	_wide = float(made.get("wide", 1.0))
	_time = float(made.get("seed", 0) % 100) * 0.13
	for bone: String in made.pivots:
		var node := Node3D.new()
		node.position = made.pivots[bone]
		bones[bone] = node
		var parent := bone.replace("shin", "leg") if bone.begins_with("shin") else bone.replace("talon", "claw") if bone.begins_with("talon") else "torso" if bone in ["head", "cape", "skirt"] or bone.begins_with("claw") else ""
		(bones[parent] if parent else self as Node3D).add_child(node)
		if made.meshes.has(bone):
			var m := MeshInstance3D.new()
			m.mesh = made.meshes[bone]
			node.add_child(m)
			_meshes.append(m)
	pose(0.016, 0.0, 1.0, 0.9, false)


func _ready() -> void:
	set_process(_alone)
	if _alone:
		_seen = VisibleOnScreenNotifier3D.new()
		_seen.aabb = AABB(Vector3(-0.8, 0, -0.8), Vector3(1.6, 2.4, 1.6))
		add_child(_seen)


func _process(delta: float) -> void:
	if _seen.is_on_screen():
		pose(delta, 0.0, 1.0, 0.9, false)


## A see-through layer over all of it, or null for none.
func cover(material: Material) -> void:
	for m in _meshes:
		m.material_overlay = material


func flash(amount: float) -> void:
	if amount == _lit:
		return
	_lit = amount
	for m in _meshes:
		m.set_instance_shader_parameter("flash", amount)


## Starts a move. Asking again for the one under way changes nothing if it is held or has only just begun.
func act(what: String, seconds := 0.0) -> void:
	var held: bool = Gestures.MOVES[what].get("held", false)
	if what == move and (held or _move_time < 0.12):
		return
	move = what
	_move_time = 0.0
	_move_long = seconds if seconds > 0.0 else float(Gestures.MOVES[what].long)


## Ends a move. `at_once` makes room for a blow, otherwise it eases out.
func stop(at_once := false) -> void:
	if not at_once and move:
		_fading = 0.16
		_faded = _now
		_faded.erase("spin")
	elif at_once:
		_fading = 0.0
	move = ""


## Where the free hand is, for the light of a spell.
func hand() -> Vector3:
	if bones.has("fore_l"):
		return (bones.fore_l as Node3D).global_transform * Vector3(0, -0.42, 0)
	return (bones.get("arm", bones.torso) as Node3D).global_transform * Vector3(0, 0, -0.5)


func _advance(delta: float) -> void:
	_now = {}
	if move:
		_move_time += delta
		var share := _move_time / _move_long
		if not Gestures.MOVES[move].get("held", false):
			if share < 1.0:
				_now = Gestures.pose(move, share)
			else:
				move = ""
		elif share < 1.6:
			_now = Gestures.pose(move, minf(share, 0.99))
		else:  # in case what it waits for never comes
			_now = Gestures.pose(move, 0.99)
			stop()
	elif _fading > 0.0:
		_fading -= delta
		_now = _faded.duplicate()
		_now["weight"] = float(_faded.get("weight", 0.0)) * clampf(_fading / 0.16, 0.0, 1.0)


## How much a move adds of something.
func _add(what: String) -> float:
	return float(_now.get(what, 0.0)) * float(_now.get("weight", 0.0))


## `speed` in meters a second, `ahead` from 1 (forward) to -1 (backing up), `yaw` where the weapon points, right of straight ahead.
func pose(delta: float, speed: float, ahead: float, yaw: float, fights: bool, low := 0.0) -> void:
	_time += delta
	_speed = lerpf(_speed, speed, 1.0 - exp(-14.0 * delta))
	_battle = lerpf(_battle, 1.0 if fights else 0.0, 1.0 - exp(-(22.0 if fights else 4.0) * delta))
	_phase += _speed * delta * 2.7 * (-1.0 if ahead < -0.2 else 1.0)
	var stride := clampf(_speed / 4.5, 0.0, 1.0)
	_advance(delta)
	match str(plan.kind):
		"person":
			_person(stride, ahead, yaw, low)
		"beast":
			_beast(stride, yaw)
		"crawler":
			_crawler(stride, yaw)
		_:
			_machine(stride, yaw)
	if plan.kind != "person":  # they rear up and lunge with all they have
		var rear := _add("lean") * 0.6
		(bones.torso as Node3D).rotation.x += rear
		if bones.has("arm"):
			(bones.arm as Node3D).rotation.x += rear * 1.4
	elif _now.has("spin") or _now.has("hop"):
		var turn := Transform3D(Basis(Vector3.UP, float(_now.get("spin", 0.0)) * TAU), Vector3(0, _add("hop"), 0))
		for bone: Node3D in bones.values():
			if bone.get_parent() == self:
				bone.transform = turn * bone.transform


func _person(stride: float, ahead: float, yaw: float, low: float) -> void:
	var breath := sin(_time * 1.9)
	var still := 1.0 - stride
	var hip: Vector3 = plan.pivots.torso
	var torso: Node3D = bones.torso
	var weight := float(_now.get("weight", 0.0))
	var planted := weight if move in ["rush", "leap"] else weight * still  # whoever walks on keeps walking
	var stance := _battle * still * (1.0 - planted)
	var split := float(_now.get("split", 0.0)) * planted
	if _now.has("split"):
		stride *= 1.0 - planted
	var crouch := 0.05 * stance + 0.02 * stride + low + _add("sink") + (0.08 if dazed else 0.0)
	torso.position = hip + Vector3(0, -crouch + absf(cos(_phase)) * 0.055 * stride, 0)
	torso.rotation = Vector3(-0.13 * stride * signf(ahead) - 0.08 * _battle - low * 0.5, -yaw * 0.38 * _battle + sin(_phase) * 0.12 * stride * (1.0 - _battle), sin(_phase) * 0.03 * stride)
	torso.rotation += Vector3(_add("lean") + (-0.28 if dazed else _lit * 0.16), _add("twist"), 0.0)  # a hit throws you back, a stun lets you hang
	torso.scale = Vector3(1.0, 1.0 + breath * 0.006, 1.0 + breath * 0.012)
	var head: Node3D = bones.head
	head.scale = Vector3.ONE * 1.13
	head.rotation = Vector3(0.1 * stride + 0.05 * _battle, -torso.rotation.y * 0.8 + sin(_time * 0.43) * 0.22 * still * (1.0 - _battle), 0.0)
	head.rotation.x += _add("head") - (0.4 if dazed else 0.0)
	var reach := 0.5 if bones.has("skirt") else 0.72  # shorter steps in a long coat
	for side: float in [-1.0, 1.0]:
		var tag := "r" if side > 0.0 else "l"
		if bones.has("leg_" + tag):
			var leg: Node3D = bones["leg_" + tag]
			var step := _phase if side > 0.0 else _phase + PI
			# A bent knee takes up what the body sinks by.
			var bend := acos(clampf(1.0 - crouch / (THIGH * 2.0), -1.0, 1.0))
			leg.position = plan.pivots["leg_" + tag] + Vector3(0, -crouch, 0)
			leg.rotation = Vector3(sin(step) * reach * stride + bend - side * 0.2 * stance + side * split * 0.6, 0.0, side * (0.05 + 0.09 * stance))
			(bones["shin_" + tag] as Node3D).rotation.x = -maxf(0.0, cos(step)) * 1.05 * stride - bend * 2.0 - (0.14 if side > 0.0 else 0.06) * stance
	if bones.has("cape"):
		(bones.cape as Node3D).rotation.x = -torso.rotation.x - 0.05 - 0.42 * stride * maxf(ahead, 0.0) + sin(_time * 2.3) * 0.025 + sin(_phase * 2.0) * 0.05 * stride
	if bones.has("skirt"):
		(bones.skirt as Node3D).rotation = Vector3(-torso.rotation.x - 0.06 * stride * ahead + sin(_time * 1.7) * 0.012, 0.0, sin(_phase) * 0.05 * stride)
		(bones.skirt as Node3D).scale = Vector3(1.0 + 0.06 * stride, 1.0, 1.0 + (0.12 + 0.3 * absf(sin(_phase))) * stride)  # the legs push it out
	_hands(stride, yaw, breath, torso)


func _hands(stride: float, yaw: float, breath: float, torso: Node3D) -> void:
	var body := torso.transform.orthonormalized()
	var chest := torso.position + Vector3(0, 0.27, 0)
	for side: float in [-1.0, 1.0]:
		var tag := "r" if side > 0.0 else "l"
		var shoulder := body * Vector3(side * 0.235 * _wide, 0.47, 0.0)
		var swing := sin(_phase) * side * 0.26 * stride
		var hang := body * Vector3(side * (0.31 * _wide + 0.03), -0.1 + breath * 0.008, -0.06 - swing) + Vector3(0, absf(swing) * 0.25, 0)
		var held: Node3D = bones.get("main" if side > 0.0 else "off")
		var both: bool = plan.get("two_handed", false)
		var target := hang
		var goes := "main" if side > 0.0 else "off"
		var weight := float(_now.get("weight", 0.0)) if _now.has(goes) else 0.0
		var spot: Vector3 = _now.get(goes, Vector3.ZERO)
		if side < 0.0 and plan.get("off_kind", "") == "shield":
			spot.y = minf(spot.y, 0.24)  # not in front of the face
		var there := chest + body.basis * spot
		if held:
			held.transform = _held(side, yaw, hang, chest, body).orthonormalized()
			if weight > 0.0:
				var turned := held.basis
				var way := "aim" if side > 0.0 else "off_aim"
				if _now.has(way) and (side > 0.0 or plan.get("off_kind", "") != "shield"):  # a shield keeps facing front
					turned = (body.basis * Basis.from_euler((_now[way] as Vector3) * PI / 180.0)).orthonormalized()
				held.transform = held.transform.interpolate_with(Transform3D(turned, there), weight)
			target = held.position
		elif weight > 0.0:
			var free := _second_grip() if side < 0.0 and both and bones.has("main") else hang
			target = free.lerp(there, weight)
		elif side < 0.0 and both and bones.has("main"):
			target = _second_grip()
		elif plan.get("cannot_fight", false):
			target = hang
		else:
			# Bare hands: one up, one going out with the swing.
			var out := Basis(Vector3.UP, -yaw * 0.55 * side) * Vector3(side * 0.12, 0.1, -0.52 if side > 0.0 else -0.36)
			target = hang.lerp(chest + out, _battle)
		_reach(tag, side, shoulder, target, maxf(_battle, 0.4) if side < 0.0 and both else 0.0)


## Where the left hand goes with a two-hander: at the end of the grip in a fight. At rest it holds a shaft higher up, or a sword by the end of its grip.
func _second_grip() -> Vector3:
	var fights := maxf(_battle, float(_now.get("weight", 0.0)) if _now.has("main") else 0.0)
	return (bones.main as Node3D).transform * Vector3(0, 0, lerpf(-0.36 if plan.get("shaft", false) else 0.2, 0.12, smoothstep(0.0, 1.0, fights)))


## Where a held thing is: easy at the side, or up and pointing where the fight says.
func _held(side: float, yaw: float, hang: Vector3, chest: Vector3, body: Transform3D) -> Transform3D:
	var kind: String = plan.get("off_kind", "blade") if side < 0.0 else "blade"
	if kind == "shield":
		var easy := Transform3D(Basis.from_euler(Vector3(0, 0.75, 0.05)), hang + Vector3(-0.05, 0.2, -0.12))
		var up := Transform3D(Basis.from_euler(Vector3(0, 0.22, 0)), chest + body.basis * Vector3(-0.27, -0.02, -0.4))
		return easy.interpolate_with(up, _battle)
	if kind == "gun":
		var easy := Transform3D(Basis.from_euler(Vector3(-1.0, 0.1, 0)), hang)
		return easy.interpolate_with(Transform3D(Basis.IDENTITY, chest + Vector3(-0.22, 0.14, -0.52)), _battle)
	var turn := -yaw if side > 0.0 else yaw * 0.6 + 0.4
	var ready := Basis(Vector3.UP, turn)
	var up := Transform3D(ready * Basis.from_euler(Vector3(0.12, 0, -0.5 * side)), chest + ready * Vector3(side * 0.08, -0.04, -0.48))
	var easy := Transform3D(Basis.from_euler(Vector3(-0.42, -0.35 * side, -0.35 * side)), hang + Vector3(0, 0.02, -0.02))
	if plan.get("two_handed", false):  # carried in both hands, a shaft across the body and a sword at the right shoulder, and held out in front in a fight
		up.origin = chest + ready * Vector3(-0.02, -0.06, -0.44)
		if plan.get("shaft", false):
			easy = Transform3D(Basis.from_euler(Vector3(0.85, 1.2, 0)), body * Vector3(0.2, 0.06, -0.29))
		else:
			easy = Transform3D(Basis.from_euler(Vector3(1.0, -0.9, 0)), body * Vector3(0.13, 0.24, -0.33))
	return easy.interpolate_with(up, _battle)


## Bends the elbow so the hand gets there.
func _reach(tag: String, side: float, shoulder: Vector3, target: Vector3, across := 0.0) -> void:
	var way := target - shoulder
	var far := clampf(way.length(), 0.12, ARM * 1.99)
	way = way.normalized()
	var out := Vector3(side * 0.55, -0.6, 0.55).lerp(Vector3(side, -0.35, -0.5), across)  # reaching across, the elbow stays in front of the chest
	out = (out - way * out.dot(way)).normalized()
	var elbow := shoulder + way * far / 2.0 + out * sqrt(maxf(0.0, ARM * ARM - far * far / 4.0))
	_point(bones["arm_" + tag], shoulder, elbow, side)
	_point(bones["fore_" + tag], elbow, shoulder + way * far, side)


func _point(bone: Node3D, from: Vector3, to: Vector3, _side: float) -> void:
	var y := (from - to).normalized()
	var x := (Vector3.RIGHT - y * y.x).normalized() if absf(y.x) < 0.95 else (Vector3.FORWARD * signf(y.x) - y * -y.z * signf(y.x)).normalized()
	bone.transform = Transform3D(Basis(x, y, x.cross(y)), from)


func _beast(stride: float, yaw: float) -> void:
	var torso: Node3D = bones.torso
	torso.position = plan.pivots.torso + Vector3(0, absf(sin(_phase)) * 0.07 * stride + sin(_time * 2.4) * 0.008, 0)
	torso.rotation.x = sin(_phase * 2.0) * 0.06 * stride
	var i := 0
	for tag: String in ["leg_a", "leg_b", "leg_c", "leg_d"]:  # front left, front right, back left, back right
		var step := _phase * 1.3 + (0.0 if i in [0, 3] else PI)
		(bones[tag] as Node3D).rotation.x = sin(step) * 0.75 * stride
		i += 1
	var head: Node3D = bones.arm
	head.position = plan.pivots.arm + Vector3(0, sin(_time * 2.4) * 0.012, -0.22 * _battle * (1.0 - absf(yaw) / 1.5))
	head.rotation = Vector3(-0.1 * _battle + sin(_time * 0.8) * 0.06, -yaw * _battle * 0.7, 0)
	if bones.has("tail"):
		(bones.tail as Node3D).rotation = Vector3(0.15 + 0.2 * stride, sin(_time * (3.0 + 5.0 * stride)) * 0.35, 0)


func _crawler(stride: float, yaw: float) -> void:
	(bones.torso as Node3D).position = plan.pivots.torso + Vector3(0, sin(_time * 3.1) * 0.012 + absf(sin(_phase * 2.0)) * 0.03 * stride, 0)
	for i in 6:
		var leg: Node3D = bones["leg_%d" % i]
		var step := _phase * 2.2 + PI * (i % 2 + i / 3)
		leg.rotation = Vector3(0, sin(step) * 0.42 * stride, (1.0 if i < 3 else -1.0) * maxf(0.0, cos(step)) * 0.3 * stride + sin(_time * 1.6 + i) * 0.02)
	(bones.arm as Node3D).rotation = Vector3(sin(_time * 2.0) * 0.05, -yaw * _battle * 0.8, 0)


## Four legs on a chest. Loose and folded at rest. In a fight one side stabs while the other draws back, and they take turns.
func _claws(yaw: float) -> void:
	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var share := 1.0 if i < 2 else 0.55  # the back pair only helps
		var out := smoothstep(0.0, 1.0, 0.5 - side * yaw / 3.0)
		var sway := sin(_time * 2.2 + i * 1.7) * 0.09
		var fold := lerpf(-0.45, lerpf(0.65, -0.1, out) * share, _battle)
		var knee := lerpf(-0.85, lerpf(-1.0, 0.25, out) * share, _battle)
		(bones["claw_%d" % i] as Node3D).rotation = Vector3(fold + sway, side * lerpf(-0.25, 0.12, out) * _battle, 0)
		(bones["talon_%d" % i] as Node3D).rotation = Vector3(knee - sway, 0, 0)


## Treads, rotors and things that float.
func _machine(stride: float, yaw: float) -> void:
	var torso: Node3D = bones.torso
	var floats: bool = plan.kind == "floating"
	torso.position = plan.pivots.torso + Vector3(0, sin(_time * 2.6) * 0.05 if floats else sin(_time * 31.0) * 0.004 + absf(sin(_phase * 3.0)) * 0.012 * stride, 0)
	torso.rotation.x = -0.14 * stride if floats else sin(_phase * 1.5) * 0.02 * stride
	if bones.has("arm"):
		(bones.arm as Node3D).position = plan.pivots.arm + torso.position - plan.pivots.torso
		(bones.arm as Node3D).rotation.y = -yaw * maxf(_battle, 0.25)
	if bones.has("claw_0"):
		_claws(yaw)
	if bones.has("spin"):
		(bones.spin as Node3D).position = plan.pivots.spin + torso.position - plan.pivots.torso
		(bones.spin as Node3D).rotation.y = _time * 2.2
	if bones.has("spin_2"):
		(bones.spin_2 as Node3D).position = plan.pivots.spin_2 + torso.position - plan.pivots.torso
		(bones.spin_2 as Node3D).rotation = Vector3(_time * 1.3, _time * 0.7, 0)
	if bones.has("turret"):
		(bones.turret as Node3D).rotation.y = sin(_time * 0.6) * 0.35 * (1.0 - _battle)