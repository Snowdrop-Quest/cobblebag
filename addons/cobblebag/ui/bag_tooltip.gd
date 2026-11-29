class_name BagTooltip
extends PanelContainer
## The hover box over a slot: the item's name, its category, its description,
## any notes ("+10 Energy"), and a reason line when the slot is refused.

## A long description wraps at this width rather than crossing the screen.
const WIDTH_PX := 240.0

var _lines: VBoxContainer


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", BagStyle.tooltip_box())
	_lines = VBoxContainer.new()
	_lines.add_theme_constant_override("separation", 2)
	_lines.custom_minimum_size.x = WIDTH_PX
	add_child(_lines)


func populate(item: BagItem, refusal_note: String = "") -> void:
	_lines.add_child(BagStyle.label(item.display_name, BagStyle.skin.text_main, BagStyle.skin.font_size + 2))
	if not item.category.is_empty():
		# "dirty_dishes" reads as "Dirty Dishes".
		_lines.add_child(BagStyle.label(item.category.capitalize(), BagStyle.skin.text_category, BagStyle.skin.small_font_size))
	if not item.description.is_empty():
		_lines.add_child(_wrapped(item.description, BagStyle.skin.text_main))
	for note in item.notes:
		_lines.add_child(BagStyle.label(note, BagStyle.skin.text_note))
	if not refusal_note.is_empty():
		_lines.add_child(_wrapped(refusal_note, BagStyle.skin.text_warning))


func _wrapped(words: String, color: Color) -> Label:
	var made := BagStyle.label(words, color)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.custom_minimum_size.x = WIDTH_PX
	return made
