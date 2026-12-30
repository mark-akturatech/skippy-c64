#importonce
// The title tune: melody, harmony and drums
//
// An arrangement of "Skippy the Bush Kangaroo" made for this game. A row is a sixteenth, a bar 16 rows.
// song_compiler.asm explains the notation.

// voice 1: melody
pattern("mRest",  "r/16")
pattern("mTease", "r/8 G4/2 E4/2 G4/2 E4/2")
//                 Skip-py   Skip-py   | Skip-py the bush kan-ga-roo         |
pattern("mA1",    "G4/4 E4/4 G4/4 E4/4 | G4/2 E4/2 C4/2 D4/2 E4/2 F4/2 G4/4 " +
//                 Skip-py   Skip-py   | Skip-py our friend ev-er true       |
                  "F4/4 D4/4 F4/4 D4/4 | F4/2 D4/2 B3/2 C4/2 D4/2 E4/2 F4/4")
pattern("mA2",    "G4/4 E4/4 G4/4 E4/4 | G4/2 E4/2 C4/2 D4/2 E4/2 F4/2 G4/4 " +
                  "A4/4 G4/4 F4/4 E4/4 | D4/4 G4/4 C4/6 r/2")
// bridge (new tune, A minor): Am | F | C | G | Am | F | Dm | G7
pattern("mB1",    "E5/6 C5/2 A4/8 | F4/4 A4/4 C5/8 | E5/4 D5/4 C5/4 G4/4 | B4/8 D5/8")
pattern("mB2",    "E5/6 C5/2 A4/8 | A4/4 C5/4 F5/8 | F5/4 E5/4 D5/4 C5/4 | B4/8 D5/4 G4/4")
// coda: "Skippy, Skippy, Skippy!"
pattern("mC1",    "G4/4 E4/4 G4/4 E4/4")
pattern("mC2",    "A4/4 F4/4 A4/4 F4/4")
pattern("mC3",    "G4/4 E4/4 D4/4 B3/4")
pattern("mC4",    "C4/16")

// voice 2: harmony (all on C, transposed per chord)
pattern("bH",     "C2/4 G2/4")                                   // oom-pah, half bar
pattern("bOct",   "C2/2 C2/2 C3/2 C2/2 G2/2 C2/2 C3/2 A#2/2")    // octave bass, one bar
pattern("bEnd",   "C2/16")
pattern("cMaj",   "i4 C4/3 C4/3 C4/2")                           // arpeggio stabs, half bar
pattern("cDom",   "i6 C4/3 C4/3 C4/2")

// voice 3: drums
pattern("dHat",   "H/2 H/2 O/2 H/2 H/2 H/2 O/2 H/2")
pattern("dBeatA", "K/2 H/2 S/2 H/2 K/2 K/2 S/2 H/2")
pattern("dBeatB", "K/2 H/2 S/2 H/2 K/2 H/2 S/2 O/2")
pattern("dFill",  "K/2 S/1 S/1 S/2 S/1 S/1 S/1 S/1 S/2 K/2 S/2")
pattern("dHalf",  "K/4 H/2 H/2 S/4 H/2 O/2")
pattern("dRoll",  "S/2 S/2 S/2 S/2 S/1 S/1 S/1 S/1 S/1 S/1 S/1 S/1")
pattern("dEnd",   "K/2 O/6 r/8")

// order lists: Intro 4 | A 8 | A' 8 | Bridge 8 | A'' (up a tone) 8 | Coda 4
.var titleOrder1 = compileOrder(
    "tr0 sp5 fade6 vol15 mode0 res0 sw0 ins12  mRest*3 mTease " +
    "| mA1 mA2 " +
    "| tr12 mA1 mA2 " +
    "| sp6 vol11 mode16 res194 cut24 sw20 ins2 tr0 mB1  fade90 vol15 mB2 " +
    "| sp5 fade6 mode0 res0 sw0 ins13 tr2 mA1 mA2 " +
    "| sp6 mC1 sp7 mC2 sp8 fade18 vol0 mC3 sp9 mC4 loop")
.var titleOrder2 = compileOrder(
    "tr0 mRest*2 ins3 bH*4 " +
    "| bH*4 tr-5 bH*4 tr0 bH*4 tr5 bH tr-5 bH bH tr0 bH " +
    "| cMaj*4 tr-5 cDom*4 tr0 cMaj*4 tr5 cMaj tr-5 cDom cDom tr0 cMaj " +
    "| ins11 tr-3 bOct tr5 bOct tr0 bOct tr7 bOct tr-3 bOct tr5 bOct tr2 bOct tr7 bOct " +
    "| ins3 tr2 bOct*2 tr-3 bOct*2 tr2 cMaj*4 tr7 cMaj tr-3 cDom cDom tr2 cMaj " +
    "| ins3 tr2 bOct tr7 bOct tr-3 bOct tr2 bEnd loop")
.var titleOrder3 = compileOrder(
    "tr0 dHat*2 dBeatA dFill " +
    "| dBeatA*3 dBeatB dBeatA*3 dFill " +
    "| dBeatA dBeatB dBeatA dBeatB dBeatA dBeatB dBeatA dFill " +
    "| dHalf*7 dRoll " +
    "| dBeatB*4 dBeatA*3 dFill " +
    "| dBeatA*2 dHalf dEnd loop")
.var titleRows = titleOrder1.get(0)
.errorif titleRows != titleOrder2.get(0) || titleRows != titleOrder3.get(0), "title tune: voices out of step"

// Order list of the first voice.
data__title_order_1:
    order(titleOrder1)
// Order list of the second voice.
data__title_order_2:
    order(titleOrder2)
// Order list of the third voice.
data__title_order_3:
    order(titleOrder3)
