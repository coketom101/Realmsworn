#!/bin/sh
# Rebuilds the 63 new champions' content and runs every shared tool that edits it, in order (see core.py).
set -e
cd "$(dirname "$0")/../.."
python3 tools/champions63/build.py
python3 tools/subtype_tagging.py > /dev/null
python3 tools/synergy_buckets.py
python3 tools/support_cards_pick.py
python3 tools/bonus_stars_pass.py > /dev/null
python3 tools/journey_stories.py > /dev/null
python3 tools/make_items_batch2.py > /dev/null
python3 tools/uniqueness_pass.py > /dev/null
python3 tools/signature_relics.py
python3 tools/champion_marks.py > /dev/null
python3 tools/uncap_pass.py
python3 tools/card_wording.py --fix > /dev/null
python3 tools/champion_buffs.py
python3 tools/star_rewrite.py
python3 tools/everywhere_pass.py
python3 tools/sfx/sound_map.py
# the hand-shortened texts are keyed on the words after the buffs and Everywhere (tools/card_wording_rewrites.json)
python3 tools/card_wording.py --fix > /dev/null
