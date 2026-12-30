#importonce
.filenamespace sound
//----------------------------------------------------------------------------------------------------------------------
// Music and sound effects
// One player for both tunes, and the sound effects, which borrow the drum voice.
//----------------------------------------------------------------------------------------------------------------------

//----------------------------------------------------------------------------------------------------------------------
// Starts a tune.
// Requires:
// - A: TUNE_GAME, TUNE_TITLE or TUNE_DEATH
// - Y: section the game tune starts with, 0 to 5
//----------------------------------------------------------------------------------------------------------------------
init_music:
    sta data__tune
    sty data__tune_section
    lda #0
    sta flag__is_sound_playing
    ldx #$18
!loop:
    sta FRELO1,x
    dex
    bpl !loop-
    ldx #2
init_next_voice:
    txa
    ldy data__tune
    clc
    adc data__tune_order_list,y
    tay
    lda ptr__tune_order_lo_list,y
    sta ptr__order_start_lo_list,x
    lda ptr__tune_order_hi_list,y
    sta ptr__order_start_hi_list,x
    lda ptr__order_start_lo_list,x
    sta ptr__order_lo_list,x
    lda ptr__order_start_hi_list,x
    sta ptr__order_hi_list,x
    lda data__tune
    bne !next+
    ldy data__tune_section              // skip whole sections: one order byte each, voice 1 has commands too
    tya
    cpx #0
    bne !skip+
    lda data__game_section_list,y
!skip:
    clc
    adc ptr__order_lo_list,x
    sta ptr__order_lo_list,x
    bcc !next+
    inc ptr__order_hi_list,x
!next:
    lda #<data__empty_pattern
    sta ptr__pattern_lo_list,x
    lda #>data__empty_pattern
    sta ptr__pattern_hi_list,x
    lda #1
    sta cnt__note_frames_list,x
    lda #4
    sta data__note_rows_list,x
    lda #0
    sta data__transpose_list,x
    sta idx__instrument_list,x
    sta data__waveform_list,x
    sta flag__is_drum_playing_list,x
    sta data__attack_decay_list,x
    sta data__sustain_release_list,x
    sta idx__arpeggio_start_list,x
    sta data__pulse_width_lo_list,x
    sta data__pulse_width_hi_list,x
    dex
    bmi !skip+
    jmp init_next_voice
!skip:
    lda #0
    sta data__volume
    sta data__cutoff_sweep
    sta data__resonance
    sta data__filter_mode
    sta data__cutoff_lo
    lda #15
    sta data__volume_goal
    lda #1
    sta param__fade_frames
    sta cnt__fade
    lda #5
    ldy data__tune
    bne !skip+
    lda #1
!skip:
    sta param__frames_per_row
    lda #$20
    sta data__cutoff_hi
    rts

// Makes every voice read its order list first.
data__empty_pattern:
    .byte PATTERN_END

//----------------------------------------------------------------------------------------------------------------------
// Plays one frame of the tune.
// Notes:
// - A voice is silenced two frames before its next note, so that the envelope starts cleanly. A tie keeps the note
//   sounding.
//----------------------------------------------------------------------------------------------------------------------
play_music:
    ldx #0
play_next_voice:
    dec cnt__note_frames_list,x
    bne prepare_next_note
    jsr read_pattern
    jmp shape_sound
prepare_next_note:
    lda cnt__note_frames_list,x         // hard restart 2 frames before the next event
    cmp #2
    bne shape_sound
    lda ptr__pattern_lo_list,x
    sta ptr__pattern
    lda ptr__pattern_hi_list,x
    sta ptr__pattern+1
    ldy #0
    lda (ptr__pattern),y
    cmp #PATTERN_INSTRUMENT
    bcs !skip+
    cmp #PATTERN_ROWS
    bcc !skip+
    iny
    lda (ptr__pattern),y
!skip:
    cmp #PATTERN_TIE                    // a tie keeps the note sounding
    beq shape_sound
    lda data__waveform_list,x
    and #$FE
    sta data__waveform_list,x
    lda #0
    sta data__attack_decay_list,x
    sta data__sustain_release_list,x
    sta flag__is_drum_playing_list,x
shape_sound:
    jsr shape_voice
    inx
    cpx #3
    bne play_next_voice
    jmp run_volume_and_filter

//----------------------------------------------------------------------------------------------------------------------
// Reads a voice's pattern up to the next note, tie or rest.
// Requires:
// - X: voice
// Preserves:
// - X
//----------------------------------------------------------------------------------------------------------------------
read_pattern:
    lda ptr__pattern_lo_list,x
    sta ptr__pattern
    lda ptr__pattern_hi_list,x
    sta ptr__pattern+1
read_next_event:
    jsr read_pattern_byte
    cmp #PATTERN_END
    bne !skip+
    jsr read_order
    jmp read_next_event
!skip:
    cmp #PATTERN_INSTRUMENT
    bcc !skip+
    and #$3F
    sta idx__instrument_list,x
    jmp read_next_event
!skip:
    cmp #PATTERN_ROWS
    bcc !skip+
    and #$3F
    sta data__note_rows_list,x
    jmp read_next_event
!skip:
    cmp #PATTERN_TIE
    beq set_duration
    cmp #PATTERN_REST
    beq rest_voice
    clc
    adc data__transpose_list,x
    sta data__note_list,x
    jsr start_note
    jmp set_duration
rest_voice:
    lda data__waveform_list,x
    and #$FE
    sta data__waveform_list,x
    lda #0
    sta flag__is_drum_playing_list,x
set_duration:
    lda #0                              // counter = rows * speed
    ldy data__note_rows_list,x
!loop:
    clc
    adc param__frames_per_row
    dey
    bne !loop-
    sta cnt__note_frames_list,x
    lda ptr__pattern
    sta ptr__pattern_lo_list,x
    lda ptr__pattern+1
    sta ptr__pattern_hi_list,x
    rts

//----------------------------------------------------------------------------------------------------------------------
// Reads a byte of the pattern.
// Preserves:
// - X
// Mutates:
// - A: the byte
// - Y: 0
//----------------------------------------------------------------------------------------------------------------------
read_pattern_byte:
    ldy #0
    lda (ptr__pattern),y
    inc ptr__pattern
    bne !return+
    inc ptr__pattern+1
!return:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Reads a byte of the order list.
// Preserves:
// - X
// Mutates:
// - A: the byte
// - Y: 0
//----------------------------------------------------------------------------------------------------------------------
read_order_byte:
    ldy #0
    lda (ptr__order),y
    inc ptr__order
    bne !return+
    inc ptr__order+1
!return:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Walks a voice's order list to its next pattern and does the commands on the way.
// Requires:
// - X: voice
// Preserves:
// - X
//----------------------------------------------------------------------------------------------------------------------
read_order:
    lda ptr__order_lo_list,x
    sta ptr__order
    lda ptr__order_hi_list,x
    sta ptr__order+1
read_next_order:
    jsr read_order_byte
    cmp #ORDER_LOOP
    bne !skip+
    lda ptr__order_start_lo_list,x
    sta ptr__order
    lda ptr__order_start_hi_list,x
    sta ptr__order+1
    jmp read_next_order
!skip:
    cmp #$F0
    bcs run_order_command
    tay
    lda ptr__pattern_start_lo_list,y
    sta ptr__pattern
    lda ptr__pattern_start_hi_list,y
    sta ptr__pattern+1
    lda ptr__order
    sta ptr__order_lo_list,x
    lda ptr__order+1
    sta ptr__order_hi_list,x
    rts
run_order_command:
    sta temp__order_command
    jsr read_order_byte                 // argument
    ldy temp__order_command
    cpy #ORDER_TRANSPOSE
    bne !skip+
    sta data__transpose_list,x
    jmp read_next_order
!skip:
    cpy #ORDER_SPEED
    bne !skip+
    sta param__frames_per_row
    jmp read_next_order
!skip:
    cpy #ORDER_VOLUME
    bne !skip+
    sta data__volume_goal
    jmp read_next_order
!skip:
    cpy #ORDER_CUTOFF
    bne !skip+
    sta data__cutoff_hi
    lda #0
    sta data__cutoff_lo
    jmp read_next_order
!skip:
    cpy #ORDER_SWEEP
    bne !skip+
    sta data__cutoff_sweep
    jmp read_next_order
!skip:
    cpy #ORDER_RESONANCE
    bne !skip+
    sta data__resonance
    jmp read_next_order
!skip:
    cpy #ORDER_FILTER_MODE
    bne !skip+
    sta data__filter_mode
    jmp read_next_order
!skip:
    cpy #ORDER_FADE
    bne !skip+
    sta param__fade_frames
    jmp read_next_order
!skip:
    cpy #ORDER_INSTRUMENT
    bne !skip+
    sta idx__instrument_list,x
!skip:
    jmp read_next_order

//----------------------------------------------------------------------------------------------------------------------
// Loads the instrument for a new note.
// Requires:
// - X: voice
// Preserves:
// - X
//----------------------------------------------------------------------------------------------------------------------
start_note:
    ldy idx__instrument_list,x
    lda data__instrument_attack_decay_list,y
    sta data__attack_decay_list,x
    lda data__instrument_sustain_release_list,y
    sta data__sustain_release_list,x
    lda data__instrument_waveform_list,y
    ora #1
    sta data__waveform_list,x
    lda data__instrument_pulse_width_list,y
    sta data__pulse_width_hi_list,x
    lda #0
    sta data__pulse_width_lo_list,x
    sta flag__is_pulse_narrowing_list,x
    sta idx__vibrato_list,x
    sta data__vibrato_offset_lo_list,x
    sta data__vibrato_offset_hi_list,x
    lda data__instrument_vibrato_delay_list,y
    sta cnt__vibrato_delay_list,x
    lda data__instrument_arpeggio_list,y
    sta idx__arpeggio_start_list,x
    sta idx__arpeggio_list,x
    lda data__instrument_drum_list,y
    sta idx__drum_list,x
    beq !skip+
    lda #1
!skip:
    sta flag__is_drum_playing_list,x
    rts

//----------------------------------------------------------------------------------------------------------------------
// Works out one frame of a voice and writes its registers.
// Requires:
// - X: voice
// Preserves:
// - X
//----------------------------------------------------------------------------------------------------------------------
shape_voice:
    ldy idx__instrument_list,x
    lda data__instrument_drum_list,y
    beq shape_melody
    lda flag__is_drum_playing_list,x    // drum: one wave/pitch pair per frame
    bne !skip+
    jmp write_voice
!skip:
    ldy idx__drum_list,x
    lda data__drum_list,y
    bne !skip+
    sta flag__is_drum_playing_list,x    // end of table: hold
    jmp write_voice
!skip:
    sta data__waveform_list,x
    lda data__drum_list+1,y
    sta data__voice_frequency_hi_list,x
    lda #0
    sta data__voice_frequency_lo_list,x
    iny
    iny
    tya
    sta idx__drum_list,x
    jmp write_voice
shape_melody:
    lda data__note_list,x
    sta temp__note
    lda idx__arpeggio_start_list,x      // arpeggio: one table step per frame
    beq set_pitch
    ldy idx__arpeggio_list,x
    lda data__arpeggio_list,y
    cmp #$81
    bne check_arpeggio_loop
    dey
    lda data__arpeggio_list,y
    jmp !skip+
check_arpeggio_loop:
    cmp #$80
    bne !skip+
    ldy idx__arpeggio_start_list,x
    lda data__arpeggio_list,y
!skip:
    iny
    pha
    tya
    sta idx__arpeggio_list,x
    pla
    clc
    adc temp__note
    sta temp__note
set_pitch:
    ldy temp__note
    lda data__frequency_lo_list,y
    sta data__voice_frequency_lo_list,x
    lda data__frequency_hi_list,y
    sta data__voice_frequency_hi_list,x
    ldy idx__instrument_list,x          // vibrato after a delay
    lda data__instrument_vibrato_depth_list,y
    beq sweep_pulse_width
    sta temp__shift
    lda cnt__vibrato_delay_list,x
    beq !skip+
    dec cnt__vibrato_delay_list,x
    jmp sweep_pulse_width
!skip:
    ldy temp__note                      // step = (freq[n+1]-freq[n]) >> depth
    sec
    lda data__frequency_lo_list+1,y
    sbc data__frequency_lo_list,y
    sta temp__step_lo
    lda data__frequency_hi_list+1,y
    sbc data__frequency_hi_list,y
    sta temp__step_hi
    ldy temp__shift
!loop:
    lsr temp__step_hi
    ror temp__step_lo
    dey
    bne !loop-
    ldy idx__vibrato_list,x
    lda flag__is_vibrato_down_list,y
    bne bend_down
    clc
    lda data__vibrato_offset_lo_list,x
    adc temp__step_lo
    sta data__vibrato_offset_lo_list,x
    lda data__vibrato_offset_hi_list,x
    adc temp__step_hi
    sta data__vibrato_offset_hi_list,x
    jmp add_vibrato
bend_down:
    sec
    lda data__vibrato_offset_lo_list,x
    sbc temp__step_lo
    sta data__vibrato_offset_lo_list,x
    lda data__vibrato_offset_hi_list,x
    sbc temp__step_hi
    sta data__vibrato_offset_hi_list,x
add_vibrato:
    iny
    tya
    and #7
    sta idx__vibrato_list,x
    clc
    lda data__voice_frequency_lo_list,x
    adc data__vibrato_offset_lo_list,x
    sta data__voice_frequency_lo_list,x
    lda data__voice_frequency_hi_list,x
    adc data__vibrato_offset_hi_list,x
    sta data__voice_frequency_hi_list,x
sweep_pulse_width:
    ldy idx__instrument_list,x          // the width swings between an eighth and seven eighths
    lda data__instrument_pulse_sweep_list,y
    beq write_voice
    sta temp__step_lo
    lda flag__is_pulse_narrowing_list,x
    bne narrow_pulse
    clc
    lda data__pulse_width_lo_list,x
    adc temp__step_lo
    sta data__pulse_width_lo_list,x
    lda data__pulse_width_hi_list,x
    adc #0
    sta data__pulse_width_hi_list,x
    cmp #$0E
    bcc write_voice
    lda #1
    sta flag__is_pulse_narrowing_list,x
    bne write_voice
narrow_pulse:
    sec
    lda data__pulse_width_lo_list,x
    sbc temp__step_lo
    sta data__pulse_width_lo_list,x
    lda data__pulse_width_hi_list,x
    sbc #0
    sta data__pulse_width_hi_list,x
    cmp #$02
    bcs write_voice
    lda #0
    sta flag__is_pulse_narrowing_list,x
    // fall through

//----------------------------------------------------------------------------------------------------------------------
// Writes a voice to the SID.
// Requires:
// - X: voice
// Preserves:
// - X
// Notes:
// - While flag__is_music_quiet is set, notes decay fast to a low level instead.
// - The third voice is left alone while a sound effect uses it.
//----------------------------------------------------------------------------------------------------------------------
write_voice:
    cpx #2                              // a sound effect borrows the drum voice
    bne !skip+
    lda flag__is_sound_playing
    beq !skip+
    rts
!skip:
    ldy data__voice_register_list,x
    lda data__voice_frequency_lo_list,x
    sta FRELO1,y
    lda data__voice_frequency_hi_list,x
    sta FREHI1,y
    lda data__pulse_width_lo_list,x
    sta PWLO1,y
    lda data__pulse_width_hi_list,x
    sta PWHI1,y
    lda data__waveform_list,x           // control first, then AD, SR (old hard-restart order)
    sta VCREG1,y
    lda flag__is_music_quiet            // soft: fast decay to a low sustain
    bne !skip+
    lda data__attack_decay_list,x
    sta ATDCY1,y
    lda data__sustain_release_list,x
    sta SUREL1,y
    rts
!skip:
    lda data__attack_decay_list,x
    beq !skip+
    and #$F0
    ora #3
!skip:
    sta ATDCY1,y
    lda data__sustain_release_list,x
    lsr
    lsr
    and #$30
    sta temp__note
    lda data__sustain_release_list,x
    and #$0F
    ora temp__note
    sta SUREL1,y
    rts

// Moves the volume toward its goal, sweeps the filter and writes both.
run_volume_and_filter:
    dec cnt__fade
    bne sweep_filter
    lda param__fade_frames
    sta cnt__fade
    lda data__volume
    cmp data__volume_goal
    beq sweep_filter
    bcc !skip+
    dec data__volume
    jmp sweep_filter
!skip:
    inc data__volume
sweep_filter:
    lda data__cutoff_sweep
    beq write_filter
    ldy #0
    lda data__cutoff_sweep
    bpl !skip+
    dey
!skip:
    clc
    adc data__cutoff_lo
    sta data__cutoff_lo
    tya
    adc data__cutoff_hi
    sta temp__step_lo
    lda data__cutoff_sweep
    bmi !skip+
    lda temp__step_lo
    cmp #$C0
    bcc set_cutoff
    lda #$C0
    bne set_cutoff
!skip:
    lda temp__step_lo
    cmp #$08
    bcs set_cutoff
    lda #$08
set_cutoff:
    sta data__cutoff_hi
write_filter:
    lda #0
    sta CUTLO
    lda data__cutoff_hi
    sta CUTHI
    lda data__resonance
    sta RESON
    lda data__volume
    ldy flag__is_sound_playing
    beq !skip+
    lda #15                             // a sound effect is loud wherever the tune is
!skip:
    ora data__filter_mode
    sta SIGVOL
    rts

//----------------------------------------------------------------------------------------------------------------------
// Starts a sound effect.
// Requires:
// - A: SOUND_ number
// Preserves:
// - X
// Notes:
// - One with a lower number does not cut off one with a higher number.
//----------------------------------------------------------------------------------------------------------------------
play_sound:
    ldy #0
    // fall through

//----------------------------------------------------------------------------------------------------------------------
// Starts a sound effect that sounds higher than usual.
// Requires:
// - A: SOUND_ number
// - Y: what is added to the high byte of its frequency
// Preserves:
// - X
//----------------------------------------------------------------------------------------------------------------------
play_sound_at:
    sty data__wanted_pitch
    tay
    lda flag__is_sound_playing          // a more important sound is not cut off
    beq !skip+
    cpy data__curr_sound
    bcc return_from_play_sound
!skip:
    sty data__curr_sound
    lda data__wanted_pitch
    sta data__sound_pitch
    lda ptr__snd__lo_list,y
    sta ptr__snd__curr
    lda ptr__snd__hi_list,y
    sta ptr__snd__curr+1
    lda #0                              // a silent frame first, so that the envelope starts anew
    sta ATDCY3
    sta SUREL3
    sta VCREG3
    lda #SOUND_STARTS
    sta flag__is_sound_playing
return_from_play_sound:
    rts

//----------------------------------------------------------------------------------------------------------------------
// Plays one frame of the sound effect on the third voice.
// Notes:
// - Each frame has a control byte and the high byte of the frequency; a control byte of 0 ends the sound.
//----------------------------------------------------------------------------------------------------------------------
run_sound:
    lda flag__is_sound_playing
    beq return_from_play_sound
    lsr
    beq !skip+
    sta flag__is_sound_playing          // SOUND_STARTS becomes 1: the next frame is the first one heard
    rts
!skip:
    lda ptr__snd__curr
    sta ptr__pattern
    lda ptr__snd__curr+1
    sta ptr__pattern+1
    ldy #0
    lda (ptr__pattern),y
    bne !skip+
    sta flag__is_sound_playing
    sta VCREG3
    rts
!skip:
    tax
    iny
    lda (ptr__pattern),y
    clc
    adc data__sound_pitch
    bcc !skip+
    lda #255
!skip:
    sta FREHI3
    lda #0
    sta FRELO3
    sta PWLO3
    lda #8
    sta PWHI3
    lda #$02
    sta ATDCY3
    lda #$F4
    sta SUREL3
    stx VCREG3
    lda ptr__snd__curr
    clc
    adc #2
    sta ptr__snd__curr
    bcc !return+
    inc ptr__snd__curr+1
!return:
    rts

// Added to the frequency of the sound effect, and to that of the one that wants to start.
data__sound_pitch:
    .byte 0
data__wanted_pitch:
    .byte 0

// Skip eats a leaf.
snd__leaf:
    .byte $41,$18, $41,$24, $40,$24, 0

// Skip leaves the ground.
snd__hop:
    .byte $11,$08, $11,$0A, $11,$0D, $11,$10, $11,$14, $11,$19, $11,$1F, $10,$1F, 0

// Skip talks.
snd__tch:
    .fill 3, [$81,$F0, $81,$A0, $80,$C0, $80,$C0, $10,$00, $10,$00, $10,$00, $10,$00]
    .byte 0

// A shot.
snd__shot:
    .byte $81,$FF, $81,$60, $81,$40, $81,$2C, $81,$20, $81,$18, $80,$12, $80,$10, $80,$0C, 0

// Skip falls into the river.
snd__splash:
    .byte $81,$30, $81,$48, $81,$60, $81,$78, $81,$90, $81,$70, $81,$50, $80,$40, $80,$30, $80,$20, $80,$18, 0

// The pack howls.
snd__howl:
    .fill 14, [$11,$10+i]
    .fill 16, [$11,$1E+[i & 1]]
    .fill 14, [$11,$1E-i]
    .byte $10,$0F, 0

// The ground shakes: emus.
snd__rumble:
    .fill 26, [$81,$04+[i & 3]*2]
    .fill 6, [$80,$04]
    .byte 0

// The joey climbs on Skip's back.
snd__joey:
    .byte $11,$38, $11,$48, $11,$58, $10,$58, $11,$48, $11,$60, $11,$78, $11,$78, $10,$78, 0

// The boomerang.
snd__power:
    .fill 3, [$41,$1A]
    .fill 3, [$41,$22]
    .fill 3, [$41,$2B]
    .fill 3, [$41,$34]
    .fill 10, [$41,$45-[i & 1]*3]
    .byte $40,$45, 0

// A star on the card at the end of a mission.
snd__star:
    .fill 3, [$41,$34]
    .fill 8, [$41,$4E]
    .fill 6, [$40,$4E]
    .byte 0

// Skip lands on somebody's head.
snd__bop:
    .byte $41,$30, $41,$26, $41,$1C, $41,$12, $41,$24, $41,$38, $41,$48, $40,$48, 0

// The ranger is hurt.
snd__ranger_hurt:
    .fill 16, [$21,$1C-i]
    .byte $20,$08, 0

// Bush tucker, and the patient is aboard.
snd__call:
    .fill 6, [$11,$22]
    .fill 8, [$11,$1C]
    .byte $10,$1C, 0

// The ranger has reached the patient.
snd__win:
    .fill 5, [$41,$11]
    .fill 5, [$41,$16]
    .fill 5, [$41,$1A]
    .fill 12, [$41,$23]
    .byte $40,$23, 0

// Skip is hurt: a crack, then a yelp that falls and falls again.
snd__hurt:
    .byte $81,$FF, $81,$30, $81,$90
    .fill 9, [$21,$38-i*4]
    .byte $81,$50
    .fill 11, [$21,$2C-i*3]
    .byte $20,$08, 0

// Skip has found the patient: a quick run up to a long bright note.
snd__found:
    .fill 4, [$41,$22]
    .byte $40,$22
    .fill 4, [$41,$2B]
    .byte $40,$2B
    .fill 4, [$41,$34]
    .byte $40,$34
    .fill 16, [$41,$45+[i & 2]/2]
    .byte $40,$45, 0

.var soundAddresses = List().add(snd__leaf, snd__hop, snd__tch, snd__shot, snd__splash, snd__howl, snd__rumble,
    snd__bop, snd__ranger_hurt, snd__call, snd__joey, snd__power, snd__star, snd__win, snd__hurt, snd__found)

// Addresses of the sound effects.
ptr__snd__lo_list:
    .fill soundAddresses.size(), <soundAddresses.get(i)
ptr__snd__hi_list:
    .fill soundAddresses.size(), >soundAddresses.get(i)

// Offset of each voice in the SID.
data__voice_register_list:
    .byte 0, 7, 14

// Direction of the eight steps of a vibrato.
flag__is_vibrato_down_list:
    .byte 0, 0, 1, 1, 1, 1, 0, 0

// Frequencies of the notes C-0 to B-7 on a PAL machine, and one more that the vibrato needs.
data__frequency_lo_list:
    .fill 97, <note_frequency(i)
data__frequency_hi_list:
    .fill 97, >note_frequency(i)

.function note_frequency(i) { .return min(65535, round(440 * pow(2, (i - 57) / 12) * 16777216 / 985248)) }

// Arpeggios: half tones for each frame, 128 to repeat, 129 to hold the last one. Place 0 means none.
data__arpeggio_list:
    .byte $80
data__arpeggio_major:
    .byte 0, 4, 7, $80
data__arpeggio_minor:
    .byte 0, 3, 7, $80
data__arpeggio_seventh:
    .byte 0, 4, 7, 10, $80
data__arpeggio_flick:
    .byte 12, 12, 0, $81

// Drums: control byte and high byte of the frequency for each frame, 0 to hold. Place 0 means none.
data__drum_list:
    .byte 0
data__drum_kick:
    .byte $81,$14, $41,$0B, $41,$09, $41,$07, $41,$05, $41,$04, $40,$03, 0
data__drum_snare:
    .byte $81,$24, $41,$0C, $81,$20, $81,$1C, $81,$18, $81,$16, $80,$14, 0
data__drum_hat:
    .byte $81,$C8, $81,$C8, $80,$C8, 0
data__drum_open_hat:
    .byte $81,$D0, $81,$D0, $81,$D0, 0

// The 14 instruments: envelope, waveform, pulse width and its sweep, vibrato, arpeggio and drum.
data__instrument_attack_decay_list:
    .byte $09, $09, $2A, $08, $06, $06, $06, $00, $00, $02, $08, $08, $09, $09
data__instrument_sustain_release_list:
    .byte $A9, $A9, $8A, $68, $68, $68, $68, $F8, $F8, $00, $08, $A8, $A9, $A9
data__instrument_waveform_list:
    .byte $41, $21, $11, $41, $41, $41, $41, $81, $81, $81, $81, $21, $41, $21
data__instrument_pulse_width_list:
    .byte $04, $08, $08, $06, $08, $08, $08, $08, $08, $08, $08, $08, $04, $08
data__instrument_pulse_sweep_list:
    .byte $30, $00, $00, $10, $20, $20, $20, $00, $00, $00, $00, $00, $30, $00
data__instrument_vibrato_delay_list:
    .byte 12, 10, 8, 0, 0, 0, 0, 0, 0, 0, 0, 0, 12, 10
data__instrument_vibrato_depth_list:
    .byte 3, 3, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 3, 3
data__instrument_arpeggio_list:
    .byte data__arpeggio_flick-data__arpeggio_list, data__arpeggio_flick-data__arpeggio_list, 0, 0
    .byte data__arpeggio_major-data__arpeggio_list, data__arpeggio_minor-data__arpeggio_list
    .byte data__arpeggio_seventh-data__arpeggio_list, 0, 0, 0, 0, 0, 0, 0
data__instrument_drum_list:
    .byte 0, 0, 0, 0, 0, 0, 0, data__drum_kick-data__drum_list, data__drum_snare-data__drum_list
    .byte data__drum_hat-data__drum_list, data__drum_open_hat-data__drum_list, 0, 0, 0

#import "song_compiler.asm"
#import "../assets/music-game.asm"
#import "../assets/music-title.asm"
#import "../assets/music-death.asm"

// Order lists of the three voices of each tune.
.var orderAddresses = List().add(data__game_order_1, data__game_order_2, data__game_order_3,
    data__title_order_1, data__title_order_2, data__title_order_3,
    data__death_order_1, data__death_order_2, data__death_order_3)
// Addresses of these lists.
ptr__tune_order_lo_list:
    .fill orderAddresses.size(), <orderAddresses.get(i)
ptr__tune_order_hi_list:
    .fill orderAddresses.size(), >orderAddresses.get(i)
// Where each tune begins in this table.
data__tune_order_list:
    .byte 0, 3, 6

// Addresses of all patterns, those of the game tune first.
ptr__pattern_start_lo_list:
    .fill patAddrs.size(), <patAddrs.get(i)
ptr__pattern_start_hi_list:
    .fill patAddrs.size(), >patAddrs.get(i)

// Start of each voice's order list, for the loop.
ptr__order_start_lo_list:
    .fill 3, 0
ptr__order_start_hi_list:
    .fill 3, 0

// Tune being played, and the section it began with.
data__tune:
    .byte 0
data__tune_section:
    .byte 0

// Not zero while the tune plays softly.
flag__is_music_quiet:
    .byte 0

// Not zero while a sound effect has the third voice; SOUND_STARTS in its first frame.
flag__is_sound_playing:
    .byte 0

// Sound effect being played, and the place in it.
data__curr_sound:
    .byte 0
ptr__snd__curr:
    .word 0

// Place of each voice in its order list and its pattern.
ptr__order_lo_list:
    .fill 3, 0
ptr__order_hi_list:
    .fill 3, 0
ptr__pattern_lo_list:
    .fill 3, 0
ptr__pattern_hi_list:
    .fill 3, 0

// Frames to the next event, and rows of the current one.
cnt__note_frames_list:
    .fill 3, 0
data__note_rows_list:
    .fill 3, 0

// Half tones added to the pattern's notes.
data__transpose_list:
    .fill 3, 0

// Instrument and note of each voice.
idx__instrument_list:
    .fill 3, 0
data__note_list:
    .fill 3, 0

// What each voice writes to its registers.
data__waveform_list:
    .fill 3, 0
data__attack_decay_list:
    .fill 3, 0
data__sustain_release_list:
    .fill 3, 0
data__voice_frequency_lo_list:
    .fill 3, 0
data__voice_frequency_hi_list:
    .fill 3, 0
data__pulse_width_lo_list:
    .fill 3, 0
data__pulse_width_hi_list:
    .fill 3, 0

// Direction of the pulse width sweep.
flag__is_pulse_narrowing_list:
    .fill 3, 0

// Vibrato: frames until it starts, step, and what it adds to the frequency.
cnt__vibrato_delay_list:
    .fill 3, 0
idx__vibrato_list:
    .fill 3, 0
data__vibrato_offset_lo_list:
    .fill 3, 0
data__vibrato_offset_hi_list:
    .fill 3, 0

// Start of the arpeggio and place in it.
idx__arpeggio_start_list:
    .fill 3, 0
idx__arpeggio_list:
    .fill 3, 0

// Place in the drum, and whether it still sounds.
idx__drum_list:
    .fill 3, 0
flag__is_drum_playing_list:
    .fill 3, 0

// Frames to a row of the pattern.
param__frames_per_row:
    .byte 0

// Volume, the volume it moves to, and frames between two steps.
data__volume:
    .byte 0
data__volume_goal:
    .byte 0
param__fade_frames:
    .byte 0
cnt__fade:
    .byte 0

// Filter: cutoff, sweep, resonance and mode.
data__cutoff_lo:
    .byte 0
data__cutoff_hi:
    .byte 0
data__cutoff_sweep:
    .byte 0
data__resonance:
    .byte 0
data__filter_mode:
    .byte 0
