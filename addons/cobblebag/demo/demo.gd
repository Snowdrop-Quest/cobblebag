extends Node
## The Cobblebag demo: a bag, a chest, a picky box, and save and load.
## Everything a game needs to do with the add-on is in this one short file.

const ITEMS_FILE := "res://addons/cobblebag/demo/items.json"
const OTHER_DEMO := "res://addons/cobblebag/demo/world/world.tscn"
const SKIN_EDITOR := "res://addons/cobblebag/demo/skins/skin_editor.tscn"
const SAVE_FILE := "user://cobblebag_demo_save.json"

## The picky box takes food only, and no more than this many things.
const PICKY_BOX_LIMIT := 5

@onready var chest: BagChest = $Chest
@onready var picky_box: BagChest = $PickyBox
@onready var status: Label = %Status


# 1. Tell the bag what items exist, before anything else is made. In your
# own game, name your file in Project Settings > Cobblebag > Items File
# instead and leave this out. The demo does it here so that it runs without
# touching your settings.
func _enter_tree() -> void:
	Cobblebag.load_items(ITEMS_FILE)


func _ready() -> void:
	# 2. Put a few things in the bag. It is emptied first, because the bag
	# belongs to the whole game and may still hold things from the other demo.
	Cobblebag.reset()
	Cobblebag.add_item("sword")
	Cobblebag.add_item("apple", 12)
	Cobblebag.add_item("bread", 3)
	Cobblebag.add_item("coin", 140)
	Cobblebag.add_item("key")

	# 3. A chest with a rule: what it takes, and why not when it does not.
	picky_box.store.accept_rule = _picky_box_accepts
	picky_box.store.refusal_reason = _picky_box_reason

	%AddButton.pressed.connect(_add_random_item)
	%ChestButton.pressed.connect(chest.open)
	%PickyButton.pressed.connect(picky_box.open)
	%SaveButton.pressed.connect(_save)
	%LoadButton.pressed.connect(_load)
	%EmptyButton.pressed.connect(_empty)
	%OtherDemoButton.pressed.connect(func() -> void: get_tree().change_scene_to_file(OTHER_DEMO))
	%SkinEditorButton.pressed.connect(func() -> void: get_tree().change_scene_to_file(SKIN_EDITOR))
	Cobblebag.selection_changed.connect(func(_index: int) -> void: _show_selected())
	Cobblebag.bag_changed.connect(_show_selected)
	_show_selected()


# How many of `amount` the picky box will take. No side effects: the screen
# asks this over and over to decide what to grey out.
func _picky_box_accepts(store: BagStore, item_id: String, amount: int) -> int:
	if Cobblebag.get_item(item_id).category != "food":
		return 0
	return mini(amount, PICKY_BOX_LIMIT - store.total_items())


# A sentence means "not right now" (shown softly). "" means "never" (greyed).
func _picky_box_reason(store: BagStore, item_id: String) -> String:
	if Cobblebag.get_item(item_id).category != "food":
		return ""
	if store.total_items() >= PICKY_BOX_LIMIT:
		return "The picky box is full: it holds %d things." % PICKY_BOX_LIMIT
	return ""


func _add_random_item() -> void:
	var ids: Array = BagItem.all.keys()
	var item_id: String = ids.pick_random()
	if not Cobblebag.add_item(item_id, randi_range(1, 5)):
		status.text = "The bag is full."


func _show_selected() -> void:
	var slot = Cobblebag.get_selected()
	if slot == null:
		status.text = "Selected: nothing"
	else:
		status.text = "Selected: %s x %d" % [Cobblebag.get_item(slot["id"]).display_name, slot["qty"]]


# Saving is three dictionaries and one file. Yours can go wherever your
# game's save already goes.
func _save() -> void:
	var data := {
		"bag": Cobblebag.save_data(),
		"chest": chest.save_data(),
		"picky_box": picky_box.save_data(),
	}
	var file := FileAccess.open(SAVE_FILE, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))
	status.text = "Saved."


func _load() -> void:
	if not FileAccess.file_exists(SAVE_FILE):
		status.text = "Nothing saved yet."
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_FILE))
	if not data is Dictionary:
		status.text = "The save file could not be read."
		return
	Cobblebag.load_data(data.get("bag", {}))
	chest.load_data(data.get("chest", []))
	picky_box.load_data(data.get("picky_box", []))
	status.text = "Loaded."


func _empty() -> void:
	Cobblebag.reset()
	chest.store.clear()
	picky_box.store.clear()
