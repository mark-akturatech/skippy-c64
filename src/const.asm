#importonce
// Named constants

#import "../assets/sprite-numbers.asm"
#import "../assets/world.asm"

// for code that is changed while it runs
.const OPCODE_RTS = $60

// how the VIC is told where a screen and its characters are
.const VIDEO_SCREEN_A_BUSH = %0000_0010
.const VIDEO_TEXT_CHARSET = %0000_0100  // the panel's characters, on either screen
.const VIDEO_SCREEN_A_TITLE = %0000_0110
.const VIDEO_SCREEN_B = %0001_0000      // added for screen B
.const SPRITE_POINTERS = $3F8           // from the start of a screen

// control registers of the VIC
.const TEXT_MODE_ON = %0001_1011        // 25 rows, vertical scroll 3
.const PICTURE_ON = %0001_0000          // 24 rows, the scroll is added
.const PICTURE_BLACK = %0101_0000       // extended color with multicolor: an invalid mode, shown black
.const COLUMNS_40 = %1100_1000
.const COLUMNS_38 = %1100_0000
.const MULTICOLOR_38 = %0001_0000       // the scroll is added

// what the processor sees
.const MEMORY_CHARACTER_ROM = $33
.const MEMORY_ALL_RAM = $34
.const MEMORY_RAM_AND_IO = $35
.const MEMORY_KERNAL = $36

// raster lines
.const LINE_PANEL_END = 64
.const LINE_PLAYFIELD_START = 73
.const LINE_FRAME_END = 249

// the three colors that all bush characters share
.const COLOR_GROUND = BROWN
.const COLOR_SHADE = BLACK
.const COLOR_LIGHT = LIGHT_GREEN
.const COLOR_GROUND_NIGHT = DARK_GRAY
.const COLOR_LIGHT_NIGHT = LIGHT_BLUE
.const COLOR_LIGHT_DUSK = ORANGE
.const COLOR_GROUND_MINE = BROWN
.const COLOR_LIGHT_MINE = ORANGE

// the light around Skip, in characters of the playfield
.const LIGHT_CENTER_COL = 19
.const LIGHT_CENTER_ROW = 12
.const LIGHT_RADIUS = 9                 // at night
.const LIGHT_RADIUS_DAY = 23            // reaches into the corners
.const LIGHT_NIGHT = 0                  // steps of the light
.const LIGHT_DAY = 15
.const LIGHT_UNKNOWN = 255
.const LIGHT_STEP_FRAMES = 48           // 15 steps: dusk and dawn take a little more than 14 seconds
.const CHAR_DARK = 39
.const CHAR_FAINT = 254                 // a quarter of the ground's color, and half of it, for the edge of the light
.const CHAR_DIM = 255

// entities: everything that moves in the world
.const ENEMY_COUNT = 8
.const BULLET_COUNT = 4
.const ENTITY_SKIP = 0
.const ENTITY_RANGER = 1
.const ENTITY_ENEMY = 2                 // the first enemy
.const ENTITY_BULLET = ENTITY_ENEMY + ENEMY_COUNT
.const ENTITY_COUNT = ENTITY_BULLET + BULLET_COUNT

// slots: everything that is shown with a sprite of the list
.const SLOT_RANGER = 0
.const SLOT_PATIENT = 1
.const SLOT_SIGN = 2
.const SLOT_SHADOW = 3
.const SLOT_ENEMY = 4
.const SLOT_BULLET = SLOT_ENEMY + ENEMY_COUNT
.const SLOT_TAIL = SLOT_BULLET + BULLET_COUNT   // the second half of a chopper
.const SLOT_BOOMERANG = SLOT_TAIL + 1
.const SLOT_JOEY = SLOT_BOOMERANG + 1           // the joey, or its sign
.const SLOT_COUNT = SLOT_JOEY + 1
.const SLOT_HIDDEN = 255                // vertical position of a slot that is not shown
.const REUSED_SPRITES = 6               // sprites 2 to 7 take turns

// kinds of enemy, then what takes the place of one: things to pick up and a puff of dust; 0 is a free place
.const KIND_DINGO = 1
.const KIND_SNAKE = 2
.const KIND_SPIDER = 3
.const KIND_POACHER = 4
.const KIND_CHOPPER = 5
.const KIND_EMU = 6
.const KIND_TUCKER = 7                  // berries: all hearts back
.const KIND_TEA = 8                     // billy tea: time
.const KIND_PUFF = 9
// state of a puff: what the enemy was worth, 100 to 1600 and an extra life, or
.const AWARD_LIFE = 5
.const AWARD_COUNT = 6
.const AWARD_NONE = 6                   // nothing
.const RODEO_AWARD = 1                  // 200 for every head in the rodeo
.const AWARD_SPLASH = 7                 // it is water
.const AWARD_JOEY = 7                   // not a puff: for bringing the joey back
.const CHOPPER_IS_RESCUE = $80          // state of the chopper that takes the patient away

.const BODY_HALF_WIDTH = 5              // of an entity that meets a tile, in pixels; 6 would stick in gaps
.const BITE_X = 12                      // how near an enemy has to be to bite

// what flag__is_night says
.const DAY = 0
.const NIGHT = 1
.const IN_MINE = 2

// what a tile is like
.const TILE_FREE = %0000_0001
.const TILE_GRASS = %0000_0010
.const TILE_LOW = %0000_0100            // rocks and bushes: Skip hops over them
.const TILE_WATER = %0000_1000
.const TILE_TALL = %0001_0000           // trees and walls
.const TILE_LOG = %0010_0000            // people climb over it, Skip has to hop

// the game
.const GAME_PLAYING = 0
.const GAME_NEXT_MISSION = 1
.const GAME_OVER = 2
.const PHASE_SEARCH = 0
.const PHASE_FETCH = 1
.const PHASE_ESCORT = 2
.const PHASE_RODEO = 3                  // the bonus round
.const PATIENT_WAITS = 0
.const PATIENT_IS_FOUND = 1
.const PATIENT_IS_ABOARD = 2
.const JOEY_IS_LOST = 0
.const JOEY_IS_RIDING = 1
.const JOEY_IS_HOME = 2
.const JOEY_SHY_FRAMES = 50
.const STAR_SAVED = %001
.const STAR_JOEY = %010
.const STAR_TIME = %100
.const STAR_STEPS = 40                  // steps of the time bar to be left for the third star
.const MISSION_COUNT = 8
.const MISSION_MINE = 6                 // the one whose patient is under the ground
.const HEARTS_MAX = 3
.const LIVES_MAX = 9
.const ENEMIES_MIN = 3                  // at once, however many lives have been lost
.const TIME_BAR_STEPS = 80
.const HURRY_STEPS = 16                 // steps left when the message says to hurry
.const HURT_FRAMES = 100
.const REST_FRAMES = 10
.const CHAIN_MAX = 7
.const PERFECT_HEIGHT = 15              // pixels over the ground below which FIRE is a perfect hop: about six frames
.const PERFECT_HOPS_MAX = 3
.const FLASH_FRAMES = 6
.const HIT_STOP_FRAMES = 3              // everything stands still when Skip lands on a head
.const MAP_ROWS = 64
.const LEAF_REACH = 9                   // he eats leaves below this height
.const LEAVES_FOR_BOOMERANG = 10
.const BOOMERANG_HITS = 4
.const BOOMERANG_HITS_MAX = 8
.const BOOMERANG_STEPS = 24             // frames to a turn
.const BOOMERANG_REACH = 11
.const TEA_STEPS = 14
.const STAMPEDE_EMUS = 6                // as many as a chain needs for an extra life
.const STAMPEDE_WAIT = 200              // frames after the patient has been found
.const STAMPEDE_WARNING = 50
.const STAMPEDE_SPACING = 18            // a little less than a bounce lasts
.const RODEO_EMUS = 32
.const RODEO_GOAL = 12                  // heads for an extra life
.const RODEO_WAIT = 70                  // frames before the first
.const RODEO_GAP_LONG = 26
.const RODEO_GAP_SIDES = 80             // before they come from the other side
.const RANGER_WINDED_FRAMES = 60
.const RANGER_BLOCKED_FRAMES = 8        // after these he is helped off what stops him
.const RANGER_SAFE_FRAMES = 255

// which way Skip looks
.const FACING_LEFT = 0
.const FACING_RIGHT = 1
.const FACING_UP = 2
.const FACING_DOWN = 3

// speeds in 1/256 pixels a frame
.const SPEED_SKIP_TRACK = $1C0
.const SPEED_SKIP_GRASS = $140
.const SPEED_SKIP_HOP = $1E0
.const SPEED_PERFECT_HOP = $18          // more for each perfect hop
.const SPEED_RANGER = $180
.const SPEED_RANGER_HURRY = $230
.const SPEED_DETOUR = $160
.const SPEED_BACK_OFF = $180
.const SPEED_DINGO_POST = $1D0
.const SPEED_DINGO_RUSH = $1F0
.const SPEED_SNAKE_WIND = $70
.const SPEED_SNAKE_STRIKE = $200
.const SPEED_SPIDER = $210
.const SPEED_POACHER = $110
.const SPEED_POACHER_AIM = $A0
.const SPEED_CHOPPER = $190
.const SPEED_BULLET = $300
.const SPEED_EMU = $280

// messages of the panel; the first three belong to the three phases
.const MESSAGE_HELP = 0
.const MESSAGE_FETCH = 1
.const MESSAGE_LEAD = 2
.const MESSAGE_HURRY = 3
.const MESSAGE_LATE = 4
.const MESSAGE_STUCK = 5
.const MESSAGE_WINDED = 6
.const MESSAGE_TUCKER = 7
.const MESSAGE_GAME_OVER = 8
.const MESSAGE_LEFT_BEHIND = 9
.const MESSAGE_BOOMERANG = 10
.const MESSAGE_JOEY = 11
.const MESSAGE_JOEY_FELL = 12
.const MESSAGE_STAMPEDE = 13
.const MESSAGE_TEA = 14
.const MESSAGE_EXTRA_LIFE = 15
.const MESSAGE_RODEO = 16
.const MESSAGE_RODEO_OVER = 17
.const MESSAGE_LETTERS = 26

// texts of the cards, in the order of strings.asm: the names of the missions first
.const CARD_MISSIONS = 0
.const CARD_SAVED = 8
.const CARD_STAR_NAMES = 9
.const CARD_CHAIN = 10
.const CARD_TOTAL = 11
.const CARD_ALL_STARS = 12
.const CARD_NEXT = 13
.const CARD_GAME_OVER = 14
.const CARD_SCORE = 15
.const CARD_NEW_BEST = 16
.const CARD_RANKS = 17
.const CARD_CALL = 23
.const RANK_COUNT = 6                   // titles at the end of the game
.const STAR_LINE = 104                  // of the three stars on the card

// the file with the records
.const FIRST_DRIVE = 8                  // devices below this number are not disk drives
.const RECORD_MARK = $5B                // changes when the file's form does
.const SAVE_FRAME = 130                 // of the card

// sayings; from SAYING_STORY on three to a mission, two from the patient and one from the ranger
.const SAYING_TCH = 0
.const SAYING_WHATS_THAT = 1
.const SAYING_LEAD_THE_WAY = 2
.const SAYING_GOOD_ON_YA = 3
.const SAYING_TA = 4
.const SAYING_LIE_DOWN = 5
.const SAYING_ALL_SAVED = 6
.const SAYING_STORY = 7

// sound effects; a higher number is not cut off by a lower one
.const SOUND_STARTS = 2                // state of a sound that will be heard from the next frame on
.const SOUND_LEAF = 0
.const SOUND_HOP = 1
.const SOUND_TCH = 2
.const SOUND_SHOT = 3
.const SOUND_SPLASH = 4
.const SOUND_HOWL = 5
.const SOUND_RUMBLE = 6
.const SOUND_BOP = 7
.const SOUND_RANGER_HURT = 8
.const SOUND_CALL = 9
.const SOUND_JOEY = 10
.const SOUND_POWER = 11
.const SOUND_STAR = 12
.const SOUND_WIN = 13
.const SOUND_HURT = 14
.const SOUND_FOUND = 15

// the panel's own characters
.const CHAR_SPACE = 32
.const CHAR_DIGIT_0 = 48
.const CHAR_LEFT = 60                   // < and >
.const CHAR_RIGHT = 62
.const CHAR_BAR = 64                    // nine lengths, from empty to full
.const CHAR_HEART = 73
.const CHAR_EMPTY_HEART = 74
.const CHAR_LIFE = 75
.const CHAR_LEAF = 76
.const CHAR_BOOMERANG = 77
.const CHAR_JOEY = 78
.const CHAR_STAR = 79

// the camera and the playfield
.const CAMERA_LEFT_OF_SKIP = 152
.const CAMERA_ABOVE_SKIP = 100
.const CAMERA_MAX_STEP = 3
.const VISIBLE_COLUMNS = 39
.const PLAYFIELD_ROWS = 23              // screen rows 2 to 24
.const TILE_ROWS_IN_VIEW = 12
.const SCREEN_IS_DRAWN = VISIBLE_COLUMNS + TILE_ROWS_IN_VIEW    // steps: the columns, then the colors

// the way map: the arrow on a tile, 0 without a way
.const ARROW_LEFT = 1
.const ARROW_RIGHT = 2
.const ARROW_UP = 3
.const ARROW_DOWN = 4
.const ARROW_HERE = 5
.const ARROW_BITS = %0000_0111
.const WAY_ROUND_BITS = %1111_1000
.const WAY_REACH_ESCORT = 14            // tiles to each side of Skip
.const WAY_REACH_HUNT = 9

// the title screen
.const TITLE_BAR_STEPS = 64             // color steps in the picture, two lines each
.const DANCE_FIRST_CHAR = 128           // the dancing words have characters of their own from here on
.const DANCE_LETTERS = 11
.const TITLE_SAYINGS = 9

// pictures that are mirrored at start-up, with 1 for a hi-res one
.var mirroredPictures = List()
.var mirroredHires = List()
.for (var i = 0; i < 5; i++) {          // Skip: a hi-res outline over a multicolor body
    .eval mirroredPictures.add(SPRITE_SKIP_SIDE_0_LINE + i * 2, SPRITE_SKIP_SIDE_0_BODY + i * 2)
    .eval mirroredHires.add(1, 0)
}
.for (var i = 0; i < 4; i++) .eval mirroredPictures.add(SPRITE_DINGO_0 + i)
.for (var i = 0; i < 2; i++) .eval mirroredPictures.add(SPRITE_SNAKE_0 + i)
.for (var i = 0; i < 3; i++) .eval mirroredPictures.add(SPRITE_RANGER_0 + i)
.for (var i = 0; i < 3; i++) .eval mirroredPictures.add(SPRITE_POACHER_0 + i)
.for (var i = 0; i < 4; i++) .eval mirroredPictures.add(SPRITE_CHOPPER_FRONT_0 + i)
.for (var i = mirroredHires.size(); i < mirroredPictures.size(); i++) .eval mirroredHires.add(0)
.const MIRRORED_COUNT = mirroredPictures.size()
.const SPRITE_LETTERS = SPRITE_COUNT + MIRRORED_COUNT   // the title's five letters follow the mirrored pictures

// Pictures that lie apart, in two holes of the VIC's memory: numbers from 128 on are below the others
.const SPRITE_EMU_0 = 118
.const SPRITE_EMU_RIGHT_0 = 121
.const SPRITE_JOEY_0 = 124
.const SPRITE_JOEY_1 = 125
.const SPRITE_TEA = 126
.const SPRITE_BOOMERANG_0 = 211
.const SPRITE_RIDER = 215
.const SPRITE_RIDER_RIGHT = 216
.const SPRITE_POINTS_100 = 217          // 200, 400, 800, 1600 and 1UP follow
.const SPRITE_JOEY_SIGN = 223
.const SPRITE_STAR = 248
.var extraPictures = List().add(118, 119, 120, 124, 125, 126, 211, 212, 213, 214, 215, 217, 218, 219, 220, 221, 222, 223, 248)
    .errorif extraPictures.size() != EXTRA_SPRITE_COUNT, "every picture of data__extra_sprite_list needs a number"

// The picture that shows the given one facing right.
.function mirrored(picture) {
    .for (var i = 0; i < mirroredPictures.size(); i++) .if (mirroredPictures.get(i) == picture) .return SPRITE_COUNT + i
    .error "no mirrored picture"
    .return 0
}

// bytes of a pattern; anything smaller is a note
.const PATTERN_REST = $60
.const PATTERN_TIE = $61
.const PATTERN_ROWS = $80               // plus the number of rows, 1 to 63
.const PATTERN_INSTRUMENT = $C0         // plus the instrument
.const PATTERN_END = $FF

// commands of an order list; anything smaller is a pattern
.const ORDER_TRANSPOSE = $F0
.const ORDER_SPEED = $F1
.const ORDER_VOLUME = $F2
.const ORDER_CUTOFF = $F3
.const ORDER_SWEEP = $F4
.const ORDER_RESONANCE = $F5
.const ORDER_FILTER_MODE = $F6
.const ORDER_FADE = $F7
.const ORDER_INSTRUMENT = $F8
.const ORDER_LOOP = $FE

.const TUNE_GAME = 0
.const TUNE_TITLE = 1
.const TUNE_DEATH = 2

// the drums among the instruments
.const INSTRUMENT_KICK = 7
.const INSTRUMENT_SNARE = 8
.const INSTRUMENT_HAT = 9
.const INSTRUMENT_OPEN_HAT = 10
