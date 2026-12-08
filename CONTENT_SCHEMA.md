# Content schema (version 1)
Machine-readable: content/schemas/cards.schema.json. IDs are `pack:name` and must stay stable. 0.2 only adds fields and values; 0.1 content stays valid.

Files: each kind loads from `<kind>.json` and then from every `<kind>/*.json` fragment in the same pack folder, in name order (same format, ids unique across all files). New batches should use their own fragment file so parallel branches do not edit the same file.

## cards.json
All: id, name, type, cost. Optional: text, token, subtypes (0.12; up to 4 lowercase words such as "soldier", shown on the card and checked by the event_card_subtype condition), art (0.12; {motif, hue}: one of crown, flame, eye, skull, gear, wave, snowflake, horns, blade, spiral, sun, helix, maw, banner, anvil, moon, mirror, lantern, claw (0.16), and a hue 0-359 for the painted scene).
| type | required | optional |
|---|---|---|
| unit | power, health (1+) | keywords, stacks {stacking keyword: count}, abilities, champion, level_up {counter, at_least, into} or level_paths [{id, name?, text?, counter, at_least, into, requires_power?, conditions?}] (branching level-ups, see EFFECT_ENGINE.md) |
| spell | speed, effects | target, targets (2-3 target kinds, picked in order; effects use chosen, chosen2, chosen3, all_chosen), champion_spell_of (a champion card id) |
| equipment | power, health (0+) | keywords, abilities |
| landmark | - | abilities, countdown (1+) |

Any card may also have `reward_pool: true` (joins every adventure's default card pool, rewards and shops, while its pack is on; packs' general cards use it) or `support_of: <champion id>` (that champion's own card: in card pools only while the champion is the run's main, second or support champion, and with adventure setting `champion_card_chance` (percent, default 50) one card of each offer is one of them). Adventures can opt out with `open_card_pool: false`. Champions can list `reward_cards` (card ids, usually the cards cut from their starting deck by tools/smaller_decks.py): they join the card pool while that champion is in the run and count as its own cards for `champion_card_chance`. Champions can also list `unit_items` (card item ids): every unit picked up in that champion's runs (card rewards, boss loot, shops) arrives with one of these items instead of a random item of its rarity (AdventureRun.roll_unit_item; Hinako Sorano's Devotee's Charm).

Spell targets: any_unit, ally_unit, enemy_unit, any_landmark, ally_landmark, enemy_landmark, ally_countdown.
Level-up counters: self_kills, ally_kills, allies_survived_damage, allies_equipped, countdowns_completed, spells_cast, allies_died, nexus_strikes, enemies_died, cards_drawn, cards_discarded, cards_created, cards_tossed, forges, foresees, blocks (0.15), grafts, attacks, attacks_round, spells_cast_round (rules 3), gold_gained (expansion 1), hones, talismans, talismans_drawn (expansion 1 batch 4), or any custom counter name (lowercase letter first, then a-z, 0-9, _; up to 40 characters) that add_counter raises. A levelled form may level up again.

Effect params added in 0.15: cards (hand pick: hand, hand_units, hand_spells, hand_champions, random_hand_card, newest_hand_card, costliest_hand_card), item (item id), pick (cheapest, costliest, random), max_cost (value), subtype (text), card_type (unit, spell, equipment, landmark). Card ids may not contain "@" or "~" (those mark derived cards).

## items.json (0.13)
id, name, rarity, text, applies_to (any of unit = followers, champion, spell, equipment, landmark). Optional: champion (only that champion's card), power, health, cost, countdown (-9 to 9; countdown only for landmark-only items), keywords (units and equipment), abilities (not on spell items), effects and cast_again (spell-only items), archetype (0.30: a free-text playstyle tag such as frostbite, self_damage, spells, equipment, landmarks, swarm, revive, deck_burn, discard, elusive, universal). Pictures: art/items/<id>.jpg (shown as an icon on item offers).
Items batch 2 (2026-12-06) fields, all optional: fit rules (CardDB._item_fit) `subtypes` [ids] (the card must be one of them; unit and champion items) and `fits` [enemy_target (the spell picks an enemy or any unit, so Siege can aim it at the Nexus), ally_target, damage (an effect deals damage)]; offer rules (AdventureRun.why_no_item_offer / item_weight, the same as the power rules) `champions` [ids] (only offered when one of them is your champion, the second or a support), `requires` [{deck: tag, at_least}], `synergy` {deck, at_least, times} and `weight` (0 = never offered at random). Archetypes never offered at random (AdventureRun.ITEM_NOT_OFFERED): upgrade, burden, bonus_star, star_signature. Items may hand out pack keywords of their own pack. Spell items whose effects name "chosen" need `fits` enemy_target or ally_target.
Item lists elsewhere are {card, item} pairs: champion level_rewards reward.items, constellation node effect.items, encounter player/enemy items, adventure enemy items (every copy of that card gets the item). Adventures: stop type "item", reward choose "item", pools.items (default: all items), shop config items (default 1) and item_pool; prices item_common/rare/epic/legendary.

## Other files
- decks.json: id, name, cards {id: copies}. Optional: champion (must be in the deck), format. `format: "starter"` marks an adventure starting deck (10-40 cards); other decks must have exactly 30.
- powers.json: id, name, rarity, text, abilities.
  - Adventure power rules (powers batch 1, all optional; src/adventure/adventure_run.gd "power rules"):
    - `universal: true`: joins every adventure's power pool by itself (an adventure can set `"universal_powers": false` to keep only its own list).
    - `champion` (or `champions`: [ids]): only offered when one of them is your champion, the double-mode second champion or a support champion. Star powers keep `kind: "star_power"` and are never universal.
    - `requires`: list, all must hold: `{"power": id}`, `{"any_power": [ids]}`, `{"deck": tag, "at_least": n}` (deck cards whose type, keyword, stacks, subtype or ability text names the tag, e.g. "spell", "elusive", "frostbite", "landmark"), `{"powers_at_least": n}`.
    - `excludes`: [power ids] that block this one (checked both ways).
    - `weight`: multiplies the adventure's rarity weight (default 1; 0 = never offered at random). `synergy`: `{"deck": tag, "at_least": n, "times": x}` multiplies the weight when the deck fits.
    - `stack`: how many copies you may hold (default 1). Each copy fires on its own with its own use limits.
    - `on_gain` / `after_win`: `{gold, heal, max_nexus, rerolls, revives}` applied when taken / after each battle you win (per copy). A power with one of these may have no abilities.
    - `archetype`: a tag for reports and filters (same tags as relics and items).
    - Powers batch 3 (2026-12-06): `synergies`: [synergy bucket ids] (content/base/synergies.json); the offer weight is x2 when one is a bucket of the run's champions, x3 when one is a champion's main bucket. `boss_offer: true`: x4 on the reward of a boss fight (or a Nightmare elite), x0.15 on every other offer (game-breaking legendaries). `after_elite` / `after_boss`: like `after_win`, paid only for those wins. `run`: `{price_percent, heal_percent, reward_options, gold_percent}` adds to the run's rules (shop prices, healer healing, choices per reward, reward gold) per copy, on top of curses (AdventureRun.run_rule). A power with only these may have no abilities.
- encounters.json: id, name, description, seed, player/enemy {deck, nexus, powers, personality}. The UI picks a new seed and ignores `seed`.
- keywords.json: id, name, text; optional abilities (every unit with the keyword runs them), stacking (a count per unit), harmful (Cleanse removes it), ai_value (AI worth per keyword or stack), stat_per_stack {power, health}, board_fx (the look units with it show on the battle board, one of the looks in src/ui/keyword_fx.gd LOOKS, e.g. "mist", "gilded", "bubble", "halo"; base keywords have theirs in KeywordFx.STYLES); loss_counter (a counter name: every stack of the keyword a unit loses adds 1 to its owner's counter, e.g. Thaw -> meltwater); abilities_before `{"rules": n, "abilities": [...]}` (the abilities a changed keyword had before rules version n, so older saved battles replay the same; tools/keyword_buffs.py writes them).
- pack.json: manifest (not read by the game yet).
- adventures.json: see below.

## adventures.json (added in 0.3)
| field | meaning |
|---|---|
| id, name, description, difficulty | display |
| champions | starter deck ids the player may pick |
| start | {nexus, gold, powers, nodes: [start node ids]} |
| pools | named lists of ids. `cards` and `powers` are the defaults for rewards and shops |
| prices | card_base, card_per_mana, power_common/rare/epic, removal (gold) |
| power_weights | rarity -> weight for power offers |
| healer_amount | default heal for healer nodes |
| enemy_powers | optional powers given to every enemy (adventure mutator) |
| unlock | (0.17) {adventures_won: n, completed: [adventure ids]}; locked until both are met (sandbox ignores it) |
| region, nightmare, art | (0.17) display: region name, Nightmare tag (bool), art {motif, hue} |
| any_champion | (0.23) true: every loaded champion can take this adventure (pack champions too); `champions` is then optional |
| mutators | (0.17) {enemy_powers, player_powers, enemy_nexus (added to every enemy), enemy_items [{card, item}]}; 0.22: ai_level (easy, normal, hard) for every enemy |
| nodes | list of nodes (below) |

Node: id, type, name, x (column), y (row), next [node ids; empty = final node], description.
Types: encounter, elite, boss (need `enemy`), champion (0.18: support champion choice; reward {choose: "champion", count, copies, pool}), shop (`shop` {cards, powers, card_pool, power_pool}), healer (`heal`), card, power, gold (use `reward`), event (`event` {text, options, art}: `art` names a scene picture art/scenes/<art>.jpg, packs use "<pack>:<id>" and art/scenes/<pack>--<id>.jpg; without one the event shows art/scenes/event.jpg; a healer can name one with `art`, else art/scenes/healer.jpg), upgrade, removal (`removals`), treasure (see below).
- enemy: deck or cards, nexus, powers, personality, items [{card, item}]; 0.17: gems, spell_mana, hand [card ids], board [card ids]; 0.22: ai_level (easy, normal, hard; overrides the player's Enemy AI setting). 2026-12-04: personality is one of aggressive, defensive, control, combo, midrange, landmark, equipment, champion, boss (adapts to the damage race and reads its deck) or auto (reads its deck); optional ai_weights {aggression, safety, board, cards, removal, hold, landmark, equipment, champion, spells, chump, landmark_cap: number 0-6} tunes it (src/ai/ai_personality.gd).
- 0.28 battle setup (encounters and the sandbox): `first` on the encounter: 0 (you attack first, the default), 1 (the enemy does) or "random" (decided by the seed). `no_shuffle: true` on a side keeps that deck in list order, top card first.
- reward: gold, heal, max_nexus, cards [ids], powers [ids], choose ("card", "power", "relic", "item", "champion" or "upgrade"), count, pool, copies (champion cards added by a support champion, 1-3, default 2), min_rarity (common, rare, epic or legendary: power and relic choices only offer that rarity or better).
- Map stops (2026-12-04): `upgrade` (choose one of `count` (3) deck cards, each with an upgrade item that fits it; upgrade items are items with `"archetype": "upgrade"`, or the adventure pool `upgrades`; they never appear as ordinary item rewards), `removal` (remove up to `removals` (1-5, default 1) cards for free; never the champion, and the deck keeps at least 10), `treasure` (its `reward`, or by default 30 gold and a choice of rare or better powers).
- Secret stops: any node may have `secret` {elites (elite battles won), gold (gold held), powers (powers held), nexus (Nexus health), visited [node ids completed]}. It is hidden on the map and cannot be entered until every condition holds; the map shows a hint while one is hidden. Frostmere's secret boss (s1) appears after both elite battles.
- pools: a pool named `champions` limits support champion offers (default: every champion except yours and any already in the deck).
- start: revives and rerolls can also be set here (added to the champion's level bonuses).
- event option: label, cost {gold, nexus}, reward.
The validator rejects unknown ids, broken links, unreachable nodes and routes that loop.

### Adventure flow, enemy effects and enemy growth (2026-12-04)
- Standard structure (src/adventure/adventure_structure.gd, `check`/`apply`; every base adventure and generated map has it): the run starts at one `power` stop (`boon0`, "Starting Boon"), whose routes lead only to battles (one battle you cannot skip), each of which leads only to one `champion` stop (`ally0`). A mid-boss is a `boss` stop with stops after it; its reward gives a champion item and a power. At least one `item` stop has reward `target: "champion"`. The studio map editor lists what a map is missing and has a button that adds the opening and mid-boss rewards.
- reward `target`: "" (any card) or "champion" (item offers only go on your champion cards, yours and your supports').
- reward `support_items`: items on each support card a support champion brings (default 1, 0 for none). Rolled with the offer (offer `support_items` {champion id: [[card, item], ...]}) so the reward screen shows them.
- reward `then`: another reward object that opens after this one's choice (taken or skipped) at the same stop, e.g. `{"gold": 25, "choose": "item", "target": "champion", "then": {"choose": "power"}}`.
- enemy `effect` on a battle stop: a power id, or "none". Without one, the stop rolls an effect from the adventure's `node_effect_pool`, else from every power with a `node_effect` block. The roll uses the run seed, floor and stop id (stable, nothing saved). Adventure `node_effects: false` rolls none.
- power `node_effect`: {nodes: [encounter, elite, boss], weight (0-100, default 1)}. Base effects are content/base/powers/node_effects.json (tools/node_effects_batch1.py), all `"weight": 0` so they are never player rewards.
- adventure `enemy_scaling`: {per_power, per_support, per_item, max}, percent of each enemy's Nexus added per power held, support champion and card item in the run, capped at `max` (defaults 4, 6, 2, 60; `{"max": 0}` turns it off). AdventureRun.enemy_nexus_bonus; the map shows "(+N for your strength)". Optional `enemy_scaling.stats_from_powers` {start, per, max, stats, effects, gems} (off unless set; both Nightmares use the defaults 3.5, 4, 1.1, 0.9, 0.45, 2): x = clamp((powers held - start) / per, 0, max); enemy unit and champion stats x(1 + stats·x), enemy effect numbers x(1 + effects·x), and round(gems·min(x, 1)) extra starting mana gems unless the foe sets `gems`. It multiplies the Power Fantasy enemy numbers (Combat side `power_mult`).

### Foes, enemy tuning 2 (overhaul, 2026-12-06)
- content kind `foes` (`content/<pack>/foes.json` or `foes/*.json`; base: content/base/foes/foes_batch1.json from tools/foes_batch1.py): `{id, name, description, archetype (one of src/adventure/foes.gd ARCHETYPES: horde, frost, pyre, giants, raiders, arcane, grave, blood, bastion, clockwork, forge, wild, legion, hex, hunters), tiers [min, max] (0-20; Nightmares count difficulty + 3), stops ["encounter"|"elite"], cards [12-40 ids] or deck, powers [ids], personality, ai_level, ai_weights, weight (0-20, default 1), gems, hand, board, regions}`.
- When a run starts (and on every new floor or chapter) AdventureRun.cast_foes rolls a foe for each encounter and elite stop and writes the result into the run's own map (`map_nodes` / `generated`), so the roll is saved and stable. The stop keeps its Nexus, effect, loot and items; the foe brings its deck, AI, powers (before the stop's own) and its name/description. The authored enemy stays in the draw (2 picks). Foes from the adventure's regions count 3x.
- foe `style`: optional player-facing line (at most 120 characters) shown instead of the archetype line (pack foes use it). Pack foes: content/packs/<pack>/foes/foes_pack1.json from tools/foes_packs.py; a rolled pack foe stores the stop's own enemy as `fallback` (used when the pack is off).
- stop enemy `foe`: a foe id that always replaces the authored enemy; `fixed: true`: never rolled. Adventure `foes: false` turns rolling off (the guided tutorial does); `foes: "region"` (pack roads) rolls only foes whose `regions` hold the adventure's region, or when none fit, foes of the adventure's own pack (id prefix).
- `enemy_tuning` (AdventureRun.ENEMY_TUNING = 2, frozen in run.state.combat): enemy Nexus = authored x NEXUS_MULT (encounter 1.5, elite 1.6, boss 1.7) + curse/mutator Nexus, growth per power 8% up to 150%, and a "threat" from powers held in every adventure (THREAT; Nightmares NIGHTMARE_THREAT; same fields as stats_from_powers). A battle saved before this (history but no key) keeps version 1 numbers.
- adventure `enemy_scaling.nexus` {encounter, elite, boss} (0.1-10) replaces the multipliers; `enemy_scaling.threat` replaces the threat block (version 2). The old `stats_from_powers` block is read only by version 1 battles.
- power `node_effect.only: "nightmare"` (used only in Nightmares, where it replaces the general pool when any fits) and `node_effect.since: N` (only for battles at enemy tuning N or later). Enemy foe powers are ids `base:foe_*`, weight 0, never offered to players.

## relics.json, champions.json, progression.json (0.4)
- relic: id, name, rarity (common/rare/epic/legendary), text, abilities (same as powers). Optional: champion (only that champion may equip), stackable, archetype (0.30, same tags as items).
  Overhaul relics (2026-12-06, tools/relics_batch2.py): `universal: true` joins every adventure's relic offers by itself (after the adventure's own pools.relics); `requires` [{deck: tag, at_least: n}] keeps a relic out of offers until the run deck holds that many tagged cards (AdventureRun.why_no_relic, same tags as power synergy); `synergy` {deck, at_least, times} and `weight` work as for powers (weight 0 = never offered); `after_win` and `start_bonus` {rerolls, revives, max_nexus, gold, ...} as for powers. Legendary universal relics are never in ordinary offers: a Nightmare final boss or any secret boss adds a choice of 3 (reward `choose: "relic", min_rarity: "legendary"`, AdventureRun.legendary_relic_stop), and the Weekly Cache's top tier (450 embers) holds one. One legendary relic may be equipped per champion.
- champion: id, name, card (champion card), region (one of the nine base regions for base champions), homeland (optional flavour: where in the region the champion comes from), description, starter_deck, progression (template id), signature_relic, unlock {adventures_won, champion_level {champ: level}}, level_rewards [{level, reward, text}]. Optional profile (Champions page tags, roster filters, studio champion editor; src/content/champion_filters.gd): playstyle (one category: aggro, midrange, control, combo, tempo, ramp), themes (list from swarm, growth, spells, equipment, defence, removal, death, sacrifice, evasion, engine, alt_win), difficulty (beginner, intermediate, expert). Bundled champions get them from tools/champion_profiles.py; without them the game guesses from the champion card. Synergies (2026-12-06): synergies [1 to 3 bucket ids from kind "synergies", main one first]; card rewards, shops and support champion offers favour what fits them. Bundled champions get them from tools/synergy_buckets.py (TABLE); without them the game takes the two buckets most of the starting deck fits.
- Champion (champion editor, 2026-12-04): optional champion_spell (a spell card id) and forms (up to 8 extra unit cards the champion can turn into with Transform, beyond its level-up forms). Level rewards: level 2-50, reward keys as constellation star effects. Pack export files (format "poc-pack") may carry "images": {"images/<name>.<ext>": base64}; import writes only valid pictures up to 8 MB.
- progression template: id, name, max_level, base_relic_slots, xp_to_next [XP from level n to n+1, one per level], rewards [{level, reward, text}].
- Level reward keys: max_nexus, start_gold, heal_bonus, relic_slots (max 3 total), powers, cards (added to the starting deck), relics (granted once when the level is reached).
- adventures: `champions` lists champion ids; `xp` {per_win, completion}; reward `choose` may be "relic" (pool `relics`).

- 0.18: champions can list `support_cards` (up to 6 card ids) that join the deck with the champion when it is picked as a support champion. Level rewards and constellation star effects can give `revives` and `rerolls`. Profiles keep `relic_builds` {champion id: [{name, relics}]}.

## constellations.json, economy.json (0.6)
- constellation: id, name, champion, default (bool), nodes [{id, name, kind star|bonus|regional|custom, star (1-6), x, y, requires [node ids], cost {currency: amount}, effect (same keys as level rewards), replaces (node id)}].
- Currencies: fragments (per champion), wild_fragments, star_crystals, nova_crystals, gemstones, stardust.
- Bonus-star run effects (2026-12-06, src/progression/star_effects.gd; also allowed in level rewards): `acquire_items` [{bucket (synergy id, optional), item}] gives cards of that bucket gained during the adventure the item when it fits the card type; `support_items` [item ids] go on the champion card copies of every support champion that joins; `perks` {card_options, power_options, item_options, support_options, support_item_bonus (0-3 each), shop_discount (5-50 percent)} change offers and prices. A node may carry a `text` line shown above its effect lines. tools/bonus_stars_pass.py writes the five bonus stars of every constellation (Blessing: item on the key starting card; Bounty: reroll + perk; Discovery: acquire_items; Wonder: a `kind: "bonus_star"` power; Legend: a champion item on your champion and supports). Items with `archetype: "bonus_star"` never appear as random item rewards.
- economy: id, name, multiplier (currencies, 1-100), xp_multiplier (champion XP, 1-100, default 1; base:economy_test "Testing (x50)" sets both to 50), per_battle_win {currency: n}, default_rewards {win, loss}, adventure_rewards {adventure id: {win, loss}}, wild_fragment_substitute. An adventure may carry its own `rewards` {win, loss} (2026-12-06, pack adventures: a base economy entry cannot name an adventure from a pack); the economy's adventure_rewards entry wins over it, and default_rewards is the last fallback. A win or loss bundle may also list relics: ["relic id"] (0.14; relics are granted on a win). Packs can carry economy profiles and the studio Rewards tab edits them.
- powers: star powers use kind "star_power" and champion.
- Signature star items (overhaul Phase 2, 2026-12-06): a champion's 5-star node effect has `items: [{card: <champion card>, item: <pack>:sig_<champion>}]`; those items (`<pack>/items/star_items.json`, written by tools/star_rewrite.py) carry `archetype: "star_signature"`, `champion` and `applies_to: ["champion"]`, and are never offered as rewards.

## quests.json, legend.json (0.19)
Quest: id, name, text, period (daily, weekly, monthly or achievement), stat, target, optional champion and adventure (only runs with that champion or in that adventure count), reward {legend_xp, any currency, relics [ids]}, optional order (achievement sort).
Stats (counted when an adventure ends): adventures_played, adventures_won, nightmares_won, battles_won, elites_won, bosses_won, gold_earned, cards_added, items_added, powers_gained, supports_recruited, relics_found, champion_levels.
Champion quests pay "fragments" as that champion's fragments; without a champion they become wild fragments. A champion or adventure quest only rotates in once it is unlocked.
legend.json (base only): {id: "base:legend", max_level, xp_to_next [per level], xp {adventure_won, adventure_lost, per_battle_win}, rotation {daily, weekly, monthly: quests shown}, rewards [{level, reward {currencies, relics}, text}]}.
Profiles keep `goals`: {legend_xp, lifetime {stat or stat@champion or stat@adventure or stat@region:<region> or stat@mode:<mode id>: total}, periods {daily/weekly/monthly: {key, quests, progress, claimed, picks {quest id: picked value}, rerolls}}, achievements [claimed ids]}.

Quest fields added in the quests and achievements batch 2:
- Stats (vocabulary.gd GOAL_STATS): besides the run stats, `modes_won` (runs won in a game mode), battle stats counted from every battle against the AI (`cards_played`, `spells_cast`, `champion_levelups`, `nexus_strikes`, `units_destroyed`, `blocks`), `single_battles_won` (Play local and tournament battles), `tournaments_won`, Girlfriend mode's `gf_adventures_won`, `gf_hearts` (enemy units beaten), `gf_saves` (Heart Shield saves), `gf_auto_picks` (Pick for me) and `gf_hints_taken` (Posy's suggestions followed), `pet_pats` (times you tapped your pet, src/progression/pets.gd), `pets_adopted` (pets adopted for Pet Treats), and profile stats read live, achievements only (`champion_level`, `stars_unlocked` (bought stars only), `champions_unlocked`, `legend_level`, `endless_floor`, `regions_won`).
- `region` (a champion region) or `mode` (a mode id): only runs and battles with a champion of that region, or in that mode, count. Not combined with champion or adventure.
- `each_champion: true` (achievements without a champion): a template; every champion, including pack champions, gets its own achievement "<template id>@<champion id>". Names and text use {champion}. An explicit achievement with the same stat, target and champion replaces the generated one.
- `pick` ("champion", "region" or "adventure"; daily, weekly and monthly only): when the period starts, the seed picks an unlocked champion, a region of an unlocked champion, or an open adventure (not a Nightmare). Names and text use {champion}, {region}, {adventure} (and {mode}).
- `weight` (1-100, default 1): how likely the quest is to come up. `weekdays` (daily only, ["mon".."sun"]): offered only on those days.
legend.json `schedule`: {reset_hour 0-23, week_start "mon".."sun", daily, weekly, monthly (quests shown, replaces `rotation`), rerolls {daily, weekly, monthly: swaps per period}}.

## modes.json (0.20, base only)
Mode: id, name, description, kind (random, daily, weekly, monthly, boss_rush, endless, draft, double, nightmare_week, trial), picks and champion_copies (draft), order, difficulty (1-5: which adventures supply enemies), columns (5-12), seed ("day", "week" or "month": the map comes from the date), attempts (per day, week or month), unlock {adventures_won}, enemy_power_pool + enemy_powers (how many to pick), player_power_pool + player_powers. `art` (optional): a screen background id (art/backgrounds/<id>.jpg) for the mode's picture; by default one per kind (menu_screens MODE_PICTURE).
Since the modes batch (2026-12-04):
- `mutators` {enemy_powers, player_powers, enemy_nexus, enemy_items, ai_level} and `start` {nexus, gold, revives, rerolls (whole numbers, may be negative; a run never starts below 0 or 1 Nexus), powers}: rules every run of the mode has, merged into the adventure (powers added once, numbers added, ai_level replaced).
- `twists` [{name, text (optional; else the powers' text), mutators, start}] and `twist_count`: rule twists picked by the seed, so a seeded mode has the same twists for everyone that day, week or month. The adventure lists the picked names in `twists`.
- `champion_offers` N (champion draft): the champion picker offers N unlocked champions at random; a new set after each run of the mode.
- `level` (1-50), `stars` (0-6), `bonus_nodes` (bool) and `relics` (bool, default true): constellation trials play every champion at that level and star count of its active constellation (custom variants too) instead of the profile's progress (Progression.start_bonuses(champ, fixed)).
- kind `nightmare_week`: a copy of one loaded Nightmare adventure, picked by the week's seed, under the mode's id with `source` naming the original, open to every champion (its unlock is dropped). Falls back to a generated map when no Nightmare is loaded.
A mode run stores its generated adventure in the run save (`generated`), plus `mode` (kind), `mode_id`, `mode_opts`, `floor` (endless), `draft` {left, options, picked} (status "draft" until the picks are made) and `second_champion` (double). Profiles keep `modes` {mode id: {key, attempts, played, wins, best, period_best}}.
Generated adventures are normal adventures (they pass the validator) with `generated: true`.

## Run saves
`user://profiles/<profile>_run.json` holds one active run: deck, Nexus, gold, powers, map position, pending offer, RNG state and, during a battle, its seed and action history. Profile saves are version 2 (adds `adventures` {started, won, lost, completed}); version 1 profiles are upgraded on load.

Decks, powers, encounters, keywords and manifests have no formal schema yet. `text` is not generated from effects.

## 0.26
- Match history (save data, not content): `<profile>_matches.json` = {"save_version": 1, "matches": [{time, kind (adventure, local, hotseat, set, sandbox, custom), name, sides: [{name, deck, deck_name, champions}], you (0, or -1 in hotseat), winner, rounds, seed, config, actions}]}, newest first, at most 50.
- Settings: `effects` (full, reduced, off), `muted` (bool); `enemy_pace` also sets the replay speed.

## 0.25
- tutorials.json (base content): {"lessons": [{id, name, description, battle: an encounter config (plus `auto_keep`: skip both mulligans), steps: [{text, wait}]}]}. `wait` is one of continue, play_unit, play_spell, attack, block, pass, round, nexus_damage, kill, level_up, win; a step may set `skip_at_round`.
- Deck codes: "POCDECK1." + base64 of JSON {"name", "cards": {card id: copies}}. Imported codes are untrusted: unknown cards are dropped and copies capped at 3.

## 0.24
- Cards (optional): `rarity` (common, rare, epic, legendary; champion cards show as Champion), `region` (text up to 40; else the region of the champion that owns the card, else Neutral), `flavor` (text up to 300, shown in card details).

## 0.23
- Cards: cost 0-100. `art.image`: "images/<name>.png|jpg|jpeg|webp" inside the card's pack (packs only).
- Relics, powers, card items and keywords (2026-12-05): optional `image`: "images/<name>.png|jpg|jpeg|webp" inside their pack (packs only); a drop-in art folder picture still wins.
- keywords.json in packs: {id, name, text, abilities?}.
- Powers may carry `token: true` (made by cards, not offered as rewards unless a pool names them).
- Effects: see EFFECT_ENGINE.md (draw side/card, reduce_cost card/deck, gain_power, lose_power; triggers card_played, enemy_plays, enemy_draws, enemy_overdraws; condition event_unit_is_ally).

## music.json (music branch, 2026-12-04)
- `{"schema_version": 1, "music": [track...]}`; base tracks are in assets/music, pack tracks in the pack folder.
- Track: `id`, `name` (title), `author`, `license` (CC0, CC-BY 3.0/4.0, CC-BY-SA 3.0/4.0, OGA-BY 3.0, Own work or ElevenLabs), `source_url`, `file` (relative .ogg path, at most one folder deep), optional `slots` (menu, map, battle, boss, final_boss, victory, defeat, shop, healer), `regions` (adventure region names, any case), `adventures` (adventure ids), `region_slots` (where a regional track plays in its region: `map`, the default, `battle` and/or `boss`; battle tracks play every normal battle there, taking turns so two battles in a row differ, boss tracks play its boss and final boss battles, and battles outside adventures use the enemy champion's region), `replaces` (track ids this track supersedes: they never play, and phone builds leave them out), `loop` (default true; stingers false), `loop_offset` (seconds), `start` and `loop_end` (seconds of silence to skip at either end; written by tools/music/loop_points.py, the player crossfades its loops before loop_end), `volume_db` (-24 to 24), `notes`.
- Adventure `music`: `{"<slot>": "<track id>" or [ids], "region": "<region tag>"}`. Map node or encounter `music`: a track id or a slot name (for example "boss").

## Power Fantasy levels (power_levels.json)
`{"id", "name", "order", "description", "player": {...}, "enemy": {...}}`. Side keys (all optional): `unit_stats`, `champion_stats`, `effects`, `power_effects`, `nexus`, `level_up_needed` (numbers 0.1-10, default 1), `level_up` (`{"power", "health", "keywords", "heal"}`) and `keyword_rules` (`{"<keyword>.<rule>": n}`, the keyword_rule op's rules for that side's units, from rules version 4). A battle config takes `"power_fantasy": "<level id>"`; a side's own `"power": {...}` block overrides keys of its side. See src/engine/power_fantasy.gd.

## Progression systems (2026-12-04)
- economy.json `relic_upgrades`: {"max_rank": 1-10, "ascend_rank": 0-10 (from this level every ability's effects happen twice; 0 = never), "free_levels_to": 0-10 (a duplicate raises the relic one level for free up to this level, past it the copy converts), "scale": [1.0, 1.5, 2.0, ...] (one per level, 1-10), "fallback": [{}, {"max_nexus", "gold"}, ...], "costs": {rarity: [{currency: n} for level 2, for level 3, ...]}}. Players see ranks as levels. Upgraded relic ids are `<relic id>+<rank>` (never content).
- economy.json `prestige` (champion prestige, 2026-12-07, src/progression/prestige.gd; every field optional, defaults in Prestige.DEFAULT_RULES): one number per tier, Normal, Bronze, Silver, Gold, Diamond: `scale` [1, 2, 3, 4, 6] (numbers that help the player), `fires` [1, 1, 2, 2, 3] (triggered abilities go off this often; draws and cards made in hand stay once), `extra_copies` [0, 0, 0, 1, 1] (summons and revives), `cost_mult` [1, 1.5, 2, 3, 4] (star and bonus star prices), `bounty_rerolls`, `reward_mult`, `nightmare_nova`; plus `shop_discount_step` (10) and `shop_discount_max` (65). Tier versions of powers and items are derived ids `<id>^<tier>` (never content). Profiles keep `prestige` {champion: {tier 0-4, lit [main and bonus star node ids bought at that tier]}}.
- economy.json `duplicates`: {"relic": {rarity: {currency: n}}, "fragment_overflow": "wild_fragments" or "", "max_level_xp": {"per": xp, "wild_fragments": n}}.
- economy.json `vault`: {"name", "points": {run stat: embers}, "tiers": [{"points" (rising), "rewards": {currency: n}, "relic_choice": {"count": 1-5, "min_rarity"}}]}.
- reward `versions` (1-3, default 2) for `choose: "upgrade"`: upgraded versions offered per card. Shop config `upgrades` (default 1), `upgrade_pool`, `versions`; adventure prices `upgrade_<rarity>`.
- modes.json kind `world`: "chapters" (2-8 adventure ids), "checkpoints" (0-10), "chapter_heal", "chapter_rewards" ({currency: n} or one per chapter), "rewards": {"win": {currency: n, "relics": [ids]}}. Run state `world` keeps the chapter, bank (`earned`) and checkpoint; run status `chapter` waits between chapters.

## Item rarity fields (expansion 1 batch 4)
- Card items: `ladder` (string; the four rarity versions of one item share it) and `upgrades_to` (the item it becomes when Honed). See EFFECT_ENGINE.md "Item rarity".
- Cards: `talisman` (true: used the moment it is drawn while you have an ally), `talisman_magnet` (Talismans pick this unit first), `talisman_bonus` (0-3: Talismans roll that many rarities higher on this unit).
- Effect params: `rarity` (outfit), `each` and `all_items` (hone), `luck` (talisman). Condition `event_rarity_at_least {rarity}`.

## Fickle and Reflect fields (expansion 1 batch 5)
- Cards: `fickle_anchor` (true: your Fickle units stay on your side while this unit is on the board). Keywords `fickle`, `reflect`; token card base:reflection.
- Effect params: summon `side` ("own", "enemy", "fewer"); op `reflect`; target `enemy_reflections`. Triggers `ally_joins`, `reflection_shatters`. Counters `units_joined`, `reflections_shattered`, `small_reflections`.

## Din and Gambit fields (expansion 1 batch 6)
- Cards: `clamour` (1-10: extra Din when played). Keywords `hushed` (adds no Din), `clamour`. Call cards base:call_* (content/base/cards/gambit_calls.json).
- Ops `din {amount, at_least}` and `gambit {pay}`. Count `din`. Triggers `wyrm_wakes_on_enemy`, `gambit_pays`. Counters `wyrm_feasts`, `wyrm_bite`, `din_restart`, `insight`, `units_played`.

## Knot and Masquerade fields (expansion 1 batch 7)
- Cards: `knotted` (effects used inside a Knot: instead of a spell's own; after a unit's summon, target `summoned`). Keywords `masquerade` (summons two Masks), `mask` (UI only).
- Ops `knot {pick: cheapest | unit_and_spell}` and `masquerade {target, count}`. Targets `summoned`, `all_ally_masks`. Count `masks`. Triggers `knot_played`, `mask_shatters`. Counters `knots_played`, `knots_tied`, `ruses`, `masks_made`.

## Stop tiers, traders, richer events (stops.json, PoC gaps thread 2026-12-04)
- `stops.json` (kind "stops", fragments `stops/*.json`, packs too) holds entries with `kind`:
  - `tiers` (one): `types` (stop types that roll a tier) and `tiers` {common, rare, epic: {weight, extra_options, bonus_gold, min_rarity, heal_bonus, price_mult}}. A rare/epic reward stop offers `extra_options` more, raises power/relic offers to `min_rarity`, adds `bonus_gold`; shops add a card and multiply prices by `price_mult`; healers heal `heal_bonus` more; traders discount gold prices.
  - `trader`: name, description, region (flavour), art (scene id), weight, `services` [{service, label, price {gold|nexus}, growth (price multiplier per use, 1-5), limit (0 = unlimited), amount, count, percent, pays, pays_per_cost, all_copies, min_rarity, target, pool}]. Services: reroll, revive, heal (amount or percent), max_nexus, power (choice), item (choice), sell_card, cut_card (every copy), copy_card, trade_power (for a random power one rarity up), burden_ware (a pool card wearing an item with archetype "burden"; `count` wares).
  - `event`: name, description, region, `event` {text, art, options}. Generated maps draw these beside the adventures' own events.
- Map stops: any stop may set `tier` (common/rare/epic). Adventures may set `stop_tiers: false` (the first adventure does). Stop type `trader` names a `trader` id, carries its own `services`, or rolls one.
- Event options (map events and library events) may add: `requires` {gold, powers, nexus, region, champion, relic, flag, no_flag, hint}, `outcomes` [{weight, label, text, reward, cost, flags}] (one is rolled from the run seed; outcome costs never take the Nexus below 1), `fight` {name, enemy (like a battle stop's enemy), reward} (an optional battle; a win pays the fight's reward), `flags` [names] and `text` (shown on the map afterwards).
- Secret stops may require `flags` (set by event options) and show a `hint`.
- Burden items: items with `"archetype": "burden"` are only sold by traders, never offered as rewards.
- Run state: `flags`, `notice` (cleared when the next stop is entered), `fight` (the event battle in progress), `stay` (a trader choice returns to the trader).

## First wins, comeback boons, Champion Journeys (PoC gaps thread 2026-12-04)
- economy.json `first_win` {rewards, per_difficulty}: currencies paid once per champion per adventure on its first victory (per_difficulty times the adventure's difficulty). Not for generated maps or modes.
- economy.json `comeback` {max_wins, count, rarity, rerolls}: losing a run with at most `max_wins` battle wins gives that champion's next adventure a boon claimed from the map: a choice of `count` powers of `rarity` (rerolls keep the rarity), plus `rerolls` extra rerolls. Profile flag `champions.<id>.comeback`.
- `journeys.json` (base only): templates {id, name, description, default (exactly one), champion (optional: that champion's own journey), legs [{name, stars, adventure | min_difficulty + max_difficulty (+ nightmare), intro, outro, reward {currencies, relic_rarity}}]}. Leg adventures prefer the champion's region, then the lowest difficulty; each adventure is used once. Text fills {name}, {region}, {homeland}, {adventure}. Profile `journeys.<champion>.done` lists finished legs; a run started from a leg carries `journey` {champion, leg}.
- economy.json `item_scope`: "all_copies" (default since 2026-12-06: an item on a card goes on every copy of it, and copies gained later arrive wearing the items their copies already have; trader burdens stay on their own copy) or "card" (one copy only). Studio > Rewards has the switch; main copies it into the run state.
- `marks.json` / `marks/*.json` (base and packs): Champion Marks {id, name, power (a power id), stars (the champion stars needed to bind it), cost (currencies), text, champion?}. Profile `marks` {owned: [ids], bound: {champion: id}}. A bound mark adds its power to Progression.start_bonuses (not in trials with fixed stars). Since 2026-12-05 every champion has a mark of its own (`champion`: its id; only that champion can bind it), written by tools/champion_marks.py into `<pack>/marks/champion_marks.json` with its power (archetype "mark", kind "mark", not universal) in `<pack>/powers/champion_marks.json`. Marks without `champion` are the old shared marks: no longer sold, kept for saves that bought them. A new champion needs a mark in tools/champion_marks.py (tests/test_champion_marks.py fails without one, or when two marks share a name, text or abilities). Two slots (overhaul, 2026-12-06): a champion mark with `stars: 6` goes in the champion's 6-star slot (Marks.slot_of; profile `marks.bound6` {champion: id}), every other mark in the 3-star slot (`bound`, where old saves keep theirs). Both bound powers join the adventure (Marks.powers_for). tools/champion_marks.py: a MARKS row with "stars": 6 gets the id suffix `_6`, a legendary power and the 6-star price (500 stardust, 150 gemstones); each champion has exactly one 3-star mark and at most one 6-star mark.
- economy.json `revive_full_health` (default true in the base profiles): a revive restarts the battle at full Nexus health instead of the health you had before it.

## Cadence and Seasons fields (expansion 1 batch 8)
- Op `season {amount}` (start the Wheel, or turn it `amount` seasons). Conditions `on_beat`, `season_is {season: spring | summer | autumn | winter}`. Count `season`. Triggers `on_beat`, `drumroll`, `season_turns`. Counters `beats`, `beats_round`, `drumrolls`, `beat_wild` (next N cards are On the Beat), `seasons_turned`.

## Boss loot, relic sets, signature slot, Journey stories (2026-12-05, branch claude/project-thread-1skip3)
- Card field `loot: true` (legendary boss loot, tools/boss_loot_batch1.py -> content/base/cards/boss_loot.json): never in card pools, Conjure or drafts. A boss stop fights with one at the bottom of its deck (Combat setup side field `bottom`: cards placed under the shuffled deck): the boss node's enemy `loot` (a loot card id), else one picked from the run seed favouring the adventure's `region`. Winning a boss adds a `loot` reward choice (count 3, one copy) after the node's own reward; the boss's own treasure leads it. Adventure fields `boss_loot` (default true; false turns it off) and `treasury_chance` (percent, default 20: how often a Treasury card takes the last slot of a card offer). Run state `loot_claimed` [ids], `treasury` (copied from the profile at run start), `boss_loot` (false = off, for sims). Profile `treasury` [card ids]: every claimed loot card, won or stolen, win or lose.
- steal_card `from: "loot"`: takes the boss loot card out of the enemy deck (nothing if none). Stolen loot is kept after the battle (Combat persist `loot_stolen`).
- `relic_sets.json` (base and packs; tools/relic_sets_batch1.py): {id, name, text, relics [2-6 relic ids], bonuses [{count (2..number of relics), power}]}. Each bonus power has `set_bonus: true` and `weight: 0` (never offered). Every bonus whose count is met is on (a full trio has its 2- and 3-piece bonus); ranked relics count as their base relic. src/content/relic_sets.gd works them out; AdventureRun.encounter_config adds them to the player's powers.
- Signature slot: every champion's `signature_relic` sits in its own slot on top of the three free slots (4 relics at most). It fills itself once the relic is owned (the level-9 reward) and can be switched off (profile `signature_off` {champion: true}). Free slots refuse the signature relic; old saves and saved builds that held it in a free slot are cleaned once on load (Progression.move_signatures_to_slot).
- Journey stories (tools/journey_stories.py -> content/base/journeys/stories.json and content/packs/<pack>/journeys/stories.json): {id, name, champion, story [{name?, intro, outro}]}. A story journey has no legs of its own: it tells the champion's tale over the default journey's legs (same adventures, stars and rewards). `journeys` (and `relic_sets`) now load from packs too; only the base game may have the default journey.
## Curses, duos, secret paths and high scores (run extras, 2026-12-05)
- `curses.json` (kind "curses", fragments `curses/*.json`, packs too): optional run mutators the player picks on the champion choice screen. {id, name, text, heat (1-5), group (curses of one group can't combine), unlock {adventures_won}, mutators {enemy_powers, player_powers, enemy_nexus, ai_level} (every battle, merged with the adventure's own mutators), start {nexus (also max Nexus), gold, rerolls, revives} (never below 0; Nexus at least 1), run {price_percent (shops and traders), heal_percent (healers), reward_options (choices offer this many more/fewer, never below 2)}}. Logic: src/adventure/run_extras.gd.
- economy.json `curses` {reward_percent_per_heat, max_reward_percent, gold_per_win_per_heat, partner_xp_percent}: a run's heat adds that percent to its XP and currencies (capped), pays gold per battle won, and a duo partner earns `partner_xp_percent` of the XP.
- `synergies.json` (kind "synergies", src/content/synergies.gd): playstyle buckets {id, name, description, rules [rule, ...]}. A card fits a bucket when any rule matches; inside a rule every field given must match: types [card types], subtypes, min_cost, max_cost, keywords [printed or granted by grant_keyword], triggers [ability triggers], ops [effect ops] with optional targets [the op's target]. Adventure settings: synergy_offers (default 2: how many cards of each card reward/shop offer fit the champion's buckets, the main bucket first; 0 turns it off; the regional_offers quota wins when both can't fit) and support_synergy_offers (default 2: support champions that share a bucket, those whose main bucket is one of yours first).
- `duos.json` (kind "duos"): {id, name, text, champions [a, b] (a named pair) or match ({same: region|playstyle} | {styles: [x, y]} | {any: true}), powers [power ids], start {nexus, gold, rerolls, revives}, priority}. A run with a partner gets the matching duo with the highest priority (named pairs 100, rules lower).
- Partners: AdventureRun.start mode_opts `second` works for normal adventures too (main.start_adventure(adv, who, seed, second, curses)); the partner's cards replace the most common cards as in Twin Banners. Run state: `second_champion`, `duo`, `curses`, `heat`, `curse_rules` {mutators, run}, `curse_gold`, `secret_bosses`, stats `flawless`, `elites_won`, `bosses_won`.
- Secret conditions (map node `secret`) also take `wins` (battles won), `flawless` (wins without the Nexus ending lower), `heat` (curse heat), `duo` (1 = a partner). A boss with `secret` is a secret boss (`secret_boss: true` marks the ones tools/run_extras_batch1.py adds); beating one is recorded in run `secret_bosses` and profile `secrets` {adventure or mode id: [node ids]}. Profile `heat` {id: best heat won}.
- Every base adventure without a secret boss has a hidden trail (`hidden_trail`, a secret elite), a secret boss behind it (`hidden_boss`, an alternative final boss) and a hidden cache (`hidden_cache`, a secret treasure after the mid-boss), written by tools/run_extras_batch1.py (re-run it after tools/adventures_batch3.py and tools/wayfarers_batch1.py). Generated maps add a hidden trail and secret boss borrowed from the loaded secret bosses (opts `secret_path`, default on; never in boss rush).
- Mode records: profile `modes.<id>.scores` holds the best 10 runs {score, key (date key of seeded modes), won, battles, floor, champion, second, heat, curses, secrets, played}. Score: RunExtras.score.


## Flawless victories (battle juice thread, 2026-12-05)
- economy.json `flawless` {gold}: adventure gold paid for each battle won without your Nexus taking any damage (0 to 1000; base profiles: Normal 10, Fast 15). Studio > Rewards edits it. The battle shows FLAWLESS with the amount; the run log says "Flawless victory".

## Subtypes, Siege and Fleeting (overhaul Phase 1, 2026-12-06)
- `content/<pack>/subtypes.json`: `{"schema_version": 1, "subtypes": [{"id": "drake", "name": "Drake", "plural": "Drakes",
  "regions": [], "text": "..."}]}`. Ids are plain lowercase words (no pack prefix), shared by every pack; a pack lists
  the extra ones its cards use. Cards print them in `subtypes` (up to 4).
- Card field `target_subtype` (string): a unit pick only accepts units of that subtype.
- Effect fields `with_subtype`, `without_subtype` (targeted ops), `fleeting` (create), `subtype` (draw, Recruit,
  Conjure); value `{"subtype_count": id, "in": ...}`; hand selector `hand_subtype:<id>`.
- Keywords `siege` (spells may aim at the enemy Nexus) and `fleeting` (leaves the hand at Round End).

## Everywhere buffs (2026-12-07)
- Effect fields `everywhere` (bool) and `scope` ("game" or "adventure") on `buff`, `grant_keyword` and `add_stacks`:
  the buff also reaches matching unit cards in hand, in the deck and summoned or created later (EFFECT_ENGINE.md
  "Everywhere"). Write it in card text after the group it reaches: "Grant your Drakes Everywhere +1|+1", "Your
  allies with Doom get +1|+0 Everywhere".
- `tools/everywhere_pass.py` converts player effects that fit (permanent buffs, keywords or stacks for your champions
  or a subtype/keyword group, fired by a spell, When played/summoned, Game Start, Round Start/End, a level-up, a
  Countdown or Last Breath). Enemy powers and enemy-only cards stay board-only. star_rewrite.py, champion_marks.py,
  signature_relics.py and make_items_batch2.py convert their own output the same way; re-run the pass after any other
  script that rewrites cards, powers, relics or items (`--check` is in tests, `--report` lists every entry).

