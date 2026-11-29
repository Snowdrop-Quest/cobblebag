extends Node2D
## A chest standing in the world. Walk up to it and right click (or press
## Space) to open it.
##
## The storage is its child node, a BagChest. This script is only the part
## you can see: the box, its lid, and the "Right click" hint. The lid is open
## exactly while the chest's screen is open.

## How close the player must stand, in pixels.
const REACH := 54.0

@export var color: Color = Color("8a5a2b")

@onready var bag_chest: BagChest = $BagChest

var _is_open: bool = false
var _near: bool = false
var _hint: Label


func _ready() -> void:
	bag_chest.opened.connect(func() -> void: _set_open(true))
	bag_chest.closed.connect(func() -> void: _set_open(false))
	_hint = Label.new()
	_hint.text = "Right click"
	_hint.position = Vector2(-36, -74)
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.add_theme_color_override("font_outline_color", Color("2b2233"))
	_hint.add_theme_constant_override("outline_size", 5)
	_hint.visible = false
	add_child(_hint)


func _set_open(value: bool) -> void:
	_is_open = value
	queue_redraw()


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("cobblebag_player") as Node2D
	_near = player != null and global_position.distance_to(player.global_position) <= REACH
	_hint.visible = _near and not _is_open


func _unhandled_input(event: InputEvent) -> void:
	if not _near or _is_open:
		return
	var button := event as InputEventMouseButton
	var right_click := button != null and button.pressed and button.button_index == MOUSE_BUTTON_RIGHT
	if right_click or event.is_action_pressed("ui_accept"):
		bag_chest.open()
		get_viewport().set_input_as_handled()


# The origin is at the chest's feet, like the stick figure's.
func _draw() -> void:
	var dark := color.darkened(0.45)
	var light := color.lightened(0.25)
	draw_rect(Rect2(-22, -26, 44, 26), color)
	draw_rect(Rect2(-22, -26, 44, 26), dark, false, 2.0)
	if _is_open:
		# The inside, and the lid standing up behind it.
		draw_rect(Rect2(-19, -30, 38, 6), dark)
		draw_rect(Rect2(-22, -48, 44, 16), light)
		draw_rect(Rect2(-22, -48, 44, 16), dark, false, 2.0)
	else:
		draw_rect(Rect2(-24, -38, 48, 14), light)
		draw_rect(Rect2(-24, -38, 48, 14), dark, false, 2.0)
		draw_rect(Rect2(-4, -28, 8, 9), Color("e0a526"))
		draw_rect(Rect2(-4, -28, 8, 9), dark, false, 1.0)
