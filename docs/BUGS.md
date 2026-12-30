# Skip! Bush Rescue: known faults

- **Late frames.** Some frames are not ready in time, and the old one stays for another fiftieth of a second. Most of them come while a speech bubble opens or closes. During play a test player counted one to two in a hundred frames, with the ranger being led and six or more enemies about, and hardly any otherwise.
- **Sprites left out.** When more than six things besides Skip are on the same lines, the lowest ones are not shown in that frame.
- **PAL only.** On an NTSC machine the game runs faster and has less time for each frame. It was not tested there.
- **The best score is forgotten** when the machine is switched off.
- **Gray dots on the title screen** of a C64C: see [INTERESTING](INTERESTING.md#stars-by-accident).

## How it was tested

A test player in a hidden VICE (`tools/play.py`) knows the map and reads the memory of the game. It finished every mission, with hearts that run out as well, and `tools/flow.py` played one game through all eight missions, into the second round, to game over and into a new game. The time bar and the difficulty were set after a person had played it. The tune of a lost life has not been listened to, and the game has not run on a real C64.
