# Realmsworn

An original, offline roguelike card game for Windows and Android, with a no-code content studio. Pick a champion,
walk a branching adventure of battles, shops, healers and events, collect powers, relics and card items, and level
your champion and its six-star constellation between runs. Everything runs on your own device: no account, no server,
no purchases.

The game was called "Path of Champions - Offline Edition" until 0.35 and was renamed so it carries no other company's
names. Every champion, card, power, relic, picture and line of text is our own or freely licensed; no Riot assets or
card data are included.

**Current version: 3.0.1 (2026-12-23).** Release notes for every version are in [docs/releases/](docs/releases/).
Tested on every change by GitHub Actions in Godot 4.7.2 (Linux headless, plus a Windows smoke test and an Android
build). System requirements: [SYSTEM_REQUIREMENTS.md](SYSTEM_REQUIREMENTS.md).

## What is in the game (base content plus the bundled packs)
| | Count |
|---|---|
| Champions | 297 (40 base, 93 Expansion 1, 101 Worlds Beyond, 30 Astralab, 15 Void War, 10 Hellbreak, 8 Forgotten One) |
| Cards | 6,580 |
| Adventures | 41 (16 base, plus one or more per pack, from a 1-star road to Nightmare 10) |
| Adventure powers and star powers | 3,816 |
| Relics | 787 |
| Card items | 1,061 |
| Keywords | 331 (70 base, the rest from packs) |
| Champion Marks | 606 |
| Archetype foes | 207 |
| Music tracks | 173 |

Counts are entries in content/ (base and content/packs), so they include tokens, level forms and enemy-only cards.

Game modes: adventures and Champion Journeys, Quick Road, daily, weekly and monthly maps, boss rush, endless floors,
draft and two-champion runs, heists, bounty hunts, the Champion Ladder, the 20-level Ascent, champion puzzles, Play local (bot or hotseat),
tournaments, simulation and replays. Progression: champion levels 1-50 and Mastery, six-star constellations with
bonus stars and prestige tiers, relics and treasures up to level 10, the Relic Forge, the Encroaching Dark campaign on
the world map, a stronghold and expeditions, quests, achievements, legend levels, pets and
cosmetics. Create: the studio (cards, champions, powers, relics, items, keywords, decks, battles, constellations and
maps with a visual rule builder), the pack manager and the sandbox.

## Get it
- Players: download from the GitHub releases page. Windows: unzip `realmsworn-<version>-windows.zip` and run
  `Realmsworn.exe`. Android: install `realmsworn-<version>-android.apk` (see [ANDROID.md](ANDROID.md)); the card art
  and music come as in-game downloads. From 2.2 on the game offers updates by itself (Settings > Updates).
- From the project: download Godot 4.7.2 (standard build), Import `project.godot`, press F5.

## Build
- Windows: GitHub Actions > Build Windows (also on `v*` tags), or `tools/windows/build_windows.sh <godot> build`.
  Check any build with `Realmsworn.console.exe --headless -- --smoke-test` (must end with `0 failed`).
- Android: `tools/android/build_apk.sh` (see ANDROID.md); every pull request builds an APK too.
- Releases: `.github/workflows/release.yml` builds both and publishes the GitHub Release (CLAUDE.md has the routine).

## Test
- Engine and screens: `godot --headless --path . -s tests/run_tests.gd` (must end with `0 failures` and no
  `SCRIPT ERROR`; on Windows `run_tests.bat "C:\path\to\Godot_console.exe"`). `TEST_FILTER=<text>` runs only tests or
  suite files whose name contains it; `TEST_SHARD=<i>/<n>` runs one part, as CI does.
- Content: `python tools/validate_content.py` and `python -m pytest -q tests` (needs `pip install pytest jsonschema`).
- Real-UI checks and sims live in tools/ (monkey.gd random play, playtest.gd, scroll_check.gd, battle_fit_check.gd,
  balance_sweep.py, simulate_adventure.gd, screenshot.gd and more); CLAUDE.md says which one checks what.

## Documentation
| File | What it holds |
|---|---|
| [CLAUDE.md](CLAUDE.md) | Working rules and where every system lives (read this first when changing code) |
| [ARCHITECTURE.md](ARCHITECTURE.md) | How the code is laid out and why |
| [GAME_RULES.md](GAME_RULES.md) | The battle and adventure rules as implemented |
| [EFFECT_ENGINE.md](EFFECT_ENGINE.md) | Triggers, conditions, targets, effects and engine mechanics |
| [CONTENT_SCHEMA.md](CONTENT_SCHEMA.md) | The JSON content format |
| [MODDING_GUIDE.md](MODDING_GUIDE.md) | Making packs, the studio and Astralab import |
| [ROADMAP.md](ROADMAP.md) | What is done and what is next |
| [COVERAGE.md](COVERAGE.md) | The project brief, feature by feature |
| [PROGRESS.md](PROGRESS.md) | Change history, one section per piece of work |
| [KNOWN_ISSUES.md](KNOWN_ISSUES.md) | Known limits and open problems |
| [TEST_REPORT.md](TEST_REPORT.md) | How the game is tested and past results |
| [PRIVACY.md](PRIVACY.md) | The game's network use (update checks and downloads only) |

## Credits
- Fonts: Cinzel (c) The Cinzel Project Authors (titles) and Oswald (c) The Oswald Project Authors (buttons and labels), SIL Open
  Font License 1.1 (assets/fonts/Cinzel-OFL.txt, Oswald-OFL.txt); symbols from
  DejaVu Sans (assets/fonts/DejaVu-LICENSE.txt).
- Music: CC0 tracks from OpenGameArt (assets/music/CREDITS.md) and tracks made for the game with ElevenLabs.
- Sound effects: CC0 packs from OpenGameArt (assets/sfx/CREDITS.md), sounds made in code, and sounds made for the
  game with ElevenLabs.
- Pictures: made for the game with the OpenAI image API, plus logos, crests, pets and effects drawn in code. Every
  credit is also on the in-game Credits screen.
