"""Painted pet sheets (tools/art/pet_sprites.py): every Epic and Legendary pet and Posy has a prompt and a cut
4 x 2 sheet in art/pets, and no sheet belongs to nothing."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools", "art"))
import pet_sprites  # noqa: E402


def test_every_painted_pet_has_a_sheet():
    assert pet_sprites.check() == []


def test_sheets_are_four_by_two():
    from PIL import Image
    for sid in pet_sprites.SHEETS:
        im = Image.open(os.path.join(pet_sprites.OUT, sid + ".webp"))
        assert im.size == (pet_sprites.CELL * pet_sprites.COLS, pet_sprites.CELL * pet_sprites.ROWS), sid
        assert im.mode == "RGBA", sid


def test_prompts_name_no_franchise():
    for sid in pet_sprites.SHEETS:
        text = pet_sprites.prompt(sid).lower()
        for word in ("pokemon", "disney", "sanrio", "studio", "league", "riot", "artstation", "in the style of"):
            assert word not in text, (sid, word)
