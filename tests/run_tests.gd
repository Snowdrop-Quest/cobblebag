extends Node
## Plays the demo the way a player would (real key and mouse events through
## the real screen) and checks what happens. Run it with:
##
##     godot --headless --path . res://tests/run_tests.tscn
##
## Add "-- --shots <folder>" and leave out --headless to also save pictures.

const DEMO := preload("res://addons/cobblebag/demo/demo.tscn")

var failures: int = 0
var checks: int = 0
var shots_dir: String = ""
var demo: Node
var hud: BagHud
var bag: CobblebagManager


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	var at := args.find("--shots")
	if at != -1 and at + 1 < args.size():
		shots_dir = args[at + 1]
	printerr("user:// is ", ProjectSettings.globalize_path("user://"))

	# A headless run starts with a 64 x 64 window, too small to click in.
	get_window().size = Vector2i(1280, 720)

	bag = get_node("/root/Cobblebag")
	demo = DEMO.instantiate()
	add_child(demo)
	hud = demo.get_node("BagHud")
	await _frames(3)

	await _test_start()
	await _test_keys()
	await _test_bag_clicks()
	await _test_chest()
	await _test_picky_box()
	await _test_trash()
	await _test_save_load()
	await _test_layout()
	await _test_resize()
	await _test_skin()
	await _test_world()
	await _test_skin_editor()

	printerr("%d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


# ------------------------------------------------------------------ helpers

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL  ", what)
	else:
		printerr("ok    ", what)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _shot(name: String) -> void:
	if shots_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join(name + ".png"))


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(2)


func _move(to: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = to
	motion.global_position = to
	get_viewport().push_input(motion)


func _click(control: Control, button: int = MOUSE_BUTTON_LEFT, shift: bool = false, ctrl: bool = false) -> void:
	await _click_at(control.get_global_rect().get_center(), button, shift, ctrl)


func _click_at(at: Vector2, button: int = MOUSE_BUTTON_LEFT, shift: bool = false, ctrl: bool = false) -> void:
	_move(at)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		event.position = at
		event.global_position = at
		event.shift_pressed = shift
		event.ctrl_pressed = ctrl
		get_viewport().push_input(event)
	await _frames(2)


func _bag_cell(index: int) -> BagSlot:
	return hud.bag_grid.cell_for(index)


func _find(store: BagStore, item_id: String) -> int:
	for i in store.capacity:
		var slot = store.get_slot(i)
		if slot != null and slot["id"] == item_id:
			return i
	return -1


func _first_empty(store: BagStore) -> int:
	return store.slots.find(null)


# -------------------------------------------------------------------- tests

func _test_start() -> void:
	check(BagItem.all.size() == 8, "eight items were read from items.json")
	check(bag.get_count("apple") == 12, "the bag starts with 12 apples")
	check(bag.get_count("coin") == 140, "140 coins went in")
	check(bag.get_slot(3)["qty"] == 99 and bag.get_slot(4)["qty"] == 41, "140 coins are a stack of 99 and one of 41")
	check(bag.get_slot(0)["id"] == "sword", "the sword is in the first slot")
	bag.add_item("key", 2)
	check(bag.get_count("key") == 3 and bag.player_store.used_slots() == 8, "keys stack to 1, so three keys take three slots")
	bag.remove_item("key", 2)
	check(hud.hotbar.visible and not hud.is_open, "the hotbar shows and the bag is shut")
	check(hud.hotbar.cell_for(0)._icon.texture != null, "the hotbar draws the sword's picture")
	await _shot("1_hotbar")


func _test_keys() -> void:
	await _press("cobblebag_slot_2")
	check(bag.selected_index == 1, "the 2 key selects the second slot")
	check(hud.hotbar.cell_for(1)._selected and not hud.hotbar.cell_for(0)._selected, "and only that slot is outlined")
	await _press("cobblebag_rotate")
	check(hud.row_offset == 1 and bag.selected_index == 13, "Tab turns the rows and keeps the column")
	check(hud.hotbar.cell_for(12) != null and hud.hotbar.cell_for(0) == null, "the hotbar now shows the second row")
	await _press("cobblebag_rotate")
	await _press("cobblebag_rotate")
	check(hud.row_offset == 0 and bag.selected_index == 1, "two more turns come back round")

	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	Input.parse_input_event(wheel)
	await _frames(2)
	check(bag.selected_index == 2, "the wheel moves the selection")
	await _press("cobblebag_slot_1")


func _test_bag_clicks() -> void:
	await _press("cobblebag_toggle")
	check(hud.is_open and get_tree().paused, "E opens the bag and pauses the game")
	check(not hud.hotbar.visible and hud.window.is_visible_in_tree(), "the window replaces the hotbar")
	check(not hud.chest_grid.visible, "with no chest part")
	check(get_viewport().get_visible_rect().size == Vector2(1280, 720), "the test window is 1280 x 720")
	await _shot("2_bag_open")

	var apples := _find(bag.player_store, "apple")
	await _click(_bag_cell(apples))
	check(bag.held_item.get("id", "") == "apple" and bag.held_item["qty"] == 12, "left click takes the whole stack")
	check(bag.get_slot(apples) == null, "and the slot is empty")
	check(hud._cursor.visible, "the held stack shows at the cursor")
	await _click(_bag_cell(20))
	check(bag.held_item.is_empty() and bag.get_slot(20)["qty"] == 12, "left click on an empty slot puts it down")

	await _click(_bag_cell(20), MOUSE_BUTTON_RIGHT)
	await _click(_bag_cell(20), MOUSE_BUTTON_RIGHT)
	check(bag.held_item.get("qty", 0) == 2 and bag.get_slot(20)["qty"] == 10, "two right clicks take two")
	await _click(_bag_cell(21), MOUSE_BUTTON_RIGHT)
	check(bag.held_item["qty"] == 1 and bag.get_slot(21)["qty"] == 1, "a right click elsewhere puts one down")
	await _click(_bag_cell(0))
	check(bag.held_item["qty"] == 1 and bag.get_slot(0)["id"] == "sword", "a slot holding something else refuses the drop")

	await _press("cobblebag_toggle")
	check(not hud.is_open and not get_tree().paused, "E shuts the bag and unpauses")
	check(bag.held_item.is_empty() and bag.get_count("apple") == 12, "the apple still held went back, none lost")

	await _press("cobblebag_toggle")
	await _click(_bag_cell(20), MOUSE_BUTTON_RIGHT, true)
	check(bag.held_item.get("qty", 0) == 6, "shift and right click takes half of eleven, rounded up")
	await _click(_bag_cell(20))
	await _click(_bag_cell(20), MOUSE_BUTTON_LEFT, true)
	check(bag.get_slot(20) == null and bag.get_count("apple") == 12, "shift and left click moves the stack to another row")
	var dropped: Array = []
	var catcher := func(item_id: String, qty: int) -> void: dropped.append([item_id, qty])
	await _click(_bag_cell(_find(bag.player_store, "bread")))
	await _click_at(Vector2(1270, 10))
	check(bag.held_item.get("id", "") == "bread", "a click outside does nothing while nobody listens")
	hud.dropped_outside.connect(catcher)
	await _click_at(Vector2(1270, 10))
	check(bag.held_item.is_empty() and dropped == [["bread", 3]], "with a listener, a click outside hands the stack over")
	hud.dropped_outside.disconnect(catcher)
	bag.add_item("bread", 3)
	await _press("ui_cancel")
	check(not hud.is_open, "Escape shuts the bag")


func _test_chest() -> void:
	await _click(demo.get_node("%ChestButton"))
	check(hud.is_open and hud.chest_grid.visible, "the button opens the chest screen")
	check(hud._title.text == "Chest", "with the chest's title")
	var chest: BagChest = demo.get_node("Chest")
	check(chest.store.get_count("potion") == 7 and chest.store.used_slots() == 4, "seven potions stack to 5, so they take two slots")
	await _shot("3_chest")

	var coins := _find(bag.player_store, "coin")
	await _click(_bag_cell(coins), MOUSE_BUTTON_LEFT, true)
	check(chest.store.get_count("coin") == 99 and bag.get_count("coin") == 41, "shift and left click sends the stack to the chest")
	await _click(_bag_cell(_find(bag.player_store, "coin")), MOUSE_BUTTON_LEFT, false, true)
	check(chest.store.get_count("coin") == 100 and bag.get_count("coin") == 40, "ctrl and left click sends one")

	var gems := _find(chest.store, "gem")
	await _click(hud.chest_grid.cell_for(gems), MOUSE_BUTTON_LEFT, true)
	check(bag.get_count("gem") == 4 and chest.store.get_count("gem") == 0, "and shift and left click brings a stack back")

	await _click(hud.chest_grid.cell_for(_find(chest.store, "fish")))
	await _click(_bag_cell(_first_empty(bag.player_store)))
	check(bag.get_count("fish") == 6 and chest.store.get_count("fish") == 0, "a stack can be carried from the chest to the bag")

	await _click(hud.chest_grid.cell_for(_find(chest.store, "potion")))
	await _press("cobblebag_toggle")
	check(not hud.is_open and chest.store.get_count("potion") == 7, "shutting mid-carry puts the stack back in the chest")


func _test_picky_box() -> void:
	var box: BagChest = demo.get_node("PickyBox")
	await _click(demo.get_node("%PickyButton"))
	check(hud.is_open and hud.chest_grid._grid.columns == 6, "the picky box opens, six slots wide")
	var sword := _bag_cell(_find(bag.player_store, "sword"))
	var apple := _bag_cell(_find(bag.player_store, "apple"))
	check(sword.refused and not sword.refused_soft, "the sword is greyed out: it will never go in")
	check(not apple.refused, "an apple is welcome")
	await _click(sword)
	check(bag.held_item.is_empty(), "a greyed slot answers no clicks")
	await _click(sword, MOUSE_BUTTON_LEFT, true)
	check(box.store.total_items() == 0, "and shift-click cannot get it in either")

	await _click(apple, MOUSE_BUTTON_LEFT, true)
	await _frames(2)
	check(box.store.get_count("apple") == 5 and bag.get_count("apple") == 7, "five of twelve apples go in, seven stay")
	check(hud._notice.visible and hud._notice.text.contains("full"), "and the window says why")
	apple = _bag_cell(_find(bag.player_store, "apple"))
	check(apple.refused and apple.refused_soft, "the apples left are refused softly, for now")
	check(apple._icon.modulate == BagStyle.skin.refused_soft_tint, "and keep their colour")
	await _shot("4_picky_box")

	var bread := _find(bag.player_store, "bread")
	bag.pick_up_all(bread)
	await _click(hud.chest_grid.cell_for(_first_empty(box.store)))
	check(bag.held_item.get("qty", 0) == 3 and box.store.get_count("bread") == 0, "carrying bread in is refused too while it is full")
	await _click(_bag_cell(bread))
	check(bag.held_item.is_empty(), "and it can be put back where it was")
	await _click(hud.chest_grid.cell_for(_find(box.store, "apple")), MOUSE_BUTTON_LEFT, false, true)
	check(box.store.get_count("apple") == 4, "taking one out is always allowed")
	await _press("ui_cancel")
	check(bag.get_count("bread") == 3 and bag.get_count("apple") == 8, "nothing was lost")


func _test_trash() -> void:
	await _press("cobblebag_toggle")
	await _click(_bag_cell(_find(bag.player_store, "bread")))
	await _click(hud.trash, MOUSE_BUTTON_RIGHT)
	check(bag.held_item["qty"] == 2 and bag.trashed_item == {"id": "bread", "qty": 1}, "right click on the trash throws one away")
	await _click(hud.trash)
	check(bag.held_item.is_empty() and bag.trashed_item["qty"] == 3, "left click throws the rest, on the same pile")
	check(bag.get_count("bread") == 0, "the bread is gone from the bag")
	await _shot("5_trash")
	await _click(hud.trash)
	check(bag.trashed_item.is_empty() and bag.get_count("bread") == 3, "a click with an empty hand takes it all back")
	await _press("cobblebag_toggle")


func _test_save_load() -> void:
	var chest: BagChest = demo.get_node("Chest")
	var before_bag := JSON.stringify(bag.save_data())
	var before_chest := JSON.stringify(chest.save_data())
	await _click(demo.get_node("%SaveButton"))
	await _click(demo.get_node("%EmptyButton"))
	check(bag.player_store.used_slots() == 0 and chest.store.used_slots() == 0, "Empty everything empties the bag and the chest")
	await _click(demo.get_node("%LoadButton"))
	check(JSON.stringify(bag.save_data()) == before_bag, "Load brings the bag back exactly")
	check(JSON.stringify(chest.save_data()) == before_chest, "and the chest")
	check(bag.get_slot(_find(bag.player_store, "coin"))["qty"] is int, "quantities are whole numbers again after JSON")

	var stale := {"slots": [{"id": "no_such_item", "qty": 2}, {"id": "apple", "qty": 1}], "selected": 1}
	var kept := bag.save_data()
	bag.load_data(stale)
	check(bag.get_slot(0) == null and bag.get_slot(1)["id"] == "apple", "a saved item that no longer exists is dropped, not crashed on")
	bag.load_data(kept)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://cobblebag_demo_save.json"))


func _test_layout() -> void:
	await _press("cobblebag_toggle")
	await _frames(2)
	check(hud.window.size.x > 100 and hud.window.size == hud.window.get_combined_minimum_size(), "the window is exactly as big as its contents")
	var view := get_viewport().get_visible_rect()
	check(view.encloses(hud.window.get_global_rect()), "and is wholly on screen")
	check(hud.bag_grid.cell_for(0).size == Vector2(BagStyle.skin.slot_size, BagStyle.skin.slot_size), "a slot is its set size")

	var cell := _bag_cell(_find(bag.player_store, "fish"))
	var tip: Control = cell._make_custom_tooltip("")
	hud.window.get_parent().add_child(tip)
	await _frames(3)
	tip.reset_size()
	await _frames(1)
	check(tip.size.y > 40 and tip.size.y < 200 and tip.size.x < 300, "the hover box is a sensible size (%s)" % tip.size)
	tip.queue_free()

	# The real hover box, for the picture only.
	if not shots_dir.is_empty():
		_move(cell.get_global_rect().get_center())
		await get_tree().create_timer(1.2, true, false, true).timeout
		await _shot("6_hover_box")
	await _press("cobblebag_toggle")
	await _press("cobblebag_toggle")
	await _press("cobblebag_toggle")
	check(not hud.is_open, "the bag is shut at the end")


func _test_resize() -> void:
	var kept := bag.save_data()
	bag.configure(10, 5, 20)
	await _frames(2)
	check(hud.hotbar._slots.size() == 5 and hud.bag_grid._slots.size() == 10, "configure() rebuilds the screen: 10 slots in rows of 5")
	bag.add_item("coin", 50)
	check(bag.get_slot(0)["qty"] == 20 and bag.get_slot(2)["qty"] == 10, "and the new stack limit of 20 holds")
	await _shot("7_small_bag")
	bag.configure(36, 12, 99)
	bag.load_data(kept)


# The walk-about demo: walking, picking up, world chests, dropping.
func _test_world() -> void:
	demo.queue_free()
	await _frames(3)
	bag.reset()
	bag.select(0)
	var world: Node2D = load("res://addons/cobblebag/demo/world/world.tscn").instantiate()
	add_child(world)
	await _frames(3)
	hud = world.get_node("BagHud")
	var man: Node2D = world.get_node("Things/Stickman")
	var chest: Node2D = world.get_node("Things/Chest")
	var lunch_box: Node2D = world.get_node("Things/LunchBox")
	var apples: Node2D = world.get_node("Things/Apples")

	var start_x := man.position.x
	Input.action_press("ui_right")
	await _frames(20)
	Input.action_release("ui_right")
	await _frames(2)
	check(man.position.x > start_x + 20.0, "the right arrow walks the stick figure right")
	check(bag.player_store.used_slots() == 0, "nothing is picked up from a distance")
	check(apples._sprite.texture != null, "a pickup shows its item's picture")

	man.position = apples.position + Vector2(-70, 0)
	Input.action_press("ui_right")
	for i in 120:
		await _frames(1)
		if bag.get_count("apple") > 0:
			break
	Input.action_release("ui_right")
	await _frames(2)
	check(bag.get_count("apple") == 3 and not is_instance_valid(apples), "walking over three apples puts them in the bag and clears the ground")
	check(man._hand.texture != null, "the selected item shows in the hand")

	check(not chest._hint.visible, "no hint while far from the chest")
	await _press("ui_accept")
	check(not hud.is_open, "and Space does nothing there")
	await _click_at(Vector2(100, 600), MOUSE_BUTTON_RIGHT)
	check(not hud.is_open, "nor does a right click")
	man.position = chest.position + Vector2(0, 40)
	await _frames(3)
	check(chest._hint.visible, "beside the chest, the hint shows")
	await _click_at(Vector2(100, 600), MOUSE_BUTTON_RIGHT)
	check(hud.is_open and hud._title.text == "Chest" and chest._is_open, "a right click opens the chest, and its lid")
	await _shot("8_world_chest")
	await _click(_bag_cell(0), MOUSE_BUTTON_LEFT, true)
	check(chest.bag_chest.store.get_count("apple") == 3 and bag.get_count("apple") == 0, "shift-click stores the apples")
	await _click(hud.chest_grid.cell_for(_find(chest.bag_chest.store, "potion")), MOUSE_BUTTON_LEFT, true)
	check(bag.get_count("potion") == 3, "and takes the potions out")
	await _press("cobblebag_toggle")
	check(not hud.is_open and not chest._is_open and not get_tree().paused, "E shuts the chest and its lid")
	await _press("ui_accept")
	check(hud.is_open and chest._is_open, "Space beside the chest opens it too")
	await _press("cobblebag_toggle")

	man.position = world.get_node("Things/Sword").position
	await _frames(3)
	check(bag.get_count("sword") == 1, "standing on the sword picks it up")
	man.position = lunch_box.position + Vector2(0, 40)
	await _frames(3)
	await _press("ui_accept")
	var sword_at := _find(bag.player_store, "sword")
	check(hud.is_open and _bag_cell(sword_at).refused, "the lunch box greys out the sword")
	await _press("cobblebag_toggle")

	await _press("cobblebag_toggle")
	await _click(_bag_cell(sword_at))
	await _click_at(Vector2(1270, 100))
	await _press("cobblebag_toggle")
	await _frames(5)
	var dropped: Array = world.get_node("Things").get_children().filter(func(node: Node) -> bool: return node.get("item_id") == "sword")
	check(bag.get_count("sword") == 0 and dropped.size() == 1, "a stack dragged out of the bag lies on the ground")
	check(dropped.size() == 1 and dropped[0].position.distance_to(man.position) < 10.0, "at the stick figure's feet, and it stays there")
	man.position += Vector2(0, 150)
	await _frames(3)
	man.position -= Vector2(0, 150)
	await _frames(3)
	check(bag.get_count("sword") == 1, "step away and come back, and it is picked up again")
	await _shot("9_world")

	for i in bag.num_slots:
		bag.set_slot(i, "key", 1)
	var coins: Node2D = world.get_node("Things/Coins")
	man.position = coins.position
	await _frames(5)
	check(is_instance_valid(coins) and coins.qty == 12, "with a full bag, the coins stay on the ground")
	bag.remove_item_at(5, 1)
	await _frames(5)
	check(is_instance_valid(coins) and coins.qty == 12, "and are not grabbed while standing still")
	man.position += Vector2(0, 100)
	await _frames(3)
	man.position -= Vector2(0, 100)
	await _frames(3)
	check(bag.get_count("coin") == 12, "walk off and back with room, and they go in")


# The look: a skin changes sizes, colours and pictures, live.
func _test_skin() -> void:
	var skin := BagSkin.new()
	bag.set_skin(skin)
	await _frames(3)
	check(hud.hotbar.cell_for(0).size == Vector2(40, 40), "the plain skin has 40 pixel slots")
	await _press("cobblebag_toggle")
	var old_window := hud.window

	skin.slot_size = 52
	skin.slot_gap = 6
	skin.window_fill = Color.RED
	skin.text_main = Color.BLUE
	skin.emit_changed()
	await _frames(3)
	check(hud.is_open and hud.window != old_window and hud.window.is_visible_in_tree(), "a changed skin rebuilds the window and leaves it open")
	check(hud.bag_grid.cell_for(0).size == Vector2(52, 52), "slots take the new size")
	check(hud.bag_grid._grid.get_theme_constant("h_separation") == 6, "and the new gap")
	var window_box := hud.window.get_theme_stylebox("panel") as StyleBoxFlat
	check(window_box != null and window_box.bg_color == Color.RED, "the window takes the new colour")
	check(hud._title.get_theme_color("font_color") == Color.BLUE, "and the words theirs")
	check(hud.window.size == hud.window.get_combined_minimum_size(), "the window still fits its contents exactly")
	check(get_viewport().get_visible_rect().encloses(hud.window.get_global_rect()), "and is still on screen")

	var apples := _find(bag.player_store, "apple")
	await _click(_bag_cell(apples))
	check(bag.held_item.get("id", "") == "apple", "clicks still work in the rebuilt window")
	skin.slot_border = Color.GREEN
	skin.emit_changed()
	await _frames(3)
	check(bag.held_item.is_empty() and bag.get_count("apple") == 8, "a stack held during a rebuild goes back, none lost")

	skin.slot_picture = load("res://addons/cobblebag/demo/skins/wood_panel.png")
	skin.slot_picture_mode = BagSkin.PictureMode.AS_THE_WHOLE_BACKGROUND
	skin.emit_changed()
	await _frames(3)
	check(_bag_cell(0).get_theme_stylebox("panel") is StyleBoxTexture, "a picture as the whole background draws the slot from the picture")
	skin.slot_picture = load("res://addons/cobblebag/demo/skins/slot_dimple.png")
	skin.slot_picture_mode = BagSkin.PictureMode.OVER_THE_COLOUR
	skin.emit_changed()
	await _frames(3)
	var over := _bag_cell(0).get_theme_stylebox("panel")
	printerr("      (over the colour drew a ", over.get_class(), ")")
	check(over is StyleBoxTexture or over is StyleBoxFlat, "a picture over the colour draws without error")

	var path := "user://test_skin.tres"
	check(ResourceSaver.save(skin, path) == OK, "a skin saves to a file")
	var back := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as BagSkin
	check(back != null and back.slot_size == 52 and back.window_fill == Color.RED and back.slot_picture != null, "and comes back the same, picture and all")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	await _press("cobblebag_toggle")
	bag.set_skin(null)
	await _frames(3)
	check(hud.hotbar.cell_for(0).size == Vector2(40, 40) and not hud.is_open, "no skin puts the plain look back")


# The skin editor: its rows drive the real bag in its preview.
func _test_skin_editor() -> void:
	for child in get_children():
		child.queue_free()
	await _frames(3)
	var editor: Control = load("res://addons/cobblebag/demo/skins/skin_editor.tscn").instantiate()
	add_child(editor)
	await _frames(5)
	var preview: BagHud = editor.hud
	check(preview.is_open and preview._title.text == "Chest", "the editor opens on the chest view")
	check(not get_tree().paused, "and does not pause")
	check(editor._rows.get_child_count() > 40, "there is a row for every value of the skin (%d rows)" % editor._rows.get_child_count())

	var spin := editor.find_child("slot_size", true, false) as SpinBox
	check(spin != null and spin.value == 40, "the slot size row shows 40")
	spin.value = 48
	await _frames(3)
	check(bag.skin.slot_size == 48 and preview.bag_grid.cell_for(0).size == Vector2(48, 48), "changing it resizes the real slots")

	var picker := editor.find_child("window_fill", true, false) as ColorPickerButton
	picker.color = Color.RED
	picker.color_changed.emit(Color.RED)
	await _frames(3)
	var box := preview.window.get_theme_stylebox("panel") as StyleBoxFlat
	check(box != null and box.bg_color == Color.RED, "a colour row recolours the real window")

	(editor.find_child("PresetNight", true, false) as Button).pressed.emit()
	await _frames(3)
	check(bag.skin.window_fill == Color("232733") and preview.is_open, "Night changes the whole look and keeps the view")
	check((editor.find_child("slot_size", true, false) as SpinBox).value == 40, "and the rows show the new skin's values")

	(editor.find_child("PresetWood", true, false) as Button).pressed.emit()
	await _frames(3)
	check(preview.window.get_theme_stylebox("panel") is StyleBoxTexture, "Wood draws the window from a picture")
	var options := editor.find_child("window_picture_mode", true, false) as OptionButton
	check(options != null and options.get_selected_id() == BagSkin.PictureMode.AS_THE_WHOLE_BACKGROUND, "and its row says the picture is the whole background")
	await _shot("12_skin_wood")

	(editor.find_child("ViewHotbar", true, false) as Button).pressed.emit()
	await _frames(2)
	check(not preview.is_open and preview.hotbar.visible, "Show: Hotbar shuts the window")
	(editor.find_child("ViewChest", true, false) as Button).pressed.emit()
	await _frames(2)

	editor.save_skin("user://editor_skin.tres")
	editor.apply_skin(BagSkin.new())
	await _frames(3)
	editor.load_skin("user://editor_skin.tres")
	await _frames(3)
	check(bag.skin.slot_fill == Color("b98a55") and bag.skin.window_picture != null, "a saved skin opens again as it was")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://editor_skin.tres"))

	(editor.find_child("PresetNight", true, false) as Button).pressed.emit()
	await _frames(3)
	await _shot("11_skin_night")
	(editor.find_child("PresetCream", true, false) as Button).pressed.emit()
	await _frames(3)
	await _shot("10_skin_cream")
	bag.set_skin(null)
