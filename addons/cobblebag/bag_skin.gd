class_name BagSkin
extends Resource
## How Cobblebag looks: every colour, size and picture, in one file.
##
## A game has one skin. Make one in the skin editor
## (addons/cobblebag/demo/skins/skin_editor.tscn) or in Godot's Inspector,
## save it as a .tres file, and drag it onto your BagHud node's Skin.
## With no skin, the bag looks as it does in the demos.
##
## An area (the window, the frame round a grid, a slot) is a colour with a
## border. It may also have a picture, used in one of two ways:
##   over the colour          the picture is drawn on top of the colour and
##                            its border
##   as the whole background  the picture replaces the colour and the border
## Either way the picture is stretched to fit, and "picture edge" says how
## many of its pixels on each side are kept unstretched (so a drawn frame
## keeps its corners).

enum PictureMode { OVER_THE_COLOUR, AS_THE_WHOLE_BACKGROUND }

@export_group("Sizes")
## The side of one slot, in pixels.
@export_range(16, 96) var slot_size: int = 40
## The gap between slots.
@export_range(0, 16) var slot_gap: int = 2
## The space between a slot's edge and its icon.
@export_range(0, 16) var icon_margin: int = 4
@export_range(8, 40) var font_size: int = 16
## The size of the numbers on stacks, and of the small print.
@export_range(8, 40) var small_font_size: int = 13

@export_group("Window", "window_")
@export var window_fill: Color = Color("f3ead3")
@export var window_border: Color = Color("2f4a34")
@export_range(0, 12) var window_border_width: int = 3
@export_range(0, 24) var window_corner: int = 0
## The space between the window's border and what is inside it.
@export_range(0, 32) var window_padding: int = 4
@export var window_picture: Texture2D
@export var window_picture_mode: PictureMode = PictureMode.OVER_THE_COLOUR
@export_range(0, 64) var window_picture_edge: int = 8

@export_group("Grid frame", "frame_")
@export var frame_fill: Color = Color("f3ead3")
@export var frame_border: Color = Color("2f4a34")
@export_range(0, 12) var frame_border_width: int = 2
@export_range(0, 24) var frame_corner: int = 0
@export_range(0, 32) var frame_padding: int = 4
@export var frame_picture: Texture2D
@export var frame_picture_mode: PictureMode = PictureMode.OVER_THE_COLOUR
@export_range(0, 64) var frame_picture_edge: int = 8

@export_group("Slot", "slot_")
@export var slot_fill: Color = Color("e6dbbd")
@export var slot_border: Color = Color("8fb58a")
@export_range(0, 8) var slot_border_width: int = 1
@export_range(0, 24) var slot_corner: int = 0
@export var slot_picture: Texture2D
@export var slot_picture_mode: PictureMode = PictureMode.OVER_THE_COLOUR
@export_range(0, 32) var slot_picture_edge: int = 4

@export_group("Selected slot", "selected_")
@export var selected_fill: Color = Color("cbc1a6")
@export var selected_border: Color = Color("e0a526")
@export_range(0, 8) var selected_border_width: int = 3

@export_group("Hover box", "tooltip_")
@export var tooltip_fill: Color = Color("f3ead3")
@export var tooltip_border: Color = Color("2f4a34")
@export_range(0, 12) var tooltip_border_width: int = 2
@export_range(0, 24) var tooltip_corner: int = 0
@export_range(0, 32) var tooltip_padding: int = 6

@export_group("Words", "text_")
## Titles, names and descriptions.
@export var text_main: Color = Color("2b2233")
## The number on a stack, and the line round it.
@export var text_quantity: Color = Color("ffffff")
@export var text_quantity_outline: Color = Color("2b2233")
## The item's category in the hover box.
@export var text_category: Color = Color("9e4073")
## An item's notes in the hover box: "+10 Energy".
@export var text_note: Color = Color("26802f")
## Why a chest will not take something.
@export var text_warning: Color = Color("b32626")

@export_group("Refused slots", "refused_")
## The tint on an item the open chest will never take.
@export var refused_tint: Color = Color(0.35, 0.35, 0.38, 0.28)
@export var refused_fill: Color = Color(0.1, 0.1, 0.12, 0.45)
@export var refused_border: Color = Color(0.42, 0.42, 0.45, 0.85)
## The tint on an item it will not take just now. It keeps its colour.
@export var refused_soft_tint: Color = Color(1, 1, 1, 0.6)

@export_group("Behind the window")
## The veil over the game while the bag is open.
@export var backdrop: Color = Color(0, 0, 0, 0.4)
