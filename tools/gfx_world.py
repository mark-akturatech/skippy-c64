"""Draws the whole world as one picture under C64 rules, then cuts it into characters and tiles.

World: 128x64 tiles of 2x2 characters. Writes charset.bin, colors.bin (one per character),
tiles.bin (four 256-byte tables), class.bin (what a tile does), map.bin and world.inc.
"""
import numpy as np, math, os, random, sys
from collections import deque
from PIL import Image
from shapes import PAL
from asm import ASSETS, RESOURCES, BUILD
TW, TH = 128, 64
BG, M1, M2, LEAF, WATER = 9, 0, 13, 5, 6
FONT = 40                                             # characters kept for the speech bubbles
FREE, GRASS, LOW, WET, TALL, LOG = 0, 1, 2, 3, 4, 5   # tile classes
rnd = random.Random(1968)
def seg(x, y, pts):
    b = 9e9
    for (a, c), (d, e) in zip(pts, pts[1:]):
        t = max(0, min(1, ((x-a)*(d-a)+(y-c)*(e-c))/((d-a)**2+(e-c)**2+1e-9))); b = min(b, math.hypot(x-a-t*(d-a), y-c-t*(e-c)))
    return b

STATION = (62, 26)                                    # hut, top left; the ranger waits at the door
DOOR = (64, 30)
RIVERS = [([(35,-2),(40,12),(35,24),(40,36),(36,48),(38,66)], 2.3), ([(95,-2),(90,14),(94,28),(88,42),(92,66)], 2.3),
          ([(39,37),(50,40),(62,38),(78,41),(89,40)], .95)]
PATHS = [[(64,31),(56,30),(50,24),(48,16)], [(56,30),(46,28),(42,24),(42,18),(30,17),(22,15)], [(64,31),(70,34),(70,44),(60,50),(58,54)],
         [(70,34),(82,30),(86,22),(98,22),(107,19)], [(60,50),(48,47),(30,46)], [(70,44),(82,50),(98,50)], [(74,33),(76,26),(78,23)],
         [(107,19),(108,30),(106,35)], [(22,15),(20,24),(22,32)], [(48,16),(54,11),(66,12)]]
BRIDGES = [(35,16,10), (34,45,10), (85,21,12), (85,49,12)]          # x, y, length; three rows
FOOT = [(69,36,8)]                                                 # north-south over the creek
MAZES = [(98,34,5,5,3), (11,33,6,5,7), (67,8,5,3,11)]               # x, y, cells across, cells down, seed
VICTIMS = {"well1":(48,14), "sonny":(58,54), "clancy":(108,18), "jerry":(22,14), "mark":(112,52), "well2":(13,51), "mine":(81,9), "matt":(112,36)}

# ---- terrain on corners
G = np.ones((TH+1, TW+1), int)                                      # 0 dirt 1 grass 2 water
for y in range(TH+1):
    for x in range(TW+1):
        if min(seg(x,y,p) for p in PATHS) < 1.35: G[y,x] = 0
        for mx,my,cw,ch,_ in MAZES:
            if mx < x <= mx+cw*4 and my < y <= my+ch*4: G[y,x] = 0
        if any(math.hypot(x-vx-.5, y-vy-.5) < 2.6 for vx,vy in VICTIMS.values()): G[y,x] = 0
        if any(seg(x,y,p) < w for p,w in RIVERS): G[y,x] = 2
W = G == 2
for y in range(TH+1):                                               # water always lies in grass
    for x in range(TW+1):
        if G[y,x] == 0 and W[max(0,y-1):y+2, max(0,x-1):x+2].any(): G[y,x] = 1
# ---- paint it
H_, W_ = TH*16, TW*8
yy, xx = np.mgrid[0:H_, 0:W_]; ty, tx = yy//16, xx//8; fy, fx = (yy%16+.5)/16, (xx%8+.5)/8
n = np.sin(xx*2*np.pi/8+.6)*.10+np.sin(yy*2*np.pi/16+xx*2*np.pi/8)*.09+np.sin(yy*4*np.pi/16+1)*.06
def field(c):
    c = c.astype(float); return c[ty,tx]*(1-fx)*(1-fy)+c[ty,tx+1]*fx*(1-fy)+c[ty+1,tx]*(1-fx)*fy+c[ty+1,tx+1]*fx*fy+n
w = field(G == 2) > .5; g = (field(G >= 1) > .5) & ~w
up = lambda m, k: np.vstack([np.repeat(m[:1],k,0), m[:-k]]); dn = lambda m, k: np.vstack([m[k:], np.repeat(m[-1:],k,0)])
P = np.full((H_, W_), BG); ly, lx = yy%16, xx%8
for x, y in [(1,3),(5,11)]: P[((lx==x)|(lx==x+1)) & (ly==y)] = M1
P[g] = LEAF
for x, y in [(1,4),(5,12)]:
    for dx, dy, c in [(0,0,M2),(1,-1,M2),(0,1,M1),(1,1,M1)]: P[g & (lx==x+dx) & (ly==y+dy)] = c
P[g & ~dn(g,2) & ~dn(w,2)] = M1; P[g & ~up(g,1) & ~up(w,1) & (xx%2==0)] = M2
P[w] = WATER
for x, y, l in [(1,3,3),(4,11,3)]: P[w & up(w,5) & (ly==y) & (lx>=x) & (lx<x+l)] = M2
P[w & ~up(w,4)] = M1; P[w & up(w,4) & ~up(w,5)] = M2; P[w & ~dn(w,1)] = M2

cls = np.zeros((TH, TW), int)
for y in range(TH):
    for x in range(TW):
        c = [G[y,x],G[y,x+1],G[y+1,x],G[y+1,x+1]]
        cls[y,x] = WET if c.count(2) >= 2 else GRASS if sum(v >= 1 for v in c) >= 3 else FREE
used = cls == WET

# ---- things that stand on it
def stamp(tw, th, draw):
    a = np.full((th*16, tw*8), -1); draw(lambda x, y, c: a.__setitem__((y, x), c) if 0 <= x < tw*8 and 0 <= y < th*16 else None); return a
def clump(px, cx, cy, rx, ry, seed=0, edge=True):
    for y in range(int(cy-ry)-1, int(cy+ry)+2):
        for x in range(int(cx-rx)-1, int(cx+rx)+2):
            dx, dy = (x+.5-cx)/rx, (y+.5-cy)/ry
            r = dx*dx+dy*dy+.13*math.sin(x*2.1+seed)+.13*math.sin(y*1.25+seed*2)
            if r > 1: continue
            l = -dx*.55-dy*.85+.28*math.sin(x*1.9+y*1.1+seed)+.2*math.sin(y*1.7-x*.8)
            px(x, y, M1 if (r > .80 and l < .35) or l < -.52 else M2 if l > .52 else LEAF)
def shade(px, cx, cy, rx, ry):
    for y in range(int(cy-ry), int(cy+ry)+1):
        for x in range(int(cx-rx), int(cx+rx)+1):
            if ((x+.5-cx)/rx)**2+((y+.5-cy)/ry)**2 < 1 and (x+y)%2: px(x, y, M1)
def gum(px):
    x, b = 12, 47
    shade(px, x+2, b-2, 8, 4)
    for y in range(b-28, b):
        k = x+round(math.sin(y*.16)*1.2)
        for i, c in enumerate((M2, M2, M1)): px(k-1+i, y, c)
    for i in range(6): px(x+1+i, b-18-i, M1); px(x+1+i, b-19-i, M2)
    for dx, dy, rx, ry in [(5,-26,6,8),(-6,-28,6,8),(0,-36,8,10)]: clump(px, x+dx, b+dy, rx, ry, 0)
def bush(px): shade(px, 4, 13, 4, 3); clump(px, 4, 8, 4.2, 7, 1)
def hedge(px):
    for y in range(16):
        for x in range(8):
            v = math.sin(x*2*math.pi/8)+math.sin(y*2*math.pi/16+x*2*math.pi/8)*.9+math.sin(y*2*math.pi/8+x*4*math.pi/8)*.6
            px(x, y, M2 if v > 1.15 else M1 if v < -.95 else LEAF)
def hedge_foot(px):
    hedge(px)
    for y in range(11, 16):
        for x in range(8): px(x, y, M1 if y < 13 or x in (2, 6) else BG if (x+y)%3 else M1)
def rock(px):
    for y in range(15):
        hw = 4.1*math.sqrt(max(0, 1-((y-9)/9)**2))
        for x in range(-4, 4):
            if abs(x+.5) < hw: px(4+x, y+1, M2 if x+y*.35 < -.2 and y < 7 else M1 if x > 1.8-y*.05 or y > 12 else BG)
def log(px):
    for x in range(16):
        for y in range(9):
            e = x < 3
            px(x, y+5, (M1 if y in (0,8) or (x==1 and 2<y<6) else M2) if e else M2 if y == 1 else M1 if y in (0,4,7,8) or (x*3+y)%11 == 0 else BG)
def bridge(px, L=1):
    for x in range(8):
        for y in range(48):
            px(x, y, M2 if y in (0,1,42,43) else M1 if y in (2,3,44,45,46,47) or x%4 == 0 else M2 if x%4 == 1 and (x+y)%3 else BG)
def foot(px):
    for x in range(16):
        for y in range(16): px(x, y, M1 if x in (1,14) else M2 if x in (0,15) else M1 if y%4 == 0 else M2 if y%4 == 1 and (x+y)%3 else BG)
def well(px):
    x, y0 = 12, 14
    shade(px, x+2, y0+14, 9, 4)
    for y in range(-10, 18):
        for i in range(-12, 12):
            a = (i+.5)/11.6; top = (y/9.5)**2+a*a
            if abs(a) >= 1: continue
            e = 9.5*math.sqrt(1-a*a)
            if (y/6.6)**2+((i+.5)/8.6)**2 < 1: px(x+i, y0+y, M1)
            elif top < 1: px(x+i, y0+y, M1 if (i*2+y)%9 == 0 else M2)
            elif 0 < y < 8+e: d = int(y-e); px(x+i, y0+y, M1 if d%4 == 0 or (i+d//4*3)%6 == 0 or i > 8 else M2 if i < -4 else BG)
def hut(px):
    for y in range(62):
        for x in range(48):
            if y < 28:
                if abs(x-23.5) < 14+y*.38: px(x, y, M1 if y > 25 or x%4 == 3 and y > 2 else M2 if y < 2 else 2)
            elif 4 <= x < 44 and y < 58:
                c = M1 if (y-28)%4 == 3 or x in (4,43) else M2
                if 20 <= x < 28 and y > 34: c = M1
                if (8 <= x < 16 or 32 <= x < 40) and 33 < y < 46: c = M1 if x in (8,15,32,39,12,36) or y in (34,45) else 7
                px(x, y, c)
            elif 1 <= x < 47 and y >= 58: px(x, y, M1 if x%4 == 0 or y > 60 else BG)
def chopper(px):                                      # Jerry's bent helicopter
    shade(px, 16, 28, 14, 4)
    for x in range(1, 31): px(x, 3+(x//9)%2, M1); px(x, 4+(x//9)%2, M2)
    for y in range(5, 9): px(14, y, M1); px(15, y, M2)
    for y in range(8, 27):
        for x in range(2, 24):
            r = ((x-12)/10)**2+((y-17)/9)**2
            if r < 1: px(x, y, M1 if r > .82 else 7 if x > 5 or y > 18 else M2)
    for x in range(21, 31):
        for y in range(13, 17): px(x, y, M1 if y in (13,16) else 7)
    for y in range(8, 20): px(29, y, M1); px(30, y, M2)
    for x in range(4, 22): px(x, 29, M1); px(x, 28, M2)
def mine(px):
    for y in range(40):
        for x in range(32):
            hw = 15.5*math.sqrt(max(0, 1-((y-40)/40)**2))
            if abs(x-15.5) < hw: px(x, y, M1 if (x*7+y*5)%13 < 2 or x > 27 else M2 if x < 8 and (x+y)%5 == 0 else BG)
            if 9 <= x < 23 and y > 15: px(x, y, M2 if x in (10,21) or y in (17,) else M1)
def flower(px):
    for x, y in [(2,3),(5,9),(1,12)]:
        for dx, dy in [(0,0),(1,0),(0,1),(1,1)]: px(x+dx, y+dy, M2)
        px(x, y+2, M1)
def leaf(px):                                         # a sprig of gum leaves for Skip to eat
    for y, row in enumerate("........ ....KKK. ...KLLK. ..KLLGK. ..KLGK.. .KLGGK.. .KLGK... ..KGKKKK .KKKLLLK KLKLLGK. KGKLGK.. KGKKK... .KK..... ..K.....".split()):
        for x, c in enumerate(row):
            if c != ".": px(x, y+1, {"K": M1, "L": M2, "G": LEAF}[c])
S = {k: stamp(*v) for k, v in dict(gum=(3,3,gum), bush=(1,1,bush), hedge=(1,1,hedge), foot_=(1,1,hedge_foot), rock=(1,1,rock), log=(2,1,log), bridge=(1,3,bridge),
     foot=(2,1,foot), well=(3,2,well), hut=(6,4,hut), chopper=(4,2,chopper), mine=(4,3,mine), flower=(1,1,flower), leaf=(1,1,leaf)).items()}
def place(name, x, y, c=None):
    a = S[name]; h, v = a.shape; r = P[y*16:y*16+h, x*8:x*8+v]; r[a >= 0] = a[a >= 0]
    th, tw = h//16, v//8
    if c is not None: cls[y:y+th, x:x+tw] = c
    used[y:y+th, x:x+tw] = True
def clear(x, y, tw=1, th=1, kind=GRASS): return 0 <= x and x+tw <= TW and 0 <= y and y+th <= TH and not used[y:y+th, x:x+tw].any() and (cls[y:y+th, x:x+tw] == kind).all()
for x, y, l in BRIDGES:
    for i in range(l): place("bridge", x+i, y, FREE)
    cls[y+2, x:x+l] = np.where(np.array([(G[y+2:y+4, x+i:x+i+2] == 2).any() for i in range(l)]), WET, cls[y+2, x:x+l])
    cls[y+2, x:x+l] = FREE
for x, y, l in FOOT:
    for i in range(l): place("foot", x, y+i, FREE)
place("hut", *STATION, TALL); cls[STATION[1]+3, STATION[0]+2:STATION[0]+4] = TALL
for v, th in (("well1",0),("well2",0)): place("well", VICTIMS[v][0]-1, VICTIMS[v][1]-1, TALL)
place("chopper", VICTIMS["jerry"][0]-3, VICTIMS["jerry"][1]-3, TALL); place("mine", VICTIMS["mine"][0]-1, VICTIMS["mine"][1]-2, TALL)
def hedge_at(x, y):
    if 0 <= x < TW and 0 <= y < TH and not used[y,x]: walls.add((x, y))
walls = set()
for mx, my, cw, ch, sd in MAZES:                                    # wall one tile, corridor three
    r = random.Random(sd); seen = {(0,0)}; st = [(0,0)]; open_ = set()
    while st:
        c = st[-1]; nb = [(c[0]+a, c[1]+b) for a, b in ((1,0),(-1,0),(0,1),(0,-1)) if 0 <= c[0]+a < cw and 0 <= c[1]+b < ch and (c[0]+a, c[1]+b) not in seen]
        if nb: k = r.choice(nb); open_.add(frozenset((c,k))); seen.add(k); st.append(k)
        else: st.pop()
    for _ in range(2): a = r.randrange(cw-1); b = r.randrange(ch); open_.add(frozenset(((a,b),(a+1,b))))
    for y in range(ch*4+1):
        for x in range(cw*4+1):
            if x%4 and y%4: continue
            cx, cy = x//4, y//4
            if x%4 == 0 and y%4 and 0 < cx < cw and frozenset(((cx-1,cy),(cx,cy))) in open_: continue
            if y%4 == 0 and x%4 and 0 < cy < ch and frozenset(((cx,cy-1),(cx,cy))) in open_: continue
            if min(seg(mx+x+.5, my+y+.5, p) for p in PATHS) < 1.6: continue
            if any(abs(mx+x-vx) < 2 and abs(my+y-vy) < 2 for vx, vy in VICTIMS.values()): continue
            hedge_at(mx+x, my+y)
for y in range(TH):
    for x in range(TW):
        if x < 10 or x >= TW-11 or y < 6 or y >= TH-7: hedge_at(x, y)
for x, y in walls: place("foot_" if (x, y+1) not in walls and y+1 < TH else "hedge", x, y, TALL)
keep = [DOOR]+list(VICTIMS.values())
near = lambda x, y, r: any(abs(x-a) < r and abs(y-b) < r for a, b in keep)
for _ in range(1500):
    x, y = rnd.randrange(10, TW-13), rnd.randrange(6, TH-9)
    if clear(x, y, 3, 3) and not near(x+1, y+1, 4): place("gum", x, y); cls[y+1:y+3, x:x+3] = TALL; cls[y, x+1] = TALL
    if _ > 230: break
for name, kind, count, c in (("bush",GRASS,150,LOW),("rock",GRASS,80,LOW),("rock",FREE,45,LOW),("log",FREE,26,LOG),("log",GRASS,14,LOG),("flower",GRASS,260,GRASS)):
    k = 0
    for _ in range(6000):
        x, y = rnd.randrange(10, TW-12), rnd.randrange(6, TH-7); tw = 2 if name == "log" else 1
        if clear(x, y, tw, 1, kind) and not near(x, y, 3): place(name, x, y, c); k += 1
        if k == count: break
# ---- can it be played? the ranger must be able to walk to everybody
def reach(ok):
    d = {DOOR: 0}; q = deque([DOOR])
    while q:
        x, y = q.popleft()
        for a, b in ((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
            if (a,b) not in d and ok(a,b): d[a,b] = d[x,y]+1; q.append((a,b))
    return d
walk = lambda x, y: cls[y,x] in (FREE, GRASS, LOG)
for name, (vx, vy) in VICTIMS.items():
    if name in ("well1","well2"): VICTIMS[name] = (vx, vy)
goal = {n: (vx, vy+1) if n.startswith("well") or n == "mine" else (vx, vy) for n, (vx, vy) in VICTIMS.items()}
d = reach(walk)
for n, p in goal.items():
    print(f"  {n:7} {p} ranger walk: {d.get(p, 'BLOCKED')} tiles")
    if p not in d: sys.exit("the ranger cannot reach "+n)
# ---- gum leaves, a trail along every way the ranger can take, and some to go looking for
leaves = []
def put_leaf(x, y):
    if clear(x, y, 1, 1, FREE) and (G[y:y+2, x:x+2] == 0).all() and not any(abs(x-a) < 2 and abs(y-b) < 2 for a, b in keep+leaves): place("leaf", x, y); leaves.append((x, y))
for p in goal.values():
    while p in d and d[p]:
        if d[p] % 2 == 0: put_leaf(*p)
        p = min(((p[0]+a, p[1]+b) for a, b in ((1,0),(-1,0),(0,1),(0,-1))), key=lambda q: d.get(q, 999))
k = len(leaves)
for _ in range(4000):
    if len(leaves) < k+50: put_leaf(rnd.randrange(10, TW-12), rnd.randrange(6, TH-7))
print(f"  {k} leaves on the way, {len(leaves)-k} more")
# ---- where the joey of each mission sits: a detour from the ways of that mission, with dry land around
def trail(p):
    out = [p]
    while d.get(p): p = min(((p[0]+a, p[1]+b) for a, b in ((1,0),(-1,0),(0,1),(0,-1))), key=lambda q: d.get(q, 999)); out.append(p)
    return out
joeys, before = [], []
for p in goal.values():
    route = set(trail(p) + before); before = trail(p); off = {q: 0 for q in route}; q_ = deque(route)
    while q_:
        x, y = q_.popleft()
        for q in ((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
            if q not in off and 0 <= q[0] < TW and 0 <= q[1] < TH and walk(*q): off[q] = off[x,y]+1; q_.append(q)
    spots = [q for q, n in off.items() if 9 <= n <= 18 and cls[q[1],q[0]] == GRASS and not (cls[q[1]-2:q[1]+3, q[0]-2:q[0]+3] == WET).any() and all(math.hypot(q[0]-a, q[1]-b) > 9 for a, b in joeys) and sum(walk(q[0]+a, q[1]+b) for a in (-1,0,1) for b in (-1,0,1)) > 6]
    joeys.append(rnd.choice(sorted(spots)))
print("  joeys", joeys)
# ---- the mine: a maze under the ground, drawn below the world and kept apart from it. Its edge is so wide that the
#      light never reaches past it. Saving with the KERNAL spoils $FD30-$FD4F, so the map has a row less and ends before.
CAVE_AT, CELLS, EDGE = (40, 14), (9, 6), 4
CAVE_W, CAVE_H = CELLS[0]*4+1+2*EDGE, CELLS[1]*4+1+2*EDGE-1
r = random.Random(5); door = (4, 0); st = [door]; seen = {door}; open_ = set()
while st:
    c = st[-1]; nb = [(c[0]+a, c[1]+b) for a, b in ((1,0),(-1,0),(0,1),(0,-1)) if 0 <= c[0]+a < CELLS[0] and 0 <= c[1]+b < CELLS[1] and (c[0]+a, c[1]+b) not in seen]
    if nb: k = r.choice(nb); open_.add(frozenset((c,k))); seen.add(k); st.append(k)
    else: st.pop()
for _ in range(4): a = r.randrange(CELLS[0]-1); b = r.randrange(CELLS[1]); open_.add(frozenset(((a,b),(a+1,b))))
for _ in range(3): a = r.randrange(CELLS[0]); b = r.randrange(CELLS[1]-1); open_.add(frozenset(((a,b),(a,b+1))))
far = {door: 0}; q = deque([door])
while q:
    c = q.popleft()
    for o in open_:
        if c in o:
            k = next(iter(o-{c}))
            if k not in far: far[k] = far[c]+1; q.append(k)
end = max(far, key=far.get); print(f"  mine: {CAVE_W}x{CAVE_H} tiles, {far[end]*4} tiles to the end")
cave = np.full((CAVE_H, TW), TALL)
for y in range(CELLS[1]*4+1):
    for x in range(CELLS[0]*4+1):
        cx, cy = x//4, y//4
        if x%4 and y%4 or y%4 and 0 < cx < CELLS[0] and frozenset(((cx-1,cy),(cx,cy))) in open_ or x%4 and 0 < cy < CELLS[1] and frozenset(((cx,cy-1),(cx,cy))) in open_: cave[EDGE+y, EDGE+x] = FREE
spot = lambda c: (EDGE+c[0]*4+2, EDGE+c[1]*4+2)
CAVE_DOOR, CAVE_END = (spot(door)[0], EDGE+1), spot(end)
Q = np.full((CAVE_H*16, W_), BG); solid = np.kron(cave == TALL, np.ones((16, 8), bool)); yy, xx = np.mgrid[0:CAVE_H*16, 0:W_]; ly, lx = yy%16, xx%8
for x, y in [(1,3),(5,11)]: Q[((lx==x)|(lx==x+1)) & (ly==y)] = M1
Q[solid] = M1
for x, y, l in [(2,4,2),(5,9,1),(1,13,1)]: Q[solid & (ly==y) & (lx>=x) & (lx<x+l)] = BG
face = solid & ~np.vstack([solid[12:], np.ones((12, W_), bool)])                      # what one sees of a wall from the front
Q[face] = BG
Q[face & ((ly == 4) | (ly == 10) | (ly == 15) | (ly > 4) & (ly < 10) & (lx == 3) | (ly > 10) & (lx == 7))] = M1
Q[face & ((ly == 5) & (lx != 3) | (ly == 11) & (lx < 7))] = M2
side = solid & ~face
Q[side & ~np.hstack([solid[:,1:], solid[:,-1:]])] = BG; Q[side & ~np.hstack([solid[:,:1], solid[:,:-1]])] = BG; Q[side & ~np.vstack([solid[:1], solid[:-1]])] = M2
gx, gy = CAVE_DOOR; Q[(gy-1)*16:gy*16, gx*8:gx*8+16] = M2; Q[(gy-1)*16:gy*16, gx*8:gx*8+16][:, [0, 15]] = M1; Q[(gy-1)*16+3:gy*16:4, gx*8:gx*8+16] = M1       # steps in the daylight
far = {CAVE_END: 0}; q = deque([CAVE_END])                             # leaves down here as well: a trail to the end, and some off it
while q:
    x, y = q.popleft()
    for a in ((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
        if a not in far and cave[a[1], a[0]] == FREE: far[a] = far[x,y]+1; q.append(a)
p = CAVE_DOOR; spots = []
while far[p]:
    p = min(((p[0]+a, p[1]+b) for a, b in ((1,0),(-1,0),(0,1),(0,-1))), key=lambda c: far.get(c, 999))
    if far[p] % 4 == 2: spots.append(p)
for _ in range(400):
    c = r.choice(sorted(far))
    if len(spots) < 38 and all(abs(c[0]-a) + abs(c[1]-b) > 3 for a, b in spots+[CAVE_DOOR, CAVE_END]): spots.append(c)
a = S["leaf"]
for x, y in spots: Q[y*16:y*16+16, x*8:x*8+8][a >= 0] = a[a >= 0]
print(f"  {len(spots)} leaves in the mine")
P = np.vstack([P, Q]); H_ += CAVE_H*16; land = np.vstack([cls, cave])
under = np.zeros((TH, TW), int); under[:] = TALL; under[CAVE_AT[1]:CAVE_AT[1]+CAVE_H, CAVE_AT[0]:CAVE_AT[0]+CAVE_W] = cave[:, :CAVE_W]
np.save(f"{BUILD}/cave.npy", under)
# ---- cut into characters
for r in range(H_//8):
    for c in range(W_//4):
        cell = P[r*8:r*8+8, c*4:c*4+4]; o = cell[~np.isin(cell, (BG, M1, M2))]
        if len(o): k = np.bincount(o).argmax(); cell[~np.isin(cell, (BG, M1, M2, k))] = M1 if k != LEAF else M1
code = np.select([P == BG, P == M1, P == M2], [0,1,2], 3).astype(np.uint8)
cells = code.reshape(H_//8, 8, W_//4, 4).transpose(0,2,1,3).reshape(-1, 32)
colp = np.where(code == 3, P, 0).reshape(H_//8, 8, W_//4, 4).transpose(0,2,1,3).reshape(-1, 32).max(1)
uni, inv, cnt = np.unique(np.hstack([cells, colp[:,None]]), axis=0, return_inverse=True, return_counts=True); inv = inv.ravel()
cnt[np.unique(inv[TH*2*TW*2:])] += 5000                               # the mine keeps its own
for x, y in leaves[:1]: cnt[np.unique(inv.reshape(-1, W_//4)[y*2:y*2+2, x*2:x*2+2])] += 5000
print(f"  {len(uni)} different characters before merging")
LIMIT = 254-FONT                                                    # the last two are the edge of the light at night
alive = list(range(len(uni))); to = np.arange(len(uni)); cn = cnt.astype(float)
lum = np.array([25, 0, 85, 55])
A = uni[:,:32]; blur = lum[A].reshape(-1,8,4).astype(float)
D = np.abs(lum[A][:,None,:]-lum[A][None,:,:]).sum(2).astype(float)+(A[:,None,:] != A[None,:,:]).sum(2)*8
D[(uni[:,32][:,None] != uni[:,32][None,:]) & (uni[:,32][:,None] > 0) & (uni[:,32][None,:] > 0)] = 1e9
D[(uni[:,32][:,None] > 0) != (uni[:,32][None,:] > 0)] *= 2.5
np.fill_diagonal(D, 1e9); live = np.ones(len(uni), bool)
while live.sum() > LIMIT:                                            # drop the character whose loss shows least
    cost = D*np.sqrt(cn)[:,None]; cost[~live] = 1e18; cost[:,~live] = 1e18
    a, b = np.unravel_index(cost.argmin(), cost.shape); live[a] = False; to[a] = b; cn[b] += cn[a]
def root(i):
    while to[i] != i: i = to[i]
    return i
ids = {k: FONT+n for n, k in enumerate(np.where(live)[0])}
ch = np.array([ids[root(i)] for i in range(len(uni))])[inv].reshape(H_//8, W_//4)
charset = np.zeros((256, 8), np.uint8); color = np.ones(256, np.uint8)
for k, i in ids.items():
    b = A[k].reshape(8,4); charset[i] = b[:,0]*64+b[:,1]*16+b[:,2]*4+b[:,3]; color[i] = 8+(uni[k,32] or LEAF)
charset[254] = [0x51, 0x55, 0x15, 0x55]*2; charset[255] = [0x11, 0x44]*4; color[[39, 254, 255]] = 8+LEAF
quad = np.stack([ch[0::2,0::2], ch[0::2,1::2], ch[1::2,0::2], ch[1::2,1::2], land], 2).reshape(-1, 5)
tiles, mp = np.unique(quad, axis=0, return_inverse=True); mp = mp.ravel()
LEAF_TILE = mp[leaves[0][1]*TW+leaves[0][0]]; assert (mp == LEAF_TILE).sum() == len(leaves)+len(spots)
plain = np.bincount(mp[:TH*TW][(cls == FREE).ravel()]).argmax(); tiles = np.vstack([tiles, tiles[plain]])      # what is left when it is eaten
print(f"  {len(tiles)} tiles"); assert len(tiles) <= 256
wat = np.where((cls == WET) & np.array([[(G[y:y+2, x:x+2] == 2).all() and (y == 0 or (G[y-1, x:x+2] == 2).all()) for x in range(TW)] for y in range(TH)]) & ~np.isin(cls, (FREE,)))
wch = sorted({int(v) for t in {mp[y*TW+x] for y, x in zip(*wat)} for v in tiles[t][:4]})
def w8(n, a): open(f"{ASSETS}/{n}", "wb").write(np.asarray(a, np.uint8).tobytes())
w8("charset-bush.bin", charset); w8("charset-bush-colors.bin", color); w8("map.bin", mp[:TH*TW]); w8("map-mine.bin", mp[TH*TW:].reshape(CAVE_H, TW)[:, :CAVE_W])
w8("tiles.bin", np.vstack([tiles[:,k] if len(tiles) == 256 else np.pad(tiles[:,k], (0,256-len(tiles))) for k in range(4)])); w8("tile-natures.bin", np.pad(1 << tiles[:,4], (0,256-len(tiles))))
with open(f"{ASSETS}/world.asm", "w") as f:
    f.write("#importonce\n// Places in the world, in pixels, and the characters with moving water\n// Written by tools/gfx_world.py\n")
    f.write(f".const DOOR_X = {DOOR[0]*16+8}\n.const DOOR_Y = {DOOR[1]*16+14}\n.var waterChars = List().add({','.join(map(str, wch[:8]))})\n")
    for n_, (x, y) in goal.items(): f.write(f".const {n_.upper()}_X = {x*16+8}\n.const {n_.upper()}_Y = {y*16+(4 if n_.startswith('well') else 14)}\n")
    f.write(f"// Where the joey of each mission is, in tiles\n.var joeyX = List().add({', '.join(str(x) for x, y in joeys)})\n.var joeyY = List().add({', '.join(str(y) for x, y in joeys)})\n")
    open_ = np.isin(cls, (FREE, GRASS)); free = lambda x, y: open_[y-1:y+2, x-11:x+12].sum() + 9*open_[y, x-11:x+12].all() + 99*open_[y-1:y+2, x-3:x+4].all() - 99*(cls[y-4:y+5, x-12:x+13] == WET).any()
    rx, ry = max(((x, y) for x in range(22, TW-24) for y in range(9, TH-10)), key=lambda c: (free(*c), c))
    f.write(f"// An open field for the rodeo\n.const RODEO_X = {rx*16+8}\n.const RODEO_Y = {ry*16+10}\n"); print("  rodeo at", rx, ry)
    f.write(f"// Numbers of the tile with gum leaves and of the one that is left when they are eaten\n.const LEAF_TILE = {LEAF_TILE}\n.const EATEN_TILE = {len(tiles)-1}\n.const TILE_COUNT = {len(tiles)}\n")
    f.write(f"// The mine: where its part of the map goes, in tiles, its size, its way out and who waits at its end\n.const CAVE_X = {CAVE_AT[0]}\n.const CAVE_Y = {CAVE_AT[1]}\n.const CAVE_COLUMNS = {CAVE_W}\n.const CAVE_ROWS = {CAVE_H}\n")
    for n_, (x, y) in (("CAVE_DOOR", CAVE_DOOR), ("CAVE_END", CAVE_END)): f.write(f".const {n_}_X = {(CAVE_AT[0]+x)*16+8}\n.const {n_}_Y = {(CAVE_AT[1]+y)*16+14}\n")
np.save(f"{BUILD}/cls.npy", cls)
# Where is anything not green? Up to four stretches of columns per tile row; all else needs no color work.
odd = (color[ch] != 8+LEAF); odd = odd[0::2] | odd[1::2]; fr = np.full((4, TH), 255); to_ = np.zeros((4, TH), int); most = 0
for r in range(TH):
    c = np.where(odd[r])[0]; runs = []
    for x in c:
        if runs and x-runs[-1][1] <= 4: runs[-1][1] = x
        else: runs.append([x, x])
    most = max(most, len(runs))
    while len(runs) > 4:
        k = min(range(len(runs)-1), key=lambda k: runs[k+1][0]-runs[k][1]); runs[k][1] = runs.pop(k+1)[1]
    for k, (a, b) in enumerate(runs): fr[k, r], to_[k, r] = a, b
print(f"  color stretches: at most {most} in a row, {(to_-fr+1).clip(0).sum()/odd.size:.0%} of the map")
w8("map-color-runs.bin", np.vstack([fr, to_]))
rgb = np.array(PAL, np.uint8); back = np.zeros((H_, W_), int)
for r in range(H_//8):
    for c in range(W_//4):
        i = ch[r,c]; bits = np.unpackbits(charset[i][:,None], axis=1); v = bits[:,0::2]*2+bits[:,1::2]
        back[r*8:r*8+8, c*4:c*4+4] = np.array([BG, M1, M2, color[i] & 7])[v]
Image.fromarray(np.repeat(rgb[back[:TH*16]], 2, 1)).save(f"{RESOURCES}/map.png")
lit = np.array(PAL, np.uint8); lit[13] = PAL[8]                       # by lantern
Image.fromarray(np.repeat(lit[back[TH*16:, :CAVE_W*8]], 2, 1)).save(f"{RESOURCES}/map-mine.png")
sheet = np.zeros((16*9-1, 32*9-1), int)
for i in range(256):
    bits = np.unpackbits(charset[i][:,None], axis=1); v = bits[:,0::2]*2+bits[:,1::2]
    sheet[i//32*18:i//32*18+8, i%32*9:i%32*9+8] = np.repeat(np.array([BG, M1, M2, color[i] & 7])[v], 2, 1)
sheet = sheet[:8*18-10]
Image.fromarray(np.kron(rgb[sheet], np.ones((3, 3, 1), np.uint8))).save(f"{RESOURCES}/charset.png")
