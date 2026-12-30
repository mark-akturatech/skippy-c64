#importonce
.filenamespace skip
//----------------------------------------------------------------------------------------------------------------------
// Skip
// The joystick, hopping, the river and getting hurt.
//----------------------------------------------------------------------------------------------------------------------

//----------------------------------------------------------------------------------------------------------------------
// Reads joystick 2.
// Mutates:
// - data__joystick_x, data__joystick_y: -1, 0 or 1
// - flag__is_fire_pressed
// - flag__was_fire_pressed: the same one frame earlier
//----------------------------------------------------------------------------------------------------------------------
read_joystick:
    lda flag__is_fire_pressed
    sta flag__was_fire_pressed
    ldx #0
    ldy #0
    lda CIAPRA
    and data__joystick_test
    sta temp__1
    lsr temp__1
    bcs !skip+
    dey
!skip:
    lsr temp__1
    bcs !skip+
    iny
!skip:
    lsr temp__1
    bcs !skip+
    dex
!skip:
    lsr temp__1
    bcs !skip+
    inx
!skip:
    stx data__joystick_x
    sty data__joystick_y
    lda #0
    lsr temp__1
    bcs !skip+
    lda #1
!skip:
    sta flag__is_fire_pressed
    rts

// Always all ones here; a test program can press the joystick in this cell.
data__joystick_test:
    .byte $FF

//----------------------------------------------------------------------------------------------------------------------
// Moves Skip for one frame, on the ground or in the air.
// Notes:
// - He is slower on grass than on the tracks, so the dingoes catch up there.
// - In the air only trees and walls stop him, and without the stick he flies on the way he jumped.
// - He has to gather himself after a big hop. But FIRE pressed just as he lands is a perfect hop: it goes off at once,
//   and each one after another is faster. Hammering the button does not count.
//----------------------------------------------------------------------------------------------------------------------
move_skip:
    ldx #ENTITY_SKIP
    lda cnt__hurt
    beq !skip+
    dec cnt__hurt
!skip:
    lda cnt__rest
    beq !skip+
    dec cnt__rest
    bne !skip+
    lda #0                              // too late for a perfect hop
    sta cnt__perfect_hops
    sta flag__is_hop_spoiled
!skip:
    lda data__joystick_x
    ora data__joystick_y
    beq stand_still
    ldy #FACING_LEFT                    // which way he looks: left and right win
    lda data__joystick_x
    bmi !next+
    ldy #FACING_RIGHT
    cmp #0
    bne !next+
    ldy #FACING_UP
    lda data__joystick_y
    bmi !next+
    ldy #FACING_DOWN
!next:
    sty data__skip_facing
    lda data__joystick_x
    sta data__hop_direction_x
    lda data__joystick_y
    sta data__hop_direction_y
    inc cnt__travel_hop
    jmp check_hop
stand_still:
    lda idx__hop
    bne !skip+
    sta cnt__travel_hop
!skip:
check_hop:
    lda idx__hop
    beq move_on_ground
    // in the air: only trees and walls stop him; without the stick he flies on
    ldy data__hop_direction_x
    sty data__direction_x
    ldy data__hop_direction_y
    sty data__direction_y
    ldy cnt__perfect_hops
    lda data__hop_speed_lo_list,y
    sta data__speed_lo
    lda data__hop_speed_hi_list,y
    sta data__speed_hi
    jsr watch_button
    lda #TILE_TALL
    sta param__blocking_tiles
    jsr movement.set_entity_speed
    jsr movement.take_entity_speed
    jsr movement.move_entity
    inc idx__hop
    ldy idx__hop
    lda data__hop_height_list,y
    cmp #255
    bne set_height
    lda #0                              // down again: on what?
    sta idx__hop
    sta data__skip_height
    sta cnt__chain                      // the chain of heads ends with any landing, on a rock too
    lda #REST_FRAMES                    // he has to gather himself before the next big hop
    sta cnt__rest
    jsr movement.get_tile_under
    cmp #TILE_WATER
    bne !next+
    jmp fall_in_river
!next:
    and #TILE_LOW+TILE_LOG+TILE_TALL
    beq !skip+
    lda #SHORT_HOP                      // he cannot stand here, so he bounces on
    sta idx__hop
    rts
!skip:
    lda flag__is_hop_wanted
    beq !return+
    jmp hop_perfectly
!return:
    rts
set_height:
    sta data__skip_height
    rts
    // on the ground: the grass is hard going
move_on_ground:
    lda #0
    sta data__skip_height
    lda flag__is_fire_pressed
    beq !skip+
    cmp flag__was_fire_pressed
    beq !skip+
    lda cnt__rest
    beq start_hop
    lda flag__is_hop_spoiled
    bne !skip+
hop_perfectly:
    lda flag__is_hop_spoiled
    beq !next+
    rts
!next:
    ldy cnt__perfect_hops
    cpy #PERFECT_HOPS_MAX
    bcs start_hop
    inc cnt__perfect_hops
start_hop:
    lda #0
    sta cnt__rest
    sta flag__is_hop_wanted
    sta flag__is_hop_spoiled
    ldy cnt__perfect_hops
    lda data__hop_pitch_list,y
    tay
    lda #SOUND_HOP
    jsr sound.play_sound_at
    lda data__joystick_x
    sta data__hop_direction_x
    lda data__joystick_y
    sta data__hop_direction_y
    lda #1
    sta idx__hop
    rts
!skip:
    lda data__joystick_x
    sta data__direction_x
    lda data__joystick_y
    sta data__direction_y
    ora data__direction_x
    bne !skip+
    rts
!skip:
    jsr movement.get_tile_under
    ldy #<SPEED_SKIP_TRACK
    ldx #>SPEED_SKIP_TRACK
    cmp #TILE_GRASS
    bne !skip+
    ldy #<SPEED_SKIP_GRASS
    ldx #>SPEED_SKIP_GRASS
!skip:
    sty data__speed_lo
    stx data__speed_hi
    ldx #ENTITY_SKIP
    jsr movement.set_entity_speed
    jsr movement.take_entity_speed
    lda #TILE_LOW+TILE_TALL+TILE_LOG
    sta param__blocking_tiles
    jsr movement.move_entity
    jsr movement.get_tile_under
    cmp #TILE_WATER
    beq fall_in_river
    rts

// Skip is in the river, by a hop or on foot: a splash, and a lost life. In the rodeo it only ends the round.
fall_in_river:
    lda game_flow.state__phase
    cmp #PHASE_RODEO
    bne !skip+
    jmp hurt_skip
!skip:
    lda #SOUND_SPLASH
    jsr sound.play_sound
    jsr enemies.show_splash
    lda #1
    sta flag__is_skip_hidden
    ldx #30
    jsr game_flow.wait_frames
    jsr game_flow.lose_life
    lda #0
    sta flag__is_skip_hidden
    rts

//----------------------------------------------------------------------------------------------------------------------
// Remembers when FIRE is pressed in the air: just before the landing it is the next hop, earlier it spoils it.
// Preserves:
// - X
//----------------------------------------------------------------------------------------------------------------------
watch_button:
    lda flag__is_fire_pressed
    beq return_from_watch_button
    cmp flag__was_fire_pressed
    beq return_from_watch_button
    ldy idx__hop
    lda data__hop_height_list,y
    cmp #PERFECT_HEIGHT
    bcs !early+
    cmp data__hop_height_list+1,y       // low, and on the way down?
    beq !early+
    bcs !near+
    lda data__hop_height_list+1,y
    cmp #255
    bne !early+
!near:
    inc flag__is_hop_wanted
    rts
!early:
    inc flag__is_hop_spoiled
return_from_watch_button:
    rts

// Speed and sound of a hop after so many perfect ones.
data__hop_speed_lo_list:
    .fill PERFECT_HOPS_MAX+1, <[SPEED_SKIP_HOP + i*SPEED_PERFECT_HOP]
data__hop_speed_hi_list:
    .fill PERFECT_HOPS_MAX+1, >[SPEED_SKIP_HOP + i*SPEED_PERFECT_HOP]
data__hop_pitch_list:
    .fill PERFECT_HOPS_MAX+1, i*7

// Perfect hops in a row.
cnt__perfect_hops:
    .byte 0

// Not zero when FIRE was pressed just before the landing, or too early for that.
flag__is_hop_wanted:
    .byte 0
flag__is_hop_spoiled:
    .byte 0

//----------------------------------------------------------------------------------------------------------------------
// Skip has come down on a head: up again, and more points for every head since he was last on the ground.
// Mutates:
// - Y: what this one is worth, as a place in data__award_list
// Notes:
// - While FIRE is held he goes up as high as in a big hop.
//----------------------------------------------------------------------------------------------------------------------
bounce_on:
    lda #0                              // this press was for the bounce, not for a hop after it
    sta flag__is_hop_wanted
    lda #HIT_STOP_FRAMES
    sta game_flow.cnt__hit_stop
    ldx #SHORT_HOP
    lda flag__is_fire_pressed
    beq !skip+
    ldx #1
!skip:
    stx idx__hop
    ldx cnt__chain
    lda data__chain_pitch_list,x
    tay
    lda #SOUND_BOP
    jsr sound.play_sound_at
    lda game_flow.state__phase
    cmp #PHASE_RODEO
    beq count_rodeo_head
    ldy cnt__chain
    cpy #AWARD_LIFE
    bne !skip+
    jsr win_life
!skip:
    ldx cnt__chain
    ldy data__chain_award_list,x
    cpx #CHAIN_MAX-1
    bcs !skip+
    inx
    stx cnt__chain
!skip:
    cpx game_flow.cnt__best_chain
    bcc !return+
    stx game_flow.cnt__best_chain
!return:
    rts

// In the rodeo they are all worth the same.
count_rodeo_head:
    lda cnt__chain                      // but sound higher all the same
    cmp #CHAIN_MAX-1
    bcs !skip+
    inc cnt__chain
!skip:
    ldy #RODEO_AWARD
    lda rodeo.cnt__heads_to_go
    beq !return+
    dec rodeo.cnt__heads_to_go
    bne !return+
    jsr win_life
    ldy #AWARD_LIFE
!return:
    rts

// Gives Skip a life, and says so. There is one digit for them on the panel.
win_life:
    ldx #MESSAGE_EXTRA_LIFE
    jsr panel.show_message
    lda game_flow.cnt__lives
    cmp #LIVES_MAX
    bcs !skip+
    inc game_flow.cnt__lives
!skip:
    jsr panel.draw_lives
    lda #LIGHT_GREEN
    jmp display.flash_border

// What each head of a chain is worth. After the extra life it stays at 1600.
data__chain_award_list:
    .byte 0, 1, 2, 3, 4, AWARD_LIFE, 4
// How much higher each bounce sounds.
data__chain_pitch_list:
    .fill CHAIN_MAX, round(48*[pow(2, i/6)-1])

// Heads since Skip was last on the ground.
cnt__chain:
    .byte 0

//----------------------------------------------------------------------------------------------------------------------
// Takes a heart, and a life with the last one.
// Notes:
// - He cannot be hurt again for HURT_FRAMES frames, while he blinks.
//----------------------------------------------------------------------------------------------------------------------
hurt_skip:
    lda game_flow.state__phase
    cmp #PHASE_RODEO
    bne !skip+
    inc rodeo.flag__is_rodeo_over       // in the rodeo it only ends the fun
    lda #SOUND_HURT
    jmp sound.play_sound
!skip:
    lda cnt__hurt
    ora game_flow.state__game
    bne return_from_hurt_skip
    lda #HURT_FRAMES
    sta cnt__hurt
    lda #RED
    jsr display.flash_border
    lda #SOUND_HURT
    jsr sound.play_sound
    jsr bonus.drop_joey
    dec game_flow.cnt__hearts
    jsr panel.draw_hearts
    lda game_flow.cnt__hearts
    bne return_from_hurt_skip
    ldx #22                             // the yelp first
    jsr game_flow.wait_frames
    jmp game_flow.lose_life
return_from_hurt_skip:
    rts

// Height of Skip in each frame of a big hop, 255 when he lands; the short hop after it starts at SHORT_HOP.
data__hop_height_list:
    .byte 0
    .fill 30, round(26*sin([i+1]*PI/31))
    .byte $FF
.label SHORT_HOP = * - data__hop_height_list
    .byte 0
    .fill 21, round(14*sin([i+1]*PI/22))
    .byte $FF

// Which way Skip looks: FACING_LEFT, FACING_RIGHT, FACING_UP or FACING_DOWN.
data__skip_facing:
    .byte FACING_RIGHT

// Place in data__hop_height_list; 0 while he is on the ground.
idx__hop:
    .byte 0

// Height over the ground in pixels.
data__skip_height:
    .byte 0

// Steps through the little hops he travels in.
cnt__travel_hop:
    .byte 0

// Frames in which he cannot be hurt again.
cnt__hurt:
    .byte 0

// Frames until he can do the next big hop.
cnt__rest:
    .byte 0

// Not zero while he is under water.
flag__is_skip_hidden:
    .byte 0

// Direction of the last step or hop.
data__hop_direction_x:
    .byte 0
data__hop_direction_y:
    .byte 0
