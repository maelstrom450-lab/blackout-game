class_name EffectBoard
extends Control
## Everything that works on you, as small pictures in the free corner of the Equipment window: the bad ones first, in red.
## The more there are, the smaller they get, so the window itself never changes size.

const GAP := 2.0
const STRIP := 4.0  # under each picture: how much of its time is left
const BIGGEST := 30.0
const AT_LEAST := 9  # room for this many is kept, so the pictures don't change size all the time

var wear := EffectTile.new(true)  # worn gear always comes first
var _tiles: Array[EffectTile] = [wear]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wear)
	wear.hide()
	resized.connect(_place)


func show_effects(effects: Array, weak: Dictionary) -> void:
	var list := EffectTile.worst_first(effects)
	var before := _count()
	wear.visible = not weak.is_empty()
	if wear.visible:
		wear.show_wear(weak)
	while _tiles.size() <= list.size():
		var tile := EffectTile.new(true)
		add_child(tile)
		_tiles.append(tile)
	for i in _tiles.size() - 1:
		_tiles[i + 1].visible = i < list.size()
		if i < list.size():
			_tiles[i + 1].show_effect(list[i])
	if _count() != before:
		_place()


func _count() -> int:
	return _tiles.filter(func(t: EffectTile) -> bool: return t.visible).size()


## The columns and the width that give the biggest pictures this many can have here.
func fit(count: int) -> Array:
	var best := [1, 0.0]
	for columns in range(1, 9):
		var rows := ceilf(maxi(count, AT_LEAST) / float(columns))
		var side := minf(BIGGEST, minf((size.x - GAP * (columns - 1)) / columns, (size.y - GAP * (rows - 1)) / rows - STRIP))
		if side > best[1]:
			best = [columns, side]
	return [best[0], floorf(best[1])]


func _place() -> void:
	var way := fit(_count())
	var i := 0
	for tile in _tiles:
		if not tile.visible:
			continue
		@warning_ignore("integer_division")
		tile.position = Vector2(i % int(way[0]), i / int(way[0])) * Vector2(way[1] + GAP, way[1] + STRIP + GAP)
		tile.size = Vector2(way[1], way[1] + STRIP)
		tile.queue_redraw()
		i += 1