class_name EffectBoard
extends Control
## Everything that works on you, as small pictures in the free corner of the Equipment window: the bad ones first, in red.
## The more there are, the smaller they get, so the window itself never changes size.

const GAP := 2.0
const STRIP := 4.0  # under each picture: how much of its time is left
const BIGGEST := 30.0
const AT_LEAST := 9  # room for this many is kept, so the pictures don't change size all the time

var _tiles: Array[EffectTile] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_place)


func show_effects(effects: Array) -> void:
	var list := EffectTile.worst_first(effects)
	var before := _count()
	while _tiles.size() < list.size():
		var tile := EffectTile.new(true)
		add_child(tile)
		_tiles.append(tile)
	for i in _tiles.size():
		_tiles[i].visible = i < list.size()
		if i < list.size():
			_tiles[i].show_effect(list[i])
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
	for i in _tiles.size():
		@warning_ignore("integer_division")
		_tiles[i].position = Vector2(i % int(way[0]), i / int(way[0])) * Vector2(way[1] + GAP, way[1] + STRIP + GAP)
		_tiles[i].size = Vector2(way[1], way[1] + STRIP)
		_tiles[i].queue_redraw()