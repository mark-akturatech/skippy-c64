# Skip! Bush Rescue: cheats

Load the game, type a `POKE`, then `RUN`. Each one turns a `DEC` into a harmless `LDA`. All three were tested on VICE, by writing the byte into the running game and causing the loss. They fit the program with the SHA-256 given in the [README](../README.md#building-it); `tools/cheats.py` finds the addresses again after a change and repeats the test.

| Cheat | POKE | Address | Where |
| --- | --- | --- | --- |
| Lives never run out | `POKE 2498,173` | `$09C2` | `lose_life` |
| Hearts never run out | `POKE 10823,173` | `$2A47` | `hurt_skip` |
| Time stands still | `POKE 2449,173` | `$0991` | `run_time_bar` |

To change the game for good, change `const.asm` (speeds, frames, limits) or the mission tables at the end of `game_flow.asm`, and build it again.
