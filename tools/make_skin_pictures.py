"""Draws the two placeholder pictures the skin editor's Wood look uses:

    wood_panel.png   a plank with a dark frame, used whole as a background
    slot_dimple.png  a see-through shadow and highlight, laid over a colour

Run it from anywhere:  python tools/make_skin_pictures.py
They are plain on purpose. Draw your own and choose them in the skin editor.
"""
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "addons" / "cobblebag" / "demo" / "skins"


def wood_panel() -> Image.Image:
    size = 24
    image = Image.new("RGBA", (size, size), (201, 154, 98, 255))
    rings = [(59, 36, 18, 255), (107, 68, 35, 255), (107, 68, 35, 255), (217, 176, 122, 255)]
    for depth, colour in enumerate(rings):
        for i in range(depth, size - depth):
            for x, y in ((i, depth), (i, size - 1 - depth), (depth, i), (size - 1 - depth, i)):
                image.putpixel((x, y), colour)
    # Grain: whole rows, so stretching the middle sideways keeps them lines.
    for y in (8, 13, 17):
        for x in range(len(rings), size - len(rings)):
            image.putpixel((x, y), (186, 139, 85, 255))
    return image


def slot_dimple() -> Image.Image:
    size = 16
    image = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    for i in range(1, size - 1):
        for depth, alpha in ((1, 80), (2, 40)):
            if depth <= i < size - depth:
                image.putpixel((i, depth), (0, 0, 0, alpha))
                image.putpixel((depth, i), (0, 0, 0, alpha))
        image.putpixel((i, size - 2), (255, 255, 255, 70))
        image.putpixel((size - 2, i), (255, 255, 255, 70))
    return image


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    wood_panel().save(OUT / "wood_panel.png")
    slot_dimple().save(OUT / "slot_dimple.png")
    print("wood_panel.png, slot_dimple.png")


if __name__ == "__main__":
    main()
