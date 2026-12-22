#!/bin/sh
# Adds new champions without rebuilding the finished ones: run_chain.sh writes every champion's files from their kits and
# so undoes what later passes changed by hand or by patch (champion_buffs reports "changed since the buff"). This builds,
# puts every other champion's files back as they are in git, then runs the shared tools, which only touch what is new.
# Usage: sh tools/champions63/add_new.sh <batch tag> [<batch tag> ...]   (e.g. dominy averil)
set -e
cd "$(dirname "$0")/../.."
python3 tools/champions63/build.py > /dev/null
keep=""
for tag in "$@"; do keep="$keep -e champions63_$tag.json"; done
git ls-files -m content | grep 'champions63_' | grep -v $keep -e '^$' | xargs -r git checkout -q --
python3 tools/subtype_tagging.py > /dev/null
python3 tools/synergy_buckets.py > /dev/null
python3 tools/support_cards_pick.py > /dev/null
python3 tools/bonus_stars_pass.py > /dev/null
python3 tools/journey_stories.py > /dev/null
python3 tools/make_items_batch2.py > /dev/null
python3 tools/uniqueness_pass.py > /dev/null
python3 tools/signature_relics.py > /dev/null
python3 tools/champion_marks.py > /dev/null
python3 tools/uncap_pass.py
python3 tools/card_wording.py --fix > /dev/null
python3 tools/champion_buffs.py
python3 tools/star_rewrite.py
python3 tools/everywhere_pass.py
python3 tools/sfx/sound_map.py
python3 tools/card_wording.py --fix > /dev/null
