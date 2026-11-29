@tool
extends EditorPlugin
## Switching Cobblebag on adds its autoload, "Cobblebag", and a setting,
## Project Settings > Cobblebag > Items File. Switching it off takes the
## autoload away again.

const AUTOLOAD_NAME := "Cobblebag"
const ITEMS_FILE_SETTING := "cobblebag/items_file"


func _enter_tree() -> void:
	if not ProjectSettings.has_setting(ITEMS_FILE_SETTING):
		ProjectSettings.set_setting(ITEMS_FILE_SETTING, "")
	ProjectSettings.set_initial_value(ITEMS_FILE_SETTING, "")
	ProjectSettings.set_as_basic(ITEMS_FILE_SETTING, true)
	ProjectSettings.add_property_info({
		"name": ITEMS_FILE_SETTING,
		"type": TYPE_STRING,
		"hint": PROPERTY_HINT_FILE,
		"hint_string": "*.json",
	})


func _enable_plugin() -> void:
	add_autoload_singleton(AUTOLOAD_NAME, get_script().resource_path.get_base_dir().path_join("cobblebag.gd"))


func _disable_plugin() -> void:
	remove_autoload_singleton(AUTOLOAD_NAME)
