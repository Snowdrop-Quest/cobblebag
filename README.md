# Cobblebag

A drop-in inventory for Godot 4: a hotbar, a bag, chests, stacking, a trash slot with undo, hover boxes, and
save and load. It was built for [Cobblespoons](https://cobblespoons.snowdrop.quest), a cosy game about a stray
kitten, and it is free for anyone to put in their own game.

![A chest open above the bag](docs/chest.png)

## What you get

- **A bag** of 36 slots in three rows. The first row is the hotbar, always on screen. `E` opens the rest.
- **Stacking.** 99 to a slot, or a limit of its own per item (a sword that does not stack, potions in fives).
- **Chests.** Any number, any size. The chest shows on top and the bag underneath.
- **Carrying.** Click a stack to pick it up, click again to put it down, in the bag or across to a chest.
- **Picky chests.** A chest can say what it takes. What it will never take is greyed out; what it will not take
  just now stays in colour and says why.
- **A trash slot** that gives back the last thing you threw away.
- **Hover boxes** with the item's name, kind, description and your own notes.
- **Skins.** Every colour, border, size and picture is one file, made in a skin editor with a live preview.
- **Save and load** as plain dictionaries you can put in any save file.

| click | what it does |
|---|---|
| left click | take the whole stack, or put the held stack down |
| right click | take one, or put one down |
| shift + right click | take half |
| shift + left click | send the stack to the chest (with no chest open: to another row) |
| ctrl + left click | send one item to the chest |

| key | what it does |
|---|---|
| `E` | open and close the bag |
| `Tab` | turn the rows, so the next row becomes the hotbar |
| `1` to `9`, `0`, `-`, `=` and the mouse wheel | choose the selected slot |
| `Esc` | close |

## Try it first

1. Your project needs a folder called `addons`. If it has none, make one: in Godot's FileSystem dock, right-click
   `res://` and choose **New Folder**.
2. Copy the `cobblebag` folder (it is inside `addons` in the download) into your project's `addons` folder. It
   must end up as `res://addons/cobblebag`. Anywhere else and Godot will not find it.
3. In Godot, open **Project > Project Settings > Plugins** and tick **Cobblebag**. If the list is empty, the
   folder is in the wrong place: see step 2.
4. Open `addons/cobblebag/demo/demo.tscn` and press **F6** (Run Current Scene).

The demo has a chest, a picky box that takes only food, and Save and Load buttons. All of its code is one short
file, `addons/cobblebag/demo/demo.gd`.

There is a second demo to walk about in, `addons/cobblebag/demo/world/world.tscn`: a stick figure, things on the
ground to pick up, and two chests to walk up to and open with a right click or Space. It shows how to join the bag to a world,
and its three small scripts are written to be copied:

![A stick figure beside a blue chest, with apples, coins, a key and a fish lying on the grass](docs/world.png)

| file in `demo/world/` | what it shows |
|---|---|
| `pickup.gd` | a thing on the ground that goes in the bag when walked over, and stays if the bag is full |
| `world_chest.gd` | a chest you walk up to: it opens its `BagChest`, and its lid, on a right click or Space |
| `stickman.gd` | a player who holds the selected item in their hand |
| `world.gd` | dropping: a stack dragged out of the bag becomes a pickup again |

Each demo has a button that takes you to the other, and to the skin editor.

Or download this whole repository and open it as a Godot project: it runs the walk-about demo.

## Put it in your game

**1. Say what your items are.** Copy `addons/cobblebag/demo/items.json` somewhere in your project and change it.
One entry per item:

```json
"apple": {
	"name": "Apple",
	"description": "Crisp and a little sour.",
	"category": "food",
	"icon": "items.png",
	"region": [0, 0, 16, 16],
	"max_stack": 20,
	"notes": ["+10 Energy"]
}
```

Only `name` is needed. `icon` is a picture, looked for beside the JSON file unless it starts with `res://`.
`region` picks one cell out of a sheet of icons (left, top, width, height); leave it out to use the whole
picture. Anything else you add (a price, a damage number) is kept, and you read it back with
`Cobblebag.get_item("apple").data.get("price")`.

Then open **Project > Project Settings > General > Cobblebag** and choose your file as **Items File**.

**2. Put the screen in.** Open your main scene and instance `addons/cobblebag/ui/bag_hud.tscn` into it (drag it
into the Scene dock). That is the hotbar, the bag, the chest screen and the trash slot.

**3. Use it from your code.** Switching the add-on on gave you `Cobblebag`, which you can call from anywhere:

```gdscript
Cobblebag.add_item("apple", 3)      # false if the bag was full and none fitted
Cobblebag.remove_item("apple", 1)
Cobblebag.get_count("apple")        # how many the bag holds

var slot = Cobblebag.get_selected() # null, or {"id": "apple", "qty": 3}
if slot != null and slot["id"] == "apple":
	Cobblebag.take_one_selected()   # eat it
```

## Chests

Add a plain **Node** as a child of your chest (or fridge, or shop shelf), and attach
`addons/cobblebag/bag_chest.gd` to it. In the Inspector give it a **Title**, a **Slot Count** and, if you like,
**Starting Items** (item id to how many). When the player uses the chest, open it:

```gdscript
$Chest.open()
```

To make a chest picky, give its store two small functions. The first says how many of an item it will take. The
second says why not, when there is something worth saying:

```gdscript
func _ready() -> void:
	$Fridge.store.accept_rule = func(store: BagStore, item_id: String, amount: int) -> int:
		return amount if Cobblebag.get_item(item_id).category == "food" else 0
	$Fridge.store.refusal_reason = func(store: BagStore, item_id: String) -> String:
		return ""
```

An item that is refused with a reason is shown as "not right now": it keeps its colour and the reason shows in
the window. An item refused with no reason (`""`) is greyed out. Both functions are called many times a second
to draw the screen, so they must only answer, never change anything. To do something when an item really goes
in, set `store.on_accepted`.

## The look: skins and the skin editor

How the bag looks is one file, a **skin**: every colour, border, size and picture. Your game has one.

![The skin editor: the values on the left, the real bag on the right, in a wooden look](docs/skin_editor.png)

To make one, run `addons/cobblebag/demo/skins/skin_editor.tscn` (F6). The values are on the left. On the right
is the real bag, not a drawing of it, so you can click in it and carry things while you change it.

1. Start from **Cream**, **Night** or **Wood**, then change what you like.
2. Press **Save...** and save it in your project, for example as `cobblebag_skin.tres`.
3. In your own scene, select the BagHud node and drag that file onto **Skin** in the Inspector.

**Walk about with it** takes the look you are editing into the walk-about demo.

Each area (the window, the frame round a grid, a slot) is a colour with a border. It can also have a picture,
used in one of two ways:

| picture mode | what you get |
|---|---|
| Over the colour | the colour and its border, with the picture drawn on top. For a see-through shadow, a pattern, a scratch |
| As the whole background | the picture alone, in place of the colour and border. For a frame you drew yourself |

Either way the picture stretches to fit, and **Picture edge** is how many of its pixels on each side are kept
unstretched, so a drawn frame keeps its corners.

A skin is an ordinary Godot resource, so you can also change one in the Inspector, or from code:

```gdscript
Cobblebag.skin.slot_size = 48
Cobblebag.skin.emit_changed()   # this is what makes the bag redraw
```

Run the skin editor from Godot. Saving writes into your project, which a finished, exported game cannot do.

## Save and load

```gdscript
var data := {
	"bag": Cobblebag.save_data(),
	"chest": $Chest.save_data(),
}
# ... write `data` into your own save file with JSON.stringify(), and later:
Cobblebag.load_data(data["bag"])
$Chest.load_data(data["chest"])
```

`Cobblebag.reset()` empties the bag for a new game. An item in a save that no longer exists in your items file
is dropped with a warning instead of breaking the game.

## Things you may want to change

| to change | do this |
|---|---|
| the size of the bag | `Cobblebag.configure(24, 8, 50)`: slots, slots in a row, most in a stack. Call it once at the start; it empties the bag |
| the colours, borders, sizes and pictures | make a skin: see "The look" above |
| the keys | add an action with the same name in **Project Settings > Input Map**: `cobblebag_toggle`, `cobblebag_rotate`, `cobblebag_slot_1` to `cobblebag_slot_12` |
| pausing while the bag is open | untick **Pause When Open** on the BagHud node |
| the wheel's direction, the trash slot | **Scroll Direction** and **Show Trash** on the BagHud node |
| dropping an item into the world | connect the BagHud's `dropped_outside(item_id, qty)` signal: it fires when the player clicks outside the window while holding a stack |

Signals on `Cobblebag` you can connect to: `bag_changed`, `selection_changed(index)`, `held_changed`,
`trash_changed`, `transfer_refused(message)`.

## What is in the folder

| file | what it is |
|---|---|
| `cobblebag.gd` | the `Cobblebag` autoload: the player's bag, the stack on the cursor, the trash |
| `bag_store.gd` | `BagStore`: a set of slots and the stacking rules. The bag and every chest are one of these |
| `bag_item.gd` | `BagItem`: one kind of item, read from your JSON |
| `bag_chest.gd` | `BagChest`: the node you add to make something a chest |
| `bag_skin.gd` | `BagSkin`: the look, as a file you can save and swap |
| `bag_style.gd` | `BagStyle`: turns the skin into the boxes and labels the screen is made of |
| `ui/` | the screen: `bag_hud.tscn` and the slot, grid, hover box, cursor and trash it is made of |
| `demo/` | the two demos and the skin editor, their eight items and the placeholder pictures |

Cobblebag is the bag. Picking things up is not built in, because every game does it its own way, but the
walk-about demo does it in one short script you can take. There is no crafting and no shop; those are yours to
build on it.

## Which Godot

Made and tested with Godot 4.7. It uses nothing from another add-on. Older 4.x versions have not been tried.

`tests/run_tests.tscn` plays the demo through real key and mouse events and checks the results:

```
godot --headless --path . res://tests/run_tests.tscn
```

## Licence

The [Cobblebag License](LICENSE): the MIT licence, with one rule added. In plain words:

- Use it in your game or any other project, including ones you sell.
- Change it however you like, and pass it on.
- Do not sell Cobblebag by itself, changed or not.

You do not have to ask and you do not have to credit us in your game. Keep the licence with the code when you pass the
code on: there is a copy inside the add-on's folder, `LICENSE.txt`, so it travels with it.

The placeholder icons in `demo/` and `ui/` come under the same licence. They are plain on purpose: swap in your
own.

If you would like to credit it anyway, thank you: *Cobblebag by Lady Snowdrop, with Claude (Snowdrop Quest)*.
