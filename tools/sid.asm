// The music and the sound effects on their own, for skip.sid. tools/make_sid.py assembles this and adds the header.
// Songs: 0 the title tune, 1 the game tune, 2 the tune of a lost life, then the sound effects in the order of their numbers.
#import "../src/layout.asm"
#import "../src/io.asm"
#import "../src/const.asm"
#import "../src/variables.asm"
.const FIRST_EFFECT = 3

    * = $1000
    jmp init_song
    jmp play_song

// Requires:
// - A: song
init_song:
    sta data__song
    tax
    ldy #0
    lda data__tune_list,x
    jsr sound.init_music
    lda data__song
    sec
    sbc #FIRST_EFFECT
    bcc !return+
    ldy #%0000_1111                     // full volume without a filter
    sty SIGVOL
    jsr sound.play_sound
!return:
    rts

play_song:
    lda data__song
    cmp #FIRST_EFFECT
    bcs !skip+
    jmp sound.play_music
!skip:
    jmp sound.run_sound

data__song:
    .byte 0

// The tune of each song. A sound effect starts one too, which is never played.
data__tune_list:
    .byte TUNE_TITLE, TUNE_GAME, TUNE_DEATH
    .fill 16, TUNE_GAME

#import "../src/frequencies.asm"
.namespace sound {
data__frequency_lo_list:
    frequency_lo_table()
data__frequency_hi_list:
    frequency_hi_table()
}
#import "../src/sound.asm"
