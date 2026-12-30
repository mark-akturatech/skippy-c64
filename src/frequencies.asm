#importonce
//----------------------------------------------------------------------------------------------------------------------
// Frequencies of the notes C-0 to B-7 on a PAL machine, and one more that the vibrato needs
// A file of their own, because in the game each table fills a gap between others: see resources.asm.
//----------------------------------------------------------------------------------------------------------------------
.function note_frequency(i) { .return min(65535, round(440 * pow(2, (i - 57) / 12) * 16777216 / 985248)) }

// The low bytes.
.macro frequency_lo_table() {
    .fill 97, <note_frequency(i)
}

// The high bytes.
.macro frequency_hi_table() {
    .fill 97, >note_frequency(i)
}
