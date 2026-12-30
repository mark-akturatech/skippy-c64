#importonce
.filenamespace records
//----------------------------------------------------------------------------------------------------------------------
// The records
// Stars, the missions reached and the best score, kept in the file SKIP.REC on the disk the game came from.
//----------------------------------------------------------------------------------------------------------------------

//----------------------------------------------------------------------------------------------------------------------
// Writes the records to disk when they are better than what is there.
// Requires:
// - No interrupts, and nobody needs the circle of light: the KERNAL uses pages 2 and 3
// Notes:
// - The KERNAL is switched in for this. Its own variables in the zero page have been left alone by the game, so its
//   vectors and the flag of the RS-232 are all it needs back.
// - When it fails, it is tried again the next time. A game that did not come from a disk has an RTS here instead.
//----------------------------------------------------------------------------------------------------------------------
save_records:
    lda flag__are_records_new
    beq !return+
    lda #0
    sta SIGVOL                          // no note hangs on meanwhile
    lda #MEMORY_KERNAL
    sta R6510
    jsr RESTOR
    lda #0
    sta ENABL                           // or the serial bus waits for the RS-232 for ever
    sta MSGFLG
    lda #1
    ldx FA                              // still the drive the game came from
    ldy #1
    jsr SETLFS
    lda #RECORD_NAME_LENGTH + 3
    ldx #<txt__record_file
    ldy #>txt__record_file
    jsr SETNAM
    lda #<data__record_list
    sta ptr__work_1
    lda #>data__record_list
    sta ptr__work_1+1
    lda #ptr__work_1
    ldx #<data__record_list_end
    ldy #>data__record_list_end
    jsr SAVE
    bcs !skip+
    lda STATUS
    bne !skip+
    sta flag__are_records_new
!skip:
    sei
    lda #MEMORY_RAM_AND_IO
    sta R6510
!return:
    rts

.encoding "petscii_upper"
// Name of the file. In front of it, what has the drive replace an old one.
txt__record_file:
    .text "@0:"
txt__record_name:
    .text "SKIP.REC"
.label RECORD_NAME_LENGTH = * - txt__record_name
.encoding "screencode_upper"

// Not zero when there is something to write.
flag__are_records_new:
    .byte 0

// What the file holds: a mark that tells it from any other file, then the stars of each mission as STAR_ bits, the last
// mission reached, and the best score in tens, two digits to a byte.
data__record_list:
    .byte RECORD_MARK
data__star_list:
    .fill MISSION_COUNT, 0
idx__last_mission:
    .byte 0
data__best_score_list:
    .byte 0, $25, $00
data__record_list_end:
