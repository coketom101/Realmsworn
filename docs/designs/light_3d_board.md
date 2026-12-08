# Light 3D battle board: three prototypes (2026-12-08)

**Removed the same day.** Thomas tried the Tilted 3D table in 2.5: it ran very poorly on his phone and took close
to 1000 MB on his PC, and he asked to focus on the 2D board ("performance is king"). The code was taken out (see
PROGRESS.md "3D board removed"); this page stays as the record of what was tried and what it cost.

Thomas asked for concepts for a "light 3D" board, closer to LoR's feel in Realmsworn's own style. Cards and the board
get depth, light and shadow and reuse the existing 2D card art, with no 3D models. Flat 2D stays a choice in Settings.
Nothing is merged until he picks a direction. Code notes are in PROGRESS.md ("Light 3D battle board prototypes").

| | B Lit table | A Tilted table | C 3D cards |
|---|---|---|---|
| What you see | Flat board under a lamp: warm pool, shaded edges, every card throws a soft shadow, the table floats over the sky (parallax; phone tilt on phones) | The board seen through a perspective camera, far side smaller and in shade, lit rim; hand and side panels stay flat | Hand held as real 3D cards; a lifted card grows toward you, tilts and catches the light; played cards arc onto the table; attackers rise, lean and lunge; real perspective, light and cast shadows |
| Plays now | Yes (Settings > Display > Battle board) | Yes (taps mapped through the camera) | Scripted clip only |
| Work to finish | Small: tune and polish | Medium: check every drag, arrow and panel at the edges; phone touch check | Large: the hand, plays, attacks and deaths rebuilt as 3D moments over the 2D board |
| Painted effects | 2D as today | 2D as today (tilted with the board) | 2D, or lit quads in 3D (Board3D.effect / PaintedFx.play_3d) |

## Cost
These were measured on the cloud machine, which draws on its processor (llvmpipe, Compatibility renderer). The layout
was the phone board at 2400x1080, 240 frames per run, best of two runs. Absolute times mean nothing for a phone. The
differences show which concept adds work. Nothing has been timed on a real phone.

| Style | Frame time | vs flat | Draw calls (median) | Video memory |
|---|---|---|---|---|
| Flat (today) | 134 ms | | 1429 | 83 MB |
| B Lit table | 147 ms | +10% | 1486 (+57, the card shadows) | 83 MB |
| A Tilted table | 154 ms | +15% | 1430 (+1) | 96 MB (+13, the screen copy) |
| A + B | 166 ms | +24% | 1485 | 92 MB |
| C 3D cards (own scene: flat 146 ms) | 159 ms | +9% while cards move | 1269 (the 2D hand is replaced) | +28 MB without MSAA (+115 MB with 4x MSAA at 2400x1080) |

What this means on a phone GPU:
- B costs two extra translucent layers over the table and one small draw per card. It is the cheapest.
- A costs one full-screen copy and one shader pass every frame. That is fill-rate work, and it is the part that hurts on weak phones. One fix is to copy only the table box, not the whole screen.
- C costs one full-screen transparent 3D view. The card faces are baked once. It is only needed while cards move or the hand is shown. Phones should use it without MSAA.

## Tilted 3D table (A + C), built after Thomas's pick
Settings > Display > Battle board > "Tilted 3D table". Every hand card is a 3D card; board units become 3D cards while
they land, attack, block or level up, then rest flat on the tilted table. Every 2D animation (keyword sigils and their
painted layers, buff lights, SHUFFLED IN, deck counters, bolts, damage numbers, painted effects, VS intro, result
screen) was recorded on it with tools/anim_frames.gd (wide and phone) and looked at frame by frame. Clips:
/mnt/project-files/screenshots/board-3d/tilted_3d_play_pc.mp4, tilted_3d_play_phone.mp4, tilted_3d_animations_pc.mp4.

Cost, same machine (board3d_play_clip.gd perf, a hover, a drag-play and a fight, 300 frames):

| | Frame time | vs flat | Draw calls | Video memory |
|---|---|---|---|---|
| Phone 2400x1080 flat | 138 ms | | 1230 | 125 MB |
| Phone tilted | 155 ms | +13% | 1231 | 126 MB |
| Phone tilted 3D (3D view at 70%, 1.5x faces) | 173 ms | +26% | 1301 | 168 MB (+43) |
| PC 1920x1080 flat | 121 ms | | 1230 | 128 MB |
| PC tilted 3D (4x MSAA, 2x faces) | 189 ms | +56% | 1301 | 234 MB |

The processor renderer pays for every pixel of the full-screen 3D view and the screen copy, which a phone GPU does far
faster; still, it is the dearest choice and has not been timed on a real phone.

Upright hand (later the same day): the hand gets its own view over the tilt, and a played unit turns to the table's
angle as it flies. Same tool, same machine (another run, so the flat numbers moved too):

| | Frame time | vs flat | Video memory |
|---|---|---|---|
| Phone flat | 127 ms | | 155 MB |
| Phone tilted 3D, upright hand | 165 ms | +30% | 190 MB (+36) |
| PC flat | 113 ms | | 156 MB |
| PC tilted 3D, upright hand (hand 4x MSAA, board 2x) | 172 ms | +52% | 288 MB (+132) |

The board view now renders only while a unit is lifted, which pays for most of the second view on phones; on PC the
second full-screen view's MSAA buffers cost about 50 MB more video memory than before.

## Next steps once Thomas picks
- B: tune strength, add the lamp to card pictures (sheen), make it the default if he likes it.
- A: test drags/aim arrows and every panel at the table edges on PC and phone (tools/drag_check.gd, touch_check.gd with board_style tilted), copy only the table box, a "camera angle" slider.
- C: build the 3D layer into the battle (hand, hover, play flight, draw, attack, death) on top of the 2D table, keep the 2D path for Flat.
- A and C fit together: the tilted table under the 3D hand and attacks. The 3D camera would then look down at the same angle as A's homography.
