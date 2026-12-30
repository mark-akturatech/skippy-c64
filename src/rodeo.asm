#importonce
.filenamespace rodeo
//----------------------------------------------------------------------------------------------------------------------
// The emu rodeo
// A bonus round after every second rescue: emus without end, and Skip in the middle.
//----------------------------------------------------------------------------------------------------------------------

//----------------------------------------------------------------------------------------------------------------------
// Plays the bonus round: it ends when an emu runs Skip over, or when all have come by.
// Notes:
// - Nothing can be lost here, and RODEO_GOAL heads are worth a life.
// - The gaps between the emus are of two kinds. A common bounce is right for the short one, and a high one, with FIRE
//   held, for the long one.
// - It is always day here. The time of day outside comes back afterward.
//----------------------------------------------------------------------------------------------------------------------
play_rodeo:
    lda light.data__outside_light
    pha
    lda #LIGHT_DAY
    sta light.data__outside_light
    jsr light.set_light
    lda #PHASE_RODEO
    sta game_flow.state__phase
    lda #PATIENT_IS_ABOARD              // nobody else is about
    sta game_flow.state__patient
    sta speech.flag__is_talking         // no signs
    lda #0
    sta flag__is_rodeo_over
    sta skip.idx__hop
    sta skip.cnt__hurt
    sta skip.cnt__chain
    lda #RODEO_GOAL
    sta cnt__heads_to_go
    lda #RODEO_EMUS
    sta cnt__emus_left
    lda #RODEO_WAIT
    sta cnt__emu_wait
    ldx #3
!loop:
    lda data__rodeo_place,x
    ldy data__place_offset_list,x
    sta data__entity_x_lo_list+ENTITY_SKIP,y
    dex
    bpl !loop-
    lda #TUNE_GAME
    sta sound.flag__is_music_quiet
    ldy #4                              // the liveliest section
    jsr sound.init_music
    jsr scroll.show_place
    ldx #MESSAGE_RODEO
    jsr panel.show_message
rodeo_loop:
    jsr display.start_frame
    jsr skip.read_joystick
    lda game_flow.cnt__hit_stop
    beq !skip+
    dec game_flow.cnt__hit_stop
    jmp !next+
!skip:
    jsr skip.move_skip
    jsr send_emu
    jsr enemies.move_enemies
!next:
    jsr display.finish_frame
    lda flag__is_rodeo_over
    beq rodeo_loop
    ldx #MESSAGE_RODEO_OVER
    jsr panel.show_message
    ldx #90
    jsr game_flow.wait_frames
    lda #0
    sta speech.flag__is_talking
    pla
    sta light.data__outside_light
    rts

// Sends the next emu in when it is time, and ends the round when all are through.
send_emu:
    dec cnt__emu_wait
    bne return_from_send_emu
    inc cnt__emu_wait                   // look again in the next frame if nothing comes of it
    ldx #ENTITY_ENEMY-1
!loop:
    inx
    cpx #ENTITY_BULLET
    beq return_from_send_emu
    lda data__entity_kind_list,x
    bne !loop-
    lda cnt__emus_left
    beq end_rodeo
    dec cnt__emus_left
    ldy #RODEO_GAP_SIDES
    and #7                              // eight from one side, then eight from the other
    cmp #1                              // the last of its eight: let it pass first
    beq !next+
    jsr movement.get_random
    ldy #STAMPEDE_SPACING
    and #3
    bne !next+
    ldy #RODEO_GAP_LONG
!next:
    sty cnt__emu_wait
    lda cnt__emus_left
    lsr
    lsr
    lsr
    and #1
    sta enemies.data__spawn_side
    lda data__entity_y_lo_list+ENTITY_SKIP
    sta enemies.data__stampede_y
    lda data__entity_y_hi_list+ENTITY_SKIP
    sta enemies.data__stampede_y+1
    jmp enemies.place_emu
end_rodeo:
    inc flag__is_rodeo_over
return_from_send_emu:
    rts

// Where Skip stands: an open field. The order is that of data__place_offset_list.
data__rodeo_place:
    .byte <RODEO_X, >RODEO_X, <RODEO_Y, >RODEO_Y
data__place_offset_list:
    .byte 0, ENTITY_COUNT, 3*ENTITY_COUNT, 4*ENTITY_COUNT

// Not zero when the round has ended.
flag__is_rodeo_over:
    .byte 0

// Emus still to come, frames until the next, and heads still needed for the extra life.
cnt__emus_left:
    .byte 0
cnt__emu_wait:
    .byte 0
cnt__heads_to_go:
    .byte 0
