// ============================================================================================
// SKIPPY - a SID arrangement of the Skippy the Bush Kangaroo theme
// KickAssembler, PAL C64. Build: kickass skippy.asm  ->  skippy.prg  (LOAD"*",8,1 / RUN)
//
// Voice 1: melody (pulse lead with PWM and delayed vibrato, saw lead, soft triangle)
// Voice 2: harmony (oom-pah bass, Hubbard-style octave bass, 50 Hz arpeggio chords,
//          resonant low-pass bass with a filter sweep in the bridge)
// Voice 3: drums (noise/pulse wave tables: kick, snare, closed and open hi-hat)
//
// Form (40 bars):  Intro 4 | A 8 | A' 8 | B (bridge) 8 | A'' 8 (key change up a tone) | Coda 4
//   rhythm    - drum patterns per section: hats, backbeat, variation, fills, half-time, roll
//   melody    - the theme on voice 1; the bridge is a new contrasting tune in A minor
//   harmony   - bass lines and arpeggiated chords on voice 2, moved by order-list transposes
//   tempo     - speed 5 (150 bpm), bridge relaxes to speed 6, coda ritardando 6-7-8-9
//   dynamics  - fade in, softer bridge with a crescendo, fade out over the ritardando
//   timbre    - pulse lead -> octave-up pulse lead -> triangle -> sawtooth lead
//   texture   - drums alone, + bass, + melody, bass swaps for chords, filtered bridge
//   form      - intro, A, A', B, A'' in a new key, coda; then loops
//
// Player tricks (see `rc64 kb topic sid-hard-restart`, `sid-music-players`, `sid-filters`):
//   hard restart: gate off and ADSR=$0000 two frames before every new note (ties exempt);
//   pulse-width sweep between two limits; vibrato that starts after a delay, scaled to the
//   pitch's semitone step; 1-frame arpeggio chords; drums from per-frame wave/pitch tables;
//   transposed patterns; global tempo, volume-fade and filter commands in the order lists.
//
// THE TUNE IS WRITTEN AS TEXT below ("SONG DATA"). Change any note there and reassemble;
// the assembler checks that every pattern and voice adds up to whole bars.
// ============================================================================================

.const SID     = $d400
.const SCREEN  = $0400

// zero page
.const zpP     = $fb        // pattern read pointer (2)
.const zpO     = $fd        // order read pointer (2)
.const tN      = $f7        // note after arpeggio
.const tLo     = $f8
.const tHi     = $f9
.const tShift  = $fa
.const tCmd    = $02

// pattern bytes
.const P_REST  = $60
.const P_TIE   = $61
.const P_DUR   = $80        // + rows (1..63)
.const P_INS   = $c0        // + instrument (0..31)
.const P_END   = $ff
// order bytes (pattern index otherwise)
.const O_TRANS = $f0
.const O_SPEED = $f1
.const O_VOL = $f2
.const O_CUT = $f3
.const O_SWEEP = $f4

.const O_RES   = $f5
.const O_MODE = $f6
.const O_FADE = $f7
.const O_INS = $f8
.const O_LOOP = $fe

// instrument numbers
.const I_LEAD = 0
.const I_SAW = 1
.const I_TRI = 2
.const I_BASS = 3
.const I_MAJ = 4
.const I_MIN = 5
.const I_DOM = 6

.const I_KICK = 7
.const I_SNARE = 8
.const I_HAT = 9
.const I_OHAT = 10
.const I_FBASS = 11

BasicUpstart2(start)

// ============================================================================================
// Main program
// ============================================================================================
* = $0810 "player"
start:
        sei
        jsr $e544                   // clear screen
        ldx #0
!:      lda title,x
        sta SCREEN + 40*10 + 2,x
        lda title2,x
        sta SCREEN + 40*12 + 2,x
        lda #1
        sta $d800 + 40*10 + 2,x
        lda #15
        sta $d800 + 40*12 + 2,x
        inx
        cpx #36
        bne !-
        lda #0
        sta $d020
        sta $d021
        jsr musicInit
        lda #$7f                    // CIA1 IRQs off: only the raster IRQ runs
        sta $dc0d
        lda $dc0d
        lda #$01
        sta $d01a
        lda #$1b
        sta $d011
        lda #$40
        sta $d012
        lda #<irq
        sta $0314
        lda #>irq
        sta $0315
        asl $d019
        cli
        jmp *

irq:    asl $d019                   // acknowledge raster IRQ
        jsr musicPlay
        jmp $ea81                   // pop registers, RTI

title:  .text "  skippy the bush kangaroo  (sid)   "
title2: .text "  3 voices: lead, harmony, drums    "

// ============================================================================================
// Player
// ============================================================================================
musicInit:
        lda #0
        ldx #$18
!:      sta SID,x
        dex
        bpl !-
        ldx #2
!:      lda orderStartLo,x
        sta ordLo,x
        lda orderStartHi,x
        sta ordHi,x
        lda #<emptyPat
        sta patLo,x
        lda #>emptyPat
        sta patHi,x
        lda #1
        sta counter,x
        lda #4
        sta dur,x
        lda #0
        sta transpose,x
        sta instr,x
        sta wave,x
        sta drumOn,x
        sta adCur,x
        sta srCur,x
        sta arpStart,x
        sta pulseLo,x
        sta pulseHi,x
        dex
        bpl !-
        lda #0
        sta vol
        sta sweep
        sta filtRes
        sta filtMode
        sta cutLo
        lda #15
        sta volTarget
        lda #1
        sta fadeRate
        sta fadeCnt
        lda #5
        sta speed
        lda #$20
        sta cutHi
        rts

emptyPat: .byte P_END

// called once per frame
musicPlay:
        ldx #0
vloop:  dec counter,x
        bne noFetch
        jsr fetch
        jmp fx
noFetch:
        lda counter,x               // hard restart 2 frames before the next event
        cmp #2
        bne fx
        lda patLo,x
        sta zpP
        lda patHi,x
        sta zpP+1
        ldy #0
        lda (zpP),y
        cmp #P_TIE                  // a tie keeps the note sounding
        beq fx
        lda wave,x
        and #$fe
        sta wave,x
        lda #0
        sta adCur,x
        sta srCur,x
        sta drumOn,x
fx:     jsr effects
        inx
        cpx #3
        bne vloop
        jmp globals

// ---- read the next event(s) of voice X ----------------------------------------------------
fetch:
        lda patLo,x
        sta zpP
        lda patHi,x
        sta zpP+1
floop:  jsr rdP
        cmp #P_END
        bne !+
        jsr nextOrder
        jmp floop
!:      cmp #P_INS
        bcc !+
        and #$3f
        sta instr,x
        jmp floop
!:      cmp #P_DUR
        bcc !+
        and #$3f
        sta dur,x
        jmp floop
!:      cmp #P_TIE
        beq fCount
        cmp #P_REST
        beq fRest
        clc
        adc transpose,x
        sta note,x
        jsr startNote
        jmp fCount
fRest:  lda wave,x
        and #$fe
        sta wave,x
        lda #0
        sta drumOn,x
fCount: lda #0                      // counter = rows * speed
        ldy dur,x
!:      clc
        adc speed
        dey
        bne !-
        sta counter,x
        lda zpP
        sta patLo,x
        lda zpP+1
        sta patHi,x
        rts

rdP:    ldy #0
        lda (zpP),y
        inc zpP
        bne !+
        inc zpP+1
!:      rts

rdO:    ldy #0
        lda (zpO),y
        inc zpO
        bne !+
        inc zpO+1
!:      rts

// ---- walk voice X's order list to its next pattern; run commands on the way --------------
nextOrder:
        lda ordLo,x
        sta zpO
        lda ordHi,x
        sta zpO+1
nol:    jsr rdO
        cmp #O_LOOP
        bne !+
        lda orderStartLo,x
        sta zpO
        lda orderStartHi,x
        sta zpO+1
        jmp nol
!:      cmp #$f0
        bcs ocmd
        tay
        lda patTabLo,y
        sta zpP
        lda patTabHi,y
        sta zpP+1
        lda zpO
        sta ordLo,x
        lda zpO+1
        sta ordHi,x
        rts
ocmd:   sta tCmd
        jsr rdO                     // argument
        ldy tCmd
        cpy #O_TRANS
        bne !+
        sta transpose,x
        jmp nol
!:      cpy #O_SPEED
        bne !+
        sta speed
        jmp nol
!:      cpy #O_VOL
        bne !+
        sta volTarget
        jmp nol
!:      cpy #O_CUT
        bne !+
        sta cutHi
        lda #0
        sta cutLo
        jmp nol
!:      cpy #O_SWEEP
        bne !+
        sta sweep
        jmp nol
!:      cpy #O_RES
        bne !+
        sta filtRes
        jmp nol
!:      cpy #O_MODE
        bne !+
        sta filtMode
        jmp nol
!:      cpy #O_FADE
        bne !+
        sta fadeRate
        jmp nol
!:      cpy #O_INS
        bne !+
        sta instr,x
!:      jmp nol

// ---- new note on voice X: load the instrument -------------------------------------------
startNote:
        ldy instr,x
        lda insAD,y
        sta adCur,x
        lda insSR,y
        sta srCur,x
        lda insWave,y
        ora #1
        sta wave,x
        lda insPulse,y
        sta pulseHi,x
        lda #0
        sta pulseLo,x
        sta pulseDir,x
        sta vibPhase,x
        sta vibOffLo,x
        sta vibOffHi,x
        lda insVibDelay,y
        sta vibDelay,x
        lda insArp,y
        sta arpStart,x
        sta arpPos,x
        lda insDrum,y
        sta drumPos,x
        beq !+
        lda #1
!:      sta drumOn,x
        rts

// ---- per-frame sound of voice X, then write its 7 SID registers --------------------------
effects:
        ldy instr,x
        lda insDrum,y
        beq melodic
        lda drumOn,x                // drum: one wave/pitch pair per frame
        bne !+
        jmp output
!:      ldy drumPos,x
        lda drumData,y
        bne !+
        sta drumOn,x                // end of table: hold
        jmp output
!:      sta wave,x
        lda drumData+1,y
        sta freqHi,x
        lda #0
        sta freqLo,x
        iny
        iny
        tya
        sta drumPos,x
        jmp output

melodic:
        lda note,x
        sta tN
        lda arpStart,x              // arpeggio: one table step per frame
        beq noArp
        ldy arpPos,x
        lda arpData,y
        cmp #$80
        bne !+
        ldy arpStart,x
        lda arpData,y
!:      iny
        pha
        tya
        sta arpPos,x
        pla
        clc
        adc tN
        sta tN
noArp:  ldy tN
        lda freqTabLo,y
        sta freqLo,x
        lda freqTabHi,y
        sta freqHi,x

        ldy instr,x                 // vibrato after a delay
        lda insVibDepth,y
        beq pwm
        sta tShift
        lda vibDelay,x
        beq !+
        dec vibDelay,x
        jmp pwm
!:      ldy tN                      // step = (freq[n+1]-freq[n]) >> depth
        sec
        lda freqTabLo+1,y
        sbc freqTabLo,y
        sta tLo
        lda freqTabHi+1,y
        sbc freqTabHi,y
        sta tHi
        ldy tShift
!:      lsr tHi
        ror tLo
        dey
        bne !-
        ldy vibPhase,x
        lda vibDir,y
        bne vSub
        clc
        lda vibOffLo,x
        adc tLo
        sta vibOffLo,x
        lda vibOffHi,x
        adc tHi
        sta vibOffHi,x
        jmp vDone
vSub:   sec
        lda vibOffLo,x
        sbc tLo
        sta vibOffLo,x
        lda vibOffHi,x
        sbc tHi
        sta vibOffHi,x
vDone:  iny
        tya
        and #7
        sta vibPhase,x
        clc
        lda freqLo,x
        adc vibOffLo,x
        sta freqLo,x
        lda freqHi,x
        adc vibOffHi,x
        sta freqHi,x

pwm:    ldy instr,x                 // pulse width sweep $0200..$0E00
        lda insPwm,y
        beq output
        sta tLo
        lda pulseDir,x
        bne pDown
        clc
        lda pulseLo,x
        adc tLo
        sta pulseLo,x
        lda pulseHi,x
        adc #0
        sta pulseHi,x
        cmp #$0e
        bcc output
        lda #1
        sta pulseDir,x
        bne output
pDown:  sec
        lda pulseLo,x
        sbc tLo
        sta pulseLo,x
        lda pulseHi,x
        sbc #0
        sta pulseHi,x
        cmp #$02
        bcs output
        lda #0
        sta pulseDir,x

output: ldy voff,x
        lda freqLo,x
        sta SID+0,y
        lda freqHi,x
        sta SID+1,y
        lda pulseLo,x
        sta SID+2,y
        lda pulseHi,x
        sta SID+3,y
        lda wave,x                  // control first, then AD, SR (old hard-restart order)
        sta SID+4,y
        lda adCur,x
        sta SID+5,y
        lda srCur,x
        sta SID+6,y
        rts

// ---- volume fade and filter sweep ---------------------------------------------------------
globals:
        dec fadeCnt
        bne gFilt
        lda fadeRate
        sta fadeCnt
        lda vol
        cmp volTarget
        beq gFilt
        bcc !+
        dec vol
        jmp gFilt
!:      inc vol
gFilt:  lda sweep
        beq gWrite
        ldy #0
        lda sweep
        bpl !+
        dey
!:      clc
        adc cutLo
        sta cutLo
        tya
        adc cutHi
        sta tLo
        lda sweep
        bmi !+
        lda tLo
        cmp #$c0
        bcc gSet
        lda #$c0
        bne gSet
!:      lda tLo
        cmp #$08
        bcs gSet
        lda #$08
gSet:   sta cutHi
gWrite: lda #0
        sta $d415
        lda cutHi
        sta $d416
        lda filtRes
        sta $d417
        lda filtMode
        ora vol
        sta $d418
        rts

// ============================================================================================
// Tables
// ============================================================================================
voff:   .byte 0, 7, 14
vibDir: .byte 0, 0, 1, 1, 1, 1, 0, 0        // triangle: +,+,-,-,-,-,+,+

// PAL note table C-0..B-7 (+1 guard entry for vibrato), A-4 = 440 Hz = note 57
.function noteFreq(i) { .return min(65535, round(440 * pow(2, (i - 57) / 12) * 16777216 / 985248)) }
freqTabLo: .fill 97, <noteFreq(i)
freqTabHi: .fill 97, >noteFreq(i)

// arpeggio tables (semitone offsets, $80 = loop); index 0 means "no arpeggio"
arpData:   .byte $80
arpMaj:    .byte 0, 4, 7, $80
arpMin:    .byte 0, 3, 7, $80
arpDom:    .byte 0, 4, 7, 10, $80

// drum tables: (control, frequency hi) per frame, 0 = hold; index 0 means "not a drum"
drumData:  .byte 0
drKick:    .byte $81,$14, $41,$0b, $41,$09, $41,$07, $41,$05, $41,$04, $40,$03, 0
drSnare:   .byte $81,$24, $41,$0c, $81,$20, $81,$1c, $81,$18, $81,$16, $80,$14, 0
drHat:     .byte $81,$c8, $81,$c8, $80,$c8, 0
drOHat:    .byte $81,$d0, $81,$d0, $81,$d0, 0

//                 lead  saw   tri   bass  maj   min   dom7  kick  snare hat   ohat  fbass
insAD:       .byte $09,  $09,  $2a,  $08,  $06,  $06,  $06,  $00,  $00,  $02,  $08,  $08
insSR:       .byte $a9,  $a9,  $8a,  $68,  $68,  $68,  $68,  $f8,  $f8,  $00,  $08,  $a8
insWave:     .byte $41,  $21,  $11,  $41,  $41,  $41,  $41,  $81,  $81,  $81,  $81,  $21
insPulse:    .byte $04,  $08,  $08,  $06,  $08,  $08,  $08,  $08,  $08,  $08,  $08,  $08
insPwm:      .byte $30,  $00,  $00,  $10,  $20,  $20,  $20,  $00,  $00,  $00,  $00,  $00
insVibDelay: .byte 12,   10,   8,    0,    0,    0,    0,    0,    0,    0,    0,    0
insVibDepth: .byte 3,    3,    3,    0,    0,    0,    0,    0,    0,    0,    0,    0
insArp:      .byte 0,    0,    0,    0,    arpMaj-arpData, arpMin-arpData, arpDom-arpData, 0, 0, 0, 0, 0
insDrum:     .byte 0,    0,    0,    0,    0,    0,    0,    drKick-drumData, drSnare-drumData
             .byte drHat-drumData, drOHat-drumData, 0

// ============================================================================================
// Song-text compiler (runs inside KickAssembler)
//   pattern tokens:  C4/4  G#3/2  Bb3/2   note/rows   (C-0 = 0, rows are 16ths)
//                    r/4 rest   t/4 tie   iN instrument N
//                    K/2 S/2 H/2 O/2 kick, snare, closed hat, open hat   |  bar line (ignored)
//   order tokens:    name  name*N  trN  spN  volN  fadeN  cutN  swN  resN  modeN  insN  loop
// ============================================================================================
.function tokens(s) {
    .var out = List()
    .var t = ""
    .for (var i = 0; i <= s.size(); i++) {
        .var c = ' '
        .if (i < s.size()) .eval c = s.charAt(i)
        .if (c == ' ') {
            .if (t.size() > 0 && t != "|") .eval out.add(t)
            .eval t = ""
        } else {
            .eval t = t + c
        }
    }
    .return out
}
.function indexOf(s, ch) {
    .var r = -1
    .for (var i = s.size() - 1; i >= 0; i--) { .if (s.charAt(i) == ch) .eval r = i }
    .return r
}
.function startsWith(s, p) { .return s.size() >= p.size() && s.substring(0, p.size()) == p }
.function num(s) {
    .if (s.charAt(0) == '-') .return 0 - s.substring(1, s.size()).asNumber()
    .if (s.charAt(0) == '+') .return s.substring(1, s.size()).asNumber()
    .return s.asNumber()
}
.function noteNumber(s) {
    .var c = s.charAt(0)
    .var semi = -1
    .if (c == 'C') .eval semi = 0
    .if (c == 'D') .eval semi = 2
    .if (c == 'E') .eval semi = 4
    .if (c == 'F') .eval semi = 5
    .if (c == 'G') .eval semi = 7
    .if (c == 'A') .eval semi = 9
    .if (c == 'B') .eval semi = 11
    .if (semi < 0) .error "bad note " + s
    .var i = 1
    .if (s.charAt(1) == '#') { .eval semi = semi + 1
                               .eval i = 2 }
    .if (s.charAt(1) == 'b') { .eval semi = semi - 1
                               .eval i = 2 }
    .return s.substring(i, i + 1).asNumber() * 12 + semi
}
// returns [rows, bytes...]
.function compilePattern(s) {
    .var out = List().add(0)
    .var rows = 0
    .var lastDur = -1
    .var lastIns = -1
    .var tl = tokens(s)
    .for (var k = 0; k < tl.size(); k++) {
        .var t = tl.get(k)
        .if (t.charAt(0) == 'i') {
            .eval lastIns = t.substring(1, t.size()).asNumber()
            .eval out.add(P_INS + lastIns)
        } else {
            .var sl = indexOf(t, '/')
            .if (sl < 0) .error "missing /rows in " + t
            .var head = t.substring(0, sl)
            .var d = t.substring(sl + 1, t.size()).asNumber()
            .if (d < 1 || d > 31) .error "rows out of range in " + t
            .if (d != lastDur) {
                .eval out.add(P_DUR + d)
                .eval lastDur = d
            }
            .var drum = -1
            .if (head == "K") .eval drum = I_KICK
            .if (head == "S") .eval drum = I_SNARE
            .if (head == "H") .eval drum = I_HAT
            .if (head == "O") .eval drum = I_OHAT
            .if (drum >= 0) {
                .if (drum != lastIns) {
                    .eval out.add(P_INS + drum)
                    .eval lastIns = drum
                }
                .eval out.add(48)
            } else .if (head == "r") {
                .eval out.add(P_REST)
            } else .if (head == "t") {
                .eval out.add(P_TIE)
            } else {
                .eval out.add(noteNumber(head))
            }
            .eval rows = rows + d
        }
    }
    .eval out.set(0, rows)
    .return out
}

.var patIndex = Hashtable()
.var patRows  = Hashtable()
.var patAddrs = List()

.macro Pattern(name, s) {
    .var l = compilePattern(s)
    .var rows = l.get(0)
    .errorif rows != floor(rows / 8) * 8, "pattern " + name + " is not a whole number of half bars: " + toIntString(rows)
    .eval patIndex.put(name, patAddrs.size())
    .eval patRows.put(name, rows)
    .eval patAddrs.add(*)
    .for (var j = 1; j < l.size(); j++) .byte l.get(j)
    .byte P_END
}

// returns [rows, bytes...]
.function compileOrder(s) {
    .var out = List().add(0)
    .var rows = 0
    .var tl = tokens(s)
    .for (var k = 0; k < tl.size(); k++) {
        .var t = tl.get(k)
        .var cmd = -1
        .var arg = 0
        .if (t == "loop") {
            .eval out.add(O_LOOP)
        } else .if (startsWith(t, "tr"))   { .eval cmd = O_TRANS
                                             .eval arg = num(t.substring(2, t.size())) }
        else .if (startsWith(t, "sp"))     { .eval cmd = O_SPEED
                                             .eval arg = num(t.substring(2, t.size())) }
        else .if (startsWith(t, "sw"))     { .eval cmd = O_SWEEP
                                             .eval arg = num(t.substring(2, t.size())) }
        else .if (startsWith(t, "vol"))    { .eval cmd = O_VOL
                                             .eval arg = num(t.substring(3, t.size())) }
        else .if (startsWith(t, "cut"))    { .eval cmd = O_CUT
                                             .eval arg = num(t.substring(3, t.size())) }
        else .if (startsWith(t, "res"))    { .eval cmd = O_RES
                                             .eval arg = num(t.substring(3, t.size())) }
        else .if (startsWith(t, "ins"))    { .eval cmd = O_INS
                                             .eval arg = num(t.substring(3, t.size())) }
        else .if (startsWith(t, "fade"))   { .eval cmd = O_FADE
                                             .eval arg = num(t.substring(4, t.size())) }
        else .if (startsWith(t, "mode"))   { .eval cmd = O_MODE
                                             .eval arg = num(t.substring(4, t.size())) }
        else {
            .var name = t
            .var times = 1
            .var st = indexOf(t, '*')
            .if (st >= 0) {
                .eval name = t.substring(0, st)
                .eval times = t.substring(st + 1, t.size()).asNumber()
            }
            .if (!patIndex.containsKey(name)) .error "unknown pattern " + name
            .for (var r = 0; r < times; r++) {
                .eval out.add(patIndex.get(name))
                .eval rows = rows + patRows.get(name)
            }
        }
        .if (cmd >= 0) {
            .eval out.add(cmd)
            .if (arg < 0) .eval arg = arg + 256
            .eval out.add(arg)
        }
    }
    .eval out.set(0, rows)
    .return out
}
.macro Order(l) {
    .for (var j = 1; j < l.size(); j++) .byte l.get(j)
}

// ============================================================================================
// SONG DATA
// Theme melody written from memory of the TV theme; correct any note here and reassemble.
// Harmony patterns are written on C and moved to each chord by the order-list transposes.
// ============================================================================================
patterns:
// ---- voice 1: melody ----
Pattern("mRest",  "r/16")
Pattern("mTease", "r/8 G4/2 E4/2 G4/2 E4/2")
//                 Skip-py   Skip-py   | Skip-py the bush kan-ga-roo         |
Pattern("mA1",    "G4/4 E4/4 G4/4 E4/4 | G4/2 E4/2 C4/2 D4/2 E4/2 F4/2 G4/4 " +
//                 Skip-py   Skip-py   | Skip-py our friend ev-er true       |
                  "F4/4 D4/4 F4/4 D4/4 | F4/2 D4/2 B3/2 C4/2 D4/2 E4/2 F4/4")
Pattern("mA2",    "G4/4 E4/4 G4/4 E4/4 | G4/2 E4/2 C4/2 D4/2 E4/2 F4/2 G4/4 " +
                  "A4/4 G4/4 F4/4 E4/4 | D4/4 G4/4 C4/6 r/2")
// bridge (new tune, A minor): Am | F | C | G | Am | F | Dm | G7
Pattern("mB1",    "E5/6 C5/2 A4/8 | F4/4 A4/4 C5/8 | E5/4 D5/4 C5/4 G4/4 | B4/8 D5/8")
Pattern("mB2",    "E5/6 C5/2 A4/8 | A4/4 C5/4 F5/8 | F5/4 E5/4 D5/4 C5/4 | B4/8 D5/4 G4/4")
// coda: "Skippy, Skippy, Skippy!"
Pattern("mC1",    "G4/4 E4/4 G4/4 E4/4")
Pattern("mC2",    "A4/4 F4/4 A4/4 F4/4")
Pattern("mC3",    "G4/4 E4/4 D4/4 B3/4")
Pattern("mC4",    "C4/16")

// ---- voice 2: harmony (all on C, transposed per chord) ----
Pattern("bH",     "C2/4 G2/4")                                   // oom-pah, half bar
Pattern("bOct",   "C2/2 C2/2 C3/2 C2/2 G2/2 C2/2 C3/2 A#2/2")    // octave bass, one bar
Pattern("bEnd",   "C2/16")
Pattern("cMaj",   "i4 C4/3 C4/3 C4/2")                           // arpeggio stabs, half bar
Pattern("cDom",   "i6 C4/3 C4/3 C4/2")

// ---- voice 3: drums ----
Pattern("dHat",   "H/2 H/2 O/2 H/2 H/2 H/2 O/2 H/2")
Pattern("dBeatA", "K/2 H/2 S/2 H/2 K/2 K/2 S/2 H/2")
Pattern("dBeatB", "K/2 H/2 S/2 H/2 K/2 H/2 S/2 O/2")
Pattern("dFill",  "K/2 S/1 S/1 S/2 S/1 S/1 S/1 S/1 S/2 K/2 S/2")
Pattern("dHalf",  "K/4 H/2 H/2 S/4 H/2 O/2")
Pattern("dRoll",  "S/2 S/2 S/2 S/2 S/1 S/1 S/1 S/1 S/1 S/1 S/1 S/1")
Pattern("dEnd",   "K/2 O/6 r/8")

patTabLo: .fill patAddrs.size(), <patAddrs.get(i)
patTabHi: .fill patAddrs.size(), >patAddrs.get(i)

// ---- order lists: Intro 4 | A 8 | A' 8 | Bridge 8 | A'' (up a tone) 8 | Coda 4 ----
.var ord1 = compileOrder(
    "tr0 sp5 fade6 vol15 mode0 res0 sw0 ins0  mRest*3 mTease " +
    "| mA1 mA2 " +
    "| tr12 mA1 mA2 " +
    "| sp6 vol11 mode16 res194 cut24 sw20 ins2 tr0 mB1  fade90 vol15 mB2 " +
    "| sp5 fade6 mode0 res0 sw0 ins1 tr2 mA1 mA2 " +
    "| sp6 mC1 sp7 mC2 sp8 fade18 vol0 mC3 sp9 mC4 loop")
.var ord2 = compileOrder(
    "tr0 mRest*2 ins3 bH*4 " +
    "| bH*4 tr-5 bH*4 tr0 bH*4 tr5 bH tr-5 bH bH tr0 bH " +
    "| cMaj*4 tr-5 cDom*4 tr0 cMaj*4 tr5 cMaj tr-5 cDom cDom tr0 cMaj " +
    "| ins11 tr-3 bOct tr5 bOct tr0 bOct tr7 bOct tr-3 bOct tr5 bOct tr2 bOct tr7 bOct " +
    "| ins3 tr2 bOct*2 tr-3 bOct*2 tr2 cMaj*4 tr7 cMaj tr-3 cDom cDom tr2 cMaj " +
    "| ins3 tr2 bOct tr7 bOct tr-3 bOct tr2 bEnd loop")
.var ord3 = compileOrder(
    "tr0 dHat*2 dBeatA dFill " +
    "| dBeatA*3 dBeatB dBeatA*3 dFill " +
    "| dBeatA dBeatB dBeatA dBeatB dBeatA dBeatB dBeatA dFill " +
    "| dHalf*7 dRoll " +
    "| dBeatB*4 dBeatA*3 dFill " +
    "| dBeatA*2 dHalf dEnd loop")
.errorif ord1.get(0) != ord2.get(0) || ord1.get(0) != ord3.get(0), "voices out of step: " + toIntString(ord1.get(0)) + " " + toIntString(ord2.get(0)) + " " + toIntString(ord3.get(0)) + " rows"
.print "song length: " + toIntString(ord1.get(0) / 16) + " bars, " + toIntString(patAddrs.size()) + " patterns"

order1: Order(ord1)
order2: Order(ord2)
order3: Order(ord3)
orderStartLo: .byte <order1, <order2, <order3
orderStartHi: .byte >order1, >order2, >order3

// ============================================================================================
// Player state (per voice x3, then globals)
// ============================================================================================
ordLo:     .fill 3, 0
ordHi:     .fill 3, 0
patLo:     .fill 3, 0
patHi:     .fill 3, 0
counter:   .fill 3, 0
dur:       .fill 3, 0
transpose: .fill 3, 0
instr:     .fill 3, 0
note:      .fill 3, 0
wave:      .fill 3, 0
adCur:     .fill 3, 0
srCur:     .fill 3, 0
freqLo:    .fill 3, 0
freqHi:    .fill 3, 0
pulseLo:   .fill 3, 0
pulseHi:   .fill 3, 0
pulseDir:  .fill 3, 0
vibDelay:  .fill 3, 0
vibPhase:  .fill 3, 0
vibOffLo:  .fill 3, 0
vibOffHi:  .fill 3, 0
arpStart:  .fill 3, 0
arpPos:    .fill 3, 0
drumPos:   .fill 3, 0
drumOn:    .fill 3, 0
speed:     .byte 0
vol:       .byte 0
volTarget: .byte 0
fadeRate:  .byte 0
fadeCnt:   .byte 0
cutLo:     .byte 0
cutHi:     .byte 0
sweep:     .byte 0
filtRes:   .byte 0
filtMode:  .byte 0
