class_name BagStyle
extends RefCounted
## Turns the skin (BagSkin) into the boxes and labels the screens are made of.
##
## The screens never hold a colour of their own: they ask here, and here asks
## the skin. To change the look, change the skin, not this file.

## The skin in use. Set it with Cobblebag.set_skin(), which also redraws.
static var skin: BagSkin = BagSkin.new()

# Boxes are made once per skin and shared: forty slots draw one box.
static var _boxes: Dictionary = {}


## Forgets the boxes made for the old look. Cobblebag calls this whenever the
## skin changes.
static func clear_cache() -> void:
	_boxes.clear()


## The window the bag and the chest open in.
static func window_box() -> StyleBox:
	return _area("window", skin.window_fill, skin.window_border, skin.window_border_width,
			skin.window_corner, skin.window_padding,
			skin.window_picture, skin.window_picture_mode, skin.window_picture_edge)


## The frame round a grid of slots. The hotbar is one of these.
static func frame_box() -> StyleBox:
	return _area("frame", skin.frame_fill, skin.frame_border, skin.frame_border_width,
			skin.frame_corner, skin.frame_padding,
			skin.frame_picture, skin.frame_picture_mode, skin.frame_picture_edge)


## The hover box.
static func tooltip_box() -> StyleBox:
	return _area("tooltip", skin.tooltip_fill, skin.tooltip_border, skin.tooltip_border_width,
			skin.tooltip_corner, skin.tooltip_padding, null, 0, 0)


## One slot. A slot refused for good wins over selected.
static func slot_box(selected: bool, refused_hard: bool) -> StyleBox:
	if refused_hard:
		return _area("slot_refused", skin.refused_fill, skin.refused_border,
				maxi(1, skin.slot_border_width), skin.slot_corner, 0, null, 0, 0)
	if selected:
		return _area("slot_selected", skin.selected_fill, skin.selected_border,
				skin.selected_border_width, skin.slot_corner, 0,
				skin.slot_picture, skin.slot_picture_mode, skin.slot_picture_edge)
	return _area("slot", skin.slot_fill, skin.slot_border, skin.slot_border_width,
			skin.slot_corner, 0,
			skin.slot_picture, skin.slot_picture_mode, skin.slot_picture_edge)


## A label in the skin's colours.
static func label(words: String = "", color: Color = skin.text_main, size: int = skin.font_size) -> Label:
	var made := Label.new()
	made.text = words
	made.add_theme_color_override("font_color", color)
	made.add_theme_font_size_override("font_size", size)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made


## The number on a stack: small, bottom right, with a line round it.
static func quantity_label() -> Label:
	var made := label("", skin.text_quantity, skin.small_font_size)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	made.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	made.add_theme_color_override("font_outline_color", skin.text_quantity_outline)
	made.add_theme_constant_override("outline_size", 5)
	return made


static func _area(key: String, fill: Color, border: Color, border_width: int, corner: int,
		padding: int, picture: Texture2D, picture_mode: int, picture_edge: int) -> StyleBox:
	if _boxes.has(key):
		return _boxes[key]
	var box: StyleBox = null
	if picture != null:
		box = _picture_box(fill, border, border_width, picture, picture_mode, picture_edge)
	if box == null:
		var flat := StyleBoxFlat.new()
		flat.bg_color = fill
		flat.border_color = border
		flat.set_border_width_all(border_width)
		flat.set_corner_radius_all(corner)
		box = flat
	box.set_content_margin_all(border_width + padding)
	_boxes[key] = box
	return box


# A box drawn from a picture. "Over the colour" paints the colour and its
# border first and the picture on top; "as the whole background" is the
# picture alone.
static func _picture_box(fill: Color, border: Color, border_width: int, picture: Texture2D,
		picture_mode: int, picture_edge: int) -> StyleBox:
	var texture := picture
	var edge := picture_edge
	if picture_mode == BagSkin.PictureMode.OVER_THE_COLOUR:
		var painted := _paint_over(fill, border, border_width, picture)
		# With no picture data to paint on (a headless run), the colour is
		# the honest thing to show.
		if painted == null:
			return null
		texture = painted
		edge = maxi(edge, border_width)
	var box := StyleBoxTexture.new()
	box.texture = texture
	# Never more than half the picture, or the two edges would cross.
	var limit: int = mini(texture.get_width(), texture.get_height()) / 2
	box.set_texture_margin_all(mini(edge, limit))
	return box


static func _paint_over(fill: Color, border: Color, border_width: int, picture: Texture2D) -> Texture2D:
	var top := picture.get_image()
	if top == null or top.is_empty():
		return null
	if top.is_compressed():
		top.decompress()
	top.convert(Image.FORMAT_RGBA8)
	var width := top.get_width()
	var height := top.get_height()
	var base := Image.create(width, height, false, Image.FORMAT_RGBA8)
	base.fill(border if border_width > 0 else fill)
	var inner := Rect2i(border_width, border_width, width - border_width * 2, height - border_width * 2)
	if inner.size.x > 0 and inner.size.y > 0:
		base.fill_rect(inner, fill)
	base.blend_rect(top, Rect2i(0, 0, width, height), Vector2i.ZERO)
	return ImageTexture.create_from_image(base)
