# Champion identity pass (2026-12-11)

Thomas: "make sure every aspect of the game feels fresh and unique to play with all champions", "revisit everyone's kit
and evaluate if it needs a rework of their play style or changes to their starting deck", "check all the champions that
are redundant and are basically the same champion and change them up, like make them focus on tribal or have a
different win con such as spell burn".

## How the roster was checked

`python tools/kit_review.py` reads every champion (287 on main ceed189f) the way tools/kit_audit.py does and builds:

- the **plan**: the counters, tokens, keywords, subtypes and triggers its own cards name (kit_audit's plan words);
- a **profile**: a weighted bag of "trigger>op" and "op>target" pairs from every form, the champion spell, its pack
  keywords and tokens, plus its win condition (board, Nexus burn, alt win, deck wipe) and tribe;
- **twin** (most shared plan words, Jaccard) and **like** (closest profile, cosine) for every champion;
- **deck fit** (share of the starting deck that names the plan), early curve (cards costing 2 or less), unit share and
  kit_audit's loose-piece warnings.

What it found:

- Every starting deck fits its plan (no deck below the fit line, at least 6 cards costing 2 or less), so no deck was
  swapped. The look-alikes were kits, not decks: decks share at most a quarter of their cards with the closest deck.
- Look-alike groups: "Attack: attackers get +1|+0" (13 aggro champions), "Round Start: a harmful stack on the
  strongest enemy, grow when it dies" (8), "Round Start: create a token that buffs" (7), "Round Start: stacks on every
  ally, spent when they fight" (Silas, Daigo, Brannoc), "take an enemy follower until Round End" (Casimir, Velvetine,
  Nethryx), the same hand-buff engine (Celestine, Ilyth).
- 55 champions have a level-1 form whose text is only "Level up: ...". Most carry their mechanic in a keyword, as in
  the original game's style, so they stay; Gaurok and Jed got a real first form as part of their rework.

## The reworks (tools/champion_identity_list.py)

Every level-up counter, pack keyword and token id stays, so stars, Marks, relics, puzzles' wording and the big-unit
cards keep working. Each form only adds to (or trades up) what it did.

| Champion | Was like | Now |
|---|---|---|
| Vexa (Expansion 1) | attack-buff aggro | Allies' kills add Crowd; her last form wins at Crowd 16 |
| Ourin (Necropolis) | stacks on allies | The Hourglass: you win at Round End from Round 12 / 10 / 8 |
| Sev (Neon Verge) | harmful stack on strongest | Virus wipes the top of the enemy deck; an empty deck burns their Nexus |
| Seratha (Torment) | harmful stack | Contagion deaths hit the enemy Nexus (1 / 2 / 3) |
| Glimmerscale (Drake Clans) | token engine | Every Hoard Coin you play burns the enemy Nexus |
| Silas (Ashfall) | stacks on allies | Every 3 (then 2) Rounds his gang fires hit the enemy Nexus for 1 |
| Ada (Ashfall) | Bounty gold (Quenna) | Bounties call Tin Star Deputies; Lawmen grow Everywhere |
| Hask (Expansion 1) | attack-buff aggro | Recruits Soldiers from the deck each round, on top of his Yard Recruits |
| Wren (Ashfall) | attack-buff aggro | A herd of Wild Mustangs; Beasts stampede with Overwhelm |
| Tsubaki (Moonward) | harmful stack | Foxfire per Yokai ally; summoning a Yokai lights more |
| Xyra (Void War) | harmful stack | Spored enemies hatch Puffball Mites when they die; Brood grow |
| Daigo (Moonward) | stacks on allies | Every Samurai gets an extra Drumbeat each round |
| Ilyth (Revelation) | Celestine's hand buff | Cost cheat: the costliest unit in hand gets cheaper each round |
| Jed (Ashfall) | Mereku's buffing tokens | Ramp: every 3rd (then 2nd) Gold Nugget you play is a mana gem |
| Velvetine (Hellbreak) | Casimir's borrowing | Her charm lasts: the weakest enemy follower stays on her side |
| Gaurok (Worldspine) | plain attack buff | Earthshaker: every Roar you count damages enemies |

Kept as they are (looked alike in numbers but play differently): Vexis (Shackle links damage to the enemy Nexus),
Saphiri (spell burn beside Tamsin), Juno, Brannoc (the one left with plain stacks), Casimir, Mereku, Durga and Benedikt
(mass equip vs. equipment passing on), Kethra and Rangva (different tribes).

## Sims

Ashen Road, `tools/balance_sweep.py ... power=story enemy=weaker forms`, main ceed189f against this branch (same seeds).

- Whole roster, Nightmare Ashen Road, level 30, all stars, 4 runs each (main): 775 of 1148 won (67.5%).
- The 16 reworked champions, 12 runs each:
  - Nightmare level 30 all stars: main 113/192 (58.9%), branch 124/192 (64.6%); bosses won by round 4.4 (was 4.9).
  - Fresh Ashen Road at level 1: main 133/192 (69.3%), branch 136/192 (70.8%).
- Champions that dipped at 12 runs were checked with more runs after their fixes (Hask keeps the plain attack buff and
  his Yard Recruit tokens on the last form, and his second level-up needs 4 Drills instead of 5; Tsubaki keeps the heal
  and the extra Foxfire on the strongest; Glimmerscale keeps his old champion spell):
  - 24 runs Nightmare: Gaurok 18 -> 17, Glimmerscale 19 -> 21, Ourin 19 -> 18, Tsubaki 18 -> 19, Hask 18 -> 23.
  - 48 runs fresh: Hask 36 -> 39 (second level-up 62% -> 81% of runs).
  - 144 runs fresh: Tsubaki 80 -> 81 (second level-up 36% -> 52%). Smaller samples swing 3-4 wins either way on any
    change, because every change moves the whole battle's random stream.

Balanced (power dials): nothing in the reworks reads a dial; the dial rules (wake rounds, alt_win_round,
nexus_win_round) hold Vexa's and Ourin's wins and the new Nexus burn exactly as they hold every other champion's.
