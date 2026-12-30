#importonce
.filenamespace enemies
//----------------------------------------------------------------------------------------------------------------------
// Enemies
// Dingoes, snakes, spiders, poachers and their chopper: where they come from, how they think, what they touch.
//----------------------------------------------------------------------------------------------------------------------

// Removes every enemy and bullet.
clear_enemies:
    ldx #ENEMY_COUNT+BULLET_COUNT-1
    lda #0
!loop:
    sta data__entity_kind_list+ENTITY_ENEMY,x
    dex
    bpl !loop-
    sta cnt__pack_to_come
    sta cnt__emus_to_come
    rts

//----------------------------------------------------------------------------------------------------------------------
// Lets the next enemy come in at an edge of the screen when it is time.
// Notes:
// - A hurt Skip may find bush tucker instead.
// - A pack of dingoes comes one after the other from the same side.
//----------------------------------------------------------------------------------------------------------------------
spawn_enemy:
    lda cnt__emus_to_come               // nobody gets in the way of a stampede
    bne return_from_spawn_enemy
    dec cnt__spawn_delay
    beq !skip+
return_from_spawn_enemy:
    rts
!skip:
    ldx game_flow.idx__mission
    lda game_flow.data__mission_spawn_delay_list,x
    ldy game_flow.state__phase
    cpy #PHASE_ESCORT
    bne !next+
    lsr                                 // five eighths of it while the ranger is led
    sta temp__1
    lsr
    lsr
    adc temp__1
!next:
    sta cnt__spawn_delay
    lda game_flow.data__mission_enemy_limit_list,x
    cpy #PHASE_ESCORT                   // and more at once
    bne !skip+
    lda game_flow.data__escort_enemy_limit_list,x
!skip:
    sec                                 // fewer for somebody who has already lost lives here
    sbc game_flow.cnt__lost_lives
    bcc !few+
    cmp #ENEMIES_MIN
    bcs !skip+
!few:
    lda #ENEMIES_MIN
!skip:
    sta temp__3
    ldx #ENEMY_COUNT-1                  // count them and find a free place
    ldy #$FF
!loop:
    lda data__entity_kind_list+ENTITY_ENEMY,x
    beq !skip+
    dec temp__3
    jmp !next+
!skip:
    txa
    tay
!next:
    dex
    bpl !loop-
    cpy #$FF
    beq return_from_spawn_enemy
    lda temp__3
    beq return_from_spawn_enemy
    bmi return_from_spawn_enemy
    tya
    clc
    adc #ENTITY_ENEMY
    sta idx__entity
    lda cnt__pack_to_come               // the rest of a pack comes from the same side
    beq choose_enemy
    dec cnt__pack_to_come
    lda #KIND_DINGO
    sta data__spawn_kind
    lda data__spawn_side
    jmp place_enemy
choose_enemy:
    lda mine.flag__is_in_mine
    beq !skip+
    jmp mine.spawn_in_mine
!skip:
    jsr movement.get_random
    and #3
    bne !skip+
    lda game_flow.cnt__hearts           // a hurt Skip may find some bush tucker
    cmp #HEARTS_MAX
    bcs !skip+
    lda #KIND_TUCKER
    bne check_chopper
!skip:
    jsr movement.get_random
    and #15
    bne !skip+
    lda game_flow.cnt__time_left        // and somebody has left the billy on when time is short
    cmp #STAR_STEPS
    bcs !skip+
    lda #KIND_TEA
    bne check_chopper
!skip:
    jsr movement.get_random
    and #7
    sta temp__1
    lda game_flow.idx__mission
    asl
    asl
    asl
    ora temp__1
    tay
    lda game_flow.data__mission_enemy_mix_list,y
check_chopper:
    sta data__spawn_kind
    cmp #KIND_CHOPPER                   // one chopper is enough
    bne choose_side
    ldx #ENEMY_COUNT-1
!loop:
    lda data__entity_kind_list+ENTITY_ENEMY,x
    cmp #KIND_CHOPPER
    bne !skip+
    rts
!skip:
    dex
    bpl !loop-
choose_side:
    lda data__spawn_kind
    cmp #KIND_DINGO
    bne !skip+
    ldx game_flow.idx__mission
    ldy game_flow.data__mission_pack_size_list,x
    dey
    sty cnt__pack_to_come
!skip:
    jsr movement.get_random
    and #3
    sta data__spawn_side
place_enemy:
    ldx idx__entity
    cmp #2
    bcs place_above_or_below
    tay                                 // left or right edge, somewhere along it
    jsr movement.get_random
    and #127
    clc
    adc #24
    adc data__camera_y_lo
    sta data__entity_y_lo_list,x
    lda data__camera_y_hi
    adc #0
    sta data__entity_y_hi_list,x
    lda data__camera_x_lo
    clc
    adc data__spawn_x_lo_list,y
    sta data__entity_x_lo_list,x
    lda data__camera_x_hi
    adc data__spawn_x_hi_list,y
    sta data__entity_x_hi_list,x
    jmp check_place
place_above_or_below:
    and #1
    tay
    jsr movement.get_random
    clc
    adc #24
    bcc !skip+
    lda #255
    clc
!skip:
    adc data__camera_x_lo
    sta data__entity_x_lo_list,x
    lda data__camera_x_hi
    adc #0
    sta data__entity_x_hi_list,x
    lda data__camera_y_lo
    clc
    adc data__spawn_y_lo_list,y
    sta data__entity_y_lo_list,x
    lda data__camera_y_hi
    adc data__spawn_y_hi_list,y
    sta data__entity_y_hi_list,x
check_place:
    lda data__spawn_kind
    cmp #KIND_CHOPPER
    beq set_up_enemy
    jsr movement.get_tile_under
    and #TILE_FREE+TILE_GRASS
    bne set_up_enemy
    lda #2                              // in a tree or in the river: somewhere else, soon
    sta cnt__spawn_delay
    lda data__spawn_kind
    cmp #KIND_DINGO
    bne !return+
    inc cnt__pack_to_come
!return:
    rts

// Gives a new enemy its kind and a clean slate.
set_up_enemy:
    lda #0
    sta data__entity_speed_x_lo_list,x
    sta data__entity_speed_x_hi_list,x
    sta data__entity_speed_y_lo_list,x
    sta data__entity_speed_y_hi_list,x
    sta cnt__entity_detour_list,x
    sta state__entity_list,x
    sta cnt__entity_time_list,x
    txa
    sta cnt__entity_think_delay_list,x
    lda data__spawn_kind
    sta data__entity_kind_list,x
    cmp #KIND_DINGO
    bne !return+
    lda cnt__pack_to_come
    beq !return+
    lda #9
    sta cnt__spawn_delay
!return:
    rts

// Distance from the camera to the left and right edge where enemies appear.
data__spawn_x_lo_list:
    .byte <[-20], <324
data__spawn_x_hi_list:
    .byte >[-20], >324

// The same for the top and bottom edge.
data__spawn_y_lo_list:
    .byte <[-6], <196
data__spawn_y_hi_list:
    .byte >[-6], >196

// Not zero when an enemy has thought in this frame, or when nobody may.
flag__has_one_thought:
    .byte 0

// Frames until the next enemy comes.
cnt__spawn_delay:
    .byte 0

// Kind of the enemy that comes in.
data__spawn_kind:
    .byte 0

// Edge it comes from: 0 left, 1 right, 2 top, 3 bottom.
data__spawn_side:
    .byte 0

// Dingoes of the pack still to come.
cnt__pack_to_come:
    .byte 0

// Moves every enemy for one frame.
move_enemies:
    lda display.flag__is_frame_busy
    sta flag__has_one_thought
    jsr think_as_pack
    ldx #ENTITY_ENEMY
move_next_enemy:
    stx idx__entity
    lda data__entity_kind_list,x
    beq finish_enemy
    jsr move_enemy
finish_enemy:
    ldx idx__entity
    inx
    cpx #ENTITY_BULLET
    bne move_next_enemy
    rts

//----------------------------------------------------------------------------------------------------------------------
// Moves one enemy: what it touches, what it thinks, one step.
// Requires:
// - A: its kind
// - X: entity
// Notes:
// - It looks at Skip in one frame and at the ranger in the next.
// - Each thinks every eighth frame, and they take turns.
//----------------------------------------------------------------------------------------------------------------------
move_enemy:
    cmp #KIND_PUFF
    bne !skip+
    inc cnt__entity_time_list,x
    ldy state__entity_list,x
    lda data__puff_frames_list,y
    cmp cnt__entity_time_list,x
    bcs return_from_move_enemy
    lda #0
    sta data__entity_kind_list,x
return_from_move_enemy:
    rts
!skip:
    txa                                 // who does it touch? Skip in one frame, the ranger in the next
    eor cnt__frame
    lsr
    bcs check_ranger
    lda cnt__entity_think_delay_list,x  // the full look also finds those that are too far behind
    beq !look+
    lda data__entity_x_lo_list,x
    sec
    sbc data__entity_x_lo_list+ENTITY_SKIP
    clc
    adc #BITE_X
    cmp #2*BITE_X
    bcs !next+
!look:
    jsr touch_skip
!next:
    ldx idx__entity
    lda data__entity_kind_list,x
    beq return_from_move_enemy
    cmp #KIND_TUCKER                    // food and dust do not move
    bcs return_from_move_enemy
    bcc think
check_ranger:
    lda data__entity_kind_list,x
    cmp #KIND_TUCKER
    bcs return_from_move_enemy
    lda data__entity_x_lo_list,x
    sec
    sbc data__entity_x_lo_list+ENTITY_RANGER
    clc
    adc #BITE_X
    cmp #2*BITE_X
    bcs think
    jsr touch_ranger
think:
    ldx idx__entity
    lda cnt__entity_detour_list,x
    beq !skip+
    dec cnt__entity_detour_list,x
    jmp step_enemy
!skip:
    lda cnt__entity_think_delay_list,x  // each thinks every eighth frame, not all at once
    beq !skip+
    dec cnt__entity_think_delay_list,x
    jmp step_enemy
!skip:
    lda flag__has_one_thought           // one a frame, or a pack would think all at once
    bne step_enemy
    inc flag__has_one_thought
    lda #7
    sta cnt__entity_think_delay_list,x
    lda data__entity_kind_list,x
    asl
    tay
    lda ptr__think_list_fn-2,y
    sta ptr__work_1
    lda ptr__think_list_fn-1,y
    sta ptr__work_1+1
    jsr call_think_routine
    ldx idx__entity
    lda data__entity_speed_x_hi_list,x
    ora data__entity_speed_x_lo_list,x
    beq step_enemy
    lda data__entity_speed_x_hi_list,x
    asl
    lda #0
    rol
    eor #1
    sta flag__is_entity_facing_right_list,x
step_enemy:
    ldx idx__entity
    jsr movement.glide_entity
    beq !skip+
    rts
!skip:
    jsr movement.take_entity_speed
    ldy #TILE_LOW+TILE_WATER+TILE_TALL
    lda data__entity_kind_list,x
    cmp #KIND_CHOPPER
    bcc !skip+
    ldy #0                              // it flies, and nothing stops an emu
!skip:
    sty param__blocking_tiles
    jsr movement.move_entity
    lda flag__was_stopped_x
    ora flag__was_stopped_y
    bne !skip+
    jmp return_from_move_enemy
!skip:
    lda #<SPEED_DETOUR
    sta data__speed_lo
    lda #>SPEED_DETOUR
    sta data__speed_hi
    jmp movement.go_round

// Jumps to the routine in ptr__work_1.
call_think_routine:
    jmp (ptr__work_1)

// How each kind of enemy thinks, from KIND_DINGO to KIND_EMU.
ptr__think_list_fn:
    .word think_dingo, think_snake, think_spider, think_poacher, think_chopper, return_from_touch_skip

//----------------------------------------------------------------------------------------------------------------------
// Looks at Skip from an entity.
// Requires:
// - X: entity
// Preserves:
// - X
// Mutates:
// - data__direction_x, data__direction_y, data__distance_x, data__distance_y: as in look_at_target
//----------------------------------------------------------------------------------------------------------------------
look_at_skip:
    ldy #ENTITY_SKIP
    jsr game_flow.aim_at_entity
    jmp movement.look_at_target

//----------------------------------------------------------------------------------------------------------------------
// Lets an enemy bite Skip, or Skip land on its head, or eat it when it is bush tucker.
// Requires:
// - X: entity
// Notes:
// - An enemy that is too far behind is removed.
//----------------------------------------------------------------------------------------------------------------------
touch_skip:
    jsr look_at_skip
    lda data__distance_x
    cmp #255
    beq remove_lost_enemy
    lda data__distance_y
    cmp #210
    bcs remove_lost_enemy
    lda data__distance_x
    cmp #12
    bcs return_from_touch_skip
    lda data__distance_y
    cmp #10
    bcs return_from_touch_skip
    lda data__entity_kind_list,x
    cmp #KIND_TUCKER
    beq eat_tucker
    cmp #KIND_TEA
    beq drink_tea
    cmp #KIND_CHOPPER
    beq return_from_touch_skip
    lda skip.idx__hop
    bne !skip+
    lda skip.cnt__hurt
    bne return_from_touch_skip
    lda data__entity_kind_list,x
    cmp #KIND_EMU                       // an emu just runs on
    beq !next+
    jsr back_off
!next:
    jmp skip.hurt_skip
!skip:
    cmp #16                             // coming down on its head
    bcc return_from_touch_skip
    lda skip.data__skip_height
    cmp #15
    bcs return_from_touch_skip
    jsr skip.bounce_on                  // Y = what this one is worth
    ldx idx__entity
    // fall through

//----------------------------------------------------------------------------------------------------------------------
// Turns an enemy into a puff of dust, then into the points it was worth.
// Requires:
// - X: entity
// - Y: place of the points in data__award_list
// Preserves:
// - X
//----------------------------------------------------------------------------------------------------------------------
knock_out:
    lda #KIND_PUFF
    sta data__entity_kind_list,x
    tya
    sta state__entity_list,x
    lda #0
    sta cnt__entity_time_list,x
    stx temp__4
    jsr panel.add_award
    ldx temp__4
    // fall through
return_from_touch_skip:
    rts
remove_lost_enemy:
    lda #0                              // too far behind
    sta data__entity_kind_list,x
    rts
eat_tucker:
    lda #0
    sta data__entity_kind_list,x
    lda #SOUND_CALL
    jsr sound.play_sound
    lda #HEARTS_MAX
    sta game_flow.cnt__hearts
    jsr panel.draw_hearts
    ldx #MESSAGE_TUCKER
    jmp panel.show_message
drink_tea:
    lda #0
    sta data__entity_kind_list,x
    lda #SOUND_CALL
    jsr sound.play_sound
    lda game_flow.cnt__time_left
    clc
    adc #TEA_STEPS
    sta game_flow.cnt__time_left        // it only turns up when that much fits in
    jsr panel.draw_time_bar
    ldx #MESSAGE_TEA
    jmp panel.show_message

//----------------------------------------------------------------------------------------------------------------------
// Lets a mob of emus run across the screen, once in a mission: hard to avoid, and good to hop along on.
// Notes:
// - It comes while Skip is on his way to the ranger. A row without trees and water has to be found for it first.
// - All other animals are gone at once. Who would stay?
//----------------------------------------------------------------------------------------------------------------------
run_stampede:
    lda cnt__emus_to_come
    beq !skip+
    jmp let_emu_come
!skip:
    lda game_flow.state__phase
    cmp #PHASE_FETCH
    bne !return+
    lda mine.flag__is_in_mine
    bne !return+
    lda cnt__stampede_delay             // 0: it has been
    beq !return+
    cmp #1
    beq find_stampede_row
    dec cnt__stampede_delay
!return:
    rts
find_stampede_row:
    lda cnt__frame                      // one row in a frame: his own, then those around it
    and #7
    tay
    lda data__stampede_row_list,y
    clc
    adc data__entity_y_lo_list+ENTITY_SKIP
    sta data__stampede_y
    sta data__probe_y_lo
    lda data__entity_y_hi_list+ENTITY_SKIP
    adc #0
    sta data__stampede_y+1
    sta data__probe_y_hi
    lda data__camera_x_lo
    sta data__probe_x_lo
    lda data__camera_x_hi
    sta data__probe_x_hi
    ldx #20                             // tiles across the screen
!loop:
    jsr movement.get_tile_nature
    and #TILE_TALL+TILE_WATER
    bne !return-
    lda data__probe_x_lo
    clc
    adc #16
    sta data__probe_x_lo
    bcc !skip+
    inc data__probe_x_hi
!skip:
    dex
    bne !loop-
    stx cnt__stampede_delay
    ldx #ENTITY_BULLET-1
!loop:
    lda data__entity_kind_list,x
    beq !skip+
    lda #KIND_PUFF
    sta data__entity_kind_list,x
    lda #0
    sta cnt__entity_time_list,x
    lda #AWARD_NONE
    sta state__entity_list,x
!skip:
    dex
    cpx #ENTITY_ENEMY-1
    bne !loop-
    lda #STAMPEDE_EMUS
    sta cnt__emus_to_come
    lda #STAMPEDE_WARNING
    sta cnt__emu_delay
    jsr movement.get_random
    and #1
    sta data__spawn_side
    lda #SOUND_RUMBLE
    jsr sound.play_sound
    ldx #MESSAGE_STAMPEDE
    jmp panel.show_message
let_emu_come:
    dec cnt__emu_delay
    bne !return-
    lda #STAMPEDE_SPACING
    sta cnt__emu_delay
    dec cnt__emus_to_come
    lda cnt__emus_to_come
    clc
    adc #ENTITY_ENEMY                   // the first places: all are free by now
    tax
    // fall through

//----------------------------------------------------------------------------------------------------------------------
// Starts an emu at the edge of the screen.
// Requires:
// - X: entity
// - data__spawn_side: 0 left, 1 right
// - data__stampede_y: its row
//----------------------------------------------------------------------------------------------------------------------
place_emu:
    stx idx__entity
    lda #KIND_EMU
    sta data__spawn_kind
    jsr set_up_enemy
    lda data__stampede_y
    sta data__entity_y_lo_list,x
    lda data__stampede_y+1
    sta data__entity_y_hi_list,x
    ldy data__spawn_side
    lda data__camera_x_lo
    clc
    adc data__spawn_x_lo_list,y
    sta data__entity_x_lo_list,x
    lda data__camera_x_hi
    adc data__spawn_x_hi_list,y
    sta data__entity_x_hi_list,x
    lda data__emu_speed_lo_list,y
    sta data__entity_speed_x_lo_list,x
    lda data__emu_speed_hi_list,y
    sta data__entity_speed_x_hi_list,x
    tya
    eor #1
    sta flag__is_entity_facing_right_list,x
    rts

// Speed of an emu that comes from the left, then from the right.
data__emu_speed_lo_list:
    .byte <SPEED_EMU, <[-SPEED_EMU]
data__emu_speed_hi_list:
    .byte >SPEED_EMU, >[-SPEED_EMU]

// Rows that are tried for a stampede, in pixels below Skip.
data__stampede_row_list:
    .byte 0, 8, 0, 16, 0, 24, 0, 32

// Row of the stampede, in pixels.
data__stampede_y:
    .word 0

// Frames until the stampede of this mission, 0 when it has been.
cnt__stampede_delay:
    .byte 0

// Emus still to come, and frames until the next.
cnt__emus_to_come:
    .byte 0
cnt__emu_delay:
    .byte 0

// Frames a puff stays, by its state: with points for a while longer.
data__puff_frames_list:
    .fill AWARD_COUNT, 44
    .byte 15, 15

//----------------------------------------------------------------------------------------------------------------------
// Sends an enemy that has bitten away from its target for a second.
// Requires:
// - X: entity
// Preserves:
// - X
//----------------------------------------------------------------------------------------------------------------------
back_off:
    lda #0
    sec
    sbc data__direction_x
    sta data__direction_x
    lda #0
    sec
    sbc data__direction_y
    sta data__direction_y
    ora data__direction_x
    bne !skip+
    inc data__direction_x
!skip:
    lda #60
    sta cnt__entity_detour_list,x
    lda #<SPEED_BACK_OFF
    sta data__speed_lo
    lda #>SPEED_BACK_OFF
    sta data__speed_hi
    jmp movement.set_entity_speed

//----------------------------------------------------------------------------------------------------------------------
// Lets an enemy hit the ranger while he is led.
// Requires:
// - X: entity
//----------------------------------------------------------------------------------------------------------------------
touch_ranger:
    lda game_flow.state__phase
    cmp #PHASE_ESCORT
    bne return_from_touch_ranger
    lda data__entity_kind_list,x
    cmp #KIND_CHOPPER
    beq return_from_touch_ranger
    ldy #ENTITY_RANGER
    jsr game_flow.aim_at_entity
    jsr movement.look_at_target
    lda data__distance_x
    cmp #10
    bcs return_from_touch_ranger
    lda data__distance_y
    cmp #9
    bcs return_from_touch_ranger
    lda ranger.cnt__ranger_safe
    bne return_from_touch_ranger
    jsr back_off
    jmp ranger.hit_ranger
return_from_touch_ranger:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Decides for all dingoes together.
// Notes:
// - First they spread out: each has its own post around Skip and keeps to it while he moves, some ahead of him.
// - When all but one are at their posts, or they lose patience, they howl and close in from all sides. Then they fall
//   back and start again.
//----------------------------------------------------------------------------------------------------------------------
think_as_pack:
    lda #0
    sta temp__3
    sta temp__4
    ldx #ENTITY_BULLET-1
!loop:
    lda data__entity_kind_list,x
    cmp #KIND_DINGO
    bne !skip+
    inc temp__3
    lda state__entity_list,x            // 1 = at its post
    beq !skip+
    inc temp__4
!skip:
    dex
    cpx #ENTITY_ENEMY-1
    bne !loop-
    lda temp__3
    bne !skip+
    sta flag__is_pack_hunting
    lda #90
    sta cnt__pack_patience
    rts
!skip:
    lda flag__is_pack_hunting
    bne end_hunt
    lda temp__3                         // all but one in place is enough
    cmp #2
    bcc start_hunt                      // a dingo on its own does not wait
    sec
    sbc #1
    cmp temp__4
    beq start_hunt
    bcc start_hunt
    dec cnt__pack_patience
    bne return_from_think_as_pack
start_hunt:
    lda #1
    sta flag__is_pack_hunting
    lda #150
    sta cnt__pack_patience
    lda temp__3
    cmp #2
    bcc return_from_think_as_pack
    lda #SOUND_HOWL
    jmp sound.play_sound
end_hunt:
    dec cnt__pack_patience
    bne return_from_think_as_pack
    lda #0
    sta flag__is_pack_hunting
    lda #75
    sta cnt__pack_patience
return_from_think_as_pack:
    rts

// 0 while the dingoes take their posts, 1 while they close in.
flag__is_pack_hunting:
    .byte 0

// Frames until the pack changes its mind.
cnt__pack_patience:
    .byte 0

//----------------------------------------------------------------------------------------------------------------------
// A dingo: goes to its post, or runs at its prey.
// Requires:
// - X: entity
//----------------------------------------------------------------------------------------------------------------------
think_dingo:
    jsr aim_at_prey
    lda flag__is_pack_hunting
    bne rush_at_prey
    lda data__joystick_x                // the post moves ahead of Skip
    asl
    asl
    asl
    asl
    asl
    clc
    adc data__post_x_list-ENTITY_ENEMY,x
    jsr add_to_target_x
    lda data__joystick_y
    asl
    asl
    asl
    asl
    asl
    clc
    adc data__post_y_list-ENTITY_ENEMY,x
    jsr add_to_target_y
    jsr movement.look_at_target
    ldy #0
    lda data__distance_x
    cmp #20
    bcs !skip+
    lda data__distance_y
    cmp #20
    bcs !skip+
    iny
!skip:
    tya
    sta state__entity_list,x
    lda #<SPEED_DINGO_POST
    ldy #>SPEED_DINGO_POST
    jmp set_hunting_speed
rush_at_prey:
    jsr movement.look_at_target
    cpx #ENTITY_ENEMY+2                 // those after the ranger run straight at him
    beq run_fast
    cpx #ENTITY_ENEMY+5
    beq run_fast
    lda data__distance_x                // from further off they know the way, around walls too
    cmp #40
    bcs !skip+
    lda data__distance_y
    cmp #40
    bcc run_fast
!skip:
    jsr way.aim_along_way
run_fast:
    lda #<SPEED_DINGO_RUSH
    ldy #>SPEED_DINGO_RUSH
    // fall through

//----------------------------------------------------------------------------------------------------------------------
// Sends an enemy off, a little faster every time all missions have been played.
// Requires:
// - A, Y: speed, low and high byte
// - X: entity
//----------------------------------------------------------------------------------------------------------------------
set_hunting_speed:
    sta data__speed_lo
    sty data__speed_hi
    lda game_flow.cnt__rounds           // faster every time round
    asl
    asl
    asl
    asl
    clc
    adc data__speed_lo
    sta data__speed_lo
    bcc !skip+
    inc data__speed_hi
!skip:
    jmp movement.set_entity_speed

// Post of each dingo around Skip.
data__post_x_list:
    .byte <[-56], 56, 0, 0, <[-44], 44, 44, <[-44]
data__post_y_list:
    .byte 0, 0, <[-46], 46, 36, <[-36], 36, <[-36]

//----------------------------------------------------------------------------------------------------------------------
// Moves the target sideways.
// Requires:
// - A: pixels, signed
// Preserves:
// - X
//----------------------------------------------------------------------------------------------------------------------
add_to_target_x:
    ldy #0
    cmp #0
    bpl !skip+
    dey
!skip:
    clc
    adc data__target_x_lo
    sta data__target_x_lo
    tya
    adc data__target_x_hi
    sta data__target_x_hi
    rts

//----------------------------------------------------------------------------------------------------------------------
// Moves the target up or down.
// Requires:
// - A: pixels, signed
// Preserves:
// - X
//----------------------------------------------------------------------------------------------------------------------
add_to_target_y:
    ldy #0
    cmp #0
    bpl !skip+
    dey
!skip:
    clc
    adc data__target_y_lo
    sta data__target_y_lo
    tya
    adc data__target_y_hi
    sta data__target_y_hi
    rts

//----------------------------------------------------------------------------------------------------------------------
// Makes what an enemy hunts its target: Skip, or the ranger for every third one while he is led.
// Requires:
// - X: entity
// Preserves:
// - X
//----------------------------------------------------------------------------------------------------------------------
aim_at_prey:
    ldy #ENTITY_SKIP
    lda game_flow.state__phase
    cmp #PHASE_ESCORT
    bne !skip+
    cpx #ENTITY_ENEMY+2
    beq aim_at_led_ranger
    cpx #ENTITY_ENEMY+5
    bne !skip+
aim_at_led_ranger:
    ldy #ENTITY_RANGER
!skip:
    jmp game_flow.aim_at_entity

//----------------------------------------------------------------------------------------------------------------------
// A snake: winds along, and strikes when something comes near.
// Requires:
// - X: entity
//----------------------------------------------------------------------------------------------------------------------
think_snake:
    jsr aim_at_prey
    jsr movement.look_at_target
    lda cnt__entity_time_list,x
    beq !skip+
    dec cnt__entity_time_list,x
    cmp #5                              // the strike lasts four thoughts, the rest after it six
    bcs strike
    bcc rest_enemy
!skip:
    lda data__distance_x
    cmp #60
    bcs wind_along
    lda data__distance_y
    cmp #44
    bcs wind_along
    lda #8
    sta cnt__entity_time_list,x
strike:
    lda #<SPEED_SNAKE_STRIKE
    ldy #>SPEED_SNAKE_STRIKE
    jmp set_hunting_speed

//----------------------------------------------------------------------------------------------------------------------
// Lets an enemy lie still.
// Requires:
// - X: entity
//----------------------------------------------------------------------------------------------------------------------
rest_enemy:
    lda #0
    sta data__direction_x
    sta data__direction_y
    jmp movement.set_entity_speed

//----------------------------------------------------------------------------------------------------------------------
// The snake's slow way toward its prey.
// Requires:
// - X: entity
//----------------------------------------------------------------------------------------------------------------------
wind_along:
    lda data__distance_x
    cmp #120
    bcc !skip+
    lda #0
    sta data__direction_y
!skip:
    lda #<SPEED_SNAKE_WIND
    ldy #>SPEED_SNAKE_WIND
    jmp set_hunting_speed

//----------------------------------------------------------------------------------------------------------------------
// A spider: sits, then scuttles, more often than not toward its prey.
// Requires:
// - X: entity
//----------------------------------------------------------------------------------------------------------------------
think_spider:
    lda cnt__entity_time_list,x
    beq !skip+
    dec cnt__entity_time_list,x
    cmp #4
    bcs return_from_think_spider
    jmp rest_enemy
return_from_think_spider:
    rts
!skip:
    jsr movement.get_random
    and #3
    adc #4
    ldx idx__entity
    sta cnt__entity_time_list,x
    jsr aim_at_prey
    jsr movement.look_at_target
    jsr movement.get_random
    and #3
    bne scuttle
    jsr movement.get_random
    and #1
    tay
    lda movement.data__side_list,y
    sta data__direction_x
    jsr movement.get_random
    and #1
    tay
    lda movement.data__side_list,y
    sta data__direction_y
scuttle:
    ldx idx__entity
    lda #<SPEED_SPIDER
    ldy #>SPEED_SPIDER
    jmp set_hunting_speed

//----------------------------------------------------------------------------------------------------------------------
// A poacher: comes into range, stands, aims and fires.
// Requires:
// - X: entity
// Notes:
// - He stands still for the last moments before a shot, which is the time to hop.
//----------------------------------------------------------------------------------------------------------------------
think_poacher:
    jsr aim_at_prey
    jsr movement.look_at_target
    lda data__distance_x
    cmp #125
    bcs walk_into_range
    lda data__distance_y
    cmp #84
    bcs walk_into_range
    lda cnt__entity_time_list,x
    beq fire_at_prey
    dec cnt__entity_time_list,x
    cmp #4                              // stands still for the last moments: time to hop
    bcc stand_and_aim
    lda data__distance_y                // meanwhile he looks for a straight line
    cmp #12
    bcc stand_and_aim
    lda #0
    sta data__direction_x
    lda #<SPEED_POACHER_AIM
    ldy #>SPEED_POACHER_AIM
    jmp set_hunting_speed
stand_and_aim:
    lda data__direction_x
    pha
    jsr rest_enemy
    pla
    beq !return+
    asl
    lda #0
    rol
    eor #1
    sta flag__is_entity_facing_right_list,x
!return:
    rts
walk_into_range:
    lda #5                              // time to aim once he is there
    sta cnt__entity_time_list,x
    lda #<SPEED_POACHER
    ldy #>SPEED_POACHER
    jmp set_hunting_speed
fire_at_prey:
    lda #8
    sec
    sbc game_flow.cnt__rounds
    sta cnt__entity_time_list,x
    jsr shoot
    jmp stand_and_aim

//----------------------------------------------------------------------------------------------------------------------
// The poachers' chopper: sways above its prey and shoots down at it.
// Requires:
// - X: entity
//----------------------------------------------------------------------------------------------------------------------
think_chopper:
    jsr aim_at_prey
    lda #<[-34]
    jsr add_to_target_y
    lda cnt__frame
    and #$40
    beq !skip+
    lda #70
    bne !next+
!skip:
    lda #<[-70]
!next:
    jsr add_to_target_x
    jsr movement.look_at_target
    lda cnt__entity_time_list,x
    bne !skip+
    lda #9
    sta cnt__entity_time_list,x
    jsr aim_at_prey
    lda data__direction_x
    pha
    lda data__direction_y
    pha
    jsr movement.look_at_target
    jsr shoot
    pla
    sta data__direction_y
    pla
    sta data__direction_x
    jmp fly_chopper
!skip:
    dec cnt__entity_time_list,x
fly_chopper:
    lda #<SPEED_CHOPPER
    ldy #>SPEED_CHOPPER
    jmp set_hunting_speed

//----------------------------------------------------------------------------------------------------------------------
// Fires a bullet at the target, straight or on a diagonal, whichever is nearer.
// Requires:
// - idx__entity: who shoots
// - X: the same
// Mutates:
// - X: idx__entity
//----------------------------------------------------------------------------------------------------------------------
shoot:
    lda data__distance_y                // straight or diagonal, whichever is nearer
    asl
    bcs !skip+
    cmp data__distance_x
    bcs !skip+
    lda #0
    sta data__direction_y
!skip:
    lda data__distance_x
    asl
    bcs !skip+
    cmp data__distance_y
    bcs !skip+
    lda #0
    sta data__direction_x
!skip:
    lda data__direction_x
    ora data__direction_y
    beq return_from_shoot
    ldy #ENTITY_COUNT-1
!loop:
    lda data__entity_kind_list,y
    beq start_bullet
    dey
    cpy #ENTITY_BULLET-1
    bne !loop-
return_from_shoot:
    rts
start_bullet:
    lda data__entity_x_lo_list,x
    sta data__entity_x_lo_list,y
    lda data__entity_x_hi_list,x
    sta data__entity_x_hi_list,y
    lda data__entity_y_lo_list,x
    sta data__entity_y_lo_list,y
    lda data__entity_y_hi_list,x
    sta data__entity_y_hi_list,y
    lda #1
    sta data__entity_kind_list,y
    lda #75
    sta cnt__entity_time_list,y
    lda #<SPEED_BULLET
    sta data__speed_lo
    lda #>SPEED_BULLET
    sta data__speed_hi
    tya
    tax
    jsr movement.set_entity_speed
    lda #SOUND_SHOT
    jsr sound.play_sound
    ldx idx__entity
    rts

//----------------------------------------------------------------------------------------------------------------------
// Moves the bullets.
// Notes:
// - Rocks and bushes are cover, and Skip can hop over a bullet.
//----------------------------------------------------------------------------------------------------------------------
move_bullets:
    ldx #ENTITY_BULLET
move_next_bullet:
    lda data__entity_kind_list,x
    beq finish_bullet
    stx idx__entity
    jsr movement.take_entity_speed
    lda #TILE_TALL+TILE_LOW             // rocks and bushes are cover
    sta param__blocking_tiles
    jsr movement.move_entity
    lda flag__was_stopped_x
    ora flag__was_stopped_y
    bne remove_bullet
    dec cnt__entity_time_list,x
    beq remove_bullet
    jsr look_at_skip
    lda data__distance_x
    cmp #8
    bcs check_ranger_shot
    lda data__distance_y
    cmp #9
    bcs check_ranger_shot
    lda skip.data__skip_height          // over it
    cmp #12
    bcs check_ranger_shot
    jsr skip.hurt_skip
    jmp remove_bullet
check_ranger_shot:
    lda game_flow.state__phase
    cmp #PHASE_ESCORT
    bne finish_bullet
    ldy #ENTITY_RANGER
    jsr game_flow.aim_at_entity
    jsr movement.look_at_target
    lda data__distance_x
    cmp #7
    bcs finish_bullet
    lda data__distance_y
    cmp #9
    bcs finish_bullet
    jsr ranger.hit_ranger
remove_bullet:
    ldx idx__entity
    lda #0
    sta data__entity_kind_list,x
finish_bullet:
    inx
    cpx #ENTITY_COUNT
    bne move_next_bullet
    rts

// Shows a splash where Skip is, in the place of the first enemy.
show_splash:
    lda data__entity_x_lo_list
    sta data__entity_x_lo_list+ENTITY_ENEMY
    lda data__entity_x_hi_list
    sta data__entity_x_hi_list+ENTITY_ENEMY
    lda data__entity_y_lo_list
    sta data__entity_y_lo_list+ENTITY_ENEMY
    lda data__entity_y_hi_list
    sta data__entity_y_hi_list+ENTITY_ENEMY
    lda #KIND_PUFF
    sta data__entity_kind_list+ENTITY_ENEMY
    lda #AWARD_SPLASH
    sta state__entity_list+ENTITY_ENEMY
    lda #0
    sta cnt__entity_time_list+ENTITY_ENEMY
    rts

// The rescue chopper comes in from the right, goes down to the patient and flies away with them.
fly_patient_out:
    ldx #ENTITY_ENEMY
    lda game_flow.data__patient_x
    clc
    adc #200
    sta data__entity_x_lo_list,x
    lda game_flow.data__patient_x+1
    adc #0
    sta data__entity_x_hi_list,x
    lda game_flow.data__patient_y
    sec
    sbc #70
    sta data__entity_y_lo_list,x
    lda game_flow.data__patient_y+1
    sbc #0
    sta data__entity_y_hi_list,x
    lda #KIND_CHOPPER
    sta data__entity_kind_list,x
    lda #CHOPPER_IS_RESCUE              // not the poachers
    sta state__entity_list,x
    lda #0
    sta flag__is_entity_facing_right_list,x
    lda #100
    sta temp__kept_2
fly_in:
    lda #<[-2]
    ldy #0
    jsr move_rescue_chopper
    lda temp__kept_2
    and #1
    beq !skip+
    lda #0
    ldy #1
    jsr move_rescue_chopper
!skip:
    ldx #1
    jsr game_flow.wait_frames
    dec temp__kept_2
    bne fly_in
    ldx #40
    jsr game_flow.wait_frames
    lda #PATIENT_IS_ABOARD              // on board
    sta game_flow.state__patient
    lda #SOUND_CALL
    jsr sound.play_sound
    ldx #20
    jsr game_flow.wait_frames
    lda #110
    sta temp__kept_2
fly_out:
    lda #<[-3]
    ldy #<[-1]
    jsr move_rescue_chopper
    ldx #1
    jsr game_flow.wait_frames
    dec temp__kept_2
    bne fly_out
    jmp clear_enemies

//----------------------------------------------------------------------------------------------------------------------
// Moves the rescue chopper.
// Requires:
// - A: pixels to the right, signed
// - Y: pixels down, signed
//----------------------------------------------------------------------------------------------------------------------
move_rescue_chopper:
    sta temp__3                         // A, Y = signed pixels
    sty temp__4
    ldx #ENTITY_ENEMY
    ldy #0
    lda temp__3
    bpl !skip+
    dey
!skip:
    clc
    adc data__entity_x_lo_list,x
    sta data__entity_x_lo_list,x
    tya
    adc data__entity_x_hi_list,x
    sta data__entity_x_hi_list,x
    ldy #0
    lda temp__4
    bpl !skip+
    dey
!skip:
    clc
    adc data__entity_y_lo_list,x
    sta data__entity_y_lo_list,x
    tya
    adc data__entity_y_hi_list,x
    sta data__entity_y_hi_list,x
    rts
