# Rarity check of adventure powers (Balanced dials)

From the patch-notes research (idea 6): Riot moves a power's rarity before it touches its numbers. tools/power_sim.gd played every universal power with and without it at the Balanced dials (8 champions x 6 battles against the five normal adventures' foes); tools/rarity_check.py ranks each power inside its rarity by the change in win rate and moves clear outliers one rarity (at least the next rarity's median and 6 points from its own).

Only the lower steps of the Adventure powers dial read the moves (rule `rarity_sheet`): offer weights, 'rare or better' offers, comeback offers and shop prices. Power Fantasy offers are unchanged.

## Medians per rarity

| Rarity | Powers | Median change | Lowest | Highest |
|---|---|---|---|---|
| common | 55 | +0.0 | -2.1 | +20.8 |
| rare | 98 | +0.0 | -6.2 | +16.7 |
| epic | 57 | +2.1 | -2.1 | +22.9 |
| legendary | 27 | +10.4 | +0.0 | +22.9 |

## Moves (29)

| Power | Printed | Balanced | Change | Win % |
|---|---|---|---|---|
| Callused Hands | common | rare (up) | +20.8 | 83.3 |
| Roll Call Bell | common | rare (up) | +10.4 | 72.9 |
| Lone Lantern | common | rare (up) | +8.3 | 70.8 |
| Trampling Hooves | common | rare (up) | +8.3 | 70.8 |
| Lucky Star | common | rare (up) | +6.2 | 68.8 |
| Rune Lattice | common | rare (up) | +6.2 | 68.8 |
| Moss Poultice | common | rare (up) | +6.2 | 68.8 |
| Jester's Luck | common | rare (up) | +6.2 | 68.8 |
| Packrat's Pouch | common | rare (up) | +6.2 | 68.8 |
| Seed Packet | common | rare (up) | +6.2 | 68.8 |
| Wild Gift | rare | epic (up) | +16.7 | 79.2 |
| Rival's Mark | rare | epic (up) | +12.5 | 75.0 |
| Nesting Straw | rare | epic (up) | +12.5 | 75.0 |
| Dice of War | rare | epic (up) | +12.5 | 75.0 |
| Lantern Ward | rare | epic (up) | +10.4 | 72.9 |
| Overgrown Garden | rare | epic (up) | +10.4 | 72.9 |
| Gleaming Aegis | rare | epic (up) | +10.4 | 72.9 |
| Exposed Weakness | rare | epic (up) | +10.4 | 72.9 |
| Gambler's Coin | rare | epic (up) | +8.3 | 70.8 |
| Marked Prey | rare | epic (up) | +8.3 | 70.8 |
| Verdant Pulse | rare | epic (up) | +8.3 | 70.8 |
| Fog Cloak | rare | epic (up) | +8.3 | 70.8 |
| Storm Omen | rare | epic (up) | +6.2 | 68.8 |
| Late Bloom | rare | epic (up) | +6.2 | 68.8 |
| Chaos Wake | rare | epic (up) | +6.2 | 68.8 |
| Sunken Hymn | rare | epic (up) | +6.2 | 68.8 |
| Forge Breath | rare | epic (up) | +6.2 | 68.8 |
| Warm Springs | rare | epic (up) | +6.2 | 68.8 |
| Ancestor Bell | rare | epic (up) | +6.2 | 68.8 |

## Epics as strong as a legendary (not moved, 11)

Nothing moves into legendary (rule-benders after bosses). These epics score at least the legendary median at Balanced; worth a look if Balanced runs still end early.

- Gilded Glove: +22.9
- Twin Blessing: +18.8
- Rising Chorus: +16.7
- Pandora's Crate: +14.6
- Royal Bodyguard: +14.6
- Keen Edges: +12.5
- Lingering Wisps: +12.5
- Thunderclap: +12.5
- Muster Horn: +10.4
- Heavy Air: +10.4
- Blight Bloom: +10.4

## Every power, by rarity then change

### Common

| Power | Change | Win % | Rounds |
|---|---|---|---|
| Callused Hands -> rare | +20.8 | 83.3 | -0.46 |
| Roll Call Bell -> rare | +10.4 | 72.9 | -0.48 |
| Lone Lantern -> rare | +8.3 | 70.8 | +0.21 |
| Trampling Hooves -> rare | +8.3 | 70.8 | -1.00 |
| Lucky Star -> rare | +6.2 | 68.8 | -0.17 |
| Rune Lattice -> rare | +6.2 | 68.8 | -0.08 |
| Moss Poultice -> rare | +6.2 | 68.8 | -0.04 |
| Jester's Luck -> rare | +6.2 | 68.8 | -0.12 |
| Packrat's Pouch -> rare | +6.2 | 68.8 | -0.54 |
| Seed Packet -> rare | +6.2 | 68.8 | -0.08 |
| Warding Bell | +4.2 | 66.7 | -0.08 |
| Augur's Kit | +4.2 | 66.7 | +0.00 |
| Little Drums | +4.2 | 66.7 | -0.02 |
| Carrion Feast | +4.2 | 66.7 | -0.04 |
| Hair Trigger | +4.2 | 66.7 | -0.15 |
| Steady Breath | +4.2 | 66.7 | +0.02 |
| Parting Gift | +2.1 | 64.6 | +0.08 |
| Spare Buckles | +2.1 | 64.6 | -0.52 |
| Battle Hymn | +2.1 | 64.6 | +0.00 |
| Drill Whistle | +2.1 | 64.6 | -0.21 |
| Trail Rations | +0.0 | 62.5 | +0.00 |
| Swagger | +0.0 | 62.5 | -0.29 |
| Court Musicians | +0.0 | 62.5 | +0.00 |
| Portent Bones | +0.0 | 62.5 | +0.00 |
| Morning Dew | +0.0 | 62.5 | +0.00 |
| Living Ember | +0.0 | 62.5 | +0.00 |
| Hearthstone Ring | +0.0 | 62.5 | +0.00 |
| Field Surgeon | +0.0 | 62.5 | +0.00 |
| Spare Cogs | +0.0 | 62.5 | +0.12 |
| Strange Tonic | +0.0 | 62.5 | +0.02 |
| Thistle Tide | +0.0 | 62.5 | +0.00 |
| Tinderbox | +0.0 | 62.5 | -0.29 |
| Coin Purse | +0.0 | 62.5 | +0.00 |
| Elite Tally | +0.0 | 62.5 | +0.00 |
| Wet Ink | +0.0 | 62.5 | -0.10 |
| Weighted Bones | +0.0 | 62.5 | +0.00 |
| Ironbark Sap | +0.0 | 62.5 | -0.15 |
| Pack Instinct | +0.0 | 62.5 | -0.02 |
| Pilgrim's Flask | +0.0 | 62.5 | +0.00 |
| Plague Tide | +0.0 | 62.5 | +0.12 |
| Quilted Coats | +0.0 | 62.5 | +0.00 |
| Haggler's Ledger | +0.0 | 62.5 | +0.00 |
| Rime Breath | +0.0 | 62.5 | -0.23 |
| Ghost Stories | +0.0 | 62.5 | +0.02 |
| Spare Die | +0.0 | 62.5 | +0.00 |
| Gold Teeth | +0.0 | 62.5 | +0.00 |
| Featherstep | +0.0 | 62.5 | -0.08 |
| Battlefield Salvage | +0.0 | 62.5 | +0.00 |
| Late Letters | +0.0 | 62.5 | -0.67 |
| Pathfinder's Law | +0.0 | 62.5 | +0.06 |
| Plunder Share | +0.0 | 62.5 | +0.00 |
| Thrown Gauntlet | -2.1 | 60.4 | -0.04 |
| Thornwall Seeds | -2.1 | 60.4 | +0.00 |
| Herb Satchel | -2.1 | 60.4 | +0.10 |
| Wound Spring | -2.1 | 60.4 | +0.00 |

### Rare

| Power | Change | Win % | Rounds |
|---|---|---|---|
| Wild Gift -> epic | +16.7 | 79.2 | -0.48 |
| Rival's Mark -> epic | +12.5 | 75.0 | -0.52 |
| Nesting Straw -> epic | +12.5 | 75.0 | +0.19 |
| Dice of War -> epic | +12.5 | 75.0 | -0.08 |
| Lantern Ward -> epic | +10.4 | 72.9 | +0.12 |
| Overgrown Garden -> epic | +10.4 | 72.9 | -0.17 |
| Gleaming Aegis -> epic | +10.4 | 72.9 | +0.04 |
| Exposed Weakness -> epic | +10.4 | 72.9 | +0.02 |
| Gambler's Coin -> epic | +8.3 | 70.8 | -0.04 |
| Marked Prey -> epic | +8.3 | 70.8 | +0.15 |
| Verdant Pulse -> epic | +8.3 | 70.8 | -0.15 |
| Fog Cloak -> epic | +8.3 | 70.8 | -0.54 |
| Storm Omen -> epic | +6.2 | 68.8 | +0.25 |
| Late Bloom -> epic | +6.2 | 68.8 | +0.04 |
| Chaos Wake -> epic | +6.2 | 68.8 | +0.04 |
| Sunken Hymn -> epic | +6.2 | 68.8 | -0.29 |
| Forge Breath -> epic | +6.2 | 68.8 | +0.23 |
| Warm Springs -> epic | +6.2 | 68.8 | +0.15 |
| Ancestor Bell -> epic | +6.2 | 68.8 | -0.38 |
| Sanguine Font | +4.2 | 66.7 | +0.25 |
| Falling Hammer | +4.2 | 66.7 | -0.56 |
| Champion's Crest | +4.2 | 66.7 | -0.21 |
| Leech Jar | +4.2 | 66.7 | -0.31 |
| Martyr's Candle | +4.2 | 66.7 | -0.23 |
| Fortune Cards | +4.2 | 66.7 | -0.02 |
| Light Fingers | +4.2 | 66.7 | -0.15 |
| Bloodhound Frenzy | +4.2 | 66.7 | -0.31 |
| Blight Dust | +4.2 | 66.7 | -0.06 |
| Threads of Fate | +4.2 | 66.7 | -0.10 |
| Arena Roar | +2.1 | 64.6 | +0.04 |
| Splitting Wedge | +2.1 | 64.6 | -0.54 |
| Long Memory | +2.1 | 64.6 | +0.21 |
| Spoils of Chance | +2.1 | 64.6 | -0.08 |
| Smithy Bellows | +2.1 | 64.6 | +0.10 |
| Ink-Bound | +2.1 | 64.6 | -0.46 |
| Blood Price | +2.1 | 64.6 | +0.04 |
| Dusk Pact | +2.1 | 64.6 | -0.06 |
| Crowded Lanes | +2.1 | 64.6 | -0.12 |
| Running Start | +2.1 | 64.6 | -0.33 |
| Restless Marsh | +2.1 | 64.6 | -0.02 |
| Quench Barrel | +2.1 | 64.6 | -0.12 |
| Paper Moths | +2.1 | 64.6 | +0.06 |
| Stone Skin | +2.1 | 64.6 | -0.12 |
| Treasure Hunter's Hook | +2.1 | 64.6 | -0.02 |
| War Parade | +2.1 | 64.6 | -0.23 |
| Final Words | +2.1 | 64.6 | +0.06 |
| Treasure Map | +0.0 | 62.5 | +0.00 |
| Second Chance | +0.0 | 62.5 | +0.00 |
| Shepherd's Law | +0.0 | 62.5 | +0.00 |
| Spare Lifeline | +0.0 | 62.5 | +0.00 |
| Small Wonders | +0.0 | 62.5 | -0.29 |
| Bloodsworn Pact | +0.0 | 62.5 | -0.15 |
| Bounty Board | +0.0 | 62.5 | +0.00 |
| Bulwark Doctrine | +0.0 | 62.5 | +0.12 |
| Clutch Mother | +0.0 | 62.5 | +0.00 |
| Crimson Thirst | +0.0 | 62.5 | +0.02 |
| Dancing Steel | +0.0 | 62.5 | +0.00 |
| Dread Banner | +0.0 | 62.5 | +0.02 |
| First-Blood Drill | +0.0 | 62.5 | +0.00 |
| Quiet Study | +0.0 | 62.5 | +0.12 |
| Pattern Book | +0.0 | 62.5 | +0.04 |
| Overstuffed Satchel | +0.0 | 62.5 | +0.10 |
| Oiled Gears | +0.0 | 62.5 | +0.04 |
| Merchant's Seal | +0.0 | 62.5 | +0.00 |
| Hoarfrost Kin | +0.0 | 62.5 | +0.00 |
| Shallow Graves | +0.0 | 62.5 | +0.02 |
| Feast Table | +0.0 | 62.5 | +0.12 |
| Evergreen Law | +0.0 | 62.5 | +0.00 |
| Still Water Form | +0.0 | 62.5 | +0.04 |
| Coven Circle | +0.0 | 62.5 | +0.00 |
| Bramble Mail | +0.0 | 62.5 | -0.17 |
| Campaign Chest | +0.0 | 62.5 | +0.00 |
| Apothecary | +0.0 | 62.5 | +0.00 |
| Hoarfrost Road | +0.0 | 62.5 | +0.00 |
| Patent Office | +0.0 | 62.5 | +0.00 |
| Riptide Charm | +0.0 | 62.5 | -0.15 |
| Runic Lattice | +0.0 | 62.5 | +0.00 |
| Shrine Bells | +0.0 | 62.5 | +0.00 |
| Bitter Cold | +0.0 | 62.5 | +0.00 |
| Thornskin Draught | +0.0 | 62.5 | -0.10 |
| Tracker's Mark | +0.0 | 62.5 | +0.00 |
| Trophy Hall | +0.0 | 62.5 | +0.00 |
| Underdog Spirit | +0.0 | 62.5 | +0.08 |
| Loan Shark | +0.0 | 62.5 | +0.00 |
| Hardtack Tin | +0.0 | 62.5 | +0.00 |
| Mist Mantle | +0.0 | 62.5 | +0.00 |
| Overrun Doctrine | +0.0 | 62.5 | +0.00 |
| Rag and Bone | +0.0 | 62.5 | +0.00 |
| Heavy Purse | +0.0 | 62.5 | +0.00 |
| Rootbed Rite | +0.0 | 62.5 | +0.00 |
| Lance and Pennant | -2.1 | 60.4 | +0.06 |
| Tinker's Rush | -2.1 | 60.4 | -0.15 |
| Vanguard Drill | -2.1 | 60.4 | -0.31 |
| Duelist's Code | -2.1 | 60.4 | +0.08 |
| Grassfire | -4.2 | 58.3 | -0.73 |
| Miser's Lockbox | -4.2 | 58.3 | -0.35 |
| Royal Summons | -4.2 | 58.3 | +0.27 |
| Briar Hauberk | -6.2 | 56.2 | +0.10 |

### Epic

| Power | Change | Win % | Rounds |
|---|---|---|---|
| Gilded Glove | +22.9 | 85.4 | -0.50 |
| Twin Blessing | +18.8 | 81.2 | -0.73 |
| Rising Chorus | +16.7 | 79.2 | -0.62 |
| Pandora's Crate | +14.6 | 77.1 | -0.60 |
| Royal Bodyguard | +14.6 | 77.1 | -0.08 |
| Keen Edges | +12.5 | 75.0 | -0.44 |
| Lingering Wisps | +12.5 | 75.0 | +0.00 |
| Thunderclap | +12.5 | 75.0 | +0.31 |
| Muster Horn | +10.4 | 72.9 | -0.73 |
| Heavy Air | +10.4 | 72.9 | -0.04 |
| Blight Bloom | +10.4 | 72.9 | -0.08 |
| Heir's Oath | +8.3 | 70.8 | -0.23 |
| Twinned Fangs | +8.3 | 70.8 | -0.81 |
| Chosen Ones | +8.3 | 70.8 | -0.15 |
| Warlord's Banner | +8.3 | 70.8 | -1.00 |
| Wheel of Whims | +8.3 | 70.8 | -0.21 |
| Mirror Veil | +8.3 | 70.8 | -0.06 |
| Bulwark Oath | +6.2 | 68.8 | +0.02 |
| Grave Refusal | +6.2 | 68.8 | -0.12 |
| Illuminated Codex | +6.2 | 68.8 | -0.52 |
| Wild Surge | +6.2 | 68.8 | -0.44 |
| Mirrored Script | +4.2 | 66.7 | -0.58 |
| Ravenous Tide | +4.2 | 66.7 | -0.44 |
| Creeping Rot | +4.2 | 66.7 | -0.17 |
| Roulette Volley | +2.1 | 64.6 | -0.08 |
| Rime Toll | +2.1 | 64.6 | +0.12 |
| Rallying Cry | +2.1 | 64.6 | -0.19 |
| Stargazer's Map | +2.1 | 64.6 | -0.02 |
| Chorus of Blades | +2.1 | 64.6 | +0.00 |
| Forge Heart | +2.1 | 64.6 | -0.04 |
| Fickle Tailor | +2.1 | 64.6 | -0.02 |
| Titan's Footing | +2.1 | 64.6 | +0.00 |
| Mirror Coin | +2.1 | 64.6 | -0.06 |
| Kindling Wind | +2.1 | 64.6 | -0.48 |
| Living Bastion | +2.1 | 64.6 | -0.12 |
| Hollow Choir | +2.1 | 64.6 | +0.00 |
| Wide Roads | +0.0 | 62.5 | +0.00 |
| Shadow Feast | +0.0 | 62.5 | +0.00 |
| Aegis and Anvil | +0.0 | 62.5 | +0.00 |
| Family Heirloom | +0.0 | 62.5 | +0.00 |
| Glass Winter | +0.0 | 62.5 | +0.00 |
| Iron Tide | +0.0 | 62.5 | +0.00 |
| Guild Charter | +0.0 | 62.5 | +0.00 |
| Terror Charge | +0.0 | 62.5 | +0.02 |
| Hunter's Creed | +0.0 | 62.5 | -0.17 |
| Shatterline | +0.0 | 62.5 | +0.00 |
| Gravewind | +0.0 | 62.5 | +0.12 |
| Earthshaker Stride | +0.0 | 62.5 | +0.00 |
| Glacier Heart | +0.0 | 62.5 | +0.00 |
| Fortune's Favour | +0.0 | 62.5 | +0.00 |
| Apprentice Circle | +0.0 | 62.5 | +0.00 |
| King's Ransom | +0.0 | 62.5 | +0.00 |
| Lucky Coin | +0.0 | 62.5 | +0.00 |
| Mountain's Blood | +0.0 | 62.5 | +0.00 |
| Drake Hoard | +0.0 | 62.5 | +0.00 |
| Grand Tourney | -2.1 | 60.4 | -0.06 |
| Shifting Sands | -2.1 | 60.4 | -0.23 |

### Legendary

| Power | Change | Win % | Rounds |
|---|---|---|---|
| Sundial of Ruin | +22.9 | 85.4 | -1.73 |
| Gravekeeper's Lantern | +20.8 | 83.3 | -0.29 |
| Blood Moon Pact | +18.8 | 81.2 | -0.88 |
| Pantheon Gate | +18.8 | 81.2 | -0.60 |
| Thousand Banners | +18.8 | 81.2 | -0.35 |
| Sovereign's Decree | +18.8 | 81.2 | +0.19 |
| Champion's Ascent | +18.8 | 81.2 | -0.65 |
| Pact of Stone | +16.7 | 79.2 | -0.58 |
| Infinite Library | +12.5 | 75.0 | -1.44 |
| Gilded Ascension | +12.5 | 75.0 | -0.54 |
| All or Nothing | +12.5 | 75.0 | -0.25 |
| Endless Horde | +12.5 | 75.0 | +0.02 |
| Hundred-Blade Storm | +10.4 | 72.9 | -0.48 |
| Echoing Choir | +10.4 | 72.9 | -0.65 |
| Thieves' Guildmark | +10.4 | 72.9 | -0.88 |
| Undying Ember | +8.3 | 70.8 | +0.44 |
| Blade Tempest | +8.3 | 70.8 | -0.42 |
| Hive Mother | +6.2 | 68.8 | +0.06 |
| Colossus Engine | +6.2 | 68.8 | -0.69 |
| Crown of Edges | +6.2 | 68.8 | -0.23 |
| Grand Library | +2.1 | 64.6 | -0.75 |
| Giant's Footfall | +2.1 | 64.6 | -0.27 |
| Endless Winter | +0.0 | 62.5 | +0.00 |
| Pact of Fury | +0.0 | 62.5 | -0.88 |
| Pact of Plenty | +0.0 | 62.5 | +0.27 |
| Mana Wellspring | +0.0 | 62.5 | -0.02 |
| Clockmaker's Heart | +0.0 | 62.5 | +0.00 |

