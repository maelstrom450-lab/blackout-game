class_name HudWindow
extends PanelContainer
## A window you drag by its title, fold down to the title, close, and pull bigger or smaller by a corner.
## Lists and maps show more when you pull; everything else grows as a whole. Right-click a title for its size in percent.
## It keeps its distance to the nearest screen corner, so it stays put when the game window changes size.
## Windows dropped against each other stack: when one folds, the next closes up.

const EDGE := 6.0
const GAP := 6.0
const SNAP := 16.0
const ZOOMS := [70, 80, 90, 100, 110, 125, 150, 175]
const ZOOM_ITEM := 1000
const SECTION := "layout_3"  # a new name when the layout changes so much that old places make no sense

static var locked := false

var key := ""
var corner := Vector2.ZERO  # 0 is left or top, 1 is right or bottom, and across the screen 0.5 is the middle
var gap := Vector2.ZERO  # from that screen corner to the same corner of the window
var on := ""  # the window this one is stacked against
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
		if c is HudWindow and c != self and c.visible and not c.is_queued_for_deletion():
			out.append(c)
	return out


func _find(which: String) -> HudWindow:
	for w in others():
		if w.key == which:
			return w
	return null


## Is this window stacked, directly or not, on that one?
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
	if fills and not folded:
		_fill(screen)
	var least := get_combined_minimum_size()
	if size != least:
		size = least
	var base := _find(on) if on else null
	if base:
		base.arrange(screen, done)
	if not dragging:
		var room := full()
		var at := Vector2(lerpf(gap.x, screen.x - gap.x - room.x, corner.x), lerpf(gap.y, screen.y - gap.y - room.y, corner.y))
		if corner.x == 0.5:
			at.x = (screen.x - room.x) / 2.0 + gap.x
		if base and corner.y == 0.0:
			at.y = base.position.y + (base.full().y + GAP if base.visible else 0.0)
		elif base:
			at.y = (base.position.y - GAP if base.visible else base.position.y + base.full().y) - room.y
		position = at.clamp(Vector2.ZERO, (screen - room).max(Vector2.ZERO)).round()
	if _grip:
		_place_grip()


func _fill(screen: Vector2) -> void:
	var limit := screen.y - EDGE
	for w in others():
		if w.visible and not w.dragging and w.position.y > position.y and _beside(w, 0):
			limit = minf(limit, w.position.y - GAP)
	var spare := (limit - position.y) / zoom - (size.y - stretch.size.y)
	stretch.custom_minimum_size.y = clampf(spare, stretch_least.y, stretch_most.y)


## Do the two overlap along the x (0) or y (1) axis, give or take some pixels?
func _beside(w: HudWindow, axis: int, slack := 0.0) -> bool:
	return position[axis] < w.position[axis] + w.full()[axis] + slack and w.position[axis] < position[axis] + full()[axis] + slack


## Remembers the spot it is in now: against another window if it touches one, otherwise by the nearest corner.
func settle() -> void:
	var screen := get_viewport_rect().size
	on = ""
	var middle := position + full() / 2.0
	corner = Vector2(1.0 if middle.x > screen.x / 2.0 else 0.0, 1.0 if middle.y > screen.y / 2.0 else 0.0)
	if stretch == null and absf(middle.x - screen.x / 2.0) < 60.0:
		corner.x = 0.5
	if not is_popup:
		for w in others():
			if not w.visible or not _beside(w, 0) or w._rests_on(key):
				continue
			var under := w.corner.y == 0.0 and absf(w.position.y + w.full().y + GAP - position.y) < 1.5
			var above := w.corner.y == 1.0 and absf(w.position.y - GAP - full().y - position.y) < 1.5
			if under or above:
				on = w.key
				corner.y = w.corner.y
				w.fills = w.fills and not under
				break
	_measure(screen)


func _measure(screen: Vector2) -> void:
	var room := full()
	gap = Vector2(lerpf(position.x, screen.x - position.x - room.x, corner.x), lerpf(position.y, screen.y - position.y - room.y, corner.y))
	if corner.x == 0.5:
		gap.x = position.x - (screen.x - room.x) / 2.0


## Those stacked on this one stay where they are when it leaves.
func _let_go() -> void:
	for w in others():
		if w.on == key:
			w.on = ""
			w._measure(get_viewport_rect().size)


## Pulls a dragged window to screen edges and to the windows next to it.
func _snapped(at: Vector2) -> Vector2:
	var screen := get_viewport_rect().size
	position = at
	var room := full()
	var out := at
	for axis: int in [0, 1]:
		var lines: Array[float] = [EDGE, screen[axis] - EDGE - room[axis]]
		for w in _near():
			if _beside(w, 1 - axis, 40.0):
				var from := w.position[axis]
				var to := from + w.full()[axis]
				lines.append_array([from, to - room[axis], to + GAP, from - GAP - room[axis]])
		var best := SNAP
		for line in lines:
			if absf(line - at[axis]) < best:
				best = absf(line - at[axis])
				out[axis] = line
	return out.clamp(Vector2.ZERO, (screen - room).max(Vector2.ZERO)).round()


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
			if dragging:
				dragging = false
				settle()
				save_all()
		_handle.accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and not own_menu:
		_offer_sizes()
		_handle.accept_event()
	elif event is InputEventMouseMotion and _pressed:
		var to := _handle.get_global_transform() * (event as InputEventMouseMotion).position - _grab
		if not dragging and to.distance_to(position) > 4.0:
			dragging = true
			_let_go()
			on = ""
			if fills:
				fills = false
		if dragging:
			position = _snapped(to)


## The sizes to pick from, added to any menu.
func add_sizes(menu: PopupMenu) -> void:
	for percent: int in ZOOMS:
		menu.add_radio_check_item("Size %d%%" % percent, ZOOM_ITEM + percent)
		menu.set_item_checked(-1, percent == roundi(zoom * 100.0))


func pick_size(id: int) -> void:
	if id > ZOOM_ITEM:
		set_zoom((id - ZOOM_ITEM) / 100.0)
		save_all()


func _offer_sizes() -> void:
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
			fills = false
			_grab = _grip.get_global_transform() * (event as InputEventMouseButton).position
			_size_from = stretch.size if stretch else full()
		elif _sizing:
			_sizing = false
			save_all()
		_grip.accept_event()
	elif event is InputEventMouseMotion and _sizing:
		var by := _grip.get_global_transform() * (event as InputEventMouseMotion).position - _grab
		if stretch:
			resize_to(_size_from + by / zoom * (Vector2.ONE - corner * 2.0))
		else:  # as a whole, by whichever side you pull further
			var way := Vector2(2.0 if corner.x == 0.5 else 1.0 - corner.x * 2.0, 1.0 - corner.y * 2.0)
			var share := (_size_from + by * way) / size
			set_zoom(share.x if absf(share.x - _size_from.x / size.x) > absf(share.y - _size_from.y / size.y) else share.y)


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
			var d := {"corner": w.corner, "gap": w.gap, "on": w.on, "folded": w.folded, "zoom": w.zoom, "closed": w.closed}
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
	on = str(d.get("on", "")) if not is_popup else ""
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
