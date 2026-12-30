#importonce
.filenamespace display
//----------------------------------------------------------------------------------------------------------------------
// Raster interrupts and sprite list
// Shows the frame the main program prepared, with 15 things on 6 sprites, and sorts the list for it.
//----------------------------------------------------------------------------------------------------------------------

//----------------------------------------------------------------------------------------------------------------------
// Raster interrupt below the playfield, line LINE_FRAME_END: takes over the prepared frame, switches to the panel and
// sets the first six listed sprites.
// Notes:
// - Sprites 0 and 1, outline and body, always belong to Skip.
// - Without a prepared frame the old one is shown again, and cnt__late_frames counts it.
//----------------------------------------------------------------------------------------------------------------------
show_prepared_frame:
    pha
    txa
    pha
    tya
    pha
    asl VICIRQ
    lda #TEXT_MODE_ON
    sta SCROLY
    lda #COLUMNS_38
    sta SCROLX
    lda #BLACK
    sta BGCOL0
    lda flag__is_frame_ready
    beq keep_old_frame
    lda #0                              // the prepared frame becomes the shown one
    sta flag__is_frame_ready
    lda data__build_queue_offset
    sta data__irq_queue_offset
    eor #$20
    sta data__build_queue_offset
    lda cnt__next_sprites
    sta cnt__irq_sprites
    lda data__next_scroll_x
    sta data__shown_scroll_x
    lda data__next_scroll_y
    sta data__shown_scroll_y
    lda flag__is_next_screen_b
    sta flag__is_shown_screen_b
    ldx #2
!loop:
    lda data__next_skip_list,x
    sta data__shown_skip_list,x
    dex
    bpl !loop-
    lda data__next_skip_list+3
    sta data__shown_skip_list+3
    lda data__next_skip_list+4
    sta data__shown_skip_list+4
    jmp show_frame
keep_old_frame:
    inc cnt__late_frames                // the main program was late: the old frame stays
show_frame:
    lda flag__is_shown_screen_b
    beq !skip+
    lda #VIDEO_SCREEN_B
!skip:
    ora #VIDEO_TEXT_CHARSET
    sta VMCSB
    // Skip owns sprites 0 (outline) and 1 (body)
    lda data__shown_skip_list
    sta SP0X
    sta SP1X
    lda data__shown_skip_list+1
    sta temp__skip_x_hi
    lda data__shown_skip_list+2
    sta SP0Y
    sta SP1Y
    lda data__shown_skip_list+3
    sta SCREEN_A+SPRITE_POINTERS
    sta SCREEN_B+SPRITE_POINTERS
    lda data__shown_skip_list+4
    sta SCREEN_A+SPRITE_POINTERS+1
    sta SCREEN_B+SPRITE_POINTERS+1
    lda #BLACK
    sta SP0COL
    ldx #ORANGE
    lda skip.cnt__perfect_hops          // at full speed he glows
    cmp #PERFECT_HOPS_MAX
    bne !skip+
    lda cnt__frame
    and #4
    beq !skip+
    ldx #YELLOW
!skip:
    stx SP1COL
    lda #COLOR_SHADE
    sta SPMC0
    lda #LIGHT_RED
    sta SPMC1
    lda temp__skip_x_hi
    sta MSIGX
    lda #%0000_0010
    sta SPMC
    ldy #0
    sty idx__irq_sprite
set_first_sprites:
    cpy cnt__irq_sprites
    beq enable_sprites
    cpy #REUSED_SPRITES
    beq enable_sprites
    jsr put_sprite
    inc idx__irq_sprite
    ldy idx__irq_sprite
    jmp set_first_sprites
enable_sprites:
    ldy cnt__irq_sprites
    cpy #REUSED_SPRITES+1
    bcc !skip+
    ldy #REUSED_SPRITES
!skip:
    lda data__sprite_enable_list,y
    sta SPENA
    lda #LINE_PANEL_END
    sta RASTER
    lda #<leave_panel
    sta IRQ_VECTOR
    lda #>leave_panel
    sta IRQ_VECTOR+1
    inc flag__did_frame_start
    pla
    tay
    pla
    tax
    pla
    rti

//----------------------------------------------------------------------------------------------------------------------
// Gives the next listed sprite to one of the VIC's sprites 2 to 7.
// Requires:
// - Y: place in the list
//----------------------------------------------------------------------------------------------------------------------
put_sprite:
    lda data__sprite_register_list,y
    tax
    tya
    ora data__irq_queue_offset
    tay
    lda data__queue_y_list,y
    sta SP0Y,x
    lda data__queue_x_lo_list,y
    sta SP0X,x
    txa
    lsr
    tax
    lda data__queue_x_hi_list,y
    beq !skip+
    lda MSIGX
    ora data__bit_list,x
    bne !next+
!skip:
    lda MSIGX
    and data__other_bits_list,x
!next:
    sta MSIGX
    lda flag__is_queue_multicolor_list,y
    beq !skip+
    lda SPMC
    ora data__bit_list,x
    bne !next+
!skip:
    lda SPMC
    and data__other_bits_list,x
!next:
    sta SPMC
    lda data__queue_picture_list,y
    sta SCREEN_A+SPRITE_POINTERS,x
    sta SCREEN_B+SPRITE_POINTERS,x
    lda data__queue_color_list,y
    sta SP0COL,x
    rts

// Offset of the position registers for each place in the list: sprites 2 to 7 take turns.
data__sprite_register_list:
    .fill SLOT_COUNT+1, 4 + 2 * mod(i, REUSED_SPRITES)

// Bit of each sprite in the VIC's registers, and all bits but that one.
data__bit_list:
    .fill 8, 1<<i
data__other_bits_list:
    .fill 8, 255-[1<<i]

// Sprites switched on for 0 to 6 listed ones; Skip's two are always on.
data__sprite_enable_list:
    .byte %0000_0011, %0000_0111, %0000_1111, %0001_1111, %0011_1111, %0111_1111, %1111_1111

//----------------------------------------------------------------------------------------------------------------------
// Raster interrupt below the two rows of the panel: the playfield's fine scroll and characters.
// Notes:
// - Extended and multicolor mode together give a black picture, which hides the change until show_playfield.
// - The vertical scroll is written so that no line matches it too early: a match would draw a row again.
//----------------------------------------------------------------------------------------------------------------------
leave_panel:
    pha
    asl VICIRQ
    lda data__shown_scroll_x
    ora #MULTICOLOR_38
    pha
    save_y()
    lda #66
!loop:
    cmp RASTER
    bne !loop-
    ldy data__shown_scroll_y            // a match with this line would draw the row again: go round it
    cpy #2
    bne !skip+
    ldy #1
!skip:
    tya
    ora #PICTURE_BLACK                  // extended + multicolor = black picture
    sta SCROLY
    pla
    sta SCROLX
    lda flag__is_shown_screen_b
    beq !skip+
    lda #VIDEO_SCREEN_B
!skip:
    ora #VIDEO_SCREEN_A_BUSH
    sta VMCSB
    lda #68
!loop:
    cmp RASTER
    bne !loop-
    lda data__shown_scroll_y
    ora #PICTURE_BLACK
    sta SCROLY
    lda #LINE_PLAYFIELD_START
    sta RASTER
    lda #<show_playfield
    sta IRQ_VECTOR
    lda #>show_playfield
    sta IRQ_VECTOR+1
    restore_y()
    pla
    // fall through

// The RESTORE key does nothing. This is here because the start-up code is gone by the time somebody presses it.
ignore_nmi:
    rti

// Keeps Y during an interrupt.
.macro save_y() {
    sty temp__irq_y
}

// Gets Y back.
.macro restore_y() {
    ldy temp__irq_y
}

// Y of the interrupted program.
temp__irq_y:
    .byte 0

// Raster interrupt at the top of the playfield: turns the picture on in its own colors.
show_playfield:
    pha
    sty temp__irq_y
    asl VICIRQ
    lda data__shown_scroll_y
    ora #PICTURE_ON
    tay
    lda #75
!loop:
    cmp RASTER
    bne !loop-
    sty SCROLY
    ldy #7                              // to the end of the line: newer VICs leave a gray dot where a color changes
!loop:
    dey
    bne !loop-
    lda light.data__ground_color
    sta BGCOL0
    lda #COLOR_SHADE
    sta BGCOL1
    lda light.data__light_color
    sta BGCOL2
    ldy temp__irq_y
    lda cnt__irq_sprites
    cmp #REUSED_SPRITES+1
    bcs !skip+
    jsr arm_frame_end
    pla
    rti
!skip:
    txa
    pha
    tya
    pha
    ldy #REUSED_SPRITES
    sty idx__irq_sprite
    jmp arm_next_sprite

//----------------------------------------------------------------------------------------------------------------------
// Raster interrupt that gives sprites that are done to the next ones on the list.
// Notes:
// - A sprite is free 22 lines below its top edge. When the next one is due within three lines, it is set at once.
//----------------------------------------------------------------------------------------------------------------------
reuse_sprites:
    pha
    txa
    pha
    tya
    pha
    asl VICIRQ
set_next_sprite:
    ldy idx__irq_sprite
    jsr put_sprite
    inc idx__irq_sprite
    ldy idx__irq_sprite
    cpy cnt__irq_sprites
    beq finish_sprites
arm_next_sprite:
    tya                                 // sprite free again 22 lines below its last top edge
    sec
    sbc #REUSED_SPRITES
    ora data__irq_queue_offset
    tay
    lda data__queue_y_list,y
    clc
    adc #22
    sta data__irq_free_line
    sec
    sbc #3
    cmp RASTER
    bcc set_next_sprite
    beq set_next_sprite
    lda data__irq_free_line
    sta RASTER
    lda #<reuse_sprites
    sta IRQ_VECTOR
    lda #>reuse_sprites
    sta IRQ_VECTOR+1
    bne return_from_reuse_sprites
finish_sprites:
    jsr arm_frame_end
return_from_reuse_sprites:
    pla
    tay
    pla
    tax
    pla
    rti

//----------------------------------------------------------------------------------------------------------------------
// Sets the raster interrupt for show_prepared_frame.
// Preserves:
// - X
// - Y
//----------------------------------------------------------------------------------------------------------------------
arm_frame_end:
    lda #LINE_FRAME_END
    sta RASTER
    lda #<show_prepared_frame
    sta IRQ_VECTOR
    lda #>show_prepared_frame
    sta IRQ_VECTOR+1
    rts

// Not zero in a frame with little time left: nobody thinks in it.
flag__is_frame_busy:
    .byte 0

// Frames that were not prepared in time. Only the test programs read it.
cnt__late_frames:
    .byte 0

// High bits of Skip's position, for MSIGX.
temp__skip_x_hi:
    .byte 0

// Skip in the shown frame: x, its high bits for sprites 0 and 1, y, picture of the outline, picture of the body.
data__shown_skip_list:
    .fill 5, 0

// The same for the frame being prepared.
data__next_skip_list:
    .fill 5, 0

// Fine scroll and screen of the shown frame.
data__shown_scroll_x:
    .byte 0
data__shown_scroll_y:
    .byte 3
flag__is_shown_screen_b:
    .byte 0

// The same for the frame being prepared, and the length of its sprite list.
data__next_scroll_x:
    .byte 0
data__next_scroll_y:
    .byte 3
flag__is_next_screen_b:
    .byte 0
cnt__next_sprites:
    .byte 0

//----------------------------------------------------------------------------------------------------------------------
// Waits until the last prepared frame is on screen, then does what cannot wait: the rest of a color change, and the
// music.
//----------------------------------------------------------------------------------------------------------------------
start_frame:
    lda flag__is_frame_ready            // the last prepared frame has to be on screen first
    bne start_frame
    lda flag__did_frame_start
    beq start_frame
    lda #0
    sta flag__did_frame_start
    lda flag__are_lower_colors_due
    sta flag__is_frame_busy             // a frame with little time: nobody thinks in it
    beq !skip+
    jsr scroll.color_lower_rows
    lda #0
    sta flag__are_lower_colors_due
!skip:
    lda cnt__flash
    beq !skip+
    dec cnt__flash
    bne !skip+
    lda #BLACK
    sta EXTCOL
!skip:
    inc cnt__frame
    jsr sound.play_music
    jsr sound.run_sound
    jmp scroll.move_water

// Lights the border up in color A for a moment.
flash_border:
    sta EXTCOL
    lda #FLASH_FRAMES
    sta cnt__flash
    rts

// Frames until the border is black again.
cnt__flash:
    .byte 0

//----------------------------------------------------------------------------------------------------------------------
// Ends a frame: camera, sprite list, then whatever helps the next one until the time is up.
// Notes:
// - When the next frame shows the other screen, its colors are written behind the beam: the upper rows once they have
//   been shown, the lower ones when the playfield has ended.
//----------------------------------------------------------------------------------------------------------------------
finish_frame:
    jsr scroll.move_camera
    jsr actor_display.draw_actors
    jsr sort_sprites
    lda #1
    sta flag__is_frame_ready
    lda flag__is_screen_swap_due
    beq draw_ahead
    // The next frame shows the other screen. Its colors go in behind the beam: the upper
    // rows as soon as they have been shown, the lower ones when the playfield has ended.
    lda #0
    sta flag__is_screen_swap_due
swap_screens:
    lda SCROLY
    bmi swap_screens
    lda RASTER
    cmp #126                            // the first six rows have been shown
    bcc swap_screens
    cmp #236
    bcs swap_screens
    lda flag__is_screen_b_shown
    eor #1
    sta flag__is_screen_b_shown
    jsr scroll.color_upper_rows
    lda #1
    sta flag__are_lower_colors_due
    lda #SCREEN_IS_DRAWN                // the hidden screen is free again
    sta idx__hidden_step
    lda #255
    sta data__hidden_char_x
    rts
draw_ahead:
    lda idx__hidden_step
    cmp #SCREEN_IS_DRAWN
    bcs find_ways
    lda SCROLY
    bmi draw_ahead_column
    lda RASTER
    cmp #232
    bcc draw_ahead_column
    cmp #250
    bcc find_ways
draw_ahead_column:
    jsr scroll.draw_next_step
    jmp draw_ahead
find_ways:
    jmp way.work_on_way_map

//----------------------------------------------------------------------------------------------------------------------
// Puts the slots in order of height and makes the list for the interrupts.
// Notes:
// - The slots keep their order from frame to frame, so the sort has little to do.
// - A slot that would need a seventh sprite on the same lines is left out of this frame.
//----------------------------------------------------------------------------------------------------------------------
sort_sprites:
    ldx #1
sort_next_slot:
    ldy idx__slot_order_list,x
    lda data__slot_y_list,y
    ldy idx__slot_order_list-1,x
    cmp data__slot_y_list,y
    bcs slot_is_placed                  // as most are
    sta temp__1
    ldy idx__slot_order_list,x
    sty temp__2
    stx temp__3
move_slot_down:
    ldy idx__slot_order_list-1,x
    lda data__slot_y_list,y
    cmp temp__1
    bcc place_slot
    beq place_slot
    tya
    sta idx__slot_order_list,x
    dex
    bne move_slot_down
place_slot:
    lda temp__2
    sta idx__slot_order_list,x
    ldx temp__3
slot_is_placed:
    inx
    cpx #SLOT_COUNT
    bne sort_next_slot
    ldy data__build_queue_offset
    sty temp__2                         // first place of this list
    ldx #0
    stx temp__3
list_next_slot:
    stx temp__1
    ldy idx__slot_order_list,x
    lda data__slot_y_list,y
    cmp #246
    bcs end_list
    sta temp__4
    ldx temp__2
    lda temp__3
    cmp #REUSED_SPRITES
    bcc list_slot
    lda data__queue_y_list-6,x          // the sprite it would reuse has to be free
    clc
    adc #25
    bcs skip_slot
    cmp temp__4
    beq list_slot
    bcs skip_slot
list_slot:
    lda temp__4
    sta data__queue_y_list,x
    lda data__slot_x_lo_list,y
    sta data__queue_x_lo_list,x
    lda data__slot_x_hi_list,y
    sta data__queue_x_hi_list,x
    lda data__slot_picture_list,y
    clc
    adc #[SPRITE_PICTURES-VIC_BANK]/64
    sta data__queue_picture_list,x
    lda data__slot_color_list,y
    sta data__queue_color_list,x
    lda flag__is_slot_multicolor_list,y
    sta flag__is_queue_multicolor_list,x
    inc temp__2
    inc temp__3
skip_slot:
    ldx temp__1
    inx
    cpx #SLOT_COUNT
    bne list_next_slot
end_list:
    lda temp__3
    sta cnt__next_sprites
    rts
