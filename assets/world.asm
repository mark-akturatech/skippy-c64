#importonce
// Places in the world, in pixels, and the characters with moving water
// Written by tools/gfx_world.py
.const DOOR_X = 1032
.const DOOR_Y = 494
.var waterChars = List().add(228,231,252)
.const WELL1_X = 776
.const WELL1_Y = 244
.const SONNY_X = 936
.const SONNY_Y = 878
.const CLANCY_X = 1736
.const CLANCY_Y = 302
.const JERRY_X = 360
.const JERRY_Y = 238
.const MARK_X = 1800
.const MARK_Y = 846
.const WELL2_X = 216
.const WELL2_Y = 836
.const MINE_X = 1304
.const MINE_Y = 174
.const MATT_X = 1800
.const MATT_Y = 590
// Where the joey of each mission is, in tiles
.var joeyX = List().add(73, 45, 59, 101, 49, 53, 60, 84)
.var joeyY = List().add(23, 24, 45, 8, 34, 55, 27, 32)
// An open field for the rodeo
.const RODEO_X = 936
.const RODEO_Y = 746
// Numbers of the tile with gum leaves and of the one that is left when they are eaten
.const LEAF_TILE = 17
.const EATEN_TILE = 156
.const TILE_COUNT = 157
// The mine: where its part of the map goes, in tiles, its size, its way out and who waits at its end
.const CAVE_X = 40
.const CAVE_Y = 14
.const CAVE_COLUMNS = 45
.const CAVE_ROWS = 32
.const CAVE_DOOR_X = 1000
.const CAVE_DOOR_Y = 318
.const CAVE_END_X = 744
.const CAVE_END_Y = 334
