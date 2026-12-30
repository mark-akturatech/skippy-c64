#importonce
.filenamespace panel
//----------------------------------------------------------------------------------------------------------------------
// The panel
// The two rows above the playfield: score, hearts, lives, extras, messages and the time bar.
//----------------------------------------------------------------------------------------------------------------------

// Draws the whole panel on both screens.
draw_panel:
    ldx #39
!loop:
    lda strings.txt__panel_list,x
    sta SCREEN_A,x
    sta SCREEN_B,x
    lda data__panel_color_list,x
    sta COLOR_MEMORY,x
    lda #CHAR_SPACE                     // second row: the message, and the bar, which has colors of its own
    sta SCREEN_A+40,x
    sta SCREEN_B+40,x
    lda #WHITE
    sta COLOR_MEMORY+40,x
    dex
    bpl !loop-
    jsr draw_score
    jsr draw_hearts
    jsr draw_lives
    jsr draw_leaves
    jsr draw_stars
    jmp draw_time_bar

// Colors of the panel's first row: score, hearts, lives, leaves, boomerang, joey, stars.
data__panel_color_list:
    .fill 9, YELLOW
    .fill 6, RED
    .fill 4, ORANGE
    .fill 5, LIGHT_GREEN
    .fill 4, YELLOW
    .fill 5, DARK_GRAY
    .fill 7, YELLOW

//----------------------------------------------------------------------------------------------------------------------
// Writes packed digits to both screens.
// Requires:
// - from: the bytes, high digits first
// - bytes: number of bytes
// - to: place on the screen
//----------------------------------------------------------------------------------------------------------------------
.macro @show_digits(from, bytes, to) {
    ldx #0
    ldy #0
!loop:
    lda from,x
    lsr
    lsr
    lsr
    lsr
    ora #CHAR_DIGIT_0
    sta SCREEN_A+to,y
    sta SCREEN_B+to,y
    iny
    lda from,x
    and #$0F
    ora #CHAR_DIGIT_0
    sta SCREEN_A+to,y
    sta SCREEN_B+to,y
    iny
    inx
    cpx #bytes
    bne !loop-
    rts
}

// Writes the score. The last digit is always 0 and belongs to the panel.
draw_score:
    show_digits(game_flow.data__score_list, 3, 1)

//----------------------------------------------------------------------------------------------------------------------
// Adds points and shows the score.
// Requires:
// - A: points in tens, two packed digits
//----------------------------------------------------------------------------------------------------------------------
add_score:
    ldy #0
    sty temp__points_hi
add_points:
    sed
    clc
    adc game_flow.data__score_list+2
    sta game_flow.data__score_list+2
    lda game_flow.data__score_list+1
    adc temp__points_hi
    sta game_flow.data__score_list+1
    lda game_flow.data__score_list
    adc #0
    sta game_flow.data__score_list
    cld
    jmp draw_score

//----------------------------------------------------------------------------------------------------------------------
// Adds the points of an award.
// Requires:
// - Y: place in data__award_list
//----------------------------------------------------------------------------------------------------------------------
add_award:
    lda data__award_hi_list,y
    sta temp__points_hi
    lda data__award_list,y
    jmp add_points

// What an enemy can be worth, in tens as packed digits: 100 to 1600, an extra life, nothing, and 1000 for the joey.
data__award_list:
    .byte $10, $20, $40, $80, $60, 0, 0, 0
data__award_hi_list:
    .byte 0, 0, 0, 0, $01, 0, 0, $01

// High digits of the points being added.
temp__points_hi:
    .byte 0

// Shows the hearts.
draw_hearts:
    ldx #0
!loop:
    lda #CHAR_HEART
    cpx game_flow.cnt__hearts
    bcc !skip+
    lda #CHAR_EMPTY_HEART
!skip:
    sta SCREEN_A+11,x
    sta SCREEN_B+11,x
    inx
    cpx #HEARTS_MAX
    bne !loop-
    rts

// Shows the lives.
draw_lives:
    lda game_flow.cnt__lives
    ora #CHAR_DIGIT_0
    sta SCREEN_A+17
    sta SCREEN_B+17
    rts

// Shows the leaves, what the boomerang is good for, and whether the joey is there.
draw_leaves:
    lda bonus.cnt__leaves
    ora #CHAR_DIGIT_0
    sta SCREEN_A+21
    sta SCREEN_B+21
    lda bonus.cnt__boomerang_hits
    ora #CHAR_DIGIT_0
    sta SCREEN_A+26
    sta SCREEN_B+26
    ldy #YELLOW
    cmp #CHAR_DIGIT_0
    bne !skip+
    ldy #DARK_GRAY
!skip:
    sty COLOR_MEMORY+25
    sty COLOR_MEMORY+26
    ldy #DARK_GRAY
    lda bonus.state__joey
    beq !skip+
    ldy #ORANGE
!skip:
    sty COLOR_MEMORY+30
    rts

// Shows how many stars there are so far.
draw_stars:
    ldx #CHAR_DIGIT_0
    lda game_flow.cnt__stars
!loop:
    cmp #10
    bcc !skip+
    sbc #10
    inx
    bne !loop-
!skip:
    ora #CHAR_DIGIT_0
    sta SCREEN_A+37
    sta SCREEN_B+37
    stx SCREEN_A+36
    stx SCREEN_B+36
    rts

// Shows the time left: eight steps to a character, green, then yellow, then red.
draw_time_bar:
    lda game_flow.cnt__time_left
    sta temp__1
    ldx #0
!loop:
    lda temp__1
    cmp #8
    bcc !skip+
    lda #8
!skip:
    sta temp__2
    lda temp__1
    sec
    sbc temp__2
    sta temp__1
    lda temp__2
    clc
    adc #CHAR_BAR
    sta SCREEN_A+68,x
    sta SCREEN_B+68,x
    lda game_flow.cnt__time_left
    ldy #GREEN
    cmp #40
    bcs !skip+
    ldy #YELLOW
    cmp #18
    bcs !skip+
    ldy #RED
!skip:
    tya
    sta COLOR_MEMORY+68,x
    inx
    cpx #10
    bne !loop-
    rts

//----------------------------------------------------------------------------------------------------------------------
// Shows a message for a while.
// Requires:
// - X: message number
//----------------------------------------------------------------------------------------------------------------------
show_message:
    lda #130
    sta cnt__message
    // fall through

//----------------------------------------------------------------------------------------------------------------------
// Writes a message into the panel.
// Requires:
// - X: message number
//----------------------------------------------------------------------------------------------------------------------
write_message:
    lda strings.ptr__txt__message_lo_list,x
    sta ptr__txt__curr
    lda strings.ptr__txt__message_hi_list,x
    sta ptr__txt__curr+1
    ldy #0
!loop:
    lda (ptr__txt__curr),y
    beq !loop+
    sta SCREEN_A+41,y
    sta SCREEN_B+41,y
    iny
    bne !loop-
!loop:
    lda #CHAR_SPACE                     // wipe what is left of a longer one
    sta SCREEN_A+41,y
    sta SCREEN_B+41,y
    iny
    cpy #MESSAGE_LETTERS
    bcc !loop-
    rts

//----------------------------------------------------------------------------------------------------------------------
// Ends a message in time. Then the panel says again what there is to do.
// Notes:
// - The first three messages are those of the three phases.
//----------------------------------------------------------------------------------------------------------------------
run_message:
    lda cnt__message
    beq !return+
    dec cnt__message
    bne !return+
    ldx game_flow.state__phase
    jmp write_message                   // the first three messages are the three phases
!return:
    rts

// Frames the message still stays.
cnt__message:
    .byte 0
