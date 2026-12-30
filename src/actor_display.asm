#importonce
.filenamespace actor_display
//----------------------------------------------------------------------------------------------------------------------
// Pictures of the entities
// Turns places in the world into slots of the sprite list.
//----------------------------------------------------------------------------------------------------------------------

//----------------------------------------------------------------------------------------------------------------------
// Turns a place in the world into a slot's place on the screen.
// Requires:
// - x_lo, x_hi, y_lo, y_hi: the place, indexed with X
// - data__view_x_lo to data__view_y_hi: from set_view
// - Y: slot
//----------------------------------------------------------------------------------------------------------------------
.macro project(x_lo, x_hi, y_lo, y_hi) {
    lda y_lo,x
    sec
    sbc data__view_y_lo
    sta data__slot_y_list,y
    lda y_hi,x
    sbc data__view_y_hi
    bne !hide+
    lda data__slot_y_list,y
    cmp #67
    bcc !hide+
    cmp #246
    bcs !hide+
    lda x_lo,x
    sec
    sbc data__view_x_lo
    sta data__slot_x_lo_list,y
    lda x_hi,x
    sbc data__view_x_hi
    sta data__slot_x_hi_list,y
    beq !left+
    cmp #1
    bne !hide+
    lda data__slot_x_lo_list,y
    cmp #88
    bcs !hide+
    rts
!left:
    lda data__slot_x_lo_list,y
    cmp #8
    bcc !hide+
    rts
!hide:
    lda #SLOT_HIDDEN
    sta data__slot_y_list,y
    rts
}

//----------------------------------------------------------------------------------------------------------------------
// Puts an entity into a slot.
// Requires:
// - X: entity
// - Y: slot
// Preserves:
// - X
// - Y
//----------------------------------------------------------------------------------------------------------------------
project_entity:
    project(data__entity_x_lo_list, data__entity_x_hi_list, data__entity_y_lo_list, data__entity_y_hi_list)

//----------------------------------------------------------------------------------------------------------------------
// Puts a place of the world into a slot.
// Requires:
// - data__probe_x_lo to data__probe_y_hi: the place
// - X: 0
// - Y: slot
// Preserves:
// - Y
//----------------------------------------------------------------------------------------------------------------------
project_place:
    project(data__probe_x_lo, data__probe_x_hi, data__probe_y_lo, data__probe_y_hi)

// Works out for project what the VIC's coordinates start from.
set_view:
    lda data__camera_x_lo
    sec
    sbc #19
    sta data__view_x_lo
    lda data__camera_x_hi
    sbc #0
    sta data__view_x_hi
    lda data__camera_y_lo
    sec
    sbc #54
    sta data__view_y_lo
    lda data__camera_y_hi
    sbc #0
    sta data__view_y_hi
    rts

// Place in the world of the VIC's point 0, 0.
data__view_x_lo:
    .byte 0
data__view_x_hi:
    .byte 0
data__view_y_lo:
    .byte 0
data__view_y_hi:
    .byte 0

// Fills all slots for the next frame, and Skip's own two sprites.
draw_actors:
    jsr set_view
    // Skip: sprites 0 and 1, not in the list
    ldx #ENTITY_SKIP
    lda data__entity_x_lo_list
    sec
    sbc data__camera_x_lo
    clc
    adc #19
    sta display.data__next_skip_list
    lda #0
    sta display.data__next_skip_list+1
    lda data__entity_x_lo_list
    sec
    sbc data__camera_x_lo
    sta temp__1
    lda data__entity_x_hi_list
    sbc data__camera_x_hi
    sta temp__2
    lda temp__1
    clc
    adc #19
    lda temp__2
    adc #0
    beq !skip+
    lda #3
    sta display.data__next_skip_list+1
!skip:
    lda skip.cnt__travel_hop            // the little hops he travels in
    and #15
    tay
    lda skip.idx__hop
    beq !skip+
    ldy #7
    cmp #skip.SHORT_HOP
    bcs !skip+
    ldy #5
    cmp #7
    bcc !skip+
    ldy #7
    cmp #24
    bcc !skip+
    ldy #10
!skip:
    lda skip.data__skip_facing
    cmp #FACING_UP
    bcs choose_up_down_picture
    tax
    lda data__side_hop_picture_list,y
    asl
    cpx #0
    beq !skip+
    clc
    adc #SPRITE_COUNT                   // mirrored frames come in the same order
!skip:
    jmp set_skip_picture
choose_up_down_picture:
    php
    lda data__front_hop_picture_list,y
    asl
    plp
    beq !skip+
    clc
    adc #SPRITE_SKIP_DOWN_0_LINE-SPRITE_SKIP_UP_0_LINE
!skip:
    clc
    adc #SPRITE_SKIP_UP_0_LINE
set_skip_picture:
    clc
    adc #[SPRITE_PICTURES-VIC_BANK]/64
    sta display.data__next_skip_list+3
    adc #1
    sta display.data__next_skip_list+4
    lda skip.data__skip_height
    ldx skip.idx__hop
    bne !skip+
    lda data__hop_lift_list,y
!skip:
    sta temp__4
    lda data__entity_y_lo_list
    sec
    sbc data__camera_y_lo
    clc
    adc #54
    sec
    sbc temp__4
    sta display.data__next_skip_list+2
    lda skip.cnt__hurt
    and #4
    ora skip.flag__is_skip_hidden
    beq !skip+
    lda #255
    sta display.data__next_skip_list+2
!skip:
    ldy #SLOT_SHADOW                    // his shadow stays on the ground
    lda skip.idx__hop
    bne !skip+
    lda #SLOT_HIDDEN
    sta data__slot_y_list+SLOT_SHADOW
    jmp draw_ranger
!skip:
    ldx #ENTITY_SKIP
    jsr project_entity
    lda #SPRITE_SHADOW
    sta data__slot_picture_list+SLOT_SHADOW
    lda #0
    sta data__slot_color_list+SLOT_SHADOW
    sta flag__is_slot_multicolor_list+SLOT_SHADOW
draw_ranger:
    ldx #ENTITY_RANGER
    ldy #SLOT_RANGER
    jsr project_entity
    jsr hide_in_dark
    lda mine.flag__is_in_mine           // he only stands for the way out until he is led
    beq !skip+
    lda game_flow.state__phase
    cmp #PHASE_ESCORT
    beq !skip+
    lda #SLOT_HIDDEN
    sta data__slot_y_list+SLOT_RANGER
!skip:
    ldy #0
    lda ranger.flag__is_ranger_walking
    beq !skip+
    lda cnt__frame
    lsr
    lsr
    lsr
    and #3
    tay
!skip:
    lda data__walk_picture_list,y
    ldx flag__is_entity_facing_right_list+ENTITY_RANGER
    beq !skip+
    clc
    adc #mirrored(SPRITE_RANGER_0)-SPRITE_RANGER_0
!skip:
    clc
    adc #SPRITE_RANGER_0
    sta data__slot_picture_list+SLOT_RANGER
    lda #YELLOW
    sta data__slot_color_list+SLOT_RANGER
    lda #1
    sta flag__is_slot_multicolor_list+SLOT_RANGER
    lda ranger.cnt__ranger_winded
    and #4
    beq !skip+
    lda #SLOT_HIDDEN
    sta data__slot_y_list+SLOT_RANGER
!skip:
    // the person in trouble, borrowing the place of an entity
    jsr draw_patient
    jsr draw_sign
    jsr draw_enemies
    ldx #ENTITY_BULLET
    ldy #SLOT_BULLET
draw_bullet:
    lda data__entity_kind_list,x
    bne !skip+
    lda #SLOT_HIDDEN
    sta data__slot_y_list,y
    bne finish_drawn_bullet
!skip:
    jsr project_entity
    lda #SPRITE_BULLET
    sta data__slot_picture_list,y
    lda #YELLOW
    sta data__slot_color_list,y
    lda #0
    sta flag__is_slot_multicolor_list,y
finish_drawn_bullet:
    iny
    inx
    cpx #ENTITY_COUNT
    bne draw_bullet
    jmp bonus.draw_extras

// Picture for each of the 16 steps of a little hop, seen from the side and from the front.
data__side_hop_picture_list:
    .byte 0,1,1,2,2,3,3,3,3,3,4,4,4,1,1,0
data__front_hop_picture_list:
    .byte 0,1,1,2,2,2,2,2,2,2,2,2,1,1,0,0

// Height of each step of a little hop, in pixels.
data__hop_lift_list:
    .byte 0,0,0,3,5,7,8,8,8,7,5,3,1,0,0,0

// Pictures of the ranger's walk.
data__walk_picture_list:
    .byte 0,1,0,2

// Puts the patient into a slot until the chopper has taken them.
draw_patient:
    lda game_flow.state__patient
    cmp #PATIENT_IS_ABOARD
    beq !hide+
    ora mine.flag__is_in_mine           // still down there, while Skip is not?
    bne !skip+
    lda game_flow.idx__mission
    cmp #MISSION_MINE
    bne !skip+
!hide:
    lda #SLOT_HIDDEN
    sta data__slot_y_list+SLOT_PATIENT
    rts
!skip:
    lda game_flow.data__patient_x
    sta data__probe_x_lo
    lda game_flow.data__patient_x+1
    sta data__probe_x_hi
    lda game_flow.data__patient_y
    sta data__probe_y_lo
    lda game_flow.data__patient_y+1
    sta data__probe_y_hi
    ldx #0
    ldy #SLOT_PATIENT
    jsr project_place
    jsr hide_in_dark
    ldx game_flow.idx__mission
    lda cnt__frame
    lsr
    lsr
    lsr
    lsr
    and game_flow.data__patient_animation_list,x
    clc
    adc game_flow.data__patient_picture_list,x
    sta data__slot_picture_list+SLOT_PATIENT
    lda game_flow.data__patient_color_list,x
    sta data__slot_color_list+SLOT_PATIENT
    lda #1
    sta flag__is_slot_multicolor_list+SLOT_PATIENT
    rts

//----------------------------------------------------------------------------------------------------------------------
// Puts the sign that shows the way into a slot: HELP toward the patient, an arrow toward the ranger.
// Notes:
// - It stands over its target, or at the edge of the screen in that direction.
//----------------------------------------------------------------------------------------------------------------------
draw_sign:
    lda game_flow.state__patient
    ora speech.flag__is_talking
    beq !skip+
    lda #SLOT_HIDDEN
    sta data__slot_y_list+SLOT_SIGN
    rts
!skip:
    ldx #ENTITY_SKIP
    lda game_flow.state__phase
    cmp #PHASE_FETCH
    beq draw_arrow
    lda ranger.flag__is_ranger_left_behind
    bne draw_arrow
    jsr game_flow.aim_at_patient
    jsr movement.look_at_target
    lda #SPRITE_HELP
    sta data__slot_picture_list+SLOT_SIGN
    lda #WHITE
    sta data__slot_color_list+SLOT_SIGN
    ldx #SLOT_SIGN
    jmp place_sign
draw_arrow:
    jsr game_flow.aim_at_ranger
    ldx #ENTITY_SKIP
    jsr movement.look_at_target
    lda #YELLOW
    sta data__slot_color_list+SLOT_SIGN
    lda data__distance_y                // eight ways: drop the short side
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
    lda data__direction_y
    clc
    adc #1
    sta temp__1
    asl
    adc temp__1
    sec
    adc data__direction_x               // three arrows to a row
    tay
    lda data__arrow_picture_list,y
    sta data__slot_picture_list+SLOT_SIGN
    ldx #SLOT_SIGN
    // fall through

//----------------------------------------------------------------------------------------------------------------------
// Stands a sign over the target, or at the edge of the screen in its direction.
// Requires:
// - X: slot
// - data__target_x_lo to data__target_y_hi
//----------------------------------------------------------------------------------------------------------------------
place_sign:
    lda #0
    sta flag__is_slot_multicolor_list,x
    lda data__target_x_lo
    sec
    sbc data__camera_x_lo
    sta temp__1
    lda data__target_x_hi
    sbc data__camera_x_hi
    sta temp__2
    lda temp__1
    clc
    adc #19
    sta temp__1
    lda temp__2
    adc #0
    bmi set_sign_left
    beq limit_sign_left
    cmp #1
    bne limit_sign_right
    lda temp__1
    cmp #52
    bcc set_sign_x_hi_1
limit_sign_right:
    lda #52
    sta temp__1
set_sign_x_hi_1:
    lda #1
    bne set_sign_x
limit_sign_left:
    lda temp__1
    cmp #36
    bcs !skip+
set_sign_left:
    lda #36
    sta temp__1
!skip:
    lda #0
set_sign_x:
    sta data__slot_x_hi_list,x
    lda temp__1
    sta data__slot_x_lo_list,x
    lda data__target_y_lo
    sec
    sbc data__camera_y_lo
    sta temp__1
    lda data__target_y_hi
    sbc data__camera_y_hi
    sta temp__2
    lda temp__1
    clc
    adc #32
    sta temp__1
    lda temp__2
    adc #0
    bmi set_sign_top
    bne set_sign_bottom
    lda temp__1
    cmp #78
    bcc set_sign_top
    cmp #218
    bcc set_sign_y
set_sign_bottom:
    lda #218
    bne set_sign_y
set_sign_top:
    lda #78
set_sign_y:
    sta temp__1
    lda cnt__frame                      // it bobs
    lsr
    lsr
    and #7
    tay
    lda data__bob_list,y
    clc
    adc temp__1
    sta data__slot_y_list,x
    rts

// Pixels the sign moves up and down.
data__bob_list:
    .byte 0,1,2,3,3,2,1,0

// Picture of the arrow for the three rows of three directions.
data__arrow_picture_list:
    .byte SPRITE_ARROW_5, SPRITE_ARROW_6, SPRITE_ARROW_7
    .byte SPRITE_ARROW_4, SPRITE_ARROW_6, SPRITE_ARROW_0
    .byte SPRITE_ARROW_3, SPRITE_ARROW_2, SPRITE_ARROW_1

//----------------------------------------------------------------------------------------------------------------------
// Puts the enemies into their slots.
// Notes:
// - A chopper is two sprites side by side; the second one uses SLOT_TAIL.
//----------------------------------------------------------------------------------------------------------------------
draw_enemies:
    lda #SLOT_HIDDEN
    sta data__slot_y_list+SLOT_TAIL
    ldx #ENTITY_ENEMY
draw_enemy:
    txa
    clc
    adc #SLOT_ENEMY-ENTITY_ENEMY
    tay
    lda data__entity_kind_list,x
    bne !skip+
    lda #SLOT_HIDDEN
    sta data__slot_y_list,y
    jmp finish_drawn_enemy
!skip:
    jsr project_entity
    lda data__entity_kind_list,x
    cmp #KIND_CHOPPER
    bne !skip+
    jmp draw_chopper
!skip:
    cmp #KIND_PUFF
    beq draw_puff
    jsr check_dark
    bcs draw_eyes
    lda data__entity_kind_list,x
    stx temp__kept_1
    tax
    lda data__enemy_color_list,x
    sta data__slot_color_list,y
    lda cnt__frame
    lsr
    lsr
    and data__enemy_animation_list,x
    clc
    adc data__enemy_picture_list,x
    sta temp__1
    sty temp__2
    ldy temp__kept_1
    lda flag__is_entity_facing_right_list,y
    beq !skip+
    lda temp__1
    clc
    adc data__enemy_mirror_offset_list,x
    sta temp__1
!skip:
    ldy temp__2
    lda temp__1
    sta data__slot_picture_list,y
    lda #1
    sta flag__is_slot_multicolor_list,y
    ldx temp__kept_1
    jmp finish_drawn_enemy
draw_eyes:
    lda data__entity_kind_list,x
    cmp #KIND_TUCKER
    bcc !skip+
    lda #SLOT_HIDDEN                    // food has no eyes
    sta data__slot_y_list,y
    jmp finish_drawn_enemy
!skip:
    lda #SPRITE_EYES
    sta data__slot_picture_list,y
    lda #YELLOW
    sta data__slot_color_list,y
    lda #0
    sta flag__is_slot_multicolor_list,y
    jmp finish_drawn_enemy
draw_puff:
    lda #WHITE
    sta data__slot_color_list,y
    lda #0
    sta flag__is_slot_multicolor_list,y
    lda cnt__entity_time_list,x
    lsr
    lsr
    sta temp__1
    lda state__entity_list,x
    cmp #AWARD_SPLASH
    beq draw_splash
    cmp #AWARD_NONE
    beq !dust+
    lda temp__1
    cmp #3
    bcs draw_points
!dust:
    lda temp__1
    cmp #3
    bcc !skip+
    lda #2
!skip:
    clc
    adc #SPRITE_PUFF_0
    bne set_puff_picture
draw_splash:
    lda temp__1
    lsr
    clc
    adc #SPRITE_SPLASH_0
    bne set_puff_picture
draw_points:
    asl                                 // they rise, from above Skip's head on
    adc #18
    sta temp__1
    lda data__slot_y_list,y
    cmp #SLOT_HIDDEN
    beq !skip+
    sec
    sbc temp__1
    cmp #67                             // but not into the panel
    bcs !next+
    lda #67
!next:
    sta data__slot_y_list,y
!skip:
    lda state__entity_list,x
    clc
    adc #SPRITE_POINTS_100
set_puff_picture:
    sta data__slot_picture_list,y
finish_drawn_enemy:
    inx
    cpx #ENTITY_BULLET
    beq !return+
    jmp draw_enemy
!return:
    rts
draw_chopper:
    // two sprites side by side; the front one leads
    lda cnt__frame
    lsr
    and #1
    sta temp__1
    lda flag__is_entity_facing_right_list,x
    bne !skip+
    lda temp__1
    clc
    adc #SPRITE_CHOPPER_FRONT_0
    sta data__slot_picture_list,y
    adc #SPRITE_CHOPPER_REAR_0-SPRITE_CHOPPER_FRONT_0
    sta data__slot_picture_list+SLOT_TAIL
    jmp !next+
!skip:
    lda temp__1
    clc
    adc #mirrored(SPRITE_CHOPPER_REAR_0)
    sta data__slot_picture_list,y
    lda temp__1
    clc
    adc #mirrored(SPRITE_CHOPPER_FRONT_0)
    sta data__slot_picture_list+SLOT_TAIL
!next:
    lda #RED
    sta data__slot_color_list,y
    lda state__entity_list,x
    bpl !skip+
    lda #YELLOW
    sta data__slot_color_list,y
!skip:
    lda data__slot_color_list,y
    sta data__slot_color_list+SLOT_TAIL
    lda #1
    sta flag__is_slot_multicolor_list,y
    sta flag__is_slot_multicolor_list+SLOT_TAIL
    lda data__slot_x_lo_list,y
    clc
    adc #24
    sta data__slot_x_lo_list+SLOT_TAIL
    lda data__slot_x_hi_list,y
    adc #0
    sta data__slot_x_hi_list+SLOT_TAIL
    beq !skip+
    lda data__slot_x_lo_list+SLOT_TAIL
    cmp #88
    bcs finish_drawn_enemy
!skip:
    lda data__slot_y_list,y
    sta data__slot_y_list+SLOT_TAIL
    jmp finish_drawn_enemy

//----------------------------------------------------------------------------------------------------------------------
// Finds out whether a slot is outside the light at night.
// Requires:
// - Y: slot
// Preserves:
// - X
// - Y
// Mutates:
// - C: set when it is dark there
//----------------------------------------------------------------------------------------------------------------------
check_dark:
    lda light.flag__is_night
    beq !light+
    stx temp__1
    lda data__slot_x_hi_list,y
    bne !dark+
    lda data__slot_x_lo_list,y          // the column of its middle
    sec
    sbc #24-12
    bcc !dark+
    lsr
    lsr
    lsr
    tax
    lda data__slot_y_list,y             // the row of its middle
    sec
    sbc #50+16-10
    bcc !dark+
    lsr
    lsr
    lsr
    cmp data__circle_top_list,x
    bcc !dark+
    cmp data__circle_bottom_list,x
    ldx temp__1
    rts
!dark:
    ldx temp__1
    sec
    rts
!light:
    clc
    rts

//----------------------------------------------------------------------------------------------------------------------
// Takes a slot off the screen when it is in the dark.
// Requires:
// - Y: slot
// Preserves:
// - X
// - Y
//----------------------------------------------------------------------------------------------------------------------
hide_in_dark:
    jsr check_dark
    bcc !return+
    lda #SLOT_HIDDEN
    sta data__slot_y_list,y
!return:
    rts

// For each kind of enemy: first picture, number of pictures less one, and color.
data__enemy_picture_list:
    .byte 0, SPRITE_DINGO_0, SPRITE_SNAKE_0, SPRITE_SPIDER_0, SPRITE_POACHER_0, 0, SPRITE_EMU_0, SPRITE_TUCKER, SPRITE_TEA
data__enemy_animation_list:
    .byte 0, 3, 1, 1, 1, 0, 1, 0, 0
data__enemy_color_list:
    .byte 0, YELLOW, LIGHT_GREEN, LIGHT_GRAY, RED, 0, LIGHT_GRAY, RED, LIGHT_GRAY

// Distance from the pictures that look left to the mirrored ones.
data__enemy_mirror_offset_list:
    .byte 0, mirrored(SPRITE_DINGO_0)-SPRITE_DINGO_0, mirrored(SPRITE_SNAKE_0)-SPRITE_SNAKE_0, 0
    .byte mirrored(SPRITE_POACHER_0)-SPRITE_POACHER_0, 0, SPRITE_EMU_RIGHT_0-SPRITE_EMU_0, 0, 0
