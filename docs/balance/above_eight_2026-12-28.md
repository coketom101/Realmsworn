# Every star set above 8 (28 Dec 2026)

Thomas, on the ratings above 7: "Thay should at least be over 8 every one of them". So all 297 champions, each with all
three of their star sets: 891 sets. Before, 763 of them rated 8 or lower. Only upwards: nothing was taken from anybody, and
the marks stay on the scale kept since 25 December, so a set climbs only by playing better.

| Star set | Rated 8 or lower before | Now | Average before | Average now | Lowest now |
| --- | --- | --- | --- | --- | --- |
| Own set | 242 | 0 | 7.7 | 9.1 | 8.1 |
| Second set | 256 | 0 | 6.4 | 9.5 | 8.1 |
| Third set | 265 | 0 | 6.2 | 9.5 | 8.1 |

The second and third sets first went above 7 (raise_sets_1.py to raise_sets_4.py, the same way as the own sets in
above_seven_2026-12-27.md) and then above 8 with the rest.

## What an 8 takes

A mark comes from 24 roads: twelve of Nightmare: The Ashen Road and twelve of Nightmare: Crown of Ash, played by bots on
the game's own settings (Power Fantasy), level 30, every star. An 8 is all 24 won, with about 95% of the Nexus left at the
end of a battle. One lost road costs more than half a point.

So bigger numbers hardly help: a set at 7.5 already wins nearly every battle. What helps is a Nexus that stays whole.
Trials on eight champions:

- Healing while you play or attack plus a Nexus that takes 2 less from every hit: 32 of 32 roads, 96 to 98% left.
- Only one of the two: 31 of 32.
- More Power and Health alone: no change worth a mark.

## What changed

- **A clause for every set that rated 8 or lower** (tools/star_dynamic/raise_eight/1.txt, 2.txt and 3.txt, a line each): when an
  ally attacks, when you summon, cast or play a card, a unit of yours grows and your Nexus heals. A second star makes the
  Nexus take 2 less damage from every hit (3 or 4 for the weakest). Each in words of its own.
- **Units no frost can hold** for eleven sets. They lost one road in 24, always to the same elite: the Long Night
  Frostbites all your units every Round Start, so a set that wins by striking stood there for fourteen rounds. Units they
  summon now get Titanic.
- **A guard for the first rounds** for four sets that were run over in Rounds 1 to 4: a unit in the way and a Stun on the
  strongest enemy.
- **Eirlys was marked too low.** She has two thrones, and the tests counted only the one she sat on at the end. They now
  count as the road does: the healthier one.

| Round of tests | Sets above 8 |
| --- | --- |
| Before | 128 of 891 |
| After the first two rounds | 839 |
| After more for the last 52 | 873 |
| After an answer for the last 18 | 891 |

## What it did to the adventures

Every feature on, every star, tools/balance_recheck.py. Runs won by bots:

| Setting | Road | Before (27 Dec) | Own set | Second set | Third set | Goal |
| --- | --- | --- | --- | --- | --- | --- |
| Power Fantasy | 3 stars | - | 100% | 100% | 100% | 85-98 |
| Power Fantasy | 5 stars | 100% | 100% | 100% | 100% | 80-97 |
| Power Fantasy | Nightmare 8 | 99.3% | 100% | 100% | 100% | 65-90 |
| Balanced | 2 stars | 97.1% | 99.3% | 98.7% | 99.3% | 75-95 |
| Balanced | 5 stars | 89.2% | 97.4% | 99.3% | 98.0% | 70-90 |
| Balanced | Nightmare 8 | 68.4% | 89.5% | 90.8% | 89.5% | 55-75 |
| Balanced | Nightmare Crown | 56.6% | 86.3% | 86.9% | 86.9% | 50-60 |
| Balanced | A player who does nothing | 7.7% | 13.1% | 30.1% | 24.8% | 0-10 |

(153 runs each, the roster's every second champion; "before" is with the own set.)

- **Balanced is easier than its goals say**, by choice. A champion that hardly loses Nexus on Power Fantasy hardly loses it
  on Balanced either. Its Nightmare enemies got 48% more Power and Health against the own set (was 24%) and 44% against
  the spare sets (was 16%; AdventureRun.OWN_SET_ANSWER, SPARE_SET_ANSWER). 60% instead of 48% moved the
  Nightmares by one to three points, so strength alone does not bring the goals back.
- **No boss got more health.** Thomas finds the boss Nexus too much already.
- The other roads of Balanced and all of Power Fantasy keep their enemies as they were. The ratings are measured on Power
  Fantasy, so tougher enemies there would pull every mark down again.
- What would make the Nightmares hard again without more boss health: enemies that weaken healing, or fewer points of
  healing on Balanced only. Not done, because nobody asked for it.

- 26 sets that were above 8 already read a little lower than before and are still above it (none of them lost a star's words
  or numbers). Since 27 December an empty deck is topped up, which plays some of their battles out differently.

## Every star set

Before and after, own set, second set, third set.

| Champion | Own | Second | Third |
| --- | --- | --- | --- |
| Abaket | 7.3 to 9.7 | 5.2 to 8.4 | 6.2 to 10.0 |
| Ada Vance | 7.8 to 9.4 | 2.0 to 9.0 | 5.3 to 8.4 |
| Aethurion | 7.2 to 10.0 | 4.3 to 8.4 | 5.0 to 8.6 |
| Agathe Gloamwick | 7.7 to 8.8 | 4.2 to 8.6 | 6.0 to 10.0 |
| Aisling | 7.7 to 8.8 | 6.6 to 9.5 | 3.9 to 9.4 |
| Aldous Graymourn | 7.5 to 8.4 | 7.8 to 9.7 | 7.5 to 8.8 |
| Almer Turnwheel | 9.0 to 8.1 | 6.8 to 8.5 | 8.1 to 10.0 |
| Ambrose Holt | 7.2 to 9.5 | 7.8 to 9.4 | 10.0 to 9.7 |
| Ambrose Thale | 7.5 to 8.8 | 5.7 to 9.4 | 4.8 to 10.0 |
| Annis Blackmere | 7.4 to 9.1 | 6.2 to 10.0 | 7.7 to 10.0 |
| Anselm Rook | 7.5 to 9.4 | 5.3 to 8.7 | 7.5 to 10.0 |
| Ashenti | 7.5 to 8.8 | 7.3 to 10.0 | 4.9 to 8.1 |
| Aunee | 7.7 to 9.7 | 7.1 to 10.0 | 6.2 to 9.7 |
| Aurelian | 9.4 to 9.4 | 5.6 to 10.0 | 10.0 to 8.5 |
| Aurenne the Uncrowned | 7.4 to 9.1 | 1.3 to 10.0 | 6.6 to 8.1 |
| Aurick Tonewell | 7.4 to 9.7 | 6.7 to 9.4 | 7.0 to 10.0 |
| Averil Nightsend | 7.9 to 8.5 | 8.3 to 10.0 | 6.0 to 9.7 |
| Ayame Kurosawa | 7.8 to 9.5 | 8.1 to 9.5 | 6.4 to 9.5 |
| Azrakel | 8.8 to 8.8 | 8.1 to 10.0 | 5.3 to 10.0 |
| Barnaby Cage | 7.4 to 8.2 | 6.5 to 9.7 | 5.2 to 9.5 |
| Berengar Keystone | 8.5 to 8.1 | 9.5 to 10.0 | 7.3 to 8.4 |
| Brakka Holt | 7.8 to 9.5 | 7.9 to 10.0 | 6.1 to 10.0 |
| Brannoc Emberjaw | 7.5 to 10.0 | 6.2 to 9.1 | 6.8 to 10.0 |
| Brask | 7.6 to 8.8 | 6.2 to 10.0 | 3.3 to 8.1 |
| Brea Thornwick | 7.2 to 8.8 | 4.7 to 10.0 | 8.4 to 10.0 |
| Bridget Kane | 7.1 to 9.5 | 5.7 to 10.0 | 5.9 to 9.7 |
| Brisa Hollowell | 9.8 to 8.6 | 7.8 to 10.0 | 6.7 to 8.8 |
| Broodmother Vashka | 7.2 to 8.1 | 5.1 to 10.0 | 8.1 to 8.4 |
| Brother Benedikt of the Lightforge | 7.7 to 10.0 | 1.3 to 10.0 | 4.4 to 9.7 |
| Brother Teodric of the Mirror Gate | 7.8 to 9.2 | 9.4 to 10.0 | 4.6 to 10.0 |
| Brunhar Ironhoof | 7.3 to 9.3 | 7.8 to 8.8 | 6.1 to 9.7 |
| Caius Prismhand | 8.2 to 10.0 | 8.1 to 10.0 | 7.8 to 10.0 |
| Calliope | 7.8 to 9.3 | 7.3 to 10.0 | 6.7 to 10.0 |
| Captain Tova Reedmarsh | 7.3 to 9.5 | 5.9 to 10.0 | 7.1 to 10.0 |
| Captain Wrack of the Drowned Bell | 7.1 to 9.3 | 7.7 to 10.0 | 6.0 to 9.1 |
| Casimir | 7.5 to 8.8 | 8.8 to 8.8 | 9.5 to 9.4 |
| Celandine Galefair | 7.5 to 9.5 | 7.4 to 9.7 | 8.6 to 10.0 |
| Chiyo Hanabira | 8.2 to 10.0 | 6.9 to 10.0 | 6.6 to 9.0 |
| Chron'Vel | 7.3 to 9.7 | 10.0 to 8.4 | 6.1 to 10.0 |
| Corisande Pike | 8.1 to 8.1 | 4.8 to 10.0 | 2.0 to 8.1 |
| Corra Tallowmere | 10.0 to 10.0 | 5.7 to 8.4 | 6.0 to 10.0 |
| Corvin, Grave Tender | 7.4 to 9.5 | 9.5 to 10.0 | 5.8 to 10.0 |
| Corwen and Ilka | 7.8 to 9.1 | 7.5 to 10.0 | 3.8 to 10.0 |
| Cosimo Marl | 7.3 to 8.4 | 7.0 to 8.2 | 6.9 to 8.8 |
| Cressida Lune | 7.2 to 8.6 | 7.6 to 10.0 | 5.8 to 9.5 |
| Curator Ambrel Quist | 9.2 to 9.3 | 5.9 to 8.8 | 6.7 to 8.4 |
| Cyrene Stillword | 7.1 to 9.1 | 7.2 to 10.0 | 5.2 to 8.8 |
| Dace Edgewise | 7.7 to 9.4 | 7.8 to 9.5 | 7.5 to 9.7 |
| Dagny Hornblow | 7.9 to 9.4 | 10.0 to 10.0 | 7.1 to 9.7 |
| Daigo Raikō | 7.1 to 10.0 | 3.1 to 8.5 | 6.8 to 10.0 |
| Dain Corrowmark | 7.7 to 9.5 | 7.7 to 10.0 | 6.2 to 10.0 |
| Domina Vexa Pitcaller | 7.5 to 9.5 | 6.0 to 8.2 | 5.0 to 9.0 |
| Dominy Fallstone | 7.5 to 8.1 | 8.4 to 10.0 | 8.4 to 10.0 |
| Dorrit Glasswright | 8.0 to 8.1 | 7.3 to 9.1 | 7.2 to 10.0 |
| Dr. Ignatius Pike | 8.0 to 8.7 | 2.6 to 8.8 | 4.1 to 8.8 |
| Draxon | 7.1 to 9.7 | 6.2 to 10.0 | 5.3 to 8.5 |
| Dreadmaw | 7.3 to 9.5 | 8.0 to 9.1 | 7.5 to 9.7 |
| Drystan Fairweather | 7.9 to 9.4 | 7.8 to 9.7 | 6.2 to 10.0 |
| Durga Scale-Smith | 7.5 to 9.7 | 7.5 to 9.3 | 3.1 to 10.0 |
| Ebba Stonemarch | 7.3 to 8.6 | 6.7 to 9.7 | 5.2 to 8.4 |
| Edmund Gray | 9.4 to 9.4 | 7.0 to 10.0 | 6.8 to 8.1 |
| Eirlys Highmere | 7.4 to 10.0 | 7.6 to 10.0 | 6.6 to 10.0 |
| Emberlyn Hushwood | 7.1 to 9.1 | 10.0 to 10.0 | 7.3 to 8.7 |
| Empress Sorvane | 7.4 to 9.7 | 7.1 to 10.0 | 7.8 to 10.0 |
| Ensign Aldric Banneret | 7.8 to 9.5 | 5.6 to 10.0 | 5.9 to 10.0 |
| Eternus | 7.3 to 8.4 | 7.4 to 10.0 | 3.8 to 9.7 |
| Ezra Thorne | 8.1 to 8.1 | 7.6 to 8.7 | 8.4 to 10.0 |
| Fen Barrowby and Bramble | 7.8 to 9.5 | 6.9 to 10.0 | 8.0 to 10.0 |
| Garn Sootbeard, Quenchmaster | 7.8 to 9.0 | 5.3 to 10.0 | 4.8 to 10.0 |
| Garrow Thane | 7.6 to 8.1 | 5.7 to 8.2 | 5.8 to 10.0 |
| Gaurok | 7.5 to 9.7 | 4.4 to 10.0 | 2.8 to 10.0 |
| Gilda Rivetbright | 8.0 to 9.2 | 2.6 to 10.0 | 1.7 to 10.0 |
| Glimmerscale | 7.7 to 9.4 | 7.0 to 10.0 | 6.2 to 10.0 |
| Gorm the Devourer | 7.2 to 8.1 | 2.3 to 9.7 | 7.1 to 8.1 |
| Gorrow, the Last Train | 7.2 to 9.4 | 8.1 to 10.0 | 4.6 to 10.0 |
| Gorvax | 7.8 to 9.3 | 4.0 to 9.4 | 5.8 to 10.0 |
| Grady Burke | 7.5 to 8.8 | 1.3 to 10.0 | 6.5 to 10.0 |
| Grask the Berserker | 7.9 to 9.5 | 2.0 to 10.0 | 6.3 to 10.0 |
| Grenna Splitstone | 7.1 to 9.5 | 4.7 to 10.0 | 7.3 to 10.0 |
| Grimwald | 7.6 to 9.7 | 5.1 to 8.1 | 4.9 to 9.7 |
| Grizelda | 7.6 to 9.0 | 5.5 to 8.5 | 7.8 to 9.4 |
| Gudrun Gatefall | 9.1 to 9.5 | 9.3 to 9.7 | 9.7 to 10.0 |
| Gutterlamp the Fire-Eater | 7.3 to 9.5 | 5.7 to 9.3 | 4.3 to 10.0 |
| Halden Crane | 7.1 to 8.1 | 6.2 to 9.4 | 4.4 to 8.1 |
| Halja Fivefold | 8.9 to 9.1 | 7.1 to 10.0 | 6.6 to 10.0 |
| Hallam Oakes | 7.8 to 8.5 | 8.1 to 10.0 | 6.9 to 8.8 |
| Halvard | 8.1 to 8.1 | 3.4 to 8.6 | 8.0 to 9.3 |
| Hanae Shizuka | 7.8 to 8.8 | 5.9 to 8.4 | 7.2 to 10.0 |
| Harrow Crane | 7.8 to 9.7 | 6.7 to 8.1 | 6.8 to 9.7 |
| Haru Kazemiya | 7.4 to 9.5 | 6.2 to 10.0 | 5.4 to 8.8 |
| Hayato Kirisame | 7.3 to 9.5 | 7.6 to 10.0 | 5.0 to 10.0 |
| Hekau | 8.8 to 8.6 | 6.9 to 9.1 | 7.8 to 10.0 |
| Hesper Vane | 7.3 to 9.5 | 6.9 to 8.3 | 6.9 to 8.1 |
| Hessa Brightanvil | 7.5 to 9.0 | 6.7 to 9.4 | 5.2 to 10.0 |
| Hettie Brine | 7.5 to 9.1 | 5.6 to 10.0 | 9.0 to 10.0 |
| Hettle Mossbrood | 7.6 to 8.4 | 6.9 to 9.3 | 6.6 to 10.0 |
| Hilde Gantry | 7.5 to 9.3 | 6.2 to 10.0 | 5.8 to 9.7 |
| Hinako Sorano | 7.7 to 8.4 | 6.2 to 10.0 | 1.3 to 10.0 |
| Hisoka Tsumuji | 7.2 to 9.5 | 7.4 to 10.0 | 6.6 to 10.0 |
| Hollis Cairnwright | 7.4 to 8.4 | 7.2 to 9.7 | 7.4 to 8.6 |
| Hollowmaw, the Offering Priest | 7.6 to 8.4 | 6.5 to 9.5 | 6.0 to 10.0 |
| Hosea Grant | 7.8 to 9.2 | 5.8 to 10.0 | 7.5 to 10.0 |
| Hoshi Amane | 7.7 to 9.5 | 2.8 to 8.8 | 5.2 to 10.0 |
| Hrafa Stormstride | 7.1 to 9.1 | 5.3 to 9.7 | 7.6 to 8.8 |
| Hrodna Skullbreaker | 7.3 to 9.5 | 5.7 to 10.0 | 1.3 to 10.0 |
| Idris Vellum | 8.1 to 8.4 | 7.5 to 9.1 | 10.0 to 8.4 |
| Ignatia Cole, Pyre-Scribe | 7.1 to 8.8 | 9.3 to 8.7 | 6.1 to 10.0 |
| Ilse Morrowlark | 7.4 to 8.9 | 7.4 to 10.0 | 7.5 to 10.0 |
| Ilvane Stormvigil, Tempest-Caller | 8.4 to 8.1 | 5.7 to 8.8 | 5.7 to 8.1 |
| Ilyth | 7.4 to 9.4 | 7.2 to 8.6 | 5.6 to 9.7 |
| Ines Tamura | 7.3 to 8.8 | 7.2 to 8.1 | 7.2 to 10.0 |
| Iron Otto | 7.1 to 9.3 | 4.1 to 8.1 | 8.8 to 9.1 |
| Ivo Brassheart | 7.1 to 9.0 | 7.0 to 9.4 | 4.2 to 10.0 |
| Ixa Thrumm | 7.6 to 8.5 | 1.3 to 8.6 | 1.3 to 8.4 |
| Jalena Goldcrest | 7.8 to 9.0 | 6.4 to 10.0 | 6.4 to 10.0 |
| Jarek Hearthwell | 8.1 to 8.1 | 7.7 to 10.0 | 7.2 to 9.2 |
| Jed Cole | 8.2 to 9.3 | 7.5 to 10.0 | 6.9 to 10.0 |
| Juleth Hearthwell | 8.1 to 8.1 | 8.0 to 9.5 | 8.1 to 10.0 |
| Juniper Quickwick | 8.1 to 10.0 | 6.9 to 10.0 | 6.0 to 10.0 |
| Juno Kessler | 7.7 to 10.0 | 10.0 to 9.5 | 5.9 to 9.7 |
| Kael, Pit Hunter | 7.8 to 9.5 | 7.4 to 8.8 | 4.2 to 10.0 |
| Kaela | 7.2 to 9.3 | 2.9 to 8.8 | 6.5 to 9.5 |
| Kaiden Hoshiro | 7.7 to 9.1 | 5.3 to 8.4 | 5.5 to 9.5 |
| Kaito, Wandering Fist | 8.1 to 8.1 | 5.7 to 10.0 | 5.0 to 10.0 |
| Kaz Moreno | 7.2 to 10.0 | 4.3 to 10.0 | 6.5 to 10.0 |
| Kenzo Matsuda | 7.3 to 9.5 | 5.8 to 9.3 | 7.8 to 9.5 |
| Kesh Thrumhollow | 7.5 to 9.4 | 3.3 to 10.0 | 6.3 to 8.9 |
| Kessa-9 | 7.5 to 8.2 | 6.0 to 9.4 | 6.6 to 9.7 |
| Kestrel Ashwing | 7.8 to 9.1 | 6.1 to 10.0 | 7.2 to 8.8 |
| Kethra Spinecaller | 8.5 to 9.7 | 5.2 to 10.0 | 5.9 to 9.0 |
| Kethra, the Final Scale | 7.5 to 9.1 | 4.8 to 10.0 | 7.4 to 10.0 |
| Kilnmother Hadda | 7.1 to 8.1 | 5.2 to 10.0 | 5.8 to 8.2 |
| Koharu Ibuki | 8.1 to 8.1 | 7.5 to 10.0 | 5.9 to 9.5 |
| Kragmaw the Ruinous | 7.3 to 10.0 | 5.6 to 8.1 | 8.1 to 9.1 |
| Kuroha | 7.5 to 9.7 | 6.8 to 9.7 | 7.3 to 10.0 |
| Kyo Amane | 7.8 to 9.5 | 5.8 to 8.1 | 8.6 to 10.0 |
| Lady Sorrowyn | 7.9 to 9.3 | 7.1 to 10.0 | 7.2 to 8.1 |
| Lady Ysmeine, the Choir-Mistress | 7.3 to 9.5 | 7.1 to 10.0 | 4.0 to 10.0 |
| Liesl Vantorre | 7.9 to 8.8 | 6.5 to 10.0 | 7.7 to 10.0 |
| Linnet Hargreave | 9.7 to 9.7 | 6.5 to 8.6 | 6.7 to 10.0 |
| Lio the Twice-Spoken | 7.9 to 9.7 | 7.0 to 9.4 | 6.7 to 10.0 |
| Lucan Ashby | 8.8 to 8.2 | 7.5 to 9.0 | 10.0 to 10.0 |
| Lumen Rae | 7.8 to 8.1 | 10.0 to 10.0 | 6.3 to 10.0 |
| Lyss | 7.5 to 8.1 | 7.6 to 9.5 | 7.8 to 10.0 |
| Mabyn Pagewright | 7.5 to 8.1 | 7.3 to 10.0 | 4.4 to 8.8 |
| Madame Ottilie Grisewood | 7.7 to 9.3 | 7.5 to 8.9 | 8.6 to 10.0 |
| Madame Zell | 9.4 to 9.4 | 7.8 to 10.0 | 6.3 to 10.0 |
| Maddoc Oxcall | 8.7 to 8.2 | 9.5 to 10.0 | 7.6 to 10.0 |
| Mae Holloway | 7.1 to 9.7 | 6.3 to 10.0 | 6.2 to 9.3 |
| Maelis Fogwater | 7.6 to 8.4 | 4.3 to 9.7 | 5.0 to 10.0 |
| Mal'Zareth | 7.2 to 8.7 | 6.7 to 10.0 | 4.1 to 10.0 |
| Malachar | 8.2 to 8.2 | 7.7 to 10.0 | 6.3 to 8.4 |
| Maren Quillwater | 8.6 to 8.1 | 7.2 to 8.8 | 7.5 to 9.4 |
| Marisol Tidewarden, the Highwater | 8.3 to 8.8 | 6.3 to 10.0 | 5.9 to 10.0 |
| Marshal Ottavia Linewright | 7.2 to 9.7 | 2.3 to 10.0 | 7.4 to 10.0 |
| Master Ilyo Stillwater | 7.7 to 9.4 | 5.1 to 10.0 | 7.2 to 9.7 |
| Mereku | 8.0 to 8.8 | 6.7 to 9.4 | 5.5 to 10.0 |
| Merrit Kinsworth | 7.5 to 8.4 | 4.8 to 10.0 | 6.0 to 9.7 |
| Mirela of the Ninth Star | 8.5 to 8.5 | 9.1 to 10.0 | 5.8 to 9.4 |
| Mordaunt Vale | 7.3 to 9.7 | 6.1 to 9.7 | 9.7 to 8.1 |
| Mordecai Inkwell, Oblivion Clerk | 7.2 to 8.9 | 5.5 to 9.1 | 6.8 to 8.8 |
| Morvath | 7.5 to 9.4 | 6.8 to 9.7 | 6.0 to 10.0 |
| Morwen Ashgrave | 7.7 to 8.1 | 6.3 to 10.0 | 6.6 to 8.8 |
| Mother Caldera | 7.4 to 9.4 | 5.7 to 10.0 | 6.7 to 10.0 |
| Mother Celestine | 7.9 to 8.8 | 9.5 to 10.0 | 7.0 to 10.0 |
| Mother Morel | 7.7 to 8.8 | 7.3 to 10.0 | 6.4 to 10.0 |
| Moxie Puffwright | 7.2 to 8.8 | 4.6 to 8.7 | 5.4 to 9.5 |
| Mudge | 8.4 to 8.9 | 9.5 to 9.1 | 8.0 to 10.0 |
| Nebkhet | 7.1 to 8.2 | 7.3 to 8.1 | 6.8 to 9.7 |
| Nell Blackwing | 7.1 to 8.2 | 6.6 to 9.4 | 7.5 to 9.7 |
| Nerra, Tidecaller | 9.5 to 9.5 | 9.0 to 8.7 | 9.1 to 8.4 |
| Nethryx | 7.4 to 8.4 | 6.2 to 9.1 | 7.7 to 10.0 |
| Nim | 7.6 to 8.8 | 8.1 to 8.6 | 4.5 to 10.0 |
| Nnel the Many | 9.1 to 9.1 | 8.1 to 10.0 | 4.3 to 8.5 |
| Null, the Unmaker | 8.1 to 8.1 | 7.1 to 10.0 | 7.0 to 8.4 |
| Nyx-7 | 7.5 to 8.8 | 6.3 to 10.0 | 5.6 to 10.0 |
| Odessa Wick | 8.1 to 8.1 | 8.8 to 10.0 | 7.8 to 10.0 |
| Odran Rimeborn | 8.1 to 8.1 | 7.4 to 8.1 | 6.3 to 10.0 |
| Old Kettu | 7.6 to 9.0 | 7.6 to 10.0 | 4.5 to 8.8 |
| Ommu | 7.7 to 9.5 | 7.4 to 10.0 | 5.8 to 8.6 |
| Ondine Vatwright | 7.1 to 8.8 | 4.4 to 8.8 | 5.9 to 10.0 |
| Oren Ashmask | 8.0 to 9.5 | 7.8 to 10.0 | 4.5 to 9.1 |
| Oriel Mossveil | 7.2 to 8.2 | 6.2 to 10.0 | 6.2 to 10.0 |
| Orion | 7.1 to 9.2 | 5.9 to 10.0 | 7.8 to 10.0 |
| Orla, Forge Warden | 7.3 to 10.0 | 7.1 to 10.0 | 6.6 to 10.0 |
| Orrin Sevenfold | 9.3 to 9.7 | 7.4 to 10.0 | 6.8 to 8.5 |
| Orsolya and Imre | 7.3 to 9.5 | 3.8 to 9.3 | 5.9 to 9.5 |
| Orvanne, the Last Echo | 7.3 to 9.3 | 1.3 to 9.7 | 1.3 to 8.8 |
| Osbert Daub | 9.1 to 9.3 | 10.0 to 10.0 | 7.2 to 10.0 |
| Ostrag | 7.8 to 9.5 | 5.6 to 10.0 | 1.3 to 10.0 |
| Oswin Drownbell | 7.1 to 8.4 | 6.7 to 9.7 | 1.3 to 9.7 |
| Ottoline Tickwell | 7.4 to 10.0 | 4.9 to 8.6 | 7.1 to 8.2 |
| Ourin | 8.3 to 9.5 | 8.1 to 10.0 | 5.4 to 8.5 |
| Oxx | 7.6 to 8.5 | 8.4 to 10.0 | 9.7 to 10.0 |
| Ozzie Pell | 7.7 to 8.8 | 6.3 to 10.0 | 6.6 to 8.1 |
| Pascal Brightbow | 7.1 to 9.5 | 10.0 to 10.0 | 6.6 to 10.0 |
| Pell Ratchet, Tinker | 7.7 to 9.3 | 8.1 to 8.4 | 6.7 to 10.0 |
| Peregrine Thimble | 7.3 to 8.6 | 4.9 to 10.0 | 10.0 to 10.0 |
| Pip and Cinder | 7.3 to 8.9 | 4.7 to 8.1 | 5.2 to 10.0 |
| Professor Edric Hearthwell | 7.7 to 9.1 | 6.7 to 8.4 | 6.9 to 8.1 |
| Queen Isveig of the Long Winter | 7.5 to 9.4 | 7.3 to 10.0 | 7.0 to 8.1 |
| Queen Nefrekka | 7.5 to 8.5 | 6.3 to 8.8 | 4.4 to 10.0 |
| Quenna Halloway | 7.3 to 9.3 | 5.9 to 10.0 | 7.0 to 10.0 |
| Quorra-Vel | 8.4 to 8.4 | 7.5 to 10.0 | 7.8 to 10.0 |
| Ragna Hornbreaker | 7.8 to 9.7 | 3.1 to 10.0 | 4.4 to 9.5 |
| Rangva Scalebreaker | 7.8 to 9.7 | 6.5 to 10.0 | 6.8 to 9.1 |
| Raskol Deepfield | 7.3 to 8.8 | 5.6 to 10.0 | 7.2 to 9.3 |
| Reiko Shirogane | 7.2 to 8.4 | 5.8 to 8.2 | 4.9 to 9.5 |
| Rhea Brandt | 7.7 to 10.0 | 4.4 to 10.0 | 4.4 to 10.0 |
| Rhoswen of the Last Watch | 7.8 to 9.7 | 6.4 to 10.0 | 3.1 to 10.0 |
| Rin Kagehara | 7.5 to 9.1 | 6.2 to 8.6 | 7.1 to 10.0 |
| Ringmaster Corvo Lurch | 9.5 to 9.3 | 7.3 to 9.7 | 7.6 to 8.7 |
| Rosalind Vey | 7.1 to 9.3 | 6.7 to 8.6 | 5.8 to 8.4 |
| Rowanne of the World-Root | 7.3 to 9.1 | 6.0 to 10.0 | 8.0 to 9.7 |
| Ruska Redmane | 7.2 to 9.7 | 5.9 to 9.1 | 2.5 to 10.0 |
| Sabeth Nine-Candles | 9.0 to 8.8 | 6.3 to 8.1 | 6.3 to 9.7 |
| Sabine Underveil | 8.0 to 8.8 | 5.4 to 8.4 | 6.8 to 8.5 |
| Saint Odile the Bellwarden | 7.1 to 9.5 | 4.9 to 10.0 | 3.1 to 10.0 |
| Saphiri | 8.7 to 9.5 | 9.7 to 10.0 | 7.4 to 10.0 |
| Sefa Lanternwake | 7.8 to 8.8 | 2.0 to 9.3 | 7.0 to 8.6 |
| Selka Starwright | 8.3 to 8.6 | 7.1 to 10.0 | 4.9 to 9.5 |
| Ser Aldwin | 7.5 to 9.4 | 6.4 to 9.5 | 6.9 to 9.5 |
| Seralyth | 7.8 to 9.5 | 10.0 to 10.0 | 5.8 to 8.2 |
| Seraphine | 10.0 to 9.4 | 6.8 to 10.0 | 10.0 to 9.5 |
| Seratha, Plague Mother | 7.1 to 8.1 | 6.8 to 8.1 | 7.8 to 10.0 |
| Seren Vael | 7.7 to 9.7 | 6.2 to 10.0 | 8.0 to 9.3 |
| Sergeant Hask Drummond | 7.7 to 10.0 | 7.2 to 8.9 | 8.2 to 8.8 |
| Seskra the Seeder | 7.3 to 8.1 | 7.0 to 10.0 | 8.8 to 10.0 |
| Sev Arkady | 7.2 to 9.0 | 7.4 to 8.8 | 6.5 to 9.3 |
| Severine Marrow | 9.0 to 8.9 | 5.8 to 10.0 | 6.7 to 10.0 |
| Sigrun Ice-Reader | 7.8 to 9.4 | 6.2 to 10.0 | 7.3 to 9.0 |
| Silas Crowe | 7.1 to 9.7 | 4.1 to 9.3 | 1.3 to 10.0 |
| Sir Lumen, the Lantern Knight | 7.4 to 9.5 | 7.3 to 8.1 | 6.6 to 10.0 |
| Sister Mirabel | 7.6 to 9.1 | 2.5 to 9.5 | 5.9 to 9.5 |
| Skald Brynja Ashvoice | 8.0 to 9.7 | 3.6 to 9.5 | 5.7 to 10.0 |
| Skarn the Scrap-Picker | 7.1 to 8.9 | 7.5 to 10.0 | 7.3 to 10.0 |
| Smelter Hulda | 7.1 to 9.5 | 5.6 to 10.0 | 1.3 to 10.0 |
| Sol Gallagher | 7.6 to 9.7 | 3.6 to 9.7 | 1.7 to 10.0 |
| Sola Brindlethorn | 7.5 to 8.9 | 10.0 to 9.4 | 5.9 to 8.2 |
| Sorrel Blackthorn | 7.3 to 8.8 | 6.1 to 10.0 | 5.5 to 9.7 |
| Specimen V | 7.3 to 9.5 | 6.0 to 10.0 | 7.1 to 8.7 |
| Sumi Kurogane | 7.7 to 9.1 | 7.0 to 9.4 | 8.6 to 10.0 |
| Sythrix | 7.4 to 8.6 | 5.0 to 9.5 | 4.3 to 8.4 |
| Tad Hearthwell | 7.4 to 8.7 | 6.9 to 8.8 | 6.8 to 9.7 |
| Takharu | 7.8 to 8.8 | 5.6 to 10.0 | 5.4 to 8.4 |
| Takumi Seno | 8.1 to 8.1 | 6.1 to 10.0 | 6.1 to 10.0 |
| Tamlin Hearthwell | 7.4 to 9.5 | 3.6 to 8.8 | 7.4 to 10.0 |
| Tamsin, Clockwright | 8.1 to 8.1 | 5.2 to 9.1 | 7.3 to 9.5 |
| Tansy Gallowglass | 7.3 to 9.5 | 7.1 to 10.0 | 7.7 to 10.0 |
| Tavi Skyclaw | 7.8 to 9.7 | 6.7 to 8.4 | 6.2 to 10.0 |
| Teo Brannick | 8.1 to 8.1 | 7.7 to 10.0 | 6.7 to 8.9 |
| Tessaly Hitch | 7.8 to 9.5 | 3.4 to 10.0 | 1.7 to 8.1 |
| Tharald Runecarver | 7.9 to 9.4 | 1.3 to 10.0 | 6.0 to 10.0 |
| The Mirthmaker | 8.0 to 9.1 | 7.3 to 8.6 | 6.7 to 10.0 |
| The Unburdened | 7.2 to 9.1 | 2.6 to 10.0 | 7.5 to 9.1 |
| Thessilune | 7.8 to 10.0 | 5.4 to 10.0 | 6.3 to 10.0 |
| Thorvaxis | 7.1 to 9.1 | 6.1 to 9.5 | 6.1 to 8.1 |
| Thyra Glasswinter | 7.2 to 8.4 | 7.1 to 10.0 | 6.1 to 10.0 |
| Tibbet Moorwhistle | 7.1 to 8.9 | 5.7 to 10.0 | 10.0 to 10.0 |
| Tiko | 7.4 to 8.9 | 7.3 to 8.1 | 5.6 to 9.3 |
| Tilda Tumble | 8.1 to 8.1 | 10.0 to 10.0 | 6.6 to 8.1 |
| Tokiko Minase | 7.8 to 9.1 | 5.7 to 10.0 | 5.8 to 10.0 |
| Tomoe Shirasagi | 7.5 to 8.8 | 1.3 to 8.6 | 7.0 to 8.1 |
| Treasurer Livia Coinwright | 7.9 to 9.3 | 7.1 to 9.1 | 5.3 to 8.4 |
| Tsubaki | 7.4 to 9.4 | 8.4 to 10.0 | 8.4 to 10.0 |
| Ul-Shen | 7.1 to 8.4 | 5.1 to 8.2 | 6.4 to 10.0 |
| Ulla Barrowmother | 7.8 to 8.4 | 5.0 to 8.1 | 1.3 to 10.0 |
| Uvvu | 8.0 to 9.3 | 6.9 to 9.4 | 8.1 to 10.0 |
| Vael'Kor | 7.8 to 8.4 | 10.0 to 8.4 | 6.0 to 10.0 |
| Vaeth | 7.1 to 8.5 | 7.2 to 8.8 | 10.0 to 10.0 |
| Varek, Ashen Duelist | 7.3 to 9.1 | 3.6 to 8.1 | 7.0 to 8.2 |
| Vaultmaw, the Debt Emperor | 7.9 to 10.0 | 6.9 to 10.0 | 6.4 to 10.0 |
| Vel'Zhar the Rift-born | 7.5 to 8.4 | 6.4 to 10.0 | 6.9 to 9.7 |
| Vel-Orrun | 7.3 to 9.4 | 5.8 to 9.7 | 1.3 to 8.4 |
| Vellka Stonewright | 7.2 to 8.1 | 6.0 to 9.1 | 3.6 to 9.5 |
| Velvetine | 7.1 to 9.3 | 6.7 to 10.0 | 9.7 to 10.0 |
| Vesna Charwick | 7.6 to 9.7 | 5.3 to 10.0 | 7.0 to 8.6 |
| Vesper Knell | 7.5 to 9.5 | 6.6 to 8.8 | 6.2 to 10.0 |
| Vessa Hivecroft | 7.1 to 9.1 | 6.3 to 9.5 | 6.5 to 10.0 |
| Veyra, the Red Vow | 8.8 to 8.8 | 7.4 to 9.5 | 5.6 to 9.4 |
| Vizier Teremun | 7.5 to 9.7 | 7.2 to 10.0 | 6.9 to 8.4 |
| Vorath | 7.8 to 9.5 | 8.5 to 9.7 | 6.4 to 8.8 |
| Vosk the Overclocker | 7.6 to 9.2 | 3.3 to 8.4 | 3.3 to 8.4 |
| Vrell | 7.6 to 8.2 | 4.8 to 10.0 | 10.0 to 10.0 |
| Vyrrith | 7.5 to 8.4 | 6.0 to 9.4 | 5.5 to 10.0 |
| Warden Vexis of the Chains | 7.1 to 9.4 | 5.6 to 8.4 | 6.1 to 10.0 |
| Warden-77 | 7.1 to 10.0 | 7.1 to 9.5 | 6.5 to 10.0 |
| Warlord Ulfra Gorehelm | 7.5 to 9.5 | 6.0 to 8.8 | 1.3 to 8.9 |
| Wendell Thornapple | 7.5 to 9.7 | 6.8 to 10.0 | 4.1 to 8.1 |
| Wenna Hushfoot | 8.1 to 8.1 | 3.3 to 10.0 | 3.5 to 8.1 |
| Wilmot Latterday | 8.0 to 10.0 | 10.0 to 10.0 | 6.1 to 10.0 |
| Wren Calloway | 7.5 to 9.5 | 5.9 to 9.7 | 6.2 to 10.0 |
| Wynn Ashgrave | 7.8 to 8.4 | 4.1 to 10.0 | 4.4 to 10.0 |
| Xyra | 7.2 to 9.4 | 8.4 to 10.0 | 6.8 to 8.2 |
| Ysgarde | 7.9 to 8.8 | 9.7 to 10.0 | 5.0 to 10.0 |
| Ysolde, Rime Oracle | 7.5 to 9.5 | 4.2 to 9.1 | 7.5 to 10.0 |
| Ysra Flamecaller | 7.4 to 8.8 | 7.5 to 8.4 | 5.6 to 9.7 |
