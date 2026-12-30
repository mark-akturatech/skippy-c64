#importonce
.filenamespace startup
//----------------------------------------------------------------------------------------------------------------------
// Start-up
// Puts the graphics where the VIC sees them and unpacks the map, once.
// All of it, code and data, lies where the way maps will be, and is gone when the first mission starts.
//----------------------------------------------------------------------------------------------------------------------

//----------------------------------------------------------------------------------------------------------------------
// Builds the character sets, the sprite pictures and the map in their final places.
// Notes:
// - The program file is smaller than what it needs in memory: letters come from the ROM, pictures that look right are
//   mirrored from those that look left, and the map is stored with one byte to a tile.
//----------------------------------------------------------------------------------------------------------------------
prepare_memory:
    lda #MEMORY_CHARACTER_ROM           // character ROM visible: take the letters from it
    sta R6510
    ldx #0
!loop:
    lda CHARACTER_ROM,x                 // both halves of 64 characters
    sta data__font_copy,x
    lda CHARACTER_ROM+$100,x
    sta data__font_copy+$100,x
    inx
    bne !loop-
    lda #MEMORY_ALL_RAM                 // all RAM
    sta R6510
    lda #<data__extra_sprite_list       // first of all what the bush characters will be written over
    sta ptr__work_2
    lda #>data__extra_sprite_list
    sta ptr__work_2+1
    ldx #0
copy_extra_picture:
    lda data__extra_picture_list,x
    jsr get_picture_address
    ldy #63
!loop:
    lda (ptr__work_2),y
    sta (ptr__work_1),y
    dey
    bpl !loop-
    lda ptr__work_2
    clc
    adc #64
    sta ptr__work_2
    bcc !skip+
    inc ptr__work_2+1
!skip:
    inx
    cpx #EXTRA_SPRITE_COUNT
    bne copy_extra_picture
    copy_pages(data__mine_map, OTHER_MAP, ceil(CAVE_COLUMNS*CAVE_ROWS/256))
    copy_pages(data__bush_charset, CHARSET_BUSH, 8)
    copy_pages(data__title_charset, CHARSET_TITLE, 6)
    ldx #0
!loop:
    lda data__font_copy,x
    sta CHARSET_TEXT,x
    lda data__font_copy+$100,x
    sta CHARSET_TEXT+$100,x
    lda charset_parts.data__panel_char_list,x
    sta CHARSET_TEXT+$200,x
    inx
    bne !loop-
    // speech bubble letters: the same font, with the letter cut out of white
    ldx #0
!loop:
    lda data__font_copy,x
    eor #$FF
    sta CHARSET_BUSH,x
    inx
    cpx #27*8
    bne !loop-
    ldx #7
!loop:
    lda #$FF
    sta CHARSET_BUSH,x
    lda data__font_copy+39*8,x
    eor #$FF
    sta CHARSET_BUSH+27*8,x
    lda data__font_copy+33*8,x
    eor #$FF
    sta CHARSET_BUSH+28*8,x
    lda data__font_copy+63*8,x
    eor #$FF
    sta CHARSET_BUSH+29*8,x
    lda data__font_copy+44*8,x
    eor #$FF
    sta CHARSET_BUSH+30*8,x
    lda data__font_copy+46*8,x
    eor #$FF
    sta CHARSET_BUSH+31*8,x
    dex
    bpl !loop-
    ldx #8*8-1
!loop:
    lda charset_parts.data__bubble_char_list,x
    sta CHARSET_BUSH+32*8,x
    dex
    bpl !loop-
    // sprites, then the mirrored ones
    copy_pages(data__sprite_list, SPRITE_PICTURES, ceil(SPRITE_COUNT/4))
    ldx #0
mirror_picture:
    stx temp__kept_1
    lda data__mirrored_picture_list,x
    jsr get_picture_address
    lda ptr__work_1
    sta ptr__work_2
    lda ptr__work_1+1
    sta ptr__work_2+1
    ldx temp__kept_1
    lda data__right_picture_list,x
    jsr get_picture_address
    ldx temp__kept_1
    lda flag__is_mirrored_hires_list,x
    sta temp__kept_2
    ldy #0
mirror_row:
    lda (ptr__work_2),y
    jsr mirror_byte
    iny
    iny
    sta (ptr__work_1),y
    dey
    lda (ptr__work_2),y
    jsr mirror_byte
    sta (ptr__work_1),y
    iny
    lda (ptr__work_2),y
    jsr mirror_byte
    dey
    dey
    sta (ptr__work_1),y
    iny
    iny
    iny
    cpy #63                             // bytes of a picture
    bne mirror_row
    ldx temp__kept_1
    inx
    cpx #MIRRORED_COUNT+4
    bne mirror_picture
    ldx #0                              // logo letters
!loop:
    lda data__title_letter_list,x
    sta SPRITE_PICTURES+SPRITE_LETTERS*64,x
    lda data__title_letter_list+$40,x
    sta SPRITE_PICTURES+SPRITE_LETTERS*64+$40,x
    inx
    bne !loop-
    lda #63
    sta temp__kept_1
spread_map_row:
    lda temp__kept_1                    // from MAP + 128 * row
    lsr
    ora #>MAP
    sta ptr__work_1+1
    lda #0
    ror
    sta ptr__work_1
    lda temp__kept_1                    // to MAP + 256 * row
    clc
    adc #>MAP
    sta ptr__work_2+1
    lda #0
    sta ptr__work_2
    ldx #127
!loop:
    txa
    tay
    lda (ptr__work_1),y
    pha
    txa
    asl
    tay
    pla
    sta (ptr__work_2),y
    iny
    sta (ptr__work_2),y
    dex
    bpl !loop-
    dec temp__kept_1
    bpl spread_map_row
    lda #0
    sta IRQ_VECTOR+1
    lda #<display.ignore_nmi            // the RESTORE key does nothing
    sta NMI_VECTOR
    lda #>display.ignore_nmi
    sta NMI_VECTOR+1
    lda #MEMORY_RAM_AND_IO              // RAM and I/O, no ROM
    sta R6510
    lda #%0011_1111
    sta C2DDRA
    lda #%0000_0100                     // VIC sees $C000-$FFFF, and the serial bus is free
    sta CI2PRA
    lda #0
    sta ptr__map_row
    sta ptr__map_tile
    sta ptr__way_row
    lda #$A7
    sta data__random_lo
    sta data__random_hi
    rts

//----------------------------------------------------------------------------------------------------------------------
// Reads the records of earlier games from the disk, if there are any.
// Notes:
// - They are loaded to one side first: only a file with the right mark is believed.
// - The disk is the one the game came from. A game that came from anywhere else keeps no records, and leaves the serial
//   bus alone: a drive that is not ready could hold it up for ever.
//----------------------------------------------------------------------------------------------------------------------
load_records:
    ldx FA
    cpx #FIRST_DRIVE
    bcs !next+
    lda #RTS
    sta records.save_records            // nothing will be saved either
    rts
!next:
    lda #1
    ldy #0
    jsr SETLFS
    lda #records.RECORD_NAME_LENGTH
    ldx #<records.txt__record_name
    ldy #>records.txt__record_name
    jsr SETNAM
    lda #0
    ldx #<data__loaded_records
    ldy #>data__loaded_records
    jsr LOAD
    bcs !return+
    lda data__loaded_records
    cmp #RECORD_MARK
    bne !return+
    ldx #records.data__record_list_end - records.data__record_list - 1
!loop:
    lda data__loaded_records,x
    sta records.data__record_list,x
    dex
    bpl !loop-
    jmp card.count_stars
!return:
    rts

// Where they are loaded to.
data__loaded_records:
    .fill 32, 0

//----------------------------------------------------------------------------------------------------------------------
// Copies whole pages.
// Requires:
// - from, to: addresses
// - n: number of pages of 256 bytes
//----------------------------------------------------------------------------------------------------------------------
.macro copy_pages(from, to, n) {
    ldx #0
!loop:
    .for (var i = 0; i < n; i++) {
        lda from + i*256,x
        sta to + i*256,x
    }
    inx
    beq !next+
    jmp !loop-
!next:
}

//----------------------------------------------------------------------------------------------------------------------
// Works out where a sprite picture lies.
// Requires:
// - A: picture number
// Mutates:
// - ptr__work_1: its address
//----------------------------------------------------------------------------------------------------------------------
get_picture_address:
    clc
    adc #[SPRITE_PICTURES-VIC_BANK]/64  // numbers from 128 on wrap round to the start of the bank
    sta ptr__work_1+1
    lda #0
    lsr ptr__work_1+1
    ror
    lsr ptr__work_1+1
    ror
    sta ptr__work_1
    lda ptr__work_1+1
    clc
    adc #>VIC_BANK
    sta ptr__work_1+1
    rts

//----------------------------------------------------------------------------------------------------------------------
// Turns a byte of a sprite picture round.
// Requires:
// - A: the byte
// - temp__kept_2: 1 for a hi-res picture, whose single bits change places; 0 for multicolor, whose bit pairs do
// Preserves:
// - Y
// Mutates:
// - A: the mirrored byte
//----------------------------------------------------------------------------------------------------------------------
mirror_byte:
    sta temp__1
    lda temp__kept_2
    beq mirror_bit_pairs
    lda #0
    ldx #8
!loop:
    lsr temp__1
    rol
    dex
    bne !loop-
    rts
mirror_bit_pairs:
    lda #0
    ldx #4
!loop:
    asl
    asl
    sta temp__2
    lda temp__1
    and #3
    ora temp__2
    lsr temp__1
    lsr temp__1
    dex
    bne !loop-
    rts

// The pictures to be mirrored at start-up, and for each of them whether it is hi-res.
data__mirrored_picture_list:
    .fill MIRRORED_COUNT, mirroredPictures.get(i)
    .byte SPRITE_EMU_0, SPRITE_EMU_0+1, SPRITE_EMU_0+2, SPRITE_RIDER
flag__is_mirrored_hires_list:
    .fill MIRRORED_COUNT, mirroredHires.get(i)
    .byte 0, 0, 0, 0
// Where the mirrored ones go.
data__right_picture_list:
    .fill MIRRORED_COUNT, SPRITE_COUNT + i
    .byte SPRITE_EMU_RIGHT_0, SPRITE_EMU_RIGHT_0+1, SPRITE_EMU_RIGHT_0+2, SPRITE_RIDER_RIGHT

// Numbers of the pictures that lie apart, in the order they are loaded.
data__extra_picture_list:
    .fill EXTRA_SPRITE_COUNT, extraPictures.get(i)
