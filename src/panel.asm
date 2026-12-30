#importonce
.filenamespace panel
//----------------------------------------------------------------------------------------------------------------------
// The panel
// The two rows above the playfield: score, hearts, lives, people saved, messages and the time bar.
//----------------------------------------------------------------------------------------------------------------------

// Draws the whole panel on both screens.
draw_panel:
    ldx #79
!loop:
    lda strings.txt__panel_list,x
    sta SCREEN_A,x
    sta SCREEN_B,x
    lda data__panel_color_list,x
    sta COLOR_MEMORY,x
    dex
    bpl !loop-
    jsr draw_score
    jsr draw_hearts
    jsr draw_lives
    jsr draw_saved
    jmp draw_time_bar

// Colors of the panel's two rows: score, hearts, lives, people saved, then the message and the bar.
data__panel_color_list:
    .fill 14, YELLOW
    .fill 7, RED
    .fill 9, CYAN
    .fill 10, LIGHT_GREEN
    .fill 27, WHITE
    .fill 13, GREEN

//----------------------------------------------------------------------------------------------------------------------
// Writes packed digits to both screens.
// Requires:
// - from: the bytes, high digits first
// - bytes: number of bytes
// - to: place on the screen
//----------------------------------------------------------------------------------------------------------------------
.macro show_digits(from, bytes, to) {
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
    show_digits(game_flow.data__score_list, 3, 7)

//----------------------------------------------------------------------------------------------------------------------
// Adds points and shows the score.
// Requires:
// - A: points in tens, two packed digits
//----------------------------------------------------------------------------------------------------------------------
add_score:
    sed
    clc
    adc game_flow.data__score_list+2
    sta game_flow.data__score_list+2
    lda game_flow.data__score_list+1
    adc #0
    sta game_flow.data__score_list+1
    lda game_flow.data__score_list
    adc #0
    sta game_flow.data__score_list
    cld
    jmp draw_score

// Shows the hearts.
draw_hearts:
    ldx #0
!loop:
    lda #CHAR_HEART
    cpx game_flow.cnt__hearts
    bcc !skip+
    lda #CHAR_EMPTY_HEART
!skip:
    sta SCREEN_A+16,x
    sta SCREEN_B+16,x
    inx
    cpx #HEARTS_MAX
    bne !loop-
    rts

// Shows the lives.
draw_lives:
    lda game_flow.cnt__lives
    ora #CHAR_DIGIT_0
    sta SCREEN_A+28
    sta SCREEN_B+28
    rts

// Shows how many people have been saved.
draw_saved:
    ldx #CHAR_DIGIT_0
    lda game_flow.cnt__saved
!loop:
    cmp #10
    bcc !skip+
    sbc #10
    inx
    bne !loop-
!skip:
    ora #CHAR_DIGIT_0
    sta SCREEN_A+38
    sta SCREEN_B+38
    stx SCREEN_A+37
    stx SCREEN_B+37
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
    ldy #MESSAGE_LETTERS-1
!loop:
    lda (ptr__txt__curr),y
    sta SCREEN_A+41,y
    sta SCREEN_B+41,y
    dey
    bpl !loop-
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
