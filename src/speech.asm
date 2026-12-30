#importonce
.filenamespace speech
//----------------------------------------------------------------------------------------------------------------------
// Speech bubbles
// What Skip, the ranger and the patients say.
//----------------------------------------------------------------------------------------------------------------------

//----------------------------------------------------------------------------------------------------------------------
// Lets the patient speak.
// Requires:
// - A: saying
//----------------------------------------------------------------------------------------------------------------------
say_as_patient:
    sta data__saying
    lda game_flow.data__patient_x
    sta data__speaker_x
    lda game_flow.data__patient_x+1
    sta data__speaker_x+1
    lda game_flow.data__patient_y
    sta data__speaker_y
    lda game_flow.data__patient_y+1
    sta data__speaker_y+1
    jmp show_saying

//----------------------------------------------------------------------------------------------------------------------
// Lets the ranger speak.
// Requires:
// - A: saying
//----------------------------------------------------------------------------------------------------------------------
say_as_ranger:
    ldx #ENTITY_RANGER
    .byte $2C

//----------------------------------------------------------------------------------------------------------------------
// Lets Skip speak.
// Requires:
// - A: saying
//----------------------------------------------------------------------------------------------------------------------
say_as_skip:
    ldx #ENTITY_SKIP
    sta data__saying
    lda data__entity_x_lo_list,x
    sta data__speaker_x
    lda data__entity_x_hi_list,x
    sta data__speaker_x+1
    lda data__entity_y_lo_list,x
    sta data__speaker_y
    lda data__entity_y_hi_list,x
    sta data__speaker_y+1
    // fall through

//----------------------------------------------------------------------------------------------------------------------
// Shows a bubble over the speaker until it has been read or FIRE is pressed.
// Requires:
// - data__saying: the saying
// - data__speaker_x, data__speaker_y: the speaker's place
// Notes:
// - The bubble is written into the shown screen, and the game stands still for it.
// - The letters are holes in white, so the ground shows through them.
//----------------------------------------------------------------------------------------------------------------------
show_saying:
    lda #1
    sta flag__is_talking
    lda #0
    sta data__joystick_x
    sta data__joystick_y
    sta ranger.flag__is_ranger_walking
    sta skip.cnt__travel_hop
wait_for_camera:
    ldx #1                              // let the camera come to rest first
    jsr game_flow.wait_frames
    lda scroll.data__camera_step_x
    ora scroll.data__camera_step_y
    bne wait_for_camera
    ldx #8                              // and a redrawing for new light to finish
    jsr game_flow.wait_frames
    ldx data__saying
    lda strings.ptr__txt__saying_lo_list,x
    sta ptr__txt__curr
    lda strings.ptr__txt__saying_hi_list,x
    sta ptr__txt__curr+1
    ldy #0
!loop:
    lda (ptr__txt__curr),y
    cmp #$FF
    beq !skip+
    iny
    bne !loop-
!skip:
    sty cnt__saying_letters
    // the speaker's column, then half the text to the left of it
    lda data__speaker_x+1
    sta temp__1
    lda data__speaker_x
    lsr temp__1
    ror
    lsr temp__1
    ror
    lsr temp__1
    ror
    sec
    sbc data__shown_char_x
    sta data__speaker_col
    lda cnt__saying_letters
    lsr
    sta temp__1
    lda data__speaker_col
    sec
    sbc temp__1
    bcc limit_bubble_left
    bmi limit_bubble_left
    cmp #2
    bcs !skip+
limit_bubble_left:
    lda #2
!skip:
    sta data__bubble_col
    clc
    adc cnt__saying_letters
    cmp #38
    bcc !skip+
    lda #37
    sec
    sbc cnt__saying_letters
    sta data__bubble_col
!skip:
    lda data__speaker_y+1
    sta temp__1
    lda data__speaker_y
    lsr temp__1
    ror
    lsr temp__1
    ror
    lsr temp__1
    ror
    sec
    sbc data__shown_char_y
    sec
    sbc #4                              // three rows, above the head
    cmp #4
    bcs !skip+
    lda #4
!skip:
    sta data__bubble_row
    // top edge, words, bottom edge with the tail
    tax
    jsr get_shown_row
    ldx #33
    stx temp__3
    lda #37
    ldx #32
    jsr draw_bubble_edge
    ldx data__bubble_row
    inx
    jsr get_shown_row
    ldy data__bubble_col
    dey
    lda #0
    jsr put_white_char
    iny
    ldx #0
write_next_letter:
    stx temp__4
    sty temp__3
    ldy temp__4
    lda (ptr__txt__curr),y
    cmp #$FF
    beq end_words
    ldy temp__3
    jsr put_white_char
    iny
    ldx temp__4
    inx
    bne write_next_letter
end_words:
    ldy temp__3
    lda #0
    jsr put_white_char
    ldx data__bubble_row
    inx
    inx
    jsr get_shown_row
    ldx #35
    stx temp__3
    lda #38
    ldx #34
    jsr draw_bubble_edge
    ldy data__speaker_col
    lda #36
    cpy data__bubble_col
    bcc !skip+
    jsr put_white_char
!skip:
    lda cnt__saying_letters             // time to read it
    asl
    clc
    adc #50
    sta cnt__reading_time
wait_for_reader:
    ldx #1
    jsr game_flow.wait_frames
    jsr skip.read_joystick
    lda flag__is_fire_pressed
    beq !skip+
    cmp flag__was_fire_pressed
    bne close_bubble
!skip:
    dec cnt__reading_time
    bne wait_for_reader
close_bubble:
    lda #1
    sta flag__is_fire_pressed
    lda #0
    sta data__joystick_x
    sta data__joystick_y
    sta flag__is_talking
    jmp scroll.wipe_bubble

//----------------------------------------------------------------------------------------------------------------------
// Draws the top or bottom edge of a bubble.
// Requires:
// - A: character of the edge
// - X: left corner
// - temp__3: right corner
//----------------------------------------------------------------------------------------------------------------------
draw_bubble_edge:
    sta temp__4
    ldy data__bubble_col
    dey
    txa
    jsr put_white_char
    ldx cnt__saying_letters
    iny
!loop:
    lda temp__4
    jsr put_white_char
    iny
    dex
    bne !loop-
    lda temp__3
    // fall through

//----------------------------------------------------------------------------------------------------------------------
// Writes a white character.
// Requires:
// - A: character
// - Y: column
// - ptr__work_1, ptr__work_2: row on the screen and in color memory
// Preserves:
// - X
// - Y
//----------------------------------------------------------------------------------------------------------------------
put_white_char:
    sta (ptr__work_1),y
    lda #1
    sta (ptr__work_2),y
    rts

//----------------------------------------------------------------------------------------------------------------------
// Finds a row of the shown screen.
// Requires:
// - X: row
// Preserves:
// - X
// Mutates:
// - ptr__work_1: the row on the screen
// - ptr__work_2: the row in color memory
//----------------------------------------------------------------------------------------------------------------------
get_shown_row:
    lda data__row_offset_lo_list,x
    sta ptr__work_1
    sta ptr__work_2
    lda data__row_offset_hi_list,x
    clc
    adc #>COLOR_MEMORY
    sta ptr__work_2+1
    ldy flag__is_screen_b_shown
    beq !skip+
    lda data__row_offset_hi_list,x
    clc
    adc #>SCREEN_B
    bne !next+
!skip:
    lda data__row_offset_hi_list,x
    clc
    adc #>SCREEN_A
!next:
    sta ptr__work_1+1
    rts

// Offset of each screen row.
data__row_offset_lo_list:
    .fill 25, <[i*40]
data__row_offset_hi_list:
    .fill 25, >[i*40]

// Not zero while somebody speaks.
flag__is_talking:
    .byte 0

// Number of the saying.
data__saying:
    .byte 0

// Place of the speaker, in pixels.
data__speaker_x:
    .word 0
data__speaker_y:
    .word 0

// Length of the saying.
cnt__saying_letters:
    .byte 0

// Screen column of the speaker, for the bubble's tail.
data__speaker_col:
    .byte 0

// Column of the first letter, and top row of the bubble.
data__bubble_col:
    .byte 0
data__bubble_row:
    .byte 0

// Frames left to read it.
cnt__reading_time:
    .byte 0

// Sayings of each mission: the patient's two and the ranger's guess.
data__first_cry_list:
    .fill MISSION_COUNT, SAYING_STORY + i*3
data__second_cry_list:
    .fill MISSION_COUNT, SAYING_STORY + i*3 + 1
data__ranger_guess_list:
    .fill MISSION_COUNT, SAYING_STORY + i*3 + 2
