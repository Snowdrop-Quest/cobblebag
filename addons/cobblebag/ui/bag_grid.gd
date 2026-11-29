class_name BagGrid
extends PanelContainer
## A grid of slots showing some or all of one BagStore, and the rules for
## what each click on it means.
##
## The hotbar, the open bag and a chest are all this one class. What differs
## is which store it shows, which of the store's slots, and whether another
## store is on screen with it (`other_store`).

var bag: CobblebagManager
var store: BagStore
## Whether the selected slot is outlined. Only the player's grids do.
var show_selection: bool = false

## The other store on screen: the chest's, for the bag's grid, and the bag's,
## for the chest's grid. Null when this grid is on screen alone. It decides
## what shift-click means, and which slots are greyed out.
var other_store: BagStore = null

var _grid: GridContainer
var _slots: Array[BagSlot] = []


func _init() -> void:
	add_theme_stylebox_override("panel", BagStyle.frame_box())
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", BagStyle.skin.slot_gap)
	_grid.add_theme_constant_override("v_separation", BagStyle.skin.slot_gap)
	add_child(_grid)


## Points the grid at a store. `cells` lists which of the store's slots to
## show, in order; leave it empty for all of them.
func setup(manager: CobblebagManager, slot_store: BagStore, columns: int, cells: Array = [], with_selection: bool = false) -> void:
	if bag == null:
		bag = manager
		bag.selection_changed.connect(_on_selection_changed)
		bag.items_changed.connect(refresh)
	if store != null and store.changed.is_connected(refresh):
		store.changed.disconnect(refresh)
	store = slot_store
	store.changed.connect(refresh)
	show_selection = with_selection
	_grid.columns = maxi(1, columns)
	if cells.is_empty():
		cells = range(store.capacity)
	set_cells(cells)


## Changes which of the store's slots the cells show, without rebuilding
## them when the count is the same (rotating the rows).
func set_cells(cells: Array) -> void:
	while _slots.size() > cells.size():
		_slots.pop_back().queue_free()
	while _slots.size() < cells.size():
		var slot := BagSlot.new()
		slot.left_clicked.connect(_on_left)
		slot.right_clicked.connect(_on_right)
		slot.shift_left_clicked.connect(_on_shift_left)
		slot.shift_right_clicked.connect(_on_shift_right)
		slot.ctrl_left_clicked.connect(_on_ctrl_left)
		slot.refused_clicked.connect(_on_refused)
		_grid.add_child(slot)
		_slots.append(slot)
	for i in cells.size():
		_slots[i].bind(int(cells[i]), store)
	_on_selection_changed(bag.selected_index)
	_refresh_refusals()


## Sets or clears the other store on screen.
func set_other_store(value: BagStore) -> void:
	if other_store != null and other_store.changed.is_connected(_refresh_refusals):
		other_store.changed.disconnect(_refresh_refusals)
	other_store = value
	if other_store != null:
		other_store.changed.connect(_refresh_refusals)
	_refresh_refusals()


func refresh() -> void:
	for slot in _slots:
		slot.refresh()
	_refresh_refusals()


## The cell showing a slot of the store, or null if none does.
func cell_for(index: int) -> BagSlot:
	for slot in _slots:
		if slot.slot_index == index:
			return slot
	return null


func _on_selection_changed(index: int) -> void:
	for slot in _slots:
		slot.set_selected(show_selection and slot.slot_index == index)


# Greys out every slot whose item the other store will not take. It asks the
# store the same question add_item() asks, so the look and the rule cannot
# disagree. A store with no accept_rule takes everything, so nothing greys.
func _refresh_refusals() -> void:
	for slot in _slots:
		var content = store.get_slot(slot.slot_index)
		if other_store == null or content == null:
			slot.set_refusal_note("")
			slot.set_refused(false)
			continue
		var note := other_store.refusal_message(content["id"])
		slot.set_refusal_note(note)
		# A refusal with a reason is temporary, and shown softly.
		slot.set_refused(other_store.room_for(content["id"], 1) <= 0, not note.strip_edges().is_empty())


func _on_left(index: int) -> void:
	bag.handle_left_click(index, store)


func _on_right(index: int) -> void:
	bag.pick_up_one(index, store)


func _on_shift_right(index: int) -> void:
	bag.pick_up_half(index, store)


## Shift and left click: the whole stack to the other store if there is one,
## otherwise (in the bag) to another row.
func _on_shift_left(index: int) -> void:
	if other_store != null:
		bag.quick_transfer(index, store, other_store)
	elif store == bag.player_store:
		bag.move_to_next_row(index)


## Ctrl and left click: one item to the other store. Nothing when alone.
func _on_ctrl_left(index: int) -> void:
	if other_store != null:
		bag.quick_transfer_one(index, store, other_store)


func _on_refused(index: int) -> void:
	var content = store.get_slot(index)
	if other_store == null or content == null:
		return
	var message := other_store.refusal_message(content["id"])
	if not message.is_empty():
		bag.transfer_refused.emit(message)
