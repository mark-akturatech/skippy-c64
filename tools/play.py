"""A bot that plays: walks the shortest way to each goal, hops when something comes near."""
import sys, json
from collections import deque
from vice import *
world = np.load(f"{ROOT}/build/cls.npy"); cave = np.load(f"{ROOT}/build/cave.npy"); cls = world
def way(a, b):
    ok = lambda x, y: cls[y, x] in (0, 1); d = {b: None}; q = deque([b])
    while q:
        c = q.popleft()
        if c == a: break
        for dx, dy in ((1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)):
            n = (c[0]+dx, c[1]+dy)
            if n in d or not (0 <= n[0] < 128 and 0 <= n[1] < 64) or not ok(*n): continue
            if dx and dy and not (ok(c[0]+dx, c[1]) and ok(c[0], c[1]+dy)): continue
            d[n] = c; q.append(n)
    return d
class Game(Vice):
    def start(self, mission=0):
        self.until("title_loop", 5); self.write("data__joystick_test", [0xef]); self.until("start_mission")
        self.write("data__joystick_test", [0xff]); self.write("idx__mission", [mission]); self.until("play_loop")
        self.stop = self.brk("play_loop")
    def step(self, n=1):
        for _ in range(n): self.go(); self.wait()
    def ents(self):
        N = 14; b = self.read("data__entity_x_fraction_list", N*15); f = lambda k: b[k*N:(k+1)*N]
        return [dict(x=f(1)[i]+256*f(2)[i], y=f(4)[i]+256*f(5)[i], t=f(10)[i]) for i in range(N)]
    def word(self, name, k): return tuple(self.read(f"{name}_{a}_lo_list", 2)[k]+256*self.read(f"{name}_{a}_hi_list", 2)[k] for a in "xy")
    def one(self, n): return self.read(n)[0]
def play(g, god=True, shots=None, limit=9000, log=print, hop=True, picks=()):
    dirs = lambda dx, dy: (1 if dy < -1 else 0)|(2 if dy > 1 else 0)|(4 if dx < -1 else 0)|(8 if dx > 1 else 0)
    cache = {}; frames = 0; last = None; missed0 = g.one("cnt__late_frames"); lost = 0; stuck = 0; pos = None; info = []; hurt = 0; slow = []
    m0, ph0, hearts0 = g.one("idx__mission"), g.one("state__phase"), g.one("cnt__hearts"); t = {}
    global cls
    while frames < limit:
        m, ph = g.one("idx__mission"), g.one("state__phase"); gs = g.one("state__game")
        if m != m0 or g.one("cnt__stars") > 0 and m != m0: break
        if gs == 2: log("  game over"); break
        if ph != ph0:
            t[ph0] = frames; log(f"  phase {ph0} done at frame {frames}, time left {g.one('cnt__time_left')}, hearts {g.one('cnt__hearts')}"); ph0 = ph
        if god: g.write("cnt__hearts", [3])
        h = g.one("cnt__hearts"); hurt += h < hearts0; hearts0 = h
        e = g.ents(); s = e[0]; here = (s["x"]//16, s["y"]//16)
        lost = ph == 2 and g.one("flag__is_ranger_left_behind")
        if ph == 1: goal = (64, 31)
        elif lost: goal = (e[1]["x"]//16, e[1]["y"]//16)
        else:
            vx = int.from_bytes(g.read("data__patient_x", 2), "little"); vy = int.from_bytes(g.read("data__patient_y", 2), "little"); goal = (vx//16, vy//16)
            for k in range(3):
                if cls[goal[1], goal[0]] in (0,1): break
                goal = (goal[0], goal[1]+1)
        inside = g.one("flag__is_in_mine"); cls = cave if inside else world; mouth = None
        if m == 6 and not lost and (inside if ph == 1 else not inside):   # through the mouth of the mine first
            mouth = g.word("data__mouth", inside); goal = (mouth[0]//16, mouth[1]//16)
        key = (inside, goal)
        if key not in cache: cache[key] = way((-1,-1), goal)
        ways = cache[key]; nxt = ways.get(here); j = 0
        if nxt: j = dirs(nxt[0]*16+8-s["x"], nxt[1]*16+10-s["y"])
        elif mouth and here == goal: j = dirs(mouth[0]-s["x"], mouth[1]-s["y"])
        elif here != goal:
            c = min(ways, key=lambda c: (c[0]-here[0])**2+(c[1]-here[1])**2); j = dirs(c[0]*16+8-s["x"], c[1]*16+10-s["y"])
        if ph == 2 and not lost:                      # wait for the ranger
            r = e[1]
            if abs(r["x"]-s["x"])+abs(r["y"]-s["y"]) > (50 if g.one("flag__is_night") else 90): j = 0
        near = [x for x in e[2:10] if x["t"] in (1,2,3,4) and abs(x["x"]-s["x"]) < 34 and abs(x["y"]-s["y"]) < 26]
        near += [x for x in e[10:] if x["t"] and abs(x["x"]-s["x"]) < 40 and abs(x["y"]-s["y"]) < 20]
        if hop and near and frames % 8 < 4: j |= 16
        if (s["x"], s["y"]) == pos and j: stuck += 1
        else: stuck = 0
        if stuck > 40: j = random.choice((1,2,4,8))|16; stuck = 20
        pos = (s["x"], s["y"])
        g.write("data__joystick_test", [0xff ^ j]); a=g.one("cnt__late_frames"); g.step(2); frames += 2; b=g.one("cnt__late_frames")
        if a != b and g.one("state__phase") == ph: slow.append((frames, (b-a) & 255))
        if shots and frames % shots == 0: info.append(g.pic())
    miss = (g.one("cnt__late_frames")-missed0) & 255
    log(f"  mission {m0+1}: {frames} frames, missed {miss}, hits {hurt}, lives {g.one('cnt__lives')}, at {here}, goal {goal}, phase {ph0}")
    if slow: log(f"  late frames while playing: {len(slow)} times, {sum(x[1] for x in slow)} frames: {slow[:12]}")
    return dict(frames=frames, missed=miss, pics=info, done=g.one("idx__mission") != m0, hits=hurt)
if __name__ == "__main__":
    # play.py [--mortal] [missions 1-8]: without --mortal hearts are refilled; pictures go to build/
    mortal = "--mortal" in sys.argv
    for m in [int(x)-1 for x in sys.argv[1:] if x.isdigit()] or range(8):
        random.seed(m)
        with Game() as g:
            w = g.wait; g.wait = lambda t=60: w(12)
            g.start(m)
            try: r = play(g, god=not mortal, shots=350)
            except TimeoutError: print(f"  mission {m+1}: game over"); continue
            p = r["pics"][:9]
            if p:
                W = Image.new("RGB", (p[0].width*3, p[0].height*3))
                for n, i in enumerate(p): W.paste(i, (n%3*i.width, n//3*i.height))
                W.save(f"{ROOT}/build/play{m+1}.png")
