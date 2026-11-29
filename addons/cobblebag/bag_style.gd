class_name BagStyle
extends RefCounted
## How Cobblebag looks: every colour and size in one place.
##
## Change a value here, or set it from your own code before the screen is
## made, for example: BagStyle.panel = Color("202830")

## The side of one slot, in pixels. Icons are drawn 8 smaller.
static var slot_size: int = 40

static var panel: Color = Color("f3ead3")
static var panel_border: Color = Color("2f4a34")
static var slot_fill: Color = Color("e6dbbd")
static var slot_border: Color = Color("8fb58a")
static var selected_border: Color = Color("e0a526")
static var text: Color = Color("2b2233")
static var text_light: Color = Color("ffffff")
static var category_text: Color = Color("9e4073")
static var note_text: Color = Color("26802f")
static var warning_text: Color = Color("b32626")
static var backdrop: Color = Color(0, 0, 0, 0.4)

## A slot whose item will never go where the open chest would send it.
static var refused_tint: Color = Color(0.35, 0.35, 0.38, 0.28)
static var refused_border: Color = Color(0.42, 0.42, 0.45, 0.85)
static var refused_fill: Color = Color(0.1, 0.1, 0.12, 0.45)
## A slot whose item is refused only for now. It keeps its colour.
static var soft_refused_tint: Color = Color(1, 1, 1, 0.6)

static var font_size: int = 16
static var small_font_size: int = 13


## The box round a grid of slots, the window and the hover box.
static func frame_box(border_width: int = 2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = panel
	box.border_color = panel_border
	box.set_border_width_all(border_width)
	box.set_content_margin_all(border_width + 4)
	return box


## One slot. A slot refused for good wins over selected.
static func slot_box(selected: bool, refused_hard: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	if refused_hard:
		box.bg_color = refused_fill
		box.border_color = refused_border
		box.set_border_width_all(1)
	elif selected:
		box.bg_color = slot_fill.darkened(0.12)
		box.border_color = selected_border
		box.set_border_width_all(3)
	else:
		box.bg_color = slot_fill
		box.border_color = slot_border
		box.set_border_width_all(1)
	box.set_content_margin_all(0)
	return box


## A label in the bag's own colours.
static func label(words: String = "", color: Color = text, size: int = font_size) -> Label:
	var made := Label.new()
	made.text = words
	made.add_theme_color_override("font_color", color)
	made.add_theme_font_size_override("font_size", size)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made
