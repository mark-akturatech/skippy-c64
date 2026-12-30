#importonce
// The game tune: ten sections, each with a pattern for every voice
//
// An arrangement of "Skippy the Bush Kangaroo" made for this game. A row is 1/24 of a beat, a bar 96 rows.
// song_compiler.asm explains the notation.

// section 1
pattern("g1Melody",   "i0 B4/18 D5/6 B4/18 G4/6 A4/18 C5/6 A4/18 F4/6 | G4/18 B4/6 G4/18 E4/6 F4/18 A4/6 F4/18 " +
                      "D4/6 | E4/18 G4/6 E4/18 C4/6 D4/18 F4/6 D4/18 B3/6 | C4/12 r/12 G5/12 r/12 C6/12 r/36")
pattern("g1Bass",     "i3 G2/48 F2/48 | E2/48 D3/48 | C3/24 G2/24 G2/24 F2/24 | C3/24 G2/24 C3/24 C2/24")
pattern("g1Drums",    "K/18 H/6 H/18 H/6 K/18 H/6 O/18 H/6 | K/18 H/6 H/18 H/6 K/18 H/6 O/18 H/6 | K/18 H/6 " +
                      "H/18 H/6 K/18 H/6 O/18 H/6 | K/18 H/6 S/18 S/6 S/8 S/8 S/8 S/6 S/6 K/6 S/6")

// section 2
pattern("g2Melody",   "i0 A4/12 C5/63 t/16 r/5 | G4/12 E4/63 t/16 r/5 | D4/12 D4/24 E4/12 F4/24 E4/18 F4/6 | " +
                      "G4/63 t/27 r/6 | A4/12 C5/63 t/16 r/5 | G4/12 E4/63 t/16 r/5 | D4/12 D4/24 E4/12 F4/24 " +
                      "E4/18 D4/6 | C4/63 t/9 G3/8 A3/8 B3/8")
pattern("g2Bass",     "i3 F2/9 i4 F3/15 i3 C3/9 i4 F3/15 i3 A2/9 i4 F3/15 i3 F2/9 i4 F3/15 | i3 C2/9 i4 C3/15 " +
                      "i3 G2/9 i4 C3/15 i3 E2/9 i4 C3/15 i3 C2/9 i4 C3/15 | i3 G2/9 i6 G3/15 i3 F2/9 i6 G3/15 " +
                      "i3 G2/9 i6 G3/15 i3 F2/9 i6 G3/15 | i3 C3/9 i4 C3/15 i3 E2/9 i4 C3/15 i3 C3/9 i6 C3/9 i3 " +
                      "A#2/6 A2/9 i6 C3/9 i3 G2/6 | F2/9 i4 F3/15 i3 C3/9 i4 F3/15 i3 A2/9 i4 F3/15 i3 F2/9 i4 " +
                      "F3/15 | i3 C2/9 i4 C3/15 i3 G2/9 i4 C3/15 i3 E2/9 i4 C3/15 i3 C2/9 i4 C3/15 | i3 G2/9 i6 " +
                      "G3/15 i3 F2/9 i6 G3/15 i3 G2/9 i6 G3/15 i3 F2/9 i6 G3/15 | i3 C3/9 i4 C3/15 i3 E2/9 i4 " +
                      "C3/15 i3 C2/9 i4 C3/39")
pattern("g2Drums",    "K/18 H/6 S/18 H/6 K/18 K/6 S/18 H/6 | K/18 H/6 S/18 H/6 K/18 K/6 S/18 H/6 | K/18 H/6 " +
                      "S/18 H/6 K/18 K/6 S/18 H/6 | K/18 H/6 S/18 H/6 K/18 K/6 S/18 H/6 | K/18 H/6 S/18 H/6 " +
                      "K/18 K/6 S/18 H/6 | K/18 H/6 S/18 H/6 K/18 K/6 S/18 H/6 | K/18 H/6 S/18 H/6 K/18 K/6 " +
                      "S/18 H/6 | K/18 H/6 S/18 S/6 S/8 S/8 S/8 S/6 S/6 K/6 S/6")

// section 3
pattern("g3Melody",   "i1 C4/12 r/30 E4/6 D4/12 r/30 G3/6 | C4/8 C4/8 C4/8 C4/18 E4/6 D4/18 B3/6 A3/18 G3/6 | " +
                      "C4/8 C4/8 C4/8 C4/18 E4/6 D4/18 E4/6 F4/18 D4/6 | E4/12 r/12 G4/12 r/12 G4/12 r/12 C4/8 " +
                      "D4/8 E4/8 | F4/12 r/30 A4/6 G4/12 r/30 C4/6 | F4/8 F4/8 F4/8 F4/18 A4/6 G4/18 E4/6 D4/18 " +
                      "C4/6 | F4/8 F4/8 F4/8 F4/18 A4/6 G4/18 A4/6 A#4/18 G4/6 | A4/62 t/4 F4/6 A4/18 C5/6")
pattern("g3Bass",     "i3 E2/18 G2/6 C2/12 C3/12 F2/18 D3/6 G2/12 G3/12 | E2/18 G2/6 C2/12 C3/12 F2/18 D3/6 " +
                      "G2/12 G3/12 | C3/12 C4/12 E2/12 E3/12 G2/12 G3/12 G2/12 G3/12 | C3/12 C4/12 E2/12 E3/12 " +
                      "E2/12 E3/12 E2/12 E3/12 | A2/18 C3/6 F2/12 F3/12 A#2/18 G2/6 C3/12 C4/12 | A2/18 C3/6 " +
                      "F2/12 F3/12 A#2/18 G2/6 C3/12 C4/12 | F2/12 F3/12 A2/12 A3/12 C3/12 C4/12 C3/12 C4/12 | " +
                      "F2/18 A2/6 C3/18 A2/6 F2/12 F3/12 F2/12 F3/12")
pattern("g3Drums",    "K/12 H/6 H/6 S/12 H/6 K/6 K/12 H/6 H/6 S/12 O/6 H/6 | K/12 H/6 H/6 S/12 H/6 K/6 K/12 H/6 " +
                      "H/6 S/12 O/6 H/6 | K/12 H/6 H/6 S/12 H/6 K/6 K/12 H/6 H/6 S/12 O/6 H/6 | K/12 H/6 H/6 " +
                      "S/12 H/6 K/6 K/12 H/6 H/6 S/12 O/6 H/6 | K/12 H/6 H/6 S/12 H/6 K/6 K/12 H/6 H/6 S/12 O/6 " +
                      "H/6 | K/12 H/6 H/6 S/12 H/6 K/6 K/12 H/6 H/6 S/12 O/6 H/6 | K/12 H/6 H/6 S/12 H/6 K/6 " +
                      "K/12 H/6 H/6 S/12 O/6 H/6 | K/18 H/6 S/18 S/6 S/8 S/8 S/8 S/6 S/6 K/6 S/6")

// section 4
pattern("g4Melody",   "i2 B5/18 D6/6 B5/18 G5/6 A5/18 C6/6 A5/18 F5/6 | G5/18 B5/6 G5/18 E5/6 F5/18 D5/6 E5/18 " +
                      "F5/6 | G5/18 B5/6 G5/18 E5/6 F5/18 A5/6 F5/18 D5/6 | E5/18 G5/6 E5/18 C5/6 D5/24 G4/8 " +
                      "A4/8 B4/8 | C5/12 r/30 E5/6 D5/12 r/30 G4/6 | C5/8 C5/8 C5/8 C5/18 E5/6 D5/18 E5/6 F5/18 " +
                      "D5/6 | E5/18 F5/6 G5/18 E5/6 F5/18 G5/6 A5/18 B5/6 | C6/24 C6/24 B5/24 A#5/24")
pattern("g4Bass",     "i11 G2/12 G3/12 G2/12 G3/12 F2/12 F3/12 F2/12 F3/12 | E2/12 E3/12 E2/12 E3/12 D3/12 " +
                      "D4/12 G2/12 G3/12 | E2/12 E3/12 E2/12 E3/12 D3/12 D4/12 D3/12 D4/12 | C3/12 C4/12 G2/18 " +
                      "E2/6 F2/12 F3/12 G2/12 G3/12 | E2/18 G2/6 C2/12 C3/12 F2/18 D3/6 G2/12 G3/12 | E2/18 " +
                      "G2/6 C2/12 C3/12 F2/18 G2/6 A2/18 F2/6 | G2/12 G3/12 G2/12 G3/12 G2/18 F2/6 E2/18 D3/6 | " +
                      "C3/12 C4/12 C2/12 C3/12 D2/12 D3/12 E2/12 E3/12")
pattern("g4Drums",    "K/24 H/18 H/6 S/24 H/18 O/6 | K/24 H/18 H/6 S/24 H/18 O/6 | K/24 H/18 H/6 S/24 H/18 O/6 " +
                      "| K/24 H/18 H/6 S/24 H/18 O/6 | K/24 H/18 H/6 S/24 H/18 O/6 | K/24 H/18 H/6 S/24 H/18 " +
                      "O/6 | K/24 H/18 H/6 S/24 H/18 O/6 | K/18 H/6 S/18 S/6 S/8 S/8 S/8 S/6 S/6 K/6 S/6")

// section 5
pattern("g5Melody",   "i0 A4/12 C5/63 t/16 r/5 | G4/12 E4/63 t/16 r/5 | D4/12 D4/24 E4/12 F4/24 E4/18 F4/6 | " +
                      "G4/63 t/27 r/6 | A4/12 C5/63 t/16 r/5 | G4/12 E4/63 t/16 r/5 | D4/12 D4/24 E4/12 F4/24 " +
                      "E4/18 D4/6 | C4/63 t/9 G4/18 A4/6")
pattern("g5Bass",     "i3 F2/9 i4 F3/15 i3 C3/9 i4 F3/15 i3 A2/9 i4 F3/15 i3 F2/9 i4 F3/15 | i3 C2/9 i4 C3/15 " +
                      "i3 G2/9 i4 C3/15 i3 E2/9 i4 C3/15 i3 C2/9 i4 C3/15 | i3 G2/9 i6 G3/15 i3 F2/9 i6 G3/15 " +
                      "i3 G2/9 i6 G3/15 i3 F2/9 i6 G3/15 | i3 C3/9 i4 C3/15 i3 E2/9 i4 C3/15 i3 C3/9 i6 C3/9 i3 " +
                      "A#2/6 A2/9 i6 C3/9 i3 G2/6 | F2/9 i4 F3/15 i3 C3/9 i4 F3/15 i3 A2/9 i4 F3/15 i3 F2/9 i4 " +
                      "F3/15 | i3 C2/9 i4 C3/15 i3 G2/9 i4 C3/15 i3 E2/9 i4 C3/15 i3 C2/9 i4 C3/15 | i3 G2/9 i6 " +
                      "G3/15 i3 F2/9 i6 G3/15 i3 G2/9 i6 G3/15 i3 F2/9 i6 G3/15 | i3 C3/9 i4 C3/15 i3 E2/9 i4 " +
                      "C3/15 i3 C2/9 i4 C3/39")
pattern("g5Drums",    "K/18 H/6 S/18 H/6 K/18 K/6 S/18 H/6 | K/18 H/6 S/18 H/6 K/18 K/6 S/18 H/6 | K/18 H/6 " +
                      "S/18 H/6 K/18 K/6 S/18 H/6 | K/18 H/6 S/18 H/6 K/18 K/6 S/18 H/6 | K/18 H/6 S/18 H/6 " +
                      "K/18 K/6 S/18 H/6 | K/18 H/6 S/18 H/6 K/18 K/6 S/18 H/6 | K/18 H/6 S/18 H/6 K/18 K/6 " +
                      "S/18 H/6 | K/18 H/6 S/18 S/6 S/8 S/8 S/8 S/6 S/6 K/6 S/6")

// section 6
pattern("g6Melody",   "i0 B5/18 D6/6 B5/18 G5/6 A5/18 C6/6 A5/18 F5/6 | G5/18 B5/6 G5/18 E5/6 F5/18 A5/6 F5/18 " +
                      "D5/6 | E5/18 G5/6 E5/18 C5/6 D5/18 F5/6 D5/18 B4/6 | C5/12 r/12 G6/12 r/12 C7/12 r/12 " +
                      "G4/8 A4/8 B4/8")
pattern("g6Bass",     "i3 G2/48 F2/48 | E2/48 D3/48 | C3/24 G2/24 G2/24 F2/24 | C3/24 G2/24 C3/48")
pattern("g6Drums",    "K/18 H/6 H/18 H/6 K/18 H/6 O/18 H/6 | K/18 H/6 H/18 H/6 K/18 H/6 O/18 H/6 | K/18 H/6 " +
                      "H/18 H/6 K/18 H/6 O/18 H/6 | K/18 H/6 S/18 S/6 S/8 S/8 S/8 S/6 S/6 K/6 S/6")

// section 7
pattern("g7Melody",   "i1 C4/12 r/30 E4/6 D4/12 r/30 G3/6 | C4/8 C4/8 C4/8 C4/18 E4/6 D4/18 B3/6 A3/18 G3/6 | " +
                      "C4/8 C4/8 C4/8 C4/18 E4/6 D4/18 E4/6 F4/18 D4/6 | E4/12 r/12 G4/12 r/12 G4/12 r/12 C4/8 " +
                      "D4/8 E4/8 | F4/12 r/30 A4/6 G4/12 r/30 C4/6 | F4/8 F4/8 F4/8 F4/18 A4/6 G4/18 E4/6 D4/18 " +
                      "C4/6 | F4/8 F4/8 F4/8 F4/18 A4/6 G4/18 A4/6 A#4/18 G4/6 | A4/62 t/4 F4/6 A4/18 C5/6")
pattern("g7Bass",     "i3 E2/18 G2/6 C2/12 C3/12 F2/18 D3/6 G2/12 G3/12 | E2/18 G2/6 C2/12 C3/12 F2/18 D3/6 " +
                      "G2/12 G3/12 | C3/12 C4/12 E2/12 E3/12 G2/12 G3/12 G2/12 G3/12 | C3/12 C4/12 E2/12 E3/12 " +
                      "E2/12 E3/12 E2/12 E3/12 | A2/18 C3/6 F2/12 F3/12 A#2/18 G2/6 C3/12 C4/12 | A2/18 C3/6 " +
                      "F2/12 F3/12 A#2/18 G2/6 C3/12 C4/12 | F2/12 F3/12 A2/12 A3/12 C3/12 C4/12 C3/12 C4/12 | " +
                      "F2/18 A2/6 C3/18 A2/6 F2/12 F3/12 F2/12 F3/12")
pattern("g7Drums",    "K/12 H/6 H/6 S/12 H/6 K/6 K/12 H/6 H/6 S/12 O/6 H/6 | K/12 H/6 H/6 S/12 H/6 K/6 K/12 H/6 " +
                      "H/6 S/12 O/6 H/6 | K/12 H/6 H/6 S/12 H/6 K/6 K/12 H/6 H/6 S/12 O/6 H/6 | K/12 H/6 H/6 " +
                      "S/12 H/6 K/6 K/12 H/6 H/6 S/12 O/6 H/6 | K/12 H/6 H/6 S/12 H/6 K/6 K/12 H/6 H/6 S/12 O/6 " +
                      "H/6 | K/12 H/6 H/6 S/12 H/6 K/6 K/12 H/6 H/6 S/12 O/6 H/6 | K/12 H/6 H/6 S/12 H/6 K/6 " +
                      "K/12 H/6 H/6 S/12 O/6 H/6 | K/18 H/6 S/18 S/6 S/8 S/8 S/8 S/6 S/6 K/6 S/6")

// section 8
pattern("g8Melody",   "i2 B5/18 D6/6 B5/18 G5/6 A5/18 C6/6 A5/18 F5/6 | G5/18 B5/6 G5/18 E5/6 F5/18 D5/6 E5/18 " +
                      "F5/6 | G5/18 B5/6 G5/18 E5/6 F5/18 A5/6 F5/18 D5/6 | E5/18 G5/6 E5/18 C5/6 D5/24 G4/8 " +
                      "A4/8 B4/8 | C5/12 r/30 E5/6 D5/12 r/30 G4/6 | C5/8 C5/8 C5/8 C5/18 E5/6 D5/18 E5/6 F5/18 " +
                      "D5/6 | E5/18 F5/6 G5/18 E5/6 F5/18 G5/6 A5/18 B5/6 | C6/24 C6/24 B5/24 A#5/24")
pattern("g8Bass",     "i11 G2/12 G3/12 G2/12 G3/12 F2/12 F3/12 F2/12 F3/12 | E2/12 E3/12 E2/12 E3/12 D3/12 " +
                      "D4/12 G2/12 G3/12 | E2/12 E3/12 E2/12 E3/12 D3/12 D4/12 D3/12 D4/12 | C3/12 C4/12 G2/18 " +
                      "E2/6 F2/12 F3/12 G2/12 G3/12 | E2/18 G2/6 C2/12 C3/12 F2/18 D3/6 G2/12 G3/12 | E2/18 " +
                      "G2/6 C2/12 C3/12 F2/18 G2/6 A2/18 F2/6 | G2/12 G3/12 G2/12 G3/12 G2/18 F2/6 E2/18 D3/6 | " +
                      "C3/12 C4/12 C2/12 C3/12 D2/12 D3/12 E2/12 E3/12")
pattern("g8Drums",    "K/24 H/18 H/6 S/24 H/18 O/6 | K/24 H/18 H/6 S/24 H/18 O/6 | K/24 H/18 H/6 S/24 H/18 O/6 " +
                      "| K/24 H/18 H/6 S/24 H/18 O/6 | K/24 H/18 H/6 S/24 H/18 O/6 | K/24 H/18 H/6 S/24 H/18 " +
                      "O/6 | K/24 H/18 H/6 S/24 H/18 O/6 | K/18 H/6 S/18 S/6 S/8 S/8 S/8 S/6 S/6 K/6 S/6")

// section 9
pattern("g9Melody",   "i1 B4/12 D5/63 t/16 r/5 | A4/12 F#4/63 t/16 r/5 | E4/12 E4/24 F#4/12 G4/24 F#4/18 G4/6 | " +
                      "A4/63 t/27 r/6 | B4/12 D5/63 t/16 r/5 | A4/12 F#4/63 t/16 r/5 | E4/12 E4/24 F#4/12 G4/24 " +
                      "F#4/18 E4/6 | D4/63 t/9 A4/18 B4/6")
pattern("g9Bass",     "i3 G2/9 i4 G3/15 i3 D3/9 i4 G3/15 i3 B2/9 i4 G3/15 i3 G2/9 i4 G3/15 | i3 D2/9 i4 D3/15 " +
                      "i3 A2/9 i4 D3/15 i3 F#2/9 i4 D3/15 i3 D2/9 i4 D3/15 | i3 A2/9 i6 A3/15 i3 G2/9 i6 A3/15 " +
                      "i3 A2/9 i6 A3/15 i3 G2/9 i6 A3/15 | i3 D3/9 i4 D3/15 i3 F#2/9 i4 D3/15 i3 D3/9 i6 D3/9 " +
                      "i3 C3/6 B2/9 i6 D3/9 i3 A2/6 | G2/9 i4 G3/15 i3 D3/9 i4 G3/15 i3 B2/9 i4 G3/15 i3 G2/9 " +
                      "i4 G3/15 | i3 D2/9 i4 D3/15 i3 A2/9 i4 D3/15 i3 F#2/9 i4 D3/15 i3 D2/9 i4 D3/15 | i3 " +
                      "A2/9 i6 A3/15 i3 G2/9 i6 A3/15 i3 A2/9 i6 A3/15 i3 G2/9 i6 A3/15 | i3 D3/9 i4 D3/15 i3 " +
                      "F#2/9 i4 D3/15 i3 D2/9 i4 D3/39")
pattern("g9Drums",    "K/12 H/6 H/6 S/12 H/6 K/6 K/12 H/6 H/6 S/12 O/6 H/6 | K/12 H/6 H/6 S/12 H/6 K/6 K/12 H/6 " +
                      "H/6 S/12 O/6 H/6 | K/12 H/6 H/6 S/12 H/6 K/6 K/12 H/6 H/6 S/12 O/6 H/6 | K/12 H/6 H/6 " +
                      "S/12 H/6 K/6 K/12 H/6 H/6 S/12 O/6 H/6 | K/12 H/6 H/6 S/12 H/6 K/6 K/12 H/6 H/6 S/12 O/6 " +
                      "H/6 | K/12 H/6 H/6 S/12 H/6 K/6 K/12 H/6 H/6 S/12 O/6 H/6 | K/12 H/6 H/6 S/12 H/6 K/6 " +
                      "K/12 H/6 H/6 S/12 O/6 H/6 | K/18 H/6 S/18 S/6 S/8 S/8 S/8 S/6 S/6 K/6 S/6")

// section 10
pattern("g10Melody",  "i0 C#5/18 E5/6 C#5/18 A4/6 B4/18 D5/6 B4/18 G4/6 | A4/18 C#5/6 A4/18 F#4/6 G4/18 B4/6 " +
                      "G4/18 E4/6 | F#4/19 G4/6 A4/21 F#4/7 G4/23 A4/8 B4/25 | C#5/9 D5/17 r/19 A5/39 | D6/39 " +
                      "r/46")
pattern("g10Bass",    "i3 A2/12 A3/12 A2/12 A3/12 G2/12 G3/12 G2/12 G3/12 | F#2/12 F#3/12 F#2/12 F#3/12 E3/12 " +
                      "E4/12 E3/12 E4/12 | A2/12 A3/13 A2/14 A3/14 A2/23 G2/8 F#2/25 | E3/9 D3/17 D4/19 A2/19 " +
                      "A3/20 | D2/20 D3/21 D2/22 D3/22")
pattern("g10Drums",   "K/18 H/6 S/18 H/6 K/18 K/6 S/18 H/6 | K/18 H/6 S/18 H/6 K/18 K/6 S/18 H/6 | K/25 H/21 " +
                      "H/7 S/31 H/25 | O/9 K/8 O/63 t/63 | t/26")

.var gameOrder1 = compileOrder(
    "sp1 mode0 res0 sw0 fade5 vol15 g1Melody g2Melody g3Melody mode16 res194 cut24 sw20 fade8 " +
    "vol11 g4Melody mode0 res0 sw0 fade4 vol15 g5Melody g6Melody g7Melody mode16 res194 cut24 " +
    "sw20 fade40 vol12 g8Melody mode0 res0 sw0 fade4 vol15 g9Melody fade24 vol2 g10Melody loop")
.var gameOrder2 = compileOrder(
    "g1Bass g2Bass g3Bass g4Bass g5Bass g6Bass g7Bass g8Bass g9Bass g10Bass loop")
.var gameOrder3 = compileOrder(
    "g1Drums g2Drums g3Drums g4Drums g5Drums g6Drums g7Drums g8Drums g9Drums g10Drums loop")

.var gameRows = gameOrder1.get(0)
.errorif gameRows != gameOrder2.get(0) || gameRows != gameOrder3.get(0), "game tune: voices out of step"

// Order list of the first voice.
data__game_order_1:
    order(gameOrder1)
// Order list of the second voice.
data__game_order_2:
    order(gameOrder2)
// Order list of the third voice.
data__game_order_3:
    order(gameOrder3)

// Where the sections a mission can start with lie in the order list of the first voice, which has commands too.
data__game_section_list:
    .byte 0, 13, 14, 38, 39, 40
