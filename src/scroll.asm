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
    lda data__camera_step_x
    ora data__camera_step_y
    bne !skip+
    ldx flag__is_screen_b_shown         // standing still while the light changes: only another screen can show it
    lda light.data__light
    cmp light.data__screen_light_list,x
    bne cross_character
!skip:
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
    jsr light.start_edge
    lda flag__is_screen_b_shown
    beq !skip+
    jmp patch_screen_a
!skip:
    jmp patch_screen_b

//----------------------------------------------------------------------------------------------------------------------
// Writes the map rows and the first column into the column code of one screen, and the tile tables when they have to
// change.
// Requires:
// - even, odd: column code for left and right halves of tiles
// Notes:
// - Rows are patched in pairs, the two halves of a tile, which lie on the same map page. When the first row is a lower
//   half, the pair begins a row above the code, and in the other case the last pair ends a row below it. That is why
//   there is a little room around each piece of column code.
// - The tables only change when the first row was the other half the last time this screen was drawn.
//----------------------------------------------------------------------------------------------------------------------
.macro patch_columns(even, odd) {
    ldy #9
    lda data__hidden_char_y
    lsr
    bcc !skip+
    ldy #0                              // the first pair begins a row higher
    clc
!skip:
    adc #>MAP
    tax                                 // map page of the first pair
    clc
!loop:
    lda data__hidden_char_x
    sta even - 9 + 1,y
    sta odd - 9 + 1,y
    sta even + 1,y
    sta odd + 1,y
    txa
    sta even - 9 + 2,y
    sta odd - 9 + 2,y
    sta even + 2,y
    sta odd + 2,y
    inx
    tya
    adc #2*9
    tay
    cmp #24*9
    bcc !loop-
    lda data__hidden_char_y
    and #1
    cmp data__patched_half
    beq !return+
    sta data__patched_half
    eor #1
    tay
    beq !skip+
    ldy #9
!skip:
    clc
!loop:
    lda #>data__tile_top_left_char_list
    sta even - 9 + 5,y
    lda #>data__tile_top_right_char_list
    sta odd - 9 + 5,y
    lda #>data__tile_bottom_left_char_list
    sta even + 5,y
    lda #>data__tile_bottom_right_char_list
    sta odd + 5,y
    tya
    adc #2*9
    tay
    cmp #24*9
    bcc !loop-
!return:
    rts
// The half of a tile the first row was, the last time.
data__patched_half:
    .byte 255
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
    .fill 9, 0                          // written to by patch_columns
}

// Sets up the column code of screen A.
patch_screen_a:
    patch_columns(draw_left_halves_a, draw_right_halves_a)

// Sets up the column code of screen B.
patch_screen_b:
    patch_columns(draw_left_halves_b, draw_right_halves_b)

// The first piece needs that room above it as well.
    .fill 9, 0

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
    bne !next+
    jsr light.finish_edge
    ldy #VISIBLE_COLUMNS
    sec
!next:
    tya
    sbc #VISIBLE_COLUMNS                // all columns there: look for the colors, row by row
    jmp find_row_colors
!skip:
    tya
    clc
    adc data__hidden_char_x
    lsr                                 // carry = right half of a tile
    lda light.flag__is_night
    beq !skip+
    jmp light.draw_night_column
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
!next_run:                              // up to four, 64 bytes apart
    lda data__map_color_run_list,x
    cmp temp__3
    beq !skip+
    bcs !done+                          // begins to the right of the view
!skip:
    sta ptr__work_1
    lda data__map_color_run_list+$100,x
    cmp data__hidden_char_x
    bcc !done+                          // ends to the left of it
    sta ptr__work_1+1
    lda ptr__work_1
    sec
    sbc data__hidden_char_x
    bcs !skip+
    lda #0
!skip:
    cmp temp__2
    bcs !skip+
    sta temp__2
!skip:
    lda ptr__work_1+1
    cmp temp__3
    bcc !skip+
    lda temp__3
!skip:
    sec
    sbc data__hidden_char_x
    clc
    adc #1
    cmp temp__4
    bcc !done+
    sta temp__4
!done:
    txa
    clc
    adc #64
    tax
    bcc !next_run-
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
    jsr light.forget_edges
    jsr draw_whole_screen
    jsr forget_colors
    lda #0
    sta flag__is_screen_b_shown
    sta display.flag__is_next_screen_b
    sta display.flag__is_shown_screen_b
    jsr color_upper_rows
    jsr color_lower_rows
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
    ldx flag__is_screen_b_shown
    lda #LIGHT_UNKNOWN                  // the bubble is still on that one
    sta light.data__screen_light_list,x
    jmp display.swap_screens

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
