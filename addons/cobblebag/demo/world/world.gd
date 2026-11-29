extends Node2D
## The walk-about demo: a stick figure, things to pick up, and two chests.
##
## What each piece does:
##   stickman.gd     walks, and holds the selected item
##   pickup.gd       goes in the bag when walked over
##   world_chest.gd  opens its BagChest when you right click beside it
##   this file       loads the items, makes the lunch box picky, and turns
##                   a stack dragged out of the bag into a pickup again

const ITEMS_FILE := "res://addons/cobblebag/demo/items.json"
const OTHER_DEMO := "res://addons/cobblebag/demo/demo.tscn"
const SKIN_EDITOR := "res://addons/cobblebag/demo/skins/skin_editor.tscn"
const PICKUP_SCRIPT := preload("res://addons/cobblebag/demo/world/pickup.gd")

@onready var things: Node2D = $Things
@onready var stickman: Node2D = $Things/Stickman
@onready var lunch_box: BagChest = $Things/LunchBox/BagChest


# In your own game, name your items file in Project Settings > Cobblebag >
# Items File instead, and leave this out.
func _enter_tree() -> void:
	Cobblebag.load_items(ITEMS_FILE)


func _ready() -> void:
	# The bag belongs to the whole game, not to this scene, so coming here
	# from the other demo starts it empty again.
	Cobblebag.reset()
	%OtherDemoButton.pressed.connect(func() -> void: get_tree().change_scene_to_file(OTHER_DEMO))
	%SkinEditorButton.pressed.connect(func() -> void: get_tree().change_scene_to_file(SKIN_EDITOR))

	# The lunch box takes food and nothing else. With no reason given, what
	# it refuses is greyed out.
	lunch_box.store.accept_rule = func(_store: BagStore, item_id: String, amount: int) -> int:
		return amount if Cobblebag.get_item(item_id).category == "food" else 0

	# Dragging a stack out of the bag's window drops it at the player's feet.
	$BagHud.dropped_outside.connect(_drop_on_ground)


func _drop_on_ground(item_id: String, qty: int) -> void:
	# Untyped, because item_id and qty belong to the script set on the next line.
	var pickup = Node2D.new()
	pickup.set_script(PICKUP_SCRIPT)
	pickup.item_id = item_id
	pickup.qty = qty
	# Not armed: it waits until the player has stepped away once.
	pickup.armed = false
	pickup.position = stickman.position + Vector2(0, 6)
	things.add_child(pickup)


func _draw() -> void:
	# Grass, and a path between the chests.
	draw_rect(Rect2(-2000, -2000, 6000, 6000), Color("6a9a5b"))
	draw_rect(Rect2(-2000, 318, 6000, 44), Color("c9b98a"))
	for i in 40:
		var at := Vector2(fposmod(i * 367.0, 1280.0), fposmod(i * 211.0, 720.0))
		draw_line(at, at + Vector2(0, -6), Color("588a4a"), 2.0)
		draw_line(at + Vector2(4, 0), at + Vector2(6, -5), Color("588a4a"), 2.0)
