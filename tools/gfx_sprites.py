"""Draws every sprite of the game and writes them as C64 sprite data.

Skip is two sprites: a multicolor body under a hi-res black outline. Everybody else is one
multicolor sprite. Shared sprite colors: black and tan. Frames that face left are mirrored
by the game when it starts, so only one side is stored.
"""
import numpy as np, sys, os
from shapes import *
import shapes
from PIL import Image
from asm import write_sprites, RESOURCES
TAN = 10

def quant(shapes_, own, ring_=True):
    """Multicolor sprite with its own black outline, on the 12-pixel grid."""
    b = np.full((21, 12), -1); cov = np.zeros((21, 12))
    for s in shapes_:
        m = mask(s[1]).reshape(21, 12, 2).mean(2); hit = m > .45
        if len(s) > 2:
            ring = grow(hit) & ~hit & (b >= 0); b[ring] = 0
        b[hit] = own if s[0] == OWN else s[0]
    if not ring_: return b
    edge = grow(b >= 0) & (b < 0); b[edge] = 0
    return b
def pack(b, own):
    r = []
    for row in b:
        bits = "".join({-1:"00", 0:"01", own:"10", TAN:"11"}.get(int(c), "10") for c in row)
        r += [int(bits[i:i+8], 2) for i in (0, 8, 16)]
    return bytes(r) + b"\0"
def pack_hi(m):
    return bytes(int("".join("1" if v else "0" for v in row[i:i+8]), 2) for row in m for i in (0,8,16)) + b"\0"

frames, names, sheet = [], [], []
def add(name, data, pic): names.append(name); frames.append(data); sheet.append((name, pic))

# ---------------------------------------------------------------- Skip: tan, pale chest
FUR, CHEST = 8, TAN
def skip_frame(name, fn, *a):
    """The figure functions ask for build(); catch the shapes and split them in two layers."""
    got = {}
    def grab(sh, own, dots=(), lines=()): got.update(sh=sh, dots=dots); return None
    old = shapes.build; shapes.build = grab
    try: fn(*a)
    finally: shapes.build = old
    sh = [((FUR if s[0] == OWN else CHEST if s[0] == SKIN else 0), *s[1:]) for s in got["sh"]]
    comp = _build(sh, FUR, [d for d in got["dots"]])
    line = comp == 0
    body = np.full((21, 12), -1)
    for y in range(21):
        for x in range(12):
            v = [c for c in comp[y, 2*x:2*x+2] if c > 0]
            if v: body[y, x] = v[0]
            elif (comp[y, 2*x:2*x+2] == 0).all(): body[y, x] = 0
    shown = np.where(line, 0, np.repeat(body, 2, 1))
    add(name + "Line", pack_hi(line), None); add(name + "Body", pack(body, FUR), shown)
_build = shapes.build
P = [((6,5),(9,9.5),(14,13),[(18.5,16.5),(22,19)],(10.5,15.5),(14.5,18),(7.5,19),(6.5,12.5)),
     ((5,8),(8.5,11),(14.5,13.2),[(19,15),(22.4,17)],(10,15.5),(15,17.8),(8.5,19),(6,14)),
     ((5,5),(8.5,8),(14,10.5),[(18.5,10),(22.3,8)],(13.5,14.5),(17.5,16.5),(20,19),(6,11)),
     ((5,5),(8.8,8),(14.5,9.5),[(19,8.5),(22.3,5.5)],(10.5,13),(14.5,14.5),(10.5,17),(6,11)),
     ((5,6),(8.8,9),(14.5,11),[(19,10.5),(22.3,9)],(9.5,13.5),(9.5,16.5),(4,18.6),(6.2,12))]
for k, p in enumerate(P): skip_frame(f"skipSide{k}", roo, *p)
for k in range(3): skip_frame(f"skipUp{k}", roo_up, k)
for k in range(3): skip_frame(f"skipDown{k}", roo_down, k)

# ---------------------------------------------------------------- everybody else
def fig(name, own, sh, dots=(), ring_=True):
    b = quant(sh, own, ring_)
    for x, y, c in dots: b[y, x] = c
    add(name, pack(b, own), np.repeat(b, 2, 1))
def grab_fig(name, own, fn, k, dots=()):
    got = {}
    old = shapes.build; shapes.build = lambda sh, o, d=(), l=(): got.update(sh=sh)
    try: fn(k)
    finally: shapes.build = old
    fig(name, own, [((0 if s[0] == DARK else TAN if s[0] == SKIN else s[0]), *s[1:]) for s in got["sh"]], dots)
for k in range(4):
    o = [0,1,-1,0][k]; grab_fig(f"dingo{k}", 7, dingo, k, [(2,8+o,0),(0,9+o,0),(1,11+o,0),(2,11+o,TAN)])
for k in range(2): grab_fig(f"snake{k}", 13, snake, k, [(2,9,7),(9,14+k,0),(7,16,0),(5,14+k,0)])
def spider(k):
    s = []
    for side in (-1, 1):
        for n, (kx, ky, fx, fy) in enumerate([(6,3.5,10,7),(7.4,8,11,11),(7.4,11.5,11,15.6),(5.4,14,8.4,19)]):
            j = (.9 if (n + k) % 2 else -.9)
            s.append((OWN, limb([(12+side*2, 9+n), (12+side*kx, ky+j), (12+side*fx, fy+j)], [2, 2, 1.8])))
    return s + [(0, ell(12, 13.4, 4.6, 5)), (0, ell(12, 7.6, 3, 2.8))]
for k in range(2): fig(f"spider{k}", 15, spider(k), [(5,7,TAN),(6,7,TAN),(5,12,TAN),(6,12,TAN),(5,13,TAN),(6,13,TAN),(5,15,TAN),(6,15,TAN)], False)
def man(k, hat, gun=False, up=False):
    a = [0,2.4,-2.4][k]
    s = [(0, limb([(10.8,13.5),(10.8-a,18.8)],[3.2,2.8])),(0, limb([(13.6,13.5),(13.6+a,18.8)],[3.2,2.8])),
         (OWN, limb([(12,9.4),(12,13.4)],[6.4,6]))]
    if up: s += [(TAN, limb([(9,9.6),(5.4,3.6)],[2.4,2.2])),(TAN, limb([(15,9.6),(18.6,3.6)],[2.4,2.2]))]
    elif gun: s += [(0, limb([(15,10.4),(1.4,10.4)],[2.2,1.5])),(TAN, limb([(10.4,11.4),(8,11.4)],[2,2]))]
    else: s += [(TAN, limb([(12+a*.8,12),(12+a*1.2,13.6)],[2.4,2.2]))]
    s += [(TAN, limb([(12,5.6),(12,6.6)],[5.6,5]))]
    if hat: s += [(OWN if hat == 1 else 0, limb([(6.8,4),(17.2,4)],[1.6,1.6])),(OWN if hat == 1 else 0, limb([(12,1.9),(12,3.2)],[5,5.6]))]
    else: s += [(0, limb([(10,3.4),(14.4,3.4),(15.4,5)],[2.4,2.6,2]))]
    return s
for k in range(3): fig(f"ranger{k}", 7, man(k, 1), [(4,6,0)])
for k in range(3): fig(f"gunman{k}", 2, man(k, 2, gun=True), [(4,6,0)])
for k in range(2): fig(f"waver{k}", 6, man(k, 0, up=True), [(5,6,0),(6,6,0)])
grab_fig("hurt0", 6, lambda k: hurt(), 0, [(6,6,0),(3,15,2),(4,14,1)])
KID = """
....####....
.T.#YYYY#...
TT#YYYYYY#..
TT#YYYYYY#..
TT#YTTTTY#..
.T#T#TT#T#TT
.T#TTTTTT#TT
.T#TT##TT#TT
.TT#TTTT#TT.
..TT####TT..
...TYYYYT..."""                               # fair hair: black would vanish in the black well
for k in range(2):
    got = np.full((21, 12), -1)
    for y, row in enumerate(KID.split()): got[y] = [{".": -1, "#": 0, "T": TAN, "Y": 7}[c] for c in (row[::-1] if k else row)]
    add(f"kid{k}", pack(got, 7), np.repeat(got, 2, 1))

# ---------------------------------------------------------------- hi-res bits: signs, bullets, puffs
def art(name, rows, col):
    m = np.zeros((21, 24), bool)
    for y, r in enumerate(rows):
        for x, c in enumerate(r): m[y, x] = c not in ". "
    add(name, pack_hi(m), np.where(m, col, -1)); return m
F = {"H":["1.1","1.1","111","1.1","1.1","1.1"],"E":["111","1..","11.","1..","1..","111"],"L":["1..","1..","1..","1..","1..","111"],"P":["11.","1.1","1.1","11.","1..","1.."]}
m = np.zeros((21,24), bool); m[1:14,0:24] = 1; m[0,2:22] = 1; m[14,2:22] = 1; m[1,0] = m[1,23] = m[13,0] = m[13,23] = 0
for k in range(6): m[15+k-1, 6+k//2:13-k] |= True
x = 3
for ch in "HELP":
    for y, r in enumerate(F[ch]):
        for i, c in enumerate(r):
            if c == "1": m[4+y, x+i] = 0; m[4+y, x+i+(1 if i < 2 and r[min(2,i+1)] == "1" else 0)] = 0
    x += 5
add("help", pack_hi(m), np.where(m, 1, -1))
import math
def arrow_at(name, a):
    big = Image.new("L", (24*8, 21*8)); d = ImageDraw.Draw(big); c, s = math.cos(a), math.sin(a)
    pts = [(9,0),(0,-9),(0,-3.6),(-9,-3.6),(-9,3.6),(0,3.6),(0,9)]
    d.polygon([((12+x*c-y*s)*8, (10.5+x*s+y*c)*8) for x, y in pts], 255)
    m = np.asarray(big, float).reshape(21,8,24,8).mean((1,3)) > 120
    add(name, pack_hi(m), np.where(m, 7, -1))
for n in range(8): arrow_at(f"arrow{n}", n*math.pi/4)          # 0 right, then clockwise
def ellm(rx, ry, cy, dither=True):
    yy, xx = np.mgrid[0:21, 0:24]; return (((xx-11.5)/rx)**2+((yy-cy)/ry)**2 < 1) & (((xx+yy)%2 == 0) | (not dither))
for n, m in (("shadow", ellm(10,3.2,17)), ("bullet", ellm(3,2.2,10,False))): add(n, pack_hi(m), np.where(m, 0, -1))
yy, xx = np.mgrid[0:21, 0:24]; rr = np.hypot(xx-11.5, yy-10); th = np.arctan2(yy-10, xx-11.5)
for k in range(3):
    m = (np.abs(rr-(3+k*3)) < 1.6-k*.35) & (np.cos(th*8+k) > -.2-k*.2); add(f"puff{k}", pack_hi(m), np.where(m, 1, -1))
for k in range(2):
    m = np.zeros((21,24), bool)
    for n in range(7):
        a = -math.pi*(n+.5)/7; r = 6+4*k
        px, py = 11.5+r*math.cos(a), 16+r*1.3*math.sin(a); m |= np.hypot(xx-px, yy-py) < 1.7-k*.4
    m |= (np.abs(np.hypot((xx-11.5)/(6+3*k), (yy-17)/2.4)-1) < .25); add(f"splash{k}", pack_hi(m), np.where(m, 1, -1))
m = np.zeros((21,24), bool); m[8:11,5:8] = 1; m[8:11,13:16] = 1; m[9,6] = m[9,14] = 0; add("eyes", pack_hi(m), np.where(m, 7, -1))

# ---------------------------------------------------------------- the chopper, two sprites wide, and bush tucker
def chopper(k):
    b = np.full((21, 24), -1); own = 7
    for y in range(21):
        for x in range(24):
            r = ((x-7)/6.6)**2+((y-12)/6.2)**2
            if r < 1: b[y, x] = own if r < .72 else 0
            if r < .66 and x < 7 and y < 12: b[y, x] = TAN if (x+y) % 4 else 0
    b[10:13, 13:22] = own; b[9, 12:22] = 0; b[13, 12:22] = 0
    b[6:15, 21:23] = own; b[6:15, 23] = 0; b[5, 21:23] = 0; b[15, 21:23] = 0
    b[18, 1:14] = 0; b[17, 3] = b[17, 11] = 0; b[3:6, 7] = 0
    b[2, (0 if k == 0 else 4):(16 if k == 0 else 11)] = 0
    return b
for half in (0, 1):
    for k in (0, 1):
        c = chopper(k)[:, half*12:half*12+12]; add(f"chop{'AB'[half]}{k}", pack(c, 7), np.repeat(c, 2, 1))
t = quant([(OWN, ell(8,14,3.4,3.4)),(OWN, ell(15.5,15,3.4,3.4)),(OWN, ell(12,9.5,3.4,3.4)),(TAN, ell(11,8.6,1.3,1.3)),(0, limb([(12,7),(14,3)],[1.8,1.8]))], 2)
add("tucker", pack(t, 2), np.repeat(t, 2, 1))

# ---------------------------------------------------------------- things that lie apart from the others: see const.asm
MAIN = len(names)
def emu(k):
    a, b = [((7,18.8),(16.4,17.4)), ((11,17),(12.6,18.8)), ((15,18.8),(7.6,16.4))][k]; j = [0,1,0][k]
    return [(0, limb([(14.4,12+j),(13.6,15),b],[2,1.6,1.6])),
            (OWN, limb([(20,12.4+j),(16,10.4+j),(12.4,11+j)],[4.4,7.6,5.4])),
            (0, limb([(20,13+j),(22,15+j)],[3,1.6])),
            (OWN, limb([(11,10.6+j),(8.6,7+j),(8,2.4+j)],[3.4,2,2.2])),
            (TAN, limb([(8.4,6.6+j),(8,4+j)],[2,2])),
            (0, limb([(6.4,2.6+j),(3.4,3.4+j)],[1.9,1.4])), (OWN, limb([(7.4,2+j),(8.6,2+j)],[2.4,2.4])),
            (TAN, limb([(13.4,13+j),(12.4,15.4),a],[2.2,1.8,1.8]))]
for k in range(3): fig(f"emu{k}", 15, emu(k), [(4,2+[0,1,0][k],0)])
JOEY = ["""
...#........
..#O#.#.....
..#O##O#....
...#OOO#....
..#OO#O#....
.#OOOOO#....
.##OOOO##...
...#TTOOO#..
...#TTTOO#..
...##TTOO##.
....#TOOO###
...##OOO####
..#OO##OO#..
..########..""", """
...#........
..#O#.#.....
..#O##O#....
...#OOO#....
..#OO#O#....
.#OOOOO#..#.
.##OOOO####.
..#TTTOOO##.
..#TTOOOO#..
..##TOOO#...
...#O##OO#..
...#O#.#O#..
...##...##..
............"""]
RIDE = """
...#.#......
..#O#O#.....
..#OOO#.....
.#O#OOO#....
#OOOOOO#....
.###OO##....
...####....."""
TEA = """
....1...1...
...1...1....
....1...1...
..########..
.#........#.
.#.######.#.
.###YYYY###.
..#1YYYYT#..
..#1YYYYT#..
..#1YYYYT#..
..#1YYYYT#..
..#YYYYYT#..
...######..."""
def small(name, art_, own, top, one=None):
    b = np.full((21, 12), -1)
    for y, row in enumerate(art_.split()): b[top+y] = [{".": -1, "#": 0, "T": TAN, "O": own, "Y": own, "1": own}[c] for c in row]
    add(name, pack(b, own), np.repeat(b, 2, 1))
small("joey0", JOEY[0], 8, 7); small("joey1", JOEY[1], 8, 4); small("tea", TEA, 15, 7)
for n in range(4):
    big = Image.new("L", (24*8, 21*8)); d = ImageDraw.Draw(big); t = n*math.pi/2
    for sg in (-1, 1):
        for q in np.linspace(0, 1, 30):
            x, y = sg*q*8.6, -4+q*q*3+q*5.4; r = 2.5-q*1.1; X, Y = 12+x*math.cos(t)-y*math.sin(t), 10.5+x*math.sin(t)+y*math.cos(t)
            d.ellipse([(X-r)*8, (Y-r)*8, (X+r)*8, (Y+r)*8], 255)
    m = np.asarray(big, float).reshape(21,8,24,8).mean((1,3)) > 120; add(f"boomerang{n}", pack_hi(m), np.where(m, 7, -1))
small("rider", RIDE, 8, 0)
DIGITS = {"0":"01110 11011 11011 11011 11011 11011 01110","1":"00110 01110 00110 00110 00110 00110 01111","2":"01110 11011 00011 00110 01100 11000 11111",
          "4":"00110 01110 10110 11110 11111 00110 00110","6":"01110 11000 11110 11011 11011 11011 01110","8":"01110 11011 11011 01110 11011 11011 01110",
          "U":"11011 11011 11011 11011 11011 11011 01110","P":"11110 11011 11011 11110 11000 11000 11000"}
for t in ("100","200","400","800","1600","1UP"):
    m = np.zeros((21,24), bool); x = (24-len(t)*6+1)//2
    for ch in t:
        for y, r in enumerate(DIGITS[ch].split()):
            for i, c in enumerate(r): m[6+y, x+i] = c == "1"
        x += 6
    add(f"points{t}", pack_hi(m), np.where(m, 1, -1))
m = ((xx-11.5)/9)**2+((yy-9)/8.4)**2 < 1
for y, r in enumerate(["##......##","###....###",".########.","..######..","..#.##.#..","..######..","...####...","....##...."]):
    for i, c in enumerate(r): m[5+y, 7+i] &= c != "#"
add("joeySign", pack_hi(m), np.where(m, 1, -1))
big = Image.new("L", (24*8, 21*8)); ImageDraw.Draw(big).polygon([((11.5+r*math.sin(n*math.pi/5))*8, (11.4-r*math.cos(n*math.pi/5))*8) for n in range(10) for r in [(11.4, 5)[n % 2]]], 255)
m = np.asarray(big, float).reshape(21,8,24,8).mean((1,3)) > 120; add("star", pack_hi(m), np.where(m, 7, -1))

write_sprites(names, frames, MAIN)
print(len(names), "sprites")
pics = [(n, p) for n, p in sheet if p is not None]
img = np.full((26*((len(pics)+9)//10), 280), 9)
for n, (_, p) in enumerate(pics):
    y, x = n//10*26+2, n%10*28+2; img[y-2:y+24, x-2:x+26] = [9, 5][(n//10+n) % 2]
    img[y:y+21, x:x+24] = np.where(p >= 0, p, img[y:y+21, x:x+24])
Image.fromarray(np.kron(np.array(PAL, np.uint8)[img], np.ones((4,4,1), np.uint8))).save(f"{RESOURCES}/sprites.png")
