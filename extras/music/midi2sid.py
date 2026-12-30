"""Turn a two-hand piano MIDI into a 3-voice SID tune for the KickAssembler player.

usage: python3 midi2sid.py song.mid skippy.asm out.asm
The player is taken from skippy.asm; the notes come only from the MIDI file.
24 frames per beat = 125 bpm on PAL. Change SECTIONS to rearrange.
"""
import sys
from midi_reader import load

BEAT, BAR = 24, 96
LEAD, SAW, TRI, BASS, MAJ, MIN, DOM, KICK, SNARE, HAT, OHAT, FBASS = range(12)
# first bar, bars, lead, octave shift, key shift, harmony style, drums, order commands
NOFILT = [0xF6, 0, 0xF5, 0, 0xF4, 0]
FILT = [0xF6, 0x10, 0xF5, 0xC2, 0xF3, 0x18, 0xF4, 20]
SECTIONS = [
    (0, 4, LEAD, 0, 0, 'bass', 'hats', NOFILT + [0xF7, 5, 0xF2, 15]),
    (4, 8, LEAD, 0, 0, 'stab', 'beat', []),
    (12, 8, SAW, 0, 0, 'octave', 'busy', []),
    (20, 8, TRI, 12, 0, 'filter', 'half', FILT + [0xF7, 8, 0xF2, 11]),
    (28, 8, LEAD, 0, 0, 'stab', 'beat', NOFILT + [0xF7, 4, 0xF2, 15]),
    (36, 4, LEAD, 12, 0, 'bass', 'hats', []),
    (40, 8, SAW, 0, 0, 'octave', 'busy', []),
    (48, 8, TRI, 12, 0, 'filter', 'half', FILT + [0xF7, 40, 0xF2, 12]),
    (56, 8, SAW, 0, 2, 'stab', 'busy', NOFILT + [0xF7, 4, 0xF2, 15]),   # up a tone
    (64, 4, LEAD, 0, 2, 'octave', 'end', []),
]
TOTAL = 68
RIT = 66                        # ritardando from this bar to the end


def warp(f):
    """Frame position in the tune, stretched over the last two bars."""
    start = RIT * BAR
    if f <= start:
        return f
    d = f - start
    return start + round(d * (1 + 0.45 * d / (2 * BAR)))


def encode(events, start, end, fixed=None):
    """events: (frame, length, instrument, note) -> pattern bytes covering start..end."""
    out, state = [], {'d': None, 'i': None}

    def emit(code, n):
        while n > 0:
            d = n if n <= 63 else min(63, n - 4)
            if d != state['d']:
                out.append(0x80 + d)
                state['d'] = d
            out.append(code)
            n -= d
            if code != 0x60:
                code = 0x61
    pos = start
    events = sorted(events)
    for k, (f, ln, ins, note) in enumerate(events):
        nxt = events[k + 1][0] if k + 1 < len(events) else end
        stop = min(f + ln, nxt)
        if nxt - stop < 5:
            stop = nxt
        a, b = warp(f), warp(stop)
        if a > pos:
            emit(0x60, a - pos)
        if ins != state['i']:
            out.append(0xC0 + ins)
            state['i'] = ins
        emit(note, b - a)
        pos = b
    if warp(end) > pos:
        emit(0x60, warp(end) - pos)
    return out + [0xFF]


_, div, raw, _, _ = load(sys.argv[1])
notes = [(round(s * BEAT / div), max(3, round(l * BEAT / div)), p - 12, tr) for s, l, _, p, _, tr in raw]


def line(track, pick):
    by = {}
    for f, ln, p, tr in notes:
        if tr == track:
            by.setdefault(f, []).append((p, ln))
    out = []
    for f in sorted(by):
        p, ln = pick(by[f])
        if out and f - out[-1][0] < 3:      # too close for a hard restart: keep the later note
            out.pop()
        out.append((f, ln, p))
    return out


lead, low = line(1, max), line(2, min)


def chord(f):
    """Best major, minor or dominant chord for the half bar holding frame f."""
    a = f // 48 * 48
    w = [0.0] * 12
    for s, ln, p, tr in notes:
        ov = min(s + ln, a + 48) - max(s, a)
        if ov > 0:
            w[p % 12] += ov * (1.5 if tr == 2 else 1)
    best = None
    for root in range(12):
        for ins, iv in ((MAJ, (0, 4, 7)), (MIN, (0, 3, 7)), (DOM, (0, 4, 7, 10))):
            hit = sum(w[(root + i) % 12] for i in iv)
            score = 2 * hit - sum(w) + .3 * w[root] - (6 if ins == DOM else 0)
            if best is None or score > best[0]:
                best = (score, root, ins)
    return best[1], best[2]


def harmony(style, a, b, key):
    out = []
    ev = [e for e in low if a <= e[0] < b]
    for k, (f, _, p) in enumerate(ev):
        end = ev[k + 1][0] if k + 1 < len(ev) else b
        ins = FBASS if style == 'filter' else BASS
        while p >= 40:
            p -= 12
        n = end - f
        if style == 'stab' and n >= 18:
            out.append((f, 9, ins, p + key))
            root, ci = chord(f)
            out.append((f + 9, n - 9, ci, root + 36 + key))
        elif style in ('octave', 'filter') and n >= 24:
            for j, t in enumerate(range(f, end, 12)):       # octave bounce in eighths
                out.append((t, min(12, end - t), ins, p + key + 12 * (j % 2)))
        else:
            out.append((f, n, ins, p + key))
    return [e for e in out if e[1] >= 3]


BEATS = {       # (frame in bar, instrument)
    'hats': [(0, KICK), (18, HAT), (24, HAT), (42, HAT), (48, KICK), (66, HAT), (72, OHAT), (90, HAT)],
    'beat': [(0, KICK), (18, HAT), (24, SNARE), (42, HAT), (48, KICK), (66, KICK), (72, SNARE), (90, HAT)],
    'busy': [(0, KICK), (12, HAT), (18, HAT), (24, SNARE), (36, HAT), (42, KICK), (48, KICK), (60, HAT),
             (66, HAT), (72, SNARE), (84, OHAT), (90, HAT)],
    'half': [(0, KICK), (24, HAT), (42, HAT), (48, SNARE), (72, HAT), (90, OHAT)],
}
FILL = [(0, KICK), (18, HAT), (24, SNARE), (42, SNARE), (48, SNARE), (56, SNARE), (64, SNARE),
        (72, SNARE), (78, SNARE), (84, KICK), (90, SNARE)]


def drums(kind, bar, n):
    out = []
    for i in range(n):
        base = (bar + i) * BAR
        if kind == 'end':
            hits = BEATS['beat'] if i < 2 else BEATS['half'] if i == 2 else [(0, KICK), (6, OHAT)]
        else:
            hits = FILL if i == n - 1 else BEATS[kind]
        for j, (t, ins) in enumerate(hits):
            end = hits[j + 1][0] if j + 1 < len(hits) else BAR
            out.append((base + t, end - t, ins, 48))
    return out


pats, orders = [], [[], [], []]
for s, (bar, n, li, octv, key, style, drum, cmds) in enumerate(SECTIONS):
    a, b = bar * BAR, (bar + n) * BAR
    v1 = [(f, ln, li, p + octv + key) for f, ln, p in lead if a <= f < b]
    v = [v1, harmony(style, a, b, key), drums(drum, bar, n)]
    orders[0] += cmds
    for i in range(3):
        if drum == 'end' and i == 0:
            orders[0] += [0xF7, 24, 0xF2, 2]
        orders[i].append(len(pats))
        pats.append(encode(v[i], warp(a), b))
orders[0] = [0xF1, 1] + orders[0]

src = open(sys.argv[2]).read()
player = src[src.index('.const SID '):src.index('// ====', src.index('insDrum:'))]
state = src[src.index('// ====', src.index('orderStartHi: .byte')):]


def sub(a, b):
    global player
    assert player.count(a) == 1, a
    player = player.replace(a, b)


# a tie may follow a new duration: look past it before a hard restart
sub("        cmp #P_TIE                  // a tie keeps the note sounding",
    "        cmp #P_INS\n        bcs !+\n        cmp #P_DUR\n        bcc !+\n        iny\n        lda (zpP),y\n"
    "!:      cmp #P_TIE                  // a tie keeps the note sounding")
# arpeggio marker $81 = stay on the last step: an octave flick on each lead attack
sub("        cmp #$80\n        bne !+\n        ldy arpStart,x",
    "        cmp #$81\n        bne notHold\n        dey\n        lda arpData,y\n        jmp !+\n"
    "notHold:\n        cmp #$80\n        bne !+\n        ldy arpStart,x")
sub("arpDom:    .byte 0, 4, 7, 10, $80", "arpDom:    .byte 0, 4, 7, 10, $80\narpFlick:  .byte 12, 12, 0, $81")
sub("insArp:      .byte 0,    0, ", "insArp:      .byte arpFlick-arpData, arpFlick-arpData, ")
sub('"  skippy the bush kangaroo  (sid)   "', '"     skippy  -  sid arrangement      "'[:37] + '"')

rows = lambda bs: '\n'.join('        .byte ' + ','.join(f'${x:02x}' for x in bs[i:i + 16]) for i in range(0, len(bs), 16))
o = ['// Skippy - C64 SID arrangement, generated by midi2sid.py from a MIDI file.',
     '// PAL, 125 bpm. Build: kickass this file. Rearrange in SECTIONS in midi2sid.py.', '', player]
for i, p in enumerate(pats):
    o.append(f'pat{i}:\n{rows(p)}')
names = [f'pat{i}' for i in range(len(pats))]
for h, c in (('Lo', '<'), ('Hi', '>')):
    o.append(f'patTab{h}: .byte ' + ', '.join(c + x for x in names))
for i in range(3):
    o.append(f'order{i + 1}:\n{rows(orders[i] + [0xFE])}')
o.append('orderStartLo: .byte <order1, <order2, <order3\norderStartHi: .byte >order1, >order2, >order3\n')
open(sys.argv[3], 'w').write('\n'.join(o) + '\n' + state)
print('frames', warp(TOTAL * BAR), 'seconds', warp(TOTAL * BAR) / 50, 'bytes', sum(map(len, pats)))
