"""Takes the pictures for the README in the hidden VICE: the title, the bush, scenes, a pack, the choppers, dusk, a stampede, the card and the rodeo."""
from play import *
OUT = f"{ROOT}/resources/screenshots"
def shot(g, name):
    im = g.pic(); im.resize((im.width*2, im.height*2), 0).save(f"{OUT}/{name}.png")
os.makedirs(OUT, exist_ok=True)
with Game() as g:
    g.until("move_title", 200); shot(g, "title")
    g.start(0); talk = g.brk("wait_for_reader"); wait = g.wait; seen = {}
    air = g.brk("fly_in")
    def watch(t=60):
        while True:
            wait(12); r = g.cmd(0x31, b"\0"); n, = struct.unpack("<H", r[:2]); o = 2; v = {}
            for _ in range(n): v[r[o+1]] = struct.unpack("<H", r[o+2:o+4])[0]; o += r[o]+1
            if v[3] == g.sym["play_loop"]: return
            key = ("say", g.one("data__saying")) if v[3] == g.sym["wait_for_reader"] else ("air", 0)
            seen[key] = seen.get(key, 0)+1
            if key[0] == "say" and seen[key] == 8: shot(g, {7: "the-patient-calls", 9: "the-ranger-guesses"}.get(key[1], "saying")) if key[1] in (7, 9) else None
            if key[0] == "air" and seen[key] == 85: shot(g, "the-rescue-chopper")
            g.go()
    g.wait = watch; play(g, log=lambda s: 0)
with Game() as g:
    g.start(4); best = 0; step = g.step
    def look(n=1):
        global best
        step(n); e = g.ents(); s = e[0]
        near = sum(x["t"] == 1 and abs(x["x"]-s["x"]) < 120 and abs(x["y"]-s["y"]) < 70 for x in e[2:10]) + 2*(g.one("state__phase") == 2)
        if near > best: best = near; shot(g, "the-pack-closes-in")
    g.step = look; play(g, log=lambda s: 0)
with Game() as g:
    g.start(3); r = play(g, log=lambda s: 0, shots=170)
    im = r["pics"][5]; im.resize((im.width*2, im.height*2), 0).save(f"{OUT}/night.png")
with Game() as g:
    g.start(6); best = 0; step = g.step
    def look(n=1):
        global best
        step(n); e = g.ents(); s = e[0]
        if not g.one("flag__is_in_mine"): return
        near = sum(x["t"] == 3 and abs(x["x"]-s["x"]) < 55 and abs(x["y"]-s["y"]) < 50 for x in e[2:10]) + 2*(g.one("state__phase") == 2)
        if near > best: best = near; shot(g, "mine")
    g.step = look; play(g, log=lambda s: 0)
def pc(g):
    r = g.cmd(0x31, b"\0"); n, = struct.unpack("<H", r[:2]); o = 2; v = {}
    for _ in range(n): v[r[o+1]] = struct.unpack("<H", r[o+2:o+4])[0]; o += r[o]+1
    return v[3]
class Stop(Exception): pass
def play_to(g, label):
    b = g.brk(label); wait = g.wait
    def look(t=60):
        wait(t)
        if pc(g) == g.sym[label]: raise Stop
    g.wait = look
    try: play(g, log=lambda s: 0)
    except Stop: pass
    g.wait = wait; return b
with Game() as g:                                                          # night falls
    g.start(2); g.step(3)
    for _ in range(2): g.write("data__outside_light", [15]); g.write("cnt__light_delay", [1]); g.step(2)
    while g.one("data__light") != 8: g.write("cnt__hearts", [3]); g.step(4)
    g.step(20); shot(g, "dusk")
with Game() as g:                                                          # the emus, with a joey on board
    g.start(4); g.write("state__joey", [1]); best = 0; step = g.step
    def look(n=1):
        global best
        step(n); e = g.ents(); s = e[0]
        near = sum(x["t"] == 6 and abs(x["x"]-s["x"]) < 140 and abs(x["y"]-s["y"]) < 70 for x in e[2:10])
        if near > best: best = near; shot(g, "stampede")
    g.step = look; play(g, log=lambda s: 0)
with Game() as g:                                                          # the card, then the rodeo
    g.start(1); g.write("state__joey", [1]); b = play_to(g, "card_loop")
    for _ in range(100): g.go(); g.wait()
    shot(g, "card"); g.unbrk(b); g.unbrk(g.stop); b = g.brk("send_emu"); heads = 0
    for f in range(420):
        g.go(); g.wait(); e = g.ents(); s = e[0]; side = g.one("data__spawn_side"); hop = g.one("idx__hop")
        d = sorted(abs(x["x"]-s["x"]) for x in e[2:10] if x["t"] == 6 and (x["x"] < s["x"]) == (side == 0) or x["t"] == 6 and abs(x["x"]-s["x"]) < 13)
        j = 16 if hop == 0 and d and 62 <= d[0] <= 80 or hop and (len(d) < 2 or d[1] > 66) else 0
        g.write("data__joystick_test", [0xff ^ j])
        if g.one("cnt__heads_to_go") == 7 and hop > 20: shot(g, "rodeo"); break
