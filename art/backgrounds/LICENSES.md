# Screen backgrounds: licences

Shown behind the menus, adventure maps and battles (assets/backgrounds/backgrounds.json lists where each one shows).

All 14 pictures were made for this game on 2026-12-04 with OpenAI's image model, from original prompts in
tools/art/art_list/backgrounds.csv (no artist, game or franchise names). They belong to the project like the card art,
need no credit and carry no third-party licence. Full-size originals: /mnt/project-files/art/generated/backgrounds/.

| File | Shows for |
|---|---|
| menu.jpg | Main menu and other menu screens |
| battle.jpg | Battles outside adventures when no region fits |
| crimson_reach.jpg | Crimson Reach |
| iron_dominion.jpg | Iron Dominion, The Ashen Road |
| frostmere.jpg | Frostmere, Frostmere Crossing |
| gearhaven.jpg | Gearhaven, Gearhaven Undercity |
| cinderholt.jpg | Cinderholt |
| hollowfen.jpg | Hollowfen |
| saltspire.jpg | Saltspire |
| starweald.jpg | Starweald |
| thornwild.jpg | Thornwild |
| rift_below.jpg | The Rift Below |
| crown_of_ash.jpg | Crown of Ash |
| nightmare.jpg | Nightmare: The Ashen Road, Nightmare: Crown of Ash |
| beyond_hikari_festival.jpg | The Hikari School Festival (Hikari Academy) |
| beyond_moonward_pilgrimage.jpg | Pilgrimage of the Moonward Isles (The Moonward Isles) |
| beyond_starfall_crash.jpg | The Starfall Crash Site (The Starfall) |
| beyond_ashfall_last_train.jpg | The Last Train Through Ashfall (The Ashfall Frontier) |
| beyond_gaslit_masquerade.jpg | The Gaslit Masquerade (The Gaslit Veil) |
| beyond_necropolis_descent.jpg | Into the Gilded Necropolis (The Gilded Necropolis) |
| expansion1_uncharted_marches.jpg | The Uncharted Marches (Varrow Marches) |
| astra_elight_dawn_crusade.jpg | The Dawn Crusade (Order of the Eternal Light) |
| astra_torment_thorned_throne.jpg | Nightmare: The Thorned Throne (Reign of Torment) |
| astra_rev_end_of_days.jpg | Nightmare: The End of Days (The Final Revelation) |

The ten pack adventure pictures (2026-12-06, prompts tools/art/art_list/pack_adventures.csv, placed by
`python tools/pack_adventures.py --art`) are also cut down to the map tiles in art/adventures/.

heist.jpg and heist_grand.jpg (Midnight Heist and Grand Heist, 2026-12-22) are OpenAI pictures too (prompts
tools/art/heist_art.py), as are the pieces of loot in art/heists/.

Found art may be added later (CC0, public domain or the Pixabay Content Licence only; CC-BY only with a
Credits line). Give such an entry "license", "artist" and "source_url" in backgrounds.json: the Credits screen
and tests/suites/backgrounds.gd use them.
