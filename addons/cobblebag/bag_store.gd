class_name BagStore
extends RefCounted
## A fixed number of slots, each empty or holding a stack of one item.
##
## This is the storage behind the player's bag AND behind every chest. It
## knows how many slots it has, what is in each and how stacking works. It
## knows nothing about the screen, the mouse or the hotbar, which is what lets
## one piece of code serve both halves of the chest screen.
##
## A slot is null (empty) or a Dictionary: {"id": String, "qty": int}.
##
## Picking a stack up onto the cursor is NOT here. A drag runs between two
## stores (out of the chest, into the bag), so it belongs to something that
## can see both: the Cobblebag autoload.

## Emitted whenever anything in `slots` changes. Screens redraw from it.
signal changed

var capacity: int
var max_stack: int
var slots: Array = []

## Optional rule for what may be put IN: a Callable taking
## (store, item_id, amount) and returning how many of that amount it will take.
## Unset means everything.
##
## It gates what comes in, never what goes out or what is already there:
## loading a save and taking things out do not ask it.
##
## It must have no side effects. The screens call it to grey out slots, many
## times a second.
var accept_rule: Callable = Callable()

## Optional reason for a refusal: a Callable taking (store, item_id) and
## returning a sentence for the player, or "" for nothing to say.
##
## A refusal WITH a sentence is shown softly (the item stays in colour, and the
## sentence is shown): "not right now". A refusal with no sentence is greyed
## out: "never". Same no-side-effects rule as accept_rule.
var refusal_reason: Callable = Callable()

## Optional hook called AFTER items have landed: a Callable taking
## (store, item_id, amount). Use it to charge a cost or start something.
## Not called when a save is loaded.
var on_accepted: Callable = Callable()


func _init(slot_capacity: int, stack_limit_per_slot: int) -> void:
	capacity = slot_capacity
	max_stack = stack_limit_per_slot
	clear()


## Empties every slot.
func clear() -> void:
	slots.resize(capacity)
	slots.fill(null)
	changed.emit()


## How many of this item fit in one slot here: the item's own "max_stack" if
## it has one, and never more than the store's.
func stack_limit(item_id: String) -> int:
	var item := BagItem.find(item_id)
	if item != null and item.max_stack > 0:
		return mini(item.max_stack, max_stack)
	return max_stack


## Why this store refuses the item, as a sentence, or "".
func refusal_message(item_id: String) -> String:
	if not refusal_reason.is_valid():
		return ""
	return str(refusal_reason.call(self, item_id))


## Tells `on_accepted` that `amount` really landed.
func note_accepted(item_id: String, amount: int) -> void:
	if amount <= 0 or not on_accepted.is_valid():
		return
	on_accepted.call(self, item_id, amount)


## How many of `amount` this store will take, by its accept_rule. Never more
## than `amount` and never less than zero, whatever the rule answers.
func room_for(item_id: String, amount: int) -> int:
	if not accept_rule.is_valid():
		return amount
	return clampi(int(accept_rule.call(self, item_id, amount)), 0, amount)


## Adds `amount` of an item, topping up stacks of the same item before using
## empty slots. Returns false if nothing at all could be added.
##
## It answers "did any of it fit", not "how much". To know how much, count
## with get_count() before and after.
func add_item(item_id: String, amount: int = 1) -> bool:
	var allowed := room_for(item_id, amount)
	if allowed <= 0:
		return false
	var remaining := allowed
	var limit := stack_limit(item_id)

	for i in capacity:
		if remaining <= 0:
			break
		var slot = slots[i]
		if slot != null and slot["id"] == item_id and slot["qty"] < limit:
			var add_amount: int = mini(limit - slot["qty"], remaining)
			slot["qty"] += add_amount
			remaining -= add_amount

	while remaining > 0:
		var empty_index: int = slots.find(null)
		if empty_index == -1:
			break
		var add_amount: int = mini(limit, remaining)
		slots[empty_index] = {"id": item_id, "qty": add_amount}
		remaining -= add_amount

	changed.emit()
	note_accepted(item_id, allowed - remaining)
	return remaining < allowed


## Removes `amount` of an item, wherever it is stacked, lowest slot first.
func remove_item(item_id: String, amount: int = 1) -> void:
	var remaining := amount
	for i in capacity:
		if remaining <= 0:
			break
		var slot = slots[i]
		if slot != null and slot["id"] == item_id:
			var take: int = mini(slot["qty"], remaining)
			slot["qty"] -= take
			remaining -= take
			if slot["qty"] <= 0:
				slots[i] = null
	changed.emit()


## Puts a stack straight into one slot, replacing what was there.
func set_slot(index: int, item_id: String, qty: int = 1) -> void:
	slots[index] = {"id": item_id, "qty": qty}
	changed.emit()


## Removes `amount` from one slot.
func remove_item_at(index: int, amount: int = 1) -> void:
	var slot = slots[index]
	if slot == null:
		return
	slot["qty"] -= amount
	if slot["qty"] <= 0:
		slots[index] = null
	changed.emit()


## What is in a slot: null, or {"id", "qty"}.
func get_slot(index: int):
	if index < 0 or index >= capacity:
		return null
	return slots[index]


## How many of an item this store holds in all.
func get_count(item_id: String) -> int:
	var total := 0
	for slot in slots:
		if slot != null and slot["id"] == item_id:
			total += slot["qty"]
	return total


## How many items this store holds in all, of every kind.
func total_items() -> int:
	var total := 0
	for slot in slots:
		if slot != null:
			total += slot["qty"]
	return total


## How many slots hold something.
func used_slots() -> int:
	var used := 0
	for slot in slots:
		if slot != null:
			used += 1
	return used


## The slots in a shape that can be written to JSON.
func serialize() -> Array:
	return slots.duplicate(true)


## Puts back what serialize() gave. JSON turns whole numbers into decimals, so
## quantities are made whole again here. A stack whose item no longer exists
## is dropped with a warning, so an old save cannot crash the game. Entries
## past `capacity` are dropped too.
func deserialize(data: Array) -> void:
	var restored: Array = []
	restored.resize(capacity)
	for i in capacity:
		restored[i] = null
		if i >= data.size() or data[i] == null:
			continue
		var item_id := str(data[i].get("id", ""))
		if BagItem.find(item_id) == null:
			push_warning("Cobblebag: dropped slot %d of a saved store, there is no item '%s'. Load your items before loading a save." % [i, item_id])
			continue
		restored[i] = {"id": item_id, "qty": int(data[i].get("qty", 1))}
	slots = restored
	changed.emit()
