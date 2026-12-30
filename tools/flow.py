"""One continuous game: all eight missions, round the map again, game over, the title, a second game."""
from play import *
with Game() as g:
    g.start(0)
    for n in range(9):
        r = play(g, limit=7000, log=lambda q: 0)
        print("idx__mission", n+1, r["done"], r["frames"], "late", r["missed"], "| now mission", g.one("idx__mission"), "loop", g.one("cnt__rounds"),
              "cnt__lives", g.one("cnt__lives"), "cnt__stars", g.one("cnt__stars"), "data__score_list", g.read("data__score_list", 3).hex(), "param__time_step_frames", g.one("param__time_step_frames"), flush=True)
        if not r["done"]: break
        for _ in range(400):
            if g.one("state__game") == 0 and g.one("cnt__time_left") == 80: break
            g.step()
    g.pic(f"{ROOT}/build/flow_loop.png")
    # losing: first a life, then the last one
    for lives in (2, 1):
        g.write("data__joystick_test", [0xff]); g.write("cnt__lives", [lives]); g.write("cnt__time_left", [1]); g.write("cnt__time_step", [1])
        if lives == 2:
            for _ in range(5): g.step()
            print("after a lost life: lives", g.one("cnt__lives"), "time", g.one("cnt__time_left"), "cnt__hearts", g.one("cnt__hearts"), "idx__mission", g.one("idx__mission"))
    g.unbrk(g.stop); c = g.brk("say_as_skip"); g.go(); g.wait(); g.unbrk(c)
    g.until("wait_frames"); g.until("wait_frames") if False else None
    g.pic(f"{ROOT}/build/flow_over.png")
    g.until("title_loop", 60); g.pic(f"{ROOT}/build/flow_title.png")
    print("title again: hiscore", g.read("data__best_score_list", 3).hex(), "data__score_list", g.read("data__score_list", 3).hex())
    g.start(0); g.step(100); g.pic(f"{ROOT}/build/flow_again.png")
    print("second game: lives", g.one("cnt__lives"), "data__score_list", g.read("data__score_list", 3).hex(), "loop", g.one("cnt__rounds"), "state__phase", g.one("state__phase"), "time", g.one("cnt__time_left"))
