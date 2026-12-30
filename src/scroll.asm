#importonce
.filenamespace scroll
//----------------------------------------------------------------------------------------------------------------------
// Scrolling
// Eight-way smooth scrolling between two screens, a column at a time, and the colors that move with it.
//----------------------------------------------------------------------------------------------------------------------

//----------------------------------------------------------------------------------------------------------------------
// Moves the camera toward Skip, at most CAMERA_MAX_STEP pixels a frame.
// Notes:
// - Crossing into the next character needs the hidden screen drawn for that place. Until it is, the camera waits at the
//   edge of the character.
// - The other axis goes on alone.
//----------------------------------------------------------------------------------------------------------------------
move_camera:
    lda data__entity_x_lo_list+ENTITY_SKIP
    sec
    sbc #CAMERA_LEFT_OF_SKIP
    sta data__target_x_lo
    lda data__entity_x_hi_list+ENTITY_SKIP
    sbc #0
    sta data__target_x_hi
    lda data__entity_y_lo_list+ENTITY_SKIP
    sec
    sbc #CAMERA_ABOVE_SKIP
    sta data__target_y_lo
    lda data__entity_y_hi_list+ENTITY_SKIP
    sbc #0
    sta data__target_y_hi
    .for (var a = 0; a < 2; a++) {      // both axes: step = target - camera, at most CAMERA_MAX_STEP
        lda data__target_x_lo + a*2
        sec
        sbc data__camera_x_lo + a*2
        sta temp__1
        lda data__target_x_hi + a*2
        sbc data__camera_x_hi + a*2
        bmi limit_backward
        bne step_forward
        lda temp__1
        cmp #CAMERA_MAX_STEP+1
        bcc add_step
    step_forward:
        lda #CAMERA_MAX_STEP
        bne add_step
    limit_backward:
        cmp #$FF
        bne step_backward
        lda temp__1
        cmp #256-CAMERA_MAX_STEP
        bcs add_step
    step_backward:
        lda #256-CAMERA_MAX_STEP
    add_step:
        sta data__camera_step_x + a
        ldy #0
        cmp #0
        bpl !skip+
        dey
    !skip:
        clc
        adc data__camera_x_lo + a*2
        sta data__new_camera_x + a*2
        tya
        adc data__camera_x_hi + a*2
        sta data__new_camera_x+1 + a*2
        // to characters
        sta temp__2
        lda data__new_camera_x + a*2
        lsr temp__2
        ror
        lsr temp__2
        ror
        lsr temp__2
        ror
        sta data__wanted_char_x + a
    }
    lda data__wanted_char_x
    cmp data__shown_char_x
    bne cross_character
    lda data__wanted_char_y
    cmp data__shown_char_y
    bne cross_character
    jsr take_new_camera                 // still the same characters: only the fine scroll changes
    jmp predict_crossing
cross_character:
    lda idx__hidden_step
    cmp #SCREEN_IS_DRAWN
    bcc draw_wanted_screen
    lda data__wanted_char_x
    cmp data__hidden_char_x
    bne draw_wanted_screen
    lda data__wanted_char_y
    cmp data__hidden_char_y
    bne draw_wanted_screen
    jsr take_new_camera
    lda data__wanted_char_x
    sta data__shown_char_x
    lda data__wanted_char_y
    sta data__shown_char_y
    lda #1
    sta flag__is_screen_swap_due
    lda flag__is_screen_b_shown
    eor #1
    sta display.flag__is_next_screen_b
    jmp set_fine_scroll
draw_wanted_screen:
    lda data__wanted_char_x             // draw what is needed, unless that is being done already
    cmp data__hidden_char_x
    bne !skip+
    lda data__wanted_char_y
    cmp data__hidden_char_y
    beq hold_at_edge
!skip:
    lda data__wanted_char_x
    ldy data__wanted_char_y
    jsr start_hidden_screen
hold_at_edge:
    lda data__wanted_char_x             // each axis goes on alone if it stays in its character,
    cmp data__shown_char_x              // or up to the last pixel of it
    bne hold_x
    lda data__new_camera_x
    sta data__camera_x_lo
    lda data__new_camera_x+1
    sta data__camera_x_hi
    jmp move_y
hold_x:
    lda data__camera_step_x
    bmi !skip+
    lda data__camera_x_lo
    ora #7
    sta data__camera_x_lo
    jmp move_y
!skip:
    lda data__camera_x_lo
    and #$F8
    sta data__camera_x_lo
move_y:
    lda data__wanted_char_y
    cmp data__shown_char_y
    bne !skip+
    lda data__new_camera_y
    sta data__camera_y_lo
    lda data__new_camera_y+1
    sta data__camera_y_hi
    jmp set_fine_scroll
!skip:
    lda data__camera_step_y
    bmi !skip+
    lda data__camera_y_lo
    ora #7
    sta data__camera_y_lo
    jmp set_fine_scroll
!skip:
    lda data__camera_y_lo
    and #$F8
    sta data__camera_y_lo
    jmp set_fine_scroll
predict_crossing:
    // which character edge comes first?
    lda #99
    sta temp__1
    sta temp__2
    ldx #0
    ldy #0
    lda data__camera_step_x
    beq predict_y
    bmi !skip+
    lda data__camera_x_lo
    and #7
    eor #7
    sta temp__1
    ldx #1
    bne predict_y
!skip:
    lda data__camera_x_lo
    and #7
    sta temp__1
    ldx #$FF
predict_y:
    lda data__camera_step_y
    beq choose_nearer_edge
    bmi !skip+
    lda data__camera_y_lo
    and #7
    eor #7
    sta temp__2
    ldy #1
    bne choose_nearer_edge
!skip:
    lda data__camera_y_lo
    and #7
    sta temp__2
    ldy #$FF
choose_nearer_edge:
    lda temp__1
    cmp temp__2
    beq draw_predicted_screen
    bcc !skip+
    ldx #0
    beq draw_predicted_screen
!skip:
    ldy #0
draw_predicted_screen:
    stx temp__3
    sty temp__4
    txa
    ora temp__4
    beq set_fine_scroll
    lda data__shown_char_x
    clc
    adc temp__3
    tax
    lda data__shown_char_y
    clc
    adc temp__4
    tay
    cpx data__hidden_char_x
    bne !skip+
    cpy data__hidden_char_y
    beq set_fine_scroll
!skip:
    txa
    jsr start_hidden_screen
    // fall through

//----------------------------------------------------------------------------------------------------------------------
// Works out the fine scroll of the next frame from the camera.
// Mutates:
// - data__next_scroll_x
// - data__next_scroll_y
//----------------------------------------------------------------------------------------------------------------------
set_fine_scroll:
    lda data__camera_x_lo
    and #7
    eor #7
    sta display.data__next_scroll_x
    lda #10
    sec
    sbc data__camera_y_lo
    and #7
    sta display.data__next_scroll_y
    rts

// Lets the camera take its new place on both axes.
take_new_camera:
    lda data__new_camera_x
    sta data__camera_x_lo
    lda data__new_camera_x+1
    sta data__camera_x_hi
    lda data__new_camera_y
    sta data__camera_y_lo
    lda data__new_camera_y+1
    sta data__camera_y_hi
    rts

// Step of the camera in this frame, signed.
data__camera_step_x:
    .byte 0
data__camera_step_y:
    .byte 0

// Where the camera would like to be, in pixels and in characters.
data__new_camera_x:
    .word 0
data__new_camera_y:
    .word 0
data__wanted_char_x:
    .byte 0
data__wanted_char_y:
    .byte 0

//----------------------------------------------------------------------------------------------------------------------
// Begins to draw the hidden screen for a place.
// Requires:
// - A: character column of its left edge
// - Y: character row of its top edge
// Notes:
// - The column code has an instruction pair for each row, whose addresses are written here once for the whole screen.
//----------------------------------------------------------------------------------------------------------------------
start_hidden_screen:
    sta data__hidden_char_x
    sty data__hidden_char_y
    lda #0
    sta idx__hidden_step
    lda flag__is_screen_b_shown
    beq !skip+
    jmp patch_screen_a
!skip:
    jmp patch_screen_b

//----------------------------------------------------------------------------------------------------------------------
// Writes the map rows and tile tables into the column code.
// Requires:
// - p: 1 when the first row is the lower half of a tile
// - even, odd: column code for left and right halves of tiles
//----------------------------------------------------------------------------------------------------------------------
.macro patch_rows(p, even, odd) {
    ldy #>data__tile_top_left_char_list
    .for (var r = 0; r < PLAYFIELD_ROWS; r++) {
        // A row on the lower half of its tile uses the tables two pages on
        .if (r > 0 && mod(r + p, 2) == 0) inx
        stx even + r*9 + 2
        stx odd + r*9 + 2
    }
    lda data__hidden_char_x
    .for (var r = 0; r < PLAYFIELD_ROWS; r++) {
        sta even + r*9 + 1
        sta odd + r*9 + 1
    }
    .for (var h = 0; h < 2; h++) {
        ldy #>[data__tile_top_left_char_list + h*$200]
        .for (var r = 0; r < PLAYFIELD_ROWS; r++) .if (mod(r + p, 2) == h) sty even + r*9 + 5
        ldy #>[data__tile_top_right_char_list + h*$200]
        .for (var r = 0; r < PLAYFIELD_ROWS; r++) .if (mod(r + p, 2) == h) sty odd + r*9 + 5
    }
    rts
}

//----------------------------------------------------------------------------------------------------------------------
// Chooses between the two halves of a tile for the first row.
// Requires:
// - even, odd: column code for left and right halves of tiles
//----------------------------------------------------------------------------------------------------------------------
.macro patch_columns(even, odd) {
    lda data__hidden_char_y
    lsr
    clc
    adc #>MAP
    tax                                 // map page of the first row
    lda data__hidden_char_y
    and #1
    beq !upper_half+
    jmp !lower_half+
!upper_half:
    patch_rows(0, even, odd)
!lower_half:
    patch_rows(1, even, odd)
}

//----------------------------------------------------------------------------------------------------------------------
// One column of the playfield, unrolled: nine bytes of code to a row.
// Requires:
// - screen: address of the screen
// - Y: map column on entry, then the screen column
//----------------------------------------------------------------------------------------------------------------------
.macro draw_column_code(screen) {
    .for (var r = 0; r < PLAYFIELD_ROWS; r++) {
        ldx MAP,y
        lda data__tile_top_left_char_list,x
        sta screen + [r+2]*40,y
    }
    rts
}

// Sets up the column code of screen A.
patch_screen_a:
    patch_columns(draw_left_halves_a, draw_right_halves_a)

// Sets up the column code of screen B.
patch_screen_b:
    patch_columns(draw_left_halves_b, draw_right_halves_b)

// Draws a column of left tile halves into screen A.
draw_left_halves_a:
    draw_column_code(SCREEN_A)

// Draws a column of right tile halves into screen A.
draw_right_halves_a:
    draw_column_code(SCREEN_A)

// Draws a column of left tile halves into screen B.
draw_left_halves_b:
    draw_column_code(SCREEN_B)

// Draws a column of right tile halves into screen B.
draw_right_halves_b:
    draw_column_code(SCREEN_B)

// Does the next step of the hidden screen: first its columns, then its colors row by row.
draw_next_step:
    ldy idx__hidden_step
    inc idx__hidden_step
    cpy #VISIBLE_COLUMNS
    bcc !skip+
    tya
    sbc #VISIBLE_COLUMNS                // all columns there: look for the colors, row by row
    jmp find_row_colors
!skip:
    tya
    clc
    adc data__hidden_char_x
    lsr                                 // carry = right half of a tile
    lda flag__is_night
    beq !skip+
    jmp draw_night_column
!skip:
    lda flag__is_screen_b_shown
    beq draw_column_b
    bcs !skip+
    jmp draw_left_halves_a
!skip:
    jmp draw_right_halves_a
draw_column_b:
    bcs !skip+
    jmp draw_left_halves_b
!skip:
    jmp draw_right_halves_b

//----------------------------------------------------------------------------------------------------------------------
// Colors some rows of the playfield from the characters on the hidden screen.
// Requires:
// - A: first row
// - Y: row after the last
// Notes:
// - Nearly everything is green, and color memory always is where nothing else is needed. So each row only rewrites the
//   stretch that has other colors now or had them before. Columns count from 1 here, and an empty stretch goes from 255
//   to 0.
//----------------------------------------------------------------------------------------------------------------------
color_rows:
    sta idx__color_row
    sty data__color_row_end
color_next_row:
    ldx idx__color_row
    lda ptr__color_row_lo_list,x
    sta smc__color_dst
    sta smc__char_src
    lda ptr__color_row_hi_list,x
    sta smc__color_dst+1
    sec
    sbc #>[COLOR_MEMORY-SCREEN_A]
    ldy flag__is_screen_b_shown
    beq !skip+
    clc
    adc #>[SCREEN_B-SCREEN_A]
!skip:
    sta smc__char_src+1
    lda data__shown_colors_start_list,x  // the wider one of old and new
    cmp data__hidden_colors_start_list+1,x
    bcc !skip+
    lda data__hidden_colors_start_list+1,x
!skip:
    sta smc__first_col
    ldy data__shown_colors_end_list,x
    tya
    cmp data__hidden_colors_end_list+1,x
    bcs !skip+
    ldy data__hidden_colors_end_list+1,x
!skip:
    lda data__hidden_colors_start_list+1,x
    sta data__shown_colors_start_list,x
    lda data__hidden_colors_end_list+1,x
    sta data__shown_colors_end_list,x
    tya
    beq finish_color_row
!loop:
    ldx smc__char_src: SCREEN_A,y
    lda data__char_color_list,x
    sta smc__color_dst: COLOR_MEMORY,y
    dey
    cpy smc__first_col: #0
    bcs !loop-
finish_color_row:
    inc idx__color_row
    lda idx__color_row
    cmp data__color_row_end
    bne color_next_row
    rts

// Row being colored, and the row after the last.
idx__color_row:
    .byte 0
data__color_row_end:
    .byte 0

// Color memory of each playfield row, one column to the left.
ptr__color_row_lo_list:
    .fill PLAYFIELD_ROWS, <[COLOR_MEMORY + [i+2]*40 - 1]
ptr__color_row_hi_list:
    .fill PLAYFIELD_ROWS, >[COLOR_MEMORY + [i+2]*40 - 1]

// Makes the next color change write every column.
forget_colors:
    ldx #PLAYFIELD_ROWS-1
!loop:
    lda #1
    sta data__shown_colors_start_list,x
    lda #VISIBLE_COLUMNS
    sta data__shown_colors_end_list,x
    dex
    bpl !loop-
    rts

//----------------------------------------------------------------------------------------------------------------------
// Finds the stretch of a tile row that is not green, from the runs the map tool made.
// Requires:
// - A: tile row of the hidden screen, 0 to 11
// Notes:
// - A map row has at most four such runs.
//----------------------------------------------------------------------------------------------------------------------
find_row_colors:
    sta temp__1
    lda data__hidden_char_y
    lsr
    clc
    adc temp__1
    tax                                 // tile row in the map
    lda data__hidden_char_x
    clc
    adc #VISIBLE_COLUMNS-1
    sta temp__3                         // last column in view
    lda #255
    sta temp__2
    lda #0
    sta temp__4
    .for (var i = 0; i < 4; i++) {
        lda data__map_color_run_list+i*64,x
        cmp temp__3
        beq !skip+
        bcs !next_run+                  // begins to the right of the view
    !skip:
        ldy data__map_color_run_list+[i+4]*64,x
        cpy data__hidden_char_x
        bcc !next_run+                  // ends to the left of it
        sec
        sbc data__hidden_char_x
        bcs !skip+
        lda #0
    !skip:
        cmp temp__2
        bcs !skip+
        sta temp__2
    !skip:
        cpy temp__3
        bcc !skip+
        ldy temp__3
    !skip:
        tya
        sec
        sbc data__hidden_char_x
        clc
        adc #1
        cmp temp__4
        bcc !next_run+
        sta temp__4
    !next_run:
    }
    ldy temp__2
    iny
    bne !skip+
    dey                                 // nothing: stays 255
!skip:
    lda temp__1
    asl
    sta temp__1
    lda data__hidden_char_y
    and #1
    eor #1
    ora temp__1                         // both character rows of the tile; one slot spare at either end
    tax
    tya
    sta data__hidden_colors_start_list,x
    sta data__hidden_colors_start_list+1,x
    lda temp__4
    sta data__hidden_colors_end_list,x
    sta data__hidden_colors_end_list+1,x
    rts

// Colors the upper 16 rows behind the beam, while the old picture is still being shown.
color_upper_rows:
    lda #0
    ldy #6
    jsr color_rows
    jsr wait_for_line_164
    lda #6
    ldy #11
    jsr color_rows
    jsr wait_for_line_210
    lda #11
    ldy #16
    jmp color_rows

// Colors the rows below them.
color_lower_rows:
    lda #16
    ldy #PLAYFIELD_ROWS
    jmp color_rows

// Waits until the beam has left the next five rows as well.
wait_for_line_164:
    lda SCROLY
    bmi !return+
    lda RASTER
    cmp #164
    bcc wait_for_line_164
!return:
    rts

// Waits for the five rows after those.
wait_for_line_210:
    lda SCROLY
    bmi !return+
    lda RASTER
    cmp #210
    bcc wait_for_line_210
!return:
    rts

// Columns with other colors than green on the shown screen, for each row.
data__shown_colors_start_list:
    .fill PLAYFIELD_ROWS, 1
data__shown_colors_end_list:
    .fill PLAYFIELD_ROWS, VISIBLE_COLUMNS

// The same for the hidden screen, one row later.
data__hidden_colors_start_list:
    .fill PLAYFIELD_ROWS+3, 255
data__hidden_colors_end_list:
    .fill PLAYFIELD_ROWS+3, 0

//----------------------------------------------------------------------------------------------------------------------
// Sets the colors that all characters of the bush share: by day, at night, or in the mine.
// Requires:
// - idx__mission
//----------------------------------------------------------------------------------------------------------------------
set_daylight:
    ldx game_flow.idx__mission
    lda game_flow.flag__is_mission_at_night_list,x
    ldy mine.flag__is_in_mine
    beq !skip+
    lda #IN_MINE
!skip:
    sta flag__is_night
    tax
    lda data__ground_color_list,x
    sta data__ground_color
    lda data__light_color_list,x
    sta data__light_color
    rts

// By day, at night and in the mine.
data__ground_color_list:
    .byte COLOR_GROUND, COLOR_GROUND_NIGHT, COLOR_GROUND_MINE
data__light_color_list:
    .byte COLOR_LIGHT, COLOR_LIGHT_NIGHT, COLOR_LIGHT_MINE

//----------------------------------------------------------------------------------------------------------------------
// At night, blackens the hidden screen but for the edge of the light.
// Notes:
// - The light stays in the same place on the screen, and so do its edge and the dark. They are written once, and
//   draw_night_column then leaves them alone.
//----------------------------------------------------------------------------------------------------------------------
darken_hidden_screen:
    lda flag__is_night
    bne !skip+
    rts
!skip:
    lda #CHAR_DARK
    ldx #0
    ldy flag__is_screen_b_shown
    beq !screen_b+
!loop:
    .for (var i = 0; i < 4; i++) sta SCREEN_A + 80 + i * 230,x
    inx
    cpx #230
    bne !loop-
    beq !edge+
!screen_b:
    .for (var i = 0; i < 4; i++) sta SCREEN_B + 80 + i * 230,x
    inx
    cpx #230
    bne !screen_b-
!edge:
    ldx #CHAR_FAINT
    lda #0
    jsr draw_light_edge
    ldx #CHAR_DIM
    lda #VISIBLE_COLUMNS
    // fall through

//----------------------------------------------------------------------------------------------------------------------
// Draws one step of the light's edge. The next step, or the bush itself, is drawn over its middle.
// Requires:
// - X: character
// - A: where the step begins in data__edge_top_list and data__edge_bottom_list
//----------------------------------------------------------------------------------------------------------------------
draw_light_edge:
    stx temp__4
    sta temp__3
    lda #VISIBLE_COLUMNS-1
    sta temp__1
!next_column:
    lda temp__1
    clc
    adc temp__3
    tax
    lda data__edge_bottom_list,x
    sta temp__2
    lda data__edge_top_list,x
    cmp #NOT_LIT
    beq !skip+
!next_row:
    pha
    clc
    adc #2
    tay
    lda speech.data__row_offset_lo_list,y
    sta ptr__work_1
    lda speech.data__row_offset_hi_list,y
    ldx flag__is_screen_b_shown
    bne !screen_a+
    ora #>SCREEN_B
    bne !put+
!screen_a:
    ora #>SCREEN_A
!put:
    sta ptr__work_1+1
    ldy temp__1
    lda temp__4
    sta (ptr__work_1),y
    pla
    clc
    adc #1
    cmp temp__2
    bcc !next_row-
    beq !next_row-
!skip:
    dec temp__1
    bpl !next_column-
    rts

//----------------------------------------------------------------------------------------------------------------------
// Draws the lit part of a column at night.
// Requires:
// - Y: screen column
// - C: set for the right half of a tile
// Notes:
// - It jumps into the column code at the first lit row, and for that time puts an RTS behind the last one.
//----------------------------------------------------------------------------------------------------------------------
draw_night_column:
    lda #0                              // which of the four pieces of column code
    rol
    sta temp__1
    lda data__lit_top_list,y
    cmp #NOT_LIT
    beq !return+
    lda temp__1
    ldx flag__is_screen_b_shown
    bne !skip+
    ora #2
!skip:
    tax
    lda data__lit_bottom_list,y
    clc
    adc ptr__column_code_lo_list,x
    sta ptr__work_1
    lda ptr__column_code_hi_list,x
    adc #0
    sta ptr__work_1+1
    lda data__lit_top_list,y
    clc
    adc ptr__column_code_lo_list,x
    sta ptr__work_2
    lda ptr__column_code_hi_list,x
    adc #0
    sta ptr__work_2+1
    ldx #0
    lda #OPCODE_RTS
    sta (ptr__work_1,x)
    jsr call_column_code
    ldx #0
    lda #OPCODE_LDX_ABSOLUTE_Y
    sta (ptr__work_1,x)
!return:
    rts
// Jumps into the column code at ptr__work_2.
call_column_code:
    jmp (ptr__work_2)

// The four pieces of column code: left and right halves for screen A, then for screen B.
ptr__column_code_lo_list:
    .byte <draw_left_halves_a, <draw_right_halves_a, <draw_left_halves_b, <draw_right_halves_b
ptr__column_code_hi_list:
    .byte >draw_left_halves_a, >draw_right_halves_a, >draw_left_halves_b, >draw_right_halves_b

// First and last row of a column that is no farther from the light's center than the radius.
.function lightRows(column, radius) {
    .var ragged = radius + 0.35 * sin(column * 2.4)
    .var square = ragged * ragged - pow(column - LIGHT_CENTER_X, 2)
    .if (square < 0.25) .return List().add(NOT_LIT, 0)
    .var half = sqrt(square)
    .return List().add(max(0, ceil(LIGHT_CENTER_Y - half)), min(PLAYFIELD_ROWS - 2, floor(LIGHT_CENTER_Y + half)))
}

// For each column the first lit row and the row after the last, as places in the column code, nine bytes to a row.
data__lit_top_list:
    .for (var c = 0; c < VISIBLE_COLUMNS; c++) {
        .var rows = lightRows(c, LIGHT_RADIUS)
        .byte rows.get(0) == NOT_LIT ? NOT_LIT : rows.get(0) * 9
    }
// The rows after the last.
data__lit_bottom_list:
    .for (var c = 0; c < VISIBLE_COLUMNS; c++) .byte (lightRows(c, LIGHT_RADIUS).get(1) + 1) * 9

// First and last row of the light's edge: the faint step, then the dim one.
data__edge_top_list:
    .for (var step = 2; step > 0; step--) {
        .for (var c = 0; c < VISIBLE_COLUMNS; c++) .byte lightRows(c, LIGHT_RADIUS + step).get(0)
    }
// The last rows.
data__edge_bottom_list:
    .for (var step = 2; step > 0; step--) {
        .for (var c = 0; c < VISIBLE_COLUMNS; c++) .byte lightRows(c, LIGHT_RADIUS + step).get(1)
    }

// DAY, NIGHT or IN_MINE: anything but DAY leaves only a circle of light.
flag__is_night:
    .byte 0

// The two colors all bush characters share besides black.
data__ground_color:
    .byte COLOR_GROUND
data__light_color:
    .byte COLOR_LIGHT

// Goes to where Skip is and draws everything while the picture is off.
show_place:
    lda #0
    sta YXPAND
    sta SPBGPR
    sta XXPAND
    sta IRQMASK
    sta SCROLY
    sta SPENA
    sta flag__is_screen_swap_due
    sta flag__are_lower_colors_due
    sta flag__is_frame_ready
    sta flag__did_frame_start
    sta data__build_queue_offset
    sta cnt__irq_sprites
    lda #$20
    sta data__irq_queue_offset
    lda data__entity_x_lo_list+ENTITY_SKIP
    sec
    sbc #CAMERA_LEFT_OF_SKIP
    sta data__camera_x_lo
    lda data__entity_x_hi_list+ENTITY_SKIP
    sbc #0
    sta data__camera_x_hi
    lda data__entity_y_lo_list+ENTITY_SKIP
    sec
    sbc #CAMERA_ABOVE_SKIP
    sta data__camera_y_lo
    lda data__entity_y_hi_list+ENTITY_SKIP
    sbc #0
    sta data__camera_y_hi
    jsr set_shown_place
    lda #1
    sta flag__is_screen_b_shown         // so that screen A is the hidden one
    jsr darken_hidden_screen
    jsr draw_whole_screen
    jsr forget_colors
    lda #0
    sta flag__is_screen_b_shown
    sta display.flag__is_next_screen_b
    sta display.flag__is_shown_screen_b
    jsr color_upper_rows
    jsr color_lower_rows
    jsr darken_hidden_screen
    lda #255
    sta data__hidden_char_x
    lda #SCREEN_IS_DRAWN
    sta idx__hidden_step
    jsr panel.draw_panel
    ldx #SLOT_COUNT-1
!loop:
    txa
    sta idx__slot_order_list,x
    lda #SLOT_HIDDEN
    sta data__slot_y_list,x
    dex
    bpl !loop-
    jsr way.reset_way_maps
    jsr set_fine_scroll
    jsr actor_display.draw_actors
    jsr display.sort_sprites
    lda #1
    sta flag__is_frame_ready
    jsr display.arm_frame_end
!loop:
    lda SCROLY
    bpl !loop-
    lda #TEXT_MODE_ON
    sta SCROLY
    asl VICIRQ
    lda #1
    sta IRQMASK
    cli
    rts

//----------------------------------------------------------------------------------------------------------------------
// Works out the character place of the camera.
// Mutates:
// - data__shown_char_x
// - data__shown_char_y
//----------------------------------------------------------------------------------------------------------------------
set_shown_place:
    ldx #2
!loop:
    lda data__camera_x_hi,x
    sta temp__1
    lda data__camera_x_lo,x
    lsr temp__1
    ror
    lsr temp__1
    ror
    lsr temp__1
    ror
    pha
    dex
    dex
    bpl !loop-
    pla
    sta data__shown_char_x
    pla
    sta data__shown_char_y
    rts

// Draws the hidden screen for the shown place at once.
draw_whole_screen:
    lda data__shown_char_x
    ldy data__shown_char_y
    jsr start_hidden_screen
!loop:
    jsr draw_next_step
    lda idx__hidden_step
    cmp #SCREEN_IS_DRAWN
    bne !loop-
    rts

// Takes a speech bubble away: draws the same place on the other screen and shows that.
wipe_bubble:
    jsr draw_whole_screen
    jsr forget_colors
    lda flag__is_screen_b_shown
    eor #1
    sta display.flag__is_next_screen_b
    lda #1
    sta flag__is_screen_swap_due
    jsr display.start_frame
    jsr set_fine_scroll
    jsr actor_display.draw_actors
    jsr display.sort_sprites
    lda #1
    sta flag__is_frame_ready
    lda #0
    sta flag__is_screen_swap_due
    jsr display.swap_screens
    jmp darken_hidden_screen            // the bubble is still on that one

//----------------------------------------------------------------------------------------------------------------------
// Lets the glints on the river drift every eighth frame.
// Notes:
// - The water characters are turned by a pixel pair, so a glint wraps inside its character.
//----------------------------------------------------------------------------------------------------------------------
move_water:
    lda cnt__frame
    and #7
    beq !skip+
    jmp return_from_move_water
!skip:
    .for (var i = 0; i < waterChars.size(); i++) {
        .for (var r = 0; r < 8; r++) {
            // four pixels to a character, so a glint wraps inside it
            lda CHARSET_BUSH + waterChars.get(i)*8 + r
            asl
            adc #0
            asl
            adc #0
            sta CHARSET_BUSH + waterChars.get(i)*8 + r
        }
    }
return_from_move_water:
    rts
