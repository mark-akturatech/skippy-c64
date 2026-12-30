#importonce
// Graphics and the map

.var gapStart = *
    .align $100
    .print "unused before the tiles: " + (* - gapStart)

//----------------------------------------------------------------------------------------------------------------------
// The tiles: a table of 256 characters for each corner. A tile is two by two characters.
// The column code of the module scroll reads them, and the pages have to follow one another in this order.
//----------------------------------------------------------------------------------------------------------------------
data__tile_top_left_char_list:
    .import binary "../assets/tiles.bin"
.label data__tile_top_right_char_list = data__tile_top_left_char_list + $100
.label data__tile_bottom_left_char_list = data__tile_top_left_char_list + $200
.label data__tile_bottom_right_char_list = data__tile_top_left_char_list + $300

// What each of the 256 tiles is like, as a TILE_ bit.
data__tile_nature_list:
    .import binary "../assets/tile-natures.bin"

// Color of each of the 256 bush characters.
data__char_color_list:
    .import binary "../assets/charset-bush-colors.bin"

//----------------------------------------------------------------------------------------------------------------------
// The stretches of the map that are not green, for find_row_colors: up to four in each of the 64 tile rows. First the
// map column where each begins, 64 bytes for the first of a row, 64 for the second and so on, then in the same order
// the column where it ends.
//----------------------------------------------------------------------------------------------------------------------
data__map_color_run_list:
    .import binary "../assets/map-color-runs.bin"

    .align $100

    .print "program ends at $" + toHexString(*) + ", free before the way maps: " + (WAY_MAPS - *)
    .errorif * > WAY_MAPS, "program runs into the way maps by " + (* - WAY_MAPS)

//----------------------------------------------------------------------------------------------------------------------
// Start-up lies where the way maps and their queue will be: it runs once, before the first of them is made.
//----------------------------------------------------------------------------------------------------------------------
    * = WAY_MAPS "Start-up"
#import "startup.asm"
#import "../assets/charset-parts.asm"
    .errorif * > MAP, "start-up runs into the map by " + (* - MAP)

//----------------------------------------------------------------------------------------------------------------------
// What follows is loaded where the unpacked map will be. prepare_memory takes the graphics to their places under the
// VIC, then spreads the map from one byte to a tile to two, from the last row to the first.
//----------------------------------------------------------------------------------------------------------------------
    * = MAP "Map, packed"
    .import binary "../assets/map.bin"

    * = * "Graphics on their way to the VIC"
// 224 characters of the bush; prepare_memory writes the letters of the speech bubbles over the first 40.
data__bush_charset:
    .import binary "../assets/charset-bush.bin"

// Characters of the title's picture.
data__title_charset:
    .import binary "../assets/charset-title.bin"

#import "../assets/sprites.asm"
#import "../assets/sprites-title.asm"

// The map of the mine: CAVE_ROWS rows of CAVE_COLUMNS tiles.
data__mine_map:
    .import binary "../assets/map-mine.bin"
    .errorif * > CHARSET_TEXT, "the program file runs into the chips"
    .errorif OTHER_MAP < SPRITE_PICTURES + (SPRITE_LETTERS + 5)*64, "the map of the mine lies on the sprites"
    .errorif OTHER_MAP + CAVE_COLUMNS*CAVE_ROWS > SPRITE_PICTURES + SPRITE_EMU_0*64, "the emus lie on the map of the mine"
