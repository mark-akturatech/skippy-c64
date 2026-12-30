# Skip! Bush Rescue: interesting things

## Fifteen things on six sprites

Skip has sprites 0 and 1 to himself: a black outline in single pixels over a body in multicolor. Everybody else shares the other six. `sort_sprites` keeps the slots in order of height from frame to frame, so there is little left to sort, and `reuse_sprites` hands each sprite on as soon as it is 22 lines below its top.

## A map without erasing

The way map has 1,024 tiles and is made again all the time. Wiping it would cost more than filling it. So every arrow carries the number of its round in its upper five bits, and an arrow from another round counts as empty.

A tile's place in the map is its position modulo 32. When Skip moves, nothing has to be shifted.

## The arrows start from Skip

Looking for a way from the ranger to Skip would answer one question for one walker. Spreading out from Skip answers it for everybody at once: the ranger and all the dingoes read the same arrows.

## Half the pictures

Skip, the dingoes, the snakes, the ranger, the poachers and the chopper are stored facing left only. `prepare_memory` mirrors them at start-up: bit by bit for hi-res pictures, pair by pair for multicolor.

## Loaded on top of itself

The unpacked map fills 16 KB, and the file has no room for that. The packed map is loaded into the first half of its own final place, and the graphics into the rest. Start-up first moves the graphics away, then spreads the map from its last row to its first, so that it never overwrites what it still has to read.

## Bubbles made of holes

Speech bubbles use the font of the character ROM, turned inside out: the letters are holes in white. One color per character is enough, and the ground shows through the words.

## Water that costs nothing

Only three characters are moving water. Every eighth frame their bytes are turned by one pixel pair, and all rivers drift.

## A title without interrupts

The title screen counts lines by hand. Every second line it changes the sky and the color of all five letters. BUSH RESCUE below is not text: each letter is copied into its own two characters every frame, at the height of its hop.

## Stars by accident

On a C64C, light gray dots twinkle in the title's sky. Nobody drew them. The newer VIC shows one gray pixel when a color register is written while it is being displayed, and the sky changes in the middle of a line. The older VIC of the breadbox has no such dots.

## Walls are only looked up at the edge

Eight enemies looking up to four places each on the map, every frame, took a third of the frame. But most steps end in the tile the edge of the body was in before, and that one has let it in already. `move_entity` only looks when an edge enters another tile, which nearly halves the time.

Most enemies do not even get that far. `glide_entity` adds the speed, sees in two small tables that no edge has entered another tile, and is done, for about a third of the work. With the ranger being led and six or more enemies about, late frames went down to a third of what they were.

## A circle cut out of unrolled code

The night draws less than the day. The column code is one long run of nine bytes for each row, so starting in the middle is only a jump, and stopping early is one `RTS` written over an instruction and taken back afterwards.

## Dusk is a circle with sixteen sizes

Night is a circle of light, and day is one that reaches into the corners. So dusk is nothing but the circle closing in, a step every 48 frames, while the light green of the bush turns orange and then blue. `set_light` works out the edge of the new circle in pages 2 and 3, and each screen changes over the next time it is drawn in the hidden place.

## A press that comes too early

A button pressed a moment before Skip lands is what a player means by a perfect hop, so `watch_button` remembers it. But then hammering the button would always work. So a press higher up spoils the next landing.

## The KERNAL writes where it reads

To save the records the KERNAL comes back for a second. Its routine `RESTOR` copies the vectors from the ROM to page 3, and by an old quirk stores each byte in the place it came from too. Under the ROM that is RAM, at `$FD30`, and the last row of the mine lay there. The mine is one row lower than it could be for that reason.

## Start-up code that is gone

The start-up code and the character parts lie where the way map will be, so they cost no memory in the game. The RESTORE key once pointed at an `RTI` in there. Pressing it later would have run the way map as a program.

## A mine in the same place

There is no room for a second unpacked map. The mine and the piece of bush it covers change places, one byte against one byte, and whichever is not needed waits in the 2 KB behind the last sprite. In the program file the mine lies where the two screens will be.
