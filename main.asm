// Skip! Bush Rescue: a game for the PAL Commodore 64
// Skip the kangaroo finds people in trouble in the bush, fetches the ranger, and leads him back before time runs out.
// README.md says how to build it, docs/WORKINGS.md how it works.

.encoding "screencode_upper"

#import "src/layout.asm"                // where each piece lies in memory
#import "src/io.asm"                    // chip registers and processor vectors
#import "src/const.asm"                 // named constants
#import "src/variables.asm"             // variables outside the program
#import "src/game_flow.asm"             // main loop and game flow
#import "src/display.asm"               // raster interrupts and sprite list
#import "src/scroll.asm"                // scrolling
#import "src/light.asm"                 // dusk, night and dawn
#import "src/movement.asm"              // moving over the map
#import "src/skip.asm"                  // skip
#import "src/ranger.asm"                // the ranger
#import "src/mine.asm"                  // the mine
#import "src/bonus.asm"                 // leaves, the boomerang and the joey
#import "src/enemies.asm"               // enemies
#import "src/rodeo.asm"                 // the bonus round
#import "src/actor_display.asm"         // pictures of the entities
#import "src/way.asm"                   // the way to Skip on foot
#import "src/panel.asm"                 // the panel
#import "src/speech.asm"                // speech bubbles
#import "src/card.asm"                  // the cards after a rescue and at the end
#import "src/records.asm"               // stars and best score on disk
#import "src/title.asm"                 // the title screen
#import "src/frequencies.asm"           // of the notes
#import "src/sound.asm"                 // music and sound effects
#import "assets/strings.asm"            // everything that is written or said
#import "src/resources.asm"             // graphics, the map and start-up
