"""Concept sprites, 24x21, drawn as shapes and reduced to real C64 sprite rules.

Each figure is one multicolor sprite (its own color + two colors shared by all
sprites, pixels 2 wide) under one hi-res black sprite for the outline and eyes.
"""
import numpy as np
from PIL import Image, ImageDraw

PAL = [(0,0,0),(255,255,255),(0x81,0x33,0x38),(0x75,0xce,0xc8),(0x8e,0x3c,0x97),(0x56,0xac,0x4d),
       (0x2e,0x2c,0x9b),(0xed,0xf1,0x71),(0x8e,0x50,0x29),(0x55,0x38,0),(0xc4,0x6c,0x71),(0x4a,)*3,
       (0x7b,)*3,(0xa9,0xff,0x9f),(0x70,0x6d,0xeb),(0xb2,)*3]
DARK, SKIN = 11, 10          # shared sprite colors
OWN = -2                     # "this sprite's own color"
S = 8

def mask(fn):
    im = Image.new("L", (24*S, 21*S)); fn(ImageDraw.Draw(im))
    return np.asarray(im, float).reshape(21, S, 24, S).mean((1, 3))/255

def limb(pts, w):
    """A tapered stroke through pts; w is one width per point."""
    def f(d):
        for (a, b, wa, wb) in zip(pts, pts[1:], w, w[1:]):
            for t in np.linspace(0, 1, 24):
                x, y, r = a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t, (wa+(wb-wa)*t)/2
                d.ellipse([(x-r)*S, (y-r)*S, (x+r)*S, (y+r)*S], 255)
    return f
def ell(x, y, rx, ry): return lambda d: d.ellipse([(x-rx)*S, (y-ry)*S, (x+rx)*S, (y+ry)*S], 255)
def poly(*p): return lambda d: d.polygon([(x*S, y*S) for x, y in p], 255)

def build(shapes, own, dots=(), lines=()):
    """shapes: back to front (color, fn[, True = outlined on its own]). Returns 21x24, -1 clear."""
    body = np.full((21, 24), -1); sil = np.zeros((21, 24), bool); inner = np.zeros((21, 24), bool)
    for s in shapes:
        m = mask(s[1]); hard = m > .45
        if len(s) > 2:
            g = grow(hard); inner = (inner & ~hard) | (g & ~hard & sil)
        else: inner &= ~hard
        mc = m.reshape(21, 12, 2).mean(2) > .42
        body[np.repeat(mc, 2, 1)] = own if s[0] == OWN else s[0]
        sil |= hard
    out = grow(sil) & ~sil
    body[~(sil | out)] = -1
    for _ in range(4):          # fill gaps from the color beside them, not with a fixed one
        for y, x in zip(*np.where(sil & (body < 0))):
            near = [body[j, i] for j, i in ((y,x-1),(y,x+1),(y-1,x),(y+1,x)) if 0<=j<21 and 0<=i<24 and body[j,i] >= 0]
            if near: body[y, x] = near[0]
    body[out | inner] = 0
    for x, y, c in dots: body[y, x] = c
    return body
def grow(m):
    g = m.copy(); g[1:] |= m[:-1]; g[:-1] |= m[1:]; g[:, 1:] |= m[:, :-1]; g[:, :-1] |= m[:, 1:]; return g

# ---------------------------------------------------------------- Skip
def roo(head, chest, hip, tail, knee, ankle, toe, paw, own=15, eye=True, ear=0):
    hx, hy = head
    neck = ((hx+chest[0])/2+.8, (hy+chest[1])/2)
    sh = [
        (DARK, limb([hip, *tail], [5, 3.4, 1.7])),
        (DARK, limb([(hx+1.6, hy-.5), (hx+3.2+ear, hy-3.6)], [1.8, 1.3])),
        (OWN, limb([(hx+.4, hy-.5), (hx+.9+ear, hy-4)], [2, 1.5])),
        (OWN, limb([hip, chest, neck, head], [8.2, 5.4, 3.2, 3.4])),
        (SKIN, limb([((hip[0]*.55+chest[0]*.45)-2.6, (hip[1]*.55+chest[1]*.45)+1.6), (chest[0]-1.2, chest[1]+.4), (neck[0]-1, neck[1]+1)], [3.8, 3, 1.8])),
        (OWN, limb([head, (hx-3.6, hy+1.3)], [3.6, 2.1])),
        (DARK, limb([(chest[0]-.6, chest[1]+1), paw], [2, 1.5])),
        (OWN, limb([hip, knee], [7.4, 4.4]), True),
        (OWN, limb([knee, ankle], [3.2, 2.1])),
        (DARK, limb([ankle, toe], [2.2, 1.7])),
    ]
    e = (int(hx-.2), int(hy-.4)); n = (max(0, int(hx-4.4)), int(hy+.8))
    return build(sh, own, [(e[0], e[1], 0), (e[0]+1, e[1], 0), (n[0], n[1], 0), (n[0]+1, n[1], 0)])
def roo_side(own=15):
    return [
     roo((6,5),(9,9.5),(14,13),[(18.5,16.5),(22,19)],(10.5,15.5),(14.5,18),(7.5,19),(6.5,12.5),own),
     roo((5,8),(8.5,11),(14.5,13.2),[(19,15),(22.4,17)],(10,15.5),(15,17.8),(8.5,19),(6,14),own,ear=.6),
     roo((5,5),(8.5,8),(14,10.5),[(18.5,10),(22.3,8)],(13.5,14.5),(17.5,16.5),(20,19),(6,11),own,ear=.8),
     roo((5,5),(8.8,8),(14.5,9.5),[(19,8.5),(22.3,5.5)],(10.5,13),(14.5,14.5),(10.5,17),(6,11),own,ear=1),
     roo((5,6),(8.8,9),(14.5,11),[(19,10.5),(22.3,9)],(9.5,13.5),(9.5,16.5),(4,18.6),(6.2,12),own,ear=.6)]
def roo_up(k, own=15):
    dy, sp, foot, tl = [(0,5,19,19.4),(2,5.6,19,19.4),(-1,3.6,19,19.6)][k]
    y = 5+dy
    sh = [(DARK, limb([(12-sp,16.5),(12-sp-.6,foot)],[2.6,2.2])),(DARK, limb([(12+sp,16.5),(12+sp+.6,foot)],[2.6,2.2])),
          (OWN, limb([(10.4,y-1),(9,y-3.7)],[2.2,1.6])),(OWN, limb([(13.6,y-1),(15,y-3.7)],[2.2,1.6])),
          (OWN, limb([(12,y),(12,y+4),(12,13+dy/3)],[4.8,6,9.6])),
          (OWN, ell(12-sp+.8,14.6+dy/3,2.7,3.2)),(OWN, ell(12+sp-.8,14.6+dy/3,2.7,3.2)),
          (DARK, limb([(12,13+dy/3),(12.4,16.5),(12,tl)],[3.6,3,2]),True)]
    return build(sh, own)
def roo_down(k, own=15):
    dy, sp, foot = [(0,4.4,19),(2,5,19),(-1,3.2,18.6)][k]
    y = 6+dy
    sh = [(DARK, limb([(14,15),(18.5,17),(20.5,15)],[3,2.4,1.6])),
          (OWN, limb([(10.2,y-1),(8.6,y-4.4)],[2.4,1.8])),(OWN, limb([(13.8,y-1),(15.4,y-4.4)],[2.4,1.8])),
          (OWN, limb([(12,y+3),(12,13.4+dy/3)],[4.6,8])),
          (SKIN, ell(12,12+dy/3,2.8,4.6)),
          (OWN, ell(12-sp+.4,15+dy/3,2,2.8)),(OWN, ell(12+sp-.4,15+dy/3,2,2.8)),
          (DARK, limb([(12-sp,17.6),(12-sp-.8,foot)],[2.6,2.6])),(DARK, limb([(12+sp,17.6),(12+sp+.8,foot)],[2.6,2.6])),
          (DARK, limb([(9.6,y+4.4),(10.6,y+7)],[1.8,1.6])),(DARK, limb([(14.4,y+4.4),(13.4,y+7)],[1.8,1.6])),
          (OWN, limb([(12,y),(12,y+2.4)],[5.4,3.6]),True)]
    e = int(y)
    return build(sh, own, [(9,e,0),(10,e,0),(13,e,0),(14,e,0),(11,e+3,0),(12,e+3,0)])

# ---------------------------------------------------------------- baddies
def dingo(k, own=7):
    f = [((4,18.8),(9,18.8),(15,18.8),(20,18.8)),((8,17.5),(10.5,18.8),(14,18.8),(16.5,17.5)),
         ((2.6,16.5),(5,18),(18.5,18),(21.5,16.5)),((6,18.8),(7.6,18),(17,18),(18.6,18.8))][k]
    b = [0,1,-1,0][k]
    sh = [(DARK, limb([(8.5,13+b),f[1]],[2.4,1.7])),(DARK, limb([(17,13+b),f[2]],[2.6,1.7])),
          (OWN, limb([(18,11+b),(21,8.5+b),(22.2,6+b)],[2.6,2.8,1.4])),
          (OWN, limb([(17,12+b),(12,12+b),(8,11.4+b),(5.8,8.6+b)],[5,4.6,5.6,4])),
          (SKIN, limb([(9,14+b),(6.6,11.5+b)],[2,1.8])),
          (OWN, limb([(6.6,7+b),(7.6,4.2+b)],[2.4,1.2])),(OWN, limb([(4.8,7+b),(5,4+b)],[2.2,1.2])),
          (OWN, limb([(5.6,8.4+b),(1.9,9.8+b)],[4,2])),
          (OWN, limb([(8,13+b),f[0]],[2.8,1.7])),(OWN, limb([(17.4,12.6+b),f[3]],[3.4,1.7]))]
    return build(sh, own, [(4,8+b,0),(5,8+b,0),(1,9+b,0),(2,9+b,0),(2,11+b,1),(4,11+b,1),(3,11+b,2)])
def wombat(k, own=9):
    a, c = [(0,0),(1.6,-1.2)][k]
    sh = [(DARK, limb([(8,16),(8+a,18.8)],[3,2.6])),(DARK, limb([(18,16),(18+c,18.8)],[3,2.6])),
          (OWN, limb([(6,8.6),(7,5.8)],[2.6,1.8])),
          (OWN, ell(13.5,12,8.4,5.6)),(OWN, limb([(8,11.4),(4,12.6)],[7,4.6])),
          (DARK, limb([(2.6,12.4),(2.8,13)],[2.4,2.2])),
          (OWN, limb([(6,15),(6-a/2,18.8)],[3,2.8])),(OWN, limb([(20,14.6),(20-c/2,18.8)],[3.2,2.8]))]
    return build(sh, own, [(5,10,1),(6,10,0),(5,11,0),(6,11,0)])
def snake(k, own=2):
    o = [0,1.6][k]
    sh = [(OWN, limb([(22,17),(18.5,14+o),(15,17.4),(11.5,14+o),(8,17),(6.5,13),(5,10)],[1.4,2.6,3.2,3.2,3,2.8,2.6])),
          (OWN, limb([(5.6,9.6),(3,10)],[3.8,2.6]))]
    return build(sh, own, [(4,9,7),(5,9,0),(0,10,10),(1,10,10),(18,int(14+o),7),(15,17,7),(11,int(14+o),7),(8,17,7)])
def croc(k, own=5):
    j = [0,2.4][k]
    sh = [(OWN, limb([(22.5,12.5),(18,14),(12,14),(8,13.4)],[1.6,4.4,5.6,4.6])),(OWN, limb([(9,11.6),(8,10.6)],[2.6,2.4])),
          (DARK, limb([(8,15),(1.8,15.8)],[2.4,1.8])),(OWN, limb([(8,13),(1.6,13.4-j)],[3.6,2])),
          (DARK, limb([(11,17),(9.6,18.6)],[2.4,1.8])),(DARK, limb([(17,16),(18.6,18.6)],[2.4,1.8]))]
    return build(sh, own, [(8,10,7),(9,10,0)]+[(x,14,1) for x in (2,4,6)]+[(x,11,DARK) for x in (13,15,17,19)])

# ---------------------------------------------------------------- people
def person(hat, k=0, own=7, legs=DARK, gun=False, arms=None, hair=None):
    a = [0,2,-2][k]
    sh = [(legs, limb([(11,13),(11-a,18.8)],[3,2.4])),(legs, limb([(13.4,13),(13.4+a,18.8)],[3,2.4])),
          (OWN, limb([(12.2,9),(12.2,13)],[5.4,5]))]
    if arms == "up": sh += [(SKIN, limb([(9.6,9),(6.4,4)],[2,1.8])),(SKIN, limb([(14.8,9),(18,4)],[2,1.8]))]
    elif gun: sh += [(DARK, limb([(14,9.6),(1.4,9.6)],[1.8,1.2])),(OWN, limb([(13.6,9),(9.4,10.8),(7,10.4)],[2.6,2,2]),True)]
    else: sh += [(OWN, limb([(12.6,8.8),(12.6+a*.9,13)],[2.8,2]),True)]
    sh += [(SKIN, ell(12,5,2.8,2.8))]
    if hat: sh += [(OWN if hat == OWN else hat, limb([(7.4,4),(16.4,4)],[1.4,1.4])),(OWN if hat == OWN else hat, limb([(12,1.9),(12,3.4)],[4.6,5]))]
    if hair is not None: sh += [(hair, limb([(10.4,2.8),(13.6,3),(14.6,5)],[2.6,2.8,2]))]
    return build(sh, own, [(10,5,0),(11,5,0)] if not arms else [(10,5,0),(13,5,0),(11,7,2),(12,7,2)])
def hurt(own=6):
    sh = [(DARK, limb([(15,15.6),(9,15.4),(3,17.6)],[3.6,3,2.4])),(OWN, limb([(15.6,10),(16.4,15.4)],[5.2,5])),
          (SKIN, limb([(14.6,10.6),(9.6,14)],[2.2,1.8])),(SKIN, ell(14.6,6.4,2.9,2.9)),(DARK, limb([(13,4),(16.6,4.2),(17.6,6.6)],[2,2.6,2])),
          (SKIN, limb([(7.6,14.8),(6,16)],[3.4,3]))]
    return build(sh, own, [(12,6,0),(13,6,0),(7,14,2),(8,15,2),(6,15,1),(7,16,1),(8,14,1)])
def in_well(k=0, own=2):
    o = k*2
    sh = [(SKIN, limb([(8,13),(5.6,5+o)],[2.2,2])),(SKIN, limb([(16,13),(18.4,7-o)],[2.2,2])),
          (OWN, limb([(12,12),(12,14)],[7,7])),(SKIN, ell(12,8,3.2,3.2)),(DARK, limb([(9.8,5.6),(14.2,5.6)],[2.6,2.6]))]
    b = build(sh, own, [(10,8,0),(13,8,0),(11,10,2),(12,10,2)]); b[15:] = -1; return b

ROO = roo_side(); ROOU = [roo_up(k) for k in range(3)]; ROOD = [roo_down(k) for k in range(3)]
DINGO = [dingo(k) for k in range(4)]; WOMBAT = [wombat(k) for k in range(2)]; SNAKE = [snake(k) for k in range(2)]
CROC = [croc(k) for k in range(2)]
RANGER = [person(OWN,k,7,9) for k in range(3)]; SHOOTER = [person(9,k,2,DARK,gun=True) for k in range(3)]
HIKER = [person(None,k,6,DARK,arms="up",hair=9) for k in (0,1)]; HURT = [hurt()]; WELL = [in_well(k) for k in (0,1)]
GROUPS = [("SKIP HOP LEFT",ROO),("SKIP HOP UP",ROOU),("SKIP HOP DOWN",ROOD),("DINGO",DINGO),("WOMBAT",WOMBAT),
          ("SNAKE",SNAKE),("CROC",CROC),("RANGER",RANGER),("SHOOTER",SHOOTER),("LOST HIKER",HIKER),("HURT HIKER",HURT),("KID IN WELL",WELL)]
