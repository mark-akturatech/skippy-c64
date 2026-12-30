#importonce
.filenamespace title
//----------------------------------------------------------------------------------------------------------------------
// The title screen
// A sunset raced by hand, letters that hop, Skip hopping past and words that dance.
//----------------------------------------------------------------------------------------------------------------------

//----------------------------------------------------------------------------------------------------------------------
// Shows the title until FIRE is pressed.
// Notes:
// - There are no interrupts here. While the beam draws the sunset, the background color changes every two lines for the
//   sky, and so do the colors of the five letters, which gives them moving bars.
//----------------------------------------------------------------------------------------------------------------------
show_title_screen:
    sei
    lda #0
    sta IRQMASK
    sta SCROLY
    sta SPENA
    sta cnt__title_frame
    sta cnt__title_frame+1
    sta idx__title_line
    sta idx__title_letter
    sta flag__is_title_line_full
    jsr card.clear_page
    lda #<data__title_picture
    sta ptr__txt__curr
    lda #>data__title_picture
    sta ptr__txt__curr+1
    lda #>SCREEN_A
    jsr unpack_picture
    lda #>COLOR_MEMORY
    jsr unpack_picture
    ldx #DANCE_LETTERS-1                // two rows of characters under one another
!loop:
    txa
    asl
    clc
    adc #DANCE_FIRST_CHAR
    sta SCREEN_A+16*40+14,x
    adc #1
    sta SCREEN_A+17*40+14,x
    dex
    bpl !loop-
    ldx #39
!loop:
    lda strings.txt__title_keys,x
    sta SCREEN_A+23*40,x
    lda strings.txt__title_best,x
    sta SCREEN_A+24*40,x
    lda #YELLOW
    sta COLOR_MEMORY+23*40,x
    lda #GRAY
    sta COLOR_MEMORY+24*40,x
    dex
    bpl !loop-
    ldx #0                              // the best score
    ldy #0
!loop:
    lda game_flow.data__best_score_list,x
    lsr
    lsr
    lsr
    lsr
    ora #CHAR_DIGIT_0
    sta SCREEN_A+24*40+14,y
    iny
    lda game_flow.data__best_score_list,x
    and #15
    ora #CHAR_DIGIT_0
    sta SCREEN_A+24*40+14,y
    iny
    inx
    cpx #3
    bne !loop-
    lda #CHAR_DIGIT_0
    ldx game_flow.cnt__stars
!loop:
    cpx #10
    bcc !skip+
    adc #0                              // and carry, which is set
    pha
    txa
    sbc #9                              // the ADC has cleared carry
    tax
    pla
    jmp !loop-
!skip:
    sta SCREEN_A+24*40+31
    txa
    ora #CHAR_DIGIT_0
    sta SCREEN_A+24*40+32
    jsr draw_mission_choice
    ldx #4                              // letters: sprites 0-4, double size
!loop:
    txa
    clc
    adc #[SPRITE_PICTURES-VIC_BANK]/64+SPRITE_LETTERS
    sta SCREEN_A+SPRITE_POINTERS,x
    dex
    bpl !loop-
    lda #%0111_1111
    sta YXPAND
    sta XXPAND
    lda #%0100_0000
    sta SPMC
    lda #0
    sta SPBGPR
    sta SP5COL
    sta SPMC0
    lda #ORANGE
    sta SP6COL
    lda #LIGHT_RED
    sta SPMC1
    lda #TUNE_TITLE
    ldy #0
    jsr sound.init_music
    lda #0
    sta sound.flag__is_music_quiet
    jsr move_title
    lda #$FF
    sta flag__is_fire_pressed
title_loop:
!loop:
    lda SCROLY                          // top of the frame
    bmi !loop-
!loop:
    lda RASTER
    cmp #44
    bcc !loop-
    lda #TEXT_MODE_ON
    sta SCROLY
    lda #COLUMNS_40
    sta SCROLX
    lda #VIDEO_SCREEN_A_TITLE
    sta VMCSB
    lda #%0111_1111
    sta SPENA
    ldx #0
    ldy #50
draw_next_bar:
    cpy RASTER
    bne draw_next_bar
    lda data__sky_color_list,x          // wait here for the end of the line
    sta temp__1
    lda (ptr__work_1),y
    lda (ptr__work_1),y
    lda (ptr__work_1),y
    lda (ptr__work_1),y
    nop
    nop
    lda temp__1
    sta BGCOL0
    lda smc__bar_color: data__bar_color_list,x
    sta SP0COL
    sta SP1COL
    sta SP2COL
    sta SP3COL
    sta SP4COL
    iny
    iny
    inx
    cpx #TITLE_BAR_STEPS
    bne draw_next_bar
!loop:
    lda RASTER                          // the words below: black, the panel's letters
    cmp #178
    bcc !loop-
    ldx #6                              // not before the end of the picture's last line
!loop:
    dex
    bne !loop-
    lda #0
    sta BGCOL0
    lda #VIDEO_TEXT_CHARSET
    sta VMCSB
!loop:
    lda RASTER                          // the saying swings from side to side
    cmp #202
    bcc !loop-
    lda data__title_line_scroll
    ora #COLUMNS_38
    sta SCROLX
!loop:
    lda RASTER
    cmp #211                            // the typed line ends at 209
    bcc !loop-
    lda #COLUMNS_40
    sta SCROLX
    // Everything that moves has been shown by now, so the work for the next frame begins here: on some beats of the
    // tune it takes nearly all the lines there are.
    jsr sound.play_music
    jsr move_title
    // Back to the picture's characters below the last line of text. In the text set the empty sky would be full of @.
!loop:
    lda SCROLY
    bmi !next+
    lda RASTER
    cmp #200                            // a small number: the next frame has begun already
    bcs !loop-
!next:
    lda #VIDEO_SCREEN_A_TITLE
    sta VMCSB
    jsr skip.read_joystick
    jsr choose_mission
    lda flag__is_fire_pressed
    beq repeat_title_loop
    cmp flag__was_fire_pressed
    beq repeat_title_loop
    lda #0
    sta SPENA
    sta SCROLY
    rts
repeat_title_loop:
    jmp title_loop

//----------------------------------------------------------------------------------------------------------------------
// Unpacks a part of the title's picture.
// Requires:
// - ptr__txt__curr: the packed part. A byte from 129 on is a run: that many less 128 of the next byte. A smaller one
//   is the number of single bytes that follow, and 0 is the end
// - A: page to unpack to
// Mutates:
// - ptr__txt__curr: behind the part
//----------------------------------------------------------------------------------------------------------------------
unpack_picture:
    sta ptr__work_1+1
    ldy #0
    sty ptr__work_1
next_packed_piece:
    jsr read_packed_byte
    beq return_from_read_packed_byte
    bmi unpack_run
    sta temp__1
!loop:
    jsr read_packed_byte
    jsr put_unpacked_byte
    dec temp__1
    bne !loop-
    beq next_packed_piece
unpack_run:
    and #%0111_1111
    sta temp__1
    jsr read_packed_byte
!loop:
    jsr put_unpacked_byte
    dec temp__1
    bne !loop-
    beq next_packed_piece

// Reads the next byte of the packed picture into A.
read_packed_byte:
    lda (ptr__txt__curr),y
    inc ptr__txt__curr
    bne !skip+
    inc ptr__txt__curr+1
!skip:
    ora #0                              // the flags of the byte again
return_from_read_packed_byte:
    rts

// Writes A to the next place of the picture.
put_unpacked_byte:
    sta (ptr__work_1),y
    inc ptr__work_1
    bne !return+
    inc ptr__work_1+1
!return:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Lets the stick choose the mission to start with, among those that have been reached since power-on.
//----------------------------------------------------------------------------------------------------------------------
choose_mission:
    lda data__joystick_x
    cmp data__last_stick
    beq return_from_choose_mission
    sta data__last_stick
    clc
    adc game_flow.idx__first_mission
    bmi return_from_choose_mission
    cmp game_flow.idx__last_mission
    beq !skip+
    bcs return_from_choose_mission
!skip:
    sta game_flow.idx__first_mission
    // fall through

// Writes number, stars and name of the chosen mission.
draw_mission_choice:
    ldx #39
    lda #CHAR_SPACE
!loop:
    sta SCREEN_A+22*40,x
    dex
    bpl !loop-
    ldx #CARD_CALL
    lda #21
    ldy #WHITE
    jsr card.print_text
    lda game_flow.idx__first_mission
    clc
    adc #CHAR_DIGIT_0+1
    sta SCREEN_A+21*40+22
    ldx game_flow.idx__first_mission
    lda card.data__star_list,x
    sta temp__1
    ldx #0
!loop:
    lda #CHAR_STAR
    sta SCREEN_A+21*40+24,x
    ldy #DARK_GRAY
    lsr temp__1
    bcc !skip+
    ldy #YELLOW
!skip:
    tya
    sta COLOR_MEMORY+21*40+24,x
    inx
    cpx #3
    bne !loop-
    lda #CHAR_SPACE                     // arrows where there is something to choose
    ldx game_flow.idx__first_mission
    beq !skip+
    lda #CHAR_LEFT
!skip:
    sta SCREEN_A+21*40+14
    lda #CHAR_SPACE
    cpx game_flow.idx__last_mission
    beq !skip+
    lda #CHAR_RIGHT
!skip:
    sta SCREEN_A+21*40+29
    lda #22
    ldy #CYAN
    jmp card.print_mission_name
return_from_choose_mission:
    rts

// The stick, one frame ago.
data__last_stick:
    .byte 0

// Prepares the next frame of the title: letters, Skip, colors and words.
move_title:
    inc cnt__title_frame
    bne !skip+
    inc cnt__title_frame+1
!skip:
    lda cnt__title_frame                // the bars run through the letters
    lsr
    and #31
    clc
    adc #<data__bar_color_list
    sta smc__bar_color
    lda #>data__bar_color_list
    adc #0
    sta smc__bar_color+1
    // letters: each a little later in the same hop
    ldx #4
move_letter:
    txa
    asl
    tay
    lda cnt__title_frame
    sec
    sbc data__letter_delay_list,x
    and #63
    stx temp__1
    tax
    lda data__letter_height_list,x
    ldx temp__1
    sta SP0Y,y
    lda cnt__title_frame                // and the whole word sways
    clc
    adc data__letter_delay_list,x
    and #127
    stx temp__1
    tax
    lda data__letter_sway_list,x
    ldx temp__1
    clc
    adc data__letter_x_list,x
    sta SP0X,y
    dex
    bpl move_letter
    lda cnt__title_frame                // the last letters can pass column 255
    clc
    adc data__letter_delay_list+4
    and #127
    tax
    lda data__letter_sway_list,x
    clc
    adc data__letter_x_list+4
    lda #0
    rol
    asl
    asl
    asl
    asl
    sta temp__letter_x_hi
    // Skip: right across, a hop every 32 frames, turning at the edges off screen
    lda cnt__title_frame
    and #31
    tax
    lda data__title_skip_height_list,x
    sta SP5Y
    sta SP6Y
    lda cnt__title_frame+1
    and #1
    sta temp__2                         // 0 to the right, 1 to the left
    lda cnt__title_frame
    ldy temp__2
    beq !skip+
    eor #$FF
!skip:
    ldy #0
    sty temp__3
    asl
    rol temp__3
    sec
    sbc #40
    sta SP5X
    sta SP6X
    lda temp__3
    sbc #0
    and #1
    beq !skip+
    lda #%0110_0000
!skip:
    ora temp__letter_x_hi
    sta MSIGX
    lda cnt__title_frame
    and #31
    lsr
    tax
    lda data__title_skip_picture_list,x
    asl
    ldy temp__2
    bne !skip+
    clc
    adc #SPRITE_COUNT
!skip:
    clc
    adc #[SPRITE_PICTURES-VIC_BANK]/64
    sta SCREEN_A+SPRITE_POINTERS+5
    clc
    adc #1
    sta SCREEN_A+SPRITE_POINTERS+6
    // colors run through BUSH RESCUE
    ldx #DANCE_LETTERS-1
!loop:
    txa
    asl
    clc
    adc cnt__title_frame
    lsr
    lsr
    and #7
    tay
    lda data__word_color_list,y
    sta COLOR_MEMORY+16*40+14,x
    sta COLOR_MEMORY+17*40+14,x
    dex
    bpl !loop-
    lda cnt__title_frame
    and #63
    tax
    lda data__line_swing_list,x
    sta data__title_line_scroll
    jsr type_title_line
    // fall through

// Draws the letters of BUSH RESCUE into their characters, each at the height of its hop.
draw_dancing_words:
    lda #MEMORY_ALL_RAM
    sta R6510
    ldx #0
draw_dancing_letter:
    stx temp__1
    txa
    asl
    asl
    asl
    asl
    tay                                 // 16 bytes each
    lda #0
    .for (var i = 0; i < 16; i++) sta CHARSET_TEXT+DANCE_FIRST_CHAR*8+i,y
    sty temp__2
    lda strings.txt__dancing_words,x    // font address of the letter
    sta temp__3
    lda #0
    asl temp__3
    asl temp__3
    asl temp__3
    rol
    clc
    adc #>CHARSET_TEXT
    sta ptr__work_1+1
    lda temp__3
    sta ptr__work_1
    txa
    asl
    asl
    asl
    sta temp__3
    lda cnt__title_frame
    sec
    sbc temp__3
    and #63
    tax
    lda data__dance_height_list,x
    clc
    adc temp__2
    tax
    ldy #0
    .for (var line = 0; line < 8; line++) {
        lda (ptr__work_1),y
        sta CHARSET_TEXT+DANCE_FIRST_CHAR*8,x
        inx
        iny
    }
    ldx temp__1
    inx
    cpx #DANCE_LETTERS
    beq !skip+
    jmp draw_dancing_letter
!skip:
    lda #MEMORY_RAM_AND_IO
    sta R6510
    rts

// Types the line under the picture, a letter every other frame, then leaves time to read it.
type_title_line:
    lda cnt__title_frame
    and #1
    bne return_from_type_title_line
    ldx idx__title_line
    lda strings.ptr__txt__title_line_lo_list,x
    sta ptr__txt__curr
    lda strings.ptr__txt__title_line_hi_list,x
    sta ptr__txt__curr+1
    ldy #0
    lda (ptr__txt__curr),y              // the column it begins in
    clc
    adc #<[SCREEN_A+19*40-1]
    sta ptr__work_1
    lda #>[SCREEN_A+19*40-1]
    sta ptr__work_1+1
    lda flag__is_title_line_full
    bne !full+
    ldy idx__title_letter
    iny
    lda (ptr__txt__curr),y
    bne !letter+
    inc flag__is_title_line_full
    bne !full+
!letter:
    sta (ptr__work_1),y
!full:
    inc idx__title_letter
    lda idx__title_letter
    cmp #130
    bne return_from_type_title_line
    inx
    cpx #TITLE_SAYINGS
    bne !skip+
    ldx #0
!skip:
    stx idx__title_line
    lda #CHAR_SPACE
    ldx #39
!loop:
    sta SCREEN_A+19*40,x
    dex
    bpl !loop-
    lda #0
    sta idx__title_letter
    sta flag__is_title_line_full
return_from_type_title_line:
    rts

// Frames since the title appeared.
cnt__title_frame:
    .word 0

// Fine scroll that lets the typed line swing.
data__title_line_scroll:
    .byte 0

// High bits of the letters' positions, for MSIGX.
temp__letter_x_hi:
    .byte 0

// Line being typed, the letter that comes next, and whether all of them are there.
idx__title_line:
    .byte 0
idx__title_letter:
    .byte 0
flag__is_title_line_full:
    .byte 0

// Colors of the sky from top to bottom.
.var skyBands = List().add(BLUE, BLUE, BLUE, BLUE, BLUE, PURPLE, PURPLE, PURPLE, PURPLE, RED, RED, RED, ORANGE, ORANGE,
    LIGHT_RED, LIGHT_RED, YELLOW)

// The sky: bands that melt into each other, two lines to a step.
data__sky_color_list:
    .for (var i = 0; i < TITLE_BAR_STEPS; i++) {
        .var p = i*15.5/TITLE_BAR_STEPS
        .var a = floor(p)
        .var isNext = (p - a > 0.72) || ((p - a > 0.4) && (mod(i, 2) == 0))
        .byte skyBands.get(isNext ? a + 1 : a)
    }

// Colors of the bars in the letters: a pattern of 32 steps, four times.
data__bar_color_list:
    .for (var i = 0; i < 4; i++) .byte 1,1,7,7,13,13,5,5,13,13,7,7,1,1,1,1, 1,1,7,7,10,10,8,8,10,10,7,7,1,1,3,3

// Colors that run through BUSH RESCUE.
data__word_color_list:
    .byte YELLOW, YELLOW, LIGHT_GREEN, GREEN, CYAN, WHITE, LIGHT_RED, ORANGE

// Frames each letter is behind the one before it, and its place.
data__letter_delay_list:
    .byte 0, 6, 12, 18, 24
data__letter_x_list:
    .byte 56, 104, 144, 184, 224

// Sway of the whole word.
data__letter_sway_list:
    .fill 128, round(8 + 8*sin(i*2*PI/128))

// Pictures of Skip's hop.
data__title_skip_picture_list:
    .byte 0,1,2,2,3,3,3,3,3,3,3,4,4,4,1,1

// Swing of the typed line.
data__line_swing_list:
    .fill 64, round(3.5 + 3.4*sin(i*2*PI/64))

// The title's picture, packed: 16 rows of characters, then their colors.
data__title_picture:
    .import binary "../assets/screen-title.bin"
    .import binary "../assets/screen-title-colors.bin"
