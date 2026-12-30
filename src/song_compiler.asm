#importonce
// The song compiler: turns tunes written as text into the bytes the player reads, while the program is assembled
//
// Words of a pattern:
//   C4/4 G#3/2 Bb3/2   a note and its rows
//   r/4 t/4            a rest; a tie, which keeps the note sounding
//   i3                 the instrument from here on
//   K/2 S/2 H/2 O/2    kick drum, snare drum, closed and open hi-hat
//   |                  a bar line, for the reader only
// Words of an order list:
//   name name*4        a pattern, or the same one four times
//   tr-5 sp6           half tones to add to all notes; frames to a row
//   vol15 fade6        volume to move to; frames for each step
//   mode16 res194 cut24 sw20   filter: mode, resonance, cutoff and its sweep
//   ins2               the instrument
//   loop               begins again

// The words of a text.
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

// Place of a character in a text, -1 without it.
.function indexOf(s, ch) {
    .var r = -1
    .for (var i = s.size() - 1; i >= 0; i--) { .if (s.charAt(i) == ch) .eval r = i }
    .return r
}

.function startsWith(s, p) { .return s.size() >= p.size() && s.substring(0, p.size()) == p }
// A number with or without a sign.
.function num(s) {
    .if (s.charAt(0) == '-') .return 0 - s.substring(1, s.size()).asNumber()
    .if (s.charAt(0) == '+') .return s.substring(1, s.size()).asNumber()
    .return s.asNumber()
}

// Number of a note: C-0 is 0.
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

// The bytes of a pattern; the number of its rows comes first in the list.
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
            .eval out.add(PATTERN_INSTRUMENT + lastIns)
        } else {
            .var sl = indexOf(t, '/')
            .if (sl < 0) .error "missing /rows in " + t
            .var head = t.substring(0, sl)
            .var d = t.substring(sl + 1, t.size()).asNumber()
            .if (d < 1 || d > 63) .error "rows out of range in " + t
            .var drum = -1
            .if (head == "K") .eval drum = INSTRUMENT_KICK
            .if (head == "S") .eval drum = INSTRUMENT_SNARE
            .if (head == "H") .eval drum = INSTRUMENT_HAT
            .if (head == "O") .eval drum = INSTRUMENT_OPEN_HAT
            .if (drum >= 0) {
                .if (drum != lastIns) {
                    .eval out.add(PATTERN_INSTRUMENT + drum)
                    .eval lastIns = drum
                }
                .if (d != lastDur) .eval out.add(PATTERN_ROWS + d)
                .eval out.add(48)
            } else .if (head == "r") {
                .if (d != lastDur) .eval out.add(PATTERN_ROWS + d)
                .eval out.add(PATTERN_REST)
            } else .if (head == "t") {
                .if (d != lastDur) .eval out.add(PATTERN_ROWS + d)
                .eval out.add(PATTERN_TIE)
            } else {
                .if (d != lastDur) .eval out.add(PATTERN_ROWS + d)
                .eval out.add(noteNumber(head))
            }
            .eval lastDur = d
            .eval rows = rows + d
        }
    }
    .eval out.set(0, rows)
    .return out
}

.var patIndex = Hashtable()
.var patRows  = Hashtable()
.var patAddrs = List()

// Writes a pattern and remembers its name for the order lists.
.macro pattern(name, s) {
    .var l = compilePattern(s)
    .var rows = l.get(0)
    .eval patIndex.put(name, patAddrs.size())
    .eval patRows.put(name, rows)
    .eval patAddrs.add(*)
    .for (var j = 1; j < l.size(); j++) .byte l.get(j)
    .byte PATTERN_END
}

// The bytes of an order list; the number of its rows comes first in the list.
.function compileOrder(s) {
    .var out = List().add(0)
    .var rows = 0
    .var tl = tokens(s)
    .for (var k = 0; k < tl.size(); k++) {
        .var t = tl.get(k)
        .var cmd = -1
        .var arg = 0
        .if (t == "loop") {
            .eval out.add(ORDER_LOOP)
        } else .if (startsWith(t, "tr"))   { .eval cmd = ORDER_TRANSPOSE
                                             .eval arg = num(t.substring(2, t.size())) }
        else .if (startsWith(t, "sp"))     { .eval cmd = ORDER_SPEED
                                             .eval arg = num(t.substring(2, t.size())) }
        else .if (startsWith(t, "sw"))     { .eval cmd = ORDER_SWEEP
                                             .eval arg = num(t.substring(2, t.size())) }
        else .if (startsWith(t, "vol"))    { .eval cmd = ORDER_VOLUME
                                             .eval arg = num(t.substring(3, t.size())) }
        else .if (startsWith(t, "cut"))    { .eval cmd = ORDER_CUTOFF
                                             .eval arg = num(t.substring(3, t.size())) }
        else .if (startsWith(t, "res"))    { .eval cmd = ORDER_RESONANCE
                                             .eval arg = num(t.substring(3, t.size())) }
        else .if (startsWith(t, "ins"))    { .eval cmd = ORDER_INSTRUMENT
                                             .eval arg = num(t.substring(3, t.size())) }
        else .if (startsWith(t, "fade"))   { .eval cmd = ORDER_FADE
                                             .eval arg = num(t.substring(4, t.size())) }
        else .if (startsWith(t, "mode"))   { .eval cmd = ORDER_FILTER_MODE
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

// Writes an order list.
.macro order(l) {
    .for (var j = 1; j < l.size(); j++) .byte l.get(j)
}
