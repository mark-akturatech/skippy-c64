#importonce
.filenamespace mine
//----------------------------------------------------------------------------------------------------------------------
// The mine
// A second map under the ground, for the mission MISSION_MINE. It takes the place of a part of the world while Skip is
// in it, so that walking, scrolling and the way map work there as they do above.
//----------------------------------------------------------------------------------------------------------------------

//----------------------------------------------------------------------------------------------------------------------
// Takes Skip through the mouth of the mine, or out again, when he walks into it.
// Notes:
// - With the ranger to lead he has to have him near, and both go through.
//----------------------------------------------------------------------------------------------------------------------
check_mine_mouth:
    lda game_flow.idx__mission
    cmp #MISSION_MINE
    bne !return+
    lda game_flow.state__game
    ora skip.idx__hop
    bne !return+
    ldy flag__is_in_mine
    lda data__mouth_x_lo_list,y
    sta data__target_x_lo
    lda data__mouth_x_hi_list,y
    sta data__target_x_hi
    lda data__mouth_y_lo_list,y
    sta data__target_y_lo
    lda data__mouth_y_hi_list,y
    sta data__target_y_hi
    ldx #ENTITY_SKIP
    jsr movement.look_at_target
    lda data__distance_x
    cmp #14
    bcs !return+
    lda data__distance_y
    cmp #9
    bcs !return+
    lda game_flow.state__phase
    cmp #PHASE_ESCORT
    bne go_through_mouth
    jsr game_flow.aim_at_ranger
    jsr movement.look_at_target
    lda data__distance_x
    ora data__distance_y
    cmp #64
    bcc go_through_mouth
!return:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Changes between the world and the mine.
// Mutates:
// - flag__is_in_mine
// - data__patient_x, data__patient_y: the mouth of the mine while Skip is outside
// Notes:
// - A ranger who is not being led is still at the station. While Skip is in the mine he stands for the way out, so that
//   the arrow points there.
//----------------------------------------------------------------------------------------------------------------------
go_through_mouth:
    jsr exchange_maps
    ldx #ENTITY_SKIP
    jsr place_at_mouth
    ldx #ENTITY_RANGER
    jsr place_at_mouth
    lda flag__is_in_mine
    bne !skip+
    lda game_flow.state__phase
    cmp #PHASE_ESCORT
    beq !skip+
    jsr game_flow.send_ranger_home
!skip:
    jsr place_patient
    jsr enemies.clear_enemies
    lda #30
    sta enemies.cnt__spawn_delay
    jsr scroll.set_daylight
    jmp scroll.show_place

// Puts the patient at the end of the mine, or at its mouth for Skip to look for while he is outside.
place_patient:
    ldy flag__is_in_mine
    lda data__patient_x_lo_list,y
    sta game_flow.data__patient_x
    lda data__patient_x_hi_list,y
    sta game_flow.data__patient_x+1
    lda data__patient_y_lo_list,y
    sta game_flow.data__patient_y
    lda data__patient_y_hi_list,y
    sta game_flow.data__patient_y+1
    rts

// Has a mission start in the mine, where Skip has found the patient before. He is in his place already.
start_in_mine:
    jsr exchange_maps
    ldx #ENTITY_RANGER                  // he stands for the way out
    jsr place_at_mouth
    jmp place_patient

// Puts entity X where one arrives through the mouth.
place_at_mouth:
    ldy flag__is_in_mine
    lda data__arrival_x_lo_list,y
    sta data__entity_x_lo_list,x
    lda data__arrival_x_hi_list,y
    sta data__entity_x_hi_list,x
    lda data__arrival_y_lo_list,y
    sta data__entity_y_lo_list,x
    lda data__arrival_y_hi_list,y
    sta data__entity_y_hi_list,x
    rts

// Makes sure that Skip is above the ground when a mission starts.
leave_mine:
    lda flag__is_in_mine
    bne exchange_maps
    rts

//----------------------------------------------------------------------------------------------------------------------
// Puts the map of the mine where the world was, or the world back.
// Mutates:
// - flag__is_in_mine
// Notes:
// - The two change places tile by tile, so no third copy is needed.
//----------------------------------------------------------------------------------------------------------------------
exchange_maps:
    lda flag__is_in_mine
    eor #1
    sta flag__is_in_mine
    lda #<OTHER_MAP
    sta ptr__work_2
    lda #>OTHER_MAP
    sta ptr__work_2+1
    lda #CAVE_X*2
    sta ptr__work_1
    lda #(>MAP)+CAVE_Y
    sta ptr__work_1+1
    ldx #CAVE_ROWS
!next_row:
    ldy #CAVE_COLUMNS-1
!next_tile:
    lda (ptr__work_2),y
    sta temp__1
    sty temp__2
    tya                                 // two columns to a tile
    asl
    tay
    lda (ptr__work_1),y
    pha
    lda temp__1
    sta (ptr__work_1),y
    iny
    sta (ptr__work_1),y
    ldy temp__2
    pla
    sta (ptr__work_2),y
    dey
    bpl !next_tile-
    lda ptr__work_2
    clc
    adc #CAVE_COLUMNS
    sta ptr__work_2
    bcc !skip+
    inc ptr__work_2+1
!skip:
    inc ptr__work_1+1
    dex
    bne !next_row-
    rts

//----------------------------------------------------------------------------------------------------------------------
// Lets a spider, or bush tucker for a hurt Skip, come in somewhere in the dark.
// Requires:
// - idx__entity: a free enemy
// Notes:
// - It tries one tile. When that is rock, in the light or too far away, spawn_enemy asks again two frames later.
//----------------------------------------------------------------------------------------------------------------------
spawn_in_mine:
    ldx idx__entity
    jsr startup.get_random
    and #%0011_1111
    cmp #CAVE_COLUMNS
    bcs !later+
    adc #CAVE_X
    jsr get_tile_middle
    sta data__entity_x_lo_list,x
    tya
    sta data__entity_x_hi_list,x
    jsr startup.get_random
    and #%0011_1111
    cmp #CAVE_ROWS
    bcs !later+
    adc #CAVE_Y
    jsr get_tile_middle
    sta data__entity_y_lo_list,x
    tya
    sta data__entity_y_hi_list,x
    jsr movement.get_tile_under
    cmp #TILE_FREE
    bne !later+
    jsr enemies.look_at_skip
    lda data__distance_x
    cmp #200
    bcs !later+
    cmp #85
    bcs !dark+
    lda data__distance_y
    cmp #85
    bcc !later+
!dark:
    lda data__distance_y
    cmp #160
    bcs !later+
    ldy #KIND_SPIDER
    jsr startup.get_random
    and #7
    bne !skip+
    lda game_flow.cnt__hearts
    cmp #HEARTS_MAX
    bcs !skip+
    ldy #KIND_TUCKER
!skip:
    sty enemies.data__spawn_kind
    jmp enemies.set_up_enemy
!later:
    lda #2
    sta enemies.cnt__spawn_delay
    rts

//----------------------------------------------------------------------------------------------------------------------
// Works out where the middle of a tile is.
// Requires:
// - A: tile column or row of the map
// Preserves:
// - X
// Mutates:
// - A, Y: the place in pixels, low and high byte
//----------------------------------------------------------------------------------------------------------------------
get_tile_middle:
    sta temp__1
    lsr
    lsr
    lsr
    lsr
    tay
    lda temp__1
    asl
    asl
    asl
    asl
    ora #8
    rts

// 1 while the mine is where that part of the world was. The tables below have the world first, then the mine.
flag__is_in_mine:
    .byte 0

// Where Skip has to walk to go through: just inside the mouth.
data__mouth_x_lo_list:
    .byte <[MINE_X+8], <[CAVE_DOOR_X+8]
data__mouth_x_hi_list:
    .byte >[MINE_X+8], >[CAVE_DOOR_X+8]
data__mouth_y_lo_list:
    .byte <[MINE_Y-12], <[CAVE_DOOR_Y-12]
data__mouth_y_hi_list:
    .byte >[MINE_Y-12], >[CAVE_DOOR_Y-12]

// Where he arrives.
data__arrival_x_lo_list:
    .byte <[MINE_X+8], <[CAVE_DOOR_X+8]
data__arrival_x_hi_list:
    .byte >[MINE_X+8], >[CAVE_DOOR_X+8]
data__arrival_y_lo_list:
    .byte <[MINE_Y+8], <[CAVE_DOOR_Y+8]
data__arrival_y_hi_list:
    .byte >[MINE_Y+8], >[CAVE_DOOR_Y+8]

// Where the calls for help come from.
data__patient_x_lo_list:
    .byte <MINE_X, <CAVE_END_X
data__patient_x_hi_list:
    .byte >MINE_X, >CAVE_END_X
data__patient_y_lo_list:
    .byte <MINE_Y, <CAVE_END_Y
data__patient_y_hi_list:
    .byte >MINE_Y, >CAVE_END_Y
