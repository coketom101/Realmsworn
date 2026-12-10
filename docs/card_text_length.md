# Card text length (2026-12-10)

Thomas: "champion text is getting way too large on cards". This pass measured how much text a card frame holds,
set tighter limits in `tools/card_wording.py` (rule R3) and shortened every text over them. Only `text` fields
changed: every content file is identical to main once `text` values are taken out.

## What the frame holds

`tools/card_text_fit.gd` lays out every card in a real `CardWidget` (250 x 350, the full card view; hand cards are
the same layout scaled down) and records the letter size the card settles on and how high the text panel climbs.

- A non-champion card keeps its full letter size up to about 70-80 characters.
- A champion starts shrinking its letters around 70 characters, and from about 120 the text panel climbs over the
  art (110-119: 1% of champion cards climbed, 120-129: 36%, 130-139: 52%).

## Limits

| Kind | Limit | Allowed past it |
| --- | --- | --- |
| Cards | 90 | |
| Champions and their levelled forms | 115 | hand rewrites marked `long` (dense kits), never past 180 |
| Relics, items, powers | 100 | the same |

Texts over the limit need a hand rewrite in `tools/card_wording_rewrites.json`; one that cannot get under it without
losing a part or the level-up goal carries a `"long"` reason there. LONG_OK in the script holds only texts without a
rewrite.

## Short forms (R5, automatic)

`When I attack:` -> `Attack:`, `When I block:` -> `Block:`, `When I strike:` -> `Strike:`, `When I strike the enemy
Nexus,` -> `Nexus Strike:`, `Grant me +1|+1` -> `I get +1|+1`, `for each` -> `per`, `(once per round)` -> `(once a
round)`, `Create a X in hand` -> `Create a X`. The new headers have hover explanations in `src/ui/card_text.gd` TERMS,
as do Chime, Talisman and Notebook, whose full rules moved there.

## Action keywords (R6)

A spell whose keyword names what it does (the keyword id is one of its effect ops: Unweave, Ripen, ...) keeps that
keyword's sentence. The 2026-12-06 pass had cut Cyrene's Unweave to "Draw 1."; it and Strike from the Record and
Autumn Harvest have their keyword back.

## Numbers

| | Champions: median, over 120 | Cards over 90 | Powers/relics/items over 100 |
| --- | --- | --- | --- |
| Before (main) | 101, 269 of 841 (longest 280) | 111 | 203 |
| After | 95, 58 (longest 180) | 1 (a `long` win condition) | 8 |

## Keeping it

- `tests/test_card_wording.py` fails on any text over its limit, a rewrite that drops the level-up goal or leaves a
  bare number after "Level up:", and stale allowances.
- Tools that write their own entries call `card_wording.reword` (directly or through `everywhere_pass.convert`), so
  their `--check` stays in step. Everywhere's length guard keeps its old numbers (it decides which effects convert).
- `tools/champion_buffs.py` counts a hand-rewritten text as buffed when the text it replaced had the buff.
- `tools/champions63/run_chain.sh` ends with `card_wording.py --fix` (rewrites are keyed on the words after the buffs).
