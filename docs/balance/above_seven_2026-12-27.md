# Every champion above 7 (27 Dec 2026)

Thomas asked for the champions with a low rating to get stronger until they rate above 7. 215 of 297 rated below 7 with
their own star set, and six more stood at exactly 7.0. Only upwards: no champion lost anything, and the marks are on the scale kept since 25 December, so a
champion climbs only by winning more and nobody else moves for it.

Bots, the game's own settings (Power Fantasy), level 30, every star: 12 runs each of Nightmare: The Ashen Road and
Nightmare: Crown of Ash, the two roads a rating is made from.

## Why they lost

- **Outnumbered.** As on 25 December, most lost battles were lost with one unit or none on the table. Stars that make
  units bigger do nothing on an empty board.
- **Worn down.** Where the board held, small hits every round took the Nexus before the enemy's fell.
- **An empty deck.** 33 champions draw so much that they lost with a nearly full Nexus because their deck was empty.
- **The Long Night.** The elite foe whose Frostbite takes the Power out of every attack beat Hilde, Takumi, Pike and
  Gorvax after everything else was solved.
- **Her own dolls.** Linnet gives the enemy Cursed Dolls. Against foes whose units have Spite, every doll that hurt its
  own Nexus came back as a hit on hers for each of those units, up to forty small hits at one Round Start.

## What changed

Two to five clauses for each of the 221, added to stars they already had (tools/star_dynamic/raise_a.py, raise_b.py and
raise_c.py, written in the words of raise_core.py):

1. A unit of the champion's own kind each Round Start, and for the lower half a second one each Round End.
2. The Nexus healed by 4 or 5 a round.
3. Something that uses the bodies: a small buff each round, or a hit whenever one of the champion's own kind attacks.
4. For the last hundred, a Stun or a heavy hit on the strongest enemy.
5. For the 33 who ran out of cards, a refill: a dozen of a card of their own shuffled in when the deck runs low.
6. Against the Long Night, damage to all enemies and healing that need no attack. For Linnet, a Nexus that takes 2 less
   from every hit.

| Round of tests | Above 7 |
| --- | --- |
| Before | 0 of 215 |
| After the first clauses | 110 |
| After a second helping for 107 | 202 |
| After a third for 43 | 209 |
| After an answer for the last six | 215 |

## What it did to the adventures

The whole roster, one run each, every star, every feature of the game on (tools/balance_recheck.py):

| Setting | Road | 3.3 | With the raised champions | With Balanced's answer | Goal |
| --- | --- | --- | --- | --- | --- |
| Power Fantasy | 5 stars | 96.3% | 100% | - | 80-97 |
| Power Fantasy | Nightmare 8 | 91.2% | 99.3% | - | 65-90 |
| Balanced | 2 stars | 90.2% | 98.7% | 97.1% (104 champions) | 75-95 |
| Balanced | 5 stars | 90.9% | 97.6% | 89.2% | 70-90 |
| Balanced | Nightmare 8 | 65.3% | 84.8% | 68.4% | 55-75 |
| Balanced | Nightmare Crown | 52.9% | 79.5% | 56.6% | 50-60 |
| Balanced | A player who does nothing | 1.3% | 14.1% | 7.7% (104 champions) | 0-10 |

- **Balanced** answers a champion's own six stars with enemies of 24% more Power and Health (AdventureRun.OWN_SET_ANSWER;
  less with fewer stars lit, none for the spare sets, which did not change). 8% and 16% were too little; 70% more Nexus
  moved nothing.
- **Power Fantasy** is as it was. The ratings are measured there, so tougher enemies would pull every mark down again.
  Its Nightmares are now nearly always won by a bot with every star.

## Not changed

- The two spare star sets of each champion: 176 champions rate below 7 with their second set and 197 with their third,
  measured on 25 December.
- Champions that already rated above 7. (Zell's lifts from 25 December got their Everywhere back: still every run won, and the
  mark reads 9.4 instead of 9.6 because wins are also weighed by how much Nexus is left.)

## Every champion that was raised

| Champion | Before | After |
| --- | --- | --- |
| Sol Gallagher | 1.3 | 7.6 |
| Mae Holloway | 1.9 | 7.1 |
| Ostrag | 2.2 | 7.8 |
| Sister Mirabel | 2.4 | 7.6 |
| Sythrix | 2.5 | 7.4 |
| Garn Sootbeard, Quenchmaster | 2.7 | 7.8 |
| Aunee | 2.8 | 7.7 |
| Professor Edric Hearthwell | 2.9 | 7.7 |
| Hayato Kirisame | 3.0 | 7.3 |
| Master Ilyo Stillwater | 3.0 | 7.7 |
| Barnaby Cage | 3.1 | 7.4 |
| Anselm Rook | 3.2 | 7.5 |
| Sola Brindlethorn | 3.2 | 7.5 |
| Dominy Fallstone | 3.3 | 7.5 |
| Wenna Hushfoot | 3.3 | 8.1 |
| Aurenne the Uncrowned | 3.4 | 7.4 |
| Pip and Cinder | 3.5 | 7.3 |
| Smelter Hulda | 3.5 | 7.1 |
| Wynn Ashgrave | 3.5 | 7.8 |
| Hollowmaw, the Offering Priest | 3.6 | 7.6 |
| Ambrose Thale | 3.6 | 7.5 |
| Garrow Thane | 3.7 | 7.6 |
| Tamsin, Clockwright | 3.7 | 8.1 |
| Vrell | 3.7 | 7.6 |
| Grask the Berserker | 3.8 | 7.9 |
| Sefa Lanternwake | 3.8 | 7.8 |
| Raskol Deepfield | 3.8 | 7.3 |
| Sir Lumen, the Lantern Knight | 3.9 | 7.4 |
| Null, the Unmaker | 3.9 | 8.1 |
| Nell Blackwing | 3.9 | 7.1 |
| Rhoswen of the Last Watch | 4.0 | 7.8 |
| Peregrine Thimble | 4.0 | 7.3 |
| Ulla Barrowmother | 4.0 | 7.8 |
| Iron Otto | 4.1 | 7.1 |
| Odran Rimeborn | 4.1 | 8.1 |
| Ruska Redmane | 4.1 | 7.2 |
| Tessaly Hitch | 4.1 | 7.8 |
| Aisling | 4.2 | 7.7 |
| Kyo Amane | 4.2 | 7.8 |
| Tokiko Minase | 4.2 | 7.8 |
| Warlord Ulfra Gorehelm | 4.2 | 7.5 |
| Durga Scale-Smith | 4.3 | 7.5 |
| Kessa-9 | 4.3 | 7.5 |
| Ragna Hornbreaker | 4.3 | 7.8 |
| Vel-Orrun | 4.3 | 7.3 |
| Ines Tamura | 4.4 | 7.3 |
| Tomoe Shirasagi | 4.4 | 7.5 |
| Kragmaw the Ruinous | 4.4 | 7.3 |
| Sabine Underveil | 4.4 | 8.0 |
| Oswin Drownbell | 4.5 | 7.1 |
| The Mirthmaker | 4.5 | 8.0 |
| Ommu | 4.5 | 7.7 |
| Dr. Ignatius Pike | 4.5 | 8.0 |
| Wendell Thornapple | 4.5 | 7.5 |
| Eternus | 4.6 | 7.3 |
| Kaz Moreno | 4.6 | 7.2 |
| Mereku | 4.6 | 8.0 |
| Brannoc Emberjaw | 4.6 | 7.5 |
| Corwen and Ilka | 4.6 | 7.8 |
| Veyra, the Red Vow | 4.7 | 8.8 |
| Rin Kagehara | 4.7 | 7.5 |
| Thorvaxis | 4.7 | 7.1 |
| Oriel Mossveil | 4.7 | 7.2 |
| Sigrun Ice-Reader | 4.7 | 7.8 |
| Tharald Runecarver | 4.7 | 7.9 |
| Orla, Forge Warden | 4.8 | 7.3 |
| Hoshi Amane | 4.8 | 7.7 |
| Mother Morel | 4.8 | 7.7 |
| Sorrel Blackthorn | 4.8 | 7.3 |
| Teo Brannick | 4.8 | 8.1 |
| Kethra, the Final Scale | 4.9 | 7.5 |
| Ysgarde | 4.9 | 7.9 |
| Agathe Gloamwick | 4.9 | 7.7 |
| Seren Vael | 4.9 | 7.7 |
| Domina Vexa Pitcaller | 4.9 | 7.5 |
| Vael'Kor | 4.9 | 7.8 |
| Kael, Pit Hunter | 5.0 | 7.8 |
| Grimwald | 5.0 | 7.6 |
| Hanae Shizuka | 5.0 | 7.8 |
| Tamlin Hearthwell | 5.0 | 7.4 |
| Mal'Zareth | 5.0 | 7.2 |
| Vorath | 5.0 | 7.8 |
| Aldous Graymourn | 5.1 | 7.5 |
| Oren Ashmask | 5.1 | 8.0 |
| Kestrel Ashwing | 5.1 | 7.8 |
| Takharu | 5.1 | 7.8 |
| Ivo Brassheart | 5.1 | 7.1 |
| Nim | 5.1 | 7.6 |
| Saint Odile the Bellwarden | 5.2 | 7.1 |
| Lady Ysmeine, the Choir-Mistress | 5.2 | 7.3 |
| Warden Vexis of the Chains | 5.2 | 7.1 |
| Halden Crane | 5.2 | 7.1 |
| Queen Nefrekka | 5.2 | 7.5 |
| Mordecai Inkwell, Oblivion Clerk | 5.2 | 7.2 |
| Rhea Brandt | 5.2 | 7.7 |
| Ser Aldwin | 5.3 | 7.5 |
| Vel'Zhar the Rift-born | 5.3 | 7.5 |
| Grady Burke | 5.3 | 7.5 |
| Ul-Shen | 5.3 | 7.1 |
| Mother Caldera | 5.3 | 7.4 |
| Severine Marrow | 5.3 | 9.0 |
| Bridget Kane | 5.3 | 7.1 |
| Orvanne, the Last Echo | 5.4 | 7.3 |
| Brask | 5.4 | 7.6 |
| Madame Ottilie Grisewood | 5.4 | 7.7 |
| Drystan Fairweather | 5.4 | 7.9 |
| Jalena Goldcrest | 5.4 | 7.8 |
| Aethurion | 5.4 | 7.2 |
| Gorvax | 5.4 | 7.8 |
| Brunhar Ironhoof | 5.5 | 7.3 |
| Haru Kazemiya | 5.5 | 7.4 |
| Sev Arkady | 5.5 | 7.2 |
| Vellka Stonewright | 5.5 | 7.2 |
| Vyrrith | 5.5 | 7.5 |
| Ysra Flamecaller | 5.5 | 7.4 |
| Ondine Vatwright | 5.5 | 7.1 |
| Aurelian | 5.6 | 9.4 |
| Dreadmaw | 5.6 | 7.3 |
| Ilse Morrowlark | 5.6 | 7.4 |
| Hosea Grant | 5.6 | 7.8 |
| Morwen Ashgrave | 5.6 | 7.7 |
| Merrit Kinsworth | 5.6 | 7.5 |
| Nethryx | 5.6 | 7.4 |
| Mother Celestine | 5.7 | 7.9 |
| Gorm the Devourer | 5.7 | 7.2 |
| Moxie Puffwright | 5.7 | 7.2 |
| Takumi Seno | 5.7 | 8.1 |
| Tiko | 5.7 | 7.4 |
| Treasurer Livia Coinwright | 5.7 | 7.9 |
| Brother Teodric of the Mirror Gate | 5.7 | 7.8 |
| Morvath | 5.8 | 7.5 |
| Ada Vance | 5.8 | 7.8 |
| Gaurok | 5.8 | 7.5 |
| Hrafa Stormstride | 5.8 | 7.1 |
| Linnet Hargreave | 5.8 | 9.7 |
| Vaultmaw, the Debt Emperor | 5.8 | 7.9 |
| Orion | 5.8 | 7.1 |
| Kaito, Wandering Fist | 5.9 | 8.1 |
| Quorra-Vel | 5.9 | 8.4 |
| Annis Blackmere | 5.9 | 7.4 |
| Corisande Pike | 5.9 | 8.1 |
| Orsolya and Imre | 5.9 | 7.3 |
| Jarek Hearthwell | 5.9 | 8.1 |
| Velvetine | 5.9 | 7.1 |
| Kaela | 5.9 | 7.2 |
| Halvard | 6.0 | 8.1 |
| Varek, Ashen Duelist | 6.0 | 7.3 |
| Daigo Raikō | 6.0 | 7.1 |
| Dain Corrowmark | 6.0 | 7.7 |
| Mabyn Pagewright | 6.0 | 7.5 |
| Osbert Daub | 6.0 | 9.1 |
| Gorrow, the Last Train | 6.0 | 7.2 |
| Skarn the Scrap-Picker | 6.1 | 7.1 |
| Tibbet Moorwhistle | 6.1 | 7.1 |
| Grenna Splitstone | 6.1 | 7.1 |
| Rangva Scalebreaker | 6.1 | 7.8 |
| Vizier Teremun | 6.1 | 7.5 |
| Rowanne of the World-Root | 6.1 | 7.3 |
| Maelis Fogwater | 6.1 | 7.6 |
| Emberlyn Hushwood | 6.1 | 7.1 |
| The Unburdened | 6.2 | 7.2 |
| Hettie Brine | 6.2 | 7.5 |
| Hinako Sorano | 6.2 | 7.7 |
| Kaiden Hoshiro | 6.2 | 7.7 |
| Tsubaki | 6.2 | 7.4 |
| Fen Barrowby and Bramble | 6.2 | 7.8 |
| Hilde Gantry | 6.2 | 7.5 |
| Corvin, Grave Tender | 6.3 | 7.4 |
| Ysolde, Rime Oracle | 6.3 | 7.5 |
| Abaket | 6.3 | 7.3 |
| Silas Crowe | 6.3 | 7.1 |
| Ebba Stonemarch | 6.3 | 7.3 |
| Pascal Brightbow | 6.3 | 7.1 |
| Vessa Hivecroft | 6.3 | 7.1 |
| Brother Benedikt of the Lightforge | 6.4 | 7.7 |
| Thessilune | 6.4 | 7.8 |
| Koharu Ibuki | 6.4 | 8.1 |
| Warden-77 | 6.4 | 7.1 |
| Hrodna Skullbreaker | 6.4 | 7.3 |
| Chron'Vel | 6.4 | 7.3 |
| Seralyth | 6.4 | 7.8 |
| Gutterlamp the Fire-Eater | 6.5 | 7.3 |
| Wren Calloway | 6.5 | 7.5 |
| Ensign Aldric Banneret | 6.5 | 7.8 |
| Skald Brynja Ashvoice | 6.5 | 8.0 |
| Marshal Ottavia Linewright | 6.5 | 7.2 |
| Wilmot Latterday | 6.5 | 8.0 |
| Xyra | 6.5 | 7.2 |
| Ashenti | 6.6 | 7.5 |
| Glimmerscale | 6.6 | 7.7 |
| Nnel the Many | 6.6 | 9.1 |
| Cyrene Stillword | 6.6 | 7.1 |
| Vosk the Overclocker | 6.6 | 7.6 |
| Juleth Hearthwell | 6.6 | 8.1 |
| Harrow Crane | 6.6 | 7.8 |
| Nerra, Tidecaller | 6.7 | 9.5 |
| Brakka Holt | 6.7 | 7.8 |
| Reiko Shirogane | 6.7 | 7.2 |
| Seskra the Seeder | 6.7 | 7.3 |
| Vesper Knell | 6.7 | 7.5 |
| Brea Thornwick | 6.7 | 7.2 |
| Kesh Thrumhollow | 6.7 | 7.5 |
| Malachar | 6.8 | 8.2 |
| Hesper Vane | 6.8 | 7.3 |
| Kenzo Matsuda | 6.8 | 7.3 |
| Kuroha | 6.8 | 7.5 |
| Odessa Wick | 6.8 | 8.1 |
| Oxx | 6.8 | 7.6 |
| Tilda Tumble | 6.8 | 8.1 |
| Liesl Vantorre | 6.9 | 7.9 |
| Vesna Charwick | 6.9 | 7.6 |
| Nebkhet | 6.9 | 7.1 |
| Nyx-7 | 6.9 | 7.5 |
| Aurick Tonewell | 6.9 | 7.4 |
| Dace Edgewise | 6.9 | 7.7 |
| Azrakel | 7.0 | 8.8 |
| Ilyth | 7.0 | 7.4 |
| Rosalind Vey | 7.0 | 7.1 |
| Calliope | 7.0 | 7.8 |
| Edmund Gray | 7.0 | 9.4 |
| Ozzie Pell | 7.0 | 7.7 |
