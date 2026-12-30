"""Concept screens. The playfield is 160x176 multicolor pixels and every 4x8 cell is
forced to the C64 rule: three screen colors plus one of colors 0-7 per character."""
import numpy as np, math
from PIL import Image
from sprites import *
from sheet import text, save, put, glyph
rng = np.random.default_rng
W, H = 160, 176
WAT, GRS = 6, 5

class Scene:
    def __init__(s, bg=8, mc1=9, mc2=13, leaf=5, water=6, border=0):
        s.bg, s.m1, s.m2, s.leaf, s.water, s.border = bg, mc1, mc2, leaf, water, border
        s.P = np.full((H, W), bg); s.objs = []; s.spr = []; s.dark = None
    # ---- terrain: corner grid of 2x2-character tiles, like a real tile map
    def terrain(s, grass, water):
        yy, xx = np.mgrid[0:H, 0:W]
        n = (np.sin(xx*2*np.pi/8+.6)*.10 + np.sin(yy*2*np.pi/16+xx*2*np.pi/8)*.09 + np.sin(yy*4*np.pi/16+1)*.07)
        def field(fn):
            c = np.array([[float(fn(x, y)) for x in range(21)] for y in range(12)])
            tx, ty, fx, fy = xx//8, yy//16, (xx%8+.5)/8, (yy%16+.5)/16
            return (c[ty,tx]*(1-fx)*(1-fy)+c[ty,tx+1]*fx*(1-fy)+c[ty+1,tx]*(1-fx)*fy+c[ty+1,tx+1]*fx*fy)+n
        w = field(water) > .5
        g = (field(grass) > .5) & ~w
        P = s.P; ty, tx = yy%32, xx%16
        P[(ty*7+tx*11)%97 == 0] = s.m1                                     # pebbles in the dirt
        for (x,y) in [(3,5),(11,20),(6,27)]: P[((tx==x)|(tx==x+1))&(ty==y)] = s.m1
        P[g] = s.leaf
        up = lambda m,k: np.vstack([np.repeat(m[:1],k,0), m[:-k]]); dn = lambda m,k: np.vstack([m[k:], np.repeat(m[-1:],k,0)])
        for (x,y) in [(2,3),(9,9),(13,15),(5,18),(11,25),(1,28)]:          # tufts
            for dx,dy,c in [(0,0,s.m2),(1,-1,s.m2),(-1,-1,s.m2),(0,1,s.m1),(1,1,s.m1)]:
                P[g & (tx==(x+dx)%16) & (ty==(y+dy)%32)] = c
        e = g & ~dn(g,2) & ~dn(w,2); P[e] = s.m1                           # grass overhang shadow
        P[g & ~up(g,1) & ~up(w,1) & (xx%2==0)] = s.m2
        P[w] = s.water
        for (x,y,l) in [(2,4,4),(10,12,3),(5,21,4),(12,28,3)]: P[w & up(w,5) & (ty==y) & (tx>=x) & (tx<x+l)] = s.m2
        P[w & ~up(w,4)] = s.m1                                             # bank
        P[w & up(w,4) & ~up(w,5)] = s.m2
        P[w & ~dn(w,1)] = s.m2
        s.w, s.g = w, g
    def px(s, x, y, c):
        if 0 <= x < W and 0 <= y < H: s.P[y, x] = c
    def add(s, cy, fn): s.objs.append((cy, fn))
    # ---- objects, placed on character positions
    def clump(s, cx, cy, rx, ry, seed=0):
        """A lump of leaves lit from the top left."""
        for y in range(int(cy-ry)-1, int(cy+ry)+2):
            for x in range(int(cx-rx)-1, int(cx+rx)+2):
                dx, dy = (x+.5-cx)/rx, (y+.5-cy)/ry
                r = dx*dx+dy*dy + .13*math.sin(x*2.1+seed)+.13*math.sin(y*1.25+seed*2)
                if r > 1: continue
                l = -dx*.55-dy*.85 + .28*math.sin(x*1.9+y*1.1+seed)+.2*math.sin(y*1.7-x*.8)
                s.px(x, y, s.m1 if (r > .80 and l < .35) or l < -.52 else s.m2 if l > .52 else s.leaf)
    def shadow(s, cx, cy, rx, ry):
        for y in range(int(cy-ry), int(cy+ry)+1):
            for x in range(int(cx-rx), int(cx+rx)+1):
                if ((x+.5-cx)/rx)**2+((y+.5-cy)/ry)**2 < 1 and (x+y)%2: s.px(x, y, s.m1)
    def gum(s, c, r, v=0):
        """Gum tree: 6x7 characters, pale trunk, foot at row r."""
        x, b = c*4+12, r*8+8
        def f():
            s.shadow(x+3, b-2, 9, 4)
            for y in range(b-30, b):
                k = x+round(math.sin(y*.16+v)*1.2)
                for i,cc in enumerate((s.m2, s.m2, s.m1)): s.px(k-1+i, y, cc)
                if y > b-3: s.px(k-2, y, s.m1); s.px(k+2, y, s.m1)
            for i in range(8): s.px(x-1-i//1, b-20-i, s.m2); s.px(x+1+i, b-18-i, s.m1); s.px(x+1+i, b-19-i, s.m2)
            for dx,dy,rx,ry in [(5,-27,6,8),(-6,-29,6,8),(0,-40,8,10),(-3,-31,4,5)] if v%2 == 0 else [(-6,-26,5.5,7),(6,-31,6,9),(-1,-39,8,11)]:
                s.clump(x+dx, b+dy, rx, ry, v)
        s.add(b, f)
    def bush(s, c, r, v=0):
        def f(): s.shadow(c*4+5, r*8+14, 6, 3); s.clump(c*4+4, r*8+8, 4.6, 7.5, v)
        s.add(r*8+15, f)
    def rock(s, c, r):
        def f():
            s.shadow(c*4+5, r*8+14, 6, 3)
            for y in range(14):
                hw = 4.6*math.sqrt(max(0, 1-((y-9)/9.5)**2))
                for x in range(-5, 6):
                    if abs(x+.5) < hw: s.px(c*4+4+x, r*8+y+1, s.m2 if x+y*.35 < -1.2 and y<8 else s.m1 if x > 1.4-y*.05 or y > 11 else 2)
        s.add(r*8+15, f)
    def log(s, c, r, n=4):
        def f():
            for x in range(n*4):
                for y in range(8):
                    e = x < 3
                    s.px(c*4+x, r*8+y, (s.m1 if y in (0,7) or (x==1 and 2<y<5) else s.m2) if e else s.m2 if y == 1 else s.m1 if y in (4,6,7) or (x*3+y)%11==0 else s.bg)
            for y in range(5): s.px(c*4+n*3, r*8-y, s.m1); s.px(c*4+n*3+1, r*8-y, s.m2)
        s.add(r*8+7, f)
    def bridge(s, c, r, n, vert=False, rows=3):
        def f():
            for x in range(n*4):
                for y in range(rows*8):
                    a = y if vert else x
                    e, m = (x, n*4-1) if vert else (y, rows*8-1)
                    p = a % (4 if not vert else 6)
                    cc = s.m1 if p == 0 else s.m2 if p == 1 and (x+y)%3 else s.bg
                    if vert: cc = s.m1 if e in (1,m-1) else s.m2 if e in (0,m) else cc
                    else: cc = s.m2 if e in (0,1,m-4,m-5) else s.m1 if e in (2,3,m-3,m-2,m-1,m) else cc
                    s.px(c*4+x, r*8+y, cc)
        s.add(-1, f)
    def well(s, c, r):
        x, y0 = c*4+12, r*8+8
        def f():
            s.shadow(x+3, y0+15, 14, 6)
            for y in range(-10, 22):
                for i in range(-12, 12):
                    a = (i+.5)/11.6; top = (y/9.5)**2+a*a; e = 9.5*math.sqrt(max(0, 1-a*a))
                    if abs(a) >= 1: continue
                    if (y/6.6)**2+((i+.5)/8.6)**2 < 1: s.px(x+i, y0+y, 0)
                    elif top < 1: s.px(x+i, y0+y, s.m1 if (i*2+y)%9 == 0 else s.m2)
                    elif 0 < y < 11+e:
                        d = int(y-e); s.px(x+i, y0+y, s.m1 if d%5 == 0 or (i+d//5*3)%6 == 0 or i > 8 else s.m2 if i < -4 else s.bg)
        s.add(y0+12, f)
    def hut(s, c, r):
        def f():
            x0, y0 = c*4, r*8
            for y in range(56):
                for x in range(48):
                    X, Y = x0+x, y0+y
                    if y < 26:
                        if abs(x-23.5) < 14+y*.42: s.px(X, Y, s.m1 if y > 23 or x%4 == 3 and y > 2 else s.m2 if y < 2 else 2)
                    elif 4 <= x < 44 and y < 52:
                        cc = s.m1 if (y-26)%5 == 4 or x in (4,43) else s.m2
                        if 20 <= x < 28 and y > 31: cc = s.m1 if x in (20,27) or y == 32 else 0
                        if (8 <= x < 16 or 32 <= x < 40) and 32 < y < 43: cc = s.m1 if x in (8,15,32,39,12,36) or y in (33,42) else 7
                        s.px(X, Y, cc)
                    elif 1 <= x < 47 and y >= 52: s.px(X, Y, s.m1 if x%6 == 0 or y > 54 else s.bg)
        s.add(r*8+55, f)
    def sign(s, c, r, t):
        def f():
            for y in range(12): s.px(c*4+len(t)*2-1, r*8+8+y, s.m1); s.px(c*4+len(t)*2, r*8+8+y, s.m1)
            s.hires.append((c*8, r*8, t))
        s.add(r*8+15, f)
    hires = None
    def fence(s, c, r, n):
        def f():
            for i in range(n*4):
                for y in (2,3,9): s.px(c*4+i, r*8+y, s.m2 if y == 2 else s.m1)
                if i%8 in (1,2):
                    for y in range(15): s.px(c*4+i, r*8+y, s.m2 if i%8 == 1 else s.m1)
        s.add(r*8+14, f)
    # ---- sprites, in screen pixels
    def sp(s, f, x, y, flip=False, lift=None): s.spr.append((f, x, y, flip, lift))
    def light(s, circles): s.dark = circles
    def render(s, hud=None, path=None, sc=3):
        s.hires = []
        for _, f in sorted(s.objs, key=lambda o: o[0]): f()
        P = s.P; dark = np.zeros((22, 40), bool); chars = set()
        for r in range(22):
            for c in range(40):
                cell = P[r*8:r*8+8, c*4:c*4+4]
                own = cell[(cell != s.bg) & (cell != s.m1) & (cell != s.m2)]
                k = np.bincount(own).argmax() if len(own) else 0
                bad = (cell != s.bg) & (cell != s.m1) & (cell != s.m2) & (cell != k)
                cell[bad] = s.m1
                if s.dark is not None:
                    d = min(math.hypot(c*8+4-x, r*8+4-y)/R for x,y,R in s.dark)
                    yy, xx = np.mgrid[0:8, 0:4]
                    if d > 1.22: cell[:] = 0; dark[r,c] = True
                    elif d > .98:
                        q = (xx+yy)%2 == 0 if d < 1.1 else ~((xx%2 == 0) & (yy%2 == 0))
                        cell[(cell != s.bg) & (cell != s.m1) & (cell != s.m2)] = s.m1; cell[q] = 0
                chars.add(np.select([cell == s.bg, cell == s.m1, cell == s.m2], [0,1,2], 3).astype(np.uint8).tobytes())
        a = np.full((200, 320), 0); a[:H] = np.repeat(P, 2, 1)
        for x, y, t in s.hires: a[y:y+8, x:x+len(t)*8] = 9; text(a, x, y, t, 1)
        lines = np.zeros(200, int)
        for f, x, y, fl, lift in sorted(s.spr, key=lambda q: q[2]+(q[4] or 0)):
            if lift is not None:
                for j in range(6):
                    for i in range(20):
                        if ((i-9.5)/9.5)**2+((j-2.5)/2.6)**2 < 1 and (i+j)%2 == 0 and 0 <= y+19+lift+j < H: a[y+19+lift+j, x+2+i] = 0
            v = a[:H]; put(v, f, x, y, fl); two = (f == 0).any() and (f > 0).any() and f.shape[1] <= 48 and (f >= 0).sum() > 60; lines[max(0,y):y+21] += math.ceil(f.shape[1]/24)*(2 if two else 1)
        s.chars, s.peak = len(chars), lines.max()
        if hud: hud(a)
        full = np.full((236, 368), s.border); full[18:218, 24:344] = a
        if path: save(full, path, sc); print(f"{path}: {s.chars} different characters, {s.peak} sprites on the busiest line")
        return full

# ---- bubbles and arrows are sprites too
def bubble(t, tail=6):
    """White hi-res sprites. HELP! has a second black layer for its letters. Long speech happens
    while play is paused: its letters are holes over characters set to black, so one layer does."""
    w = math.ceil((len(t)*8+8)/24)*24; b = np.full((21, w), -1)
    b[1:14, 1:w-1] = 1; b[0, 3:w-3] = 1; b[14, 3:w-3] = 1; b[2:13, 0] = 1; b[2:13, w-1] = 1
    for k in range(6): b[15+k, tail+k//2:tail+max(k//2+1, 7-k)] = 1
    text(b, (w-len(t)*8)//2, 4, t, 0); return b
def eyes():
    b = np.full((21,24),-1); b[8:11,5:8]=7; b[8:11,12:15]=7; b[9:11,6]=2; b[9:11,13]=2; return b
def arrow(c=7, up=False):
    b = np.full((21, 24), -1)
    for y in range(17):
        n = 8-abs(y-8)
        for x in range(24):
            if 12 <= x <= 13+n: b[y, x] = c
            if x < 12 and 5 <= y <= 11: b[y, x] = c
    m = grow(b >= 0) & (b < 0); b[m] = 0
    return b
def hud(res, lives, score, msg, bar, mode=5):
    def f(a):
        a[176:200] = 0; a[177] = 8; a[178] = 7
        text(a, 8, 181, f"SAVED {res:02d}", 7); text(a, 104, 181, f"SCORE {score:05d}", 1)
        for i in range(3):
            c = 2 if i < lives else 11; x = 248+i*20
            h = ["0110001100","1111011110","1111111111","1111111111","0111111110","0011111100","0001111000","0000110000"]
            for j,row in enumerate(h):
                for k,ch in enumerate(row):
                    if ch == "1": a[180+j, x+k] = c
        text(a, 8, 191, msg, 3)
        a[191:198, 232:312] = 11; a[192:197, 233:233+int(78*bar)] = mode
    return f
