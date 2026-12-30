# Skip! Bush Rescue: known faults

- **Late frames.** Some frames are not ready in time, and the old one stays for another fiftieth of a second. Most of them come while a speech bubble opens or closes. A test player counted two in a hundred frames over most missions, and up to four in the last one, speech bubbles included.
- **Sprites left out.** When more than six things besides Skip are on the same lines, the lowest ones are not shown in that frame.
- **PAL only.** On an NTSC machine the game runs faster and has less time for each frame. It was not tested there.
- **Records need a disk.** When the game was not loaded from one, stars and best score are forgotten when the machine is switched off, and nothing says so.
- **Nine lives at most.** The panel has one digit for them, so a tenth is not given.
- **Gray dots on the title screen** of a C64C: see [INTERESTING](INTERESTING.md#stars-by-accident).

## How it was tested

A test player in a hidden VICE (`tools/play.py`) knows the map and reads the memory of the game. It finished every mission, with hearts that run out as well, and `tools/flow.py` played one game through all eight missions, into the second round, to game over and into a new game. A clumsy one, which stands about for a third of the time and presses FIRE a quarter of a second late, was used to set the steps in difficulty: it loses no life in the first two missions and about two in each of the last three. A person played an earlier version, and the time bar and the respawning follow what they found. Records were saved and read back on an emulated 1541. The new sound effects and the tune of a lost life have not been listened to, and the game has not run on a real C64.
