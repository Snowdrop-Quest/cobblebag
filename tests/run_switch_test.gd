extends Node
## Presses each demo's "go to the other demo" button and checks where it
## lands. Run with: godot --headless --path . res://tests/run_switch_test.tscn

func _ready() -> void:
	# Move out of the scene that is about to be replaced.
	get_parent().remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	await get_tree().process_frame
	await get_tree().process_frame
	var failures := 0
	get_tree().change_scene_to_file("res://addons/cobblebag/demo/world/world.tscn")
	for step in [["Demo", 6], ["World", 0], ["Demo", 6]]:
		await _frames(5)
		get_tree().current_scene.get_node("%OtherDemoButton").pressed.emit()
		await _frames(5)
		var scene := get_tree().current_scene
		var bag: CobblebagManager = get_node("/root/Cobblebag")
		var landed: String = "nothing" if scene == null else String(scene.name)
		var used := bag.player_store.used_slots()
		var ok: bool = landed == step[0] and used == step[1]
		printerr("ok    " if ok else "FAIL  ", "the button leads to ", step[0], " with ", step[1], " slots used (got ", landed, ", ", used, ")")
		failures += 0 if ok else 1
	get_tree().quit(failures)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
