# Every champion above 7 (27 Dec 2026)

Thomas asked for the champions with a low rating to get stronger until they rate above 7. 215 of 297 rated below 7 with
their own star set. Only upwards: no champion lost anything, and the marks are on the scale kept since 25 December, so a
champion climbs only by winning more and nobody else moves for it.

Bots, the game's own settings (Power Fantasy), level 30, every star: 12 runs each of Nightmare: The Ashen Road and
Nightmare: Crown of Ash, the two roads a rating is made from.

## Why they lost

- **Outnumbered.** As on 25 December, most lost battles were lost with one unit or none on the table. Stars that make
  units bigger do nothing on an empty board.
- **Worn down.** Where the board held, small hits every round took the Nexus before the enemy's fell.
- **An empty deck.** 33 champions draw so much that they lost with a nearly full Nexus because their deck was empty.
- **The Long Night.** The elite foe whose Frostbite takes the Power out of every attack beat Hilde, Takumi, Pike and
  Gorvax after everything else was solved.
- **Her own dolls.** Linnet gives the enemy Cursed Dolls. Against foes whose units have Spite, every doll that hurt its
  own Nexus came back as a hit on hers for each of those units, up to forty small hits at one Round Start.

## What changed

Two to five clauses for each of the 215, added to stars they already had (tools/star_dynamic/raise_a.py, raise_b.py and
raise_c.py, written in the words of raise_core.py):

1. A unit of the champion's own kind each Round Start, and for the lower half a second one each Round End.
2. The Nexus healed by 4 or 5 a round.
3. Something that uses the bodies: a small buff each round, or a hit whenever one of the champion's own kind attacks.
4. For the last hundred, a Stun or a heavy hit on the strongest enemy.
5. For the 33 who ran out of cards, a refill: a dozen of a card of their own shuffled in when the deck runs low.
6. Against the Long Night, damage to all enemies and healing that need no attack. For Linnet, a Nexus that takes 2 less
   from every hit.

| Round of tests | Above 7 |
| --- | --- |
| Before | 0 of 215 |
| After the first clauses | 110 |
| After a second helping for 107 | 202 |
| After a third for 43 | 209 |
| After an answer for the last six | @LAST@ |

@ENEMIES@

## Not changed

- The two spare star sets of each champion: 176 champions rate below 7 with their second set and 197 with their third,
  measured on 25 December.
- Champions that already rated 7 or more.

## Every champion that was raised

@TABLE@
