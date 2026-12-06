# Realmsworn 2.0: astralab.win look and motion (research notes)

Thomas (2026-12-06): make the game's screens and animations a near copy of astralab.win's, in our own theme.
Rules: we copy layout, spacing, flow and timings that we observed in a browser. We never copy astralab's
source, CSS, art, card frames, icons, fonts, sounds or text, and never Riot or other franchise content.

Gap list (grouped by screen): https://claude.ai/artifact/93h9WxHEk4GRvuHV8qhEiC
Screenshots and raw timing captures (Web Animations, read with Playwright): /mnt/project-files/research/astralab/

## Page look (measured from screenshots)
- Menu pages: navy gradient with soft stars (Starfield mood "page"; main.ASTRAL_PAGES lists the screens).
- Title bar: dark navy (11,16,46), thin gold line under it, BACK box on the left, spaced serif title.
- Panels: pale thin rim (about 35% white-blue), fill (22,28,58) to (10,14,36), radius about 8.
- Choice boxes: chosen = gold rim (240,213,138) on (31,31,52); others rim (55,64,107) on (12,17,42).
- Call to action (START): gold rim on (23,31,72). Fields: (7,10,30) with rim (44,53,99).
- Toggles: pill switch, gold when on.

## Timings (seconds; easing as cubic-bezier)
| Moment | Timing |
|---|---|
| VS halves slide in | 0.6, (0.2,0.8,0.3,1) |
| VS centre line | 0.5, delay 0.25 |
| VS diamond | 0.45, delay 0.45, scale 2.2 -> 1 overshoot (0.3,1.6,0.6,1), turned 45 deg |
| Names rise 18 px | 0.5, delay 0.45; regions delay 0.6 |
| Hero cards | 0.55, delay 0.8, overshoot |
| GOES FIRST pop | 0.45, delay 1.5 |
| VS backdrop zoom | 1.12 -> 1 over 7 |
| VS exit (at about 5 s) | slide out 0.75, (0.6,0,0.8,0.4) |
| Choice / mulligan cards in | 0.34, rise 28 px, scale 0.9 -> 1 overshoot; backdrop 0.22 |
| Round banner | 1.7, letter spacing 0.5em -> 0.12em, scale 0.85 -> 1 |
| Draw flight | 0.52, (0.4,0,0.2,1), card flips on the way |
| Hand hover | 0.24, (0.2,0.8,0.2,1), lift and scale 1.45 |
| Card lands | 0.4, burst 0.52 (scale 0.3 -> 0.8 -> 1.5) |
| Spark (damage) | 1.0, (0.45,0,0.55,1); Nexus bump -5 px 0.75 delay 0.34 |
| Stat pop | 0.52, delay 0.63, up to 1.5x |
| Death | 0.55, shrink to 0.19 toward owner |
| Level up | 2.6 (flip 20-62%, burst at 1.6) |
| Mana gem fill / drain | 0.55 from 2x brightness / 0.45 to scale 0.75; idle float 1.5 px 2.8 |
| Priority light | in 1.1 (scaleX 0.35 -> 1), out 0.45 |
| Pass dial | dims to 0.25 over 0.7; core breathes 0.96-1.05 over 3.2; rings turn 60 and 90 |
| Glows | playable 2.8 blue; target 1.6 white; stat shine 3.6; deck bob 5 |
| Menu card fan drift | 9, offsets 0/3/6 |
| Keyword boxes / card zoom | fade 0.14 after 0.7 / 0.3 |

## Build order
1 shared style + Play local + Cards library (this PR), 2 other menu screens, 3 card frames, 4 VS intro,
mulligan, round banner, 5 battle board, 6 motion pass, 7 home menu, 8 adventure pages and flow (one setup
page in the Play local layout, then a VS-style intro into the run). Big parts land after the overhaul release.
