"""The living adventure map's pictures (tools/art/map_land.py): every region with paintings has its land, ground and things."""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools" / "art"))
sys.path.insert(0, str(ROOT / "tools" / "android"))

import map_land  # noqa: E402
import stage_project  # noqa: E402


def test_every_region_has_its_land():
    assert map_land.check() == []


def test_every_land_can_furnish_a_road():
    """Each land has what the map asks for by kind: one fortress, and something for shops, battles and the space between."""
    for slug, row in json.loads(map_land.TABLE.read_text()).items():
        kinds = {t["k"] for t in row["things"]}
        assert "fort" in kinds, slug
        assert kinds & {"home", "gate", "ruin"}, slug
        assert kinds & {"tree", "stone", "banner", "lamp", "ruin", "shrine", "gate"}, slug


def test_the_pictures_stay_small():
    size = sum(p.stat().st_size for p in map_land.OUT.glob("*.webp"))
    assert size < 8_000_000   # phones load them from the art pack, which has to stay under 100 MB
    assert stage_project.MOBILE_WIDTH["map_land"] <= 2048
