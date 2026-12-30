# Skip! Bush Rescue: cheats

Load the game, type a `POKE`, then `RUN`. The first three turn a `DEC` into a harmless `LDA`, the last one says that all missions have been reached. They were tested on VICE: the first three by writing the byte into the running game and causing the loss, the last one by choosing mission 8 on the title screen. They fit the program with the SHA-256 given in the [README](../README.md#building-it); `tools/cheats.py` finds the addresses again after a change and repeats the test.

| Cheat | POKE | Address | Where |
| --- | --- | --- | --- |
| Lives never run out | `POKE 2568,173` | `$0A08` | `lose_life` |
| Hearts never run out | `POKE 9196,173` | `$23EC` | `hurt_skip` |
| Time stands still | `POKE 2516,173` | `$09D4` | `run_time_bar` |
| All missions can be chosen | `POKE 17519,7` | `$446F` | `idx__last_mission` |

The last one has no effect with a disk that already holds the file `SKIP.REC`, because the game reads that at the start.

To change the game for good, change `const.asm` (speeds, frames, limits) or the mission tables at the end of `game_flow.asm`, and build it again.
