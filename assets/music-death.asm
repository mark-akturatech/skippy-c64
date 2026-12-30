#importonce
// The tune of a lost life: the title tune's "Skippy, Skippy", but it sinks into minor
//
// A row is a sixteenth. song_compiler.asm explains the notation.

pattern("deathMelody", "i12 G4/3 E4/3 G4/3 D#4/3 | D4/3 B3/3 C4/10")
pattern("deathBass",   "i3 C2/6 C2/6 | G1/6 C2/10")
pattern("deathDrums",  "K/6 K/6 | S/2 S/2 S/2 K/10")
pattern("deathRest",   "r/56")

.var deathOrder1 = compileOrder("tr0 sp5 fade1 vol15 mode0 res0 sw0 deathMelody deathRest*8 loop")
.var deathOrder2 = compileOrder("deathBass deathRest*8 loop")
.var deathOrder3 = compileOrder("deathDrums deathRest*8 loop")

// Order list of the first voice.
data__death_order_1:
    order(deathOrder1)
// Order list of the second voice.
data__death_order_2:
    order(deathOrder2)
// Order list of the third voice.
data__death_order_3:
    order(deathOrder3)
