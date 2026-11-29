class_name BagSlot
extends PanelContainer
## One cell of a grid, showing one slot of a BagStore.
##
## A slot is "dumb": it draws what it is told and reports what was clicked.
## The grid that owns it decides what a click means.

signal left_clicked(index: int)
signal right_clicked(index: int)
signal shift_left_clicked(index: int)
signal shift_right_clicked(index: int)
signal ctrl_left_clicked(index: int)
## A click landed on a slot that is refused. The click does nothing else.
signal refused_clicked(index: int)

const DEFAULT_REFUSAL_NOTE := "(will not go in there)"

## Which slot of the store this cell shows.
var slot_index: int = -1
var store: BagStore = null

## True while this slot's item is not allowed where the open chest would send
## it. A refused slot answers no clicks at all, so the player cannot lift an
## item and then find nowhere to put it.
var refused: bool = false
## True when the refusal is only for now: the item keeps its colour.
var refused_soft: bool = false
var refusal_note: String = DEFAULT_REFUSAL_NOTE

var _selected: bool = false
var _icon: TextureRect
var _qty: Label


func _init() -> void:
	custom_minimum_size = Vector2(BagStyle.slot_size, BagStyle.slot_size)
	mouse_filter = Control.MOUSE_FILTER_STOP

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

	_restyle()


## Points this cell at a slot of a store, and draws it.
func bind(index: int, slot_store: BagStore) -> void:
	slot_index = index
	store = slot_store
	refresh()


## Redraws from the store.
func refresh() -> void:
	var slot = null if store == null else store.get_slot(slot_index)
	var item: BagItem = null if slot == null else BagItem.find(slot["id"])
	if item == null:
		_icon.texture = null
		_qty.text = ""
		tooltip_text = ""
		return
	_icon.texture = item.get_icon()
	# A number only once there is more than one.
	_qty.text = str(slot["qty"]) if slot["qty"] > 1 else ""
	# Never shown: Godot only asks for the hover box when this is not empty.
	tooltip_text = item.display_name


func set_selected(value: bool) -> void:
	if _selected == value:
		return
	_selected = value
	_restyle()


## Sets the hover box's reason line. "" puts the usual wording back.
func set_refusal_note(note: String) -> void:
	refusal_note = DEFAULT_REFUSAL_NOTE if note.strip_edges().is_empty() else note


## Greys the slot out and stops it answering clicks. `soft` is the gentler
## look for "not right now".
func set_refused(value: bool, soft: bool = false) -> void:
	var wanted_soft := soft and value
	if refused == value and refused_soft == wanted_soft:
		return
	refused = value
	refused_soft = wanted_soft
	var tint := Color.WHITE
	if refused:
		tint = BagStyle.soft_refused_tint if refused_soft else BagStyle.refused_tint
	_icon.modulate = tint
	_qty.modulate = tint
	_restyle()


func _restyle() -> void:
	add_theme_stylebox_override("panel", BagStyle.slot_box(_selected, refused and not refused_soft))


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index != MOUSE_BUTTON_LEFT and button.button_index != MOUSE_BUTTON_RIGHT:
		return
	# A refused slot swallows the click, so it cannot fall through to whatever
	# is behind the grid.
	if refused:
		refused_clicked.emit(slot_index)
	elif button.button_index == MOUSE_BUTTON_RIGHT:
		if button.shift_pressed:
			shift_right_clicked.emit(slot_index)
		else:
			right_clicked.emit(slot_index)
	elif button.shift_pressed:
		shift_left_clicked.emit(slot_index)
	elif button.ctrl_pressed or button.meta_pressed:
		ctrl_left_clicked.emit(slot_index)
	else:
		left_clicked.emit(slot_index)
	accept_event()


## The hover box: name, category, description, notes. Godot calls this each
## time the box is about to show.
func _make_custom_tooltip(_for_text: String) -> Object:
	var slot = null if store == null else store.get_slot(slot_index)
	if slot == null:
		return null
	var item := BagItem.find(slot["id"])
	if item == null:
		return null
	var tip := BagTooltip.new()
	tip.populate(item, refusal_note if refused else "")
	return tip
