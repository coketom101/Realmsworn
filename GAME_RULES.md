# Rules as implemented
All numbers are our own (no official values). Sections are dated: a later section changes what an earlier one says,
and the numbers of the early sections (0.3-0.6) now live in content (progression.json, economy, adventures), where
they have been retuned many times since.

## Basics
- 20 Nexus (adventures and power settings change it), an opening hand of 4 cards (gentle openings on easy roads draw
  fewer), one mulligan. Adventure starting decks are 20 cards; Play local and the deckbuilder aim for 40, at most 3
  copies of a card and 6 champion cards. Only one champion of a kind can be in play at once (rules 5, below).
- Round: gems +1 (max 10), mana refills, each player draws 1, attack token alternates.
- Spell mana: unspent mana banks at round end, max 3; spells and equipment can use it.
- Board 6 slots shared by units and landmarks, hand 10. Drawing from an empty deck loses (in adventures yours fills up again, see "Your deck never runs out").
- Two consecutive passes end the round.
- Units, landmarks and equipment pass priority when played. Burst/Focus resolve at once; Slow/Focus need an empty stack outside combat. Fast/Slow use a LIFO stack.

## Equipment
- Equipped to an ally; grants stats, keywords and abilities. One per unit.
- Returns to hand when the wearer dies or the equipment is replaced.
- Each equipment can be played at most once per round.
- ASSUMED: can only be played outside combat with an empty stack.
- ASSUMED: replacing equipment never kills the wearer (it is left with at least 1 health).

## Landmarks
- Take a board slot; cannot attack, block or be damaged. Can be destroyed by effects.
- Countdown drops by 1 at Round Start; at 0 the effect happens and the landmark is destroyed.
- ASSUMED: countdowns tick after Round Start abilities; landmarks use normal mana only.
- Full board: to play a unit or landmark, choose one of your own units or landmarks to obliterate first (no Last Breath).

## Sources for equipment and landmark rules
- https://support.riotgames.com/en-us/legends-of-runeterra/gameplay/card-types-and-how-they-work (official: landmarks)
- https://runeterra-guide.pages.dev/keywords/ (fan guide: equipment, countdown, advance)
- https://vip-develop.dotesports.com/?p=659544 (press article: equipment uses spell mana, passes priority, one per unit)

## Other simplifications
- One response window per side around blocks; strikes resolve left to right.
- Round Start order is attacker first.
- UNVERIFIED: Challenger ignores Elusive/Fearsome.
- Frostbite: power 0 this round. Stun: removed from combat, cannot attack or block this round. Barrier expires at round end.

## Keywords implemented
See content/base/keywords.json (34 keywords). Scout is simplified; last_breath is a label (use an on_death ability). 0.15 added Formidable, Titanic, Brash, Deathless, Spirit, Gloom, Augment, Evolve, Lurk and Support with our own rules (see EFFECT_ENGINE.md); they are not copies of any official wording or values.
Foresee and Conjure are our own names for "look at the top cards and choose one" and "choose one of three cards to create".

## Champions and relics (0.4)
First placeholder values (now in content/base/progression.json and the economy files): XP from level n to n+1 is 100 + 40 x (n - 1); 40 XP per battle win, 300 for completing The Ashen Road. Relic slots: 1 at level 1, 2 at level 4, 3 at level 10 (today: at most 3 free slots plus the signature relic's own slot). Relics are not used up. A relic found in a run joins the inventory when the run ends, win or lose.

## Constellations (0.6)
Placeholder costs: stars cost 10/25/50/80/120/200 fragments, with crystals from 3 stars up; bonus stars cost gemstones. Completing The Ashen Road pays 20 fragments, 1 star crystal, 30 gemstones and 50 stardust (loss: 5 fragments, 5 gemstones), plus 2 fragments per battle won.

## Adventures (0.3)
Values are our own placeholders, not official Path of Champions numbers.
- Nexus health carries over between battles (minimum 1 after a win). Max Nexus 20 at the start.
- Losing (or drawing) a battle ends the run unless a revive is left (revives arrived in 0.18).
- Team Ultimates: every other champion in your deck charges a ring of its own beside your Ultimate while it is on the board. When your Ultimate and a partner are both full and both champions stand, you may let them strike together instead: one big move that depends on how the two play (21 of them) with a twist from each region. It uses up the Ultimate. Two sides play by the same rule in local battles; enemies in adventures have none. Setting "Team Ultimates".
- Last stand: once an adventure, a battle you would lose gives you one final round instead. Your Nexus holds at 1 and can't break, you attack first with full mana, your Ultimate is ready, your champion returns to the board, and your allies' Power and all damage you do to the enemy are half again as high. Win before the round ends or the battle is lost (a revive still works then). Setting "Last stand".
- Rewards: battles pay gold and may offer a choice of 3 cards or powers (skippable). Powers already owned are not offered.
- Shop: 3 cards (price 10 + 3 x cost) and 1 power (30/45/60 by rarity); remove one card for 25 gold per shop. The champion cannot be removed.
- Healer: restores 8 Nexus health, up to the maximum.
- Events: options can cost gold or Nexus health; an option that would drop Nexus to 0 cannot be picked.

## Combat tricks go back and forth (rules 3, 2026-12-06)
- Declaring blocks counts as the defender's pass. After blocks the attacker gets priority: passing starts the fight.
- When spells were cast after blocks, the fight no longer starts as soon as they resolve: the player who did not start the stack gets priority, and both sides may keep casting Fast and Burst spells until both pass in a row. If no attacker is left, the fight ends at once.
- Battles started under rules 1 or 2 (saved runs, replays) keep the old window: the fight started as soon as the stack resolved.
- Equipment can now be taken off by effects (op unequip: back to hand, destroyed or stolen), and summon effects can place landmarks.

## One champion in play (rules 5, 2026-12-09)
- Only one unit of a champion's kind can be in play on your side: all its level forms, masks and stances count as one kind.
- While it is in play, every other copy in your hand and deck stands in as its champion spell (Champion's Echo if it has none). A champion of that kind can't be played, summoned, revived or recruited meanwhile; one that gets onto the board another way is sent back to hand (the levelled one stays).
- When it leaves play (dies, is recalled, obliterated...), the stand-in spells turn back into the champion, in the form it last had in play, so a levelled champion's copies come back levelled.
- Battles started under rules 2-4 keep the older rule (only hand copies turn, and they stay spells).


## Your deck never runs out in adventures (rules 9, 2026-12-27)
- In every adventure battle, whenever your deck is empty, 10 cards of the deck you started the battle with (their items included) are shuffled back in, as soon as the last card is gone. You can't lose by running out of cards. It happens at most three times a round; after that a draw finds nothing until next round, at no cost.
- The enemy's deck is never refilled: an enemy that must draw from an empty deck loses. Other battles (Play local, tournaments, puzzles) keep the plain rule for both sides.
- When you play as a boss, your deck fills up in the same way; each hero's fills up once.
- Battles saved under rules 7 or 8 keep the older rule: your deck fills up once, and the second time an empty deck loses.

## Nexus hold on Balanced (2026-12-10)
- On the Balanced power setting (Champions dial, Mortal step) the enemy Nexus holds at 1 until Round 4 (Seasoned: Round 3), the same way alternative wins wait for that round.

## Living battlefields (2026-12-22)
- In about a quarter of adventure battles the table has three lanes (left, middle, right) with room for two attackers each, and a lane can be Burning, Frozen or Flooded. Drag an attacker to the lane it should fight in, or tap the lane; a blocker fights in its attacker's lane.
- Burning: attacker and blocker strike half again as hard (rounded up); whoever is left standing after the fight burns for 1.
- Frozen: both strike at half strength (rounded up); the fight breaks the ice and the lane is Flooded next round.
- Flooded: what is left of the attacker's strike after its blocker flows on to the Nexus.
- Only units that fight are touched, never the back row. The ground changes at each Round Start in the battlefield's own pattern, and the board shows what each lane turns into next.

## Day and night (2026-12-22)
- A road goes by day and night: you set out by day, night falls after 4 to 6 stops and lasts 3 stops, then 5 stops of day and 3 of night take turns. The last boss is always met by day. The map shows every night from the start, and a chip counts down to nightfall and dawn.
- A battle at night: the enemy has more Nexus health (15% on Power Fantasy; 10% and 3% stronger units on Balanced) and one more effect, a night one. Many normal and elite stops have a night foe instead of their day foe.
- It pays more: 15 gold for a battle, 25 for an elite, 40 for a boss, and one more option when it lets you choose a reward.
- Resting at a camp at night is sleeping until dawn: the next stop is morning and a whole day lies ahead. Training, fusing and scouting let the night go on.
- The Hunter, a rival's duel and an event's fight have no time of day. Not on roads under 8 stops, in the guided adventure, in a new player's first run or in the Champion Ladder.

## Wild monsters: three-way battles (2026-12-22)
- Some battles on the road have a third fighter that belongs to nobody. The map marks them with a green claw, the stop's preview says who it is. It arrives in Round 2 and attacks both sides at every Round Start after that; what it does next is always on show.
- Its attacks: Maul (the strongest unit of each side), Sweep (every unit, half as hard), Slam (each Nexus), Cold breath (Frostbite and half as hard on the strongest unit), Roar (Stuns the strongest unit), Gulp (twice as hard on the weakest unit, and it heals by that). A side without units takes the hit on its Nexus. It never lands the last blow on a Nexus.
- Tap it to hunt it, tap again to stop: free, at any time. While you hunt, every hit of yours on the enemy Nexus lands on the monster first and only the rest goes on to the Nexus. The enemy can hunt it too.
- It turns on whoever hurt it most since its last attack: that side takes half as much again.
- Whoever lands the last hit takes its power for the rest of the battle, at once. If that is you, it also pays 15 gold when you win.
