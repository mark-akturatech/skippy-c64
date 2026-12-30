"""Takes the pictures for the README in the hidden VICE: the title, the bush, a scene, a pack, the chopper."""
from play import *
OUT = f"{ROOT}/resources/screenshots"
def shot(g, name):
    im = g.pic(); im.resize((im.width*2, im.height*2), 0).save(f"{OUT}/{name}.png")
os.makedirs(OUT, exist_ok=True)
with Game() as g:
    g.until("title_loop", 200); shot(g, "title")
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
