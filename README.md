# Skip! Bush Rescue

A game for the PAL Commodore 64: a kangaroo, a ranger, and a bush full of people who should have been more careful.

![A pack of dingoes comes at Skip and the ranger from both ends of a bridge.](resources/screenshots/the-pack-closes-in.png)

You are Skip. Somebody out there needs help, and the bubble at the edge of the screen says which way. Find them, hear what happened, and hop back to the ranger station. "What's that, Skip? Kevin fell in the well?" Then lead the ranger all the way back before the time bar runs out. A chopper takes the patient away, and the next call for help comes in.

There are eight missions, each farther away or worse guarded than the one before. Two are by day, then dusk falls and the next two are at night, and so on. After the eighth they start again, with less time and faster dingoes.

Every rescue is worth up to three stars: one for the patient, one for bringing home the lost joey, and one for being quick without losing a life. There are 24 of them, six ranks from Drover's Dog to Legend of the Outback, and any mission you have reached can be played again from the title screen.

## Running it

[Build](#building-it) `skip.prg`, then start it in [VICE](https://vice-emu.sourceforge.io/): `x64sc -autostart skip.prg`. The joystick goes in port 2. The game is timed for PAL machines.

Stars, missions reached and the best score are kept in a file on the disk the game was loaded from. For that, make a disk with `python3 tools/build.py --disk` and start `skip.d64` instead. Started from `skip.prg` directly, the game may forget them when it is switched off: that depends on whether the emulator loads it from a disk.

| Input | What it does |
| --- | --- |
| Joystick | Hops in eight directions. Grass slows Skip down, tracks do not. |
| Fire | A big hop: over rocks, bushes, logs, narrow water, bullets and biters. Skip needs a moment before the next one. |
| Fire just as Skip lands | A perfect hop: off again at once, and faster. Up to three in a row add speed. Pressing wildly spoils it. |
| Fire held while landing on a head | A higher bounce. |
| Left and right on the title screen | Choose the mission to start with. |
| Fire while somebody talks | Goes on to the next line. |

What helps to know:

- Landing on the head of a dingo, snake, spider or poacher gets rid of it, and Skip bounces on. Every head without touching the ground is worth more: 100, 200, 400, 800, 1600, and the sixth is an extra life.
- A joey is lost in every mission, and the round sign points to it. It rides on Skip's back, and falls off when he is hurt.
- Skip eats gum leaves as he passes. Ten of them make a boomerang, which circles him and knocks out the next four that come near. The leaves mostly lie along the good ways.
- Once in most missions, after Skip has found the patient, a mob of emus stampedes across. They cannot be stopped, but there are six of them, and their heads are just a bounce apart.
- After every second rescue there is an emu rodeo. Nothing can be lost there, and twelve heads are an extra life.
- Billy tea turns up now and then when time is short, and gives some back.
- Dingoes hunt in packs: they surround Skip, howl, and close in together. On open grass they are faster than he is.
- Poachers stand still just before they fire. Rocks and trees stop bullets.
- The poachers' chopper cannot be hopped on. Keep moving.
- The river costs a life, whether Skip hops into it or walks in. A bite or a bullet costs a heart, and three hearts are a life.
- After a lost life Skip goes on where he found the patient, or at the station once he has fetched the ranger. The time bar is full again.
- At night, and in the old mine, there is only a circle of light around Skip, and animals in the dark are a pair of eyes.
- The ranger only follows while he can see Skip. When he is off the screen, or in the dark, he stops, and Skip has to go back for him.
- The ranger walks and cannot hop. He knows the way around things, but needs a bridge to cross the river. When something hits him, it costs time.
- Berries give all hearts back. They only turn up when Skip has lost one.
- After a lost life a mission has fewer enemies in it.

![Emus stampede over a bridge toward Skip.](resources/screenshots/stampede.png)
![Dusk falls at the ranger station.](resources/screenshots/dusk.png)
![Three heads in a row in the emu rodeo.](resources/screenshots/rodeo.png)
![Three stars for a rescue.](resources/screenshots/card.png)
![The patient calls from the well.](resources/screenshots/the-patient-calls.png)
![The ranger guesses what happened.](resources/screenshots/the-ranger-guesses.png)
![Leading the ranger at night.](resources/screenshots/night.png)
![The old mine is a maze full of spiders.](resources/screenshots/mine.png)
![The title screen.](resources/screenshots/title.png)

## Building it

You need Java and [KickAssembler](https://theweb.dk/KickAssembler/) (made with version 5.25). In this directory:

```
java -jar KickAss.jar main.asm -o skip.prg
```

`python3 tools/build.py` does the same and keeps the symbols for the test programs. The program itself is not in the repository.

SHA-256 of `skip.prg` from the unchanged source: `879154a50ec2f9fd6f1aa7aa820b4a3d527aee3f4cc29e2a99aa0649256fe9fb`

## The source

| File | What it holds |
| --- | --- |
| [`main.asm`](main.asm) | Includes the others in the order they lie in memory |
| [`src/layout.asm`](src/layout.asm) | Where each piece lies in memory |
| [`src/io.asm`](src/io.asm) | Chip registers and processor vectors |
| [`src/const.asm`](src/const.asm) | Named constants, the speeds and limits of the game among them |
| [`src/variables.asm`](src/variables.asm) | The zero page, the entities and the sprite lists |
| [`src/game_flow.asm`](src/game_flow.asm) | The main loop, the missions and their tables |
| [`src/startup.asm`](src/startup.asm) | Puts graphics and map in place, once |
| [`src/display.asm`](src/display.asm) | Raster interrupts and the sprite multiplexer |
| [`src/scroll.asm`](src/scroll.asm) | Eight-way scrolling and its colors |
| [`src/light.asm`](src/light.asm) | Dusk, night and dawn: the circle of light |
| [`src/movement.asm`](src/movement.asm) | Tiles, moving, aiming, going round obstacles |
| [`src/skip.asm`](src/skip.asm) | The joystick, hopping, getting hurt |
| [`src/ranger.asm`](src/ranger.asm) | The ranger |
| [`src/mine.asm`](src/mine.asm) | The mine under the ground, and going in and out |
| [`src/bonus.asm`](src/bonus.asm) | Gum leaves, the boomerang and the joey |
| [`src/enemies.asm`](src/enemies.asm) | Dingoes, snakes, spiders, poachers, choppers, bullets, the stampede |
| [`src/rodeo.asm`](src/rodeo.asm) | The emu rodeo |
| [`src/actor_display.asm`](src/actor_display.asm) | Turns places in the world into sprites |
| [`src/way.asm`](src/way.asm) | The way to Skip on foot, for the ranger and the dingoes |
| [`src/panel.asm`](src/panel.asm), [`src/speech.asm`](src/speech.asm) | The panel and the speech bubbles |
| [`src/card.asm`](src/card.asm), [`src/records.asm`](src/records.asm) | The cards with stars and ranks, and the file that keeps them |
| [`src/title.asm`](src/title.asm) | The title screen |
| [`src/sound.asm`](src/sound.asm), [`src/song_compiler.asm`](src/song_compiler.asm) | The player, the sound effects, and the notation the tunes are written in |
| [`src/resources.asm`](src/resources.asm), [`assets/`](assets) | Sprites, characters, map, tunes and every word |

[`tools/`](tools) holds the Python programs that draw the graphics (`uv run tools/build.py --art`), make the `.sid` file and play the game in a hidden VICE to test it.

## Documentation

- [WORKINGS](docs/WORKINGS.md): how the game works
- [INTERESTING](docs/INTERESTING.md): the tricks
- [CHEATS](docs/CHEATS.md): four pokes, tested
- [BUGS](docs/BUGS.md): what is known to be imperfect
- [TERMINOLOGY](docs/TERMINOLOGY.md): the words used in the source

[`resources/`](resources) has the [sprites](resources/sprites.png), the [characters](resources/charset.png), the [whole map](resources/map.png) and the [mine](resources/map-mine.png) (spoilers) and the music as [`skip.sid`](resources/skip.sid).

## Credits

The game is a wink at *Skippy the Bush Kangaroo*, the Australian television series, and is not connected with it. Its tunes are arrangements of the theme by Eric Jupp, so check the rights before you pass the game on.
