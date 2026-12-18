# Champion playstyle swaps (2026-12-18)

Thomas: "Yep do the swap", after the playstyle check (thread "Check our champions cover LoR playstyles"): of 61 broad
playstyles, 50 were covered, 8 only in part and 3 by none of our champions. Ten champions that shared their plan with
another champion (judged by card text) now play one of the missing or thin styles. Broad playstyles only: every
mechanic, name and word is our own. Patches: tools/champion_swaps_list.py (applied by tools/champion_buffs.py with the
identity reworks; old values stamped in tools/champion_identity_before.json).

| Champion | Shared its plan with | New style |
|---|---|---|
| Tamsin (Saltspire) | Saphiri (spell pings the Nexus) | Backlash: every 3 non-combat damage on the enemy Nexus (2 at her last form) deals 1 to all enemies |
| Vesna (Cinderholt) | Skarn (discard pings) | Ash Ledger deals 1 more per Ledger cast this adventure (up to +4); a discarded Ledger counts too |
| Nerra (Saltspire) | Tavi's first form | The Haul: after an ally strikes the enemy Nexus, allies summoned later that round get +1/+0, +1/+1, +2/+1 |
| Orla (Iron Dominion) | Hessa (equipment growth) | The Weapon Rack: Round Start arms your strongest ally with the next of Iron Edge, Hearthsteel Hammer, Oathbound Plate |
| Hrodna (Crimson Reach) | the shared "attackers +1/+0" plan | Finisher: +1/+0 per 4 damage on the enemy Nexus; her last form Rallies while it is at half or less |
| Dagny (Thornwild) | Hask and Hallam (attack: allies +1/+0) | Outriders: Round Start brings Ephemeral Steppe Outriders; her Attack gives Ephemeral allies +1/+1 more |
| Lyss (The Void War) | other token makers | The double: Attack sends a Phantom Decoy with her Power into the attack (2 at her last form) |
| Vorath (The Void War) | other growers | Keeps the helpful keywords and stacks of what he kills (strikes and devours) |
| Abaket (Gilded Necropolis) | Tibbet (tokens + team buff) | Underdogs: attackers with less Power than the strongest enemy get +2/+2 (+3/+1, then +3/+2) |
| Koharu (Hikari Academy) | other Tempo champions; a blank first form | Dusk: units summoned after your first card each round get +1/+0 (+1/+1 later); Ilse keeps the first card |

Every level-up counter, keyword and token stays and nothing was taken away: each form only gains (Power Fantasy rule).

Engine words: trigger `enemy_nexus_damaged`; `nexus_damaged` carries `noncombat`; op `inherit` takes `helpful`;
`on_kill` and a won `duel` carry the loser's keywords; `equip_from_hand` takes `pick: "newest"` (new param kind
`equip_pick`). See EFFECT_ENGINE.md "Playstyle swaps".

## Sims

`tools/balance_sweep.py ... power=story enemy=weaker forms only=<the ten>`, main 41e8a7e4 against this branch (same
seeds). Columns: runs won; for Nightmare also battles with a second level-up out of battles played.

| Champion | Nightmare Ashen Road, level 30, all stars, 12 runs | 2nd level-ups | Fresh Ashen Road, level 1, 12 runs |
|---|---|---|---|
| Tamsin | 2 -> 4 | 85/102 -> 99/119 | 9 -> 10 |
| Vesna | 11 -> 11 | 117/136 -> 114/131 | 12 -> 12 |
| Nerra | 9 -> 9 | 124/132 -> 128/135 | 9 -> 9 |
| Orla | 4 -> 7 | 73/113 -> 110/142 | 36 runs: 27 -> 30 |
| Hrodna | 2 -> 2 | 34/92 -> 37/94 | 6 -> 6 |
| Dagny | 9 -> 9 | 89/131 -> 100/140 | 36 runs: 30 -> 29 |
| Lyss | 6 -> 7 | 129/138 -> 117/137 | 7 -> 11 |
| Vorath | 5 -> 6 | 47/136 -> 62/152 | 8 -> 11 |
| Abaket | 6 -> 6 (36 runs: 12 -> 12) | 74/123 -> 59/112 | 36 runs: 36 -> 34 |
| Koharu | 4 -> 5 | 13/101 -> 13/104 | 7 -> 7 |
| **All ten** | **58 -> 66 of 120** | | 92 -> 95 of 120 (12 runs) |

- Abaket's first underdog rule (3 or less Power) almost never fired at Story power, where units come down bigger; it
  now compares with the strongest enemy and fires all game.
- Orla's first rack put the weapon in hand (Fleeting at level 1); the AI often held it (fresh 27 -> 25 of 36). The
  rack now arms the strongest ally at once (a worn weapon goes back to hand): 30 of 36.
- Dagny and Abaket at level 1 are a win or two lower in 36 (Abaket wins all 36 on main). Swapping in the branch's
  enemy decks on main changes nothing for them, so it is the usual swing of a moved random stream, not the decks.
- Hrodna and Koharu stay the weakest of the ten, as on main; a separate buff round can lift them.
- card_power_pass.py gave Vesna's foe deck (Nightmare Ashen Road boss) a weaker copy: Ash Ledger now rates 1.75 on
  the card curve, and it re-picked Nerra's and Kael's foe copies.
