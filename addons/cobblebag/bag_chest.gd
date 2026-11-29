class_name BagChest
extends Node
## Something the player can put things in and take things out of: a chest, a
## fridge, a cupboard, a shop shelf.
##
## Add one as a child of whatever it is in your game (a sprite, an Area2D),
## set its title and size in the Inspector, and call open() when the player
## uses it. The screen shows the chest on top and the bag underneath.
##
## To make it picky, give its store a rule after it is ready:
##
##     $Chest.store.accept_rule = func(store, item_id, amount):
##         return amount if Cobblebag.get_item(item_id).category == "food" else 0

## The chest's screen was opened.
signal opened
## The chest's screen was closed.
signal closed

## What the screen calls it.
@export var title: String = "Chest"
## How many slots it has.
@export var slot_count: int = 24
## How many slots make a row on screen. 0 means the same as the bag.
@export var columns: int = 0
## What is in it to begin with: item id to how many, e.g. {"apple": 3}.
@export var starting_items: Dictionary = {}

## The chest's own slots.
var store: BagStore


func _ready() -> void:
	var bag: CobblebagManager = get_node_or_null("/root/Cobblebag")
	store = BagStore.new(slot_count, bag.max_stack if bag != null else 99)
	for item_id in starting_items:
		store.add_item(str(item_id), int(starting_items[item_id]))


## Opens the chest's screen.
func open() -> void:
	var bag: CobblebagManager = get_node_or_null("/root/Cobblebag")
	if bag == null:
		push_error("Cobblebag: switch the add-on on in Project Settings > Plugins.")
		return
	bag.open_chest(self)


## The chest's contents, safe to write as JSON.
func save_data() -> Array:
	return store.serialize()


## Puts back what save_data() gave.
func load_data(data: Array) -> void:
	store.deserialize(data)
