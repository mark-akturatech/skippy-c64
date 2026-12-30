"""Tests the pokes of docs/CHEATS.md: each turns a DEC of one variable into a harmless LDA, or opens all missions."""
from play import *
prg = open(f"{ROOT}/skip.prg", "rb").read()
with Game() as g:
    g.until("title_loop", 5); found = {}
    for var, routine in (("cnt__lives", "lose_life"), ("cnt__hearts", "hurt_skip"), ("cnt__time_left", "run_time_bar")):
        a = g.sym[var]; start = g.sym[routine]-0x801+2; i = prg.index(bytes([0xCE, a & 255, a >> 8]), start); found[var] = i-2+0x801
        print(f"{var}: POKE {found[var]},173   (${found[var]:04X}, {found[var]-g.sym[routine]} bytes into {routine})")
    for on in (False, True):
        if on: [g.write(a, [173]) for a in found.values()]
        g.start(0); g.step(20)
        g.write("cnt__time_step", [1]); t = g.one("cnt__time_left"); g.step(2); dt = t-g.one("cnt__time_left")
        g.write("data__skip_height", [0]); h = g.one("cnt__hearts")
        s = g.ents()[0]; n = 14; e = 2                     # a dingo right on top of Skip
        for k, v in ((1, s["x"] & 255), (2, s["x"] >> 8), (4, s["y"] & 255), (5, s["y"] >> 8), (6, 0), (7, 0), (8, 0), (9, 0), (10, 1)): g.write(g.sym["data__entity_x_fraction_list"]+k*n+e, [v])
        g.step(6); dh = h-g.one("cnt__hearts"); l = g.one("cnt__lives"); g.write("cnt__time_left", [1]); g.write("cnt__time_step", [1])
        if on: g.write(found["cnt__time_left"], [0xCE])
        g.step(3); print("with cheats" if on else "without", "- time lost", dt, "hearts lost", dh, "lives lost", l-g.one("cnt__lives"))
        g.unbrk(g.stop); g.write("cnt__lives", [1]) 
        if not on: g.write("state__game", [2]); g.write("cnt__message", [0])
        if not on: g.until("title_loop", 5, 60)
with Game() as g:
    a = g.sym["idx__last_mission"]; print(f"all missions: POKE {a},7")
    g.until("move_title", 5); g.write(a, [7])
    for k in range(9):
        for stick in (0xf7, 0xff): g.write("data__joystick_test", [stick]); g.until("move_title", 3)
    print("the stick reaches mission", g.one("idx__first_mission")+1)
