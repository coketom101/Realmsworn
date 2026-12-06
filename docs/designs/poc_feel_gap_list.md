# Path of Champions look and feel: gap list (2026-12-06)

Thomas asked for Realmsworn's UI and game feel to match Legends of Runeterra: Path of Champions as closely as
possible. We match layout, flow, readability, pacing, animation timing and feedback. We never copy Riot's art,
frames, icons, fonts, logos, sounds or text (standing rule since 2026-12-04).

Ordered by impact on feel. Status in brackets.

## Battle screen
1. Clean top edge: one gear menu in a corner instead of a row of ten buttons; Take back as a small icon. [done, part 1]
2. Each side owns its corner: name plates against each Nexus, attack token by its holder, both decks on the right
   beside each side's mana, turn button between. [done, part 1]
3. A table surface instead of labelled boxes. [done, part 1]
4. Hand: deeper fan from the bottom edge, cards overlap and rise; enemy backs fanned at the top. [done, part 1]
5. Turn button with a colour and word per state (Pass, End round, Attack, Block, Enemy turn, Keep). [done, part 1]
6. Spell stack as big cards on the right with target arrows and a short response pause. [done, part 3: src/ui/stack_view.gd]
7. Play feel: card slams onto the bench, attackers slide forward together, strikes left to right with a lunge. [part 3: every
   card put on the table drops onto it with dust and a small shake, the enemy's from their side]
8. Round start: banner, gems refilling one by one, attack token flipping across. [done, part 3]
9. Mulligan: bigger cards, clear swap mark, Confirm. [done, part 3: flat row, OPENING HAND heading, swap mark]
10. Victory/defeat: full-screen banner, champion XP bar filling, then rewards. [part 3: result screen with a crest over the
    table; the XP bar belongs to the run's end screen, part 4]
11. (Thomas, 2026-12-06) Keyword interactions: every keyword gets a stronger combat moment (trigger flash, impact,
    sound) and the whole hit feel is stronger. [done, part 2: src/ui/keyword_moments.gd, Nexus cracks]

## Adventure
12. Map: full-screen painted map with the champion's portrait as a token walking between stops; deck and powers
    behind buttons instead of an always-open side panel. [part 4: the run panel is a drawer behind DECK & POWERS on
    the map, rewards, events and healers; the champion token stands at your stop (no walking animation yet)]
13. Stop preview: tapping a battle shows the enemy, its power and a Fight button in a popup. [done, part 4]
14. Rewards: full screen, three big cards or power medallions flip over, Reroll and Skip under them.
15. Shop and events: scene picture as the backdrop, deck behind a button.

## Menus
16. Home screen with large picture tiles (Adventures, Champions, Cache, Quests). [part 5: CONTINUE/ADVENTURE, CHAMPIONS and
    QUESTS tiles beside the menu list]
17. Champion select with large portraits, stars and level. [done, part 5]
18. Slide transitions between map, battle and rewards. [part 5: every screen slides in a little as it fades in]
