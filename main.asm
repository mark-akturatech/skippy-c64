// Skip! Bush Rescue: a game for the PAL Commodore 64
// Skip the kangaroo finds people in trouble in the bush, fetches the ranger, and leads him back before time runs out.
// README.md says how to build it, docs/WORKINGS.md how it works.

.encoding "screencode_upper"

#import "src/layout.asm"                // where each piece lies in memory
#import "src/io.asm"                    // chip registers and processor vectors
#import "src/const.asm"                 // named constants
#import "src/variables.asm"             // variables outside the program
#import "src/game_flow.asm"             // main loop and game flow
#import "src/startup.asm"               // start-up
#import "src/display.asm"               // raster interrupts and sprite list
#import "src/scroll.asm"                // scrolling
#import "src/movement.asm"              // moving over the map
#import "src/skip.asm"                  // skip
#import "src/ranger.asm"                // the ranger
#import "src/mine.asm"                  // the mine
#import "src/enemies.asm"               // enemies
#import "src/actor_display.asm"         // pictures of the entities
#import "src/way.asm"                   // the way to Skip on foot
#import "src/panel.asm"                 // the panel
#import "src/speech.asm"                // speech bubbles
#import "src/title.asm"                 // the title screen
#import "src/sound.asm"                 // music and sound effects
#import "assets/strings.asm"            // everything that is written or said
#import "assets/charset-parts.asm"      // characters of the panel and the bubbles
#import "src/resources.asm"             // graphics and the map
