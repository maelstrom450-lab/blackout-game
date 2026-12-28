class_name HudWindow
extends PanelContainer
## A window you drag by its title, fold down to the title, close, and pull bigger or smaller by a corner.
## Lists and maps show more when you pull; everything else grows as a whole. Right-click a title for its size in percent.
## It keeps its distance to the nearest screen corner, so it stays put when the game window changes size.
## Windows dropped against each other join, on any side: when one folds or grows, those joined to it follow.
## Dragging pulls a window out. With Shift the whole block moves.

const EDGE := 4.0
const GAP := 3.0
const SNAP := 16.0
const LINE_UP := 8.0  # for edges and middles that only line up, without touching
const SIDES: Array[String] = ["under", "above", "right", "left"]
const ZOOMS := [70, 80, 90, 100, 110, 125, 150, 175]
const ZOOM_ITEM := 1000
const SECTION := "layout_4"  # a new name when the layout changes so much that old places make no sense

static var locked := false
static var guides: Array = []  # the lines to light up: [from, to], for whatever is being moved or resized

var key := ""
var corner := Vector2.ZERO  # 0 is left or top, 1 is right or bottom, and across the screen 0.5 is the middle
var gap := Vector2.ZERO  # from that screen corner to the same corner of the window
var on := ""  # the window this one is joined to, and on which side of it
var side := "under"
var folded := false
var is_popup := false  # opened for a moment, never stacked
var fills := false  # as tall as the room below allows, until you move or resize it
var inside: VBoxContainer
var stretch: Control  # what grows when you pull the corner
var stretch_least := Vector2.ZERO
var stretch_most := Vector2.ZERO
var square := false
var brief := ""  # shown in the title while folded
var dragging := false
var zoom := 1.0
var closed := false  # put away with its x, and remembered. For the windows that are always there
var stays := false  # one of those
var own_menu := false  # someone else answers a right-click on the title
var veiled := false  # hidden for now by the Hide UI button, but it keeps its place

static var _sizes: PopupMenu
static var _sized: HudWindow

var _handle: Control
var _width := 0.0
var _title: Label
var _mark: TextureRect
var _brief: Label
var _arrow: Button
var _grip: Control
var _left_room: Control
var _right_room: Control
var _start := {}
var _grab := Vector2.ZERO
var _pressed := false
var _sizing := false
var _size_from := Vector2.ZERO
var _block: HudWindow  # while Shift moves a whole block: the window everything in it hangs on


## A window with a title bar. A bare one has no background, and lets clicks through to the world.
static func make(new_key: String, title: String, width: float, bare := false) -> HudWindow:
	var w := HudWindow.new()
	w.key = new_key
	w.custom_minimum_size.x = width
	w._width = width
	w.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if bare else Ui.style())
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 4)
	w.add_child(all)
	var bar := Ui.row(all, 4)
	w._left_room = w._room(bar)
	w._arrow = Ui.button(bar, "", w.fold)
	w._arrow.custom_minimum_size = Vector2(16, 16)
	w._arrow.flat = true
	w._arrow.tooltip_text = "Fold or unfold. Double-clicking the title does the same."
	w._arrow.draw.connect(w._draw_arrow)
	w._title = Ui.label(bar, title, 13, Color("a9d8ea"))
	w._title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w._title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	w._brief = Ui.label(bar, "", 12)
	var x := Ui.button(bar, "x", w.close)
	x.custom_minimum_size = Vector2(18, 16)
	x.flat = true
	x.tooltip_text = "Close. Esc, Windows brings it back"
	x.add_theme_color_override("font_color", Color("8fa6b8"))
	w._right_room = w._room(bar)
	w.inside = VBoxContainer.new()
	w.inside.add_theme_constant_override("separation", 3)
	all.add_child(w.inside)
	if bare:
		w._title.add_theme_constant_override("outline_size", 5)
		w._title.add_theme_color_override("font_outline_color", Color.BLACK)
		for c: Control in [w, all, w.inside]:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w._add_grip()
	w.grab_by(bar)
	return w


## A window without a title bar, moved by whatever part of it you name with grab_by.
static func slim(new_key: String) -> HudWindow:
	var w := HudWindow.new()
	w.key = new_key
	w.add_theme_stylebox_override("panel", Ui.style())
	w._add_grip.call_deferred()
	return w


## For windows that build their own top row.
func setup_popup(new_key: String, at: Vector2) -> void:
	key = new_key
	is_popup = true
	gap = at
	position = at
	add_theme_stylebox_override("panel", Ui.style(0.97))
	_add_grip.call_deferred()


func grab_by(handle: Control) -> void:
	_handle = handle
	handle.mouse_filter = Control.MOUSE_FILTER_STOP
	handle.gui_input.connect(_on_handle)
	if handle.tooltip_text == "":
		handle.tooltip_text = "Drag to move. Hold Shift to move everything joined to it. Right-click for its size"
	show_lock()


func close() -> void:
	closed = stays
	hide()
	if stays:
		save_all()


func reopen() -> void:
	closed = false
	show()
	save_all()


## How much room it takes on the screen.
func full() -> Vector2:
	return size * zoom


func set_zoom(to: float) -> void:
	zoom = clampf(to, 0.6, 2.0)
	scale = Vector2.ONE * zoom


## Lets the corner away from the screen edge resize this content.
func resize_with(content: Control, least: Vector2, most: Vector2, keep_square := false) -> void:
	stretch = content
	stretch_least = least
	stretch_most = most
	square = keep_square
	_add_grip()


func _add_grip() -> void:
	if _grip:
		return
	var over := Control.new()
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(over)
	_grip = Control.new()
	_grip.size = Vector2(14, 14)
	_grip.tooltip_text = "Drag to resize"
	_grip.z_index = 1
	_grip.draw.connect(_draw_grip)
	_grip.gui_input.connect(_on_grip)
	_grip.mouse_entered.connect(func() -> void: _grip.tooltip_text = "Drag to resize")
	over.add_child(_grip)
	show_lock()


func _room(parent: Control) -> Control:
	var c := Control.new()
	c.custom_minimum_size.x = 8
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.visible = false
	parent.add_child(c)
	return c


func set_title(text: String) -> void:
	_title.text = text


## A small picture in front of the title.
func set_mark(picture: Texture2D, color: Color, behind := false) -> void:
	if _mark == null:
		_mark = TextureRect.new()
		_mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_title.add_sibling(_mark)
		if not behind:
			_title.get_parent().move_child(_mark, _title.get_index())
	_mark.visible = picture != null
	_mark.texture = picture
	_mark.modulate = color


func fold() -> void:
	folded = not folded
	update_fold()
	save_all()


func update_fold() -> void:
	if inside:
		inside.visible = not folded
		# A folded window stays as wide as it was, whatever its title says.
		custom_minimum_size.x = maxf(_width, stretch.custom_minimum_size.x + 14.0) if folded and stretch else _width
		_arrow.queue_redraw()


func show_lock() -> void:
	if _handle:
		_handle.mouse_default_cursor_shape = Control.CURSOR_ARROW if locked else Control.CURSOR_MOVE


## Out of sight and out of the way of the mouse, while everything about its place stays as it is.
func veil(on: bool) -> void:
	if veiled == on:
		return
	veiled = on
	modulate.a = 0.0 if on else 1.0
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if on else Control.MOUSE_BEHAVIOR_INHERITED


func to_front() -> void:
	get_parent().move_child(self, -1)


func others() -> Array[HudWindow]:
	var out: Array[HudWindow] = []
	for c in get_parent().get_children():
		if c is HudWindow and c != self and not (c as HudWindow).is_popup:
			out.append(c)
	return out


## Everything on the screen it can snap to.
func _near() -> Array[HudWindow]:
	var out: Array[HudWindow] = []
	for c in get_parent().get_children():
		if c is HudWindow and c != self and c.visible and not c.veiled and not c.is_queued_for_deletion():
			out.append(c)
	return out


func _find(which: String) -> HudWindow:
	for w in others():
		if w.key == which:
			return w
	return null


## Does this window hang, directly or not, on that one?
func _rests_on(which: String) -> bool:
	var at := self
	for i in 20:
		if at == null or at.on == "":
			return false
		if at.on == which:
			return true
		at = at._find(at.on)
	return true


# --- Where it is --------------------------------------------------------------

## Called every frame by the Hud. What it rests on goes first.
func arrange(screen: Vector2, done: Dictionary) -> void:
	if done.has(key):
		return
	done[key] = true
	if is_popup and not visible:
		return
	var base := _find(on) if on else null
	if base:
		base.arrange(screen, done)
	if fills and not folded:
		_fill(screen, _against(base).y if base and side == "under" and not dragging else position.y)
	var least := get_combined_minimum_size()
	if size != least:
		size = least
	if not dragging:
		var room := full()
		var at := Vector2(lerpf(gap.x, screen.x - gap.x - room.x, corner.x), lerpf(gap.y, screen.y - gap.y - room.y, corner.y))
		if corner.x == 0.5:
			at.x = (screen.x - room.x) / 2.0 + gap.x
		if base:
			at = _against(base)
		position = at.clamp(Vector2.ZERO, (screen - room).max(Vector2.ZERO)).round()
	if _grip:
		_place_grip()


## Where it goes next to the window it is joined to. When that one is put away, this one takes its place.
func _against(base: HudWindow) -> Vector2:
	var room := full()
	var from := base.position
	var to := from + base.full()
	var at := Vector2(lerpf(from.x + gap.x, to.x - gap.x - room.x, corner.x), lerpf(from.y + gap.y, to.y - gap.y - room.y, corner.y))
	var axis := _axis(side)
	if base.visible:
		at[axis] = to[axis] + GAP if _after(side) else from[axis] - GAP - room[axis]
	else:
		at[axis] = to[axis] - room[axis] if base.corner[axis] == 1.0 else from[axis]
	return at


static func _axis(which: String) -> int:
	return 1 if which in ["under", "above"] else 0


static func _after(which: String) -> bool:
	return which in ["under", "right"]


## `top` is where it is about to be. Where it is now can be too high, when it was as tall as the screen a moment ago.
func _fill(screen: Vector2, top: float) -> void:
	var limit := screen.y - EDGE
	for w in others():
		if w.visible and not w.dragging and w.position.y > top and _beside(w, 0):
			limit = minf(limit, w.position.y - GAP)
	var spare := (limit - top) / zoom - (size.y - stretch.size.y)
	stretch.custom_minimum_size.y = clampf(spare, stretch_least.y, stretch_most.y)


## Do the two overlap along the x (0) or y (1) axis, give or take some pixels?
func _beside(w: HudWindow, axis: int, slack := 0.0) -> bool:
	return position[axis] < w.position[axis] + w.full()[axis] + slack and w.position[axis] < position[axis] + full()[axis] + slack


## Remembers the spot it is in now: joined to the window it shares the longest edge with, otherwise by the nearest corner.
func settle() -> void:
	_hold()
	if is_popup:
		return
	var best := 0.0
	var found: HudWindow = null
	for w in others():
		if not w.visible or w.veiled or w.dragging or w._rests_on(key):
			continue
		for which in SIDES:
			var axis := _axis(which)
			var seam := w.position[axis] + w.full()[axis] + GAP - position[axis] if _after(which) else position[axis] + full()[axis] + GAP - w.position[axis]
			var shared := minf(position[1 - axis] + full()[1 - axis], w.position[1 - axis] + w.full()[1 - axis]) - maxf(position[1 - axis], w.position[1 - axis])
			if absf(seam) < 2.0 and shared > maxf(best, 8.0):
				best = shared
				found = w
				side = which
	if found:
		_join(found)


func _join(w: HudWindow) -> void:
	on = w.key
	var axis := _axis(side)
	corner[axis] = 0.0 if _after(side) else 1.0
	gap[axis] = 0.0
	var from := position[1 - axis] - w.position[1 - axis]
	var to := w.position[1 - axis] + w.full()[1 - axis] - position[1 - axis] - full()[1 - axis]
	corner[1 - axis] = 0.0 if absf(from) <= absf(to) else 1.0
	gap[1 - axis] = from if absf(from) <= absf(to) else to
	if side == "under":
		w.fills = false


## On its own again, held by the nearest corner of the screen.
func _hold() -> void:
	var screen := get_viewport_rect().size
	on = ""
	var middle := position + full() / 2.0
	corner = Vector2(1.0 if middle.x > screen.x / 2.0 else 0.0, 1.0 if middle.y > screen.y / 2.0 else 0.0)
	if stretch == null and absf(middle.x - screen.x / 2.0) < 60.0:
		corner.x = 0.5
	var room := full()
	gap = Vector2(lerpf(position.x, screen.x - position.x - room.x, corner.x), lerpf(position.y, screen.y - position.y - room.y, corner.y))
	if corner.x == 0.5:
		gap.x = position.x - (screen.x - room.x) / 2.0


## Those joined to this one stay where they are when it leaves, and find a new neighbor if they touch one.
func _let_go() -> void:
	var left: Array[HudWindow] = others().filter(func(w: HudWindow) -> bool: return w.on == key)
	for w in left:
		w._hold()
	for w in left:
		w.settle()


## The window at the root of this block.
func _root() -> HudWindow:
	var at := self
	for i in 20:
		var next := at._find(at.on) if at.on else null
		if next == null:
			break
		at = next
	return at


## Pulls a dragged window to the windows and screen edges around it, and lines it up with those further off.
func _snapped(at: Vector2) -> Vector2:
	var screen := get_viewport_rect().size
	position = at
	var room := full()
	var out := at
	var lit := [null, null]
	for axis: int in [0, 1]:
		# Each line: where this window would start, which of its edges lights up, and from how far it pulls.
		var lines: Array = [[EDGE, 0, SNAP], [screen[axis] - EDGE - room[axis], 1, SNAP]]
		if axis == 0:
			lines.append([(screen.x - room.x) / 2.0, 2, LINE_UP])
		for w in _near():
			if _block and (w == _block or w._rests_on(_block.key)):
				continue
			var from := w.position[axis]
			var to := from + w.full()[axis]
			if _beside(w, 1 - axis, 40.0):
				lines.append_array([[to + GAP, 0, SNAP], [from - GAP - room[axis], 1, SNAP]])
			var pull := SNAP if _beside(w, axis, 40.0) and _beside(w, 1 - axis, 40.0) else LINE_UP
			lines.append_array([[from, 0, pull], [to - room[axis], 1, pull], [(from + to - room[axis]) / 2.0, 2, LINE_UP / 2.0]])
		var best := INF
		for line: Array in lines:
			var away := absf(line[0] - at[axis])
			if away < line[2] and away < best:
				best = away
				out[axis] = line[0]
				lit[axis] = line[1]
	out = out.clamp(Vector2.ZERO, (screen - room).max(Vector2.ZERO)).round()
	guides = []
	for axis: int in [0, 1]:
		if lit[axis] != null:
			_light(Rect2(out, room), axis, [0.0, 1.0, 0.5][lit[axis]])
	return out


## Lights up the left, right, upper or lower edge of a box, or its middle.
static func _light(box: Rect2, axis: int, at: float) -> void:
	var a := box.position
	var b := box.end
	a[axis] = lerpf(box.position[axis], box.end[axis], at)
	b[axis] = a[axis]
	guides.append([a, b])


## The same for the edge you pull at when resizing: it stops at the edges of its neighbors.
func _edge(axis: int, at: float) -> float:
	var after := corner[axis] < 1.0
	var lines: Array[float] = [get_viewport_rect().size[axis] - EDGE if after else EDGE]
	for w in _near():
		var from := w.position[axis]
		var to := from + w.full()[axis]
		lines.append(to if after else from)
		if _beside(w, 1 - axis, 0.0):
			lines.append(from - GAP if after else to + GAP)
	var out := at
	var best := LINE_UP
	for line in lines:
		if absf(line - at) < best:
			best = absf(line - at)
			out = line
	return out


## How long it gets along an axis when you pull it to this length, with the pull of its neighbors.
func _fitted(axis: int, length: float) -> float:
	if corner[axis] == 0.5:
		return length
	var start := position[axis] if corner[axis] < 1.0 else position[axis] + full()[axis]
	var way := 1.0 if corner[axis] < 1.0 else -1.0
	var out := (_edge(axis, start + way * length) - start) * way
	# Past the screen edge it would push itself back, over whatever is behind it.
	var most := (get_viewport_rect().size[axis] - EDGE - start) if way > 0.0 else start - EDGE
	if out > most:
		out = maxf(most, minf(full()[axis], length))
	if out != length:
		_light(get_rect_now(), axis, 1.0 - corner[axis])
	return out


func get_rect_now() -> Rect2:
	return Rect2(position, full())

# --- Mouse --------------------------------------------------------------------

func _on_handle(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var at := _handle.get_global_transform() * (event as InputEventMouseButton).position
		if event.pressed and event.double_click and inside:
			_pressed = false
			fold()
		elif event.pressed:
			to_front()
			_pressed = not locked
			_grab = at - position
		else:
			_pressed = false
			guides = []
			if dragging:
				dragging = false
				if _block:
					_block.dragging = false
					_block.settle()
					_block = null
				else:
					settle()
				save_all()
		_handle.accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and not own_menu:
		offer_sizes()
		_handle.accept_event()
	elif event is InputEventMouseMotion and _pressed:
		var to := _handle.get_global_transform() * (event as InputEventMouseMotion).position - _grab
		if not dragging and to.distance_to(position) > 4.0:
			dragging = true
			if (event as InputEventMouseMotion).shift_pressed:
				_block = _root()
				_block.dragging = true
			else:
				_let_go()
				on = ""
				fills = false
		if dragging and _block:
			_carry(to)
		elif dragging:
			position = _snapped(to)


## Moves the whole block, and keeps all of it on the screen.
func _carry(to: Vector2) -> void:
	var from := position
	var by := _snapped(to) - from
	position = from
	var screen := get_viewport_rect().size
	var all := _block.get_rect_now()
	var joined: Array[HudWindow] = others().filter(func(w: HudWindow) -> bool: return w != _block and w._rests_on(_block.key))
	if self != _block:
		joined.append(self)
	for w in joined:
		if w.visible:
			all = all.merge(w.get_rect_now())
	by = by.clamp(-all.position, (screen - all.end).max(-all.position))
	_block.position += by
	for w in joined:
		w.position += by


## The sizes to pick from, added to any menu.
func add_sizes(menu: PopupMenu) -> void:
	for percent: int in ZOOMS:
		menu.add_radio_check_item("Size %d%%" % percent, ZOOM_ITEM + percent)
		menu.set_item_checked(-1, percent == roundi(zoom * 100.0))


func pick_size(id: int) -> void:
	if id > ZOOM_ITEM:
		set_zoom((id - ZOOM_ITEM) / 100.0)
		save_all()


func offer_sizes() -> void:
	if not is_instance_valid(_sizes):
		_sizes = PopupMenu.new()
		get_parent().add_child(_sizes)
		_sizes.id_pressed.connect(func(id: int) -> void:
			if is_instance_valid(_sized):
				_sized.pick_size(id))
	_sized = self
	_sizes.clear()
	add_sizes(_sizes)
	_sizes.position = Vector2i(get_global_mouse_position())
	_sizes.popup()


func _on_grip(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			to_front()
			_sizing = true
			_grip.tooltip_text = ""  # it would stay open after the drag, and take the next Esc
			fills = false
			_grab = _grip.get_global_transform() * (event as InputEventMouseButton).position
			_size_from = stretch.size if stretch else full()
		elif _sizing:
			_sizing = false
			guides = []
			save_all()
		_grip.accept_event()
	elif event is InputEventMouseMotion and _sizing:
		var by := _grip.get_global_transform() * (event as InputEventMouseMotion).position - _grab
		guides = []
		if stretch:
			var want := _size_from + by / zoom * (Vector2.ONE - corner * 2.0)
			var rest := size - stretch.size
			for axis: int in [0, 1]:
				if not square and stretch_most[axis] > 0.0:
					want[axis] = _fitted(axis, (want[axis] + rest[axis]) * zoom) / zoom - rest[axis]
			resize_to(want)
		else:  # as a whole, by whichever side you pull further
			var way := Vector2(2.0 if corner.x == 0.5 else 1.0 - corner.x * 2.0, 1.0 - corner.y * 2.0)
			var share := (_size_from + by * way) / size
			var axis := 0 if absf(share.x - _size_from.x / size.x) > absf(share.y - _size_from.y / size.y) else 1
			set_zoom(_fitted(axis, share[axis] * size[axis]) / size[axis])


func resize_to(to: Vector2) -> void:
	if square:
		to = Vector2.ONE * maxf(to.x, to.y)
	stretch.custom_minimum_size = to.clamp(stretch_least, stretch_most).round()


## The grip sits in the corner that moves, the one farthest from the screen corner it is held by.
func _place_grip() -> void:
	_grip.visible = not folded and not locked
	var far := Vector2.ONE - corner
	if corner.x == 0.5:
		far.x = 1.0
	var inner := (_grip.get_parent() as Control).size
	_grip.position = Vector2(lerpf(-6.0, inner.x - 8.0, far.x), lerpf(-6.0, inner.y - 8.0, far.y))
	_grip.mouse_default_cursor_shape = Control.CURSOR_FDIAGSIZE if far.x == far.y else Control.CURSOR_BDIAGSIZE
	if _left_room:
		_left_room.visible = _grip.visible and far == Vector2.ZERO
		_right_room.visible = _grip.visible and far == Vector2(1, 0)
	_grip.queue_redraw()


func _draw_grip() -> void:
	var far := Vector2.ONE - corner
	if corner.x == 0.5:
		far.x = 1.0
	var tip := far * 12.0 + Vector2.ONE
	var way := Vector2.ONE - far * 2.0
	_grip.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(way.x * 9.0, 0), tip + Vector2(0, way.y * 9.0)]), Color("5d7488"))


func _draw_arrow() -> void:
	var c := _arrow.size / 2.0
	var points := [Vector2(-2.5, -4), Vector2(3.5, 0), Vector2(-2.5, 4)] if folded else [Vector2(-4, -2.5), Vector2(4, -2.5), Vector2(0, 3.5)]
	_arrow.draw_colored_polygon(PackedVector2Array(points.map(func(p: Vector2) -> Vector2: return c + p)), Color("8fc4e8"))


func show_brief() -> void:
	if _brief:
		_brief.text = brief if folded else ""


# --- Remembered on this computer, for every character ----------------------------

func save_all() -> void:
	var file := ConfigFile.new()
	file.load(Sounds.settings)
	for c in get_parent().get_children():
		if c is HudWindow and not c.is_queued_for_deletion():
			var w := c as HudWindow
			var d := {"corner": w.corner, "gap": w.gap, "on": w.on, "side": w.side, "folded": w.folded, "zoom": w.zoom, "closed": w.closed}
			if w.stretch and not w.fills:
				d["size"] = w.stretch.custom_minimum_size
			file.set_value(SECTION, w.key, d)
	file.set_value(SECTION, "locked", locked)
	file.save(Sounds.settings)


## Anything odd in the file is ignored, and the window stays where it starts.
func restore(file: ConfigFile) -> void:
	var d: Variant = file.get_value(SECTION, key, false)
	if not d is Dictionary or not d.get("corner") is Vector2 or not d.get("gap") is Vector2 or not (d.gap as Vector2).is_finite():
		return
	corner = (d.corner as Vector2).clamp(Vector2.ZERO, Vector2.ONE).snapped(Vector2(0.5 if stretch == null else 1.0, 1.0))
	gap = d.gap
	on = str(d.get("on", "")) if not is_popup and d.get("side") in SIDES else ""
	side = d.side if on else "under"
	folded = inside != null and d.get("folded") == true
	closed = stays and d.get("closed") == true
	visible = visible and not closed
	if d.get("zoom") is float and is_finite(d.zoom):
		set_zoom(d.zoom)
	if stretch:
		fills = fills and not d.has("size")
		if d.get("size") is Vector2 and (d.size as Vector2).is_finite():
			resize_to(d.size)
	update_fold()
