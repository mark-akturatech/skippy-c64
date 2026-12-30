#importonce
.filenamespace ranger
//----------------------------------------------------------------------------------------------------------------------
// The ranger
// He follows Skip by the shortest way on foot.
//----------------------------------------------------------------------------------------------------------------------

// Makes the ranger fresh for the way to the patient.
reset_ranger:
    lda #0
    sta cnt__ranger_winded
    sta cnt__ranger_safe
    sta cnt__ranger_lost
    sta cnt__ranger_blocked
    sta flag__is_ranger_left_behind
    sta data__slot_y_list+SLOT_RANGER   // any line will do: he has not been out of sight yet
    rts

//----------------------------------------------------------------------------------------------------------------------
// Moves the ranger for one frame while he is led.
// Notes:
// - He hurries when Skip is far ahead, and waits when he is with him.
// - When Skip is out of his sight he stops, and Skip has to come back for him.
// - When there is no way on foot he stands still, and a message says so after a second.
//----------------------------------------------------------------------------------------------------------------------
move_ranger:
    lda #0
    sta flag__is_ranger_walking
    lda game_flow.state__phase
    cmp #PHASE_ESCORT
    beq !skip+
    rts
!skip:
    lda cnt__ranger_safe
    beq !skip+
    dec cnt__ranger_safe
!skip:
    lda cnt__ranger_winded
    beq !skip+
    dec cnt__ranger_winded
    rts
!skip:
    // He only follows what he sees, and he is seen when Skip is: on the screen, and at night in the light.
    lda data__slot_y_list+SLOT_RANGER
    cmp #SLOT_HIDDEN
    bne !seen+
    lda flag__is_ranger_left_behind
    bne !return+
    inc flag__is_ranger_left_behind
    ldx #MESSAGE_LEFT_BEHIND
    jmp panel.show_message
!return:
    rts
!seen:
    lda flag__is_ranger_left_behind
    beq !skip+
    lda #0
    sta flag__is_ranger_left_behind
    ldx #MESSAGE_LEAD
    jsr panel.show_message
!skip:
    ldx #ENTITY_RANGER
    jsr enemies.look_at_skip
    lda data__distance_x
    cmp #26
    bcs walk_to_skip
    lda data__distance_y
    cmp #22
    bcs walk_to_skip
    lda #0                              // with Skip: wait for him
    sta cnt__ranger_lost
    rts
walk_to_skip:
    lda data__distance_x                // he hurries when Skip is far ahead
    cmp #80
    bcs hurry_to_skip
    lda data__distance_y
    cmp #64
    bcs hurry_to_skip
    lda #<SPEED_RANGER
    ldy #>SPEED_RANGER
    bne !skip+
hurry_to_skip:
    lda #<SPEED_RANGER_HURRY
    ldy #>SPEED_RANGER_HURRY
!skip:
    sta data__speed_lo
    sty data__speed_hi
    inc flag__is_ranger_walking
    lda cnt__frame                      // he looks for the way in every other frame
    lsr
    bcs step_ranger
    lda display.flag__is_frame_busy
    bne step_ranger
    jsr way.aim_along_way
    bcc stop_ranger
    lda #0
    sta cnt__ranger_lost
    jsr movement.set_entity_speed
    lda data__direction_x
    beq !next+
    ldy #0
    cmp #1
    bne !skip+
    iny
!skip:
    tya
    sta flag__is_entity_facing_right_list,x
!next:
step_ranger:
    jsr movement.take_entity_speed
    lda #TILE_LOW+TILE_WATER+TILE_TALL
    sta param__blocking_tiles
    jsr movement.move_entity
    lda flag__was_stopped_x
    ora flag__was_stopped_y
    bne !blocked+
    sta cnt__ranger_blocked
    rts
!blocked:
    inc cnt__ranger_blocked
    lda cnt__ranger_blocked
    cmp #RANGER_BLOCKED_FRAMES
    bcc !return+
    // A corner of a rock holds him: a pixel a frame toward the middle of his tile, where he fits, wall or not.
    lda data__entity_x_lo_list,x
    and #%0000_1111
    cmp #8
    beq !rows+
    bcs !left+
    inc data__entity_x_lo_list,x
    bne !rows+
!left:
    dec data__entity_x_lo_list,x
!rows:
    lda data__entity_y_lo_list,x
    and #%0000_1111
    cmp #10
    beq !return+
    bcs !up+
    inc data__entity_y_lo_list,x
    rts
!up:
    dec data__entity_y_lo_list,x
!return:
    rts
stop_ranger:
    lda #0                              // no way on foot: he stands and waits to be fetched
    sta data__entity_speed_x_lo_list,x
    sta data__entity_speed_x_hi_list,x
    sta data__entity_speed_y_lo_list,x
    sta data__entity_speed_y_hi_list,x
    sta flag__is_ranger_walking
    inc cnt__ranger_lost
    lda cnt__ranger_lost
    cmp #60
    bne !return+
    ldx #MESSAGE_STUCK
    jmp panel.show_message
!return:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Something hit the ranger: he is winded, and it costs three steps of time.
// Notes:
// - Then he is safe for RANGER_SAFE_FRAMES frames, or a pack would never let him go.
//----------------------------------------------------------------------------------------------------------------------
hit_ranger:
    lda cnt__ranger_safe
    bne !return+
    lda #RANGER_WINDED_FRAMES
    sta cnt__ranger_winded
    lda #RANGER_SAFE_FRAMES
    sta cnt__ranger_safe
    lda #SOUND_RANGER_HURT
    jsr sound.play_sound
    lda game_flow.cnt__time_left
    sec
    sbc #3
    bcc !return+
    beq !return+
    sta game_flow.cnt__time_left
    jsr panel.draw_time_bar
    ldx #MESSAGE_WINDED
    jmp panel.show_message
!return:
    rts

// Frames he still has to get his breath back.
cnt__ranger_winded:
    .byte 0

// Frames in which nothing can hit him.
cnt__ranger_safe:
    .byte 0

// Frames without a way to Skip.
cnt__ranger_lost:
    .byte 0

// Frames in which something has stopped him.
cnt__ranger_blocked:
    .byte 0

// Not zero while he cannot see Skip and waits to be fetched.
flag__is_ranger_left_behind:
    .byte 0

// Not zero while his legs move.
flag__is_ranger_walking:
    .byte 0
