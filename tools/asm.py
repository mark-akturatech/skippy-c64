"""Writes pictures as KickAssembler source: a row of bits to a line, with the picture beside it."""
import os, re
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
ASSETS, RESOURCES, BUILD = (os.path.join(ROOT, d) for d in ("assets", "resources", "build"))
for d in (ASSETS, RESOURCES, BUILD): os.makedirs(d, exist_ok=True)
RENAMED = {"gunman": "poacher", "chopA": "chopperFront", "chopB": "chopperRear"}
WHAT = {
    "SKIP_SIDE": "Skip from the side, facing left, step {n} of a hop", "SKIP_UP": "Skip from behind, step {n} of a hop",
    "SKIP_DOWN": "Skip from the front, step {n} of a hop", "DINGO": "Dingo running left, step {n}",
    "SNAKE": "Snake winding left, step {n}", "SPIDER": "Spider, step {n}", "RANGER": "The ranger walking left, step {n}",
    "POACHER": "Poacher with his gun, facing left, step {n}", "WAVER": "Patient waving, step {n}",
    "HURT": "Patient lying on the ground", "KID": "Patient in a well, waving, step {n}",
    "HELP": "The sign that points to the patient: a bubble with HELP",
    "ARROW": "Arrow toward the ranger, direction {n} of eight: 0 right, then clockwise",
    "SHADOW": "Shadow under Skip in a big hop", "BULLET": "Bullet", "PUFF": "Puff of dust, step {n}",
    "SPLASH": "Splash in the river, step {n}", "EYES": "Eyes of an animal in the dark",
    "CHOPPER_FRONT": "Front half of a chopper facing left, rotor position {n}",
    "CHOPPER_REAR": "Rear half of a chopper facing left, rotor position {n}",
    "TUCKER": "Bush tucker: berries, which give a heart back", "TEA": "Billy tea, which gives time",
    "EMU": "Emu running left, step {n}", "JOEY": "The lost joey, step {n}", "RIDER": "The joey on Skip's back, facing left",
    "BOOMERANG": "The boomerang, quarter turn {n}", "POINTS": "Points for a bounce: {n}", "STAR": "A star of the card, shown double size", "JOEY_SIGN": "Sign at the edge of the screen: the joey is over there"}
SINGLE_PIXELS = {"HELP", "ARROW", "SHADOW", "BULLET", "PUFF", "SPLASH", "EYES", "BOOMERANG", "POINTS", "JOEY_SIGN", "STAR"}


def constant(name):
    for a, b in RENAMED.items(): name = name.replace(a, b)
    return "SPRITE_" + re.sub(r"(?<=[a-z0-9])(?=[A-Z])|(?<=[a-z])(?=\d)|(?<=\d)(?=[a-zA-Z])", "_", name).upper()


def picture(data, hires):
    """63 bytes as 21 lines, then the byte that is not shown."""
    pairs = {"00": "..", "01": "--", "10": "oo", "11": "##"}; lines = []
    for r in range(21):
        row = data[r*3:r*3+3]; bits = "".join(f"{b:08b}" for b in row)
        art = bits.replace("0", ".").replace("1", "#") if hires else "".join(pairs[bits[j:j+2]] for j in range(0, 24, 2))
        lines.append("    .byte " + ",".join(f"%{b:08b}" for b in row) + "  // " + art)
    return lines + ["    .byte 0", ""]


def write_sprites(names, frames, main):
    """The first `main` pictures lie in one block and are numbered here. The numbers of the others are in const.asm."""
    numbers = ["#importonce", "// Numbers of the sprite pictures, in the order of sprites.asm", "// Written by tools/gfx_sprites.py"]
    out = ["#importonce", "// Sprite pictures: 63 bytes and one that is not shown. Written by tools/gfx_sprites.py", ""]
    for i, (name, data) in enumerate(zip(names, frames)):
        n = constant(name); kind, step, part = re.match(r"SPRITE_([A-Z_]+?)(?:_(\d+|\d_UP))?(?:_(LINE|BODY))?$", n).groups()
        hires = part == "LINE" or kind in SINGLE_PIXELS
        text = WHAT[kind].format(n=step) + {"LINE": ": the outline in single pixels", "BODY": ": the body in multicolor", None: ""}[part]
        if i == main: out += ["// The list of the pictures that lie apart starts here.", "data__extra_sprite_list:"]
        if i == 0: out += ["// The list of sprite pictures starts here.", "data__sprite_list:"]
        out += [f"// {text}.", f"data__{n.lower()}:"] + picture(data, hires)
        if i < main: numbers.append(f".const {n} = {i}")
    numbers.append(f".const SPRITE_COUNT = {main}")
    numbers.append(f".const EXTRA_SPRITE_COUNT = {len(names)-main}")
    open(f"{ASSETS}/sprites.asm", "w").write("\n".join(out)); open(f"{ASSETS}/sprite-numbers.asm", "w").write("\n".join(numbers) + "\n")


def write_title_letters(data):
    out = ["#importonce", "// The five letters of the title, shown double size. Written by tools/gfx_title.py", "", "// The five pictures, S first.", "data__title_letter_list:"]
    for i, c in enumerate(("s", "k", "i", "p", "exclamation_mark")):
        out += [f"// The {'exclamation mark' if i == 4 else 'letter '+c.upper()}.", f"data__sprite_letter_{c}:"] + picture(data[i*64:], True)
    open(f"{ASSETS}/sprites-title.asm", "w").write("\n".join(out))
