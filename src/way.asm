#importonce
.filenamespace way
//----------------------------------------------------------------------------------------------------------------------
// The way to Skip on foot
// A map of arrows, 32 by 32 tiles, that says for every tile near Skip which way leads to him.
//----------------------------------------------------------------------------------------------------------------------

// Forgets both maps.
reset_way_maps:
    lda #0
    sta flag__is_way_map_growing
    sta state__finished_way_map
    sta data__way_round
    ldx #0
!loop:
    sta data__way_maps,x
    sta data__way_maps+$100,x
    sta data__way_maps+$200,x
    sta data__way_maps+$300,x
    sta data__way_maps+$400,x
    sta data__way_maps+$500,x
    sta data__way_maps+$600,x
    sta data__way_maps+$700,x
    inx
    bne !loop-
    rts

// Goes on with the map until the frame ends.
work_on_way_map:
    lda SCROLY
    bmi !skip+
    lda RASTER
    cmp #236
    bcc !skip+
    cmp #250
    bcs !skip+
    rts
!skip:
    lda flag__is_way_map_growing
    bne !skip+
    jsr start_way_map
    jmp work_on_way_map
!skip:
    jsr spread_way
    jmp work_on_way_map

//----------------------------------------------------------------------------------------------------------------------
// Begins a new map at Skip's tile.
// Notes:
// - The map is made by spreading outward from Skip, a tile at a time in what is left of each frame. While a new one
//   grows, everybody walks by the last finished one.
// - A tile's place in the map is its position modulo 32, so nothing has to be moved when Skip does.
// - The old arrows need not be wiped: every arrow carries the number of its round in the upper five bits, and one from
//   another round counts as empty.
//----------------------------------------------------------------------------------------------------------------------
start_way_map:
    lda state__finished_way_map         // the map not in use
    eor #1
    and #1
    tax
    lda data__way_map_page_list,x
    sta data__way_map_page
    lda data__way_round
    clc
    adc #ARROW_BITS+1
    bne !skip+
    lda #ARROW_BITS+1                   // round 0 would match empty tiles
!skip:
    sta data__way_round
    ldx #ENTITY_RANGER
    jsr get_entity_tile
    lda data__tile_x
    sta data__ranger_tile_x
    lda data__tile_y
    sta data__ranger_tile_y
    ldx #ENTITY_SKIP
    jsr get_entity_tile
    ldx #WAY_REACH_HUNT                 // without the ranger only the dingoes need it, and only close by
    lda game_flow.state__phase
    cmp #PHASE_ESCORT
    bne !skip+
    ldx #WAY_REACH_ESCORT
!skip:
    stx temp__1
    lda data__tile_x
    sta data__way_queue_x_list
    sec
    sbc temp__1
    sta data__way_min_x
    lda data__tile_x
    clc
    adc temp__1
    sta data__way_max_x
    lda data__tile_y
    sta data__way_queue_y_list
    sec
    sbc temp__1
    sta data__way_min_y
    lda data__tile_y
    clc
    adc temp__1
    sta data__way_max_y
    lda #0
    sta idx__way_queue_head
    lda #1
    sta idx__way_queue_tail
    sta flag__is_way_map_growing
    lda data__tile_y
    jsr get_way_row
    lda data__tile_x
    and #31
    ora data__way_row_offset
    tay
    lda data__way_round
    ora #ARROW_HERE
    sta (ptr__way_row),y
    rts

//----------------------------------------------------------------------------------------------------------------------
// Finds a tile row in the map being made.
// Requires:
// - A: tile row
// Preserves:
// - X
// Mutates:
// - ptr__way_row: its page
// - data__way_row_offset: where it starts in the page
//----------------------------------------------------------------------------------------------------------------------
get_way_row:
    and #31
    tay
    lda data__way_row_page_list,y
    clc
    adc data__way_map_page
    sta ptr__way_row+1
    lda data__way_row_offset_list,y
    sta data__way_row_offset
    rts

// Page and offset of each row in a way map.
data__way_row_page_list:
    .fill 32, i >> 3
data__way_row_offset_list:
    .fill 32, <[i*32]

//----------------------------------------------------------------------------------------------------------------------
// Takes the next reached tile and hands the way on to its four neighbors.
// Notes:
// - At the ranger's tile the map is finished while he is led: nobody farther away needs it.
//----------------------------------------------------------------------------------------------------------------------
spread_way:
    ldx idx__way_queue_head
    cpx idx__way_queue_tail
    bne !skip+
    jmp finish_way_map
!skip:
    inc idx__way_queue_head
    lda data__way_queue_y_list,x
    sta data__spread_y
    lda data__way_queue_x_list,x
    sta data__spread_x
    cmp data__ranger_tile_x             // the ranger's tile: nobody farther away matters now
    bne !next+
    lda game_flow.state__phase
    cmp #PHASE_ESCORT
    bne !next+
    lda data__spread_y
    cmp data__ranger_tile_y
    bne !skip+
    jmp finish_way_map
!skip:
!next:
    lda data__spread_y
    jsr get_way_row
    lda data__spread_y
    clc
    adc #>MAP
    sta ptr__map_row+1
    ldx data__spread_x
    cpx data__way_max_x
    beq !skip+
    inx
    spread_to_tile(ARROW_LEFT)
!skip:
    ldx data__spread_x
    cpx data__way_min_x
    beq !skip+
    dex
    spread_to_tile(ARROW_RIGHT)
!skip:
    ldy data__spread_y
    cpy data__way_max_y
    beq !skip+
    iny
    sty data__spread_y
    tya
    jsr get_way_row
    inc ptr__map_row+1
    ldx data__spread_x
    spread_to_tile(ARROW_UP)
    dec data__spread_y
    dec ptr__map_row+1
!skip:
    ldy data__spread_y
    cpy data__way_min_y
    beq !return+
    dey
    sty data__spread_y
    tya
    jsr get_way_row
    dec ptr__map_row+1
    ldx data__spread_x
    spread_to_tile(ARROW_DOWN)
!return:
    rts

// Makes the map that was just made the one to walk by.
finish_way_map:
    lda #0
    sta flag__is_way_map_growing
    lda state__finished_way_map
    eor #1
    ora #2
    sta state__finished_way_map
    lda data__way_round
    sta data__finished_way_round
    rts

//----------------------------------------------------------------------------------------------------------------------
// Gives a neighbor tile its arrow when it can be walked on and has none yet, and puts it in the queue.
// Requires:
// - arrow: the arrow that leads back
// - X: tile column
// - ptr__way_row, ptr__map_row, data__spread_y: tile row
//----------------------------------------------------------------------------------------------------------------------
.macro spread_to_tile(arrow) {
    txa
    and #31
    ora data__way_row_offset
    tay
    lda (ptr__way_row),y
    and #WAY_ROUND_BITS
    cmp data__way_round
    beq !skip+                          // has been reached before
    sty temp__way_place
    txa
    asl
    tay
    lda (ptr__map_row),y
    tay
    lda data__tile_nature_list,y
    and #TILE_FREE+TILE_GRASS+TILE_LOG
    beq !skip+
    ldy temp__way_place
    lda data__way_round
    ora #arrow
    sta (ptr__way_row),y
    ldy idx__way_queue_tail
    txa
    sta data__way_queue_x_list,y
    lda data__spread_y
    sta data__way_queue_y_list,y
    inc idx__way_queue_tail
!skip:
}

//----------------------------------------------------------------------------------------------------------------------
// Works out the tile an entity stands on.
// Requires:
// - X: entity
// Preserves:
// - X
// - Y
// Mutates:
// - data__tile_x
// - data__tile_y
//----------------------------------------------------------------------------------------------------------------------
get_entity_tile:
    lda data__entity_x_hi_list,x
    sta data__tile_x
    lda data__entity_x_lo_list,x
    lsr
    lsr
    lsr
    lsr
    sta data__tile_y
    lda data__tile_x
    asl
    asl
    asl
    asl
    ora data__tile_y
    sta data__tile_x
    lda data__entity_y_hi_list,x
    asl
    asl
    asl
    asl
    sta data__tile_y
    lda data__entity_y_lo_list,x
    lsr
    lsr
    lsr
    lsr
    ora data__tile_y
    sta data__tile_y
    rts

//----------------------------------------------------------------------------------------------------------------------
// Reads the arrow of a tile from the finished map.
// Requires:
// - data__tile_x, data__tile_y: the tile
// Preserves:
// - X
// Mutates:
// - A: the arrow, 0 without one
//----------------------------------------------------------------------------------------------------------------------
get_arrow:
    lda state__finished_way_map
    beq return_from_get_arrow
    lda state__finished_way_map
    and #1
    tay
    lda data__way_map_page_list,y
    sta temp__arrow_page
    lda data__tile_y
    and #31
    lsr
    lsr
    lsr
    clc
    adc temp__arrow_page
    sta ptr__work_1+1
    lda data__tile_y
    asl
    asl
    asl
    asl
    asl
    sta ptr__work_1
    lda data__tile_x
    and #31
    ora ptr__work_1
    tay
    lda #0
    sta ptr__work_1
    lda (ptr__work_1),y
    tay
    and #WAY_ROUND_BITS
    cmp data__finished_way_round
    bne return_no_arrow
    tya
    and #ARROW_BITS
    rts
return_no_arrow:
    lda #0
return_from_get_arrow:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Finds out which way an entity has to walk to reach the target.
// Requires:
// - X: entity
// Preserves:
// - X
// Mutates:
// - data__direction_x, data__direction_y: the way
// - C: clear when there is none
// Notes:
// - It looks two arrows ahead, and cuts the corner when the tile across it is free.
//----------------------------------------------------------------------------------------------------------------------
aim_along_way:
    jsr movement.look_at_target
    lda data__distance_x                // too far for the map
    cmp #WAY_REACH_ESCORT*16
    bcc !skip+
    jmp return_no_way
!skip:
    lda data__distance_y
    cmp #WAY_REACH_ESCORT*16
    bcc !skip+
    jmp return_no_way
!skip:
    jsr get_entity_tile
    jsr get_arrow
    cmp #0
    bne !skip+
    jmp return_no_way
!skip:
    cmp #ARROW_HERE
    bne !skip+
    jmp return_way
!skip:
    sta temp__first_arrow
    lda data__tile_x
    sta temp__start_tile_x
    lda data__tile_y
    sta temp__start_tile_y
    ldy temp__first_arrow
    jsr follow_arrow
    jsr get_arrow
    cmp #0
    beq aim_at_tile
    cmp #ARROW_HERE
    beq aim_at_tile
    cmp temp__first_arrow
    beq aim_at_tile
    // a corner: is the fourth tile of the square free as well?
    sta temp__second_arrow
    lda data__tile_x
    pha
    lda data__tile_y
    pha
    lda temp__start_tile_x
    sta data__tile_x
    lda temp__start_tile_y
    sta data__tile_y
    ldy temp__second_arrow
    jsr follow_arrow
    jsr get_arrow
    cmp #0
    beq keep_corner
    ldy temp__first_arrow
    jsr follow_arrow
    pla
    pla
    jmp aim_at_tile
keep_corner:
    pla
    sta data__tile_y
    pla
    sta data__tile_x
aim_at_tile:
    lda data__tile_x                    // the middle of that tile is the next target
    lsr
    lsr
    lsr
    lsr
    sta data__target_x_hi
    lda data__tile_x
    asl
    asl
    asl
    asl
    ora #8
    sta data__target_x_lo
    lda data__tile_y
    lsr
    lsr
    lsr
    lsr
    sta data__target_y_hi
    lda data__tile_y
    asl
    asl
    asl
    asl
    ora #10
    sta data__target_y_lo
    jsr movement.look_at_target
return_way:
    sec
    rts
return_no_way:
    clc
    rts

//----------------------------------------------------------------------------------------------------------------------
// Goes one tile on.
// Requires:
// - Y: arrow
// Preserves:
// - X
// - Y
// Mutates:
// - data__tile_x
// - data__tile_y
//----------------------------------------------------------------------------------------------------------------------
follow_arrow:
    lda data__tile_x                    // one tile in direction Y
    clc
    adc data__arrow_x_list-1,y
    sta data__tile_x
    lda data__tile_y
    clc
    adc data__arrow_y_list-1,y
    sta data__tile_y
    rts

// Step of each arrow.
data__arrow_x_list:
    .byte $FF, 1, 0, 0
data__arrow_y_list:
    .byte 0, 0, $FF, 1

// Pages of the two maps.
data__way_map_page_list:
    .byte >data__way_maps, >[data__way_maps+$400]

// Not zero while a map is being made.
flag__is_way_map_growing:
    .byte 0

// Bit 0: which map is finished. 0 when there is none yet.
state__finished_way_map:
    .byte 0

// Number of the round of the map being made, in the upper five bits, and of the finished one.
data__way_round:
    .byte 0
data__finished_way_round:
    .byte 0

// Page of the map being made.
data__way_map_page:
    .byte 0

// Offset of the tile row in its page.
data__way_row_offset:
    .byte 0

// Next tile to take from the queue, and the next free place in it.
idx__way_queue_head:
    .byte 0
idx__way_queue_tail:
    .byte 0

// Edges of the map being made, in tiles.
data__way_min_x:
    .byte 0
data__way_max_x:
    .byte 0
data__way_min_y:
    .byte 0
data__way_max_y:
    .byte 0

// Tile of the ranger when the map was begun.
data__ranger_tile_x:
    .byte 0
data__ranger_tile_y:
    .byte 0

// Place of the neighbor in its page.
temp__way_place:
    .byte 0

// Tile the way is being handed on from.
data__spread_x:
    .byte 0
data__spread_y:
    .byte 0

// Tile for get_entity_tile, get_arrow and follow_arrow.
data__tile_x:
    .byte 0
data__tile_y:
    .byte 0

// Page of the finished map.
temp__arrow_page:
    .byte 0

// Tile the entity stands on.
temp__start_tile_x:
    .byte 0
temp__start_tile_y:
    .byte 0

// The next two arrows on the way.
temp__first_arrow:
    .byte 0
temp__second_arrow:
    .byte 0
