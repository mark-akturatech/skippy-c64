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
    .import binary "../assets/tiles.bin", 0, TILE_COUNT
.label data__tile_top_right_char_list = data__tile_top_left_char_list + $100
.label data__tile_bottom_left_char_list = data__tile_top_left_char_list + $200
.label data__tile_bottom_right_char_list = data__tile_top_left_char_list + $300

// There are fewer tiles than a page has places. What fills the gaps belongs to other modules.
.namespace sound {
// Frequencies of the notes, low bytes.
data__frequency_lo_list:
    frequency_lo_table()
}
    .errorif * > data__tile_top_right_char_list, "gap 1 is too small"
    * = data__tile_top_right_char_list "Tiles, top right"
    .import binary "../assets/tiles.bin", $100, TILE_COUNT
.namespace sound {
// Frequencies of the notes, high bytes.
data__frequency_hi_list:
    frequency_hi_table()
}
    .errorif * > data__tile_bottom_left_char_list, "gap 2 is too small"
    * = data__tile_bottom_left_char_list "Tiles, bottom left"
    .import binary "../assets/tiles.bin", $200, TILE_COUNT
.namespace game_flow {
// Which enemies come in a mission: a row for each, of which a random entry is taken.
data__mission_enemy_mix_list:
    .byte KIND_SNAKE, KIND_SNAKE, KIND_SPIDER, KIND_DINGO, KIND_SNAKE, KIND_SPIDER, KIND_SNAKE, KIND_DINGO
    .byte KIND_SPIDER, KIND_SPIDER, KIND_DINGO, KIND_SPIDER, KIND_SNAKE, KIND_SPIDER, KIND_DINGO, KIND_SPIDER
    .byte KIND_SNAKE, KIND_SNAKE, KIND_DINGO, KIND_POACHER, KIND_SNAKE, KIND_SPIDER, KIND_SNAKE, KIND_DINGO
    .byte KIND_DINGO, KIND_POACHER, KIND_DINGO, KIND_SNAKE, KIND_POACHER, KIND_SPIDER, KIND_DINGO, KIND_SNAKE
    .byte KIND_DINGO, KIND_DINGO, KIND_DINGO, KIND_DINGO, KIND_POACHER, KIND_SNAKE, KIND_DINGO, KIND_SPIDER
    .byte KIND_SPIDER, KIND_SNAKE, KIND_DINGO, KIND_POACHER, KIND_SPIDER, KIND_CHOPPER, KIND_DINGO, KIND_POACHER
    .byte KIND_POACHER, KIND_DINGO, KIND_CHOPPER, KIND_SPIDER, KIND_POACHER, KIND_SNAKE, KIND_DINGO, KIND_POACHER
    .byte KIND_POACHER, KIND_POACHER, KIND_CHOPPER, KIND_DINGO, KIND_POACHER, KIND_DINGO, KIND_POACHER, KIND_CHOPPER
}
    .errorif * > data__tile_bottom_right_char_list, "gap 3 is too small"
    * = data__tile_bottom_right_char_list "Tiles, bottom right"
    .import binary "../assets/tiles.bin", $300, TILE_COUNT
.namespace title {
// Hop of the letters.
data__letter_height_list:
    .fill 64, round(92 - 32*abs(sin(i*PI/32)))
// Skip's hop.
data__title_skip_height_list:
    .fill 32, round(132 - 30*max(0, sin((i-4)*PI/26)))
}
    .errorif * > data__tile_nature_list, "gap 4 is too small"

    * = data__tile_top_left_char_list + $400 "Tile natures"
// What each tile is like, as a TILE_ bit.
data__tile_nature_list:
    .import binary "../assets/tile-natures.bin", 0, TILE_COUNT
.namespace title {
// Hop of the small letters.
data__dance_height_list:
    .fill 64, round(8 - 8*abs(sin(i*PI/32)))
}
    .errorif * > data__char_color_list, "gap 5 is too small"

    * = data__tile_nature_list + $100 "Colors of the bush characters"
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
    .errorif OTHER_MAP + CAVE_COLUMNS*CAVE_ROWS > $FD30, "the KERNAL writes to $FD30-$FD4F when the records are saved"
