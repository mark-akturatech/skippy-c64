#importonce
.filenamespace bonus
//----------------------------------------------------------------------------------------------------------------------
// Extras
// What is not needed to win but pays: gum leaves, the boomerang they bring, and the lost joey.
//----------------------------------------------------------------------------------------------------------------------

//----------------------------------------------------------------------------------------------------------------------
// Puts everything back for a new mission: the leaves on the ground, the joey in its hiding place.
// Notes:
// - Skip keeps his leaves and his boomerang.
//----------------------------------------------------------------------------------------------------------------------
prepare_extras:
    jsr start_to_grow
!loop:
    jsr grow_leaves
    bne !loop-
    ldx game_flow.idx__mission
    lda data__joey_x_lo_list,x
    sta data__joey_x
    lda data__joey_x_hi_list,x
    sta data__joey_x+1
    lda data__joey_y_lo_list,x
    sta data__joey_y
    lda data__joey_y_hi_list,x
    sta data__joey_y+1
    lda #0
    sta flag__is_joey_in_mine
    sta cnt__joey_shy
    sta state__joey                     // JOEY_IS_LOST
    rts

// Has all leaves grow back that have been eaten.
start_to_grow:
    lda #MAP_ROWS
    sta cnt__rows_to_grow
return_from_grow_leaves:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Has the leaves of one map row grow back, if any row is left.
// Mutates:
// - Z: set when all have
// Notes:
// - Once in a frame, while people talk: the whole map at once would hold up the music.
//----------------------------------------------------------------------------------------------------------------------
grow_leaves:
    lda cnt__rows_to_grow
    beq return_from_grow_leaves
    clc
    adc #[>MAP]-1
    sta ptr__work_1+1
    ldy #0
    sty ptr__work_1
!loop:
    lda (ptr__work_1),y
    cmp #EATEN_TILE
    bne !skip+
    lda #LEAF_TILE
    sta (ptr__work_1),y
    iny
    sta (ptr__work_1),y
    dey
!skip:
    iny
    iny
    bne !loop-
    dec cnt__rows_to_grow
    rts

// Map rows whose leaves still have to grow.
cnt__rows_to_grow:
    .byte 0

// Moves all extras for one frame.
run_extras:
    jsr eat_leaves
    jsr run_boomerang
    jmp look_for_joey

//----------------------------------------------------------------------------------------------------------------------
// Has Skip eat the gum leaves he comes to.
// Notes:
// - He looks at four places around his feet, one in each frame, so that he need not stand right on them.
// - LEAVES_FOR_BOOMERANG of them bring the boomerang, or make it last longer.
//----------------------------------------------------------------------------------------------------------------------
eat_leaves:
    lda skip.data__skip_height
    cmp #LEAF_REACH
    bcs return_from_eat_leaves
    lda cnt__frame
    and #3
    tay
    ldx #0
    lda data__bite_x_list,y
    bpl !skip+
    dex
!skip:
    clc
    adc data__entity_x_lo_list+ENTITY_SKIP
    sta data__probe_x_lo
    txa
    adc data__entity_x_hi_list+ENTITY_SKIP
    sta data__probe_x_hi
    ldx #0
    lda data__bite_y_list,y
    bpl !skip+
    dex
!skip:
    clc
    adc data__entity_y_lo_list+ENTITY_SKIP
    sta data__probe_y_lo
    txa
    adc data__entity_y_hi_list+ENTITY_SKIP
    sta data__probe_y_hi
    jsr movement.get_tile_nature        // leaves ptr__map_tile at the row
    lda data__probe_x_lo
    lsr
    lsr
    lsr
    ldy data__probe_x_hi
    ora movement.data__map_col_bits_list,y
    and #%1111_1110                     // left half of the tile
    tay
    lda (ptr__map_tile),y
    cmp #LEAF_TILE
    beq !skip+
return_from_eat_leaves:
    rts
!skip:
    lda #EATEN_TILE
    sta (ptr__map_tile),y
    iny
    sta (ptr__map_tile),y
    dey
    sty temp__1
    lda ptr__map_tile+1
    sec
    sbc #>MAP
    asl
    sta temp__2                         // character column and row in the world
    lda #>SCREEN_A                      // it is on the shown screen, and may be on the hidden one already
    ldx flag__is_screen_b_shown
    beq !skip+
    lda #>SCREEN_B
!skip:
    ldx data__shown_char_x
    ldy data__shown_char_y
    jsr clear_leaf
    lda data__hidden_char_x
    cmp #255
    beq !next+
    tax
    lda #>SCREEN_B
    ldy flag__is_screen_b_shown
    beq !skip+
    lda #>SCREEN_A
!skip:
    ldy data__hidden_char_y
    jsr clear_leaf
!next:
    lda #$01
    jsr panel.add_score
    lda #SOUND_LEAF
    ldx cnt__leaves                     // each a little higher than the last
    ldy data__leaf_pitch_list,x
    jsr sound.play_sound_at
    inc cnt__leaves
    lda cnt__leaves
    cmp #LEAVES_FOR_BOOMERANG
    bcc !return+
    lda #0
    sta cnt__leaves
    lda cnt__boomerang_hits
    clc
    adc #BOOMERANG_HITS
    cmp #BOOMERANG_HITS_MAX+1
    bcc !skip+
    lda #BOOMERANG_HITS_MAX
!skip:
    sta cnt__boomerang_hits
    lda #SOUND_POWER
    jsr sound.play_sound
    ldx #MESSAGE_BOOMERANG
    jsr panel.show_message
!return:
    jmp panel.draw_leaves

// Places around Skip's feet where he finds leaves, in pixels.
data__bite_x_list:
    .byte 0, <[-9], 9, 0
data__bite_y_list:
    .byte 0, <[-3], <[-3], <[-11]

// Added to the pitch for each leaf.
data__leaf_pitch_list:
    .byte 0, 4, 9, 11, 18, 26, 35, 39, 50, 64

//----------------------------------------------------------------------------------------------------------------------
// Shows bare ground where a leaf was on one of the two screens.
// Requires:
// - A: page of the screen
// - X, Y: character column and row of the screen's corner in the world
// - temp__1, temp__2: the leaf's own column and row
//----------------------------------------------------------------------------------------------------------------------
clear_leaf:
    sta temp__3
    sty temp__4
    stx ptr__work_1
    lda temp__1
    sec
    sbc ptr__work_1
    bcc !return+
    cmp #VISIBLE_COLUMNS-1
    bcs !return+
    sta ptr__work_1+1                   // column on the screen, kept for a moment
    lda temp__2
    sec
    sbc temp__4
    bcc !return+
    cmp #PLAYFIELD_ROWS-1
    bcs !return+
    adc #2
    tax
    lda speech.data__row_offset_lo_list,x
    clc
    adc ptr__work_1+1
    sta ptr__work_1
    lda speech.data__row_offset_hi_list,x
    adc temp__3
    sta ptr__work_1+1
    ldy #0
    lda data__tile_top_left_char_list+EATEN_TILE
    sta (ptr__work_1),y
    iny
    lda data__tile_top_right_char_list+EATEN_TILE
    sta (ptr__work_1),y
    ldy #40
    lda data__tile_bottom_left_char_list+EATEN_TILE
    sta (ptr__work_1),y
    iny
    lda data__tile_bottom_right_char_list+EATEN_TILE
    sta (ptr__work_1),y
!return:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Lets the boomerang fly round Skip and hit whatever it meets.
// Notes:
// - It looks at every other enemy in a frame. In two frames it moves less than it reaches.
//----------------------------------------------------------------------------------------------------------------------
run_boomerang:
    lda cnt__boomerang_hits
    beq return_from_run_boomerang
    inc idx__boomerang
    lda idx__boomerang
    cmp #BOOMERANG_STEPS
    bcc !skip+
    lda #0
    sta idx__boomerang
!skip:
    tay
    lda data__entity_x_lo_list+ENTITY_SKIP
    clc
    adc data__boomerang_x_list,y
    sec
    sbc #BOOMERANG_REACH
    sta temp__1                         // left and top edge of what it reaches, low bytes only
    lda data__entity_y_lo_list+ENTITY_SKIP
    clc
    adc data__boomerang_y_list,y
    sec
    sbc #BOOMERANG_REACH
    sta temp__2
    lda cnt__frame
    and #1
    clc
    adc #ENTITY_BULLET-2
    tax
!loop:
    lda data__entity_kind_list,x
    beq !next+
    cmp #KIND_EMU                       // emus, food and dust are left alone
    bcs !next+
    lda data__entity_x_lo_list,x
    sec
    sbc temp__1
    cmp #2*BOOMERANG_REACH
    bcs !next+
    lda data__entity_y_lo_list,x
    sec
    sbc temp__2
    cmp #2*BOOMERANG_REACH
    bcc hit_with_boomerang
!next:
    dex
    dex
    cpx #ENTITY_ENEMY
    bcs !loop-
return_from_run_boomerang:
    rts
hit_with_boomerang:
    dec cnt__boomerang_hits
    ldy #0
    jsr enemies.knock_out
    lda #SOUND_BOP
    jsr sound.play_sound
    jmp panel.draw_leaves

// The boomerang's way round Skip, in pixels from his feet.
data__boomerang_x_list:
    .fill BOOMERANG_STEPS, <round(28*cos(i*2*PI/BOOMERANG_STEPS))
data__boomerang_y_list:
    .fill BOOMERANG_STEPS, <round(22*sin(i*2*PI/BOOMERANG_STEPS) - 4)

//----------------------------------------------------------------------------------------------------------------------
// Notices when Skip comes to the joey, and has it climb on his back.
//----------------------------------------------------------------------------------------------------------------------
look_for_joey:
    lda cnt__frame
    and #3
    ora state__joey
    bne return_from_look_for_joey
    lda flag__is_joey_in_mine
    cmp mine.flag__is_in_mine
    bne return_from_look_for_joey
    lda cnt__joey_shy                   // it has just been shaken off
    beq !skip+
    dec cnt__joey_shy
    rts
!skip:
    jsr aim_at_joey
    ldx #ENTITY_SKIP
    jsr movement.look_at_target
    lda data__distance_x
    cmp #16
    bcs return_from_look_for_joey
    lda data__distance_y
    cmp #14
    bcs return_from_look_for_joey
    inc state__joey                     // JOEY_IS_RIDING
    lda #SOUND_JOEY
    jsr sound.play_sound
    lda #$20
    jsr panel.add_score
    jsr panel.draw_leaves
    ldx #MESSAGE_JOEY
    jmp panel.show_message
return_from_look_for_joey:
    rts

// Makes the joey the target.
aim_at_joey:
    ldx #3
!loop:
    lda data__joey_x,x
    sta data__target_x_lo,x
    dex
    bpl !loop-
    rts

// The joey falls off where Skip is hurt.
drop_joey:
    lda state__joey
    cmp #JOEY_IS_RIDING
    bne return_from_look_for_joey
    lda data__entity_x_lo_list+ENTITY_SKIP
    sta data__joey_x
    lda data__entity_x_hi_list+ENTITY_SKIP
    sta data__joey_x+1
    lda data__entity_y_lo_list+ENTITY_SKIP
    sta data__joey_y
    lda data__entity_y_hi_list+ENTITY_SKIP
    sta data__joey_y+1
    lda mine.flag__is_in_mine
    sta flag__is_joey_in_mine
    lda #JOEY_SHY_FRAMES/4              // he is looked for in every fourth frame
    sta cnt__joey_shy
    lda #JOEY_IS_LOST
    sta state__joey
    jsr panel.draw_leaves
    ldx #MESSAGE_JOEY_FELL
    jmp panel.show_message

//----------------------------------------------------------------------------------------------------------------------
// Puts the boomerang and the joey into their slots.
// Requires:
// - set_view has been called, and display.data__next_skip_list is ready
// Notes:
// - While the joey cannot be seen, its sign stands at the edge of the screen in its direction.
//----------------------------------------------------------------------------------------------------------------------
draw_extras:
    lda #SLOT_HIDDEN
    sta data__slot_y_list+SLOT_BOOMERANG
    sta data__slot_y_list+SLOT_JOEY
    lda speech.flag__is_talking
    ora skip.flag__is_skip_hidden
    beq !skip+
    rts
!skip:
    ldy cnt__boomerang_hits
    beq !next+
    ldy idx__boomerang
    lda display.data__next_skip_list
    clc
    adc data__boomerang_x_list,y
    sta data__slot_x_lo_list+SLOT_BOOMERANG
    lda #0
    sta data__slot_x_hi_list+SLOT_BOOMERANG
    sta flag__is_slot_multicolor_list+SLOT_BOOMERANG
    lda data__entity_y_lo_list+ENTITY_SKIP
    sec
    sbc actor_display.data__view_y_lo
    clc
    adc data__boomerang_y_list,y
    sta data__slot_y_list+SLOT_BOOMERANG
    tya
    lsr
    and #3
    clc
    adc #SPRITE_BOOMERANG_0
    sta data__slot_picture_list+SLOT_BOOMERANG
    lda #YELLOW
    sta data__slot_color_list+SLOT_BOOMERANG
!next:
    lda state__joey
    bne draw_rider
    lda flag__is_joey_in_mine
    cmp mine.flag__is_in_mine
    bne return_from_draw_extras
    jsr aim_at_joey
    ldx #3
!loop:
    lda data__joey_x,x
    sta data__probe_x_lo,x
    dex
    bpl !loop-
    ldx #0
    ldy #SLOT_JOEY
    jsr actor_display.project_place
    jsr actor_display.hide_in_dark
    lda data__slot_y_list+SLOT_JOEY
    cmp #SLOT_HIDDEN
    beq !skip+
    lda #1
    sta flag__is_slot_multicolor_list+SLOT_JOEY
    lda #ORANGE
    sta data__slot_color_list+SLOT_JOEY
    lda cnt__frame                      // it sits, and now and then it jumps for joy
    and #%0101_1000
    cmp #%0100_1000
    lda #SPRITE_JOEY_0
    adc #0
    sta data__slot_picture_list+SLOT_JOEY
return_from_draw_extras:
    rts
!skip:
    lda #WHITE
    sta data__slot_color_list+SLOT_JOEY
    lda #SPRITE_JOEY_SIGN
    sta data__slot_picture_list+SLOT_JOEY
    ldx #SLOT_JOEY
    jmp actor_display.place_sign
draw_rider:
    cmp #JOEY_IS_RIDING
    bne return_from_draw_extras
    lda display.data__next_skip_list+2
    cmp #SLOT_HIDDEN
    beq return_from_draw_extras
    ldy skip.data__skip_facing
    clc
    adc data__rider_y_list,y
    sta data__slot_y_list+SLOT_JOEY
    lda display.data__next_skip_list
    clc
    adc data__rider_x_list,y
    sta data__slot_x_lo_list+SLOT_JOEY
    lda data__rider_picture_list,y
    sta data__slot_picture_list+SLOT_JOEY
    lda #0
    sta data__slot_x_hi_list+SLOT_JOEY
    lda #1
    sta flag__is_slot_multicolor_list+SLOT_JOEY
    lda #ORANGE
    sta data__slot_color_list+SLOT_JOEY
    rts

// Where the joey sits for each way Skip looks, seen from his own sprite, and its picture.
data__rider_x_list:
    .byte 9, <[-9], 4, <[-4]
data__rider_y_list:
    .byte 1, 1, 1, <[-4]
data__rider_picture_list:
    .byte SPRITE_RIDER, SPRITE_RIDER_RIGHT, SPRITE_RIDER, SPRITE_RIDER_RIGHT

// Where the joey of each mission hides, in pixels.
data__joey_x_lo_list:
    .fill MISSION_COUNT, <[joeyX.get(i)*16+8]
data__joey_x_hi_list:
    .fill MISSION_COUNT, >[joeyX.get(i)*16+8]
data__joey_y_lo_list:
    .fill MISSION_COUNT, <[joeyY.get(i)*16+12]
data__joey_y_hi_list:
    .fill MISSION_COUNT, >[joeyY.get(i)*16+12]

// Leaves eaten toward the next boomerang.
cnt__leaves:
    .byte 0

// Hits the boomerang is still good for, and where it is on its way round.
cnt__boomerang_hits:
    .byte 0
idx__boomerang:
    .byte 0

// JOEY_IS_LOST, JOEY_IS_RIDING or JOEY_IS_HOME.
state__joey:
    .byte 0

// Where the lost joey is, in pixels, and whether that is in the mine.
data__joey_x:
    .word 0
data__joey_y:
    .word 0
flag__is_joey_in_mine:
    .byte 0

// Frames until it lets itself be picked up again.
cnt__joey_shy:
    .byte 0
