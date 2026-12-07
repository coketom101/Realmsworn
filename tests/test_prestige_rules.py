"""Economy "prestige" block (src/progression/prestige.gd DEFAULT_RULES) is checked by the content validator."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
import validate_content as vc  # noqa: E402


def test_good_prestige_rules_pass():
    eco = [{"id": "e", "prestige": {"scale": [1, 2, 3, 4, 6], "fires": [1, 1, 2, 2, 3], "shop_discount_step": 10}}]
    assert not [e for e in vc.validate_economy_extras(eco) if "prestige" in e]


def test_bad_prestige_rules_fail():
    eco = [{"id": "e", "prestige": {"scale": [1, 2], "fires": [1, 1, 2, 2, "x"], "colour": 3, "shop_discount_max": 500}}]
    errs = [e for e in vc.validate_economy_extras(eco) if "prestige" in e]
    assert len(errs) == 4, errs
