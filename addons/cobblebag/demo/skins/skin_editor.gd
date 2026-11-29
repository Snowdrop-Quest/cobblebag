extends Control
## The skin editor: change how Cobblebag looks and watch it change.
##
## Every colour, size and picture of a BagSkin is on the left. On the right
## is the real bag, not a drawing of it: click in it, carry things, hover.
## When you like what you see, Save writes a skin file. Drag that file onto
## your own BagHud node's Skin and your game looks the same.
##
## Run this scene from the Godot editor. Saving writes into your project,
## which a finished, exported game cannot do.
##
## The rows are not typed out here. They are read from BagSkin itself, so a
## value added to bag_skin.gd shows up in this editor by itself.

const ITEMS_FILE := "res://addons/cobblebag/demo/items.json"
const HUD_SCENE := preload("res://addons/cobblebag/ui/bag_hud.tscn")
const WOOD_PANEL := "res://addons/cobblebag/demo/skins/wood_panel.png"
const SLOT_DIMPLE := "res://addons/cobblebag/demo/skins/slot_dimple.png"
const OTHER_DEMO := "res://addons/cobblebag/demo/world/world.tscn"

## The skin being edited.
var skin: BagSkin
## The real bag in the preview.
var hud: BagHud
var chest: BagChest

var _rows: VBoxContainer
var _status: Label
var _view: SubViewport
var _picture_dialog: FileDialog
var _file_dialog: FileDialog
var _picture_for: String = ""
var _saving: bool = false


# In your own game, name your items file in Project Settings > Cobblebag >
# Items File instead.
func _enter_tree() -> void:
	Cobblebag.load_items(ITEMS_FILE)


func _ready() -> void:
	Cobblebag.reset()
	Cobblebag.add_item("sword")
	Cobblebag.add_item("apple", 12)
	Cobblebag.add_item("bread", 3)
	Cobblebag.add_item("coin", 140)
	Cobblebag.add_item("key")
	Cobblebag.add_item("potion", 4)

	_build_screen()
	# Start from whatever look is in use, so coming back here keeps it.
	apply_skin(Cobblebag.skin.duplicate())
	chest.open.call_deferred()


# ----------------------------------------------------------------- the skin

## Makes `new_skin` the one being edited and the one the bag wears.
func apply_skin(new_skin: BagSkin) -> void:
	skin = new_skin
	Cobblebag.set_skin(skin)
	_build_rows()


# One value changed. emit_changed() is what makes the bag redraw.
func _set_value(value: Variant, property: String) -> void:
	skin.set(property, value)
	skin.emit_changed()


func _preset_cream() -> BagSkin:
	return BagSkin.new()


func _preset_night() -> BagSkin:
	var made := BagSkin.new()
	made.window_fill = Color("232733")
	made.window_border = Color("0f1116")
	made.window_corner = 6
	made.frame_fill = Color("1b1f29")
	made.frame_border = Color("0f1116")
	made.frame_corner = 4
	made.slot_fill = Color("2d3340")
	made.slot_border = Color("4a5468")
	made.slot_corner = 3
	made.selected_fill = Color("3a4254")
	made.selected_border = Color("ffd166")
	made.tooltip_fill = Color("232733")
	made.tooltip_border = Color("4a5468")
	made.tooltip_corner = 4
	made.text_main = Color("e9e6df")
	made.text_category = Color("c9a0dc")
	made.text_note = Color("8fd694")
	made.text_warning = Color("ff8b8b")
	made.text_quantity_outline = Color("0f1116")
	return made


func _preset_wood() -> BagSkin:
	var made := BagSkin.new()
	# The window is a picture, whole. The slots are a colour with a small
	# shaded picture laid over it.
	made.window_picture = load(WOOD_PANEL)
	made.window_picture_mode = BagSkin.PictureMode.AS_THE_WHOLE_BACKGROUND
	made.window_picture_edge = 6
	made.window_border_width = 4
	made.window_padding = 6
	made.frame_picture = load(WOOD_PANEL)
	made.frame_picture_mode = BagSkin.PictureMode.AS_THE_WHOLE_BACKGROUND
	made.frame_picture_edge = 6
	made.frame_border_width = 4
	made.slot_fill = Color("b98a55")
	made.slot_border = Color("6b4423")
	made.slot_picture = load(SLOT_DIMPLE)
	made.slot_picture_mode = BagSkin.PictureMode.OVER_THE_COLOUR
	made.slot_gap = 3
	made.selected_fill = Color("d6a86c")
	made.selected_border = Color("fff0b3")
	made.tooltip_fill = Color("e8cfa0")
	made.tooltip_border = Color("6b4423")
	made.text_main = Color("2b1b0e")
	made.text_category = Color("7a3b1d")
	return made


# ------------------------------------------------------------ save and load

func _ask_file(saving: bool) -> void:
	_saving = saving
	_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if saving else FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.title = "Save the skin" if saving else "Open a skin"
	if saving:
		_file_dialog.current_file = "cobblebag_skin.tres"
	_file_dialog.popup_centered_ratio(0.7)


func _on_file_chosen(path: String) -> void:
	if _saving:
		save_skin(path)
	else:
		load_skin(path)


func save_skin(path: String) -> void:
	var error := ResourceSaver.save(skin, path)
	if error != OK:
		_status.text = "Could not save to %s (error %d)." % [path, error]
		return
	_status.text = "Saved %s. Drag it onto your BagHud's Skin." % path


func load_skin(path: String) -> void:
	var loaded := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as BagSkin
	if loaded == null:
		_status.text = "%s is not a Cobblebag skin." % path
		return
	# A copy, so editing here does not change the file until you save.
	apply_skin(loaded.duplicate())
	_status.text = "Opened %s." % path


# ------------------------------------------------------------- the screen

func _build_screen() -> void:
	var split := HBoxContainer.new()
	split.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	split.add_theme_constant_override("separation", 0)
	add_child(split)

	var side := PanelContainer.new()
	side.custom_minimum_size.x = 380
	split.add_child(side)
	var edge := MarginContainer.new()
	for margin in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		edge.add_theme_constant_override(margin, 10)
	side.add_child(edge)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	edge.add_child(column)

	var title := Label.new()
	title.text = "Cobblebag skin editor"
	title.add_theme_font_size_override("font_size", 22)
	column.add_child(title)

	var presets := HBoxContainer.new()
	column.add_child(presets)
	var start := Label.new()
	start.text = "Start from"
	presets.add_child(start)
	_button(presets, "PresetCream", "Cream", func() -> void: apply_skin(_preset_cream()))
	_button(presets, "PresetNight", "Night", func() -> void: apply_skin(_preset_night()))
	_button(presets, "PresetWood", "Wood", func() -> void: apply_skin(_preset_wood()))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)

	var files := HBoxContainer.new()
	column.add_child(files)
	_button(files, "SaveButton", "Save...", func() -> void: _ask_file(true))
	_button(files, "OpenButton", "Open...", func() -> void: _ask_file(false))
	_button(files, "OtherDemoButton", "Walk about with it",
			func() -> void: get_tree().change_scene_to_file(OTHER_DEMO))

	_status = Label.new()
	_status.text = "Change anything. The bag on the right is the real one."
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(360, 48)
	column.add_child(_status)

	# The preview: a small world of its own, with a real BagHud in it.
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 0)
	split.add_child(right)

	var bar := HBoxContainer.new()
	right.add_child(bar)
	var show_words := Label.new()
	show_words.text = "  Show"
	bar.add_child(show_words)
	_button(bar, "ViewHotbar", "Hotbar", func() -> void: hud.close())
	_button(bar, "ViewBag", "Bag", func() -> void: hud.open_bag())
	_button(bar, "ViewChest", "Chest", func() -> void: chest.open())
	var behind := Label.new()
	behind.text = "    Game behind it"
	bar.add_child(behind)
	var ground := ColorRect.new()
	ground.color = Color("6a9a5b")
	var ground_picker := ColorPickerButton.new()
	ground_picker.custom_minimum_size = Vector2(60, 28)
	ground_picker.color = ground.color
	ground_picker.color_changed.connect(func(color: Color) -> void: ground.color = color)
	bar.add_child(ground_picker)

	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(holder)
	_view = SubViewport.new()
	_view.gui_embed_subwindows = true
	holder.add_child(_view)

	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.add_child(ground)

	chest = BagChest.new()
	chest.title = "Chest"
	chest.slot_count = 24
	chest.starting_items = {"gem": 4, "fish": 6, "potion": 7}
	_view.add_child(chest)

	hud = HUD_SCENE.instantiate()
	hud.pause_when_open = false
	_view.add_child(hud)

	_picture_dialog = FileDialog.new()
	_picture_dialog.access = FileDialog.ACCESS_RESOURCES
	_picture_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_picture_dialog.title = "Choose a picture"
	_picture_dialog.filters = PackedStringArray(["*.png, *.webp, *.svg, *.jpg ; Pictures"])
	_picture_dialog.file_selected.connect(func(path: String) -> void:
		_set_value(load(path), _picture_for)
		_build_rows.call_deferred())
	add_child(_picture_dialog)

	_file_dialog = FileDialog.new()
	_file_dialog.access = FileDialog.ACCESS_RESOURCES
	_file_dialog.filters = PackedStringArray(["*.tres ; Cobblebag skins"])
	_file_dialog.file_selected.connect(_on_file_chosen)
	add_child(_file_dialog)


func _button(parent: Node, node_name: String, words: String, action: Callable) -> Button:
	var made := Button.new()
	made.name = node_name
	made.text = words
	made.focus_mode = Control.FOCUS_NONE
	made.pressed.connect(action)
	parent.add_child(made)
	return made


# One row per value of the skin, read from BagSkin's own list of properties.
# Each control is named after its property.
func _build_rows() -> void:
	for old in _rows.get_children():
		_rows.remove_child(old)
		old.queue_free()
	var prefix := ""
	var heading := ""
	for property in skin.get_property_list():
		var usage: int = property["usage"]
		var property_name: String = property["name"]
		if usage & PROPERTY_USAGE_GROUP:
			prefix = property["hint_string"]
			heading = property_name
			continue
		if not (usage & PROPERTY_USAGE_SCRIPT_VARIABLE) or not (usage & PROPERTY_USAGE_EDITOR):
			continue
		var control := _control_for(property)
		if control == null:
			continue
		if not heading.is_empty():
			var header := Label.new()
			header.text = heading
			header.add_theme_font_size_override("font_size", 18)
			header.add_theme_color_override("font_color", Color("ffd166"))
			_rows.add_child(header)
			heading = ""
		var row := HBoxContainer.new()
		var words := Label.new()
		var short := property_name.trim_prefix(prefix) if not prefix.is_empty() else property_name
		words.text = _plain(short)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		row.add_child(control)
		_rows.add_child(row)


# "border_width" and "Border Width" both read as "Border width".
func _plain(words: String) -> String:
	var lower := words.capitalize().to_lower()
	return lower.left(1).to_upper() + lower.substr(1)


func _control_for(property: Dictionary) -> Control:
	var property_name: String = property["name"]
	var hint: int = property["hint"]
	var hint_string: String = property["hint_string"]
	var made: Control = null
	match property["type"]:
		TYPE_COLOR:
			var picker := ColorPickerButton.new()
			picker.custom_minimum_size = Vector2(90, 28)
			picker.color = skin.get(property_name)
			picker.color_changed.connect(_set_value.bind(property_name))
			made = picker
		TYPE_INT:
			if hint == PROPERTY_HINT_ENUM:
				var options := OptionButton.new()
				options.focus_mode = Control.FOCUS_NONE
				for choice in hint_string.split(","):
					var parts := choice.split(":")
					var id := int(parts[1]) if parts.size() > 1 else options.item_count
					options.add_item(_plain(parts[0]), id)
				options.select(options.get_item_index(int(skin.get(property_name))))
				options.item_selected.connect(func(index: int) -> void:
					_set_value(options.get_item_id(index), property_name))
				made = options
			else:
				var spin := SpinBox.new()
				var limits := hint_string.split(",")
				if hint == PROPERTY_HINT_RANGE and limits.size() >= 2:
					spin.min_value = float(limits[0])
					spin.max_value = float(limits[1])
				spin.value = skin.get(property_name)
				spin.value_changed.connect(func(value: float) -> void:
					_set_value(int(value), property_name))
				made = spin
		TYPE_OBJECT:
			var box := HBoxContainer.new()
			var picture: Texture2D = skin.get(property_name)
			var choose := Button.new()
			choose.focus_mode = Control.FOCUS_NONE
			choose.text = "Choose..." if picture == null else picture.resource_path.get_file()
			choose.pressed.connect(func() -> void:
				_picture_for = property_name
				_picture_dialog.popup_centered_ratio(0.7))
			box.add_child(choose)
			var none := Button.new()
			none.focus_mode = Control.FOCUS_NONE
			none.text = "None"
			none.disabled = picture == null
			none.pressed.connect(func() -> void:
				_set_value(null, property_name)
				_build_rows.call_deferred())
			box.add_child(none)
			made = box
	if made != null:
		made.name = property_name
	return made
