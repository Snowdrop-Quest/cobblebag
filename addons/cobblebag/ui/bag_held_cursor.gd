class_name BagHeldCursor
extends Control
## The picture of the held stack, following the mouse. It only draws: it
## ignores the mouse, so it never takes a click from the slot under it.

var _icon: TextureRect
var _qty: Label


func _init() -> void:
	top_level = true
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var side := BagStyle.slot_size - 8
	size = Vector2(side, side)

	_icon = TextureRect.new()
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.size = size
	add_child(_icon)

	_qty = BagStyle.label("", BagStyle.text_light, BagStyle.small_font_size)
	_qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_qty.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_qty.add_theme_color_override("font_outline_color", BagStyle.text)
	_qty.add_theme_constant_override("outline_size", 5)
	_qty.size = size + Vector2(4, 4)
	add_child(_qty)
	set_process(false)


func _process(_delta: float) -> void:
	global_position = get_global_mouse_position() + Vector2(8, 8)


## Shows whatever is held, or hides when nothing is.
func show_held(held: Dictionary) -> void:
	var item: BagItem = null if held.is_empty() else BagItem.find(held["id"])
	if item == null:
		visible = false
		set_process(false)
		return
	_icon.texture = item.get_icon()
	_qty.text = str(held["qty"]) if held["qty"] > 1 else ""
	global_position = get_global_mouse_position() + Vector2(8, 8)
	visible = true
	set_process(true)
