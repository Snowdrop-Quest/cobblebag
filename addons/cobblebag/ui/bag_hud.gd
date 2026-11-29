class_name BagHud
extends CanvasLayer
## The whole inventory on screen. Put ONE of these in your game (instance
## bag_hud.tscn anywhere in your main scene) and you have:
##
##  - the hotbar along the bottom, always there;
##  - the bag, opened and closed with E;
##  - the chest screen, shown when a BagChest is opened: the chest on top and
##    the bag underneath;
##  - the trash slot, the hover boxes, and the stack that follows the mouse.
##
## Clicks:
##   left click         take the whole stack, or put the held stack down
##   right click        take one, or put one down
##   shift + right      take half
##   shift + left       send the stack to the chest (or to the next row)
##   ctrl + left        send one item to the chest
## Keys: E opens and closes, Tab turns the rows, 1 to = and the mouse wheel
## choose the selected slot.

## Pause the game while the bag or a chest is open.
@export var pause_when_open: bool = true
## Which way the mouse wheel moves the selection.
@export_enum("Wheel up moves right:1", "Wheel up moves left:-1") var scroll_direction: int = 1
## Show the trash slot beside the open bag.
@export var show_trash: bool = true
## How the bag looks: a BagSkin file. Leave it empty for the look the demos
## have. Make one in the skin editor, addons/cobblebag/demo/skins.
@export var skin: BagSkin
## What the bag's own screen is called.
@export var bag_title: String = "Bag"

## The bag or a chest was opened.
signal opened
## It was closed again.
signal closed
## The player clicked outside the window while holding a stack. Connect this
## to drop the items into your world; the stack has already left the cursor.
## With nothing connected, a click outside does nothing.
signal dropped_outside(item_id: String, qty: int)

var bag: CobblebagManager
var is_open: bool = false
## Which row of the bag is the hotbar just now. Tab turns it.
var row_offset: int = 0

var hotbar: BagGrid
var bag_grid: BagGrid
var chest_grid: BagGrid
var trash: BagTrashSlot
var window: PanelContainer

var _chest: BagChest = null
var _root: Control
var _rebuild_queued: bool = false
var _paused_by_me: bool = false
var _backdrop: ColorRect
var _center: CenterContainer
var _title: Label
var _notice: Label
var _cursor: BagHeldCursor
var _notice_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bag = get_node_or_null("/root/Cobblebag")
	if bag == null:
		push_error("Cobblebag: switch the add-on on in Project Settings > Plugins, then run again.")
		return
	if skin != null:
		bag.set_skin(skin)
	_build()
	bag.skin_changed.connect(_queue_rebuild)
	bag.chest_requested.connect(open_chest)
	bag.transfer_refused.connect(show_notice)
	bag.held_changed.connect(func() -> void: _cursor.show_held(bag.held_item))
	bag.layout_changed.connect(_on_layout_changed)
	_on_layout_changed()


# A new look means new boxes, sizes and gaps everywhere, so the screen is
# made again from nothing rather than patched. Once per frame at most,
# however many values changed.
func _queue_rebuild() -> void:
	if _rebuild_queued:
		return
	_rebuild_queued = true
	_rebuild.call_deferred()


func _rebuild() -> void:
	_rebuild_queued = false
	var was_open := is_open
	var chest := _chest
	var offset := row_offset
	bag.return_held_item()
	_root.queue_free()
	_build()
	row_offset = offset
	hotbar.setup(bag, bag.player_store, bag.hotbar_size, _hotbar_cells(), true)
	bag_grid.setup(bag, bag.player_store, bag.hotbar_size, _all_cells(), true)
	if was_open:
		_show_window(chest)


func _build() -> void:
	var root := Control.new()
	_root = root
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# The hover box draws its own frame, so Godot's dark one is switched off.
	var plain := Theme.new()
	plain.set_stylebox("panel", "TooltipPanel", StyleBoxEmpty.new())
	root.theme = plain
	add_child(root)

	var bottom := MarginContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override("margin_bottom", 8)
	root.add_child(bottom)

	hotbar = BagGrid.new()
	hotbar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hotbar.size_flags_vertical = Control.SIZE_SHRINK_END
	bottom.add_child(hotbar)

	_backdrop = ColorRect.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = BagStyle.skin.backdrop
	_backdrop.visible = false
	_backdrop.gui_input.connect(_on_backdrop_input)
	root.add_child(_backdrop)

	_center = CenterContainer.new()
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center.visible = false
	root.add_child(_center)

	window = PanelContainer.new()
	window.add_theme_stylebox_override("panel", BagStyle.window_box())
	_center.add_child(window)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	window.add_child(column)

	_title = BagStyle.label("", BagStyle.skin.text_main, BagStyle.skin.font_size + 4)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)

	chest_grid = BagGrid.new()
	chest_grid.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chest_grid.visible = false
	column.add_child(chest_grid)

	_notice = BagStyle.label("", BagStyle.skin.text_warning)
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.visible = false
	column.add_child(_notice)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)

	bag_grid = BagGrid.new()
	row.add_child(bag_grid)

	trash = BagTrashSlot.new()
	trash.visible = show_trash
	trash.setup(bag)
	row.add_child(trash)

	_cursor = BagHeldCursor.new()
	root.add_child(_cursor)


func _on_layout_changed() -> void:
	row_offset = 0
	hotbar.setup(bag, bag.player_store, bag.hotbar_size, _hotbar_cells(), true)
	bag_grid.setup(bag, bag.player_store, bag.hotbar_size, _all_cells(), true)


func _row_count() -> int:
	return maxi(1, ceili(float(bag.num_slots) / bag.hotbar_size))


# The slots of the row that is the hotbar just now.
func _hotbar_cells() -> Array:
	var cells: Array = []
	for col in bag.hotbar_size:
		var index: int = row_offset * bag.hotbar_size + col
		if index < bag.num_slots:
			cells.append(index)
	return cells


# Every slot, with the hotbar's row first.
func _all_cells() -> Array:
	var cells: Array = []
	for row in _row_count():
		var shown_row: int = (row + row_offset) % _row_count()
		for col in bag.hotbar_size:
			var index: int = shown_row * bag.hotbar_size + col
			if index < bag.num_slots:
				cells.append(index)
	return cells


# ---------------------------------------------------------- open and close

## Opens the bag by itself.
func open_bag() -> void:
	_open(null)


## Opens a chest's screen. BagChest.open() ends up here.
func open_chest(chest: Node) -> void:
	var as_chest := chest as BagChest
	if as_chest == null:
		push_error("Cobblebag: open_chest() needs a BagChest.")
		return
	_open(as_chest)


func toggle() -> void:
	if is_open:
		close()
	else:
		open_bag()


func _open(chest: BagChest) -> void:
	if is_open:
		close()
	is_open = true
	_chest = chest
	_show_window(chest)
	if pause_when_open and not get_tree().paused:
		get_tree().paused = true
		_paused_by_me = true
	if chest != null:
		chest.opened.emit()
	opened.emit()


# Draws the open window: for the bag alone, or for a chest above it.
func _show_window(chest: BagChest) -> void:
	_title.text = bag_title if chest == null else chest.title
	chest_grid.visible = chest != null
	if chest != null:
		var columns := chest.columns if chest.columns > 0 else bag.hotbar_size
		chest_grid.setup(bag, chest.store, columns)
		chest_grid.set_other_store(bag.player_store)
		bag_grid.set_other_store(chest.store)
	hotbar.visible = false
	_backdrop.visible = true
	_center.visible = true


## Closes whichever screen is open. A stack still on the cursor goes back
## where it came from.
func close() -> void:
	if not is_open:
		return
	is_open = false
	bag_grid.set_other_store(null)
	chest_grid.set_other_store(null)
	bag.return_held_item()
	show_notice("")
	_backdrop.visible = false
	_center.visible = false
	hotbar.visible = true
	if _paused_by_me:
		get_tree().paused = false
		_paused_by_me = false
	var was_chest := _chest
	_chest = null
	if was_chest != null:
		was_chest.closed.emit()
	closed.emit()


## Shows a line of words in the window for a few seconds: why a chest would
## not take something. "" clears it.
func show_notice(message: String) -> void:
	if _notice_tween != null and _notice_tween.is_valid():
		_notice_tween.kill()
	_notice.text = message
	_notice.visible = is_open and not message.strip_edges().is_empty()
	if not _notice.visible:
		return
	_notice.modulate.a = 1.0
	_notice_tween = create_tween()
	# The tree is usually paused while the window is open.
	_notice_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_notice_tween.tween_interval(3.0)
	_notice_tween.tween_property(_notice, "modulate:a", 0.0, 0.5)
	_notice_tween.tween_callback(func() -> void: _notice.visible = false)


func _on_backdrop_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if bag.held_item.is_empty() or dropped_outside.get_connections().is_empty():
		return
	var held := bag.take_held_item()
	dropped_outside.emit(held["id"], held["qty"])


# ------------------------------------------------------------------- keys

## Turns the rows: the next row becomes the hotbar. The same column stays
## selected.
func rotate_rows() -> void:
	var column: int = bag.selected_index % bag.hotbar_size
	row_offset = (row_offset + 1) % _row_count()
	hotbar.set_cells(_hotbar_cells())
	bag_grid.set_cells(_all_cells())
	bag.select(mini(row_offset * bag.hotbar_size + column, bag.num_slots - 1))


func _typing() -> bool:
	# The game's own window is asked as well as this one: the bag may be
	# drawn inside a smaller view while the typing happens outside it.
	for view in [get_viewport(), get_tree().root]:
		var focused: Control = view.gui_get_focus_owner()
		if focused is LineEdit or focused is TextEdit:
			return true
	return false


func _input(event: InputEvent) -> void:
	if bag == null or _typing():
		return
	# Here rather than in _unhandled_input: Tab and Escape are taken by
	# Godot's own focus handling before that is reached.
	if event.is_action_pressed("cobblebag_rotate"):
		rotate_rows()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("cobblebag_toggle"):
		toggle()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if bag == null or is_open:
		return
	for col in bag.hotbar_size:
		var action := "cobblebag_slot_%d" % (col + 1)
		if InputMap.has_action(action) and event.is_action_pressed(action):
			bag.select(mini(row_offset * bag.hotbar_size + col, bag.num_slots - 1))
			get_viewport().set_input_as_handled()
			return
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.ctrl_pressed:
		return
	if button.button_index == MOUSE_BUTTON_WHEEL_UP:
		_shift_selection(scroll_direction)
		get_viewport().set_input_as_handled()
	elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_shift_selection(-scroll_direction)
		get_viewport().set_input_as_handled()


func _shift_selection(step: int) -> void:
	var cells := _hotbar_cells()
	var column: int = clampi(bag.selected_index - row_offset * bag.hotbar_size, 0, cells.size() - 1)
	column = posmod(column + step, cells.size())
	bag.select(int(cells[column]))
