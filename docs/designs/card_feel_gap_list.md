# Card feel: weight, depth and life (running gap list)

Thomas (2026-12-07): research both games again and work on animations, game feel, 3D cards, card draw and how
cards feel to play, "like each card has a weight to it when playing high mana cards"; then take any other ideas
from both games and polish them. Everything below is matched by observation only: no code, assets, sounds or text
from either game.

## What was observed

astralab.win (Play local, Playwright, 2026-12-07; captures in /mnt/project-files/research/astralab/card-feel/):
- Hand: hovered card lifts and grows (0.24 s, 1.12 -> 1.45); the picture inside the frame is drawn about 1.35x and
  slides a little with the pointer (parallax). No 3D tilt on hand cards.
- Drag: the dragged card is 1.12x, leans as it moves, and the slot it left greys out (saturate 0.4).
- Play: the card flies from the drop point to its slot in 0.26 s, starting with its leftover lean and size,
  then a 0.52 s dust ring. **The same for every cost** (a 3-mana and a 5-mana unit land identically).
- Spells: the played spell's ghost swells 1 -> 1.35 -> 1.8 while brightening and blurring away (0.65 s).
- Deck pile: real 3D (tilted 50 degrees, stacked layers), floating and bobbing. Level-up: a 3D flip with a drop shadow.

Path of Champions (how it plays, not measured): cards feel lifted off the table with shadows, held cards swing as
they are dragged, expensive units hit the board much harder than cheap ones, champions arrive with a flourish.

## Built (branch claude/project-thread-wgwk03)

| Gap | Status | Where |
| --- | --- | --- |
| Every unit lands the same whatever it costs | Done: 4 weights by cost (0-2 light, 3-4 medium, 5-6 heavy, 7+ colossal; champions at least heavy). Rise, hang (table darkens), sudden drop, squash, screen shake, hit-stop, stone chips, shockwave along the row, neighbours jolt, gold rays for champions, white flash for colossal | src/ui/card_weight.gd, BattleFx "summon" step `weight` |
| Landing sounds the same | Done: land_0..land_3 code-made thuds at the impact, deeper and longer with weight | Sound.EXTRA_NAMES, Juice.sound_times |
| Cards feel flat | Done: soft shadows that move further and soften with height (landing, lifted hand card, dragged card) | CardWeight.Shadow |
| Lifted hand card is a flat picture | Done: leans towards the pointer, looks narrower as it turns, picture slides inside the frame, foil follows the pointer | CardWidget._tilt_* |
| Dragged card is stiff | Done: swings the way it is pulled and settles when the pointer stops; picked up at 1.06x with a high shadow | aim_layer.gd _swing |
| Big spells look like small ones | Done: 5+ mana spells swell bigger and darken the table; 7+ also boom, ring of light and a shake | CardWeight.heavy_cast |
| Big hitters strike like small ones | Done: Power 6+ attackers swell and drive in harder, the table jolts as the blow lands | BattleFx._lunge power, HEAVY_BLOW |
| Enemy colossal cards appear like small ones | Done: heavy/colossal enemy plays are held up longer in the middle (REVEAL_HANG), swell, the table darkens; colossal ones land the reveal with a shockwave, quake and thud | BattleFx._show_reveal, reveal_lead |
| Drag source leaves no trace | Done: a greyed place stays in the hand where the card was until it is let go | aim_layer.gd HandGap |
| Drawing a champion is like any draw | Done: champions and legendary cards flare gold (burst + rays behind them) as they land in the hand; the deck tips as its top card leaves | BattleFx._draw_flare, _deal_kick |
| Resting units are frozen | Done: back-row units breathe (clock-driven scale, heavier slower and deeper; frame times unchanged) | CardWeight.breathe |
| Cast spells just fade | Done (batch 3): after it has been seen, the spell's card swells 1 -> 1.35 -> 1.8 and brightens away in 0.65 s (astralab's release) | BattleFx._release, RELEASE |
| Taking a reward is a page change | Done (batch 3): the chosen card or medallion lifts off the page and flies to the next page's DECK & POWERS button | RewardFeel.take_away/fly_home |
| Only hand cards feel 3D | Done (batch 3): big cards on reward, library and choice screens grow from their middle with picture parallax, foil following the pointer and a shadow | CardWidget._hover (TILT_MIN_W) |
| Every unit dies the same whatever it cost | Done (batch 4): heavy and colossal units (and champions) flare, shudder as they crack, then slump over the edge nearest their owner and crash in dust, stone chips and a thud a tier lighter than their landing; colossal ones shake the table and send a shockwave along the row. Overkilled units are still thrown; recalls, captures and obliterations keep their own exits | CardWeight.collapse, BattleFx._collapses |
| Drawn cards fly flat | Done (batch 4): a soft shadow follows the drawn card through the air, furthest below it at the top of the arc | BattleFx._draw_in |
| A levelling champion turns on the spot | Done (batch 4): a shadow opens under it as it lifts and turns with it, and a gold ring of force runs along the row as it settles back | BattleFx._flip_lift |
| Level-up rays appeared before their moment | Fixed (set_parallel right after tween_interval) | BattleFx._rays |

| Every card drags the same whatever it costs | Done (2026-12-10): cheap cards stay under the pointer; dear ones are heaved up (sag, then lift), trail the pointer, swing wider and settle slower, are held lower (closer, darker shadow), drop back into the hand without a bounce and with a thud; pick-up sounds by weight | CardWeight.HOLD, aim_layer._swing, heft_0..3 |
| Hand hover rise is the same for every card | Done (2026-12-10): 0.22 s for cheap cards to 0.30 s for colossal ones; a dear card's lifted shadow is closer and darker | CardWidget.hand_hover_time |
| A held card jolts when the hand sinks under it | Fixed (2026-12-10): a card held off the hand is top_level during the drag | aim_layer._lift_out/_lift_in |

## Still open

- Nothing felt on a real phone yet (the tilt needs a hold on touch; the shadows are drawn, not shaders).
- Waiting on Thomas's view of the clips before tuning numbers further.
