extends Node2D
## Something lying on the ground. Walk over it and it goes in the bag.
##
## Cobblebag itself does not pick things up: this small script is how you
## do it. Put it on a Node2D, set Item Id and Qty in the Inspector, and it
## shows the item's own picture.

## Which item this is: an id from your items file.
@export var item_id: String = "apple"
## How many are lying here.
@export var qty: int = 1

## How close the player's feet must come, in pixels.
const REACH := 26.0

# False for a pickup the player has just dropped, until they step away, so
# it does not jump straight back into the bag.
var armed: bool = true
# True after a try that moved nothing (the bag is full), until the player
# steps away. Without it a full bag would be asked again on every frame.
var _blocked: bool = false
var _sprite: Sprite2D
var _count: Label
var _bob: float = 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2(2, 2)
	add_child(_sprite)
	_count = Label.new()
	_count.position = Vector2(8, -18)
	_count.add_theme_font_size_override("font_size", 13)
	_count.add_theme_color_override("font_outline_color", Color("2b2233"))
	_count.add_theme_constant_override("outline_size", 5)
	add_child(_count)
	_bob = randf() * TAU
	_refresh()


func _refresh() -> void:
	var item := Cobblebag.get_item(item_id)
	_sprite.texture = null if item == null else item.get_icon()
	_count.text = str(qty) if qty > 1 else ""


func _process(delta: float) -> void:
	_bob += delta * 3.0
	_sprite.position = Vector2(0, -16.0 + sin(_bob) * 2.0)

	var player := get_tree().get_first_node_in_group("cobblebag_player") as Node2D
	if player == null:
		return
	var distance := global_position.distance_to(player.global_position)
	if distance > REACH * 1.6:
		armed = true
		_blocked = false
	elif distance <= REACH and armed and not _blocked:
		_pick_up()


func _pick_up() -> void:
	# add_item() says whether any fitted, not how many: so count.
	var before := Cobblebag.get_count(item_id)
	Cobblebag.add_item(item_id, qty)
	var moved := Cobblebag.get_count(item_id) - before
	qty -= moved
	if qty <= 0:
		queue_free()
		return
	# The bag is full: what did not fit stays on the ground.
	_blocked = true
	_refresh()
