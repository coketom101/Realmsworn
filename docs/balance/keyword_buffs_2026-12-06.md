# Keyword buffs (overhaul Phase 3, 2026-12-06)

Measured with `tools/keyword_sim.gd`: 20 base champions' starting decks, 16 battles each per row (320 battles), bot on both
sides, against the foes of the five normal base adventures, Power Fantasy Normal. In each row every follower of the
player's deck gets the keyword (harmful keywords go on the foe's followers). The win rate and the end-of-battle Nexus
margin are compared with the same battles without it, and the margin change is turned into **stat points per follower**
with the +1|+1 row (= 2 points). `Card pays` is what tools/card_curve.py charges a card for the keyword (stat points).
Values under about 0.3 points are inside the noise. Champion-tied keywords (Awakening, Clue, Kindle ...) were skipped.

## Buffed keywords, old rules against new rules (measured as rules 2 against 3; the buffs are rules 4 now)

Same seeds and decks; the foes' printed keywords are buffed too, which moved the plain baseline from 58.1% to 55.3%
wins (Power Fantasy Story now gives the player Impact, Lifesteal and Overwhelm +1 on top, see below).

| Keyword | Card pays | Old: points | Old: win change | New: points | New: win change | New rule |
|---|---|---|---|---|---|---|
| regeneration | 2.0 | +0.5 | +5.3% | +1.8 | +12.5% | Heals fully at Round Start and gets +0\|+1. |
| fearsome | 1.5 | +0.2 | +2.5% | +1.2 | +10.6% | Can only be blocked by units with 4 or more Power. |
| beyond:riddle | abilities | -0.1 | -0.3% | +0.9 | -5.0% | When summoned, Foresee 2, then draw 1. |
| afterimage | 2.5 | +0.3 | +1.9% | +1.1 | +14.4% | When I die, summon a copy of me without Afterimage. |
| scout | 1.0 | +0.5 | +2.2% | +1.3 | +11.2% | When I attack, I get +1\|+0 this round. The first all-Scout attack each round keeps your attack token. |
| formidable | 1.0 | -0.2 | -4.4% | +0.5 | +4.1% | Strikes with its Health instead of its Power, and gets +0\|+1 each time it strikes. |
| omen | 1.2 | +0.1 | +0.6% | +0.8 | -6.6% | When summoned, Foresee 2, then draw 1. |
| spellbound | 1.0 | +0.4 | +8.4% | +1.2 | +12.8% | When you cast a spell, I get +1\|+1 this round. |
| beyond:vigil | abilities | +0.3 | +2.8% | +1.0 | +10.0% | When I block, I get +2\|+2. |
| challenger | 1.5 | +0.1 | +2.8% | +0.8 | +7.5% | When attacking, can choose which enemy must block it, and strikes that enemy first. |
| evolve | 1.5 | +0.3 | +3.1% | +0.9 | +9.4% | Gets +2\|+2 once your allies, this one included, have 5 or more different keywords. |
| lurk | 1.0 | +0.2 | +2.2% | +0.8 | +8.4% | While in your hand or deck, gets +1\|+0 each time you attack. |
| grudge | 1.0 | +0.5 | +6.2% | +1.2 | +11.2% | When another ally dies, I get +1\|+1. |
| brash | 1.0 | +0.2 | +3.1% | +0.8 | +8.1% | Can only be blocked by units with 4 or more Health. |
| beyond:carrion | abilities | +0.5 | +3.8% | +1.1 | +11.6% | When an enemy dies, I get +2\|+0. |
| beyond:psi | abilities | +0.5 | +3.8% | +1.0 | +9.1% | When summoned: The strongest enemy gets -3\|-0 this round. |
| undertow | 1.5 | -0.3 | -0.3% | +0.3 | +5.6% | When I block a follower, return it to its owner's hand. |
| momentum | 1.5 | +0.6 | +5.9% | +1.1 | +9.4% | When I attack, I get +1\|+1 for good. |
| hallowed | 1.0 | +0.2 | +1.2% | +0.6 | +9.1% | When this dies, your other allies get +1\|+0 for good. |
| vulnerable | -1.0 | +0.3 | +5.3% | +0.8 | +9.1% | Takes 1 more damage. Any attacker can force this unit to block. |
| overwhelm | 1.0 | +0.2 | +2.5% | +0.7 | +6.2% | Excess damage dealt to a blocker hits the enemy Nexus. Its hits on the enemy Nexus deal 1 more. |
| attune | 1.0 | +0.3 | +0.6% | +0.7 | +4.7% | When summoned, gain 2 spell mana. |
| fury | 1.5 | +0.3 | +4.1% | +0.7 | +7.2% | Gets +2\|+2 each time it kills a unit. |
| echo_of_legend | 1.5 | +0.5 | +4.1% | +0.9 | +8.8% | When one of your champions levels up, I get +3\|+3. |
| martyr | 2.0 | +0.7 | +5.9% | +0.9 | +8.8% | When I die, grant your champions in play and in hand +2\|+2. |
| warcry | 1.5 | +0.2 | +3.1% | +0.4 | +4.4% | When one of your champions attacks, I get +1\|+1. |
| inspire | 2.0 | +0.7 | +4.7% | +0.9 | +7.2% | When summoned, grant your champions in play and in hand +1\|+1. |
| oathbound | 1.5 | +0.1 | +1.6% | +0.4 | +2.5% | When one of your champions attacks, I join the attack and get +1\|+0 this round. |
| pickpocket | 1.5 | -0.0 | +1.2% | +0.2 | +8.1% | When I attack, steal the top card of the enemy deck into your hand. It costs 1 less. |
| beyond:iai | abilities | +0.1 | +2.2% | +0.3 | +4.1% | When I block, I draw and cut first: deal 3 to the attacker. |
| augment | 1.0 | +0.2 | +1.9% | +0.3 | +3.8% | Gets +1\|+1 each time you create a card. |
| gloom | 1.0 | +0.4 | +5.3% | +0.4 | +4.7% | Has +2\|+0 while your Nexus is at half health or less (or at 10 or less). |
| fated | 1.0 | +0.3 | +4.1% | +0.4 | +3.4% | Each time you target this with a spell, it gets +1\|+1. |
| mantle | 1.5 | +0.3 | +1.2% | +0.2 | +2.2% | When another ally dies, I take its keywords and get +1\|+1 (+3\|+3 if it was a champion). |

Pickpocket and Mantle were raised once more after this run (stolen card costs 1 less; Mantle +1|+1 on any ally death):
Pickpocket about +0.6 points, Mantle about +1.0 in a check run. Omen and Riddle now draw: with EVERY follower drawing,
the deck ran out in 70 of 320 battles (15-20 otherwise), which is why their win change is negative in this test; a
real deck has 2-4 of them.

## The first survey: every keyword under the old rules

Rules 1 (before Phase 1), same set-up, 133 rows including the Worlds Beyond and Astralab keywords.

| Keyword | Kind | Card pays | Points | Win change |
|---|---|---|---|---|
| undertow | keyword | 1.5 | -0.0 | +0.6% |
| formidable | keyword | 1.0 | +0.0 | -3.4% |
| omen | keyword | 1.2 | +0.0 | -0.6% |
| beyond:riddle | keyword | - | +0.0 | +0.0% |
| astra_rev:rev_meditation | keyword | - | +0.1 | +1.9% |
| hallowed | keyword | 1.0 | +0.1 | +1.2% |
| astra_rev:rev_devotion | keyword | - | +0.1 | +1.6% |
| astra_rev:rev_sacrifice | keyword | - | +0.1 | +1.9% |
| beyond:clue | keyword | - | +0.1 | +1.6% |
| lurk | keyword | 1.0 | +0.1 | +0.6% |
| oathbound | keyword | 1.5 | +0.1 | +1.2% |
| pickpocket | keyword | 1.5 | +0.1 | +3.4% |
| beyond:iai | keyword | - | +0.2 | +1.6% |
| spellshield | keyword | 2.0 | +0.2 | +2.5% |
| augment | keyword | 1.0 | +0.2 | +1.6% |
| astra_elight:radiance | keyword | - | +0.2 | +2.2% |
| titanic | keyword | 2.0 | +0.2 | +2.8% |
| mantle | keyword | 1.5 | +0.2 | +2.2% |
| vulnerable | harmful | -1.0 | +0.3 | +4.4% |
| astra_torment:execute | keyword | - | +0.3 | +1.6% |
| evolve | keyword | 1.5 | +0.3 | +3.4% |
| warcry | keyword | 1.5 | +0.3 | +3.1% |
| astra_elight:aegis | keyword | - | +0.3 | +4.1% |
| fated | keyword | 1.0 | +0.3 | +3.1% |
| overwhelm | keyword | 1.0 | +0.3 | +3.8% |
| brash | keyword | 1.0 | +0.3 | +3.8% |
| beyond:psi | keyword | - | +0.3 | +1.6% |
| gloom | keyword | 1.0 | +0.4 | +3.4% |
| beyond:vigil | keyword | - | +0.4 | +2.8% |
| beyond:fuse | keyword | - | +0.4 | -3.4% |
| beyond:carrion | keyword | - | +0.4 | +1.2% |
| spellbound | keyword | 1.0 | +0.4 | +1.9% |
| afterimage | keyword | 2.5 | +0.4 | +4.1% |
| beyond:seal | keyword | - | +0.4 | +4.4% |
| beyond:solar | keyword | - | +0.4 | +0.6% |
| fearsome | keyword | 1.5 | +0.4 | +2.8% |
| attune | keyword | 1.0 | +0.5 | +0.3% |
| fury | keyword | 1.5 | +0.5 | +4.1% |
| brood | keyword | 1.5 | +0.5 | +5.3% |
| scout | keyword | 1.0 | +0.5 | +0.6% |
| ember | keyword | 0.8 | +0.5 | +3.8% |
| sunder | keyword | 0.8 | +0.5 | +5.3% |
| beyond:sanctify | keyword | - | +0.5 | +2.8% |
| beyond:mutagen | keyword | - | +0.5 | +2.5% |
| challenger | keyword | 1.5 | +0.5 | +5.6% |
| spirit | keyword | 1.0 | +0.5 | +4.4% |
| grudge | keyword | 1.0 | +0.5 | +3.1% |
| martyr | keyword | 2.0 | +0.6 | +4.4% |
| beyond:sandglass | keyword | - | +0.6 | +4.7% |
| beyond:rounds | keyword | 1.0 | +0.6 | +3.4% |
| beyond:pounce | keyword | - | +0.6 | +5.3% |
| regeneration | keyword | 2.0 | +0.6 | +2.8% |
| beyond:quickdraw | keyword | - | +0.6 | +4.1% |
| astra_elight:vow | keyword | - | +0.6 | +5.3% |
| momentum | keyword | 1.5 | +0.6 | +3.8% |
| beyond:ambush | keyword | - | +0.6 | +5.0% |
| beyond:blossom | keyword | - | +0.6 | +4.4% |
| inspire | keyword | 2.0 | +0.6 | +6.6% |
| astra_elight:judgement_keyword | keyword | - | +0.6 | +5.3% |
| beyond:momentum | keyword | 1.5 | +0.6 | +5.0% |
| astra_elight:conviction_keyword | keyword | - | +0.7 | +4.7% |
| beyond:bounty | harmful | 1.0 | +0.7 | -6.9% |
| beyond:promote | keyword | - | +0.7 | +4.1% |
| quick_attack | keyword | 1.5 | +0.7 | +5.6% |
| brimming | keyword | 1.0 | +0.7 | +3.4% |
| echo_of_legend | keyword | 1.5 | +0.7 | +4.1% |
| beyond:rails | keyword | - | +0.7 | +4.1% |
| beyond:serenity | keyword | - | +0.7 | +4.4% |
| beyond:foxfire | harmful | - | +0.7 | +5.6% |
| beyond:stampede | keyword | - | +0.7 | +5.9% |
| thorns | keyword | 0.8 | +0.8 | +4.1% |
| beyond:drumbeat | keyword | - | +0.8 | +4.7% |
| beyond:embrace | keyword | - | +0.8 | +6.9% |
| astra_rev:invert | keyword | - | +0.8 | +5.6% |
| +0\|+1 | stats | - | +0.9 | +5.0% |
| beyond:inked | keyword | - | +0.9 | +7.8% |
| beyond:wail | keyword | - | +0.9 | +7.5% |
| astra_elight:valor | keyword | - | +0.9 | +6.9% |
| tough | keyword | 1.5 | +0.9 | +4.4% |
| corrupted | harmful | -1.5 | +1.0 | +7.2% |
| beyond:canopic | keyword | - | +1.0 | +7.2% |
| barrier | keyword | 1.5 | +1.0 | +4.4% |
| impact | keyword | 1.0 | +1.0 | +7.2% |
| beyond:feral | keyword | - | +1.0 | +5.9% |
| ascendant | keyword | 2.0 | +1.0 | +6.9% |
| beyond:study | keyword | - | +1.1 | +10.3% |
| herald | keyword | 3.0 | +1.1 | +9.1% |
| rivalry | keyword | 1.5 | +1.1 | +6.9% |
| beyond:venom | harmful | - | +1.1 | +6.9% |
| astra_elight:anoint | keyword | - | +1.2 | +7.5% |
| beyond:bonded | keyword | - | +1.2 | +9.1% |
| +1\|+0 | stats | - | +1.2 | +9.4% |
| beyond:prospect | keyword | - | +1.2 | +7.5% |
| beyond:prune | keyword | - | +1.2 | +7.8% |
| beyond:detention | harmful | - | +1.3 | +7.8% |
| muster | keyword | 3.0 | +1.5 | +7.8% |
| double_attack | keyword | 3.0 | +1.6 | +10.9% |
| beyond:shroud | keyword | - | +1.6 | +9.7% |
| astra_torment:spite | keyword | - | +1.7 | +10.3% |
| lifesteal | keyword | 1.5 | +1.7 | +7.8% |
| scavenger | keyword | 1.5 | +1.7 | +12.5% |
| beyond:monument | keyword | - | +1.7 | +12.5% |
| astra_torment:strings | keyword | - | +1.8 | +11.9% |
| astra_rev:rev_preservation | keyword | - | +1.8 | +7.8% |
| astra_torment:despair | keyword | - | +1.9 | +13.8% |
| astra_rev:doom | keyword | - | +1.9 | +16.6% |
| beyond:council | keyword | - | +2.0 | +12.5% |
| +1\|+1 | stats | - | +2.0 | +11.6% |
| beyond:infest | harmful | 1.5 | +2.1 | +15.3% |
| deathless | keyword | 3.0 | +2.2 | +10.6% |
| wither | harmful | 2.0 | +2.2 | +16.9% |
| astra_elight:blessed_keyword | keyword | - | +2.3 | +10.0% |
| beyond:gust | keyword | - | +2.3 | +14.4% |
| astra_rev:upturned | keyword | - | +2.4 | +14.1% |
| deep | keyword | 1.0 | +2.4 | +17.5% |
| beyond:cursed | harmful | - | +2.5 | +17.2% |
| astra_rev:petrify | keyword | - | +2.5 | +17.8% |
| bloom | keyword | 2.0 | +2.5 | +17.5% |
| astra_torment:torment_keyword | keyword | - | +2.6 | +18.1% |
| cant_block | harmful | -1.0 | +2.7 | +18.1% |
| beyond:lockup | keyword | - | +2.8 | +19.1% |
| beyond:abduct | keyword | - | +2.8 | +19.7% |
| elusive | keyword | 2.5 | +3.2 | +22.2% |
| astra_torment:hexcraft | keyword | - | +3.3 | +25.6% |
| ephemeral | harmful | -2.0 | +3.7 | +22.5% |
| +2\|+2 | stats | - | +3.8 | +23.1% |
| astra_rev:gestate | keyword | - | +4.0 | +22.8% |
| immobile | harmful | -1.5 | +5.6 | +32.5% |

Strong on this test and left alone: Elusive (3.2), Deep (2.4), Bloom (2.5), Deathless (2.2); weak but situational and
left alone: SpellShield and Titanic (the foes rarely target or stun), Spirit (only meets Elusive), Formidable's old
form; Quick Attack (0.4-0.7 of 1.5) and Tough (0.9 of 1.5) stay for the balance pass.
