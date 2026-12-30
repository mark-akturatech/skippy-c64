#importonce
.filenamespace light
//----------------------------------------------------------------------------------------------------------------------
// Daylight
// Dusk, night and dawn: a circle of light around Skip that closes in or opens up a step at a time.
//----------------------------------------------------------------------------------------------------------------------

//----------------------------------------------------------------------------------------------------------------------
// Decides how light it will be in the mission in idx__mission.
// Notes:
// - Nothing changes at once: run_daylight moves the light there. Only a new game begins with the light it wants.
//----------------------------------------------------------------------------------------------------------------------
choose_daylight:
    ldx game_flow.idx__mission
    ldy #LIGHT_DAY
    lda game_flow.flag__is_mission_at_night_list,x
    beq !skip+
    ldy #LIGHT_NIGHT
!skip:
    sty data__light_goal
    lda data__outside_light
    cmp #LIGHT_UNKNOWN
    bne !return+
    sty data__outside_light
!return:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Lets a step of dusk or dawn go by when it is time.
// Notes:
// - Under the ground the light stays as it is, and so does the time of day outside.
//----------------------------------------------------------------------------------------------------------------------
run_daylight:
    lda mine.flag__is_in_mine
    ora display.flag__is_frame_busy
    bne return_from_run_daylight
    lda data__outside_light
    cmp data__light_goal
    beq return_from_run_daylight
    dec cnt__light_delay
    bne return_from_run_daylight
    bcs !darker+
    inc data__outside_light
    bcc set_light
!darker:
    dec data__outside_light
    // fall through

//----------------------------------------------------------------------------------------------------------------------
// Works out the circle of light and the colors for where Skip is now.
// Mutates:
// - data__light: the step of the light, LIGHT_NIGHT to LIGHT_DAY
// - flag__is_night: DAY, NIGHT or IN_MINE
//----------------------------------------------------------------------------------------------------------------------
set_light:
    lda #LIGHT_STEP_FRAMES
    sta cnt__light_delay
    ldx data__outside_light
    lda data__ground_color_list,x
    sta data__ground_color
    lda data__light_color_list,x
    sta data__light_color
    ldy #DAY
    cpx #LIGHT_DAY
    beq !next+
    iny                                 // NIGHT
!next:
    lda mine.flag__is_in_mine
    beq !skip+
    lda #COLOR_GROUND_MINE
    sta data__ground_color
    lda #COLOR_LIGHT_MINE
    sta data__light_color
    ldx #LIGHT_NIGHT
    ldy #IN_MINE
!skip:
    stx data__light
    sty flag__is_night
    lda idx__hidden_step
    cmp #SCREEN_IS_DRAWN
    bcs !skip+
    lda #SCREEN_IS_DRAWN                // half a screen in another light is of no use
    sta idx__hidden_step
    lda #255
    sta data__hidden_char_x
!skip:
    cpy #DAY
    bne build_circles
return_from_run_daylight:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Works out for every column which rows are lit, and where the two steps of the edge begin and end.
// Notes:
// - Three circles around the middle of the playfield: the light, and for each step of its edge the next wider one.
// - Both halves of a circle are the same, so one look at the squares serves two columns.
//----------------------------------------------------------------------------------------------------------------------
build_circles:
    lda #0
    sta temp__1                         // circle
    lda #LIGHT_CENTER_COL
    sta temp__2                         // its middle column in the tables
build_next_circle:
    ldx #LIGHT_CENTER_COL               // columns from the middle
build_next_column:
    lda data__light
    clc
    adc temp__1
    tay
    sec
    lda data__radius_square_lo_list,y
    sbc data__column_square_lo_list,x
    sta temp__4
    lda data__radius_square_hi_list,y
    sbc data__column_square_hi_list,x
    bmi !unlit+
    bne !whole+
    ldy #LIGHT_CENTER_ROW               // the farthest row that is still inside
    lda temp__4
!loop:
    cmp data__square_list,y
    bcs !lit+
    dey
    bpl !loop-
!unlit:
    lda #LIGHT_CENTER_ROW               // no row: the first one is the one after the last
    sta temp__3
    bne !put+
!whole:
    ldy #LIGHT_CENTER_ROW
!lit:
    sty temp__3
    lda #LIGHT_CENTER_ROW
    sec
    sbc temp__3
    pha
    tya
    clc
    adc #LIGHT_CENTER_ROW+1
    cmp #PLAYFIELD_ROWS
    bcc !skip+
    lda #PLAYFIELD_ROWS
!skip:
    sta temp__3
    pla
!put:
    sta temp__4                         // first row; temp__3 is the row after the last
    txa
    clc
    adc temp__2
    tay
    jsr put_column
    stx temp__kept_1
    lda temp__2
    sec
    sbc temp__kept_1
    tay
    jsr put_column
    dex
    bpl build_next_column
    lda temp__2
    clc
    adc #VISIBLE_COLUMNS
    sta temp__2
    inc temp__1
    lda temp__1
    cmp #3
    bne build_next_circle
    rts

// Notes the rows of the column at place Y.
put_column:
    lda temp__4
    sta data__circle_top_list,y
    lda temp__3
    sta data__circle_bottom_list,y
    rts

//----------------------------------------------------------------------------------------------------------------------
// Gets ready to draw the hidden screen: does it need a new edge of the light?
// Notes:
// - The light stays in the middle of the screen, so its edge and the dark are written once for each step of the light,
//   and draw_night_column leaves them alone after that.
//----------------------------------------------------------------------------------------------------------------------
start_edge:
    lda flag__is_screen_b_shown
    eor #1
    tax
    lda data__light
    sta data__drawn_light
    ldy #0
    cmp data__screen_light_list,x
    beq !skip+
    iny
!skip:
    sty flag__is_edge_due
    tya
    beq !return+
    lda data__screen_light_list,x
    cmp #LIGHT_DAY
    bcc !return+
    lda data__screen_table_list,x       // nothing on this screen is dark yet, or nobody knows what is
    tax
    ldy #VISIBLE_COLUMNS
!loop:
    lda #0
    sta data__dark_top_list,x
    lda #PLAYFIELD_ROWS
    sta data__dark_bottom_list,x
    inx
    dey
    bne !loop-
!return:
    rts

// Notes that all columns of the hidden screen are there.
finish_edge:
    lda flag__is_screen_b_shown
    eor #1
    tax
    lda data__drawn_light
    sta data__screen_light_list,x
    rts

// Has both screens drawn from scratch the next time, whatever is on them.
forget_edges:
    lda #LIGHT_UNKNOWN
    sta data__screen_light_list
    sta data__screen_light_list+1
    rts

//----------------------------------------------------------------------------------------------------------------------
// Draws a column of the hidden screen while it is not day: the bush where it is lit, and the edge when it is due.
// Requires:
// - Y: screen column
// - C: set for the right half of a tile
// Notes:
// - It jumps into the column code of the module scroll at the first lit row, and for that time puts an RTS behind the
//   last one.
//----------------------------------------------------------------------------------------------------------------------
draw_night_column:
    lda #0                              // which of the four pieces of column code
    rol
    ldx flag__is_screen_b_shown
    bne !skip+
    ora #2
!skip:
    tax
    stx temp__1
    ldx data__circle_top_list,y
    txa
    cmp data__circle_bottom_list,y
    beq draw_edge_column                // not lit at all
    lda data__row_code_list,x
    ldx temp__1
    clc
    adc ptr__column_code_lo_list,x
    sta ptr__work_2
    lda ptr__column_code_hi_list,x
    adc #0
    sta ptr__work_2+1
    ldx data__circle_bottom_list,y
    lda data__row_code_list,x
    ldx temp__1
    clc
    adc ptr__column_code_lo_list,x
    sta ptr__work_1
    lda ptr__column_code_hi_list,x
    adc #0
    sta ptr__work_1+1
    ldx #0
    lda (ptr__work_1,x)
    pha
    lda #OPCODE_RTS
    sta (ptr__work_1,x)
    jsr call_column_code
    ldx #0
    pla
    sta (ptr__work_1,x)
draw_edge_column:
    lda flag__is_edge_due
    bne !skip+
    rts
!skip:
    // from the top down: dark where it was light before, faint, dim; then the same below
    sty temp__3                         // the screen column
    ldx flag__is_screen_b_shown
    tya
    clc
    adc data__screen_table_list+2,x     // the hidden screen is the other one
    sta temp__kept_1                    // the column in the tables of the dark
    tax
    lda #CHAR_DARK
    sta temp__1
    lda data__circle_top_list+2*VISIBLE_COLUMNS,y
    sta temp__2
    lda data__dark_top_list,x
    jsr fill_rows
    ldy temp__3
    lda #CHAR_FAINT
    sta temp__1
    lda data__circle_top_list+VISIBLE_COLUMNS,y
    sta temp__2
    lda data__circle_top_list+2*VISIBLE_COLUMNS,y
    jsr fill_rows
    lda #CHAR_DIM
    sta temp__1
    lda data__circle_top_list,y
    sta temp__2
    lda data__circle_top_list+VISIBLE_COLUMNS,y
    jsr fill_rows
    lda data__circle_bottom_list+VISIBLE_COLUMNS,y
    sta temp__2
    lda data__circle_bottom_list,y
    jsr fill_rows
    lda #CHAR_FAINT
    sta temp__1
    lda data__circle_bottom_list+2*VISIBLE_COLUMNS,y
    sta temp__2
    lda data__circle_bottom_list+VISIBLE_COLUMNS,y
    jsr fill_rows
    lda #CHAR_DARK
    sta temp__1
    ldx temp__kept_1
    lda data__dark_bottom_list,x
    sta temp__2
    lda data__circle_bottom_list+2*VISIBLE_COLUMNS,y
    jsr fill_rows
    ldx temp__kept_1
    lda data__circle_top_list+2*VISIBLE_COLUMNS,y
    sta data__dark_top_list,x
    lda data__circle_bottom_list+2*VISIBLE_COLUMNS,y
    sta data__dark_bottom_list,x
    rts

//----------------------------------------------------------------------------------------------------------------------
// Fills rows of a column of the hidden screen with one character.
// Requires:
// - A: first row
// - Y: screen column
// - temp__1: character
// - temp__2: row after the last; nothing happens when that is not below the first
// Preserves:
// - Y
//----------------------------------------------------------------------------------------------------------------------
fill_rows:
    cmp temp__2
    bcs !return+
    tax
!loop:
    lda speech.data__row_offset_lo_list+2,x
    sta ptr__work_1
    lda flag__is_screen_b_shown
    bne !screen_a+
    lda speech.data__row_offset_hi_list+2,x
    ora #>SCREEN_B
    bne !put+
!screen_a:
    lda speech.data__row_offset_hi_list+2,x
    ora #>SCREEN_A
!put:
    sta ptr__work_1+1
    lda temp__1
    sta (ptr__work_1),y
    inx
    cpx temp__2
    bcc !loop-
!return:
    rts

// Jumps into the column code at ptr__work_2.
call_column_code:
    jmp (ptr__work_2)

// The four pieces of column code: left and right halves for screen A, then for screen B.
ptr__column_code_lo_list:
    .byte <scroll.draw_left_halves_a, <scroll.draw_right_halves_a
    .byte <scroll.draw_left_halves_b, <scroll.draw_right_halves_b
ptr__column_code_hi_list:
    .byte >scroll.draw_left_halves_a, >scroll.draw_right_halves_a
    .byte >scroll.draw_left_halves_b, >scroll.draw_right_halves_b

// Where each row begins in the column code, and where the code ends.
data__row_code_list:
    .fill PLAYFIELD_ROWS+1, i*9

// Radius of the light at every step, in characters, and two more for the edge of the widest; then its square.
.function radius(step) { .return LIGHT_RADIUS + step * (LIGHT_RADIUS_DAY - LIGHT_RADIUS) / LIGHT_DAY }
data__radius_square_lo_list:
    .fill LIGHT_DAY+3, <[pow(radius(i), 2)]
data__radius_square_hi_list:
    .fill LIGHT_DAY+3, >[pow(radius(i), 2)]

// Square of a column's distance from the middle, made a little uneven, so that the edge looks ragged.
.function columnSquare(i) { .return i * i + round(4 * sin(i * 2.4)) + 4 }
data__column_square_lo_list:
    .fill LIGHT_CENTER_COL+1, <columnSquare(i)
data__column_square_hi_list:
    .fill LIGHT_CENTER_COL+1, >columnSquare(i)

// Squares of the rows' distances.
data__square_list:
    .fill LIGHT_CENTER_ROW+1, i*i

// Color of the ground and of everything light for each step: night, the red of dusk and dawn, day.
data__ground_color_list:
    .fill LIGHT_DAY+1, i < 6 ? COLOR_GROUND_NIGHT : COLOR_GROUND
data__light_color_list:
    .fill LIGHT_DAY+1, i < 6 ? COLOR_LIGHT_NIGHT : i < 12 ? COLOR_LIGHT_DUSK : COLOR_LIGHT

// Where each screen's columns begin in data__dark_top_list: A, B, and once more A and B in the order of hidden ones.
data__screen_table_list:
    .byte 0, VISIBLE_COLUMNS, VISIBLE_COLUMNS, 0

// Step of the light in use, and the one outside the mine: LIGHT_NIGHT to LIGHT_DAY, or LIGHT_UNKNOWN in a new game.
data__light:
    .byte 0
data__outside_light:
    .byte 0

// The step it moves to, and the frames to the next one.
data__light_goal:
    .byte 0
cnt__light_delay:
    .byte 1

// DAY, NIGHT or IN_MINE: anything but DAY leaves only a circle of light.
flag__is_night:
    .byte 0

// The two colors all bush characters share besides black.
data__ground_color:
    .byte COLOR_GROUND
data__light_color:
    .byte COLOR_LIGHT

// Step of the light whose edge is on each screen, LIGHT_UNKNOWN when it has to be drawn from scratch.
data__screen_light_list:
    .byte 0, 0

// Step of the light the hidden screen is being drawn for, and whether its edge has to be drawn.
data__drawn_light:
    .byte 0
flag__is_edge_due:
    .byte 0
