#importonce
.filenamespace game_flow
//----------------------------------------------------------------------------------------------------------------------
// Main loop and game flow
// Start-up, the main loop, the eight missions, the time bar and the score at the end of a rescue.
//----------------------------------------------------------------------------------------------------------------------

BasicUpstart2(start)
    * = $0810 "Program"

//----------------------------------------------------------------------------------------------------------------------
// Runs from power-on to the title screen and never returns.
// Notes:
// - Interrupts of both CIAs are switched off: the raster is the only source from here on.
//----------------------------------------------------------------------------------------------------------------------
start:
    sei
    cld
    ldx #$FF
    txs
    lda #$7F
    sta CIAICR
    sta CI2ICR
    lda CIAICR
    lda CI2ICR
    lda #0
    sta IRQMASK
    sta EXTCOL
    sta SCROLY
    sta SPENA
    jsr startup.prepare_memory
    // fall through

// Shows the title screen and starts a game when FIRE is pressed.
show_title:
    jsr title.show_title_screen
    jsr init_game
    // fall through

// Begins the mission in idx__mission: the next one after a rescue, the same one after a lost life.
begin_mission:
    jsr start_mission
    // fall through

//----------------------------------------------------------------------------------------------------------------------
// One pass is one frame.
// Notes:
// - Moves everybody first, then finish_frame puts them into the sprite list and uses the rest of the frame for the
//   hidden screen and the way map.
//----------------------------------------------------------------------------------------------------------------------
play_loop:
    jsr display.start_frame
    jsr skip.read_joystick
    lda cnt__hit_stop
    beq !skip+
    dec cnt__hit_stop
    jmp finish_play_loop
!skip:
    jsr skip.move_skip
    jsr ranger.move_ranger
    jsr enemies.spawn_enemy
    jsr enemies.run_stampede
    jsr enemies.move_enemies
    jsr enemies.move_bullets
    jsr bonus.run_extras
    jsr run_time_bar
    jsr light.run_daylight
    jsr panel.run_message
    jsr mine.check_mine_mouth
    jsr check_goals
finish_play_loop:
    jsr display.finish_frame
    lda state__game
    beq play_loop
    cmp #GAME_OVER
    beq end_game
    jmp begin_mission
end_game:
    jsr finish_game
    jmp show_title

// Frames for which nobody moves: a landing on a head has weight.
cnt__hit_stop:
    .byte 0

// How play_loop goes on: GAME_PLAYING, GAME_NEXT_MISSION or GAME_OVER.
state__game:
    .byte 0

// Resets everything that lasts longer than a mission. Skip starts below the station door.
init_game:
    lda #LIGHT_UNKNOWN
    sta light.data__outside_light
    lda #0
    sta state__restart_phase
    sta cnt__rounds
    sta cnt__best_chain
    sta flag__was_life_lost
    sta bonus.cnt__leaves
    sta bonus.cnt__boomerang_hits
    sta data__score_list
    sta data__score_list+1
    sta data__score_list+2
    lda idx__first_mission
    sta idx__mission
    lda #HEARTS_MAX                     // and as many lives
    sta cnt__lives
    sta cnt__hearts
    lda #<DOOR_X
    sta data__restart_x
    lda #>DOOR_X
    sta data__restart_x+1
    lda #<[DOOR_Y+30]
    sta data__restart_y
    lda #>[DOOR_Y+30]
    sta data__restart_y+1
    rts

//----------------------------------------------------------------------------------------------------------------------
// Sets up the mission in idx__mission and shows it.
// Notes:
// - A mission is one person to save. After a lost life the same one starts again, beside the patient when Skip has
//   already been there, and at the station when he has already fetched the ranger.
//----------------------------------------------------------------------------------------------------------------------
start_mission:
    jsr mine.leave_mine
    lda state__restart_phase            // how far Skip had come before the life was lost
    sta state__phase
    lda #0
    sta state__game
    sta skip.idx__hop
    sta skip.cnt__hurt
    sta skip.cnt__chain
    sta cnt__hit_stop
    sta enemies.flag__is_pack_hunting
    sta state__patient
    lda #60
    sta enemies.cnt__pack_patience
    lda #120
    sta enemies.cnt__spawn_delay
    lda state__restart_phase
    bne !skip+
    jsr bonus.prepare_extras            // not after a lost life on the way back
!skip:
    ldx idx__mission
    lda data__mission_time_step_list,x
    sta param__time_step_frames
    sta cnt__time_step
    lda cnt__rounds                     // every time round the map there is less time
    asl
    asl
    sta temp__1
    lda param__time_step_frames
    sec
    sbc temp__1
    cmp #20
    bcs !skip+
    lda #20
!skip:
    sta param__time_step_frames
    lda #TIME_BAR_STEPS
    sta cnt__time_left
    lda data__patient_x_lo_list,x
    sta data__patient_x
    lda data__patient_x_hi_list,x
    sta data__patient_x+1
    lda data__patient_y_lo_list,x
    sta data__patient_y
    lda data__patient_y_hi_list,x
    sta data__patient_y+1
    ldx #ENTITY_COUNT-1
    lda #0
!loop:
    sta data__entity_kind_list,x
    sta cnt__entity_detour_list,x
    sta state__entity_list,x
    dex
    bpl !loop-
    lda data__restart_x
    sta data__entity_x_lo_list+ENTITY_SKIP
    lda data__restart_x+1
    sta data__entity_x_hi_list+ENTITY_SKIP
    lda data__restart_y
    sta data__entity_y_lo_list+ENTITY_SKIP
    lda data__restart_y+1
    sta data__entity_y_hi_list+ENTITY_SKIP
    jsr send_ranger_home
    lda idx__mission
    cmp #MISSION_MINE
    bne !skip+
    lda state__restart_phase
    cmp #PHASE_FETCH
    bne !skip+
    jsr mine.start_in_mine
!skip:
    ldy idx__mission
    cpy #6
    bcc !skip+
    ldy #0
!skip:
    lda #0
    jsr sound.init_music
    lda state__phase                    // softly while Skip is alone
    eor #PHASE_ESCORT
    sta sound.flag__is_music_quiet
    jsr ranger.reset_ranger
    jsr light.choose_daylight
    jsr light.set_light
    jsr scroll.show_place
    ldx state__phase                    // MESSAGE_HELP, MESSAGE_FETCH or MESSAGE_LEAD
    jmp panel.show_message

// Puts the ranger at the door of his station.
send_ranger_home:
    lda #<DOOR_X
    sta data__entity_x_lo_list+ENTITY_RANGER
    lda #>DOOR_X
    sta data__entity_x_hi_list+ENTITY_RANGER
    lda #<DOOR_Y
    sta data__entity_y_lo_list+ENTITY_RANGER
    lda #>DOOR_Y
    sta data__entity_y_hi_list+ENTITY_RANGER
    rts

//----------------------------------------------------------------------------------------------------------------------
// Counts the time the patient can hold on, and takes a life when it is over.
// Notes:
// - The bar has 80 steps; param__time_step_frames is how long one lasts.
// - Nothing happens when a life was lost in this very frame: one is enough.
//----------------------------------------------------------------------------------------------------------------------
run_time_bar:
    lda state__game                     // the last heart went in this very frame: one life is enough
    bne return_from_run_time_bar
    dec cnt__time_step
    bne return_from_run_time_bar
    lda param__time_step_frames
    sta cnt__time_step
    dec cnt__time_left
    jsr panel.draw_time_bar
    lda cnt__time_left
    beq lose_to_time
    cmp #HURRY_STEPS
    bne return_from_run_time_bar
    ldx #MESSAGE_HURRY
    jmp panel.show_message
lose_to_time:
    ldx #MESSAGE_LATE
    jsr panel.show_message
    jmp lose_life
return_from_run_time_bar:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Takes a life, then has the mission start again, or ends the game.
// Mutates:
// - state__game: GAME_NEXT_MISSION, or GAME_OVER without a life left
//----------------------------------------------------------------------------------------------------------------------
lose_life:
    lda #1
    sta flag__was_life_lost
    lda #TUNE_DEATH
    jsr sound.init_music
    lda #0
    sta sound.flag__is_music_quiet
    ldx #145
    jsr wait_frames
    lda #HEARTS_MAX
    sta cnt__hearts
    dec cnt__lives
    beq !skip+
    lda #GAME_NEXT_MISSION              // start_mission again, mission number unchanged
    sta state__game
    rts
!skip:
    lda #GAME_OVER
    sta state__game
    rts

//----------------------------------------------------------------------------------------------------------------------
// Notices that Skip, or the ranger, has reached the place this phase asks for, and plays the scene that follows.
// Notes:
// - Skip has to stand on the ground: nobody talks to a kangaroo in the air.
//----------------------------------------------------------------------------------------------------------------------
check_goals:
    lda state__game
    beq !skip+
    rts
!skip:
    lda skip.idx__hop                   // talk only with both feet on the ground
    beq !skip+
    rts
!skip:
    lda idx__mission                    // only when both are above the ground, or both below
    cmp #MISSION_MINE
    bne !next+
    lda state__phase
    cmp #PHASE_FETCH
    beq !skip+
    lda #1
!skip:
    eor mine.flag__is_in_mine
    bne return_from_check_goals
!next:
    lda state__phase
    beq check_patient_found
    cmp #PHASE_FETCH
    beq check_ranger_reached
    // escort: the ranger himself has to get there
    jsr aim_at_patient
    ldx #ENTITY_RANGER
    jsr movement.look_at_target
    lda data__distance_x
    cmp #42
    bcs return_from_check_goals
    lda data__distance_y
    cmp #42
    bcs return_from_check_goals
    jmp rescue_patient
return_from_check_goals:
    rts

// Phase PHASE_SEARCH: Skip looks for the patient, who tells what happened.
check_patient_found:
    jsr aim_at_patient
    ldx #ENTITY_SKIP
    jsr movement.look_at_target
    lda data__distance_x
    cmp #28
    bcs return_from_check_goals
    lda data__distance_y
    cmp #28
    bcs return_from_check_goals
    jsr enemies.clear_enemies
    lda #SOUND_FOUND
    jsr sound.play_sound
    ldx idx__mission
    lda speech.data__first_cry_list,x
    jsr speech.say_as_patient
    ldx idx__mission
    lda speech.data__second_cry_list,x
    jsr speech.say_as_patient
    lda #PHASE_FETCH
    sta state__phase
    sta state__restart_phase            // from now on a lost life leads back to here
    jsr keep_restart_place
    lda #STAMPEDE_WAIT
    sta enemies.cnt__stampede_delay
    lda #$10
    jsr panel.add_score
    ldx #MESSAGE_FETCH
    jmp panel.show_message

// Phase PHASE_FETCH: Skip looks for the ranger, who guesses what happened and comes along.
check_ranger_reached:
    jsr aim_at_ranger
    ldx #ENTITY_SKIP
    jsr movement.look_at_target
    lda data__distance_x
    cmp #26
    bcs return_from_check_goals
    lda data__distance_y
    cmp #26
    bcs return_from_check_goals
    jsr enemies.clear_enemies
    lda #SOUND_TCH
    jsr sound.play_sound
    lda #SAYING_TCH
    jsr speech.say_as_skip
    lda #SAYING_WHATS_THAT
    jsr speech.say_as_ranger
    lda #SOUND_TCH
    jsr sound.play_sound
    lda #SAYING_TCH
    jsr speech.say_as_skip
    ldx idx__mission
    lda speech.data__ranger_guess_list,x
    jsr speech.say_as_ranger
    lda #SAYING_LEAD_THE_WAY
    jsr speech.say_as_ranger
    lda #PHASE_ESCORT
    sta state__phase
    sta state__restart_phase
    jsr keep_restart_place
    lda #0
    sta sound.flag__is_music_quiet      // the tune comes up while the ranger is with us
    jsr ranger.reset_ranger
    lda #30
    sta enemies.cnt__spawn_delay
    lda #$25
    jsr panel.add_score
    ldx #MESSAGE_LEAD
    jmp panel.show_message

//----------------------------------------------------------------------------------------------------------------------
// The ranger is there: thanks, the chopper, and the time left counted as points.
// Mutates:
// - state__game: GAME_NEXT_MISSION
// - idx__mission: the next mission
// Notes:
// - Skip gets a heart back, and starts the next mission where he stands.
// - After the eighth mission the first follows again, with less time and faster dingoes, and one more life.
//----------------------------------------------------------------------------------------------------------------------
rescue_patient:
    jsr enemies.clear_enemies
    lda #PATIENT_IS_FOUND
    sta state__patient
    lda #SOUND_WIN
    jsr sound.play_sound
    lda #SAYING_GOOD_ON_YA
    jsr speech.say_as_ranger
    lda #SAYING_TA
    jsr speech.say_as_patient
    lda mine.flag__is_in_mine
    beq !skip+
    jsr mine.go_through_mouth           // the chopper cannot land down there
    lda data__patient_x                 // out in the sun, beside the ranger
    sec
    sbc #20
    sta data__patient_x
!skip:
    jsr enemies.fly_patient_out
    lda #STAR_SAVED                     // what was it worth?
    ldx cnt__time_left
    cpx #STAR_STEPS
    bcc !skip+
    ldx flag__was_life_lost             // the bar was filled up again
    bne !skip+
    ora #STAR_TIME
!skip:
    ldx bonus.state__joey
    cpx #JOEY_IS_RIDING
    bne !skip+
    ora #STAR_JOEY
!skip:
    sta card.data__earned_stars
    and #STAR_JOEY
    beq !skip+
    inc bonus.state__joey               // JOEY_IS_HOME
    ldy #AWARD_JOEY
    jsr panel.add_award
!skip:
    lda cnt__time_left                  // what is left of the time is points
    sta cnt__bonus_steps
!loop:
    lda #$01
    jsr panel.add_score
    dec cnt__time_left
    jsr panel.draw_time_bar
    jsr display.start_frame
    jsr display.finish_frame
    dec cnt__bonus_steps
    bne !loop-
    lda cnt__hearts
    cmp #HEARTS_MAX
    bcs !skip+
    inc cnt__hearts
!skip:
    lda #PHASE_SEARCH
    sta state__restart_phase
    jsr keep_restart_place
    lda idx__mission
    cmp #MISSION_COUNT-1
    bne !next+
    lda #SAYING_ALL_SAVED
    jsr speech.say_as_skip
!next:
    jsr card.keep_stars
    jsr card.show_mission_card
    lda #0
    sta cnt__best_chain
    sta flag__was_life_lost
    inc idx__mission
    lda idx__mission
    cmp #MISSION_COUNT
    bne !skip+
    lda #0
    sta idx__mission
    inc cnt__rounds
    inc cnt__lives
!skip:
    lda idx__mission
    cmp idx__last_mission               // from now on a game can start with this one
    bcc !skip+
    sta idx__last_mission
!skip:
    lda #GAME_NEXT_MISSION
    sta state__game
    rts

// Has Skip start from where he is now after a lost life.
keep_restart_place:
    lda data__entity_x_lo_list+ENTITY_SKIP
    sta data__restart_x
    lda data__entity_x_hi_list+ENTITY_SKIP
    sta data__restart_x+1
    lda data__entity_y_lo_list+ENTITY_SKIP
    sta data__restart_y
    lda data__entity_y_hi_list+ENTITY_SKIP
    sta data__restart_y+1
    rts

// Shows the end of the game and keeps the best score.
finish_game:
    lda #SAYING_LIE_DOWN
    jsr speech.say_as_skip
    ldx #MESSAGE_GAME_OVER
    jsr panel.show_message
    ldx #60
    jsr wait_frames
    ldx #0                              // best score so far
    stx card.flag__is_new_best
!loop:
    lda data__score_list,x
    cmp data__best_score_list,x
    bcc !next+
    bne !skip+
    inx
    cpx #3
    bne !loop-
    beq !next+
!skip:
    inc card.flag__is_new_best
    lda data__score_list
    sta data__best_score_list
    lda data__score_list+1
    sta data__best_score_list+1
    lda data__score_list+2
    sta data__best_score_list+2
!next:
    lda idx__mission                    // the title offers the mission it ended with
    sta idx__first_mission
    jmp card.show_final_card

//----------------------------------------------------------------------------------------------------------------------
// Makes the patient the target.
// Mutates:
// - data__target_x_lo to data__target_y_hi: the patient's place
//----------------------------------------------------------------------------------------------------------------------
aim_at_patient:
    lda data__patient_x
    sta data__target_x_lo
    lda data__patient_x+1
    sta data__target_x_hi
    lda data__patient_y
    sta data__target_y_lo
    lda data__patient_y+1
    sta data__target_y_hi
    rts

//----------------------------------------------------------------------------------------------------------------------
// Makes the ranger the target.
// Mutates:
// - data__target_x_lo to data__target_y_hi: the ranger's place
//----------------------------------------------------------------------------------------------------------------------
aim_at_ranger:
    ldy #ENTITY_RANGER
    // fall through

//----------------------------------------------------------------------------------------------------------------------
// Makes an entity the target.
// Requires:
// - Y: entity
// Preserves:
// - X
// Mutates:
// - data__target_x_lo to data__target_y_hi: its place
//----------------------------------------------------------------------------------------------------------------------
aim_at_entity:
    lda data__entity_x_lo_list,y
    sta data__target_x_lo
    lda data__entity_x_hi_list,y
    sta data__target_x_hi
    lda data__entity_y_lo_list,y
    sta data__target_y_lo
    lda data__entity_y_hi_list,y
    sta data__target_y_hi
    rts

//----------------------------------------------------------------------------------------------------------------------
// Lets the picture run on for some frames while the game stands still.
// Requires:
// - X: number of frames
//----------------------------------------------------------------------------------------------------------------------
wait_frames:
    stx cnt__wait_frames
!loop:
    jsr display.start_frame
    jsr display.finish_frame
    dec cnt__wait_frames
    bne !loop-
    rts
.var patientX = List().add(WELL1_X, SONNY_X, CLANCY_X, JERRY_X, MARK_X, WELL2_X, MINE_X, MATT_X)
.var patientY = List().add(WELL1_Y, SONNY_Y, CLANCY_Y, JERRY_Y, MARK_Y, WELL2_Y, MINE_Y, MATT_Y)

// Where the patient of each mission is, in pixels.
data__patient_x_lo_list:
    .fill MISSION_COUNT, <patientX.get(i)
data__patient_x_hi_list:
    .fill MISSION_COUNT, >patientX.get(i)
data__patient_y_lo_list:
    .fill MISSION_COUNT, <patientY.get(i)
data__patient_y_hi_list:
    .fill MISSION_COUNT, >patientY.get(i)

// Frames to one step of the time bar in each mission. The longer the way, the more time.
data__mission_time_step_list:
    .byte 75, 69, 72, 70, 84, 84, 90, 75

// The patient of each mission: first picture, 1 when a second picture follows (waving), and color.
data__patient_picture_list:
    .byte SPRITE_KID_0, SPRITE_HURT_0, SPRITE_HURT_0, SPRITE_WAVER_0
    .byte SPRITE_WAVER_0, SPRITE_KID_0, SPRITE_WAVER_0, SPRITE_HURT_0
data__patient_animation_list:
    .byte 1, 0, 0, 1, 1, 1, 1, 0
data__patient_color_list:
    .byte YELLOW, BLUE, LIGHT_BLUE, BLUE, WHITE, YELLOW, CYAN, LIGHT_BLUE

// Enemies at once in each mission, and while the ranger is led.
data__mission_enemy_limit_list:
    .byte 3, 4, 4, 5, 6, 6, 7, 7
data__escort_enemy_limit_list:
    .byte 4, 6, 6, 6, 7, 7, 8, 8

// Dingoes that come together in each mission.
data__mission_pack_size_list:
    .byte 2, 3, 3, 4, 5, 4, 5, 6

// Frames between two enemies in each mission; five eighths of it while the ranger is led.
data__mission_spawn_delay_list:
    .byte 113, 100, 90, 83, 77, 73, 67, 60

// Whether a mission is by day or at night. The first of a kind begins with dusk or dawn.
flag__is_mission_at_night_list:
    .byte DAY, DAY, NIGHT, NIGHT, DAY, DAY, NIGHT, NIGHT

// Which enemies come in a mission: a row for each, of which a random entry is taken.
data__mission_enemy_mix_list:
    .byte KIND_SNAKE, KIND_SNAKE, KIND_SPIDER, KIND_DINGO, KIND_SNAKE, KIND_SPIDER, KIND_SNAKE, KIND_DINGO
    .byte KIND_SPIDER, KIND_SPIDER, KIND_DINGO, KIND_SPIDER, KIND_SNAKE, KIND_SPIDER, KIND_DINGO, KIND_SPIDER
    .byte KIND_SNAKE, KIND_SNAKE, KIND_DINGO, KIND_POACHER, KIND_SNAKE, KIND_SPIDER, KIND_SNAKE, KIND_DINGO
    .byte KIND_DINGO, KIND_POACHER, KIND_DINGO, KIND_SNAKE, KIND_POACHER, KIND_SPIDER, KIND_DINGO, KIND_POACHER
    .byte KIND_DINGO, KIND_DINGO, KIND_DINGO, KIND_DINGO, KIND_POACHER, KIND_SNAKE, KIND_DINGO, KIND_SPIDER
    .byte KIND_SPIDER, KIND_SNAKE, KIND_DINGO, KIND_POACHER, KIND_SPIDER, KIND_CHOPPER, KIND_DINGO, KIND_POACHER
    .byte KIND_POACHER, KIND_DINGO, KIND_CHOPPER, KIND_SPIDER, KIND_POACHER, KIND_SNAKE, KIND_DINGO, KIND_POACHER
    .byte KIND_POACHER, KIND_POACHER, KIND_CHOPPER, KIND_DINGO, KIND_POACHER, KIND_DINGO, KIND_POACHER, KIND_CHOPPER

// Mission being played, 0 to 7.
idx__mission:
    .byte 0

// Mission a game starts with, and the last one that has been reached since power-on.
idx__first_mission:
    .byte 0
idx__last_mission:
    .byte 0

// Not zero when a life has been lost in this mission.
flag__was_life_lost:
    .byte 0

// How often all eight missions have been played.
cnt__rounds:
    .byte 0

// Stars earned so far in all missions, and the longest chain of heads in this one.
cnt__stars:
    .byte 0
cnt__best_chain:
    .byte 0

// Lives left.
cnt__lives:
    .byte 0

// Hearts left in this life, at most HEARTS_MAX.
cnt__hearts:
    .byte 0

// What has to be done now: PHASE_SEARCH, PHASE_FETCH or PHASE_ESCORT.
state__phase:
    .byte 0

// Frames to one step of the time bar, and what is left of them.
param__time_step_frames:
    .byte 0
cnt__time_step:
    .byte 0

// Steps left on the time bar, at most TIME_BAR_STEPS.
cnt__time_left:
    .byte 0

// Where the patient is: PATIENT_WAITS, PATIENT_IS_FOUND or PATIENT_IS_ABOARD.
state__patient:
    .byte 0

// Frames wait_frames still has to wait.
cnt__wait_frames:
    .byte 0

// Steps of the time bar still to be counted as points.
cnt__bonus_steps:
    .byte 0

// Score in tens, two digits to a byte, the high ones first.
data__score_list:
    .byte 0, 0, 0

// Best score since the program was started, in the same form.
data__best_score_list:
    .byte 0, $25, $00

// Place of the patient in the world, in pixels.
data__patient_x:
    .word 0
data__patient_y:
    .word 0

// How the mission starts: PHASE_SEARCH, PHASE_FETCH once the patient has been found, PHASE_ESCORT once the
// ranger has come along.
state__restart_phase:
    .byte 0

// Where Skip starts the mission, in pixels.
data__restart_x:
    .word 0
data__restart_y:
    .word 0
