extends Node2D
## The player of the walk-about demo: a stick figure drawn in code, so the
## demo needs no art. Walk with the arrow keys or WASD.
##
## It knows one thing about Cobblebag: it shows the selected item in its hand.
## Picking things up is the pickup's job (pickup.gd), and opening chests is
## the chest's (world_chest.gd). Both find this node by its group.

@export var speed: float = 230.0
@export var color: Color = Color("2b2233")

var _stride: float = 0.0
var _facing: float = 1.0
var _moving: bool = false
var _hand: Sprite2D


func _ready() -> void:
	add_to_group("cobblebag_player")
	_hand = Sprite2D.new()
	_hand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hand.scale = Vector2(1.5, 1.5)
	add_child(_hand)
	Cobblebag.selection_changed.connect(func(_index: int) -> void: _show_selected())
	Cobblebag.bag_changed.connect(_show_selected)
	_show_selected()


# The selected slot's item goes in the hand. This is all "equipping" is.
func _show_selected() -> void:
	var slot = Cobblebag.get_selected()
	var item: BagItem = null if slot == null else Cobblebag.get_item(slot["id"])
	_hand.texture = null if item == null else item.get_icon()


func _process(delta: float) -> void:
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if direction == Vector2.ZERO:
		direction = Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	_moving = direction != Vector2.ZERO
	if _moving:
		position += direction.normalized() * speed * delta
		var view := get_viewport_rect().size
		position = position.clamp(Vector2(20, 70), view - Vector2(20, 70))
		if direction.x != 0.0:
			_facing = signf(direction.x)
		_stride += delta * 12.0
	else:
		_stride = 0.0
	_hand.position = Vector2(15.0 * _facing, -22.0 + sin(_stride) * 2.0)
	queue_redraw()


# The origin is at the feet, so things further down the screen draw in front.
func _draw() -> void:
	var swing := sin(_stride) * 9.0 if _moving else 0.0
	var hip := Vector2(0, -18)
	var neck := Vector2(0, -38)
	var shoulder := Vector2(0, -33)
	# Legs, body, the arm behind, the arm holding the item, head.
	draw_line(hip, Vector2(-6 + swing, 0), color, 3.0, true)
	draw_line(hip, Vector2(6 - swing, 0), color, 3.0, true)
	draw_line(neck, hip, color, 3.0, true)
	draw_line(shoulder, Vector2(-9.0 * _facing - swing * 0.6, -20), color, 3.0, true)
	draw_line(shoulder, Vector2(11.0 * _facing, -22.0 + sin(_stride) * 2.0), color, 3.0, true)
	draw_circle(Vector2(0, -46), 8.0, Color("f3ead3"))
	draw_arc(Vector2(0, -46), 8.0, 0.0, TAU, 24, color, 3.0, true)
	draw_circle(Vector2(3.0 * _facing, -47), 1.4, color)
