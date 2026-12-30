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

While the ranger is being led, up to one more enemy may be about at once, they come more often, after five eighths of the time, and every third one hunts the ranger. Each life lost in a mission takes one enemy away, down to `ENEMIES_MIN`. The time bar has 80 steps and runs through all three phases.

When Skip has found the patient, `state__restart_phase` becomes `PHASE_FETCH` and `keep_restart_place` notes where he stands. When he has fetched the ranger it becomes `PHASE_ESCORT`, and the place is the station. After a lost life the mission goes on from there, with a full time bar.

The tables behind this are at the end of `game_flow.asm`: `data__mission_time_step_list`, `data__mission_enemy_limit_list`, `data__escort_enemy_limit_list`, `data__mission_pack_size_list`, and `data__mission_spawn_delay_list`. They set the difficulty, together with the speeds in `const.asm`. `data__mission_enemy_mix_list` is in `resources.asm`, in a gap of the tile tables.

## Hopping

`idx__hop` steps through `data__hop_height_list`. The first part is the big hop, and `SHORT_HOP` is where the bounce begins, so coming down on a head only sets the index back. Holding FIRE sets it back to 1, for a high bounce. `cnt__chain` counts heads until Skip lands anywhere else, and `data__chain_award_list` says what each is worth.

`watch_button` runs in the air. FIRE below `PERFECT_HEIGHT` on the way down sets `flag__is_hop_wanted`, and the landing turns that into a perfect hop. Higher up it sets `flag__is_hop_spoiled`. FIRE within `REST_FRAMES` after the landing counts as perfect too.

## Dusk, night and dawn

`flag__is_mission_at_night_list` says which missions are at night: 3, 4, 7 and 8. `data__outside_light` is a step from `LIGHT_NIGHT` to `LIGHT_DAY`, and `run_daylight` moves it one step toward `data__light_goal` every `LIGHT_STEP_FRAMES` frames. The whole change takes a little more than 14 seconds.

Skip is always in the middle, so the circle never moves on the screen. `build_circles` works out for every column which rows are lit. `draw_night_column` draws only those: it jumps into the column code at the first one and puts an `RTS` behind the last. `start_edge` and `finish_edge` draw the ragged edge, once for each screen and step. `check_dark` looks things up in the same tables. An enemy in the dark is drawn as `SPRITE_EYES`; the ranger, the patient and berries are not drawn at all.

A new step makes both screens out of date. If the hidden one was half drawn, `set_light` has it begin again.

## Leaves, the boomerang and the joey

A leaf is a tile, `LEAF_TILE`, and `EATEN_TILE` takes its place. `grow_leaves` puts them back for each leg of a mission, one map row per frame. Ten leaves make a boomerang: `cnt__boomerang_hits` counts what it can still knock out, `BOOMERANG_HITS` for each and never more than `BOOMERANG_HITS_MAX`.

`state__joey` is `JOEY_IS_LOST`, `JOEY_IS_RIDING` or `JOEY_IS_HOME`. When Skip is hurt, `drop_joey` leaves it where he is, and it is shy for `JOEY_SHY_FRAMES` frames before it can be picked up again.

## Emus

The stampede is in `run_stampede`. `STAMPEDE_WAIT` frames after the patient has been found it looks for a row without trees and water, clears the other animals away, and shakes the ground for `STAMPEDE_WARNING` frames. Then `STAMPEDE_EMUS` emus come `STAMPEDE_SPACING` frames apart, a little less than a bounce lasts.

The rodeo in `rodeo.asm` uses the same emus, but nothing else: it has a small loop of its own, in a field of the same map. After every eighth emu the side changes. Some gaps are longer and need the high bounce. An emu that runs into Skip, or the river, ends the round.

## Stars and records

`card.asm` shows the card after a rescue. A mission has three stars, `STAR_` bits in `data__star_list`: the patient, the joey, and at least `STAR_STEPS` steps left on the time bar without a lost life. A mission keeps its stars, so it can be played again for the missing ones.

`records.asm` saves the stars, the last mission reached and the best score as `SKIP.REC`, while the card is shown or at the end of a game, and only when something is new. The KERNAL is switched in for this and needs pages 2 and 3, so the circle of light is worked out again afterwards. When saving fails the game goes on, and tries again the next time. Only the drive the game came from is used, as the KERNAL noted it in `FA`. When it came from elsewhere, `load_records` writes an `RTS` over the start of `save_records`, because a drive that is still starting up can hold the KERNAL up for ever.

## The mine

The patient of mission 7 is in the old mine. It has a map of its own, 45 by 32 tiles, which waits at `OTHER_MAP` behind the sprites. When Skip walks into the mouth, `exchange_maps` lets it change places with a part of the world, tile by tile, and changes them back when he comes out. So walking, scrolling and the way map need to know nothing about it. Its edge of rock is wider than the light reaches.

While Skip is below, a ranger who is not yet being led is put at the way out, unseen, and the arrow points there. With the ranger to lead, both have to be at the mouth. The ranger is only met at his station, never at the way out. After the rescue everybody comes up, because the chopper cannot land in a mine.

## Who thinks what

An enemy moves every frame but thinks only every eighth, and never two in the same frame.

- **Dingoes** think together in `think_as_pack`. Each has a post around Skip, ahead of him when he moves. When all but one are at their posts, or when they lose patience, they howl and rush in from every side for 150 frames. From farther off they use the way map.
- **Snakes** wind along slowly and strike when Skip is near, then lie still for a while.
- **Spiders** sit, then scuttle, three times out of four toward him.
- **Poachers** walk into range, line up, stand still and fire.
- **Emus** just run on, see above.
- **The poachers' chopper** sways from side to side above Skip and shoots down.

An enemy that has bitten backs off for a second, so that one bite does not turn into three.

## The way map

The ranger must never get lost, so he does not guess. `way.asm` spreads out from Skip's tile and notes on every tile it reaches which way leads back. Walking home is then just following arrows. The ranger looks two arrows ahead and cuts corners that are free. The dingoes read the same map.

He only walks while he is shown on the screen. When Skip gets out of his sight he stops, the message says so, and the sign becomes an arrow that points back to him. When a corner holds him for `RANGER_BLOCKED_FRAMES` frames, he is moved toward the middle of his tile until he is free.

## Music

`sound.asm` plays all three tunes. They are written as text (`G4/4 E4/4`) and `song_compiler.asm` turns them into bytes while the program is assembled. While Skip is alone, `flag__is_music_quiet` makes every note decay fast to a low level; when the ranger comes along, the tune comes up to full strength. Sound effects take the third voice, the drums, for as long as they last, and at full volume. A lost life has a short tune of its own, the title's melody sinking into minor, on the same instruments.
