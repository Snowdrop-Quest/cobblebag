class_name CobblebagManager
extends Node
## The Cobblebag autoload: the player's bag, and the stack on the cursor.
##
## Switching the add-on on registers this script as the autoload "Cobblebag",
## so anywhere in your game you can write:
##
##     Cobblebag.load_items("res://items.json")
##     Cobblebag.add_item("apple", 3)
##     if Cobblebag.get_count("key") > 0: ...
##
## The bag is rows of slots. The first row is the hotbar, always on screen;
## the rest show when the bag is opened. The slots live in a BagStore
## (`player_store`); a chest has a BagStore of its own.
##
## Two words that are easy to mix up:
##  - SELECTED: which hotbar slot is ready to use. The item stays in its slot.
##  - HELD: a stack clicked OUT of its slot and stuck to the mouse cursor. It
##    is in no slot until it is put down.

## The bag changed: something was added, removed or moved.
signal bag_changed
## A different hotbar slot is selected.
signal selection_changed(index: int)
## The stack on the cursor changed.
signal held_changed
## The trash slot's contents changed.
signal trash_changed
## Something asked for a chest's screen. BagHud listens to this.
signal chest_requested(chest: Node)
## A store refused something and had a reason worth showing.
signal transfer_refused(message: String)
## The number of slots, the row length or the stack limit changed.
signal layout_changed
## Items were loaded or registered. Screens redraw.
signal items_changed
## The skin was replaced, or one of its values changed. Screens rebuild.
signal skin_changed

## How many slots the bag has, how many of them make one row (the hotbar), and
## how many of one item fit in a slot. Change them with configure().
var num_slots: int = 36
var hotbar_size: int = 12
var max_stack: int = 99

## The player's own slots.
var player_store: BagStore

## Which slot is selected, counted across the whole bag (0 is the first slot).
var selected_index: int = 0

## The stack on the cursor: {} when empty, else {"id", "qty", "origin_index"}.
var held_item: Dictionary = {}

## The last stack thrown in the trash, kept so it can be taken back: {} or
## {"id", "qty"}. One stack only: trashing a different item replaces it.
var trashed_item: Dictionary = {}

## Which store the held stack was lifted out of, so it can go back there.
var _held_origin_store: BagStore = null

## The keys the add-on uses, added at start-up unless your project's Input Map
## already has an action of the same name. To change a key, add that action in
## Project Settings > Input Map and bind what you like.
## The project setting that names your items file.
const ITEMS_FILE_SETTING := "cobblebag/items_file"

const DEFAULT_KEYS := {
	"cobblebag_toggle": KEY_E,
	"cobblebag_rotate": KEY_TAB,
	"cobblebag_slot_1": KEY_1,
	"cobblebag_slot_2": KEY_2,
	"cobblebag_slot_3": KEY_3,
	"cobblebag_slot_4": KEY_4,
	"cobblebag_slot_5": KEY_5,
	"cobblebag_slot_6": KEY_6,
	"cobblebag_slot_7": KEY_7,
	"cobblebag_slot_8": KEY_8,
	"cobblebag_slot_9": KEY_9,
	"cobblebag_slot_10": KEY_0,
	"cobblebag_slot_11": KEY_MINUS,
	"cobblebag_slot_12": KEY_EQUAL,
}


func _init() -> void:
	_make_player_store()


func _ready() -> void:
	_add_default_actions()
	# Project Settings > Cobblebag > Items File. Read here, before any scene
	# is made, so a chest's starting items already know their stack limits.
	var items_file := str(ProjectSettings.get_setting(ITEMS_FILE_SETTING, ""))
	if not items_file.is_empty():
		load_items(items_file)


func _add_default_actions() -> void:
	for action in DEFAULT_KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var key := InputEventKey.new()
		key.physical_keycode = DEFAULT_KEYS[action]
		InputMap.action_add_event(action, key)


func _make_player_store() -> void:
	player_store = BagStore.new(num_slots, max_stack)
	player_store.changed.connect(func() -> void: bag_changed.emit())


# ------------------------------------------------------------------ the look

## The skin in use: every colour, size and picture. See BagSkin.
var skin: BagSkin:
	get:
		return BagStyle.skin


## Changes how the bag looks, now. Pass null for the look the demos have.
## The screens also follow later changes to the skin's values, as long as
## whoever changes one calls skin.emit_changed() afterwards.
func set_skin(new_skin: BagSkin) -> void:
	if BagStyle.skin != null and BagStyle.skin.changed.is_connected(_on_skin_edited):
		BagStyle.skin.changed.disconnect(_on_skin_edited)
	BagStyle.skin = new_skin if new_skin != null else BagSkin.new()
	BagStyle.skin.changed.connect(_on_skin_edited)
	_on_skin_edited()


func _on_skin_edited() -> void:
	BagStyle.clear_cache()
	skin_changed.emit()


# ------------------------------------------------------------------ set-up

## Changes the size of the bag. Call it before anything is put in: it empties
## the bag. `slots` should be a whole number of rows of `row_length`.
func configure(slots: int, row_length: int, stack_limit: int) -> void:
	num_slots = maxi(1, slots)
	hotbar_size = clampi(row_length, 1, num_slots)
	max_stack = maxi(1, stack_limit)
	held_item = {}
	_held_origin_store = null
	trashed_item = {}
	selected_index = 0
	_make_player_store()
	layout_changed.emit()
	held_changed.emit()
	trash_changed.emit()
	selection_changed.emit(selected_index)


## Reads items from a JSON file (see BagItem for the format). Returns how
## many were read.
##
## The easy way is not to call this at all: name your file in Project
## Settings > Cobblebag > Items File and it is read before any scene starts.
## If you do call it yourself, do it before anything is put in a bag or a
## chest and before a save is loaded: in an autoload, or in _enter_tree().
func load_items(path: String) -> int:
	var count := BagItem.load_file(path)
	items_changed.emit()
	return count


## The item with this id, or null.
func get_item(item_id: String) -> BagItem:
	return BagItem.find(item_id)


## A new store for something other than the player: a chest, a shop shelf.
func make_store(capacity: int) -> BagStore:
	return BagStore.new(capacity, max_stack)


## Empties the bag, the cursor and the trash: a new game.
func reset() -> void:
	held_item = {}
	_held_origin_store = null
	trashed_item = {}
	player_store.clear()
	held_changed.emit()
	trash_changed.emit()


# ------------------------------------------------------------------ the bag

## Adds to the bag. False if nothing at all fitted.
func add_item(item_id: String, amount: int = 1) -> bool:
	return player_store.add_item(item_id, amount)


func remove_item(item_id: String, amount: int = 1) -> void:
	player_store.remove_item(item_id, amount)


func remove_item_at(index: int, amount: int = 1) -> void:
	player_store.remove_item_at(index, amount)


func set_slot(index: int, item_id: String, qty: int = 1) -> void:
	player_store.set_slot(index, item_id, qty)


## What is in a bag slot: null, or {"id", "qty"}.
func get_slot(index: int):
	return player_store.get_slot(index)


func get_count(item_id: String) -> int:
	return player_store.get_count(item_id)


## Selects a slot (any slot of the bag, not only the first row).
func select(index: int) -> void:
	selected_index = clampi(index, 0, num_slots - 1)
	selection_changed.emit(selected_index)


## What is in the selected slot: null, or {"id", "qty"}.
func get_selected():
	return player_store.get_slot(selected_index)


## Uses up one of the selected stack: eating the apple, placing the seed.
## Returns the item's id, or "" if the selected slot was empty.
func take_one_selected() -> String:
	var slot = get_selected()
	if slot == null:
		return ""
	var item_id: String = slot["id"]
	player_store.remove_item_at(selected_index, 1)
	return item_id


# ------------------------------------------------------------- save and load

## Everything about the bag that a save needs, safe to write as JSON.
func save_data() -> Dictionary:
	return {"slots": player_store.serialize(), "selected": selected_index}


## Puts back what save_data() gave. Load your items first.
func load_data(data: Dictionary) -> void:
	held_item = {}
	_held_origin_store = null
	player_store.deserialize(data.get("slots", []))
	held_changed.emit()
	select(int(data.get("selected", 0)))


# ---------------------------------------------------------------- the cursor
# Each of these takes an optional `store`. Leave it out for the player's bag;
# a chest's grid passes the chest's store. Because the held stack belongs to
# neither, dragging from one to the other needs no code of its own.

func _resolve(store: BagStore) -> BagStore:
	return player_store if store == null else store


## Left click on a slot: an empty hand takes the whole stack, a full hand
## puts its stack down.
func handle_left_click(index: int, store: BagStore = null) -> void:
	if held_item.is_empty():
		pick_up_all(index, store)
	else:
		drop_held_at(index, store)


## Takes the whole stack in a slot onto the cursor.
func pick_up_all(index: int, store: BagStore = null) -> void:
	if not held_item.is_empty():
		return
	var target_store := _resolve(store)
	var slot = target_store.get_slot(index)
	if slot == null:
		return
	held_item = {"id": slot["id"], "qty": slot["qty"], "origin_index": index}
	_held_origin_store = target_store
	target_store.slots[index] = null
	target_store.changed.emit()
	held_changed.emit()


## Takes half the stack in a slot, rounded up (shift and right click).
func pick_up_half(index: int, store: BagStore = null) -> void:
	if not held_item.is_empty():
		return
	var target_store := _resolve(store)
	var slot = target_store.get_slot(index)
	if slot == null:
		return
	var half: int = ceili(slot["qty"] / 2.0)
	held_item = {"id": slot["id"], "qty": half, "origin_index": index}
	_held_origin_store = target_store
	target_store.remove_item_at(index, half)
	held_changed.emit()


## Right click on a slot. With an empty hand: take one. Holding, on the slot
## it came from: take one more. Holding, anywhere else: put one down.
func pick_up_one(index: int, store: BagStore = null) -> void:
	var target_store := _resolve(store)
	var slot = target_store.get_slot(index)

	if held_item.is_empty():
		if slot == null:
			return
		held_item = {"id": slot["id"], "qty": 1, "origin_index": index}
		_held_origin_store = target_store
		target_store.remove_item_at(index, 1)
		held_changed.emit()
		return

	# The same slot of the SAME store: slot 3 of a chest is not slot 3 of the bag.
	if target_store == _held_origin_store and index == held_item["origin_index"] \
			and slot != null and slot["id"] == held_item["id"]:
		if held_item["qty"] >= target_store.stack_limit(held_item["id"]):
			return
		held_item["qty"] += 1
		target_store.remove_item_at(index, 1)
		held_changed.emit()
		return

	_drop_one_at(index, target_store)


func _drop_one_at(index: int, target_store: BagStore) -> void:
	if held_item.is_empty():
		return
	var dropped_id: String = held_item["id"]
	if target_store.room_for(dropped_id, 1) < 1:
		_report_refusal(target_store, dropped_id)
		return

	var target = target_store.get_slot(index)
	if target == null:
		target_store.set_slot(index, dropped_id, 1)
	elif target["id"] != dropped_id:
		return
	elif target["qty"] >= target_store.stack_limit(dropped_id):
		return
	else:
		target["qty"] += 1
		target_store.changed.emit()
	held_item["qty"] -= 1
	# This writes into the slots directly, so add_item()'s hook cannot fire.
	target_store.note_accepted(dropped_id, 1)

	if held_item["qty"] <= 0:
		held_item = {}
		_held_origin_store = null
	held_changed.emit()


## Puts the held stack down in a slot. An empty slot takes it; a slot of the
## same item is topped up and the rest stays held; a slot of a different item
## refuses it (no swap).
func drop_held_at(index: int, store: BagStore = null) -> void:
	if held_item.is_empty():
		return
	var target_store := _resolve(store)
	var dropped_id: String = held_item["id"]
	# A store with an accept_rule is asked here too, or dragging would get
	# round a rule that shift-clicking obeys.
	var allowed: int = target_store.room_for(dropped_id, held_item["qty"])
	if allowed <= 0:
		_report_refusal(target_store, dropped_id)
		return

	var limit := target_store.stack_limit(dropped_id)
	var target = target_store.get_slot(index)
	var moved := 0
	if target == null:
		moved = mini(allowed, limit)
		target_store.set_slot(index, dropped_id, moved)
	elif target["id"] == dropped_id:
		moved = mini(limit - target["qty"], allowed)
		target["qty"] += moved
		target_store.changed.emit()
	else:
		return

	held_item["qty"] -= moved
	target_store.note_accepted(dropped_id, moved)
	if held_item["qty"] <= 0:
		held_item = {}
		_held_origin_store = null
	held_changed.emit()


## Shift and left click with no chest open: moves the whole stack to another
## row of the bag. A stack of the same item in its own row is topped up first,
## then the other rows in order. What fits nowhere ends up on the cursor.
func move_to_next_row(index: int) -> void:
	if not held_item.is_empty():
		return
	var store := player_store
	var slot = store.get_slot(index)
	if slot == null:
		return

	var item_id: String = slot["id"]
	var remaining: int = slot["qty"]
	var limit := store.stack_limit(item_id)
	var row_count: int = ceili(float(num_slots) / hotbar_size)
	var origin_row: int = index / hotbar_size

	store.slots[index] = null

	for candidate in _row_indices(origin_row):
		if remaining <= 0:
			break
		if candidate == index:
			continue
		remaining = _top_up(store, candidate, item_id, remaining, limit)

	for row in row_count:
		if row == origin_row or remaining <= 0:
			continue
		for candidate in _row_indices(row):
			if remaining <= 0:
				break
			remaining = _top_up(store, candidate, item_id, remaining, limit)
		for candidate in _row_indices(row):
			if remaining <= 0:
				break
			if store.slots[candidate] == null:
				var amount: int = mini(remaining, limit)
				store.slots[candidate] = {"id": item_id, "qty": amount}
				remaining -= amount

	if remaining > 0:
		held_item = {"id": item_id, "qty": remaining, "origin_index": index}
		_held_origin_store = store
		held_changed.emit()

	store.changed.emit()


func _row_indices(row: int) -> Array:
	var indices: Array = []
	for col in hotbar_size:
		var candidate: int = row * hotbar_size + col
		if candidate < num_slots:
			indices.append(candidate)
	return indices


func _top_up(store: BagStore, index: int, item_id: String, remaining: int, limit: int) -> int:
	var target = store.slots[index]
	if target != null and target["id"] == item_id and target["qty"] < limit:
		var amount: int = mini(limit - target["qty"], remaining)
		target["qty"] += amount
		return remaining - amount
	return remaining


## Moves a whole stack from one store straight into another (shift and left
## click with a chest open). What does not fit stays where it was.
func quick_transfer(index: int, from_store: BagStore, to_store: BagStore) -> void:
	if not held_item.is_empty():
		return
	var slot = from_store.get_slot(index)
	if slot == null:
		return

	var item_id: String = slot["id"]
	var qty: int = slot["qty"]

	from_store.slots[index] = null
	# add_item() says whether any of it fitted, not how much: so count.
	var before: int = to_store.get_count(item_id)
	to_store.add_item(item_id, qty)
	var moved: int = to_store.get_count(item_id) - before

	if moved < qty:
		_report_refusal(to_store, item_id)
		from_store.slots[index] = {"id": item_id, "qty": qty - moved}
	from_store.changed.emit()


## Moves exactly one item across (ctrl and left click with a chest open).
func quick_transfer_one(index: int, from_store: BagStore, to_store: BagStore) -> void:
	if not held_item.is_empty():
		return
	var slot = from_store.get_slot(index)
	if slot == null:
		return

	var item_id: String = slot["id"]
	var before: int = to_store.get_count(item_id)
	to_store.add_item(item_id, 1)
	if to_store.get_count(item_id) - before == 1:
		from_store.remove_item_at(index, 1)
	else:
		_report_refusal(to_store, item_id)


# Deferred, because the reason describes the store AFTER the attempt, and an
# on_accepted hook may itself still be on its way.
func _report_refusal(store: BagStore, item_id: String) -> void:
	_emit_refusal.call_deferred(store, item_id)


func _emit_refusal(store: BagStore, item_id: String) -> void:
	var message := store.refusal_message(item_id)
	if not message.is_empty():
		transfer_refused.emit(message)


## Puts the held stack back where it came from, so closing a screen in the
## middle of a drag loses nothing. If that store is full it goes to the bag.
func return_held_item() -> void:
	if held_item.is_empty():
		return
	var item_id: String = held_item["id"]
	var left: int = held_item["qty"]
	var origin := player_store if _held_origin_store == null else _held_origin_store
	left -= _add_counted(origin, item_id, left)
	if left > 0 and origin != player_store:
		left -= _add_counted(player_store, item_id, left)
	if left > 0:
		push_warning("Cobblebag: no room to put back %d x %s; they were lost." % [left, item_id])
	held_item = {}
	_held_origin_store = null
	held_changed.emit()


func _add_counted(store: BagStore, item_id: String, amount: int) -> int:
	var before := store.get_count(item_id)
	store.add_item(item_id, amount)
	return store.get_count(item_id) - before


## Takes the held stack away and returns it ({} if nothing is held). For
## turning it into something in your world: dropping it on the ground.
func take_held_item() -> Dictionary:
	var held := held_item
	held_item = {}
	_held_origin_store = null
	held_changed.emit()
	return held


## Takes exactly one off the cursor and leaves the rest held.
func take_one_from_held() -> Dictionary:
	if held_item.is_empty():
		return {}
	var one := {"id": held_item["id"], "qty": 1}
	held_item["qty"] -= 1
	if held_item["qty"] <= 0:
		held_item = {}
		_held_origin_store = null
	held_changed.emit()
	return one


# ----------------------------------------------------------------- the trash

## Throws the whole held stack away.
func trash_held_item() -> void:
	_add_to_trash(take_held_item())


## Throws one item off the cursor away.
func trash_one_from_held() -> void:
	_add_to_trash(take_one_from_held())


# Trashing the same item again adds to the pile, so ten right clicks with ten
# apples leave ten apples to take back. A different item replaces the pile.
func _add_to_trash(item: Dictionary) -> void:
	if item.is_empty():
		return
	if trashed_item.get("id", "") == item["id"]:
		trashed_item["qty"] += item["qty"]
	else:
		trashed_item = {"id": item["id"], "qty": item["qty"]}
	trash_changed.emit()


## Takes the trashed stack back into the bag: all of it, or `amount` of it.
## What does not fit stays in the trash. Returns whether anything moved.
func restore_trashed_item(amount: int = -1) -> bool:
	if trashed_item.is_empty():
		return false
	var item_id: String = trashed_item["id"]
	var wanted: int = trashed_item["qty"] if amount < 0 else mini(amount, trashed_item["qty"])
	if wanted <= 0:
		return false
	var moved := _add_counted(player_store, item_id, wanted)
	if moved <= 0:
		return false
	trashed_item["qty"] -= moved
	if trashed_item["qty"] <= 0:
		trashed_item = {}
	trash_changed.emit()
	return true


# ------------------------------------------------------------------- chests

## Asks the screen to open a chest. BagChest.open() calls this for you.
func open_chest(chest: Node) -> void:
	chest_requested.emit(chest)
