# Champion buffs, 2026-12-07

Thomas: "have a look at all champions and see where they can be buffed". His rule: never nerf champions or player power. Only the weaker champions get buffs, and every change is a buff.

## How the weak ones were found

- All 228 champions were simmed on main d301cf8 with `tools/balance_sweep.py` (its new `forms` flag also dumps how often each champion levels up):
  - Nightmare Ashen Road, level 30, every star, Story, weaker enemies: 4 runs each, roster 62.1%.
  - Ashen Road at level 1, no stars: 63%.
  - Ashen Road at level 15 with 3 stars: 96%. Every champion wins there, so this run says nothing about who is weak.
- The 77 lowest were simmed again with more runs (Nightmare 12 runs, fresh 10). That left 34 clearly weak champions and 13 that win often enough but level up slowly. The roster average is a first level-up in 77-79% of battles and a second in 52%.
- Champions from the older weak lists that are fine now: Celestine, Gorm, Gutterlamp, Morvath, Grizelda, Torment King. Each wins 9-11 of 12 Nightmare runs.
- Verbose sims (`-v`) show why they lose:
  - Some deck out: Sigrun, Vyrrith, Wynn, Teodric, Tessaly, Dorrit, Rhoswen, Ottilie, Nefrekka, Tokiko.
  - Others lose by round 3-4: Null, Durga, Sabine, Hulda, Ysmeine, Rin, Rev Eternus.

## Levers, in the order they were tried

1. **Cards** (`tools/champion_buffs.py`, patch list `tools/champion_buffs_list.py`), applied by id and checked in CI:
   - The 34 weak champions get +1|+1 on every form.
   - Their own starting-deck units get +1|+1. This only covers cards that are in no other champion's deck and no enemy list, so enemy decks stay under the card-curve line.
   - Level-up thresholds drop to about two thirds where the first level-up came in under 70% of battles or the second in under 50%. This also covers the 13 slow levellers. The "Level up:" text follows the new number.
2. **Stars** (`star_rewrite_*` modules and the `tools/champions63` files):
   - Effects that only touched the champion now reach the team.
   - Head starts are bigger.
   - Stars that worked against their champion are fixed: Dorrit's 6-star handed the enemy a full-Power copy of every ally each round, Vyrrith's 6-star drew the deck out, and Tessaly's and Dorrit's doubled draws decked them out.
   - Every star stays unique, and `star_audit` and `kit_audit` pass.
3. **Level rewards**: champions that deck out add 2 of one of their own units to the starting deck at level 18.

The enemy side was not changed.

## Results (same 47 champions, before -> after)

| Run | Before | After |
|---|---|---|
| Nightmare Ashen Road, max stars | 35.1% (12 runs each) | 45.2% (16 runs each) |
| Ashen Road, fresh level 1 | 38.1% (10 runs each) | 48.7% (10 runs each) |

The roster averages 62% and 63% on these two runs. Each champion's numbers below come from 10-16 runs, so a single row can be off by about ±15%.

| Champion | Nightmare wins | Fresh wins | What changed |
|---|---|---|---|
| Ada | 5/12 -> 6/16 | 1/10 -> 2/10 | forms and own deck units +1\|+1 |
| Agathe | 3/12 -> 5/16 | 3/10 -> 4/10 | forms and own deck units +1\|+1; level-ups 3->2, 8->4; stars: 1/3-star now buff all allies when a unit crosses over; 4-star also makes the strongest enemy follower Fickle every Round Start |
| Aldric | 7/12 -> 10/16 | 5/10 -> 4/10 | level-ups 8->5, 20->13 |
| Benedikt | 3/12 -> 4/16 | 5/10 -> 5/10 | forms and own deck units +1\|+1; level-ups 3->2, 7->4; stars: 1/3-star equipping gives +1\|+1 / +2\|+2; 4-star equipping also gives allies +1\|+0 |
| Brunhar | 8/12 -> 12/16 | 5/10 -> 5/10 | level-ups 3->2, 8->5 |
| Dorrit | 0/12 -> 1/16 | 3/10 -> 3/10 | forms and own deck units +1\|+1; stars: 1/3-star: a shattered Reflection buffs all allies (+1\|+0 / +1\|+1); 4-star: Reflections cast with 1 Power (no free attackers for the enemy) and shatter effects twice; 6-star also shuffles a Silvered Footman into the deck per shatter (no more deck-outs); level 18: 2 Looking Glass Lancer join the starting deck |
| Durga | 4/12 -> 4/16 | 3/10 -> 5/10 | forms and own deck units +1\|+1; level-ups 3->2, 8->5 |
| Garrow | 1/12 -> 2/16 | 4/10 -> 3/10 | forms and own deck units +1\|+1; stars: 1/3-star lone ally +2\|+2 / +3\|+3; 5-star also deals 1 to all enemies |
| Grenna | 6/12 -> 10/16 | 2/10 -> 5/10 | forms and own deck units +1\|+1; level-ups 4->3, 12->8 |
| Hadda | 6/12 -> 8/16 | 6/10 -> 7/10 | level-ups 4->3, 10->7 |
| Halvard | 11/12 -> 15/16 | 6/10 -> 6/10 | level-ups 3->2, 8->5 |
| Hask | 3/12 -> 8/16 | 2/10 -> 8/10 | forms and own deck units +1\|+1; level-ups 3->2, 8->5 |
| Hulda | 1/12 -> 2/16 | 5/10 -> 6/10 | forms and own deck units +1\|+1; level-ups 4->3, 10->7 |
| Ixa | 2/12 -> 3/16 | 6/10 -> 7/10 | forms and own deck units +1\|+1; level-ups 2->1, 5->3; stars: 4-star countdowns also give allies +0\|+1; 5-star allies +1\|+1 |
| Juno | 5/12 -> 6/16 | 3/10 -> 2/10 | forms and own deck units +1\|+1 |
| Kaiden | 6/12 -> 10/16 | 3/10 -> 5/10 | level-ups 2->1, 4->3 |
| Kessa | 3/12 -> 8/16 | 4/10 -> 9/10 | forms and own deck units +1\|+1; level-ups 4->3, 12->8; stars: 1/3-star +1\|+1 / +2\|+2; 5-star: an Ephemeral death gives allies +1\|+0 |
| Mirabel | 9/12 -> 14/16 | 5/10 -> 5/10 | level-ups 4->3, 12->8 |
| Moxie | 4/12 -> 8/16 | 3/10 -> 5/10 | forms and own deck units +1\|+1 |
| Nefrekka | 1/12 -> 7/16 | 8/10 -> 9/10 | forms and own deck units +1\|+1; stars: 1/3-star bigger (+2\|+1 / +2\|+3 and Tough); 4-star also gives allies +1\|+0; 6-star works for any ally that refuses death; level 18: 2 Royal Guard Mummy join the starting deck |
| Null | 2/12 -> 7/16 | 2/10 -> 3/10 | forms and own deck units +1\|+1; stars: 3-star also gives all allies +1\|+0 each Round Start |
| Odile | 3/12 -> 4/16 | 4/10 -> 5/10 | forms and own deck units +1\|+1; level-ups 3->2, 8->5 |
| Orvanne | 2/12 -> 7/16 | 3/10 -> 6/10 | forms and own deck units +1\|+1; level-ups 4->3, 9->6 |
| Ottavia | 6/12 -> 7/16 | 2/10 -> 3/10 | forms and own deck units +1\|+1 |
| Ottilie | 1/12 -> 5/16 | 1/10 -> 1/10 | forms and own deck units +1\|+1; stars: 1/3-star Ephemeral allies +2\|+1 / +3\|+2; 5-star: a dying Phantom also gives allies +1\|+0; level 18: 2 Spirit Medium join the starting deck |
| Ozzie | 11/12 -> 13/16 | 2/10 -> 2/10 | level-ups 6->4, 15->8 |
| Pike | 4/12 -> 6/16 | 4/10 -> 4/10 | forms and own deck units +1\|+1; level-ups 2->1, 5->3; stars: 3-star Horror +3\|+3; 5-star: a dying Construct gives allies +1\|+0 |
| Pip And Cinder | 6/12 -> 8/16 | 5/10 -> 5/10 | level-ups 3->2, 7->5 |
| Rangva | 8/12 -> 10/16 | 6/10 -> 7/10 | level-ups 5->3, 12->8 |
| Rev Eternus | 5/12 -> 8/16 | 2/10 -> 5/10 | own deck units +1\|+1; stars: 1/3-star Awakening 2 / 4 every Round Start |
| Rhoswen | 5/12 -> 6/16 | 4/10 -> 4/10 | level-ups 3->2, 7->5 |
| Rin | 3/12 -> 6/16 | 5/10 -> 7/10 | forms and own deck units +1\|+1 |
| Sabine | 2/12 -> 6/16 | 3/10 -> 4/10 | forms and own deck units +1\|+1; stars: 1/3-star: the real unit gets +1\|+1 / +2\|+2 when its Mask shatters; 4-star adds a Mask of the weakest ally every Round Start |
| Sigrun | 0/12 -> 2/16 | 3/10 -> 4/10 | forms and own deck units +1\|+1; stars: 4-star: a unit on top gives allies +1\|+0; level 18: 2 Mirror Lake Guard join the starting deck |
| Sorvane | 9/12 -> 13/16 | 7/10 -> 6/10 | level-ups 5->3, 12->8 |
| Teodric | 0/12 -> 7/16 | 5/10 -> 6/10 | forms and own deck units +1\|+1; stars: level 1 form grows +1\|+1 per spell (was +0\|+1); 1-star: your spells give the weakest ally +1\|+1; 3-star: your spells give allies +1\|+0; 4-star: enemy spells give allies +1\|+1; level 18: 2 Gatekeeper Monk join the starting deck |
| Tessaly | 2/12 -> 5/16 | 2/10 -> 2/10 | forms and own deck units +1\|+1; level-ups 2->1, 5->3; stars: 1/3-star: a Knot also gives allies +1\|+0 this round / +1\|+1; 6-star shuffles a Netmender into the deck per Knot (no more deck-outs); level 18: 2 Anchor Line join the starting deck |
| Tilda | 8/12 -> 12/16 | 2/10 -> 2/10 | level-ups 4->3, 12->8 |
| Tokiko | 2/12 -> 3/16 | 5/10 -> 6/10 | forms and own deck units +1\|+1; level-ups 3->2, 6->4; stars: 4-star also gives allies +1\|+0; 5-star: a dying Student gives allies +1\|+0; 6-star allies +1\|+1; level 18: 2 Loop Knight join the starting deck |
| Tomoe | 4/12 -> 7/16 | 1/10 -> 5/10 | forms and own deck units +1\|+1 |
| Ulshen | 3/12 -> 6/16 | 5/10 -> 5/10 | forms and own deck units +1\|+1 |
| Vyrrith | 3/12 -> 10/16 | 5/10 -> 3/10 | forms and own deck units +1\|+1; stars: 1/3-star any drake +1\|+1 / +2\|+2; 6-star summons a Shedding Drake once the deck is low (no more deck-outs); level 18: 2 Moult Elder join the starting deck |
| Wenna | 3/12 -> 7/16 | 4/10 -> 7/10 | forms and own deck units +1\|+1; level-ups 3->2 |
| Wynn | 5/12 -> 9/16 | 1/10 -> 3/10 | forms and own deck units +1\|+1; stars: 3-star buff reaches all allies; level 18: 2 High Roller join the starting deck |
| Ysmeine | 4/12 -> 9/16 | 4/10 -> 8/10 | forms and own deck units +1\|+1 |
| Ysolde | 7/12 -> 11/16 | 3/10 -> 3/10 | level-ups 2->1, 4->3 |
| Ysra | 2/12 -> 3/16 | 7/10 -> 8/10 | forms and own deck units +1\|+1; level-ups 5->3, 12->8 |

## Reworks of the five weakest (second PR, same day)

Thomas asked for Dorrit, Garrow, Ottilie, Sigrun and Tessaly to be reworked so that their plans work. Battle traces (a per-round print of both boards, Nexus and deck size) showed why each one lost:

| Champion | Why the plan failed | Rework | Nightmare (16 runs) | Fresh (10 runs) |
|---|---|---|---|---|
| Dorrit | Reflections were real units on the enemy's side. They took the enemy's Nightmare buffs and attacked her: 4 or 5 of them by round 2. | Reflections are glass. They can't attack or block, and they shatter at Round End, so every Reflection pays out. Level 3 reflects both her weakest and strongest ally. The 4-star now also deals 1 to the strongest enemy on each shatter (1-Power Reflections are no longer needed). | 1 -> 10 | 3 -> 4 |
| Garrow | A lone giant gets swarmed. The bots rarely attack with their only unit, so his "when I attack" payoffs never fired. | Avalanche: while he is alone, Round Start deals 1 (level 1) or 2 (levels 2 and 3) to all enemies, and at level 3 also 2 to the enemy Nexus. The 5-star moves from "when your only ally attacks" to Round End. | 2 -> 5 | 3 -> 4 |
| Ottilie | Seances need dead allies, so she had nothing until the board traded. In stalls she drew out her deck. | If no ally has died yet, a Seance calls Weeping Wisps instead. At level 2 an Ephemeral ally's death deals 1 to the enemy Nexus (2 at level 3), so ghosts close out games. | 5 -> 8 | 1 -> 5 |
| Sigrun | She stalled against growing walls and decked out, often after she had died. | With 5 or fewer cards left, Round Start shuffles 3 Glimpses into the deck (her forms), and her Mirror Lake Guards shuffle 2 more. A spell on top now deals 2 (level 2) or 3 (level 3) to the strongest enemy and Frostbites it. | 2 -> 6 | 4 -> 5 |
| Tessaly | Her cheap Knot units died at once, and her draws decked her in stalls. | A Knot's unit gets Tough at every level (and +1\|+1 at level 2). A Knot also deals 1 (level 2) or 2 (level 3) to the enemy Nexus. | 5 -> 6 | 2 -> 4 |

The base:reflection card (Immobile, shatters at Round End) and the Reflect keyword text changed with Dorrit. Only Dorrit's kit uses Reflect.

## Still weak (before the reworks)

- **Dorrit**: Her Reflections put units on the enemy's board. At Nightmare the enemy uses them to block and attack instead of killing them.
- **Garrow**: His plan is a single ally, and at Nightmare that one ally gets swarmed.
- **Ottilie, Sigrun, Tessaly**: Still under 35% overall.

All five were buffed, but each would need a mechanic change, not bigger numbers. That is a design question for Thomas.

## Notes

- Card changes are not gated by a rules version. A battle left half way may replay a little differently.
- Signature relics are not part of these sims, because `simulate_adventure.gd` leaves relic slots empty.
- While building this, a stat patch took Rev Eternus to 100|100. The card limit is 99, so the pack loader would have dropped him. That patch was removed: he stays at 99|99 and gets star buffs only.
