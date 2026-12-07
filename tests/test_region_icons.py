"""Region crests (tools/art/region_icons.py): every region a champion names has a code crest and a painted crest,
regions.json matches the script, and the prompts name no other game."""
import json
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools", "art"))
import region_icons as R  # noqa: E402


def test_every_region_in_use_has_both_crests():
    assert R.missing() == []


def test_regions_json_matches_the_script():
    data = json.loads((R.OUT / "regions.json").read_text(encoding="utf-8"))
    assert set(data["regions"]) == set(R.REGIONS)
    for name, (colour, _body) in R.REGIONS.items():
        assert data["regions"][name] == {"icon": R.slug(name), "colour": colour}
    assert R.slug("The Moonward Isles") == "moonward_isles"


def test_every_region_has_a_painting_prompt_free_of_other_games():
    assert set(R.PAINT) == set(R.REGIONS)
    for row in R.paint_rows():
        low = row["prompt"].lower()
        for word in ("runeterra", "legends of", "riot", "path of champions", "demacia", "noxus", "freljord", "ionia"):
            assert word not in low


def test_each_region_has_its_own_glyph_and_colour():
    bodies = [b for (_c, b) in R.REGIONS.values()]
    assert len(set(bodies)) == len(bodies)
    colours = [c.lower() for (c, _b) in R.REGIONS.values()]
    assert len(set(colours)) == len(colours)
