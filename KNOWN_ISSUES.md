# Known issues and limits

## Open now (checked 2026-12-26 for version 3.3)
- Not yet confirmed on real hardware: the Light (OpenGL) graphics engine and haptics on a phone, the upright phone
  layout, Save to file through Android's file picker, the PC in-game update with its art and music, and
  everything new in 3.0 to 3.3 (see docs/releases/3.0.md to 3.3.md). Every one of these passes its automated check in the cloud (tools/ named in CLAUDE.md).
- A battle left half way keeps the cards, powers and set-up it started with (since 2026-12-18), so an update no
  longer restarts it. Battles saved by 2.6.7 or older still replay on the new content the first time, and an engine
  change that is not gated by the rules version can still restart one ("Half-played battles after updates" below).
- When an update changes the enemy's own deck entry (content kind decks), a half-played battle against it still restarts:
  the kept copy has lost the order of its cards (save files sort keys). Unchanged decks are fine since 3.1.
- Upright phone with Screen edge space on Large and Ultimates on: the battle page is 30 px wider than the screen
  (`battle_fit_check.gd -- 1080 2400 touch phone heroics edge=large`; since 3.0). The default edge space fits.
- A champion's favourite heart needs the mouse or a finger: the keyboard can't reach it (`src/ui/fav_heart.gd`, since 3.2).
- Enemy AI (all levels) plans one round at most: it plans the round's mana, combat tricks and lethal, but no combo
  across rounds. It never reads your hidden cards (tested).
- Balanced power setting: every road is inside its target in the bot sims since 2026-12-18 (enemy rules 17: every
  star helps; Champion's Call on Round 1; first roads grow tougher with champion level), but no person has played
  Balanced yet. Measured in docs/balance/balanced_stars_2026-12-18.md and balanced_first_roads_2026-12-18.md.
- Weakest champions: the 2026-12-18 buff rounds lifted the Nightmare outliers (docs/balance/weak_champions_2026-12-18.md,
  weak_champions_round3_2026-12-18.md); Nightmare first battles end with the player out of cards in about 12 of 340
  lost runs.
- No controller or gamepad support (Thomas skipped controller support on 2026-12-10). Menus work with the keyboard
  since 2026-12-19 (arrows, Tab, Enter, Esc); battles use their own keys. The studio's star and map editors are
  drawing boards: their nodes are dragged with the mouse.
- Android: the signing key is committed to the repository (so every APK installs over the last one). It must be
  replaced before the app is registered for Android developer verification, which will make the new APK a separate
  install (docs/SECURITY_WARNINGS.md).
- Windows: the .exe is not code-signed, so SmartScreen warns on first start (docs/SECURITY_WARNINGS.md has the
  options; the Microsoft Store copy has no warning).
- Tools only: tools/reward_tap_check.gd in mouse (PC) mode taps without the canvas scale, so every tap misses;
  tools/hand_drag_check.gd failed once under load and passes alone.
- Music made with ElevenLabs may only be used while the game is free with no ads (see "ElevenLabs music terms").

## Early notes (0.3-0.30)
Kept for their history; items fixed since have been removed. Later sections are dated and may also be out of date:
check the code before relying on one.
- AI (upgraded 2026-12-04, see PROGRESS.md "Smarter enemy AI"): Normal judges plays with a heuristic and checks only combat tricks and answers on a copy of the battle; Hard looks one action ahead (plus a play followed by an attack) and assumes the opponent answers only with blocks from its visible board, so neither plans multi-turn combos or guesses at the player's tricks. Since 2026-12-06 (PROGRESS.md "Smarter enemy AI, part 2") every level replaces a weak unit on a full board and swaps equipment for a clearly better piece; Normal and Hard plan the round's mana and lethal from spells plus the attack, but neither plans across rounds. Look-ahead copies use a separate random stream, so the AI never sees real future rolls; it does see its own next draw when it plays a draw effect on a copy. Hidden cards are never read (tested for Normal, Hard and the boss style). Balance tests measured with the old AI (Skarn/Lio retune) now run against a stronger AI on both sides.

- Full board: you replace one of your own units or landmarks (obliterated, no Last Breath) to play a new one. The AI does this only for a clear upgrade (2026-12-06); it never replaces a champion or a unit in combat.
- Level-ups apply to units on board only (not hand/deck), checked after an action finishes.
- Cards that do not fit in a full hand (created or returned equipment) are lost. This is the intended rule (like drawing into a full hand), not a bug.
- Balance of the new cards and encounter is untested.
- Resuming a battle replays its saved actions. Since 2026-12-18 an adventure battle keeps the cards, powers and set-up it started with (src/save/battle_freeze.gd), so a content update no longer changes or restarts it; an engine change that is not gated by the rules version still can (see "Half-played battles after updates" below).
- AI-vs-AI simulation of The Ashen Road wins about 27-36% of runs (most losses at the boss). A human should do better, but balance is untested with players.
- Animations (0.27) come from comparing two renders, so moves the enemy makes at Speed: instant animate together. Quick Attack strikes are shown at the same moment as the blocker's strike back. Spells that resolve show their card; a spell that fizzles shows nothing. Played landmarks and equipment have no animation of their own.
- The AI scores effect data heuristically. Win conditions (win_game effects) count in its evaluation, raise the worth of the units and landmarks that hold them on either side, and Normal tries its best plays on a copy to see their progress; it still has no plan that spans several rounds.
- Packs: overrides replace whole fields (no partial merges inside effect lists). (A Browse button was added in 0.23.)
- Sandbox: replay rebuilds the battle from its seed and actions; the tools cannot yet undo a single step. Hotseat hides nothing between the two players.
- Graph editors: nodes snap to a grid (constellations x 0-40, y 0-20; maps x 0-60, y 0-20). Map playtests use the adventure's first champion.
- Roster batch 1 (0.11) balance is untested with players. AI-vs-AI on The Ashen Road (40 runs each): Veyra 13, Ysolde 10, Orla 9, Nerra 6, Kael 4, Corvin 3, Tamsin 3 wins. The AI plays spell-heavy decks (Tamsin) and sacrifice decks (Corvin) poorly, so these numbers understate them.
- Roster batch 2 (0.12) balance is untested with players. AI-vs-AI on The Ashen Road (40 runs each, after one tuning pass): Kaito 9, Grask 9, Sorvane 8, Specimen V 5, Vel'Zhar 4, Gorm 3, Varek 2 wins (batch 1 and the first three in the same range, 2-13). The AI picks challenge targets and sacrifice spells (Feast, Assimilate, Spend the Ranks) simply, so Varek and Gorm look weaker here than they may be.
- Card items (0.13): a card's rules text is not rewritten for its items (except the countdown number); item names and gems show on the card and full item text in the details. The AI-only simulation always takes the first item offer. There are no item removal or upgrade stops yet, and the AI opponent does not choose items (enemy items are set per battle).
- Undo (0.24) rebuilds the battle from the start, so it reveals nothing hidden but does let you see a card you drew and take the move back. In adventures it is off unless "Undo in adventures" is on.
- Art kit (0.26.1): tools/art/generate_art.py was tested against a mock ComfyUI server and a mock OpenAI API only (no real OpenAI picture yet: needs an API key and API credit). Card pictures show in the card's art window, a band across the top of the card, so most of a portrait picture is only seen in the enlarged hover card. Since 0.29.1 every base card, relic, power and adventure has a picture (OpenAI, approved by Thomas); the Tamsin and Grask level 1/3 pictures were made with the older prompts the list has since improved. Since 0.30 card items can have their own picture (art/items), shown as an icon above an item offer; the card itself still shows the card's picture. The 0.30 relic and item pictures were made at low quality to save cost; they are shown small, so they read well.
- Match history (0.26): replays rebuild a battle from its config and seed, so a battle whose cards changed since (studio edits, a pack update or a disabled pack) may stop partway with "an action no longer applies". Replays show side 1 at the bottom, labelled "You", even for hotseat games.
- Simulation (0.25): bots on Hard look ahead with copies of the battle, so Hard games run slower. A game that reaches 3000 decisions counts as a draw (a stall). Nexus damage counts what each side dealt, not healing.
- Deckbuilder (0.25): the 40-card, 3-copy and 6-champion limits apply to cards you add; a copied deck keeps whatever it had. Decks that use cards from a pack need that pack enabled and loaded before your own pack (packs load in name order by default, and "custom" comes after the bundled packs). Saving a deck also saves any unsaved studio edits.
- Cards library (0.24): base cards have no rarity set, so they show as Common; regions come from the champion that owns each card. Only the first 400 matching cards are drawn at once.
- Astralab packs (0.23): the three bundled packs are much stronger than base content (Aurelian won 20 of 20 simulated Ashen Road runs), because they were balanced against each other in Astralab. Imported champions have no star powers or relics (a plain six-star path of Nexus, gold and healing); add them in the studio. The importer cannot convert passive abilities, castSpell, per-unit counters, filtered journal counts or Fleeting, and lists what it dropped in import_report.txt. The AI does not see abilities that come from pack keywords when it values a card.
- Pack export (2026-12-06) carries every kind, fragment files merged, pictures (the pack's own and the art-folder pictures of its cards, relics, powers, items and keywords) and music. Adventure tiles, backgrounds and scene pictures are not carried (packs have no field for them). Exporting a large pack with art makes a large file (Worlds Beyond: 240 MB, 1,501 pictures; importing it takes about 11 s on a desktop because every picture is checked); "Export without art" makes a small file. A Windows export must include content/packs (JSON and images) in its export filter.
- The studio edits base content and the user pack only; entries that refer to bundled pack cards are not offered in its pickers.
- Rules words (0.15): only the effect list that asked for a Foresee or Conjure waits for the choice; other triggers already queued resolve first. Hand changes are lost if a card goes back to the deck. Copies of spells use the original target and fizzle if it is gone. Conjure's pool is every collectible card (no champions or tokens), including champion-specific followers.
- Balance (0.16): in AI-only simulations Rhoswen wins about half her runs while Tova and Mirela rarely finish; the simulated AI plays both sides, so these numbers only show which champions to look at first.
- Nightmare adventures: the AI-only simulation wins 0-6% at level 30 without stars and 43-56% at level 30 with all stars (no relics). Kael, Lio and Skarn won none of their Nightmare runs. Not yet checked by a player.
- The simulator always takes the first reward and never rerolls; support champion choices are therefore untuned.
- Fixed in 0.17: enemy card items set on an encounter were not passed to the battle.
- Tournaments (0.28): bot matches play one game at a time in the background only while the Tournament tab is open (leave and come back to carry on). Brackets are single elimination for 4 or 8 decks; a bracket match drawn (stalled) more than 4 extra times goes to the higher seed. You can enter brackets but not round robins.
- Idris (0.29) beats slow defensive starters almost every time (20-0 against Brisa in sims) because starter decks are 25 cards; adventure decks grow, which softens it. The AI gives deck-discard effects no special value, so it does not hold back cards against Idris.
- Expansion batch 2: the AI gives landmarks and discards no special value, so it plays Hollis and Vesna less well than a person would (it may discard cards it would have liked to play). In the starter-deck round robin Skarn (3%) and Lio (17%) were far below the rest; retuned on 2026-12-04 (now 38% and 30%).
- Astralab balance (2026-12-04): Malachar is the strongest of the three in Play local (78% against the base field) and the weakest on Ashen Road (3/20), because making the opponent draw empties the base roster's 25-card starter decks; about 1 win in 7 against them is by deck-out. Aurelian with every star wins Nightmare Ashen Road 19/20, level with Sefa.

## Music (2026-12-04)
- Music was checked by tests and in a headless run with a dummy audio driver, not listened to on a Windows PC yet. Tracks not marked as seamless loops by their authors may have a small seam where they loop.
- Exported .pck/.zip pack bundles carry JSON only, so a pack's music files have to be copied with the pack folder (like pack images).
- Gearhaven (The Undercity) has no regional track and uses the general map music.
- Sound effects were picked by name, length and level, not by ear; swap any that sound wrong in tools/sfx/build_sfx.py (SOUNDS) and re-run it.
- Android (first build, 2026-12-04): not yet run on a real device or emulator; everything Android-specific (touch input from a real screen, the file picker, app storage, performance on a phone GPU) is untested. The screens are laid out for 1280x800, so on a phone everything is small (a tablet is comfortable); long-press replaces hover, but screens built around hovering show their details only after a long-press. The studio's Export/Import still use a typed path under user://, which an Android user cannot reach; Packs > Browse (system file picker) is the way in, and Packs > Export (since 2026-12-18 the system's save window) is the way out, also for a studio pack. Astralab import from the picker cannot find a deck list .txt "in the same folder". Drop-in art (user://art) is not reachable on Android. APK size is about 90 MB with phone-sized pictures imported as textures (cards 352 px), down from 213 MB; the rest is the engine (26 MB) and music (24 MB). Music could be re-encoded smaller for phones if the APK grows.
- Power Fantasy (2026-12-04): Normal-level numbers in the simulator are at champion level 1 with no stars or relics, so they are much lower than a progressed player would see. Pack champions are scaled too; the Astralab packs were already strong (all three won 7-10 of 10 Ashen Road runs on Normal, 10 of 10 on Mythic). Effects that set stats (set_stats) and Evolve's +2|+2 are not scaled. Card text shows printed numbers, not the scaled ones.
- Game feel (2026-12-04): the battle screen is still rebuilt after each move; the old screen now stays up for one extra frame (about 16 ms of added delay with effects on) so nothing jumps. Drag and shake strength are tuned from frame captures only, not on real hardware.
- Windows build (2026-12-04): the .exe is not code-signed, so SmartScreen warns on first start ("More info" > "Run anyway"). Pictures live in the "art" folder beside the .exe, not in the .pck: moving the .exe alone loses them (the game still runs with drawn art). Saves use Godot's default folder (%APPDATA%\Godot\app_userdata\Path of Champions - Offline Edition), so a rename of config/name in project.godot would start fresh saves. The smoke test runs headless, so it does not cover the renderer, audio or input on a real Windows PC.


## Roster batch 7 (2026-12-04)
- Garrow is the weakest of the three in bot play: the AI does not try to keep him alone and will play support units or attack with Cairn Echoes. He is near the roster median anyway.
- Ilse's First Light reads the round's card count when an effect resolves: a Fast or Slow spell played first loses its bonus if you play another card before it resolves.

## Roster batch 8 (2026-12-04)
- Corra relies on holding cards; the bot plays greedily, so her sims undersell her and a human who holds cards will level her faster.
- Liesl is in the upper part of the roster in bot play (36 of 60); watch her if players find her too strong.
- Aldous can pay his Nexus down to 1; the bot does not weigh that risk.

## Roster batch 9 (2026-12-04)
- Oswin's Toss guard checks the deck before tossing: at 9 or 10 cards a Toss 2 can still take it to 7 or 8.
- Anselm: the bot recalls a unit only when it can afford to replay it right away, so it rarely casts Homecoming Feast.

## Roster batch 10 (2026-12-04)
- The bot does not plan Rosalind's stance swaps or value Hold the Note; it just plays the current stance.
- The bot casts Open the Lamp as soon as it scores well, usually before the lamp is big; a human can wait for a bigger release.


## Branching level-ups (2026-12-04)
- The AI picks a path by the form's stats and ability count (Hard: one look-ahead); it does not plan which path to steer towards before a level-up.
- The flip shows the old form's Power from before the move; buffs gained in the same move appear with the new face.
- Only Kael, Corvin and Rhoswen branch so far; other champions keep a single level-up.
## Adventure powers batch 2 (2026-12-04)
- Economy powers (Coin Purse, Trail Rations, Spare Die, Second Chance, Fortune's Favour) and Family Heirloom (Legacy) only show in whole-adventure sims; the battle sim measures them as +0.
- Archetype powers gated by `requires` (Gravewind, Shatterline, Oiled Gears, Pattern Book, Featherstep) measure +0 with the sample decks; they are only offered to decks that fit.
- The studio power editor has no controls for the new rule fields yet; the studio keeps them (entries are copied whole) and they can be edited in the JSON.
## Full-art frames (2026-12-04)
- The frames were checked in screenshots at 1280x800 only (hand, board, library, shop, hover preview), not on a real phone screen. Very long names on small board cards drop to about 7 px; the hover/long-press preview shows them full size.
- Rules words are highlighted by matching capitalised words, so a card name that contains one (for example a unit called "... Countdown") is highlighted too.

## Adventure powers batch 1 and accessibility (2026-12-04)
- The 48 new powers were played in one bot game each (no errors), not balanced against players. Legendary powers such as Everwinter (Frostbite all enemies each round) and Titan's Stride are meant to feel strong; watch them in play.
- Card text size scales card text and names only; the rest of the UI keeps its sizes.
- Keyboard shortcuts (KeyBindings) work in battle only; menu pages are walked with arrows, Tab, Enter and Esc (KeyNav, 2026-12-19).

## Regional starter decks (2026-12-04)
- Adventure sim outliers at Ashen Road level 10 (60 runs, after the starter rework; all were outliers before it too): Sefa 51 and Oren 42 wins are high; Varek 5, Tamsin 6, Hollis 6 and Mirela 7 are low. Their decks or kits need their own tuning pass.
- Rosalind and Hesper starters have no regional cards yet (the champion thread owns them).

## Champion editor (2026-12-04)
- The champion spell is a normal spell card that the editor puts in the starting deck; the engine gives it no special rule (for example it is not created in hand at Game Start).
- A picture replaced under the same file name can show the old picture until the game restarts in places that cached it (the studio clears the cache for the champion's own cards).
- Deleting a champion keeps parts that other content still uses; a kept constellation or relic that names the deleted champion then shows as a problem until it is removed or re-pointed.
- The page was checked in screenshots at 1280x800 only.

## Quests, challenges and achievements batch 2 (2026-12-04)
- Reward amounts are placeholders, not tuned against a real play rate. Champion achievements pay a Nova crystal at level 50, at 6 stars and for a Nightmare win per champion, so a full roster pays many Nova crystals over time.
- Battle stats count battles against the AI only (adventures, Play local vs AI, tournaments). Hot-seat, replays, the tutorial and the sandbox don't count.
- Profile-stat achievements (levels, stars, unlocks) are not listed on the end-of-run screen when a run finishes them; they show as ready on the menu and the Quests screen.
- The schedule has no editor screen; change legend.json "schedule".
## Six-star rework (2026-12-04)
- Balance at 6 stars comes from bot sims only. Grask, Veyra, Tansy and Kaito gain the most from their new powers on Nightmare Ashen Road (Corvin, at 17 of 30 after the second pass, is next). The seven weakest lifts got a second pass; Lio is now the smallest 6-star lift. Re-check with `godot --headless --path . -s tools/simulate_adventure.gd -- 30 base:adv_nightmare_ashen_road level=30 stars=5` and `stars=6`.
- The bot does not play towards the new win conditions (Corra holding a full hand, Hollis's 6 landmarks, Rhoswen's 12 blocks, Dain's 6 Rivals); it reaches them by accident, so a person will hit them more often.
- reduce_cost on newest_hand_card from a you_steal trigger: when two steals happen in one effect list (levelled Tansy at Round Start), both triggers resolve afterwards and both reductions land on the newest card. Same before the rework.
- Sefa (32/60) and Oren (32/60) are still above the roster median on Ashen Road level 10 after tuning, but no longer the outliers they were (50 and 48).
- The studio's rule builder lists the new targets, but the `with_keyword` filter (used by Vel'Zhar, Oriel and Hallam) is not editable there.
- Starter round robin with the new AI (before the Kettu/Idris tuning, 4 games per pair): the median is 46%. Kettu (73%) and Idris (72%) now sit level with Liesl and Nerra (71%). Still outside the pack: Torment King (Astralab pack) 88% at the top, and Mirela (7%), Ebba (14%), Seren (20%) and Tova (21%) at the bottom. Mirela was tuned for adventures (23/60 on Ashen Road) and is very weak in starter-against-starter play.
- Backgrounds (2026-12-04): content packs can't add backgrounds through their pack folder yet; a pack adventure uses its region's picture, or a drop-in art/backgrounds/<adventure id>.jpg. Wikimedia Commons throttles the cloud environment, so found public-domain art would need downloading elsewhere.


## Release builds and bug sweep (2026-12-04)
- The 0.31 APK was built with tools/android/make_mini_sdk.sh (v2 signature only, same debug key as 0.30) because the cloud environment cannot download the Android SDK or CI artifacts. It verifies, but has not been installed on a phone yet.
- Older notes above that described 0.3-era gaps (no Windows export, procedural-only art, no key bindings, the *.ttf filter) were removed: those are done. The display font is an imported resource inside the .pck.
- Card pictures (performance pass): on a slow device a screen full of new cards shows dark art windows for a few frames while pictures decode (6 ms a frame). Small cards use a 352 px copy; the speed-up has been measured on the cloud CPU only (about 9 ms per picture there), not on a phone.

## Expansion 1 champions (2026-12-04)
- The AI plays Severine's Pacts as pure upside (it does not weigh the Debt) and does not plan repayments.
- Nim only learns from units that die while it is on the board; sandbox has no button to set adventure counters yet, so late-run Nim is tested by tests only.
- Grafting moves the donor's temporary (this round) stats permanently.
- Balance under the smarter enemy AI (PR 36) is not retuned: Wynn, Juniper, Dagny and Nim won 2-4 of 40 Ashen Road runs and Severine 22 of 40. Measure the base roster median under the new AI first, then retune these.

## Full settings (2026-12-04)
- Window mode, window size, vsync and the frame cap were checked under xvfb on Linux only, not on a real Windows PC. Phones always fill the screen and hide the window options.
- Menu text size scales text made through the shared helpers (most screens). A few labels with hand-set font sizes (some battle HUD numbers) keep their size; very large menu text can crowd the 1280x800 layout.
- Vibrate only works on Android builds (Input.vibrate_handheld) (the Android preset now asks for the VIBRATE permission, a normal permission with no prompt).

## Easier by default (2026-12-04, polish thread)
- New profiles play at the new Story power level against the Easy AI (Thomas found 0.31 too hard). Story was not balanced with simulations yet; it only scales numbers (your Nexus x1.5, champions and effects x1.25, level-ups 25% sooner, enemy units x0.85, enemy Nexus x0.8). Profiles that already chose a level or AI keep their choice.

## Art on phones (2026-12-04, polish thread)
- The fix for missing phone art (pictures imported as textures) was checked with an exported Android pack on desktop, not on a real phone; the exact reason 0.31's plain files did not show on Thomas's phone was not confirmed.

## Board tiles and keyword looks (2026-12-04)
- Rules text on board tiles is cut to two lines; longer text ends in "…" and needs a hover to read in full.
- Board tiles crop each card picture to a landscape strip around its upper middle; a few pictures with the subject low in the frame lose part of it. The full card shows on hover.
- Some keywords have no board look on purpose (ones that only act once, such as Last Breath, Attune, Herald, Omen); they show their icon only.
- Board pictures use the small art copy without mipmaps, so they can look slightly grainy when shrunk; same as the old board cards.

## Star power rework (2026-12-04)
- With all six stars at level 30 most champions beat Nightmare Ashen Road nearly every time in bot simulations, even at Normal power; Story is easier still. The adventure flow thread is raising enemy Nexus with run power and adding enemy node effects to balance this.
- Bot simulations do not use every star well (choices, timing), so a human player may find some stars stronger or weaker than the numbers say.

## Power pass (2026-12-04)
- Player powers, relics, items and cards are all stronger; enemies are unchanged here. Expect high win rates until the adventure flow thread's enemy node effects and Nexus growth land and are tuned.
- A few power and relic texts could not be matched by the pass and were left at their old numbers (listed by the script as SKIPPED).

## Phone fixes (2026-12-04, scrolling/boss HUD thread)
- The boss HUD fix is a likely cause, not a confirmed one: the HUD stayed on screen in every boss fight under xvfb at PC and phone sizes, so the camera hole and rounded corners of a real phone are the suspects. get_display_safe_area was not tested on a real phone; if part of the HUD is still hidden, Display > Screen edge space > Medium or Large adds room.
- Touch scrolling was tested with synthetic touch events under xvfb (tools/scroll_check.gd), not on a real phone.
- Playstyle categories, themes and skill levels for the bundled champions are hand-picked judgements (tools/champion_profiles.py), not measured; champions from other packs get a guessed playstyle and "intermediate" unless they set the fields.
- The "local" screenshot scenario errors (menus.local is null), a dev-tool issue only.

## Quenna on Nightmare Crown (2026-12-04)
- In bot runs Quenna still loses most Nightmare Crown runs at The Feast Lord (g1): at round 5 she often has a much bigger board and the boss is untouched, so the bot seems not to attack there. Not investigated further; may be an AI attack decision with Challenger/Vulnerable rather than a card problem.

## Second level-ups (2026-12-04)
- Eternus has no level-up by design (playing him wins), so he has no final form.
- With all six stars some final forms arrive in most Nightmare battles (star head starts count toward the same counters, for example Grask, Oriel, Brannoc, Hesper); in short Nightmare battles others rarely arrive (Sola, Tibbet, the twins, Tova). Watch these if second level-ups feel too common or too rare.

## Relic upgrades, Weekly Cache and world adventures (2026-12-04)
- Relic ranks scale only damage, heal, drain, stat, stack, forge, countdown, foresee and spell-mana numbers; card draw, mana gems and summon counts stay the same on purpose. Relics with nothing to scale get a start bonus (max Nexus, gold) instead. Ranked relics were not balanced with simulations yet.
- A relic's upgraded text is made by swapping its numbers; when one number means two things the text lists the changes instead ("Upgraded: 2 -> 3").
- World adventures reuse the existing adventures as chapters, so each chapter repeats its opening (power pick, one battle, support champion). Two of the four worlds use the adventures added in PR 58.
- The Weekly Cache counts finished adventure and mode runs only (not single battles or tournaments). Caches pile up to four; older ones open themselves (relic picks take the first choice).

## Bug sweep (2026-12-04, polish thread)
- The studio model reads base content only after a reload (main.reload_content sets studio.model.db = base_db) but was created with the full game content, so bundled pack entries show in the studio list only until the first save or reload. The pickers now list only what the model can read; making the studio see bundled packs throughout is a design choice left open.
- tools/monkey.gd presses buttons through their signals, so it does not test real touch or mouse input (tools/touch_check.gd does).

## Stop tiers, traders, journeys (2026-12-04)
- The bot simulators (tools/simulate_adventure.gd, the deterministic run test) leave traders without buying anything, so sims undersell traders.
- (Fixed 2026-12-05) Every bundled champion now has a hand-written story over the default legs, and packs load journeys.json. Champions made in the studio still use the default template text.
- Library events use pool-less rewards, so a library event's card choice draws from the adventure's default card pool.
- Burden items have no pictures; a damaged card shows the card's own art with the item's name.
## Worlds Beyond pack (2026-12-04)
- Mutations pick from Tough, Quick Attack, Overwhelm, Lifesteal, Regeneration, SpellShield and Challenger; a repeat roll of a keyword the unit already has is wasted.
- Kaiden's giant forms are champion cards outside the level chain: he levels when he shrinks back (his giant form has no level-up of its own).
- Iai only fires when the unit blocks, so Hayato depends on the enemy attacking; sims put him at 19/60, at the low end of mid-roster.
- Ottilie's seance ghosts are Ephemeral and go back to the grave when they vanish, so a dead ally can be counted again in "allies that died" (it reads as the same ghost haunting again).
- The pack's art is found art (old prints and paintings), so it looks different from the generated base art by design. Pack keywords have no icons yet (base keyword icons are only required for base keywords).

## Card power curve (2026-12-05)
- Enemies that play champion starting decks now get weaker foe copies (base:foe_starter_*) and the Enemy strength
  setting scales every enemy card, so lifting a player card no longer lifts those enemies in full.
- The curve weights are rough (tools/card_curve.py): cards built on champion resources (counters) or rare ops are scored
  with guesses, and a few strong synergy cards score far over the curve. Use sims for final balance.

## Battle juice (2026-12-05)
- Only one target per spell gets a bolt (the engine's cast record keeps the first pick of a multi-target spell); the other picks still flash when hit.
- Overwhelm spill and Impact have no strike of their own: their Nexus hit now lands with the blows, with no streak to the Nexus.
- Paying Toll from your own Nexus counts as Nexus damage, so it breaks a flawless victory.
- Feel (slow-motion length, shake strength, heartbeat strength) was tuned from recorded frames in software rendering, not yet on a real phone or with a mouse.

## Studio (2026-12-05, studio walkthrough)
- Fixed (second studio pass): trigger changes now fix words that no longer fit, relics/powers/items take pictures, custom
  keywords take icons, and long drop-downs have a Find box.
- After a trigger change the studio only offers "that unit" for effects aimed at groups of allies; other targets (enemies,
  your Nexus) are left as they are, and hand-written card text only has the trigger's name swapped.
- An exported studio pack installed beside the studio copy shows the same champions twice until one is disabled.


## Run recaps, cosmetics, Take back (2026-12-05)
- Best plays come from battle totals; they do not name the card that dealt the biggest hit.
- Runs finished before this change have no recap and are not in Battles > Runs.
- Take back is often unavailable against the AI: most of your moves pass priority and the enemy answers at once, and any
  draw or random result ends it. It is meant for a misclick, not for trying lines.
- Cosmetics come from one built-in list (assets/cosmetics/cosmetics.json); packs and the studio cannot add new ones yet.

## Release 0.34 (2026-12-05, polish thread)
- The APK is 87 MiB (about 91 MB). Card art is 63% of the pictures; another few hundred card pictures will need smaller phone pictures again (tools/android/stage_project.py MOBILE_WIDTH) or re-encoded music (22 MB of Ogg).
- On a 1280-wide window an adventure battle with several chips (enemy effect plus Din, Gambit, Season or Cadence) clips the rightmost chips and the seed; hover the chips that show for their details.
- tools/playtest.gd and the bug hunter run in the cloud with software rendering; nothing here was checked on a real phone or a Windows PC.
- The Godot test suite peaks at about 13 GB of memory in the cloud container (28258 checks); running it beside other Godot jobs gets it killed for lack of memory. Run it alone.

## Install warnings on Windows and Android (2026-12-05)
- The Windows exe is not code-signed, so SmartScreen ("Windows protected your PC") and browsers still warn on every
  new version; Smart App Control on fresh Windows 11 installs blocks it. Fixing that needs the Microsoft Store or a
  certificate (docs/SECURITY_WARNINGS.md lists the options and costs; Thomas decides).
- The Android signing key is committed to the public repository. Fine for sideloading, but it should become a
  private key (with v3 key rotation, so updates keep installing) before the app is registered for Google's
  developer verification (UK enforcement expected in 2027).
- The Android versionCode is fixed at 30 in export_presets.cfg; equal codes still install over each other, but a
  store listing would need it to rise with each release.

## Speed (2026-12-05, list speed thread)
- Sandbox Battle lab: its add lists fill when first opened (about 30-60 ms the first time a list opens).
- The first Codex visit still builds the reverse index (~180 ms of its ~380 ms on desktop); later visits are quick.
- Quests opens in ~100 ms; every battle move still rebuilds the whole battle screen (11-12 ms median on desktop,
  most of it making card widgets and the hand). Start-up is still mostly script compiling (~1 s on desktop).
- user://art_thumbs grows with every card picture seen (about 25-60 KB each); since 2026-12-10 it is trimmed at start to 400 MB on PC / 200 MB on phones, oldest first.
- Big card previews decode on a worker thread: the first time a card is hovered its picture can appear a frame or two late.
- The speed-ups were measured headless on a desktop CPU only; nobody has timed them on a phone yet.
- tests/run_tests.gd runs every test inside _initialize, so nodes queued for deletion are never freed: the run holds
  about 9-10 GB by the end (16 GB machines only just fit it). Anything that adds nodes per list row to off-screen
  UIs can get the run killed with no summary line (exit 137).

## Full-art lane cards (2026-12-05)
- The automatic picture cut (CardWidget.art_focus) is a heuristic: on museum pictures with a lot of paper margin or
  text, or busy scenes, it can pick a band without the face. There is no per-card override yet.
- Not felt on a real phone yet; checked at 1280x800 and the 1778x800 touch layout in screenshots only.

## Release 0.35 (2026-12-05, polish thread)
- The APK is 92.8 MB (88.5 MiB). Pictures are now about 60% of what can still be cut without it showing (cards are 240 px wide on
  phones, big previews are softer than on PC); the next large art batch should re-encode the music instead (23 MB of
  Ogg in the APK; needs ffmpeg in the build) or split art into a separate download.
- The Store .msix is built by release.yml but nobody has installed it from the Store yet (Thomas uploads it in Partner
  Center).
- As before, nothing here was checked on a real phone or a Windows PC: the playtests run in the cloud with software
  rendering.

## Full screen, map dragging, shop (2026-12-05, polish thread)
- Full screen itself could not be seen in the cloud: Xvfb has no window manager, so the window never really changes
  size there. The mode switch is checked (the game asks for borderless full screen on a new save) and the layout is
  checked by setting window sizes by hand (tools/window_check.gd). Not yet seen on a Windows PC.
- On start the window opens at 1280x800 for a moment before it goes full screen (the saved choice is only known once
  the profile is loaded).
- 4:3 and 5:4 screens show bars above and below, and screens wider than 2.4:1 show bars at the sides.
- Other screens than the battle keep the layout they were built with when the window changes shape while they are
  open; containers reflow, but anything sized once (a few fixed-width panels) only catches up on the next screen.
- The map's zoom and place are kept while the game runs, not saved with the adventure.
- Shop: with many wares (eight or nine) on a 1280 wide screen the cards are drawn at about two thirds size so the
  row fits; hover or long press shows the card large. The run panel (deck list, powers) is hidden in the shop when the
  wares need its width.


## Star powers and max-star difficulty (2026-12-05, star uniqueness thread)
- At level 30 with every star, base champions win 10/10 even on Nightmare: Crown of Ash (enemy strength "weaker"), on main before and after the star pass. Max-star Nightmares are close to auto-wins; the enemy scaling (enemy_scaling.stats_from_powers) needs a retune for that.
- Still weak at max stars on Nightmare Ashen Road (30 runs): Kaiden 2, Hoshi 3, Kessa 6, Ada 7, Agathe 7 (were as weak before the pass); Eternus 0/10 by design.

## Enemy blocks and Challenger picks (2026-12-05)
- The Easy AI still chump-blocks only when it is in danger, so a big attacker against a small enemy board often goes
  through; that is on purpose (Thomas wants to feel powerful). Normal and Hard block as before.
- The block pause only shows when Auto pass would otherwise resolve the fight at once; with a playable Fast spell
  you already see the blocks while you decide.

## Astralab court (2026-12-05)
- The .astrapack versions bend a few rules to fit Astralab's vocabulary: Casimir's final form buffs the unit it takes
  at Round Start (no "when you take a unit" trigger there), Thessilune's levelled forms deal their damage when you
  play a swap card, and level-ups count Astralab journal entries. Realmsworn keeps the original wording.
- astralab.win's own bot never casts Ilyth's Hatch or Star-Seed spell, so Ilyth loses most bot-vs-bot simulations
  there (1 of 20 vs Executioners). Not yet checked by hand in a game played by a person.

## Screens that fit (2026-12-05, polish thread)
- Checked at layout sizes in the cloud (Xvfb), with real touch and mouse events, not on a real phone: safe-area
  margins (camera holes) only exist on a device. If a button is still off screen on a phone, a screenshot and the
  phone model are needed.
- The sweep (tools/scroll_check.gd) reads labels, buttons and card text boxes. It cannot see text that a screen draws
  itself (map stop names, board tiles, keyword icons) or text hidden under another control.
- Card text that is too long for a small card shrinks to a floor size and is then cut; the sweep found none at reward
  and shop sizes, but support champion cards on a phone are small (scale about 0.8). Holding a finger on a card
  shows it large.
- Studio on a narrow window: a very wide form row now scrolls sideways instead of fitting. The studio's star and map
  boards keep their own drags, so a finger drag that starts on them does not scroll the form.
- The Large and Largest text sizes were not swept.

## Synergy buckets (2026-12-06)
- The studio champion editor does not edit "synergies" yet (the field is kept and validated; custom champions without it get a guess from their starting deck).
- Thievery (14 cards) and Landmarks (22) have few cards in the base offer pool; the overhaul's 300 new general cards should add some. Spellcraft (every spell) and Empower are broad, so champions led by them see a wider mix.


## Phone card art pack (2026-12-06)
- Not yet tried on a real phone: the download (HTTPRequest on Android), the system file picker handing back a
  content:// path for "Install from file", and mounting from user://. The same code ran on desktop against the APK's
  exported files.
- A CI-artifact APK (not a release) points at the release page of its version, whose pack is a different build, so
  its Download says the file does not match: install the .pck from the same CI artifact with "Install from file".
- Each new release with changed art means a full new download (about 40 MB); there are no partial updates.

## In-game updates (2026-12-06)
- Only versions from the first one with the updater can update themselves: 0.38 and older must be downloaded by hand
  once more.
- Not yet tried on a real phone or by a player on Windows. The Windows swap runs in CI on a real Windows runner
  (build-windows.yml), but the Android hand-off to the system installer (FileProvider + REQUEST_INSTALL_PACKAGES)
  has never been seen on a device.
- The updater trusts GitHub over HTTPS plus the release's SHA256SUMS.txt (both come from the same release). It does
  not check the build-provenance attestation or a signature, so it is exactly as safe as downloading from the
  releases page by hand.
- A Windows antivirus could still dislike a program that replaces its own files. The swap uses no scripts, and every
  release is Defender-scanned before publishing; if a player reports a flag, see docs/SECURITY_WARNINGS.md.
- GitHub allows 60 unauthenticated API calls an hour per address; the game checks by itself at most every 10 minutes
  (at start and when the main menu opens; 0.39 and 0.40 only at start, at most every 6 hours) (Check now
  can hit the limit and then says so).
- A Windows game folder that the game can't write to (for example under Program Files) can't update in place.

## Pages a little taller than a phone screen (0.40 release checks)
- Found by tools/monkey.gd's page check on the phone layout (1778x800), not yet fixed: the Battles page in one of its
  tabs asks for 12 px more height than the screen has, and one Studio tab for 11 px (a long wrapping label). While
  such a page is open its bottom edge is cut by that much; since 0.40 the next screen is the right height again.
  Each needs its tall part moved into the page's scroll list. Re-run `godot --headless --path . -s tools/monkey.gd --
  steps=2500 seed=801 phone` a few times (the walk differs from run to run) and read "tallest parts".

## Overhaul Phase 1 part 1 (2026-12-06)
- No bundled card uses Siege, Fleeting or the new subtype words yet; the Phase 2 content threads add them.


## Foes and enemy tuning 2 (2026-12-06)
- Max-star champions still win normal (non-Nightmare) adventures in about 3 bot rounds: by round 2 the champion is
  levelled and large from the early draw, level rewards and Story numbers. Higher Nexus alone does not fix that; the
  star power rewrite and the overhaul's final balance pass (player side) should.
- At level 1 a few Nightmare-tier foes are near-unbeatable for bots (Blank Page decks you out with mill plus discard,
  Unending March, Teeming Dark, Long Night). They only appear in Nightmares (tiers 10-13), but watch them in the
  balance pass.
- Pack foes are not exported to the .astrapack files (Astralab has no enemy line-ups or powers; tools/export_astralab.py
  only carries cards and champions). Studio Champions (an exported pack) has no foes.

## Pack adventures (2026-12-06)
- Sims at level 30 with all stars: The Thorned Throne (8) is harder than The End of Days (10): 68 vs 84 wins of 145.
  The Phase 3 balance pass should even them out.
- Pack adventures carry "foes": "region", which does nothing until PR 139 (pack-themed run-time foes) is merged.

## Adventure powers batch 3 (2026-12-06)
- The 27 subtype powers need 3 deck cards of their subtype; only a handful of cards carry subtypes today, so most stay
  out of offers until the Phase 2 subtype tagging lands.
- Pack powers were not simmed in tools/power_sim.gd (it loads the base game only); they play out in bot games
  without errors. The Phase 3 balance pass should sim them with their packs.
- Reward screens do not mark a power that fits the run's synergy buckets (cards get a SYNERGY mark).

## Update offer on the main menu (after 0.40)
- 0.39 and 0.40 themselves still ask only at start-up and at most every 6 hours, so the offer of the next version
  can again be missing on their main menu for up to 6 hours after their last check: Settings > Updates > Check now
  finds it at once. Versions after 0.40 ask on every visit to the main menu (at most every 10 minutes).

## Star powers rebuilt (2026-12-06)
- The new stars of all 145 champions are not balanced by sims yet (overhaul Phase 3 balance pass).
- Base champions' new stars are not balanced by sims yet (overhaul Phase 3 balance pass). Expansion 1, Worlds Beyond
  and Astralab champions still have their old stars until their batches land.
- The new star powers have no pictures yet: icons are painted after every batch is written.
## Signature relics and Marks rebuilt (2026-12-06)
- Sims run 8 battles a side, so single results are noisy (a few pieces show a negative change, e.g. Specimen V's
  3-star Mark, Liesl's relic). The Phase 3 balance pass should re-run tools/mark_sim.gd with more battles.
- The star power rewrite (tools/star_rewrite.py, another thread) lands separately; re-check each champion's kit
  for repeats once it merges.

## Save export on Android (2026-12-06)
- Settings > Saves > Save to file on Android uses the system "create document" picker and writes to the content://
  path it returns. Reading such paths works (Packs > Browse), writing has not been tried on a real phone yet. If it
  fails, the tab says so and Copy as code moves the same save through the clipboard.

## Gap check fixes (rules 3, 2026-12-06)
- From rules 3 these older notes no longer hold for new battles: equipment can be removed by effects (op unequip),
  summon can place landmarks, spell copies keep every target, and the winner is checked between triggers. Battles
  saved under rules 1-2 still play the old way.
- No bundled card uses unequip, the equipped target kinds or spells_cast_round yet (new content can).
- The AI answers in the longer trick window with its normal reaction logic; it does not plan a chain of tricks.
- The deck view lists cards by name and cost only; it was checked by tests and not yet seen on a phone.

## Keyword buffs (2026-12-06)
- tools/power_sim.gd, mark_sim.gd and ai_duel.gd still set up battles without a rules version, so they play rules 1
  (no Phase 1 rules, no keyword buffs). tools/keyword_sim.gd, simulate_adventure.gd (through encounter_config) and the
  game's BatchSim use the current rules.
- Omen and Riddle now draw a card: in the keyword sim, where every follower drew, the deck ran out in about 1 battle in 5.
  With 20-card starting decks, watch for deck-outs in decks with many of them (balance pass).
- card_curve.py still charges the old keyword weights, so buffed-keyword cards score as before.

## Phase 3 balance pass (2026-12-06)
- Sims are bots on both sides; a person usually wins more. Targets were set on the bot numbers as before (max-star
  Nightmare Ashen Road near 14 of 20).
- The other Nightmares sit lower than Ashen Road for max-star bots (Crown, Hollowfen, Gauntlet; see the report). The
  bot is known to play badly against The Feast Lord (Crown).
- Max-star fights in Normal adventures still end by round 3 about a third of the time (burst from star powers and
  levelled champions); the average is 4.5-6 rounds.
- Quick Attack and Tough were left as they are (slightly under their card cost in the keyword sim); a buff needs a
  rules version of its own. Deep stays strong with 20-card decks (player side, not weakened on purpose).
- Champions that lose every max-star Nightmare in the sims: the Astralab champions Aldwin, Mirabel, Morvath,
  Rev Eternus and a few others (listed in the report); a champion pass could look at them (buffs only).
- Fresh champions (level 1, no stars) on 3-star Undercity won 11% of bot runs after the pass (19.7% before): the
  faster Nexus growth also counts powers gained during the run. Lower ENEMY_SCALING per_power in enemy rules version 4
  if players feel it.

## 0.50 release (2026-12-06)
- A battle saved half way in 0.40 starts again from round 1 in 0.50 (its cards changed, so its saved moves cannot
  be replayed). The adventure itself, its map, deck, powers and relics carry over.
- 0.39 and 0.40 only look for updates at start-up and at most every 6 hours: updating to 0.50 may need Settings >
  Updates > Check now. From 0.50 the main menu asks on every visit.
- The Windows download is about 800 MB (673 MB of pictures). If it keeps growing, the PC build needs smaller
  pictures or an art download of its own, like the phone.
- Out of date above: "The new star powers have no pictures yet" and "still have their old stars until their batches
  land" (Star powers rebuilt). All 872 star powers of all 145 champions are rewritten and have their pictures.
- Not seen on real hardware: the update offer and install on a phone, a save file written through Android's file
  picker, full screen on a real Windows PC. Balance numbers come from bots, not from people.

## 2.0 release (2026-12-06)
- Phone battles with Settings > Display > Screen edge space on Medium or Large: the battle page asks for 758 px plus
  the margins (796 of 800 at the default), so it is 10 to 26 px taller than the screen and the bottom of the hand
  strip is cut. Already so in 0.50 (the table's heights are constants in main.gd: ENEMY_HAND_H, BACK_H, LANE_H and
  the hand strip). A fix has to let the table give up height, or keep the top and bottom padding out of battles.
- The VS intro stays up for 5 seconds; moves made by tools during that time happen under it (playtest pictures of
  "round 3" can still show the intro).
- Not seen on real hardware: the new look on a real phone and PC, the main menu's update offer (0.50 is the first
  version that asks on every menu visit), a save file written through Android's file picker.
- Sound effects everywhere (2026-12-07): the new CC0 files were chosen by name and length, and the code-made
  keyword, region and champion sounds by recipe; none were heard on real speakers. Some may be too loud, too quiet
  or not fit their moment; tell us which and they are easy to swap (tools/sfx/build_sfx.py, tools/sfx/sound_map.py).
- The Hollow Carnival (2026-12-07): sims are 4 games against each base champion (160 games), so a champion's
  number can move by about 5%. Calliope (77%) is high but kept, since player power is never lowered. Balloons and
  Asleep were only played by the AI in sims; nobody has played the set by hand yet.

## 2.1 release (2026-12-07)
- Phone pictures are a little smaller than in 2.0 (cards 224 px wide, items 240, WebP quality 0.56) to keep the
  phone art pack under 100 MB with 8,301 pictures. Not yet seen on a real phone; big previews may look a little
  softer. The PC build keeps the full pictures (its zip grows with every art batch).
- Still open from 2.0: on a phone with Settings > Display > Screen edge space at Medium or Large the battle page is
  10 to 26 px taller than the screen (the default fits).
- Main menu update offer (found 2026-12-07 after the release): in 2.0 and 2.1 the UPDATE AVAILABLE panel sits under
  the menu list and runs off the bottom of the screen at PC and phone sizes, so its Update now button cannot be
  reached there (the phone CARD ART panel the same way). Fixed for the versions after 2.1 (the notices now sit in
  the bottom right corner and grow upwards). Until then: Settings > Updates > Update now, which works.

## ElevenLabs music terms (2026-12-07)

- The music made with ElevenLabs is fine in Realmsworn as it is: free, no ads, no sales. ElevenLabs' self-serve
  plans exclude "Studio Games" (games that are sold, show ads or make money another way AND are on more than one
  platform). If the game is ever sold or funded by ads, ask ElevenLabs for written approval or move to their
  Enterprise plan first, or switch back to the CC0 music (remove content/base/music/ai_music.json). The sound effects
  have no such limit. (Read from search summaries of their terms; elevenlabs.io is not reachable from the cloud.)
- Phone music grows from about 25 MB to about 44 MB (mono 32 kbps; lower settings save almost nothing). With the AI
  sound effects the CI APK measured 92 MB after PR 186 (2.1 was 64 MB); phones now get smaller copies of the sound
  effects (stage_project.shrink_sfx, 8.3 MB -> about 5.5 MB). If the APK needs to shrink further, the music could
  move into a download like the phone art pack.
- Sounds and music were chosen from briefs and checked by ear only on the listening page, not on Thomas's devices.


## Champion buffs (2026-12-07)
- Dorrit, Garrow, Ottilie, Sigrun and Tessaly were reworked after the buff pass. Garrow (5 of 16 Nightmare runs) and Tessaly (6 of 16) are still below the roster. Reflections no longer act on the enemy's side (Immobile, shatter at Round End), so a battle with Reflections that was left half way replays differently (docs/balance/champion_buffs_2026-12-07.md).
- Card stat changes are not gated by a rules version, so a battle left half way may replay a little differently.

## 2.2 release (2026-12-07)
- Screen edge space Medium/Large also overflows on a 1280x800 PC window (the battle page, Battles and Tutorial; the
  Tutorial page's lesson grid is 1214 px wide whatever the margins). The default setting fits.
- The APK is about 93 MB (89 MiB) with the new music. One more large audio batch would take it past 100 MB: move
  music into a download like the phone art pack first.
- The new music, sounds, card weight and the constellation page by touch are not yet seen or heard on real hardware.
## Phone layout (2026-12-07)
- Phone board: board cards stay about as big as on the PC table (their own text about 6 sp on a 6.5 inch phone;
  hold a card for the full view). The right column's small buttons (Clear, Pass instead) are about
  27 dp tall. Sandbox battles keep the PC table (its tools drawer). Not yet seen on a real phone.
- The studio, sandbox and packs pages keep the PC layout on phones (dense making tools).

## Performance (2026-12-07, perf thread)
- Start-up is now mostly script compiling: about 1.5 s of the exported build's 2.45 s on the cloud CPU (main.gd
  preloads about 66 scripts; adventure_screens and its preloads alone take about 0.7 s from source). Loading the
  adventure screens on first use, or compiling them on a thread after the menu shows, is the next step.
- Every battle move rebuilds the whole battle screen (main._refresh, median 18 ms on a desktop CPU, likely 50+ ms on
  a phone). A partial redraw is the next big battle win.
- The Codex builds a reference index of all content when it opens (about 0.6 s of its 1.1-1.4 s first open).
- Long lists (Cards library 4,459 cards, Studio cards) still make one placeholder node per entry: about 0.2 s to
  build and free on a desktop. A row-based virtual list would remove most of it.
- GL draw calls (Mesa software GL under xvfb, so counts only): about 1,100 per idle battle frame, ~320 on the home
  screen. A card back is about 36 draw calls (anti-aliased lines, circles and polygons are not batched); the two deck
  piles and the enemy hand are about 400 of the battle's. Not measured on a phone GPU.
- Loaded content takes about 86 MB of RAM per CardDB; peak RAM after visiting every screen is about 470 MB (desktop,
  pictures in VRAM not counted: about 186 MB of textures in a battle with the caches full).
- Nothing in this pass was timed on a real phone. One-core runs (taskset) stand in for a weak phone; there, pictures
  decoding on worker threads share the one core with the main thread.

## 2.3 release (2026-12-07)
- Phone layout: the card upgrade page with three choices (scroll_check heavy_upgrade) is up to 300 px taller than
  the 600 px page and scrolls as a whole.
- Phone layout: most battle buttons are still under 44 dp (phone_audit: combat median text 8.9 sp, smallest tap
  27 dp); the phone board has no height to spare.
- tools/monkey.gd and tools/playtest.gd have no phone-layout option yet; the 2.3 sweep used scratch copies (see
  PROGRESS.md "2.3 release sweep").

## Phone music download (2026-12-07)
- The music pack has only been mounted in a headless stage here, not on a real phone; the CI APK is checked for the
  core tracks and music_pack.json. Phones without the pack hear only the core tracks (no region music).
## Treasures and levels to 10 (2026-12-07)
- Level 10 relics run their effects twice (draws and made cards stay once, like prestige tiers). That is the
  intent (Thomas: "silly powerful"); sim numbers will follow in a later balance pass, never a nerf.
- A treasure carried into a run is a normal deck card in battle: the enemy can still answer it (kill, silence).
- Old saves keep their Treasury list; those treasures now show in the Vault at level 1.


## Set adventures 2 (2026-12-07)
- Nightmare: When the Mountains Walk is the easiest of the four new Nightmares in sims (58% of max-star bots win; the
  others 39-51%): max-star runs that pass its first two mid-bosses rarely lose later. More Nexus, a stronger final boss
  and a later omen hardly moved it; raise its early mid-boss powers if players find it easy.
- The 3-star set adventures keep their own enemies (no rolled foes), so the sets' new and old foes appear only in the
  6-star adventures and the Nightmares.

## Hellbreak pack (2026-12-07)
- The pack adventure and the ten champions were simmed with tools/champion_matchups.gd only (games=4); no full
  balance_sweep of the adventure yet.
- foes_packs.py, pack_adventures.py and foe_power_looks.py rewrite other packs' files when re-run: keep only hellbreak's.
## Related-card panel (2026-12-07)
- The panel follows effect data only: a power whose effect picks a random card from a pool (no card id in its data)
  shows no card, and a bonus star that puts an item on a key card shows that card (it is the card that changes).
- Not yet tagged: champion page Gameplan rows, curse/duo texts, adventure setup's Journey leg texts. Not felt on a
  real phone yet (long-press opens it; check it does not fight the long-press tooltip).

## 2.4 release (2026-12-08)
- A battle left half way in 2.3 restarts from its first turn in 2.4 (content changed under its saved moves; the run
  carries on). Content changes are not versioned like Combat.RULES, so this can happen whenever a release changes
  star powers or cards a saved battle uses.
- Phone layout: the item reward page with long item texts (scroll_check heavy_item) is 6 px taller than the 600 px
  page and scrolls as a whole, like heavy_upgrade (PHONE_ITEM_TEXT_W 200).
- Phone layout with Menu text size Large: monkey seed 954 saw the Tutorial page and a battle page taller than the
  screen once; not reproduced by scroll_check or battle_fit_check at any menu text size.

## Treasure Vault freeze in 2.4 (fixed 2026-12-08, thread "Redesign treasure rewards like relics")
- 2.4 froze (minutes) on Collection > Treasures with every pack loaded: TreasureUI.all_treasures() walked every card
  (4,969) and was called again inside the Vault's and picker's sort comparisons. It is now built once per loaded
  content (keyed by the CardDB) with an order map (order_of); Progression.owns_treasure no longer copies the treasury.
  The Vault opens in about 80 ms on PC and phone layouts (`tools/list_perf.gd -- treasures`, `-- 2400x1080 phone treasures`).

## Light 3D board (removed 2026-12-08)
- The 3D battle board of 2.5 (Settings > Display "Battle board") ran poorly on Thomas's phone and used close to 1000 MB on his PC, so it was taken out; the flat 2D board is the only one. No known issues left from it.
## Slow pages sweep (2026-12-08)
- All timings are headless on the cloud CPU; nothing was timed on a real phone. The first visit to Studio and to Cards in a session still takes about half a second on a desktop (script compiling), and the first Codex visit after a game update or a pack change rebuilds its index once (about a second on a desktop).
- `CardDB.content_card_ids`, `Marks` and `CardText.glossary` keep their answers while their tables keep the same size: code that swaps one entry for another in place (same count) without reloading content would see the old list. Content reloads always make new tables.

## Painted battle effects (2026-12-08)
- Not yet seen on a real phone: Automatic picks the Light quality there (no bent-air rings or burning cards, fewer pieces). If a phone stutters in big fights, Settings > Display > Painted battle effects > Off.
- 3D board: painted quads face the camera, so a layer's spin does not show there (2D only); shock rings and burning cards are 2D only.
- Batch 3 (2026-12-08): the painted pictures add about 12 MB to the APK (654 small WebP files, imported lossy). Particles are CPU particles that run at the battle speed but ignore hit-stop and slow motion. A champion, keyword or region added later has no painting of its own until vfx_art.py is re-run for it (it falls back to the shared pieces; tests/test_vfx_art.py fails until then).

## 2.5 release (2026-12-08)
- Phone layout with Menu text size Large or Largest: Play local with a message (Largest) and some reward pages
  (heavy_midboss_reward at Large, heavy_draft at Largest) are taller than the 600 px page and scroll as a whole
  (scroll_check with a scratch copy that sets ui_text_size). Normal text: only heavy_item and heavy_upgrade, as in 2.4.
- tools/monkey.gd with `phone` measures PC-canvas screens (studio, sandbox battles) against the 600 px phone window
  and reports them as too tall (studio 606-633 px, a sandbox hotseat battle 796 px); battle_fit_check `phone
  sandbox` shows the sandbox battle fits its own 800 px canvas, so these are monkey reports, not phone problems.
- The phone art pack is about 96.5 MB (9,865 pictures): the next art batch needs the next lever in
  tools/android/stage_project.py (powers 160, relics 240, items 224).
## Feel pass (2026-12-08)
- Nightmare win rates are measured with bots at level 30, all stars, no relics, treasures or pets; real max-star players are stronger. The Ninefold Gauntlet (difficulty 9, 50%) is harder than the Crown (10, 62%).
- Enemy effect numbers round in steps: an `effects` threat above about 0.62 (1.75x at max threat) turns printed 2s into 4s and halves max-star wins (Crown 72% -> 33%).
- Hellbreak starting decks and Celandine were weak (deck strength, not AI); buffed in the feel pass (Hallowed Censers from level 1 and more, docs/balance/feel_pass_2026-12-08.md section 4). Harrow is still the lowest at max-star Nightmare (about 4 of 12 runs).

## PC music and sounds download (2026-12-08)
- Not yet seen on Thomas's real PC: the MUSIC & SOUNDS panel, the download, and the automatic fetch after the first in-game update to a version with the pack. CI checks the real Windows build with and without the pack (build-windows.yml).
- Players who update by hand into a new, empty folder from a version that had all the audio inside also get the automatic fetch (the version that ran last is kept in the save folder); a brand-new install is only offered the download.
- A pack saved beside the .exe is copied into %APPDATA%\Realmsworn once (the game folder may be read-only), so it takes its space twice until the player deletes the copy beside the game.

## PC card art download (2026-12-08)
- Not yet seen on Thomas's real PC: the CARD ART panel, the first download and the small fetch after an update.
- A Pillow (libwebp) upgrade changes every picture's bytes, so the next update downloads the whole card art again; Pillow is pinned in the workflows for that reason. A build made outside CI with another Pillow does the same.
- The first update from a version that shipped its pictures (2.5 and older) hashes the art folder once (a few seconds) before it knows what to fetch. If 2.5 was built with another Pillow than the pinned one, that first update downloads the whole art zip.
- A full download needs about twice the art's size free on disk for a moment (the zip, then the pictures).
## Design-space champions (2026-12-08)
- Signature Move is untargeted on purpose (its effects pick their own targets) and only shows as a top-bar chip; there
  is no drag-to-target move yet. Veiled units show their real card to the player who set them only through the unit's
  subtitle and the battle log. Set Snares show as a count in the battle bar (SnareChip: yours named on hover/tap, the
  enemy's hidden), not yet as face-down cards on the board (2026-12-10).
- Surge is on by default; the battle bar's SURGE chip turns it off for your next plays (it stays off until pressed
  again, also in later battles of the session). The AI always surges when it can.
- 2026-12-10 re-check: at Nightmare with all stars Mabyn (about 1 of 12 runs), Kragmaw, Pascal, Ondine and Raskol
  (4-5 of 12) still win less than the base roster (about 9 of 12), although each wins 67-84% of Play local games
  against the 40 base champions. Halja's second level-up stays rare with the AI (it casts its Key Shards instead of
  holding them); a player who holds them levels her as written. docs/balance/design_space_recheck_2026-12-10.md.
- Sims of the 20 are in docs/balance (or the PR); champions are only ever buffed.

## Sharper PC pictures (2026-12-08)
- The first update to the build with the git JPEGs downloads the whole PC card art once more (~1.34 GB; the pictures' bytes all changed from WebP to JPEG).
- The git card pictures are 704 px wide, so the full card view on a 1440p or larger screen (about 905 px wide) still stretches them a little; the 896 px originals are not in git.
## PoC menus (2026-12-08)
- The support champion pick still uses the three-panel layout (now tap then SELECT), not PoC's columns of card rows.
- Rail and pill buttons on a phone are 60-62 px of the 600 px canvas (about 42 dp), a little under the 44 dp target, like the rest of the phone layout.
- World map pins are placed by hand in assets/maps/world_maps.json; a new region or set without a place fails tests/suites/poc_menus.gd.

## Power dials (2026-12-09)
- Balanced numbers come from the balance loop's sims (tools/balance_loop.py, the AI on Easy playing both sides with every champion at level 30 and max stars), not from people playing; the targets in tools/balance_targets.json are first guesses at "fair but winnable". Fast Nexus-damage champions (Ottoline, Vosk, Tilda, Dagny, Seren) still win about 3-4% of Balanced battles by Round 3. Card text shows dialled numbers for Deal/Heal/Drain and +P|+H only; other numbers in text (counts, costs) stay as printed.
- The DIFFICULTY TIERS panel starts at 1.0 everywhere; the Balanced steps carry their own per-tier numbers on top (Power Fantasy has none). Panel numbers apply to every preset, Power Fantasy included, only once you change them.
- Custom dial choices pay no reward bonus (only the Balanced preset pays +25%).
- The Enemies dial raises the AI level only on its Hard (Normal) and Brutal (Hard) steps; the setting still decides when it is higher. Balanced leaves it alone: with Normal AI the first sims fell from 76% to 42% of max-star Ashen Road runs won.

## Memory use and PC art inside the zip (2026-12-09)
- Memory is measured in the cloud with a CPU graphics driver (tools/memory_walk.gd), not on Thomas's PC or phone. On a PC with its own graphics card the picture part sits in video memory, so Task Manager shows less than the RSS numbers in PROGRESS.md.
- The content database (~106 MB for all packs) is the largest single part left; switching packs off in the Mods screen is the only way to make it smaller today.
- Going back to a screen whose letters were trimmed draws its letters again on the first frame (a few milliseconds).
- The first update from 2.6.x downloads the whole ~0.75 GB zip once (the pictures are new WebP files); the old art download is then removed.

## System requirements check (2026-12-10)
- SYSTEM_REQUIREMENTS.md is measured in the cloud only (software Vulkan/OpenGL, server CPU). Not yet seen on real hardware: frame rates on a minimum PC or phone, the OpenGL fallback on a real pre-2015 graphics card or an Android 7/8 phone, and memory on a real phone (estimated 0.9-1.1 GB).

## Weaker phones: memory and the light renderer (2026-12-10)
- Phone memory is measured in the cloud with lavapipe (a CPU Vulkan driver), which itself adds about 0.3 GB at engine start; a real phone's driver costs differ. Nothing was measured on a real phone.
- Light (OpenGL) matched Vulkan in every cloud check (look, effects, frame cost on a CPU rasteriser), but only a real phone shows which is faster on its GPU. The default stays Standard (Vulkan) until Thomas has tried Light on his phone.
- A new Graphics engine choice takes effect on the next start. If a phone cannot start with the chosen engine, deleting the game's data folder (or clearing app data) removes user://graphics.cfg.
- Trimming saved thumbnails removes the oldest ones first; a trimmed thumbnail is made again from the picture the next time it shows (a short decode, no download).
- SYSTEM_REQUIREMENTS.md is measured in the cloud only (software Vulkan/OpenGL, server CPU). Not yet seen on real hardware: frame rates on a minimum PC or phone, the OpenGL fallback on a real pre-2015 graphics card or an Android 7/8 phone, and memory on a real phone (estimated 1.0-1.2 GB).
- The picture thumbnail cache (user://art_thumbs, CardWidget.THUMB_DIR) has no size limit on disk: about 30 kB per picture per size, 32 MB after one walk through the lists; a player who opens every list could reach several hundred MB over time. Worth a cap (oldest first) before low-storage phones run into it.
## Nightmare opening battles (2026-12-10)
- A few champions still run out of cards in a Nightmare's first battle against any foe, because their own draw and toss engines burn the 20-card starting deck by round 4-10 (sims: Hollowmaw, Jalena, Thale, Cyrene, Teodric, Nyx, Rhoswen, Sabine, Morel). That is a champion fix (buffs only), not an adventure one. docs/balance/nightmare_opening_2026-12-10.md.
## Champion puzzles (2026-12-10)
- Puzzles are generated, not hand-made: the enemy Nexus is the best damage 100 random lines found, so a cleverer line than the stored one may exist (the puzzle is then easier than its stars say). Difficulty stars are an estimate from the random search.
- The stored winning line depends on the normal AI's blocks: an AI change can break a puzzle's line (tests/suites/puzzles.gd catches it; re-run tools/puzzle_gen.gd for that champion).

## The Void War (2026-12-10)
- Balanced power setting: the 15 Void War champions win 25% of Ashen Road runs at level 30 with all stars (base roster 56%, Hellbreak + Forgotten 39%). Power Fantasy is fine (100%). Battles there run long (round 8.8); Vael'Kor and Sythrix rarely level up. Not tuned yet.
- Tuned 2026-12-11 (tools/champion_buffs_list.py, "The Void War"): Balanced Ashen Road 16% -> 48% (16 runs each, level 30, all stars; base roster 56%), Power Fantasy 59/60 (was 60/60). Still lowest: Vael'Kor 2/16, Gorvax 3/16 and Lyss 3/16. Found on the way, for every champion: on Balanced, Champion's Call (the level-15 champion draw) sleeps with the other powers until Round 3 (wake_round_power), so its "Round 1" draw comes on Round 3; and star powers cost more enemy Nexus and threat (each counts as a power held) than they give there (base roster 54% with no stars, 51% with all).
- The Void War has three of its four ElevenLabs tracks: the second battle track is planned after the 7 Jan credit reset (battles there play the one battle track until then).

## Upright phone layout (2026-12-10)
- Not tried on a real phone yet: the screen turning (Settings > Display "Screen"), the safe area of a phone held upright (camera hole at the top) and one-handed reach were checked only in the cloud at 1080x2400 and 1080x1920.
- The making and testing tools (Codex, deckbuilder, Play local, simulation, tournaments, library details) have no upright arrangement: upright they widen the canvas for that page, so their letters are smaller there.

## Ascent and Balanced tuning (2026-12-11)
- Under Power Fantasy 3- and 5-star roads stay near 100% at every Ascent level; the ladder bites from 7-star roads and Nightmares, where the road rule puts A11-20. Measured with easy AI and 72 of the champions, 2 runs each.
- Power Fantasy Nightmares at A0 read about 88% with `spread` (the feel pass's 62% used shared seeds). Left as they are; raise them with `enemy_scaling_from {"8": ...}` if wanted.
- The Balanced 3-4 star step (x1.1) was set from a single Undercity sweep (92.4% before), not re-measured after.

## Half-played battles after updates (2026-12-18)
- A battle keeps the content it started with only from the version that has this on. A battle left half way in 2.6.7 or older replays on the new content the first time (as before: it may play differently or restart) and keeps its content from then on.
- Picks from a whole pool ("a random 2-cost spell", "a random follower") read today's cards, so a battle that makes one after an update can get a card it could not have got before.
- Engine changes that are not gated by Combat.RULES still break replays: of 12 battles saved in 2.4, 11 carried on unchanged and one (Tokiko) restarted because an enemy move from 2.4 is no longer allowed by today's engine.
- While a battle plays on its own copy of the cards, its screens show those cards (the old text and numbers), the rest of the game shows today's. The copy goes when the battle leaves the screen.
- Match history replays (Battles > History) still use today's content: they keep their set-up but not their cards.

## Enemy AI round 1 (2026-12-18)
- The newer Normal/Hard play only when the player chose that level: enemies raised by a floor (enemy pressure, the
  Enemies power dial) play classic (AIPlayer.classic) so the default road keeps its win rates. With the newer AI on
  floors too, the Crown of Ash whole roster fell 93.4 -> 88.2%; a later round can bring that in with retuned floors.
- Open-mana respect is a model (hand size and unspent mana), not a read of the player's cards; it made no difference
  in AI-vs-AI games and is untested against people.
- Hard still plans one round at a time; a look-ahead to the next Round Start lost games because the opponent in the
  copy never plays its hidden cards.
## Balanced stars (2026-12-18)
- Fixed: on Balanced, stars made you weaker (each counted as a whole enemy-threat power) and Champion's Call came on Round 3 (docs/balance/balanced_stars_2026-12-18.md, enemy rules 17, dial rule awake_powers). The Void War note above about both is out of date.
- A level-1 champion with no stars wins only about 29% of Balanced Ashen Road runs (every 2nd champion, Easy AI). Balanced is opt-in for experienced players, but a new player who picks it meets a wall; not changed here.
- The 1-star road with a max-star champion wins 93-94% on Balanced (target widened to 75-95%); raising its enemies would have hurt new players there.
## Weak champions (2026-12-18)
- Thale and Morel still win only 3-4 of 12 Nightmare Ashen runs at max stars after their buffs: their decks are plain units that enemy decks also use, so they need cards of their own (docs/balance/weak_champions_2026-12-18.md).
- The Balanced Nightmare 9-10 enemy stats sit on a rounding cliff (0.72 -> 65%, 0.74 -> 50-52% won): tune that tier by its Nexus.
## Weak champions, round 3 (2026-12-18)
- Thale still wins only about half his Nightmare Ashen runs at max stars (roster ~72%), Juno 2 of 6; both lean on deck cards that enemy lists share.
## UI overhaul, the battle (2026-12-22)
- The new battle screen holds more pictures in memory than the old one: about 8 MB more video memory on PC and 22 MB on a phone (hero paintings); frame time is level with before.
- The enemies' answer to Ultimates and Chains was tuned with bots, which let the Ultimate go as soon as it is ready; people who save it for the right moment may find battles a little easier.
## Gilded cards and golden foes (2026-12-22)
- The rates (1 in 40 cards, 1 in 50 battle stops) and the pay are first guesses: no sims, because both are off in tests and sims. At these rates a full page of one region takes many runs.
- The enemy AI does not know that a golden foe flees: it plays its usual game instead of stalling until Round 3 ends.
## Giant bosses (2026-12-22)
- Balance comes from bots (Easy AI playing your side), which aim by a simple rule: people who break the right part first will find giants easier than the sims say. On the Nightmare road the bots beat 57% of giants, about as often as its other bosses.
- Not seen on a real phone yet. A giant's battle costs 2 to 4% more time per frame than another boss's on the test machine.

## The road rival (2026-12-22)
- Not seen on a real phone yet; the pages were checked at phone sizes on a PC.
- The simulated players pick their road without looking at what the rival would take, so the numbers in docs/balance/road_rival_2026-12-22.md are for people who ignore the race or always run it, not for people who weigh each stop.
## Heist runs (2026-12-22)
- Not seen on a real phone yet; the pages were checked at phone sizes on a PC.
- The balance numbers are from before missions, last stands and wild monsters reached main.
- The simulated players follow a fixed plan (always the loudest piece, or always the middle one) and never look at the alarm before they choose, so a person who weighs each piece should do better than docs/balance/heist_2026-12-22.md says.

## Battles with a mission (2026-12-22)
- Balance comes from bots with every battle a mission (docs/balance/battle_missions_2026-12-22.md); a real run has about one in five. Strong decks on Nightmare roads often break the thicker Nexus before the mission is done.
- The enemy AI plans against a mission one round at a time, as it does everything else.
- Not seen on a real phone yet.

## The Encroaching Dark (2026-12-22)
- How fast it spreads (a place every three runs) is a first guess: bots measure single roads, not weeks of play.
- The low, far-away music was only checked by its settings, not by ear on a phone; if it sounds muddy on small speakers, raise MusicPlayer.SHADE_CUTOFF.
- A run shared by code leaves out the Dark and the perks, so its rewards can differ from the sharer's dark run.

## Expeditions (2026-12-22)
- They run on the device's clock: moving it forward brings everyone home at once. That is left alone in an offline game.
- Stories are put together from parts; after a few dozen some sentences come back.
- No notification on the phone when someone is back: the badge on Play and a note at the next start say it.

## Stronghold (2026-12-22)
- Shared run codes give the same map and rewards, but the person playing them brings their own stronghold (as with levels
  and stars), so rolled choices can be one longer.
- The keep has three looks, so levels 2, 4 and 5 of a room only glow when built and look like the level before.

## Relic Forge (2026-12-22)
- Not seen on a real phone yet; the pages were checked at phone sizes on a PC.
- Crowned (two-rune) relics are checked for their rules and texts but only sampled in sims. A few designs only help the decks they are made for (the Gauntlet needs equipment, the Tome needs spells).
- Materials of an abandoned run are lost with its other rewards.

## Monster bounties (2026-12-22)
- Not seen on a real phone yet; the pages were checked at phone sizes on a PC.
- The bots' hunts are small samples (30 to 50 a row), and bots pick the right or wrong tool by order, not by weighing clues.

## Wild monsters (2026-12-22)
- Not seen on a real phone yet; the battle was checked at phone sizes, sideways and upright, on a PC.
- Balance comes from bots, which decide each turn whether to hunt from the same sums as the enemy AI. People who time the last hit will take more of the powers than the sims say.
- The enemy AI weighs the hunt only for the attack or spell it is about to make; it does not hold back a turn to leave you short of the last hit.

## Living adventure map (2026-12-23)
- Not seen on a real phone yet: by the cloud's measure it costs as much to draw as a battle. If maps feel slow, Settings > Display > Living map turns it off.
- The eight small lands (Greywall, Oakhallow ...) have no paintings of their own and borrow another region's land.
- The walkers are code-drawn figures, plainer than the painted land around them.

## Bug and speed sweep (2026-12-23)
- A battle left half way in 2.6.7 or older may continue a little differently: those saves hold no copy of the card numbers (later ones do, battle_freeze.gd). Say so in the release notes.
- The living map costs about 24 ms of its frame on the cloud's phone renderer (ground 11, horizon 5, shade 4, roads and lights 5). Drawing the ground's mist in the same pass saved 3-5 ms, too little to be worth a second look; painting the land once into a picture would save more but needs memory. Not measured on a real phone.

## Champion faces (2026-12-25)
- The 2,754 faces add about 79 MB to the repository and about as much to the PC zip and the phone's art download (now about 380 MB).
- A few champions without a real face (astra_rev:null's empty hood, beyond:oxx, beyond:warden) show their mood mostly by posture and glow.
- Not tried on a real phone yet.

## Echoes (2026-12-24)
- Not seen on a real phone yet; map, preview, battle and reward were checked at phone sizes on a PC, sideways and upright.
- An Echo leaves out what belongs to its run alone: treasures, Gilded copies, recruited captains, fused halves, star powers and Marks. A deck that lived off its star powers is a weaker Echo.
- Won runs from before 3.0 left no deck in the run history, so they have no Echo.

## Star sets (2026-12-24)
- Target `summoned` after a recruit or a revive finds nothing (only ops that summon a named card fill it): two older texts
  still use it (tools/power_rewrites.py, tools/support_cards_base.py). New effects use `reached`.
- The spare sets' pictures (594 cards, 594 battle effects) add about 107 MB to the repository, 55 MB to the PC zip, 14 MB
  to the phone's art download and 3 MB to the APK.

## Music that follows the fight (2026-12-25)
- The balance of drums, heartbeat and track was set by measuring recordings, not by ear on a phone: small speakers lose the lowest drum, so the march and the rim taps carry it there.
- A track without a steady beat (final_revelation_boss) gets no drums, only the heartbeat.

## Victory picture (2026-12-25)
- Saving to the gallery and the share menu were tried on Android 10 and 14 emulators, not on a real phone.
- Phones before Android 10 are asked where to put the picture by the system's own window (that path is untested).
- The best hit names what dealt it only for battles fought from this version on; damage that no card or power owns (Impact's extra point) has no name.
- Without the phone's art download the picture has its words and numbers but no paintings.

## Two champions on one adventure (2026-12-25)
- The first win of an adventure, the win mark, the personal goal of the road and quests that name a champion count for the champion you picked first; the partner gets half the XP and mastery.
- The synergy rating says how well two decks fit, not how often they win: bots won about as many runs with a champion's best matches as with its worst (83% and 81% of 52 runs each on the hardest Nightmare). A player who builds towards the shared plan may get more out of a good match; that is not measured.
- 40 cards make a deck less steady than 20: a card of one champion you count on comes up half as often. That is the price of the mode, softened by the champion in the opening hand.

## Every star set above 8 (2026-12-28)
- With all six stars lit the Nightmares are easier than their goals on both settings: bots win every one on Power Fantasy and about 90% (Nightmare 8) and 86% (Crown of Ash) on Balanced. Stronger enemy units hardly change it, because the champions heal faster than they are hurt, and more boss health is ruled out (Thomas). If it should be harder again: healing worth less on Balanced, or enemies that weaken it.
- On Balanced a bot that does nothing but pass wins 13 to 30% of the Ashen Road with a full star set.
