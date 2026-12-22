"""Living battlefields (assets/battlefields/battlefields.json): well-formed patterns, known regions, a picture per kind."""
import json
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
ROWS = json.loads((ROOT / "assets/battlefields/battlefields.json").read_text(encoding="utf-8"))["battlefields"]


def test_rows_are_three_lanes_and_never_all_bare():
    for b in ROWS:
        assert b["rows"], b["id"]
        for row in b["rows"]:
            assert len(row) == 3 and set(row) <= set(".fiw"), (b["id"], row)
        assert set("".join(b["rows"])) != {"."}, b["id"]
        assert 0 <= b.get("loop", 0) < len(b["rows"]), b["id"]


def test_ids_and_names_are_unique():
    assert len({b["id"] for b in ROWS}) == len({b["name"] for b in ROWS}) == len(ROWS)


def test_regions_exist():
    crests = json.loads((ROOT / "assets/region_icons/regions.json").read_text(encoding="utf-8"))["regions"]
    for b in ROWS:
        for region in b["regions"]:
            assert region in crests, (b["id"], region)
    assert any(not b["regions"] for b in ROWS), "roads of any region need some to roll"


def test_every_ground_has_its_picture():
    for kind in ("fire", "ice", "flood"):
        assert (ROOT / f"assets/battlefields/{kind}.webp").exists(), kind
