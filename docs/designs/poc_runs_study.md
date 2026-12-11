# Runs at every star level: what we took from them (2026-12-11)

Thomas asked a thread to watch runs of the original game at every star level and bring what fits into Realmsworn,
at no cost. Video and forum sites are blocked in the cloud environment, so the study used the community wiki
(wiki.leagueoflegends.com, via its MediaWiki API), video titles and descriptions from search, and patch notes.
Nothing was copied: names, numbers and text below are our own.

## What the runs showed
- Early stops on easy roads are gentle: the first enemies start with very few cards and little health, and the
  road grows harder stop by stop. Hard roads start hard.
- Health is a run resource: winning a mid-road boss gives health back on easy roads, less on hard ones, none at the
  very top; some champions heal a little after every win as they level.
- The first and second bosses change between runs (each is drawn from a small pool); only the last is fixed.
- You do not see the whole road: a few stops ahead show, bosses and power stops always show, and levels let you see
  further.
- Players set themselves challenges ("won without epic relics") and race clears for time.
- Rewards for beating an adventure with each different champion, optional harder fights for more reward, traders,
  monthly challenge boards and boss phases were already in the game (reward slots, trials, wayfarers, the Champion
  Ladder, boss phases), so they were left alone.

## What was built
| Idea | Where | Notes |
|---|---|---|
| Gentle openings | src/adventure/run_pacing.gd OPENINGS, AdventureRun.encounter_config, Combat config `open_cards` | Enemy rules 7. 1 star: 2 cards in the first battle, 3 until the third win. 2 stars: 3 cards until the second win. Bosses, Nightmares, guided runs, event fights and enemies with their own hand keep four. Adventure field `enemy_opening` overrides. |
| Mid-boss recovery | RunPacing.RECOVERY, AdventureRun._recover | Share of lost Nexus health back after a mid-boss: 100% at 1-2 stars, 60/50/40/25/15% at 3-7, 0 in Nightmares. Adventure field `boss_recovery`. Curses' heal_percent applies. The stop preview says it. |
| Regen | run state `regen`, level rewards at 9/20/32/44, power/relic bonus key `regen` | Heals after every battle won (not event fights). Shown in the Nexus tooltip. |
| Mid-boss pools | RunPacing.cast at run start | Each mid-boss may become the same-place mid-boss of another adventure of the same pack and kind within 1 star. Keeps its own Nexus, reward and place; no treasure moves. Seeded, so run codes repeat it. Adventure field `boss_pool: false` or enemy `fixed` opts out. |
| Map fog | src/adventure/map_fog.gd, AdventureScreens.show_map, setting `map_fog` (on) | Display only. Sight 2 steps from where you stand or have been, plus run `vision` (levels 16 and 38). Bosses and power stops always show. |
| Run records | src/progression/run_records.gd, Progression.apply_run | Play time per run (idle gaps capped at 90 s), fastest clear and fewest rounds per adventure, feats Bare-Handed / Light Pack / Unbroken paying 5 gemstones x stars once per adventure. Results page, run history and adventure tile tooltip. |
