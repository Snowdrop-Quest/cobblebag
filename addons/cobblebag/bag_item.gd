class_name BagItem
extends RefCounted
## One kind of item: an apple, a sword, a coin.
##
## Items are usually read from a JSON file with Cobblebag.load_items(), one
## entry per item:
##
##     "apple": {
##         "name": "Apple",
##         "description": "Crisp and a little sour.",
##         "category": "food",
##         "icon": "items.png",
##         "region": [0, 0, 16, 16],
##         "max_stack": 20,
##         "notes": ["+10 Energy"]
##     }
##
## Only "name" is required. Anything else you put in an entry (a price, a
## damage number, whether it can be eaten) is kept in `data`, so your own game
## can read it back with item.data.get("price").

## Every item the game knows, by id. Filled by load_file() and register().
static var all: Dictionary = {}

var id: String
var display_name: String
var description: String
## A free word that groups items: "food", "tool", "treasure". Shown in the
## hover box, and handy in a chest's accept rule.
var category: String
## The picture. A whole image file, or one cell of a sheet when `region` is set.
var icon_path: String
## Which part of the image is this item's picture, in pixels. Leave it out to
## use the whole image.
var region: Rect2 = Rect2()
## How many fit in one slot. 0 means "use the bag's own limit".
var max_stack: int = 0
## Extra lines for the hover box, one per entry: "+10 Energy".
var notes: PackedStringArray = PackedStringArray()
## The whole JSON entry, for fields of your own.
var data: Dictionary = {}

var _icon: Texture2D = null


## The item with this id, or null if there is none.
static func find(item_id: String) -> BagItem:
	return all.get(item_id)


## Adds one item by hand, for a game that does not keep its items in JSON.
static func register(item: BagItem) -> void:
	all[item.id] = item


## Reads every item in a JSON file. Returns how many were read. An icon path
## that does not start with res:// is looked for beside the JSON file.
static func load_file(path: String) -> int:
	if not FileAccess.file_exists(path):
		push_error("Cobblebag: no items file at '%s'." % path)
		return 0
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("Cobblebag: '%s' is not a JSON object of items." % path)
		return 0
	var count := 0
	for item_id in parsed:
		var entry = parsed[item_id]
		if not entry is Dictionary:
			push_error("Cobblebag: item '%s' in '%s' is not an object." % [item_id, path])
			continue
		var item := from_dict(str(item_id), entry, path.get_base_dir())
		if item != null:
			all[item.id] = item
			count += 1
	return count


## Builds one item from a JSON entry. Returns null if it has no name.
static func from_dict(item_id: String, entry: Dictionary, base_dir: String = "") -> BagItem:
	if not entry.has("name") or entry["name"] == null:
		push_error("Cobblebag: item '%s' has no \"name\"." % item_id)
		return null
	var item := BagItem.new()
	item.id = item_id
	item.display_name = str(entry["name"])
	item.description = str(entry.get("description", ""))
	item.category = str(entry.get("category", ""))
	item.data = entry

	var icon := str(entry.get("icon", ""))
	if not icon.is_empty() and not icon.begins_with("res://") and not icon.begins_with("user://"):
		icon = base_dir.path_join(icon)
	item.icon_path = icon

	var rect = entry.get("region")
	if rect is Array and rect.size() == 4:
		item.region = Rect2(float(rect[0]), float(rect[1]), float(rect[2]), float(rect[3]))

	var stack = entry.get("max_stack")
	if stack != null:
		item.max_stack = maxi(0, int(stack))

	var lines = entry.get("notes")
	if lines is Array:
		for line in lines:
			item.notes.append(str(line))
	return item


## The item's picture, or null if it has none or the file is missing.
func get_icon() -> Texture2D:
	if _icon != null:
		return _icon
	if icon_path.is_empty() or not ResourceLoader.exists(icon_path):
		return null
	var texture: Texture2D = load(icon_path)
	if region.has_area():
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = region
		_icon = atlas
	else:
		_icon = texture
	return _icon
