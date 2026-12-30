#importonce
.filenamespace strings
//----------------------------------------------------------------------------------------------------------------------
// Everything that is written or said
// The panel, its messages, the sayings of the speech bubbles and the title's lines.
//----------------------------------------------------------------------------------------------------------------------

// The panel's first row without its changing parts.
txt__panel_list:
    .text " 0000000        "
    .byte CHAR_LIFE, CHAR_DIGIT_0, CHAR_SPACE, CHAR_SPACE, CHAR_LEAF, CHAR_DIGIT_0, CHAR_SPACE, CHAR_SPACE, CHAR_SPACE
    .byte CHAR_BOOMERANG, CHAR_DIGIT_0, CHAR_SPACE, CHAR_SPACE, CHAR_SPACE, CHAR_JOEY, CHAR_SPACE, CHAR_SPACE
    .byte CHAR_SPACE, CHAR_SPACE, CHAR_STAR, CHAR_DIGIT_0, CHAR_DIGIT_0, CHAR_SPACE, CHAR_SPACE

// Texts of the messages. A 0 ends each.
.var messageAddresses = List()

// One message.
.macro message_text(s) {
    .eval messageAddresses.add(*)
    .text s
    .byte 0
    .errorif s.size() > MESSAGE_LETTERS, s
}
    message_text("SAVE THEM! FIND THE JOEY!")
    message_text("FETCH THE RANGER, SKIP!")
    message_text("LEAD THE RANGER BACK!")
    message_text("HURRY! NOT MUCH TIME!")
    message_text("TOO LATE...")
    message_text("THE RANGER IS STUCK!")
    message_text("THE RANGER IS HURT!")
    message_text("BUSH TUCKER! YUM!")
    message_text("GAME OVER")
    message_text("GO BACK FOR THE RANGER!")
    message_text("BOOMERANG! LET THEM COME!")
    message_text("JOEY ON BOARD! TAKE CARE!")
    message_text("THE JOEY FELL OFF!")
    message_text("STAMPEDE! HOP ON THE EMUS!")
    message_text("BILLY TEA! MORE TIME!")
    message_text("FAIR DINKUM! EXTRA LIFE!")
    message_text("EMU RODEO! 12 HEADS = 1UP")
    message_text("GOOD HOPPING, SKIP!")

// Addresses of the messages.
ptr__txt__message_lo_list:
    .fill messageAddresses.size(), <messageAddresses.get(i)
ptr__txt__message_hi_list:
    .fill messageAddresses.size(), >messageAddresses.get(i)

// Texts of the cards and of the title's choice of a mission, each with the column that centers it.
.var cardAddresses = List()
.var cardCols = List()

// One text; 0 ends it.
.macro card_text(s) {
    .eval cardAddresses.add(*)
    .eval cardCols.add(floor((40 - s.size())/2))
    .text s
    .byte 0
}
    card_text("KEVIN'S WELL")
    card_text("SONNY'S SPIDER")
    card_text("CLANCY'S BUM")
    card_text("JERRY'S CHOPPER")
    card_text("MARK'S PANTS")
    card_text("KEVIN'S OTHER WELL")
    card_text("SONNY IN THE MINE")
    card_text("CLANCY'S HAT")
    card_text("ANOTHER ONE RESCUED!")
    card_text("PATIENT    JOEY      TIME")
    card_text("LONGEST CHAIN  0")
    card_text("STARS 00 OF 24")
    card_text("24 STARS! SKIP FOR PRIME MINISTER!")
    card_text("NEXT CALL")
    card_text("GAME OVER")
    card_text("YOUR SCORE 0000000")
    card_text("A NEW BEST ROO!")
    card_text("DROVER'S DOG")
    card_text("BUSH WALKER")
    card_text("JACKAROO")
    card_text("BUSH HERO")
    card_text("KING OF THE BUSH")
    card_text("LEGEND OF THE OUTBACK")
    card_text("CALL 1")

// Addresses and columns of these texts.
ptr__txt__card_lo_list:
    .fill cardAddresses.size(), <cardAddresses.get(i)
ptr__txt__card_hi_list:
    .fill cardAddresses.size(), >cardAddresses.get(i)
data__card_col_list:
    .fill cardCols.size(), cardCols.get(i)

// The sayings: seven that every mission uses, then three to a mission: two from the patient, one from the ranger.
.var sayingAddresses = List()

// One saying. Letters are 1 to 26; the other signs follow the bubble's own characters.
.macro saying_text(s) {
    .eval sayingAddresses.add(*)
    .for (var i = 0; i < s.size(); i++) {
        .var c = s.charAt(i)
        .var v = 0
        .if (c == '\'') .eval v = 27
        .if (c == '!') .eval v = 28
        .if (c == '?') .eval v = 29
        .if (c == ',') .eval v = 30
        .if (c == '.') .eval v = 31
        .if ((v == 0) && (c != ' ')) { .byte c } else { .byte v }
    }
    .byte $FF
    .errorif s.size() > 34, "too long for a bubble: " + s
}
    saying_text("TCH TCH TCH!")
    saying_text("WHAT'S THAT, SKIP?")
    saying_text("LEAD THE WAY, SKIP!")
    saying_text("GOOD ON YA, SKIP!")
    saying_text("TA, SKIP! YOU BEAUTY!")
    saying_text("SKIP NEEDS A LIE DOWN...")
    saying_text("TCH TCH! ALL SAVED... FOR NOW!")
    saying_text("SKIP! I FELL IN THE WELL!")
    saying_text("GO AND GET SOME HELP!")
    saying_text("KEVIN FELL IN THE WELL?")
    saying_text("OW! A SPIDER BIT ME, SKIP!")
    saying_text("GET THE RANGER! HURRY!")
    saying_text("SONNY GOT BITTEN BY A SPIDER?")
    saying_text("SKIP! A SNAKE BIT ME BUM!")
    saying_text("DON'T LAUGH. GET HELP!")
    saying_text("A SNAKE BIT CLANCY WHERE?")
    saying_text("I'VE BENT THE CHOPPER, SKIP!")
    saying_text("DON'T TELL... NO, DO TELL HIM!")
    saying_text("JERRY BENT THE CHOPPER? AGAIN?")
    saying_text("DINGOES PINCHED MY PANTS!")
    saying_text("BRING HELP. AND PANTS!")
    saying_text("THE DINGOES HAVE MARK'S PANTS?")
    saying_text("SKIP! YOU WON'T BELIEVE THIS...")
    saying_text("DIFFERENT WELL. SAME KEVIN.")
    saying_text("KEVIN'S DOWN ANOTHER WELL?")
    saying_text("THE OLD MINE CAVED IN, SKIP!")
    saying_text("GET HELP BEFORE IT ALL GOES!")
    saying_text("SONNY'S TRAPPED IN THE MINE?")
    saying_text("POACHERS SHOT ME HAT, SKIP!")
    saying_text("AND ME LEG. MOSTLY THE HAT!")
    saying_text("POACHERS SHOT CLANCY'S HAT?")

// Addresses of the sayings.
ptr__txt__saying_lo_list:
    .fill sayingAddresses.size(), <sayingAddresses.get(i)
ptr__txt__saying_hi_list:
    .fill sayingAddresses.size(), >sayingAddresses.get(i)

// The words that dance.
txt__dancing_words:
    .text "BUSH RESCUE"

// The two lines at the bottom.
txt__title_keys:
    .text "       PRESS FIRE TO START HOPPING      "
txt__title_best:
    .text "     BEST ROO       0    STARS 00/24    "

// The lines that are typed.
.var titleLineAddresses = List()

// One line, with the column that centers it in front.
.macro title_line_text(s) {
    .eval titleLineAddresses.add(*)
    .errorif s.size() > 38, s
    .byte floor((40 - s.size())/2)
    .text s
    .byte 0
}
    title_line_text("HELP ME, SKIP! YOU'RE MY ONLY HOPE!")
    title_line_text("FIRE JUST AS YOU LAND: FAST HOPS!")
    title_line_text("JOYSTICK IN PORT 2. FIRE = BIG HOP")
    title_line_text("LAND ON THEIR HEADS. THEY HATE THAT.")
    title_line_text("ROCKS STOP BULLETS. KANGAROOS DON'T.")
    title_line_text("TEN GUM LEAVES MAKE A BOOMERANG.")
    title_line_text("HEAD TO HEAD WITHOUT LANDING: 1UP!")
    title_line_text("A JOEY IS LOST IN EVERY MISSION.")
    title_line_text("HOLD FIRE TO BOUNCE HIGH")

// Addresses of the lines.
ptr__txt__title_line_lo_list:
    .fill titleLineAddresses.size(), <titleLineAddresses.get(i)
ptr__txt__title_line_hi_list:
    .fill titleLineAddresses.size(), >titleLineAddresses.get(i)
