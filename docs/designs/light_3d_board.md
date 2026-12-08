# Light 3D battle board: three prototypes (2026-12-08)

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

## Next steps once Thomas picks
- B: tune strength, add the lamp to card pictures (sheen), make it the default if he likes it.
- A: test drags/aim arrows and every panel at the table edges on PC and phone (tools/drag_check.gd, touch_check.gd with board_style tilted), copy only the table box, a "camera angle" slider.
- C: build the 3D layer into the battle (hand, hover, play flight, draw, attack, death) on top of the 2D table, keep the 2D path for Flat.
- A and C fit together: the tilted table under the 3D hand and attacks. The 3D camera would then look down at the same angle as A's homography.
