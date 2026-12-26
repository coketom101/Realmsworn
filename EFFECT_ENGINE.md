# Effect engine
Ability = TRIGGER -> CONDITIONS -> EFFECTS (each with TARGET, own conditions and values) -> RESTRICTION.
Cards, equipment, landmarks, adventure powers and relics all use the same format and run through `src/engine/effects.gd`.
Content is never executed as code: values are small JSON expressions with a fixed vocabulary.

## Triggers
- A unit's own (and its equipment's): on_play, on_summon, on_attack, on_strike, on_nexus_strike, on_kill, on_death, on_survive_damage, on_equip, round_start, round_end.
- Landmarks: on_play, on_summon, on_countdown, on_death, round_start, round_end.
- Side-wide (reach that side's units, landmarks, powers and relics): ally_summoned, ally_dies (event_card set; the unit is gone), ally_kills, ally_attacks, ally_strikes_nexus, ally_survives_damage, ally_equipped, ally_countdown_completes, spell_cast (event_card = the spell), champion_levels_up, enemy_dies (0.12; event_card and event_keywords are a snapshot of the dead unit, so keyword conditions still work after it is gone).
- Powers and relics only: game_start, round_start, round_end.
- Added in 0.15:
  - Unit's own: on_block (event_unit = the attacker it blocks), on_damaged (any damage taken, even lethal), on_support (Support keyword; event_unit = the ally to its right).
  - Side-wide: ally_blocks, you_heal (a heal effect healed something of yours; event_unit or -1 for the Nexus), card_drawn (not the opening hand or mulligan), card_discarded, card_created (Create, copies, Conjure), ally_forged, foreseen, landmark_destroyed, enemy_frostbitten.
- Added in 0.23 (side-wide): card_played (you played a card; event_card, event_unit = the unit it put on the board or -1), enemy_plays (your opponent played a card, same info), enemy_draws (your opponent drew a card, not opening hands), enemy_overdraws (your opponent drew with a full hand).
- Added in 0.17: nexus_half (powers and relics of the side whose Nexus first drops to half its maximum or less; once per battle). Use it for boss phases.
- Boss phases (2026-12-10): a power with `"phase": 2` sleeps (Combat._fire_powers skips it) until its side's Nexus first falls to half; then its `nexus_half` abilities go off with the others and its other triggers work for the rest of the battle. Every final boss gets one (AdventureRun.boss_phase, tools/boss_phases.py).

## Conditions
damage_is_noncombat, event_unit_is_champion, event_unit_has_keyword {keyword}, event_is_other (event unit is not the ability's source),
event_card_is {card}, event_card_type {card_type}, event_card_subtype {subtype} (0.12), event_unit_subtype {subtype} (the unit itself: use it for kills, where the event card is what was killed), event_unit_survives, source_is_champion, champion_on_board {card?},
event_unit_is_ally (0.23), compare {left, op, right} (values), counter_at_least {counter, value, scope?}, round_at_least {value}, chance {percent},
not {condition}, any {conditions}, took_path {path} (a champion on your side levelled up along that path this battle).

## Targets
chosen, self, event_unit, all_allies, other_allies, all_enemies, all_units, all_equipped_allies, random_ally, random_enemy,
strongest_ally, weakest_ally, strongest_enemy, weakest_enemy (by power; ties go to the earliest played), own_nexus, enemy_nexus,
all_ally_landmarks, all_enemy_landmarks, ally_champions (0.12; your champions on the board).
Multi-target spells: a spell with a card field `targets` (2 or 3 target kinds, e.g. ["ally_unit", "enemy_unit"]) picks that many
different targets in order. Effects name them chosen (first), chosen2, chosen3 or all_chosen (every pick still there). The play
action carries `targets` (a list of uids, `target` is the first). As the spell resolves each pick is checked on its own: a pick
that is gone or blocked by SpellShield drops out, and the spell fizzles only when none is left. legal_actions lists at most
MAX_TARGET_COMBOS (36) plays per card; the AI scores each pick with the effects aimed at it.
Six-star rework: frostbitten_enemies, stunned_enemies (each enemy with that status right now; Frostbite and Stun last until Round End, so a round_end ability still sees them), attacking_allies (your units in the current attack; empty when you are not attacking).

## Ops
- Damage and healing: damage, heal, drain (unit or Nexus targets).
- Stats and keywords: buff {power, health, duration round|permanent}, set_stats, grant_keyword, remove_keyword, silence.
- Control: frostbite, stun, kill, recall (to owner's hand), obliterate (no death triggers), transform {card}.
- Cards: draw, create, create_copy (copy of target into your hand), summon {count}, revive {count} (newest dead allies first), shuffle_into_deck, mill {side}.
- Resources: rally, refill_mana, gain_gem, gain_spell_mana.
- Landmarks: advance_countdown, destroy_landmark.
- Hand (0.15): reduce_cost {cards, amount}, buff_hand {cards, power, health} (units only), give_item {cards, item}. `cards` picks from your hand: hand, hand_units, hand_spells, hand_champions, random_hand_card, newest_hand_card, costliest_hand_card.
- Discard and deck (0.15): discard {amount, pick cheapest|costliest|random}, toss {amount} (obliterates non-champion cards from the bottom of your deck).
- Forge (0.15): forge {target, amount}: the unit's equipment gets +amount|+0 (it stays with that equipment while equipped); a unit with no equipment gets +amount|+0 itself.
- Spell copies (0.15): copy_spell, used on a spell_cast trigger: casts the same spell again on the same target. A copy is not a cast (no spell_cast, no spells_cast count) and can't copy itself, so copies never chain.
- Copies in hand (expansion batch 2): copy_to_hand {count?, amount?}, used on a trigger with an event card (spell_cast, card_played, card_discarded, ...): creates copies of that card in your hand, with its items but without its hand changes; amount makes the copies cost that much less. on_kill carries the killed unit's card as its event card (Worlds Beyond's Seal keyword: on_kill -> copy_to_hand).
- Choices (0.15): foresee {amount} looks at the top cards of your deck and lets you put one on top; conjure {card_type?, subtype?, max_cost?} offers 3 different collectible cards (no champions, tokens or levelled forms) and creates the one you pick; with a subtype, `tokens: true` lets that subtype's tokens in (Odran's Spirit Calls, `expansion1:spirit_call`). remove_keyword takes with_keyword/without_keyword filters like grant_keyword. See "Choices" below.
- 0.23: draw {amount, side "enemy" (your opponent draws), card (draw that card from your deck, nothing if there is none)}; reduce_cost {card (only that card), deck true (copies still in your deck change too, for this battle)}; gain_power {power_id, unique} gives your side a power or relic for the rest of the battle; lose_power {power_id?} removes one copy (default: the power whose ability is running).
- Counters: add_counter {counter, amount, scope game|adventure}. A champion's level_up may name any counter (built-in or custom, e.g. "ascension"), so custom resources like Rage or Pride can drive level-ups.

## Card items (0.13)
Items (content/base/items.json) attach to a card in a deck. A card with items is a derived card whose id is the base id plus each item id joined by "@" (base:recruit@base:item_whetstone); CardDB.materialize builds it from the base card: stats, cost and countdown change, keywords are added, item abilities are appended (units, equipment, landmarks), and for spells the item's effects are appended (cast_again repeats the spell's own effects first). Derived cards run through the same engine as any card. A champion's level_up points at the levelled form with the same items, so items survive level-ups. Up to 3 items per card; the same item only once. Items the champion's progression builds in (archetypes star_signature and bonus_star, CardDB.FREE_ITEM_ARCHETYPES) take none of the three places (at most 6 items in all).

## Hand changes (0.15)
A card in hand whose cost or stats changed is a derived card too: its id gets "~c<cost>,p<power>,h<health>" (base:colossus~c-2,p0,h0). CardDB.with_mods builds it; base_of and items_on read through it, and pickers never list it. When the card is played, a unit keeps the stat changes as its own stats and goes on the board as the plain card; other cards drop the changes. Changes do not carry over between battles.

## Choices (0.15)
Foresee and Conjure ask a player to choose. The engine stores the choice in `choices`; until it is answered only that player can act, with {"type": "choose", "player", "index"} (the other side has no legal actions, and other actions are refused). The rest of the effect list that asked waits and runs after the choice (Seer's Glance: Foresee 3, then draw 1 draws the chosen card). Other queued triggers carry on meanwhile. Priority goes to the chooser and returns to whoever had it. Choices are recorded in the action history, so replays reproduce them. The AI picks the strongest card it can play next round.

## Level-up chains (0.12)
A levelled form may have its own level_up. After every action the engine levels each champion as many forms as its counters allow (at most 6 steps, so a chain that loops back cannot spin). Kaito, Specimen V, Grask and Vel'Zhar use 3-4 forms. Since the second level-ups (tools/level3_forms.py) every champion that levels has at least three forms; counters are cumulative for the battle, so the second condition is a bigger number of the same counter or a new counter the levelled form keeps adding.

## Branching level-ups (level_paths)
A champion card may have `level_paths` instead of `level_up`: a list of paths, each `{id, name?, text?, counter, at_least, into, requires_power?, conditions?}`.
- The first path whose counter is reached wins (Corvin: 4 allies die -> Lord of the Fen, 4 enemies die -> the Ferryman).
- When several paths finish together, the owner chooses: a choice of kind "path" (options are the forms, plus `uid` and `paths` ids), answered with the usual "choose" action. Paths that share a counter and number always ask, so that is how "pick a form at level-up" is written (Kael).
- `requires_power`: the path is open only while the side has that power, so a constellation star (or a relic) can unlock a path (Rhoswen's Lantern Saint needs her 3-star power). `conditions`: effect-engine conditions checked with the champion as source and event unit.
- A path's form can level up again, with level_up or its own level_paths (Rhoswen -> the Unfallen -> Dawnwarden or Lantern Saint).
- The path taken is kept on the unit (`paths`) and the side (`players[p].paths`); the condition `took_path {path}` lets star powers, relics and cards react to it (Corvin's 6-star power). The champion_levels_up event and the level_up fx entry carry `path` (fx also `from` and `path_name`, for the card flip).
- AI: AIPlayer.path_score rates each form from its card data and personality; Hard also plays each pick on a copy and keeps the best position. Items on the champion carry over to every path's form. Sandbox level-up takes an optional `path`.

## Built-in statuses
Corrupted (keyword, 0.12): at Round Start, after the draw, each Corrupted unit takes 1 damage. Usually granted to enemies with grant_keyword; the AI values it on enemies and never puts it on its own units.
- Flow: repeat {times, effects} (capped at 20), sequence {effects}, choose_random {options: [[effects], ...]}.
- Victory: win_game {reason}.

## Values
Anywhere a number is expected (amount, power, health, count, times, compare sides) you can write an expression:
```json
5
{"counter": "vow_kills"}                      // this battle; built-in counters: cards_played, cards_played_round, enemy_cards_played, enemy_cards_played_round (the _round ones reset at Round Start; 0.23), ally_kills, allies_survived_damage, allies_equipped, countdowns_completed, spells_cast, allies_died, nexus_strikes, enemies_died, cards_drawn, cards_discarded, cards_created, cards_tossed, forges, foresees, blocks
{"counter": "blood_tithes", "scope": "adventure"}   // kept across battles in an adventure (also: encounters_won)
{"count": "allies"}                           // allies, enemies, hand, deck, enemy_deck, landmarks, equipped_allies, dead_allies, spell_mana, mana, gems, attackers (your units in the current attack), enemy_hand (cards in the enemy's hand; the count is public, never which cards)
{"stat": "health", "of": "chosen"}            // power or health of a target
{"round": true}   {"nexus": "own"}   {"random": [1, 3]}
{"event_cost": true}                          // cost of the event card (discarded, played, cast or created card); 0 without one
{"add": [2, {"counter": "shards_detonated"}]}  // also mul, sub, div (whole numbers), min, max
```
Example: "Deal damage equal to half the enemy's Health, at least 1":
`{"op":"damage","target":"chosen","amount":{"max":[1,{"div":[{"stat":"health","of":"chosen"},2]}]}}`

## Restrictions
`restriction`: per_round, per_game, per_adventure. Round and game limits are tracked per source (each unit separately);
adventure limits per card/power/relic id, stored in the run.

## Keywords with rules in the engine
challenger, vulnerable, overwhelm, quick_attack, double_attack, tough, barrier, spellshield, regeneration, lifesteal, elusive,
fearsome, ephemeral, fury, scout (simplified), immobile, cant_block, deep, attune, hallowed, impact, fated, corrupted. last_breath is a label.
Added in 0.15 (our own rules, not official ones):
- formidable: strikes with Health instead of Power.
- titanic: can't be Stunned or Frostbitten, and Challenger or Vulnerable can't pull it.
- brash: only units with 3+ Health can block it.
- deathless: the first time it would die, it stays at 1 Health and loses Deathless.
- spirit: can block Elusive units.
- gloom: +2|+0 while its owner's Nexus has 10 or less.
- augment: +1|+0 each time its owner creates a card.
- evolve: +2|+2 once its owner's other allies together have 6+ different keywords.
- lurk: +1|+0 in hand each time its owner attacks.
- support: when attacking, runs its on_support abilities on the ally attacking to its right.
Keyword texts are our own wording (content/base/keywords.json).

### Keyword buffs (rules version 4 = Combat.KW_RULES, overhaul Phase 3, 2026-12-06)
tools/keyword_sim.gd measured every keyword in bot battles (each follower of a champion's deck gets the keyword, against
reference rows of +1|+0 ... +2|+2); the ones far below what cards pay for them got stronger. Battles started under
rules 1-3 keep the old rules (Combat.rules; engine checks `rules >= KW_RULES` (4); an ability keyword's `abilities_before`).
Engine-run (combat.gd): Challenger strikes the enemy it pulled first (challenger_first); Fearsome needs blockers with
4+ Power and Brash 4+ Health (BLOCK_NEEDS_3); Overwhelm adds 1 to every hit on the enemy Nexus (overwhelm_extra);
Fated grows every time you target it; Hallowed gives the other allies +1|+0 for good; Lurk grows in hand and deck;
Gloom wakes at 10 or at half the Nexus maximum, whichever is higher (gloom_line); Augment +1|+1; Evolve counts its
own keywords and needs 5 (EVOLVE_KEYWORDS_3); Attune gives 2 spell mana; Regeneration also grows +0|+1; Fury +2|+2;
Formidable grows +0|+1 each strike; Vulnerable takes 1 more damage.
Ability keywords (tools/keyword_buffs.py writes text, abilities and abilities_before in every pack's keyword files):
Scout +1|+0 when it attacks, Warcry for good, Oathbound +1|+0 when it joins, Mantle takes any ally's keywords,
Martyr/Inspire also reach champions in hand, Echo of Legend +3|+3, Spellbound +1|+1, Grudge +1|+1, Momentum +1|+1,
Afterimage copy is not Ephemeral, Undertow returns any blocked follower, Pickpocket steals when it attacks, Omen draws
1 after Foresee 2; Worlds Beyond Iai 3, Psi -3|-0, Vigil +2|+2, Carrion +2|+0, Riddle as Omen.
Power Fantasy levels can also give one side keyword rules (`keyword_rules` in power_levels.json, same keys as the
keyword_rule op): Story makes your Impact, Lifesteal and Overwhelm 1 stronger, Heroic and Mythic more.

## Keywords batch 1 (stacking, champion keywords, steal, recruit, volley)
Our own keywords and rules (names, rules and wording are original):
- Stacking keywords (keywords.json `"stacking": true`) have a count on the unit, shown as "Sunder 3". Counts live in `u["stacks"]`; a card prints them with `"stacks": {"sunder": 2}` (a stacking keyword in `keywords` alone is 1 stack). A permanent `grant_keyword` adds stacks (`amount`, default 1); a temporary or equipment grant adds one while it lasts. Silence clears stacks; transform takes the new card's. `stat_per_stack` ({power, health}) gives stats per stack; `harmful` marks curses that `cleanse` removes; `ai_value` is what the AI thinks one keyword (or stack) is worth.
- sunder N: when it strikes while attacking (a blocker or the Nexus), deal N to the enemy Nexus (data abilities).
- bloom N: Round Start: +N|+N for good (data ability).
- wither N (harmful): Round Start: loses N Power and N Health for good (engine, after Corrupted).
- ember N: when it attacks, spends all Ember for +N|+0 this round (data: spend_stacks).
- brood N: when it dies, summons N base:broodling (data: Last Breath reads the stacks the unit had through ctx source_stacks).
- oathbound: when one of your champions attacks, joins the attack (engine, in _attack).
- rivalry: when summoned (and at Round Start if it has none, and when it levels up) marks the enemy with the most Power as its Rival (`u["rival"]`); strikes on its Rival deal double; when the Rival dies it gets +1|+1 (counter rivals_defeated, trigger on_rival_defeated) and marks a new one. A Rival that changes sides stops being a Rival.
- legacy: at Round End and when the battle ends, the card remembers the Power and Health the unit has above its printed stats (best seen, capped at +10 each, `Combat.LEGACY_CAP`) in `persist.legacy[base card id]`; copies summoned later in the adventure start with it.
- pickpocket: when it strikes the enemy Nexus, steal_card from the top of the enemy deck (data).
- muster: when summoned, recruit the first unit in your deck costing less than it (data: max_cost = {"sub": [{"stat": "cost", "of": "self"}, 1]}).
New ops: add_stacks {target, keyword, amount} (negative removes), spend_stacks {target, keyword, effects, always?} (removes all, then runs effects once per unit with `{"spent": true}` = the number spent), cleanse {target} (harmful keywords and their stacks, Frostbite, Stun), steal_unit {target} (Seize: take control, if you have room), steal_card {from deck|hand, amount} (Filch), recruit {count, max_cost?, subtype?} (summon the first fitting unit from your deck), volley {count, card?, power?} (summon Ephemeral attacking blades, default base:volley_blade; during your attack they join it, in your main phase they make a free attack that keeps the token, otherwise they just stay until Round End).

capture {target, holder?} (holder default self): the holder takes the target off the board and keeps it in `u["captured"]`
(a full unit dict, so it comes back as it was, minus Frostbite and Stun). When the holder dies, is recalled or obliterated the
captured units go back to their owners' boards (lost if that board is full). Counter units_captured; trigger you_capture
(event_unit = the holder). A spell captures with two picks: `{"op": "capture", "target": "chosen2", "holder": "chosen"}`.
Champion spells: card field champion_spell_of names a champion card. Playing the spell moves a copy of that champion (any of
its forms) from your deck to the top, or, when there is none in your deck, hand or board, shuffles one into the deck.
New values: `{"stacks": kw, "of": target}` (default self), `{"spent": true}`, `{"stat": "cost", "of": target}`. New conditions: source_is_attacking, event_unit_has_stacks {keyword, value}. New triggers: you_steal, on_rival_defeated, ally_gains_stacks. New counters: cards_stolen, units_stolen, recruited, volley_units, rivals_defeated, stacks_added.
`python tools/keyword_audit.py` reports keyword counts and card coverage against the target (60-75 keywords, 60-70% of units).

## Keywords batch 2 (champion keywords and more)
Original names and rules. Data keywords (keyword abilities): herald (when summoned, draw a champion from your deck: draw {champion: true}), echo_of_legend (+2|+2 when one of your champions levels up), mantle (when an allied champion dies, take its keywords and stacks with op inherit, and +1|+1), warcry (+1|+1 this round when one of your champions attacks), afterimage (when it dies, summon_copy {ephemeral, without: afterimage}), undertow (when it blocks a unit with less Power, recall it), grudge (+1|+0 when another ally dies), momentum (+1|+0 for good when it attacks), thorns N (stacking; on_struck: deal N to the striker), martyr (when it dies, champions +2|+2), scavenger (+1|+1 when an enemy dies), omen (when summoned, Foresee 2), spellbound (+1|+0 this round when you cast a spell), inspire (when summoned, champions +1|+1).
Count keywords (keywords.json `stat_from_count` {count, minus, power, health}: +power|+health per counted thing beyond `minus`): brimming (+1|+0 per card in hand beyond 3), ascendant (+2|+2 per champion level-up this battle, count "levelups").
New: ops summon_copy {ephemeral?, without?} (a copy of the event card) and inherit {target} (keywords and stacks of the unit that died; ally_dies/enemy_dies carry event_keywords and event_stacks); trigger on_struck (event_unit = the striker); condition event_card_is_champion; count levelups and counter champion_levelups; on_death abilities get event_card (the dying card).

## Target filter: with_keyword
Targeted ops damage, heal, buff and grant_keyword take an optional `with_keyword` (a keyword id): of the units the target picks, only those with that keyword are affected, so `{"op": "buff", "target": "all_allies", "with_keyword": "legacy", ...}` reads "Grant all allies with Legacy +1|+1". Granting Rivalry marks a Rival straight away (otherwise only on summon and at Round Start).

## Pack keywords (0.23)
A pack keyword can carry abilities. Every unit with that keyword runs them like its own card's abilities (limits are kept per unit and keyword), so keywords granted by effects bring their abilities along.

## Power Fantasy scaling
`damage`, `heal`, `drain` and `forge` amounts and `buff`/`buff_hand` Power and Health go through `Combat.effect_amount(player, n, ctx)`, which applies the side's Power Fantasy `effects` multiplier (and `power_effects` when the ability comes from a power or relic). Other numbers (draws, mana, counts, mill) are never scaled. Summoned units, level-ups and transforms use `Combat.stat_mult`. See src/engine/power_fantasy.gd and CONTENT_SCHEMA.md.

## Safety
More than `max_effect_steps` (2500) chained triggers from one move: the rest fades away, `chains_cut` counts it and the battle goes on (until 2026-12-24 it set `error`, which froze the battle for the player). A deck holds at most `CHIME_ROOM` (200) Chimes from rules 8. Expressions and nesting are depth-limited (8).
Unknown ops, targets, conditions or expressions set `error` instead of crashing. The schema and validator reject them before play.

## Everywhere (2026-12-07)
`buff`, `grant_keyword` and `add_stacks` take `"everywhere": true`: the effect reaches the matching units on your board
now (as before) and every matching unit card of yours wherever it is: in hand, in the deck, created or summoned
later, recalled and played again. Only permanent effects are kept (a `buff` needs `"duration": "permanent"`).
- Who it reaches comes from the target and the effect's filters: `all_allies` / `other_allies` (every unit of yours),
  `ally_champions` (your champions), or a single unit (`self`, `event_unit`, `chosen`, ...: that card and every copy
  of it), narrowed by `with_subtype`, `without_subtype`, `with_keyword`, `without_keyword` (cards in hand and deck are
  matched by their printed subtypes and keywords).
- `"scope": "adventure"` keeps it for the rest of the adventure (persist `everywhere`, carried by AdventureRun like
  the other persist parts); the default keeps it for this battle.
- Cards in hand and deck are never rewritten. Each buff is an entry in `players[p]["everywhere"]` (or
  persist `everywhere`), entries with the same filter and keyword add up (Combat.add_everywhere, at most 64), and
  Combat.summon adds them when a unit enters the board (Combat._apply_everywhere, after Power Fantasy scaling; the
  unit keeps `everywhere` = how many it took). Combat.everywhere_bonus(p, card) is what a card gets;
  Combat.shown_stats includes it, so the hand display and the AI see the bigger stats.
- Counter `everywhere_buffs` (each Everywhere buff given). Keyword `everywhere` (content/base/keywords.json) is the
  word cards use in their text and the mark that hand cards and board units carrying a buff show; no unit prints it.
- Content: `tools/everywhere_pass.py` turned ~290 player effects into Everywhere effects (see CONTENT_SCHEMA.md).
- Target `all_enemies` (Null's Unmaking, 2026-12-09): the entry goes to the OTHER side's list, so every enemy unit
  card (board now, hand, deck, summoned later) gets it; used for debuffs such as `-1|-0`. Counter `everywhere_buffs`
  then counts on the enemy side.

## Counter steps: Null's Void Shards (2026-12-09)
- Trigger `counter_added`: op `add_counter` (game scope, amount above 0) broadcasts it to the side whose count went up
  (Combat.counter_added; ctx `event_counter`, `amount`, `event_from`, `event_to`). Engine counts (`_count`) don't fire it.
- Value `{"counter_steps": "<counter>", "every": N}`: how many multiples of N the event's counter just passed
  (`floor(to/N) - floor(from/N)`), 0 when the event is another counter. Pair it with a `compare` condition `>= 1`.
- Null's level-1 power `astra_rev:power_the_unmaking`: per 3 Void Shards (counter `void`), Everywhere `-1|-0` on
  `all_enemies`; the 6-star adds `-0|-1`, the signature relic gives your champions Everywhere `+1|+1` per step.
  Tests tests/suites/null_unmaking.gd.

## Graft (expansion 1, Sola)
Op `graft {target, into}`: fuses one of your units into another. `target` is the donor (default `chosen`); `into` is the receiver (default `strongest_other_ally`). The donor is obliterated (no Last Breath, no death triggers; its equipment goes back to hand). The receiver keeps the donor's current Power and Health (damage taken off) as a permanent buff, and its keywords and stacks for good, except Ephemeral and equipment keywords. With no receiver nothing happens. Each graft adds 1 to the built-in counter `grafts` and fires `ally_grafted` (event_unit = the receiver).
New targets `strongest_other_ally` and `weakest_other_ally`: your units other than the source, the chosen target and (inside a graft) the donor.
`choose_random` takes `only_valid: true` to pick only among options whose first effect's conditions pass (Nim's Finished Thought picks a keyword it has learned).
Op `gain_gold {amount}`: adventure gold, kept in the adventure counter `gold_won` and paid by AdventureRun.finish_combat only when you win the battle (a loss drops it). Counts `gold_gained` this battle. Outside adventures it does nothing lasting.
Built-in counters `attacks` and `attacks_round` (attack declarations; the _round one resets at Round Start).

## Item rarity: Outfit, Hone and Talismans (expansion 1 batch 4, Gilda and Peregrine)
Code: src/engine/item_rarity.gd (no UI; random picks use the engine rng).
- Ladder items: a card item with `ladder` (a name its four versions share) and `upgrades_to` (the next rarity's item id). Four ladders ship in Expansion 1 (Whetstone, Gambeson, Spurs, Lantern).
- Op `outfit {target, rarity}`: gives each target unit on the board a random ladder item of that rarity (default common) that it holds no version of yet. The unit's card becomes the derived `card@item` id, so item stats, keywords and abilities work as usual; buffs, damage, granted keywords and stacks stay. A card holds 3 items at most.
- Op `hone {target (default all_allies), amount, each, all_items}`: each step swaps one item for its `upgrades_to`. Default: the single lowest-rarity item among the targets; `each`: every target gets its own steps; `all_items`: every item on every target goes up each step. Each hone adds 1 to counter `hones` and fires `ally_honed` (event_unit, `rarity` = the new rarity 0-3).
- Count `fine_items`: epic and legendary items on your units.
- Kept for the adventure: at Round End and at the end of the battle the best ladder item each card wears is stored in the player's persist `outfit`; after a won adventure battle AdventureRun puts it on one copy of that card in the deck (or raises that copy's lower version). A lower version never replaces a higher one.
- Talismans: a card with `talisman: true` drawn while you have an ally on board is used at once (its effects run, free) and you draw again; with no ally it stays in hand as a normal 0-cost spell. Opening hands and mulligans skip them (they go to the bottom). Counter `talismans_drawn`.
- Op `talisman {count, luck}`: rolls a rarity (weights 60/25/12/3 for common/rare/epic/legendary; each Luck point moves 10 of common's weight up, half to rare, 30% to epic, the rest to legendary) and grants an ally +1|+1 and 1 keyword, +2|+2 and 1, +3|+3 and 2, or +4|+4, 3 keywords and Barrier this round. Allies whose card has `talisman_magnet` are picked first, then random ones. Card field `talisman_bonus` raises the roll on that unit. Player counters change it: `luck`, `talisman_rolls` (extra rolls, the best kept), `talisman_targets` (more allies), `talisman_pity` (every Nth Talisman is at least epic), `talisman_legend_all` (a legendary also blesses every other ally). Each landing adds 1 to `talismans` and fires `talisman_rolled` (event_unit, `rarity` 0-3).
- Condition `event_rarity_at_least {rarity}`: the Hone or Talisman reached that rarity.

## Sides: Fickle and Reflect (expansion 1 batch 5)
- Keyword `fickle`: at Round Start (before Round Start abilities) each Fickle unit whose side has more units than the other crosses over (Combat.switch_side), loses Fickle (it defects once) and fires `ally_joins` (event_unit) for its new side, which also counts `units_joined`. A side with a unit whose card has `fickle_anchor: true` keeps its own Fickle units.
- Op `summon` param `side`: "own" (default), "enemy" (a gift on the opponent's board) or "fewer" (the side with fewer units; ties go to you).
- Keyword `reflect` (on_summon ability) and op `reflect {target}`: the unit casts a Reflection (card base:reflection) onto the enemy's board with its current Power, 1 Health, no abilities and Vulnerable. A Reflection never reflects. When it dies (Combat._shatter) the original, if still on its side, gains the Power and Health it had when the Reflection was cast, its owner draws 1, counts `reflections_shattered` and fires `reflection_shatters` (event_unit: the original). Player counter `small_reflections` > 0 casts them with 1 Power too (same payout).
- Target `enemy_reflections`: your Reflections on the enemy's board.

## Din and Gambit (expansion 1 batch 6)
- Din: a shared meter, `Combat.din` (-1 until something stirs the Wyrm; in CLONE_FIELDS). Once stirred, every card played adds its cost plus its `clamour` field (Hushed cards add 0; `Combat.din_of`). When a played card brings it to 20 (DIN_WAKE) the Wyrm wakes on that card's player: 6 damage to their Nexus (plus the other side's counter `wyrm_bite`), their two strongest units are Stunned, the Din restarts at the larger `din_restart` counter (default 0), the other side counts `wyrm_feasts` and fires `wyrm_wakes_on_enemy`. Op `din {amount, at_least}` stirs it and moves it, but effects stop at 19: only a played card wakes the Wyrm. Count `din`. The AI takes 8 off a play that would wake the Wyrm on itself (`Combat.din_wakes`).
- Gambit: op `gambit {pay: [effects]}` asks its player to choose one of four call cards (base:call_attack, call_spell, call_unit, call_quiet; choice kind "gambit"). The call is kept in `players[p]["gambits"]` with a snapshot of the enemy's counters `attacks`, `spells_cast`, `units_played` (new, counted in _note_play) and `cards_played`. At Round End each call that came true (Quiet: no card and no attack) runs `pay` with the Gambit's source unit, adds 1 `insight` and fires `gambit_pays`. The log never shows the call; the battle bar shows your own. The AI calls from public information (AIPlayer.gambit_call).

## Knot and Masquerade (expansion 1 batch 7)
- Knot: a derived spell "knot:<id>+<id>" built on demand by CardDB.with_knot/_build_knot (never content; content_card_ids skips it). It costs the parts' total minus 2 (KNOT_DISCOUNT), takes the slowest speed (a unit counts as slow), and its effects are the parts in order: a unit part becomes `summon` (then the unit's `knotted` effects, which can aim at target `summoned`), a spell part runs its `knotted` effects if it has them, else its own. At most one part may need a target; plain unit/spell content cards only (no champions, items, hand changes or Talismans). Op `knot {pick}` ties hand cards ("cheapest": the two cheapest; "unit_and_spell"). Playing a Knot counts `knots_played` and fires `knot_played`. Its art is its first part's.
- Masquerade (keyword, on_summon op `masquerade {target, count}`): the unit gets `count` Masks, copies of it (same card, stats and keywords, random board slots) marked `mask_of` and without abilities (Combat._queue_unit skips them; they never level up). A Mask deals no damage: it shatters when it strikes, is dealt damage or is targeted by an enemy effect (Effects._on_target), adding a `ruses` counter and firing `mask_shatters` (event_unit: the real unit). Masks leave quietly (no death triggers). Only their owner sees the UI-only keyword `mask`; the AI never reads `mask_of`. Target `all_ally_masks`, count `masks`.

## Duel and enemy-side counters (Worlds Beyond batch 2)
duel {target, fighter?, on_win?} (fighter default self): the fighter strikes the target first (non-combat damage equal to its
Power). If the target dies, the fighter wins: counter duels_won, then on_win runs with the fighter as event_unit. Otherwise the
target strikes the fighter back with its own Power. A win also fires ally_wins_duel (event_unit: the winner) on the
fighter's side. A spell duels with `{"op": "duel", "target": "chosen", "fighter": "strongest_ally"}`.
add_counter takes side "enemy": the count goes to the other player. Infest (a pack keyword planted on enemy units) uses it so its
Last Breath counts hatchings for the player who planted it.

## Cadence and Seasons (expansion 1 batch 8)
- Cadence: each player's song is the list of card types played this round (players[p]["song"]); at Round Start it becomes `song_last`. A played card is On the Beat when its type matches the type at the same place in last round's song, or when counter `beat_wild` > 0 (used up one per card). Combat._cadence runs right after the card is paid for: it sets players[p]["on_beat"] (condition `on_beat`, true while that card's effects resolve), counts `beats` and `beats_round`, fires `on_beat` (event_card) and, on the third Beat of a round, counts `drumrolls` and fires `drumroll`. Combat.would_be_on_beat(p, card) lets the UI and AI check first.
- Seasons: Combat.season is -1 until op `season` starts the Wheel (Spring, firing `season_turns`); after that Round Start turns it one step (Spring, Summer, Autumn, Winter, shared by both players), counting `seasons_turned` and firing `season_turns` for each player. Op `season {amount}` starts the Wheel, or turns it `amount` steps when it is already running. Condition `season_is {season}`, count `season` (0-3, -1 not started). season is in CLONE_FIELDS.

## Ghost revives (Worlds Beyond batch 4)
revive takes `ephemeral: true` (the allies come back Ephemeral) and `keep: true` (a ghost: the dead card stays in the grave,
so the same ally can return again later). Madame Ottilie's Seance uses both.

## Tithe, shattered gems and refusing death (Worlds Beyond batch 5)
- `tax {cards, amount}`: cards in the enemy's hand (a hand selector read on the enemy side: hand, hand_units, hand_spells,
  random_hand_card, newest_hand_card, costliest_hand_card) cost `amount` more for this battle. Counter `tithed` counts the cards.
- `shatter_gem {amount}`: the enemy loses mana gems, never below 1; mana above the new gem count is lost too.
  Counter `gems_shattered`. Vizier Teremun uses both.
- Trigger `ally_refuses_death` (event_unit: the ally) fires when Deathless keeps an ally alive; counter `refused_death`.

## Boss loot (2026-12-05)
steal_card `from: "loot"` takes the boss loot card (card field `loot: true`) out of the enemy deck; nothing when there is none.
Any stolen loot card is remembered in the thief's persist `loot_stolen`, and an adventure keeps it after a won battle.
- 0.36: draw {champion true, unless_in_hand true} draws nothing when a champion card is already in that hand. The level reward power base:power_champions_call ("start every battle with your champion in hand") uses it at the first Round Start (restriction per_game 1), after every Game Start power, so a 5-star power that already drew the champion is not doubled.

## The Astralab court (tools/astralab_court.py, 2026-12-05)
Words added for the fifteen court champions of the Torment, Eternal Light and Revelation packs (tests/suites/court_engine.gd):
- `discard` and `shuffle_into_deck` take `side: "enemy"`: your opponent discards (counter `enemy_discards` for you, trigger `enemy_discards`), or the cards go into their deck. `shuffle_into_deck` `within: N` puts each card among the top N.
- `steal_unit` with `until: "round_end"` borrows a unit: it fights for you and goes home at Round End (`Combat.return_borrowed`; a unit with no room at home is lost). Counter `units_borrowed`. `mark`: a keyword the unit wears this round (Puppet).
- Follower targets: `strongest_enemy_follower`, `weakest_enemy_follower`, `random_enemy_follower`, `weakest_ally_follower`, `weakest_other_follower` (not the source, nor a copy of its card), `strongest_ally_follower` (never champions).
- `nexus_damaged` fires for the side whose Nexus took damage, with `{"event_amount": true}` = the damage. Counters `nexus_hits` and `nexus_hits_round`.
- Healing a Nexus past full counts `nexus_overhealed` and fires `nexus_overheals` with the extra as `event_amount`.
- `you_heal` carries the healing done as `event_amount` (event unit -1 when it was your Nexus).
- Hex cards (card field `"hex": true`) planted in the enemy deck go off when drawn: their effects run for the planter (the drawer's opponent; `enemy_nexus` is the drawer's Nexus), counter `hexes_burst`, trigger `hex_bursts` for the planter, and the drawer draws again. Opening hands put them at the bottom.
- Chimes (card field `"chime": true`, Celandine Galefair, Expansion 1) ring the moment you draw them: their effects run for the drawer (Combat.ring_chime: counters `chimes_rung` and `chimes_rung_round`, trigger `chime_rung` with event_card = the Chime), then the drawer draws again, but only while a card that is not a Chime is left in the deck (a deck of Chimes never decks you). Opening hands put them at the bottom. Card field `chime_pull: N` (Celandine's Chime has 1): a drawn Chime also pulls N more Chimes from random places in the deck and rings them (pulled ones pull nothing). Chimes are shuffled in one by one at random places; Chimes that end up next to each other ring together, because each replacement draw is the next card. `shuffle_into_deck` also takes `together: true` (every copy goes in as one stack at one place). Op `ring` {count?, all?} takes Chimes from your own deck (top-most first) and rings them without a replacement draw. Tests: tests/suites/chimes.gd.
- `execute` {amount, per_kill}: kills each enemy with `amount` Health or less (counter `executions`), then runs `per_kill` once per executed unit (event_unit).
- A Barrier that breaks fires `on_barrier_break` on the unit and `ally_barrier_breaks` for its side (counter `barriers_broken`).
- `swap_stats` (Invert): Power and Health trade places (damage healed, this round's buffs folded in; a 0-Power unit dies). Counter `inverts`, trigger `you_invert`.
- Targeted ops accept `without_keyword` (skip targets with it) and `count_as` (a counter that rises once per target reached).
- Values `{"nexus_max": "own"|"enemy"}`, `{"event_amount": true}`, `{"mod": [a, b]}`; count `enemy_hand`; hand selector `costliest_hand_unit`.
- A keyword with `"hand_growth": {power, health, cost, counter}` makes cards in hand that print it grow at Round Start after the draw (counter default `gestated`).

## Siege, Fleeting and unit subtypes (overhaul Phase 1, 2026-12-06)
- **Siege** (keyword, spells): a spell whose pick is `enemy_unit` or `any_unit` may also pick the enemy Nexus.
  A card item with `"keywords": ["siege"]` and `applies_to` spell adds it (items now give spells keywords too).
  Play actions and the stack name the Nexus pick by the number `Combat.nexus_id(side)` (-10 for side 0, -11 for
  side 1; -1 still means "no target"); `Combat.nexus_target` turns it into "nexus0"/"nexus1" for the effects, so
  `{"op": "damage", "target": "chosen"}` hits the Nexus. Effects that only work on units do nothing to a Nexus.
  Thomas's rule: Nexus aim is a card ability or a card item, never a star power, relic or adventure power.
- **Fleeting** (keyword, hand): `{"op": "create", "card": ..., "fleeting": true}` (or `Combat.create_in_hand(p, id, true)`)
  makes the copy Fleeting: a hand mark `,f1` in the derived id (`CardDB.with_fleeting`, `is_fleeting`) that hand
  changes keep. At Round End (before spell mana is banked) every Fleeting card still in hand fades: removed, not a
  discard (no discard triggers), counter `fleeting_faded`, fx `{"t": "cards", "how": "fade"}`. A Fleeting unit that
  is played drops the mark and keeps its other hand changes. Use it for cards made again and again (Round Start makers).
- **Unit subtypes**: the list is content kind `subtypes` (content/base/subtypes.json: id, name, plural, regions, text;
  plain lowercase ids shared by every pack, a pack may add its own `subtypes.json`). Engine words:
  `with_subtype` / `without_subtype` on targeted ops (damage, heal, buff, grant_keyword... any op in TARGETED_OPS),
  value `{"subtype_count": id, "in": "board"|"enemies"|"hand"|"deck"|"dead"|"landmarks"}` (default your board; "landmarks" counts your landmark row, The Void War's Rifts),
  hand selector `"cards": "hand_subtype:<id>"`, `draw` with `"subtype"` (first card of it in the deck), card field
  `target_subtype` (a unit pick only takes units of that subtype), and the existing `event_card_subtype` condition,
  Recruit and Conjure. `Combat.has_subtype(u, id)`. The studio picks subtypes from a list (param kind "subtype").
  `python tools/validate_content.py` refuses any subtype a bundled card or effect uses that is not listed.

## Keyword rules (overhaul Phase 1 part 3, 2026-12-06)
`{"op": "keyword_rule", "keyword": k, "rule": r, "amount": n, "on": "allies"|"enemies"}` twists how a keyword works
for one side for the rest of the battle (relics, powers and items fire it at Game Start or on summon). It adds n to
`players[p]["kw_rules"][on]["k.r"]`; the engine reads `Combat.kw_bonus(u, "k.r")` = the owner's "allies" rule plus
the other side's "enemies" rule. Rules (vocabulary.gd KEYWORD_RULES): impact.damage, corrupted.damage, wither.amount,
gloom.power / threshold / spell_damage, tough.amount, fury.power / health, lifesteal.extra, regeneration.grow,
overwhelm.extra, vulnerable.damage, frostbite.damage, stun.damage, ephemeral.power, barrier.power,
`<any stacking keyword>.stacks` (each time stacks are added, n more), and spells.damage (your spells' damage and
drain; spells run with ctx "spell"), spells.double (your spell damage x2 after spells.damage), buffs.stay (your allies' round buffs and non-harmful round keywords become permanent), nexus.shield (adds n Heart Shield to the Nexus, players[p].heart_shield) and nexus.tough (the Nexus takes n less from every hit, Combat.damage_nexus). New engine-run keyword twists: add the rule to KEYWORD_RULES and read kw_bonus.

## Star power words (overhaul Phase 2, 2026-12-06, tools/star_rewrite.py)
- Keyword rules `frostbite.shatter` (a Frostbitten unit that is dealt any damage dies; Combat.damage_unit) and
  `deep.threshold` (Deep works with n more cards left in the deck; Combat._deep_bonus).
- `{"op": "echo", "trigger": t, "amount": n}`: from now on this side's `t` events go off n more times (each reaches
  units, landmarks, powers and relics again; Combat._broadcast, at most Combat.MAX_ECHO = 2 repeats). Stored in
  `players[p]["echo"]`. Param kind "trigger" (any trigger name, validator and studio).
- `max_power` (a value) on targeted ops: only units with at most that much Power (Mordaunt's 6-star stuns every enemy
  under your Dread).
- `{"op": "share_keywords", "target": ..., "with_subtype"/"with_keyword": ...}`: every matching unit gains the
  permanent, non-harmful keywords any of them has (not Ephemeral, not stacking ones).
- `{"op": "mirror_strongest", "target": t, "with_subtype"/"with_keyword": ...}`: the target's Power and Health rise to
  those of the strongest other matching unit on its side, and it gains that unit's keywords.

## Gap check fixes (rules 3, 2026-12-06)
- Op `unequip {target, into}` takes a unit's equipment off. `into`: "hand" (default, back to its owner's hand), "destroy" (gone) or "steal" (into the hand of whoever ran the effect). The unit loses the equipment's stats, keywords and Forge, so it can die of lost Health. Card target kinds `any_equipped_unit`, `ally_equipped_unit`, `enemy_equipped_unit` pick only units that carry equipment. The AI scores it (ai_player._score_op).
- Op `summon` also places landmarks (param kind `board_card`: a unit or a landmark card); `side` works the same.
- Improve instead of stacking (2-star tools, 2026-12-10, tools/star_tools.py): op `create` takes `improve_cost`, `improve_power` and `improve_health`; when you already hold a card with the same base, that copy changes instead (cost only while it costs more than 0, stats only on units) and nothing new is created. Op `summon` takes `improve_power` and `improve_health`; when your board already has that unit, every copy there gets the buff instead and nothing is summoned. Without these params both ops work as before.
- Counter `spells_cast_round`: spells you cast this round (resets at Round Start, like `attacks_round`). Use it for "storm" cards (a copy per spell this round) and "cast two spells this round" rewards.
- Rules 3 (Combat.RULES 3, gated with rules_at_least(3), older battles replay as before): a copied spell keeps every pick of a multi-target spell (spell_cast carries `event_targets`; picks that are gone drop out, the copy fizzles only when none is left), and a Nexus at 0 ends the game between two triggers of the same chain (Combat._resolve_events checks the winner after each ability). The combat trick rule is in GAME_RULES.md.

## Words for the 63 new champions (2026-12-07, tools/champions63/)
- Base keyword `rampage` (Combat._strike_attacker / _rampage): when the attacker kills its blocker, the damage left
  over hits the strongest other living enemy (as much as it takes to kill it); what is still left goes on to the Nexus
  only if the attacker also has Overwhelm. Counter `rampage_damage` counts the spill (fx "zap" from attacker to victim).
- Targets for the line (the board keeps play order, left to right; Combat.neighbour_ids): `neighbours` (the units
  either side of the source), `event_neighbours` (either side of the event unit), `chosen_neighbours` (either side of
  the chosen unit), `leftmost_ally`, `rightmost_ally`, `centre_ally` (the middle one; left of centre on an even board).
- Count `strong_allies`: your allies with 5 or more Power (Mighty).
- Region loyalty (Allegiance): condition `event_card_region {region}` (the event card prints that region), value
  `{"region_count": region, "in": "board"|"hand"|"deck"|"dead"}`, and counter `played_<region>` (lower case, spaces
  as underscores, e.g. `played_iron_dominion`; Combat.region_counter) for every card played that prints a region.
- Counter `nexus_strikes_round`: allies' Nexus strikes this round (resets at Round Start; Bloodrush).
- Batch 2 (Frostmere, Cinderholt; tests/suites/champions63_engine2.gd):
  - Op `saga` (Saga): cast the last spell you cast this round again, free, on the same targets (Combat.sing_saga;
    players[p].saga is set after each cast and cleared at Round Start). The copy never counts as a cast, and a Saga
    is sung once: a second `saga` in the same round does nothing. Counter `sagas`.
  - Targets `frostbitten_allies`, `stunned_allies` (your own Frostbitten / Stunned allies; Slumber).
  - Condition `source_has_status {status: frostbitten|stunned}`: the source unit is Frostbitten / Stunned now.
  - Condition `top_card_type {card_type}`: the top card of your deck is that type (Augury; false on an empty deck).
- Batch 3 (Gearhaven, Starweald, Thornwild, Hollowfen, Saltspire; tests/suites/champions63_engine3.gd):
  - Counter `different_cards`: +1 the first time each card (by base id) is played this battle (Exhibit;
    Combat._recap_play).
  - Op `gain_gem` now counts `gems_gained` (real gems only) and turns gems past 10 into the counter `rings` (Rings).
  - Op `swell {amount}`: raises your Nexus and its maximum by the amount (Swell, usually with `{"event_amount": true}`
    on `nexus_overheals`). Counters `swells` (times) and `swelled` (total).
  - Op `iterate {keyword, power, health}`: every unit with that keyword (printed) in your hand and deck gets
    +power|+health (Prototype; deck cards become derived ids through CardDB.with_mods). Counter `iterations`.
  - Op `copy_to_hand` takes `fleeting: true` (Rebuke: a Fleeting copy of the enemy's spell).
  - Op `mill` takes `wash_up: true`: each milled unit is summoned on your side as an Ephemeral copy (Flotsam).
    Counter `washed_up`. card_curve values it at 1.6 per card; `side` defaults to "enemy" in the engine, but write it
    out, because card_curve reads a mill without `side: enemy` as milling yourself.
- Thyra (2026-12-07, tools/champions63/b8_thyra.py, tests/suites/thyra_thaw.gd):
  - Trigger `on_stacks_gone` (ctx `keyword`): a unit's last stack of a keyword is gone (Combat.add_stacks). A Sleeper's
    wake ability uses it with the condition `{"stacks": "expansion1:thaw"} <= 0`, so losing another keyword's last stack
    never wakes it, then transforms itself into its giant.
  - keywords.json `loss_counter`: every stack of that keyword a unit loses adds to its owner's counter (Thaw ->
    `meltwater`). Melt = `add_stacks` with a negative amount on `all_allies` `with_keyword` Thaw.
  - Op `mill` takes `bottom: true` (Bury: cards leave from the bottom of the deck, fx "cards" how "bury", counter
    `cards_buried`) and `leave` (a value: never takes the deck below that many cards; the AI counts only what goes).
  - Op `damage` takes `spare_allies: true`: units of the caster's own side take none of it but still count as surviving
    damage (Combat.spared_hit: on_survive_damage, ally_survives_damage, counter allies_survived_damage). Tough and
    Barrier do not stop that.
  - Storm needs no op: a Storm spell's effects are followed by `repeat {times: min(spells_cast_round, 3)}` of the
    same effects (the spell's own cast is counted after its effects, so spells_cast_round is the other spells).

## Words for the new Astralab champions (2026-12-07, tools/champions63/astra_*.py)
- Trigger `on_damaged` now carries `event_amount`: the damage the unit really took (up to its Health). Shackle
  (astra_torment) uses it to hurt the Shackled unit's own Nexus by the same amount.
- Last Breath echoes: `echo {"trigger": "on_death"}` repeats a dying unit's Last Breath like any other echo
  (Combat.MAX_ECHO caps it); Last Breath abilities get `event_equip` (the equipment the unit carried).
- Op `pass_equipment {target (default strongest_ally), power, health}` (Reliquary): in a Last Breath, the equipment
  the dying unit carried leaves its owner's hand again and is equipped to the target, which also gets +power|+health.
  Counter `equipment_passed` (level-ups).
- Keyword field `"recur": true` (Recur): a follower (never a champion) with that keyword goes on top of its owner's
  deck when it dies instead of the graveyard (players[p].recurring remembers it); when that card is drawn (not in the
  opening hand) it is summoned at once if there is room. Trigger `ally_recurs` (event_unit, event_card), counter
  `recurs`. Never put Recur on a champion: the engine ignores it there.
- `obliterate` takes `max_power` like kill/stun (only targets with at most that much Power).

## Balloons (The Hollow Carnival, 2026-12-07)
Op `balloon` {target?, card? (default beyond:balloon), count?}: summons a Balloon token (card field `balloon: true`, 1|1 Ephemeral). With a target, the Balloon copies each target unit (Combat.make_balloon stores `pop_of`; a Balloon of a Balloon copies nothing). When a Balloon dies it pops (Combat._pop, from _check_deaths): counter `pops`, fx keyword "balloon", the copied card's own `on_summon`/`on_play` abilities run again for its owner (keyword abilities such as Pop itself do not, so a Pop unit never loops), then the side trigger `balloon_pops` (event_card = the copied card, or the Balloon). Pack keywords on the same set: Asleep (harmful: stunned at Round Start, wakes on damage or 1 in 3 at Round End), Strongman (Power rises to Health this round on attack/block), Swallow (stacking, spent at Round End on the enemy Nexus). The vocabulary also lets `transform` and `steal_unit` take `max_power`/`with_subtype` and `kill` take `with_subtype` (the target filter in Effects.run already applied them; the Godot pack loader refused them). Tests: tests/suites/champions63_carnival_engine.gd.

## Carried treasure (2026-12-07)
Side config `treasure` (a card id, level ids like `base:loot_x^5` included) marks the treasure the player carries.
At the start of Round 3 (Combat.TREASURE_CALL_ROUND), once per game, if that card is neither in hand nor already
played, it is drawn from the deck. Level-10 treasures (TreasureLevels) carry an Echo effect: a `create` of the
"^10c" copy when played.

## Hellforged Arms (Hellbreak pack, 2026-12-07)
- Op `throw_equipment {thrower (default self), target (default strongest_enemy), bonus?, into? (hand|destroy), keep?, then?}`:
  each thrower (one of your units carrying equipment) throws it at the target for the equipment's Power (+Forge) +
  bonus (Power Fantasy scales it). `then` runs once per unit hit with `event_unit` = that unit and `event_card` = the
  equipment. The equipment then leaves the thrower (`into`, default back to hand, where the usual once-a-round lock
  applies) unless `keep` is true or one of its keywords is defined with `"return_on_throw": true` (it flies back).
  Counter `throws`, side trigger `ally_throws` (event_unit = the thrower, event_card = the equipment). In a spell use
  `targets: ["ally_equipped_unit", "enemy_unit"]` with thrower `chosen` and target `chosen2`.
- Op `equip_from_hand {target (default self), pick costliest|cheapest|random, subtype?}`: puts an equipment card from
  your hand on each target ally for free (never the same card it already wears, never a copy already played this
  round). The equipment it replaces goes back to your hand; each replacement counts `equip_swaps`. The new
  equipment's `on_equip` abilities and `ally_equipped` fire as for a normal play.
- `on_equip` and `ally_equipped` now carry `event_card` = the equipment, so `event_card_subtype` can tell guns from
  blades. Value `{"stat": "equipped", "of": target}` is 1 when that unit carries equipment, else 0.
  Tests: tests/suites/hellbreak_engine.gd.

## Armed bombs (Ottoline Tickwell, Expansion 1, 2026-12-07)
- Keyword field `"plant_when_drawn": true` (expansion1:armed): a **landmark** card with that keyword plants itself on
  its owner's board the moment it is drawn (not in the opening hand or a mulligan), if there is room. It still counts
  as a draw (`card_drawn`, `enemy_draws`) and adds counter `bombs_planted`. With no room it goes to hand as usual,
  unless the player's counter `bombs_go_off_when_jammed` is above 0: then it goes off at once (its own `on_countdown`
  abilities run, counters `countdowns_completed` and `countdowns_round` rise, `ally_countdown_completes` fires).
- `ally_countdown_completes` now carries `event_card` (the landmark that finished). Counter `countdowns_round` is
  how many of your countdowns ended this round (reset at Round Start).
- Op `copy_landmark {target}`: plant a copy of that landmark on your side with the same countdown left (no copy
  without room). Targets: `chosen` with card target `ally_countdown` / `ally_landmark`.
- A Chain (a bomb going off advances `all_ally_landmarks` 1) is finite: every bomb that ends is destroyed, and each
  draw takes a card out of the deck. Tests: tests/suites/ottoline_bombs.gd.
- Target `soonest_ally_landmark` (2026-12-08, Thomas): your other landmark closest to going off (lowest countdown above
  0; ties: the oldest; never the source itself). Every Ottoline charge has `on_summon` advance_countdown on it, so a
  bomb that is planted (drawn, played from hand or made) ticks the next one down 1, and a new bomb can set off the one
  before it.

## Discord and Distorted copies (Annis Blackmere, Expansion 1, 2026-12-08)
- Op `discord {amount?, fighter?, rally?}` (Sow Discord): the fighter (default `strongest_enemy`) makes a free attack
  on another random enemy, and that enemy strikes back if it lives. Both are enemy units, so your own units never
  take damage. `fighter: "all_enemies"` makes every enemy strike another random enemy in turn, with no strike back
  (Blood Feud, the 6-star). One enemy alone has nobody to fight. `rally: true` also gives you a free attack (off by
  default). Counter `discord_double` (4-star Mirror Law) makes the fighter strike twice before the strike back. A
  kill counts `discord_kills` (a LEVEL_COUNTER) and fires trigger `discord_kill` with event_card set to the dead
  unit's card and event_unit set to the unit that killed it.
- Op `distort {item, of?, onto?, into?, count?, ephemeral?}`: a copy of an enemy unit's card wearing `item` (Annis's
  `expansion1:item_distorted`: +2|+2, a random keyword, and it attacks its original at once when it comes into play).
  `of` is a target spec (default `strongest_enemy`, `event_unit` for "the enemy that attacked") or `event_card`.
  `onto` is `hand` (the default), `board` (summoned), `self` (the unit with this ability turns into the copy) or
  `unit` (each of your units named by `into`, a target spec such as `chosen` or `weakest_ally_follower`, turns into
  it). Your champions never turn into copies. A unit that turns runs its When summoned effects again (the item's
  attack included; Combat.queue_summon_effects). The copy unit remembers the uid it copied in `copied_from`. `ephemeral: true` (board only) gives the summoned copy
  Ephemeral; Annis's Distorted item then kills an Ephemeral copy right after its attack, so it never holds a slot. Champions are never copied, and a copy's own
  distort effects (When summoned, Last Breath) do nothing, so copies never chain (Annis mirror matches end).
- Target `copied_enemy`: the enemy in `copied_from` while it lives, else the strongest enemy whose base card is the
  same as this unit's card (CardDB.base_of). The Distorted item runs `duel {target: copied_enemy, fighter: self}`.
- Trigger `enemy_attacks` (2026-12-08): fires on the defending side for each enemy that attacks (event_unit is the
  attacker), after the attacker's own `ally_attacks`. Annis copies every enemy that attacks you with it.
- Since the 2026-12-08 rework (Thomas: "Not each other") no card of Annis uses `discord`; the op stays in the engine.
- AI: `_score_op` scores discord (the strongest enemy's Power while there are two enemies) and distort. Tests:
  tests/suites/annis_discord.gd.

## Design-space mechanics (20 Expansion 1 champions, 2026-12-08)
Broad ideas from other card games rebuilt under our own names and rules (tools/champions63/<champion>.py).
- Regalia (Aurenne): one crown on the table (`Combat.regalia`, -1 nobody); op `claim_regalia`; the holder draws 1 at
  Round Start; a Nexus strike steals it. Condition `holds_regalia {side?}`, triggers `regalia_claimed`/`regalia_lost`.
- Op `ripen {amount}` (Mabyn): your stacks, countdowns and champion level counters each go up by amount.
- Op `coalesce {target, copies?, keyword?}` (Hettle: 3 copies; Merrit's Kindred: copies 1): the unit takes in that
  many other copies of itself (Power and Health add up), becomes its card's `coalesce_into` if any; counter
  `coalesced`, trigger `ally_coalesces`.
- Op `reprise {pick, count, amount}` (Pascal): a spell you cast this battle (players.spent_spells) returns as a
  Fleeting copy costing amount less; counter `reprise_discount` adds to the discount. Rules 6 (Combat.SPILL_RULES):
  spells that Reprise are passed over, so free copies can no longer loop through the deck.
- Trigger `on_strike_unit` (Bane, Sorrel): the unit struck an enemy unit (event_unit is the struck unit).
- Values `{"countdown": ...}` and `{"hand_distinct": subtype}` (Halja's five Key Shards).
- Op `fuse {host: [card ids], partner}` (Partners, Orsolya and Imre): your ally whose base card is in host takes in
  the partner's Power and Health; the partner is obliterated. Counter `fused`, trigger `partners_join` (event_unit:
  the host).
- Op `harmonize {total, card}` (Aurick): your cheapest followers until their costs reach total are obliterated and
  `card` is summoned; nothing happens if they fall short. Counter `harmonized`.
- Op `amalgam {count, card}` (Ondine): the newest `count` followers in your graveyard come back as one `card` with
  their summed Power and Health and printed (non-stacking) keywords. Counter `amalgams`. Rules 6: one fallen follower
  is enough (it takes up to `count`); before, fewer than `count` did nothing.
- Op `bide {card, rounds}` (Wilmot): the card waits that many Round Starts (players.biding), then goes off for free
  (units summoned, landmarks placed, spell effects run; Combat._free_play). Counter `bided`.
- Op `spillover {below, count?}` (Ivo): a random non-champion deck card costing less than below is played for free
  (a spell that needs a target goes to hand). Counter `spillovers`. Rules 6: a copy is played and the deck card
  stays (before, it left the deck), and cards that Spill over themselves are not picked (no endless chain).
- Card field `surge: N` (Ivo): when played, if you can pay N more, you do and condition `surged` is true for its
  effects. Counter `surges`. A play action with `"surge": false` skips the extra cost (the battle bar's SURGE chip,
  main.surge_off); missing means true, so older saved moves replay the same. Card field `shoulder: N` (Hilde): costs 1 less per ally on your board, up to N
  (Combat.play_cost).
- Edgeplay (Dace): condition `played_from_edge` (the card was the leftmost or rightmost in hand); hand cards
  `hand_edges`. Counter `edge_plays`.
- Terrain (Raskol): a landmark with subtype `terrain` buries every other Terrain on both sides when placed. Counter
  `terrains`.
- Crew (Hilde): a stacking pack keyword whose `on_stacks_gone` ability removes Immobile. Since 2026-12-08
  `Combat.add_stacks` queues `on_stacks_gone` before the last stack is erased, so a keyword's own ability runs too.
- Signature Move (Ilyo): a champion card field `move {name, cost, text, effects}` gives its side the action
  `{"type": "move", "player": p}` while that champion is on the board: once a round (op `extra_moves {amount}` adds
  uses), in your main phase with an empty stack, paid in mana, resolved at once (you keep priority), no target.
  `Combat.can_move/move_of/moves_left`, counter `moves`, trigger `signature_move` (event_unit: the champion). The
  battle bar shows it as MoveChip. AI: `_move_option` (normal) and a look-ahead option (hard).
- Snares (Brea): a spell with card field `snare` (`enemy_attacks` or `enemy_plays`, optional `snare_type`
  unit/spell) is set face down in players.snares when played (no stack, you keep priority; op `set_snare {card}`
  sets one from an effect; at most `Combat.MAX_SNARES` = 3). The first matching snare springs when the enemy makes
  that move: its effects run with that event's `event_unit`/`event_card`. Counters `snares_set`, `snares_sprung`,
  trigger `snare_sprung`. Hidden: `AIPlayer._simulate` clears the other side's snares in its look-ahead copies.
- Op `unweave {max_cost?}` (Cyrene): the newest spell of the other side on the stack (costing max_cost or less)
  leaves it without resolving. Counter `unwoven`.
- Veiled (Maelis): a unit card with field `veil {cost, as}` is summoned as its `as` stand-in (a 2|2 Veiled Figure)
  holding the real card in `u.veiled_card`. At Round End (before unspent mana becomes spell mana) each one whose
  unveil cost you can pay from unspent mana turns face up (`Combat.unveil`: transform, keeps damage and buffs), then
  its `on_unveil` abilities run; trigger `ally_unveils`, counters `veiled`, `unveils`. Op `unveil {target}` turns
  them up for free. Only the owner's screen names the real card (main._tile_info subtitle).
- Tests: tests/suites/mechanics_batch1..3.gd, design_space_batch1..2.gd.

## The Forgotten One (2026-12-09, pack `forgotten`)
- **Spots** (Juleth, Jarek's Rugs): `mark_spot {side: own|enemy (default enemy), at: next_empty|all_empty|random_empty, count, target, keyword, keep}` marks board positions with a keyword. A mark under a standing unit springs at once; one on an empty position waits in `players[side].spots` until a unit arrives there (Combat.summon -> `_spot_arrival`). Springing grants the keyword (a stack if stacking), runs the unit's `on_spot` abilities (the keyword's own abilities do the work), counts `spots_sprung` for the marker and fires `spot_springs` for them. A sprung mark is gone unless made with `keep` or the marker has counter `spots_keep`. Count `spots` = marks on the enemy side.
- **Notebook** (the Professor): with counter `notebook_open`, every keyword on an enemy unit that comes into play goes into `players[p].notebook` once (counter `studied`). Op `study {target}` (default all_enemies) reads units now. Op `grant_studied {target, count, duration}` hands out random Notebook keywords the target lacks (never harmful ones or Combat.NOT_GIVEN). Count `notebook` = Notebook size.
- **Antidote**: a keyword with `"antidote": true`. When its unit fights, its foe loses every keyword in the Antidote side's Notebook, for good (counter `antidotes`).
- **Shy**: a keyword with `"no_attack": true` keeps its unit from attacking (Combat.can_be_attacker); it still blocks.
- **Growing up**: `transform {keep: true}` keeps every keyword and stack the unit had as well as the new card's (Evelune).
- Target `strongest_ally_follower` (your strongest non-champion unit).

## Playstyle swaps (2026-12-18, tools/champion_swaps_list.py)
- `nexus_damaged` now also carries `noncombat` (condition `damage_is_noncombat`): false for strikes in combat (unblocked,
  Overwhelm excess) and Impact, true for every other hit (spells, abilities, burn). `Combat.damage_nexus(p, amount,
  noncombat = true)`.
- Trigger `enemy_nexus_damaged`: the other side hears every hit on its opponent's Nexus, with the same `event_amount`
  and `noncombat` (Tamsin's Backlash: count non-combat damage, every 3 hits all enemies).
- `inherit {target, helpful}`: with `helpful: true` the target takes only keywords a unit may be given (no harmful
  keywords, no Antidote, nothing in Combat.NOT_GIVEN such as Ephemeral or Vulnerable). `on_kill` and a won `duel`'s
  `on_win` now carry the loser's `event_keywords` and `event_stacks`, so Vorath keeps what he kills.
- `equip_from_hand` takes `pick: "newest"` (param kind `equip_pick`, Vocab.EQUIP_PICKS): the card that just came
  to hand, so a `create` before it equips exactly that card (Orla's rack).
- Patterns used without new words: a rotating Round Start gift (`compare {"mod": [{"round": true}, 3]} == n`, Orla's
  rack), a spell that grows all adventure (`add_counter {scope: "adventure"}` read back with `{"counter", "scope":
  "adventure"}`, Ash Ledger), a double that joins the attack (`volley` with the unit's own card and
  `power: {"sub": [{"stat": "power", "of": "self"}, 2]}`, Lyss), Dusk (`ally_summoned` with
  `cards_played_round >= 2`, Koharu).

## Taps in old battles (src/engine/timing.gd)
Perfect timing (3.0 and 3.1) was taken out on 25 Dec 2026. Only for battles saved or recorded with it, a side's config may
still carry `timing`: `{"good": [percent, least], "perfect": [percent, least]}` and the pass that starts a fight
`"timing": [2, 0, 1]` (one result per pair of `Combat.attacks`: 0 none, 1 good, 2 perfect). Never give it to a new battle.

## Ultimates and Chains (2026-12-22, src/engine/heroics.gd, assets/heroics/heroics.json)
A side's battle set-up may carry `ultimate` {name, text, how, need, charge {trigger: points}, effects, card} and
`chains` [{at, text, effects}]; without them nothing changes, so old saved battles replay as before.
- The Ultimate charges when an event in `charge` happens for its side (any trigger word, or `mana_spent` once per mana a
  card cost). At `need` points the side with priority may take the action `{"type": "ultimate", "player": p}`: free,
  Burst speed, once a battle. State: `players[p].ult` (the set-up plus `points`, `used`). fx: `ult_ready`, `ultimate`.
- A chain step pays when the side plays its `at`-th card of the round (counter `cards_played_round`). fx: `chain`.
- `Heroics.ultimate_for(champion)` = the core of its playstyle + a twist of its region. A new region needs a `twists` row.
- `legal_actions` lists the action when it can be taken: tools and AIs that walk the list must accept it.
- An Ultimate may also carry `start` (percent charged at the start), `uses` (times a battle, default 1) and `guard`
  (extra pips it takes off a guard): what upgrades add (`Heroics.grown`, heroics.json "upgrades").
- Break the boss (src/engine/boss_guard.gd): an enemy side may carry `guard` {pips, hit_percent, hit_min, ultimate, more}.
  Chain steps with `guard`, hits on its Nexus of at least hit_percent of its maximum (never under hit_min) and the other
  side's Ultimate take pips off. At 0 it is broken until the round ends (no plays, moves, Ultimate or attacks; it still
  blocks), the other side gets the attack token, and next round the guard is back with `more` pips more. State
  `players[p].guard`; fx `guard`, `guard_break`, `guard_back`; counter `guard_breaks` (of the side that broke it).
- Team Ultimates (2026-12-25, src/engine/team_ult.gd, assets/heroics/team_ultimates.json): a side with an `ultimate` may carry
  `team` {lead (champion kind), partners: {champion kind: {name, card, need, charge, how, move {id, name, text, effects, guard}}}}
  (`TeamUlt.config(db, lead champion, deck, upgrades)`; absent = none, so saved battles replay). A partner charges like the
  Ultimate of its own playstyle, only while it is on the board. When the Ultimate is ready, the partner is full and both stand,
  the Ultimate's action may carry `"with": <champion kind>`: the pair's move happens instead (`legal_actions` lists both).
  Moves go by the two playstyles (21, either way round) plus the twist of each region; `need` and the extra guard pips are in
  the JSON. State `players[p].team` (partners plus `points`); fx `partner_ready`, `team_ready`, and `ultimate` with `with`,
  `pair`, `move`; counter `team_ultimates`. Target `team_champions` = the two of them; op `strike_together` {target}: both
  strike each target, or the enemy Nexus with `enemy_nexus`.
- Wild monsters (src/engine/monster.gd): a battle's config may carry `monster` {id, name, short, card, power, moves, share, min,
  bite, arrives, gold}; Combat.monster adds state ("coming", "here", "slain"), hp, max, hit, rage, turn, hunters, hurt, by.
  Action `{"type": "hunt", "player": p, "on": bool}` is free and not in legal_actions (the AI asks AIMonster). Damage dealt by a
  hunting side to the other Nexus (Combat.damage_nexus with `by`) goes to the monster first. Its own hits are plain damage with
  no source. fx `monster_come`, `monster_act`, `monster_bite`, `monster_hit`, `monster_slain`; counter `monsters_slain` (of the
  side that slew it). Its power joins that side's powers and its round_start and game_start abilities go off at once.
- Giant bosses (src/engine/giant.gd): an enemy side may carry `giant` {id, name, tear, wear, gold, parts: [{id, name, power,
  share, plating}]}; the parts' powers must also be in the side's `powers`. Action `{"type": "aim", "player": p, "part": i}`
  (-1 = the core) is free, keeps priority and is in `legal_actions`: tools and AIs that walk the list must accept it.
  Damage to that side's Nexus (Combat.damage_nexus) goes to the aimed part first. State `players[p].giant`; fx `part_hit`,
  `part_break`, `giant_topple`; counter `parts_broken` (of the side that broke them).
- Battles with a mission (src/engine/mission.gd): the battle config may carry `mission` {kind hold|escort|ritual|gate, goal,
  rounds, waves, wave_from, wave_every, ...}. State `Combat.mission` {count, state open|won|lost, hp, max_hp}. Doing it wins
  the battle for side 0; strikes at side 0's Nexus hit the caravan while it stands. Fx `mission` (how: step, hit, wave,
  beast, won, lost).

## Last stand (2026-12-22, src/engine/last_stand.gd, assets/heroics/heroics.json "last_stand")

A side's battle config may carry `last_stand` {might, champion, draw}; absent = none, so saved battles replay as they were.
- Every defeat goes through `Combat.declare_winner` or `Combat._check_winner`, and both ask `LastStand.saves`: a new way
  to lose a battle must too. Combat.stand_side is the side in its final round, -1 otherwise.
- The fatal blow makes the stand "due": the Nexus holds at 1 and what is going on (a fight, the stack, a choice) plays
  out; then `_settle` ends the round and the next one is the final round. Round End effects of that round still happen.
- In the final round `power_of` and the damage and drain of effects that hit the other side are multiplied by `might`.
- `_end_round` gives the battle to the other side when the final round ends without a winner.

## The eight small lands (2026-12-22, src/engine/small_lands.gd, src/engine/card_rewrite.gd)
Ten champions, one rule each. All of it is off until a card or power of theirs turns it on, so older battles replay the same.
- Domino (Dominy): card field `tumble` (effects): they happen when the card is played and once more when the next card is.
  Op `tumble` {count, newest} sets the last cards of the round off again. State `players[p].line`; counter `tumbles`;
  trigger `card_tumbles`; fx `tumble`.
- Everburn (Averil): op `overcharge` {toll}: the Ultimate can be used again and again, every use after the first costs
  `toll` Nexus health (0 = free). Op `charge_ultimate` {amount} (percent). Trigger `ultimate_used`, counter `ultimates`.
- Batter (Gudrun): op `raise_guard` {amount} puts a guard bar before the enemy Nexus (a boss keeps its own), `batter`
  {amount} wears it down, `steal_power` {count, otherwise}. A power stolen in an adventure is yours for the run. Breaking
  a guard already gives you the attack token, so never add Rally to a "Guard broken" ability. Trigger `guard_broken`,
  counters `guard_breaks`, `powers_stolen`; fx `power_stolen`.
- Bribe (Cosimo): card field `bribe` N: playing it pays N gold of your purse (the run's gold in adventures, 15 elsewhere),
  condition `bribed`. A play may carry `"bribe": false`. Op `fill_purse`; counters `bribes`, `bribe_gold`; fx `bribe`. A
  lost battle gives the gold back.
- Two Thrones (Eirlys): op `second_throne` {percent} or card field `thrones` (percent, for a deck that holds it): a second
  Nexus. Action `{"type": "throne", "player": p}` (once a round), op `change_throne`, `heal_throne` {amount, raise}. You lose
  only when both have fallen. Condition `on_throne` {seat}; triggers `throne_changed`, `throne_falls`; fx `throne`.
- Rewrite (Osbert): op `rewrite` {rewrite, ask, newest, side}: a card in hand gets an ink item and its text changes with it
  (bigger numbers, everyone, twice, or smaller for the enemy). Choice kind `rewrite`; trigger `card_rewritten`; fx `rewrite`.
- Climb (Maddoc): card field `climbs` N (+ `climb_growth` [power, health]): the unit starts at the bottom of the deck, moves N
  cards up each Round Start, grows, and bursts onto the board from the top. Ops `climb` {amount}, `herd` {card, count, same};
  trigger `beast_bursts`; counters `climbs`, `bursts`; fx `climb`.
- Sodden (Mudge): value `{"copies_in_deck": <card id>}`, trigger `card_shuffled_in` (once per card).
- Gentle Soul (Wendell): card field `calms` {power, health}: at Round End the champion goes back to its first form and keeps
  that much per level it had climbed. Op `boil_over` counts as a level-up. Trigger `on_calm`.
- Living Keep (Berengar): op `arm_nexus` {power, keyword}: the Nexus strikes back at attackers and joins your attacks; op
  `nexus_strike` {target}. Trigger `nexus_strikes_unit`, counter `nexus_blows`; fx `keep`.

## Card fusion (2026-12-22, src/engine/fusion.gd)
- A fused card is a derived id: `<leading card>@<its items>@fused:<other card>&<its items>`. CardDB builds it on demand; it counts as the
  leading card everywhere (`base_of`), and level-ups, recalls, copies, saves and frozen battles carry it like any item.
- Card field `fused` = the other card's id. Abilities and effects that came from the other card carry `fused: <card id>`, so the
  Balanced card sheet scales each half by its own entry.
- Ability field `aim`: one target word per pick (`strongest_enemy`, `strongest_enemy_follower`, `self`, `weakest_other_ally`,
  `strongest_other_ally`, ...). Combat.aim_targets resolves them when the ability fires and puts them in `chosen` /
  `chosen2` / `chosen3`, so a spell's effects work unchanged inside a unit, equipment or landmark. No rolls: the AI asks it too.
- Ability field `spell: true`: its damage counts as spell damage. Only Fusion writes these fields; they are not for content files.

## Choose one and star meters (2026-12-24, tools/star_dynamic)
- `{"op": "choose_one", "options": [[effects...], [effects...]], "labels": "Name: rules\nName: rules"}`: its player picks
  which list of effects happens; the rest of the ability waits for the pick (choice kind "mode", Combat.ask_mode, answered
  with a "choose" action). One line of `labels` per option. The AI takes the option that scores best on the board
  (AIPlayer._pick_mode); prestige tiers never repeat a pick and raise each option's own words. The panel shows the picture
  of the power that asks.
- Meters: "every nth time" stars add 1 to a counter of their own (`<champion>_<word>`) and act on trigger `counter_added`
  with `{"counter_steps": counter, "every": n} >= 1`. `counter_added` only fires for counters raised by op add_counter,
  never for the engine's own counts (blocks, spells_cast...). PlaystyleCounters.meters shows them under your deck pile
  ("Masterwork 3/5", the nearest to going off first).

## Star sets (2026-12-24)
- Trigger `count_raised` {event_counter, event_from, event_to, amount}: any counter of this side went up, whoever raised
  it (engine counts too, unlike `counter_added`). Read it with the value `{"counter_steps": <counter>, "every": n}`:
  how many times the counter passed a multiple of n just now ("Every 5 kills, ...").
- Target `reached`: the units the effects before it in the same list reached ("Deal 2 to a random enemy and stun it").
- Value `{"stat": "equipped", "of": <target>}`: 1 when that unit carries equipment (a unit that just died: when it did).
- Condition `event_unit_subtype {subtype}`: the event's unit itself. For `ally_kills` the event card is the unit that was
  killed, so "When a Knight kills an enemy" must ask this one, not `event_card_subtype`.

## Enemy plans (2026-12-25, src/engine/enemy_plans.gd)
A boss's battle config may carry `plans` (written by src/adventure/plans.gd, frozen with the battle; absent = none):
`{first, every, vulnerable, slack, list: [{id, name, art, move, answers, percent / least / n, asks}], waves, giant}`.
- Round `first`, then every `every` rounds, the next plan of the list is announced at the end of Round Start
  (`players[1].plans.now`) and lands at the start of the next round. A move that would do nothing is passed over.
- Moves: storm (all your units), strike (one unit), quake (your Nexus, leaves 1), giant, swarm, charge, mend, bind
  (stun), frost, leak (mana). Numbers are a percent of what stands on the table, with a least.
- Answers: nexus (damage), kill, board (units you have), cards (played), shield (no Nexus damage this round), mark (the
  hunted unit has Barrier, or stays out of every fight). The first answer of the plan that is possible is asked.
- Met: nothing lands, side 0 counts `plans_stopped`, and the enemy Nexus takes `vulnerable` percent more damage until
  the end of the round the move was meant for. Half met: the move lands at half strength.
- Fx `{"t": "plan", "how": coming | step | stopped | full | half | gone}`. Public information only.

## Turn the tide (2026-12-25, src/engine/turn_tide.gd)
Your side's battle config may carry `tide` (assets/heroics/heroics.json, frozen with the battle; absent = none):
`{from, every, most, draw, mana, strike_percent, behind: {dire, low, gap, hurt, army}}`.
- At the end of Round Start, from round `from`, at most `most` a battle and `every` rounds apart: if side 0 is badly behind
  (`behind()`: how full both Nexuses are and how strong both boards), one goal for this round is rolled from the kinds that
  can be done now and weren't the last one: kill (enemy units), strike (damage to their Nexus), block, cards (played).
- Done: at once draw `draw` (never from an empty deck) and get `mana` back, what finds no empty gem goes to spell mana;
  side 0 counts `tides_turned`. Missed: nothing. None while a boss's plan is coming, the boss is Vulnerable, or in a last stand.
- Fx `{"t": "tide", "how": set | step | done | missed}`. The enemy's AI doesn't play around it.

## Two champions on one side (2026-12-25)
- A side's battle config `open_champion`: [card ids]. The opening hand, also after the swap, always holds one of them (without one, its costliest card is swapped for the first of them in the deck; no random draw). Absent = nothing changes, so saved battles replay.
- The second champion of such a run needs `pair_need` points for the Team Ultimate (assets/heroics/team_ultimates.json) instead of `need`; the number is frozen in the side's `team` config like any partner's.
- Fx-free counters: Combat keeps what each champion kind of side 0 did (`deed`: dmg, kills, levels, plays, ults) for the victory page. No rule reads it.

## Playing as a boss (2026-12-25, src/engine/enemy_plans.gd, src/adventure/lair_run.gd)
Side 0 may carry `plans` too, with `"chosen": true`: then nothing is announced by itself, the player picks. Those are schemes.
- Action `{"type": "scheme", "player", "id"}` (in `legal_actions`, free): announces one of the list, only as your first move of
  a round, from round `first`, then every `every` rounds. It lands at the start of the next round like any plan.
  Sent again with another id while one is on its way it is a bluff: costs `bluff` mana, once a scheme, and the answer the
  hero worked towards is void. `EnemyPlans.why_not(c, side, id)` says why one can't be announced ("" = it can).
- Stopped by the hero: nothing lands and YOUR Nexus takes `vulnerable` percent more damage for a round.
- Triggers `scheme_announced`, `scheme_bluffed`, `scheme_landed`, `scheme_stopped` (yours) and `enemy_schemes` (the opponent
  announced one: the heroes' powers use it). Counter `schemes_landed`.
- Keyword rules `reign.hit_cap N` (no hit deals more than N to your units), `reign.nexus_cap N` (nor to your Nexus),
  `reign.free_cards N` (your first N cards each round cost 0). Only powers of `lair:` use them.
- Effect param `min_power`: only targets with that much Power or more (the other way round from `max_power`).
- Side config `called: [card ids]`: cards of the deck that are drawn by themselves, one a round (the heroes you corrupted).
