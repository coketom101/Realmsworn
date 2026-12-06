"""Regional pictures (tools/art/region_art.py): four per region, all shipped, prompts free of names."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools", "art"))
import region_art  # noqa: E402


def test_every_region_has_its_four_pictures():
    assert region_art.missing() == []


def test_four_rows_per_region_and_slugs_match_the_game():
    rows = region_art.rows()
    assert len(rows) == 4 * len(region_art.REGIONS)
    assert region_art.slug("The Moonward Isles") == "moonward_isles"
    assert region_art.slug("Order of the Eternal Light") == "order_of_the_eternal_light"


def test_prompts_name_no_game_or_franchise():
    for r in region_art.rows():
        low = r["prompt"].lower()
        for word in ("runeterra", "legends of", "riot", "path of champions"):
            assert word not in low
