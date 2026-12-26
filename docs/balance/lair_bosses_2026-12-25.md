# Playing as the bosses: balance (2026-12-25)

Bots on both sides (tools/lair_sim.gd), ten bosses, each of their three star sets. About 800 runs in all while tuning; the last round
of numbers is below. A person plans schemes, bluffs and corrupts better than the bot does, so expect to win more than this.

| Stars lit | Siege | Runs that beat all six heroes |
| --- | --- | --- |
| 1 | I | about 30% |
| 6 | I | 55 to 60% |
| 6 | II | 53% |
| 6 | III | 40% |
| 6 | IV | 27% |
| 6 | V | 20% |

- A fight takes about 6 rounds.
- With one star the weakest three bosses held the lair in about 15% of runs. They got more health and a stronger signature (the
  Ash Tyrant, the Star-Reader, the Hollow King: 60 health instead of 50). No boss was made weaker.
- The heroes grow by fight (stars 0 to 6, Nexus 30 to 80, strength 85 to 110 percent) and by siege (one star, 4 Nexus, 4 percent
  each). Everything is LairRun.TUNE.
- After the last sims the first scheme moved from Round 1 to Round 2, because nothing was on the table to work on before.
  Measured again on 26 December (420 runs at siege I): 28% with one star, 63% with six.
- Few runs per boss and set (4 to 8), so the numbers of single bosses are rough; the averages per siege are not.
