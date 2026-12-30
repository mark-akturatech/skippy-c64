#importonce
.filenamespace movement
//----------------------------------------------------------------------------------------------------------------------
// Moving over the map
// What a tile is like, moving an entity, looking for a target and going round obstacles.
//----------------------------------------------------------------------------------------------------------------------

//----------------------------------------------------------------------------------------------------------------------
// Looks up what lies at a place of the world.
// Requires:
// - data__probe_x_lo to data__probe_y_hi: the place in pixels
// Preserves:
// - X
// Mutates:
// - A: one of the TILE_ bits
// Notes:
// - A map row has a page of its own, with two columns to a tile.
//----------------------------------------------------------------------------------------------------------------------
get_tile_nature:
    lda data__probe_y_lo
    lsr
    lsr
    lsr
    lsr
    ldy data__probe_y_hi
    ora data__map_row_page_list,y
    sta ptr__map_tile+1                 // the map lies on a page of its own for every row
    lda data__probe_x_lo
    lsr
    lsr
    lsr
    ldy data__probe_x_hi
    ora data__map_col_bits_list,y
    tay
    lda (ptr__map_tile),y
    tay
    lda data__tile_nature_list,y
    rts

// High bits of a place, ready for the page and the column of its tile.
data__map_row_page_list:
    .fill 4, (>MAP) + i*16
data__map_col_bits_list:
    .fill 8, i<<5

//----------------------------------------------------------------------------------------------------------------------
// Looks up what an entity stands on.
// Requires:
// - X: entity
// Preserves:
// - X
// Mutates:
// - A: one of the TILE_ bits
//----------------------------------------------------------------------------------------------------------------------
get_tile_under:
    lda data__entity_x_lo_list,x
    sta data__probe_x_lo
    lda data__entity_x_hi_list,x
    sta data__probe_x_hi
    lda data__entity_y_lo_list,x
    sta data__probe_y_lo
    lda data__entity_y_hi_list,x
    sta data__probe_y_hi
    jmp get_tile_nature

//----------------------------------------------------------------------------------------------------------------------
// Moves an entity by its own speed when that takes it into no other tile.
// Requires:
// - X: entity
// Preserves:
// - X
// Mutates:
// - Z: set when it has not moved, and move_entity has to look at the map
// Notes:
// - This is what most steps are, and it costs a third of move_entity. A body that already lies over the edge of two
//   tiles may stay there, and one that comes to lie in a single tile leaves the other. No step is longer than 4 pixels.
//----------------------------------------------------------------------------------------------------------------------
glide_entity:
    clc
    lda data__entity_x_fraction_list,x
    adc data__entity_speed_x_lo_list,x
    sta temp__new_x_fraction
    lda data__entity_x_lo_list,x
    adc data__entity_speed_x_hi_list,x
    sta temp__new_x
    and #%0000_1111
    tay
    lda flag__is_over_edge_x_list,y
    beq !next+
    lda data__entity_x_lo_list,x
    and #%0000_1111
    tay
    lda flag__is_over_edge_x_list,y
    beq !return+                        // from one tile into the edge of the next
!next:
    clc
    lda data__entity_y_fraction_list,x
    adc data__entity_speed_y_lo_list,x
    sta temp__new_y_fraction
    lda data__entity_y_lo_list,x
    adc data__entity_speed_y_hi_list,x
    sta temp__new_y
    and #%0000_1111
    tay
    lda flag__is_over_edge_y_list,y
    beq !next+
    lda data__entity_y_lo_list,x
    and #%0000_1111
    tay
    lda flag__is_over_edge_y_list,y
    beq !return+                        // from one tile into the edge of the next
!next:
    lda temp__new_x_fraction
    sta data__entity_x_fraction_list,x
    lda temp__new_x
    ldy data__entity_speed_x_hi_list,x
    bmi !back+
    cmp data__entity_x_lo_list,x
    bcs !done+
    inc data__entity_x_hi_list,x
    bcc !done+
!back:
    cmp data__entity_x_lo_list,x
    bcc !done+
    beq !done+
    dec data__entity_x_hi_list,x
!done:
    sta data__entity_x_lo_list,x
    lda temp__new_y_fraction
    sta data__entity_y_fraction_list,x
    lda temp__new_y
    ldy data__entity_speed_y_hi_list,x
    bmi !back+
    cmp data__entity_y_lo_list,x
    bcs !done+
    inc data__entity_y_hi_list,x
    bcc !done+
!back:
    cmp data__entity_y_lo_list,x
    bcc !done+
    beq !done+
    dec data__entity_y_hi_list,x
!done:
    sta data__entity_y_lo_list,x
    lda #1
!return:
    rts

// For each pixel of a tile: 1 when a body there reaches into the tile beside it, or into the one above.
flag__is_over_edge_x_list:
    .fill 16, i < BODY_HALF_WIDTH || i > 15 - BODY_HALF_WIDTH ? 1 : 0
flag__is_over_edge_y_list:
    .fill 16, i < 5 ? 1 : 0

//----------------------------------------------------------------------------------------------------------------------
// Moves an entity by its speed.
// Requires:
// - X: entity
// - data__move_x_lo to data__move_y_hi: speed in 1/256 pixels
// - param__blocking_tiles: TILE_ bits it cannot enter
// Preserves:
// - X
// Mutates:
// - flag__was_stopped_x, flag__was_stopped_y: 1 when a tile stopped it
// Notes:
// - Each axis moves on its own, so things slide along what they meet.
// - The map is only looked up when an edge of the body enters another tile.
//----------------------------------------------------------------------------------------------------------------------
move_entity:
    lda #0
    sta flag__was_stopped_x
    sta flag__was_stopped_y
    lda data__move_x_lo
    ora data__move_x_hi
    bne !skip+
    jmp move_entity_y
!skip:
    ldy #0
    lda data__move_x_hi
    bpl !skip+
    dey
!skip:
    sty temp__2
    clc
    lda data__entity_x_fraction_list,x
    adc data__move_x_lo
    sta temp__new_fraction
    lda data__entity_x_lo_list,x
    adc data__move_x_hi
    sta temp__new_lo
    lda data__entity_x_hi_list,x
    adc temp__2
    sta temp__new_hi
    // Most steps end in the tile the leading edge is in already, and that one has let the entity in. Only Skip is
    // always checked: he may have come down half on a rock.
    cpx #ENTITY_SKIP
    beq !check+
    lda data__move_x_hi
    bmi !left+
    lda data__entity_x_lo_list,x
    clc
    adc #BODY_HALF_WIDTH
    sta temp__1
    lda temp__new_lo
    clc
    adc #BODY_HALF_WIDTH
    jmp !compare+
!left:
    lda data__entity_x_lo_list,x
    sec
    sbc #BODY_HALF_WIDTH
    sta temp__1
    lda temp__new_lo
    sec
    sbc #BODY_HALF_WIDTH
!compare:
    eor temp__1
    and #%1111_0000
    beq take_new_x
!check:
    ldy #BODY_HALF_WIDTH                // the leading edge, at the feet and a little above
    lda data__move_x_hi
    bpl !skip+
    ldy #256-BODY_HALF_WIDTH
!skip:
    jsr set_probe_x
    lda data__entity_y_lo_list,x
    sta data__probe_y_lo
    lda data__entity_y_hi_list,x
    sta data__probe_y_hi
    jsr get_tile_nature
    and param__blocking_tiles
    bne stop_x
    lda data__probe_y_lo                // still the same tile five pixels up?
    and #15
    cmp #5
    bcs take_new_x
    lda data__probe_y_lo
    sec
    sbc #5
    sta data__probe_y_lo
    bcs !skip+
    dec data__probe_y_hi
!skip:
    jsr get_tile_nature
    and param__blocking_tiles
    bne stop_x
take_new_x:
    lda temp__new_fraction
    sta data__entity_x_fraction_list,x
    lda temp__new_lo
    sta data__entity_x_lo_list,x
    lda temp__new_hi
    sta data__entity_x_hi_list,x
    jmp move_entity_y
stop_x:
    inc flag__was_stopped_x
move_entity_y:
    lda data__move_y_lo
    ora data__move_y_hi
    bne !skip+
    rts
!skip:
    ldy #0
    lda data__move_y_hi
    bpl !skip+
    dey
!skip:
    sty temp__2
    clc
    lda data__entity_y_fraction_list,x
    adc data__move_y_lo
    sta temp__new_fraction
    lda data__entity_y_lo_list,x
    adc data__move_y_hi
    sta temp__new_lo
    lda data__entity_y_hi_list,x
    adc temp__2
    sta temp__new_hi
    lda temp__new_lo
    sta data__probe_y_lo
    lda temp__new_hi
    sta data__probe_y_hi
    lda data__move_y_hi
    bpl !skip+
    lda data__probe_y_lo
    sec
    sbc #5
    sta data__probe_y_lo
    bcs !skip+
    dec data__probe_y_hi
!skip:
    cpx #ENTITY_SKIP
    beq !check+
    lda data__entity_y_lo_list,x
    ldy data__move_y_hi
    bpl !skip+
    sec
    sbc #5
!skip:
    eor data__probe_y_lo
    and #%1111_0000
    beq take_new_y                      // the same tile row as before
!check:
    lda data__entity_x_lo_list,x
    sec
    sbc #BODY_HALF_WIDTH
    sta data__probe_x_lo
    lda data__entity_x_hi_list,x
    sbc #0
    sta data__probe_x_hi
    jsr get_tile_nature
    and param__blocking_tiles
    bne stop_y
    lda data__probe_x_lo                // and the same tile at the right edge?
    and #15
    cmp #16-2*BODY_HALF_WIDTH
    bcc take_new_y
    lda data__probe_x_lo
    clc
    adc #2*BODY_HALF_WIDTH
    sta data__probe_x_lo
    bcc !skip+
    inc data__probe_x_hi
!skip:
    jsr get_tile_nature
    and param__blocking_tiles
    bne stop_y
take_new_y:
    lda temp__new_fraction
    sta data__entity_y_fraction_list,x
    lda temp__new_lo
    sta data__entity_y_lo_list,x
    lda temp__new_hi
    sta data__entity_y_hi_list,x
    rts
stop_y:
    inc flag__was_stopped_y
    rts

//----------------------------------------------------------------------------------------------------------------------
// Sets the probe beside the new place.
// Requires:
// - Y: distance in pixels, signed
// Mutates:
// - data__probe_x_lo, data__probe_x_hi
//----------------------------------------------------------------------------------------------------------------------
set_probe_x:
    lda #0
    sta temp__1
    tya
    bpl !skip+
    dec temp__1
!skip:
    clc
    adc temp__new_lo
    sta data__probe_x_lo
    lda temp__1
    adc temp__new_hi
    sta data__probe_x_hi
    rts

//----------------------------------------------------------------------------------------------------------------------
// Finds out where the target is, seen from an entity.
// Requires:
// - X: entity
// - data__target_x_lo to data__target_y_hi: the target
// Preserves:
// - X
// Mutates:
// - data__direction_x, data__direction_y: -1, 0 or 1; 0 when it is less than 3 pixels off
// - data__distance_x, data__distance_y: distance in pixels, 255 when it is farther
//----------------------------------------------------------------------------------------------------------------------
look_at_target:
    ldy #0
    lda data__target_x_lo
    sec
    sbc data__entity_x_lo_list,x
    sta data__distance_x
    lda data__target_x_hi
    sbc data__entity_x_hi_list,x
    beq target_right
    bpl target_far_right
    cmp #$FF
    bne target_far_left
    dey
    lda data__distance_x
    beq target_far_left
    eor #$FF
    clc
    adc #1
    sta data__distance_x
    jmp set_direction_x
target_far_left:
    ldy #$FF
    .byte $2C
target_far_right:
    ldy #1
    lda #255
    sta data__distance_x
    bne set_direction_x
target_right:
    iny
set_direction_x:
    lda data__distance_x
    cmp #3
    bcs !skip+
    ldy #0
!skip:
    sty data__direction_x
    ldy #0
    lda data__target_y_lo
    sec
    sbc data__entity_y_lo_list,x
    sta data__distance_y
    lda data__target_y_hi
    sbc data__entity_y_hi_list,x
    beq target_down
    bpl target_far_down
    cmp #$FF
    bne target_far_up
    dey
    lda data__distance_y
    beq target_far_up
    eor #$FF
    clc
    adc #1
    sta data__distance_y
    jmp set_direction_y
target_far_up:
    ldy #$FF
    .byte $2C
target_far_down:
    ldy #1
    lda #255
    sta data__distance_y
    bne set_direction_y
target_down:
    iny
set_direction_y:
    lda data__distance_y
    cmp #3
    bcs !skip+
    ldy #0
!skip:
    sty data__direction_y
    rts

//----------------------------------------------------------------------------------------------------------------------
// Sends an entity in a direction.
// Requires:
// - X: entity
// - data__direction_x, data__direction_y: the direction
// - data__speed_lo, data__speed_hi: speed in 1/256 pixels a frame
// Preserves:
// - X
// Notes:
// - On a diagonal each axis gets three quarters of the speed.
//----------------------------------------------------------------------------------------------------------------------
set_entity_speed:
    lda data__direction_x
    beq !skip+
    lda data__direction_y
    beq !skip+
    lda data__speed_hi
    sta temp__2
    lda data__speed_lo
    lsr temp__2
    ror
    lsr temp__2
    ror
    sta temp__1
    lda data__speed_lo
    sec
    sbc temp__1
    sta data__speed_lo
    lda data__speed_hi
    sbc temp__2
    sta data__speed_hi
!skip:
    ldy data__direction_x
    jsr get_signed_speed
    sta data__entity_speed_x_lo_list,x
    tya
    sta data__entity_speed_x_hi_list,x
    ldy data__direction_y
    jsr get_signed_speed
    sta data__entity_speed_y_lo_list,x
    tya
    sta data__entity_speed_y_hi_list,x
    rts

//----------------------------------------------------------------------------------------------------------------------
// Gives the speed a sign.
// Requires:
// - Y: -1, 0 or 1
// Mutates:
// - A: low byte
// - Y: high byte
//----------------------------------------------------------------------------------------------------------------------
get_signed_speed:
    tya
    beq return_no_speed
    bmi !skip+
    ldy data__speed_hi
    lda data__speed_lo
    rts
!skip:
    lda #0
    sec
    sbc data__speed_lo
    pha
    lda #0
    sbc data__speed_hi
    tay
    pla
    rts
return_no_speed:
    ldy #0
    rts

//----------------------------------------------------------------------------------------------------------------------
// Hands an entity's own speed to move_entity.
// Requires:
// - X: entity
// Preserves:
// - X
// - Y
//----------------------------------------------------------------------------------------------------------------------
take_entity_speed:
    lda data__entity_speed_x_lo_list,x
    sta data__move_x_lo
    lda data__entity_speed_x_hi_list,x
    sta data__move_x_hi
    lda data__entity_speed_y_lo_list,x
    sta data__move_y_lo
    lda data__entity_speed_y_hi_list,x
    sta data__move_y_hi
    rts

//----------------------------------------------------------------------------------------------------------------------
// Sends a stopped entity along the obstacle for a while.
// Requires:
// - X: entity
// - flag__was_stopped_x: which axis was stopped
// Notes:
// - It takes the side its target is on. When the target is straight ahead it takes the other side than last time.
//----------------------------------------------------------------------------------------------------------------------
go_round:
    lda #20
    sta cnt__entity_detour_list,x
    lda flag__entity_detour_side_list,x
    eor #1
    sta flag__entity_detour_side_list,x
    lda flag__was_stopped_x
    beq go_round_sideways
    lda #0
    sta data__direction_x
    lda data__direction_y
    bne !skip+
    ldy flag__entity_detour_side_list,x
    lda data__side_list,y
    sta data__direction_y
!skip:
    jmp set_entity_speed
go_round_sideways:
    lda #0
    sta data__direction_y
    lda data__direction_x
    bne !skip+
    ldy flag__entity_detour_side_list,x
    lda data__side_list,y
    sta data__direction_x
!skip:
    jmp set_entity_speed

// The two ways round something.
data__side_list:
    .byte 1, $FF

//----------------------------------------------------------------------------------------------------------------------
// A 16-bit shift register with feedback.
// Preserves:
// - X
// - Y
// Mutates:
// - A: random byte
//----------------------------------------------------------------------------------------------------------------------
get_random:
    lda data__random_lo                 // 16-bit shift register
    asl
    rol data__random_hi
    bcc !skip+
    eor #$2D
!skip:
    sta data__random_lo
    eor data__random_hi
    rts
