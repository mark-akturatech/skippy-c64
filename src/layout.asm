#importonce
// Where each piece lies in memory
//
// $0010-$0053  zero-page variables
// $00F7-$00FE  zero-page variables of the music
// $0200-$03FF  the ROM's letters for the title's dancing words; in the game the circle of light; the KERNAL's own
//              variables while the records are loaded or saved
// $0400-$07FF  entities, slots and the two sprite lists
// $0801-$75FF  the program and its tables
// $7600-$7FFF  the two way maps and the queue they are made with. In the program file the start-up code lies here
// $8000-$BFFF  the map: 64 rows of 256 columns, two columns to a tile. In the program file the packed map lies here,
//              one byte to a tile, and behind it the graphics on their way to the VIC
//              On loading the last of them and the map of the mine reach into the two screens
// $C000-$F77F  what the VIC sees: two screens, three character sets and the sprite pictures. More sprites lie in the
//              gaps: from $D4C0 and at $DE00
// $F780-$FD1F  the map of the mine, one byte to a tile. The KERNAL writes to $FD30-$FD4F when the records are saved
// $FD80-$FFBF  the last sprite pictures

.const VARIABLES = $0400
.const SPRITE_LISTS = $0600
.const WAY_MAPS = $7600                // two maps of 32 rows of 32 tiles
.const WAY_QUEUES = WAY_MAPS + $800    // two rings of 256 tiles: columns and rows
.const MAP = $8000
.const VIC_BANK = $C000
.const SCREEN_A = VIC_BANK
.const SCREEN_B = $C400
.const CHARSET_BUSH = $C800
.const CHARSET_TEXT = $D000             // under the chips: written with them switched off
.const CHARSET_TITLE = $D800            // the same
.const COLOR_MEMORY = $D800
.const CHARACTER_ROM = $D000
.const SPRITE_PICTURES = $E000
.const OTHER_MAP = $F780                // the map of the mine, or while Skip is there what it covers
