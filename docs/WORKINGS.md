# Skip! Bush Rescue: how it works

## A frame

The main program always prepares the next frame while the VIC shows the last one.

1. `show_prepared_frame` runs below the playfield, at line 249. It takes over the fine scroll, the screen and the sprite list that are ready. If nothing is ready it shows the old frame again and counts it in `cnt__late_frames`.
2. `start_frame` waits for that, finishes a color change if one is under way, and plays the music.
3. `play_loop` moves Skip, the ranger, the enemies and the bullets, runs the time bar and looks whether a goal has been reached.
4. `finish_frame` moves the camera, turns every entity into a sprite slot, and sorts the slots into a list.
5. The time that is left goes into the hidden screen, and then into the way map.

Three more interrupts follow down the screen: `leave_panel` changes from the panel to the playfield behind black lines, `show_playfield` turns the picture on, and `reuse_sprites` hands sprites 2 to 7 to the next slots.

## Scrolling

There are two screens. Skip stays in the middle, and the fine scroll moves the picture up to seven pixels. The next character needs the other screen, drawn one character further on. `move_camera` works out which edge will be crossed first and starts on that screen early. If it is not finished in time, the camera waits at the edge of the character.

The hidden screen is drawn a column at a time by unrolled code, one piece for left halves of tiles and one for right halves. `start_hidden_screen` writes the map rows into that code once for a whole screen.

Color memory exists only once, so it has to change in the moment the screens swap. Most of the bush is green, so `color_rows` only touches the stretch of a row that has other colors now or had them before. The map tool lists these stretches in `data__map_color_run_list`. The upper rows are written behind the beam, the lower ones at the start of the next frame.

## The world

The map has 128 by 64 tiles of 16 by 16 pixels. Each tile has one nature (`TILE_FREE`, `TILE_GRASS`, `TILE_LOW`, `TILE_WATER`, `TILE_TALL` or `TILE_LOG`), and an entity says in `param__blocking_tiles` which ones stop it. On the ground most of them stop Skip, but not water: he can walk into the river, and that costs a life. In a big hop only `TILE_TALL` does.

`tools/gfx_world.py` makes the map, and refuses one where the ranger cannot walk to all eight patients.

## A mission

`state__phase` has three values:

| Phase | What happens | What ends it |
| --- | --- | --- |
| `PHASE_SEARCH` | Skip looks for the patient | Skip stands next to the patient |
| `PHASE_FETCH` | Skip looks for the ranger | Skip stands next to the ranger |
| `PHASE_ESCORT` | The ranger follows Skip | The ranger stands next to the patient |

While the ranger is being led, two more enemies may be about at once, they come twice as often, and every third one hunts the ranger. The time bar has 80 steps and runs through all three phases.

When Skip has found the patient, `state__restart_phase` becomes `PHASE_FETCH` and `keep_restart_place` notes where he stands. When he has fetched the ranger it becomes `PHASE_ESCORT`, and the place is the station. After a lost life the mission goes on from there, with a full time bar.

The tables behind this are at the end of `game_flow.asm`: `data__mission_time_step_list`, `data__mission_enemy_limit_list`, `data__mission_pack_size_list`, `data__mission_spawn_delay_list` and `data__mission_enemy_mix_list`. They set the difficulty, together with the speeds in `const.asm`.

## Night

`flag__is_night` says whether the whole playfield is seen (`DAY`) or only a circle around Skip (`NIGHT`, `IN_MINE`). `flag__is_mission_at_night_list` chooses the mission; now it is the one with the crashed chopper.

Skip is always in the middle, so the circle never moves on the screen. `darken_hidden_screen` writes the dark and the two steps of the light's edge into each screen once. After that `draw_night_column` draws only the rows of a column that are lit: it jumps into the column code at the first one and puts an `RTS` behind the last. `check_dark` looks things up in the same tables. An enemy in the dark is drawn as `SPRITE_EYES`; the ranger, the patient and berries are not drawn at all.

## The mine

The patient of mission 7 is in the old mine. It has a map of its own, 45 by 33 tiles, which waits at `OTHER_MAP` behind the sprites. When Skip walks into the mouth, `exchange_maps` lets it change places with a part of the world, tile by tile, and changes them back when he comes out. So walking, scrolling and the way map need to know nothing about it. Its edge of rock is wider than the light reaches.

While Skip is below, a ranger who is not yet being led is put at the way out, unseen, and the arrow points there. With the ranger to lead, both have to be at the mouth. After the rescue everybody comes up, because the chopper cannot land in a mine.

## Who thinks what

An enemy moves every frame but thinks only every eighth, and never two in the same frame.

- **Dingoes** think together in `think_as_pack`. Each has a post around Skip, ahead of him when he moves. When all but one are at their posts, or when they lose patience, they howl and rush in from every side for 150 frames. From farther off they use the way map.
- **Snakes** wind along slowly and strike when Skip is near, then lie still for a while.
- **Spiders** sit, then scuttle, three times out of four toward him.
- **Poachers** walk into range, line up, stand still and fire.
- **The poachers' chopper** sways from side to side above Skip and shoots down.

An enemy that has bitten backs off for a second, so that one bite does not turn into three.

## The way map

The ranger must never get lost, so he does not guess. `way.asm` spreads out from Skip's tile and notes on every tile it reaches which way leads back. Walking home is then just following arrows. The ranger looks two arrows ahead and cuts corners that are free. The dingoes read the same map.

He only walks while he is shown on the screen. When Skip gets out of his sight he stops, the message says so, and the sign becomes an arrow that points back to him. When a corner holds him for `RANGER_BLOCKED_FRAMES` frames, he is moved toward the middle of his tile until he is free.

## Music

`sound.asm` plays all three tunes. They are written as text (`G4/4 E4/4`) and `song_compiler.asm` turns them into bytes while the program is assembled. While Skip is alone, `flag__is_music_quiet` makes every note decay fast to a low level; when the ranger comes along, the tune comes up to full strength. Sound effects take the third voice, the drums, for as long as they last, and at full volume. A lost life has a short tune of its own, the title's melody sinking into minor, on the same instruments.
