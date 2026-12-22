# Battles with a mission (2026-12-22)

How the four missions (src/adventure/missions.gd, numbers in assets/missions/missions.json) change a run. Bots with the
Easy AI play your side, `level=30 stars power=story enemy=weaker heroics portents spread`, one run per champion, every
eighth champion or so, same seeds in each row. `missions=mix` gives **every** battle and elite stop a mission: far more
than a real run, which has one in about five, so a difference here is about five times what a player meets.

| Road | No missions | Every battle a mission |
| --- | --- | --- |
| Crown of Ash (5 stars), 50 champions | 45 won (90%) | 44 won (88%) |
| Nightmare Ashen Road, 38 champions | 23 won (61%) | 23 won (61%) |

Only enemies were tuned; nothing of the player's changed.

1. **First numbers** (Crown of Ash, 51 champions): 42 won (82%) against 46 of 52 (88%). Hold and ritual lost most: their
   reinforcements were too strong. Reinforcements are now small followers (cost up to 3) and come every second round.
2. **Second numbers**: the table's Crown of Ash row. Missions were done in 37 to 74% of the battles; most of the rest were
   won the usual way, through the enemy Nexus. On the Nightmare road 23 of 38 won with and without missions, but strong
   decks broke the Nexus before the mission mattered (missions done in 23 to 52%).
3. **Third numbers**: a thicker enemy Nexus on 6-star roads and harder. 22 of 38. The ritual became the hardest one (80% won,
   24% failed), so its Nexus went back.
4. **Final numbers**: fewer candles (5 and 6) and a shorter caravan road (6 and 7 steps) on the hard roads. 23 of 38, the same as without
   missions; the missions were done in 23 to 55% of the battles there.

A failed mission is not a lost battle: more than half of the failed ones were still won.
Enemy power is untouched (extra power is what costs wins on Nightmares at the Power Fantasy setting, extra Nexus is not).
