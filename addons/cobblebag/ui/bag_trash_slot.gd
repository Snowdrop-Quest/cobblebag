class_name BagTrashSlot
extends PanelContainer
## The trash can beside the bag.
##
## Click it while holding a stack and the stack is thrown away: left click
## for all of it, right click for one. Click it with an empty hand and the
## last thing thrown away comes back, all or one the same way.

const TRASH_ICON: Texture2D = preload("res://addons/cobblebag/ui/trash.png")

var bag: CobblebagManager
var _icon: TextureRect
var _qty: Label


func _init() -> void:
	custom_minimum_size = Vector2(BagStyle.slot_size, BagStyle.slot_size)
	size_flags_vertical = Control.SIZE_SHRINK_END
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", BagStyle.slot_box(false, false))

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 4)
	add_child(margin)

	_icon = TextureRect.new()
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	margin.add_child(_icon)

	_qty = BagStyle.label("", BagStyle.text_light, BagStyle.small_font_size)
	_qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_qty.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_qty.add_theme_color_override("font_outline_color", BagStyle.text)
	_qty.add_theme_constant_override("outline_size", 5)
	add_child(_qty)


func setup(manager: CobblebagManager) -> void:
	bag = manager
	bag.trash_changed.connect(_refresh)
	bag.items_changed.connect(_refresh)
	_refresh()


# Shows the bin when empty, and the thrown-away item when there is something
# to take back, so the player can see there is an undo.
func _refresh() -> void:
	var trashed: Dictionary = bag.trashed_item
	var item: BagItem = null if trashed.is_empty() else BagItem.find(trashed["id"])
	if item == null:
		_icon.texture = TRASH_ICON
		_icon.modulate = Color.WHITE
		_qty.text = ""
		tooltip_text = "Trash: click while holding something to throw it away"
		return
	_icon.texture = item.get_icon()
	_icon.modulate = Color(1, 1, 1, 0.6)
	_qty.text = str(trashed["qty"]) if trashed["qty"] > 1 else ""
	tooltip_text = "Click with an empty hand to take back %d x %s" % [trashed["qty"], item.display_name]


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or bag == null:
		return
	var whole_stack: bool = button.button_index == MOUSE_BUTTON_LEFT
	if not whole_stack and button.button_index != MOUSE_BUTTON_RIGHT:
		return
	if not bag.held_item.is_empty():
		if whole_stack:
			bag.trash_held_item()
		else:
			bag.trash_one_from_held()
	else:
		bag.restore_trashed_item(-1 if whole_stack else 1)
	accept_event()
