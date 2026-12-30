#importonce
.filenamespace card
//----------------------------------------------------------------------------------------------------------------------
// The cards
// A page of text on black: the stars after every rescue, and the end of the game.
//----------------------------------------------------------------------------------------------------------------------

//----------------------------------------------------------------------------------------------------------------------
// Shows what the rescue was worth, one star after the other, and who calls next.
// Requires:
// - data__earned_stars: the stars of this mission
// - idx__mission: the mission just finished
//----------------------------------------------------------------------------------------------------------------------
show_mission_card:
    jsr open_card
    ldx game_flow.idx__mission
    lda #3
    ldy #YELLOW
    jsr print_mission_name
    ldx #CARD_SAVED
    lda #5
    ldy #WHITE
    jsr print_text
    ldx #CARD_STAR_NAMES
    lda #13
    ldy #GRAY
    jsr print_text
    ldx #CARD_CHAIN
    lda #15
    ldy #LIGHT_GREEN
    jsr print_text
    lda game_flow.cnt__best_chain
    ora #CHAR_DIGIT_0
    sta SCREEN_A+15*40+27
    ldx #CARD_TOTAL
    lda #17
    jsr print_total_stars
    ldx #CARD_NEXT
    lda #20
    ldy #GRAY
    jsr print_text
    ldx game_flow.idx__mission
    inx
    cpx #MISSION_COUNT
    bne !skip+
    ldx #0
!skip:
    lda #22
    ldy #CYAN
    jsr print_mission_name
    // three big stars, still dark
    ldx #2
!loop:
    lda #[SPRITE_PICTURES-VIC_BANK]/64+SPRITE_STAR-256
    sta SCREEN_A+SPRITE_POINTERS,x
    lda #DARK_GRAY
    sta SP0COL,x
    txa
    asl
    tay
    lda data__star_x_list,x
    sta SP0X,y
    lda #STAR_LINE
    sta SP0Y,y
    dex
    bpl !loop-
    lda #%0000_0111
    sta YXPAND
    sta XXPAND
    sta SPENA
    lda #0
    sta MSIGX
    sta SPMC
    sta cnt__card_frame
card_loop:
    jsr wait_card_frame
    lda cnt__card_frame                 // every 32 frames it is the next star's turn
    lsr
    lsr
    lsr
    lsr
    lsr
    tax
    dex
    cpx #3
    bcs !next+
    lda data__star_bit_list,x
    and data__earned_stars
    beq !next+
    txa
    asl
    tay
    lda cnt__card_frame
    and #31
    pha
    bne !skip+
    lda #YELLOW
    sta SP0COL,x
    stx temp__kept_1
    ldy data__star_pitch_list,x
    lda #SOUND_STAR
    jsr sound.play_sound_at
    lda temp__kept_1
    asl
    tay
!skip:
    pla
    tax
    lda data__star_line_list,x
    sta SP0Y,y
!next:
    inc cnt__card_frame
    lda cnt__card_frame
    cmp #SAVE_FRAME                     // all stars are there: a good moment for the disk
    bne !skip+
    jsr records.save_records
    lda cnt__card_frame
!skip:
    cmp #255
    beq close_card
    cmp #40                             // not before he has looked at it
    bcc card_loop
    jsr was_fire_pressed
    beq card_loop
close_card:
    lda #0
    sta SPENA
    sta SCROLY
    rts

// Shows the score at the end of the game, with a title to go with it.
show_final_card:
    jsr open_card
    ldx #CARD_GAME_OVER
    lda #5
    ldy #YELLOW
    jsr print_text
    ldx #CARD_SCORE
    lda #9
    ldy #WHITE
    jsr print_text
    jsr draw_final_score
    lda #RANK_COUNT-1
    ldx game_flow.data__score_list
    bne !skip+
    ldx #RANK_COUNT-1                   // the first limit that is higher
    lda game_flow.data__score_list+1
!loop:
    dex
    bmi !next+
    cmp data__rank_limit_list,x
    bcc !loop-
!next:
    inx
    txa
!skip:
    clc
    adc #CARD_RANKS
    tax
    lda #12
    ldy #LIGHT_GREEN
    jsr print_text
    ldx #CARD_TOTAL
    lda #15
    jsr print_total_stars
    lda flag__is_new_best
    beq !skip+
    ldx #CARD_NEW_BEST
    lda #19
    ldy #CYAN
    jsr print_text
!skip:
    jsr records.save_records
    lda #0
    sta cnt__card_frame
!loop:
    jsr wait_card_frame
    inc cnt__card_frame
    beq close_card
    lda cnt__card_frame
    cmp #50
    bcc !loop-
    jsr was_fire_pressed
    beq !loop-
    bne close_card

// Writes the score under GAME OVER.
draw_final_score:
    show_digits(game_flow.data__score_list, 3, 9*40+22)

//----------------------------------------------------------------------------------------------------------------------
// Looks whether FIRE has just been pressed.
// Mutates:
// - Z: clear when it has
//----------------------------------------------------------------------------------------------------------------------
was_fire_pressed:
    jsr skip.read_joystick
    lda flag__was_fire_pressed
    eor #1
    and flag__is_fire_pressed
    rts

// Waits for the next frame and plays its sound.
wait_card_frame:
    lda SCROLY
    bmi wait_card_frame
!loop:
    lda RASTER
    cmp #250
    bcc !loop-
!wait:
    lda SCROLY                          // and out of these last lines again, so that no frame counts twice
    bpl !wait-
    jsr sound.play_music
    jmp sound.run_sound

// Makes an empty page in the panel's letters.
open_card:
    lda #0
    sta IRQMASK
    sta SPENA
    sta SCROLY
    sta EXTCOL
    sta BGCOL0
    jsr clear_page
    lda #COLUMNS_40
    sta SCROLX
    lda #VIDEO_TEXT_CHARSET
    sta VMCSB
!loop:
    lda SCROLY
    bpl !loop-
    lda #TEXT_MODE_ON
    sta SCROLY
    rts

// Fills screen A with white spaces.
clear_page:
    ldx #0
!loop:
    lda #CHAR_SPACE
    sta SCREEN_A,x
    sta SCREEN_A+$100,x
    sta SCREEN_A+$200,x
    sta SCREEN_A+$2E8,x
    lda #WHITE
    sta COLOR_MEMORY,x
    sta COLOR_MEMORY+$100,x
    sta COLOR_MEMORY+$200,x
    sta COLOR_MEMORY+$2E8,x
    inx
    bne !loop-
    rts

//----------------------------------------------------------------------------------------------------------------------
// Writes the name of a mission in the middle of a row.
// Requires:
// - X: mission
// - A: row
// - Y: color
//----------------------------------------------------------------------------------------------------------------------
print_mission_name:
    pha
    txa
    clc
    adc #CARD_MISSIONS
    tax
    pla
    // fall through

//----------------------------------------------------------------------------------------------------------------------
// Writes a text in the middle of a row of screen A.
// Requires:
// - X: number of the text
// - A: row
// - Y: color
//----------------------------------------------------------------------------------------------------------------------
print_text:
    sty temp__1
    tay
    lda strings.ptr__txt__card_lo_list,x
    sta ptr__txt__curr
    lda strings.ptr__txt__card_hi_list,x
    sta ptr__txt__curr+1
    lda strings.data__card_col_list,x
    clc
    adc speech.data__row_offset_lo_list,y
    sta ptr__work_1
    sta ptr__work_2
    lda speech.data__row_offset_hi_list,y
    adc #>SCREEN_A
    sta ptr__work_1+1
    adc #>[COLOR_MEMORY-SCREEN_A]
    sta ptr__work_2+1
    ldy #0
!loop:
    lda (ptr__txt__curr),y
    beq !return+
    sta (ptr__work_1),y
    lda temp__1
    sta (ptr__work_2),y
    iny
    bne !loop-
!return:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Writes how many stars there are.
// Requires:
// - X: CARD_TOTAL
// - A: row
//----------------------------------------------------------------------------------------------------------------------
print_total_stars:
    ldy game_flow.cnt__stars
    cpy #3*MISSION_COUNT
    bne !skip+
    ldx #CARD_ALL_STARS
!skip:
    ldy #YELLOW
    jsr print_text
    lda game_flow.cnt__stars
    cmp #3*MISSION_COUNT
    beq !return+
    ldx #CHAR_DIGIT_0
!loop:
    cmp #10
    bcc !skip+
    sbc #10
    inx
    bne !loop-
!skip:
    ora #CHAR_DIGIT_0
    ldy #7                              // behind the word
    sta (ptr__work_1),y
    dey
    txa
    sta (ptr__work_1),y
!return:
    rts

// Notes the stars of the mission just finished, that the next one can be chosen now, and counts all stars.
keep_stars:
    ldx game_flow.idx__mission
    cpx #MISSION_COUNT-1
    beq !skip+
    cpx records.idx__last_mission
    bne !skip+
    inc records.idx__last_mission
    inc records.flag__are_records_new
!skip:
    lda records.data__star_list,x
    ora data__earned_stars
    cmp records.data__star_list,x
    beq count_stars
    sta records.data__star_list,x
    inc records.flag__are_records_new
    // fall through

// Counts all stars there are.
count_stars:
    ldy #0
    ldx #MISSION_COUNT-1
!loop:
    lda records.data__star_list,x
!bit:
    lsr
    bcc !skip+
    iny
!skip:
    bne !bit-
    dex
    bpl !loop-
    sty game_flow.cnt__stars
    rts

// Place of the three stars, and the line they stand on.
data__star_x_list:
    .byte 80, 160, 240

// A star jumps when it lights up.
data__star_line_list:
    .fill 32, STAR_LINE - round(18*abs(sin(i*PI/12))*pow(0.92, i)*(i < 24 ? 1 : 0))

// Bit of each star, and how high it sounds.
data__star_bit_list:
    .byte STAR_SAVED, STAR_JOEY, STAR_TIME
data__star_pitch_list:
    .byte 0, 16, 40

// Scores that lift one to the next title, in thousands as packed digits.
data__rank_limit_list:
    .byte $03, $10, $20, $40, $80

// Stars earned in the mission just finished, as STAR_ bits.
data__earned_stars:
    .byte 0

// Frames the card has been shown.
cnt__card_frame:
    .byte 0

// Not zero when the game just finished has the best score.
flag__is_new_best:
    .byte 0
