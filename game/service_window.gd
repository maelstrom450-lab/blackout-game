class_name ServiceWindow
extends HudWindow
## A window opened by talking to someone. It closes when you walk away.

var main: GameMain
var npc: Dictionary
var body: VBoxContainer
var _top: Container


func _init() -> void:
	setup_popup("service", Vector2(301, 8))
	custom_minimum_size = Vector2(580, 0)


func _ready() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var top := Ui.row(v)
	grab_by(top)
	_top = top
	Ui.label(top, npc.name, 19, Ui.GOLD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.button(top, "Close", queue_free)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 4)
	v.add_child(body)
	build()


func _process(_delta: float) -> void:
	if main.player().pos.distance_to(npc.pos) > GameData.use_reach + 0.5 or not main.sim.arena.npcs.has(npc):
		queue_free()


## A button beside Close, for people who both trade and have work for you.
func add_switch(text: String, act: Callable) -> void:
	var b := Ui.button(_top, text, act)
	_top.move_child(b, _top.get_child_count() - 2)
	b.add_theme_color_override("font_color", Color("ffd27a"))


func build() -> void:
	pass


## What clicking a pack item does while this is open, or "" for the usual.
func pack_hint(_item: Item) -> String:
	return ""


func pack_clicked(_item: Item) -> void:
	pass


## Called ten times a second while open.
func refresh() -> void:
	pass
