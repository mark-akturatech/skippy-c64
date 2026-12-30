"""Title screen: a sunset skyline in one-color characters (the sky itself is raster bars) and
the five logo letters as sprites that are shown double size."""
import numpy as np, math, os
from PIL import Image, ImageDraw, ImageFont
from shapes import PAL
from asm import ASSETS, write_title_letters
H, W = 128, 320; yy, xx = np.mgrid[0:H, 0:W]
T = np.zeros((H, W), int)                                    # 0 = sky, else a color (16 = black)
sun = ((xx-160)/52)**2+((yy-112)/50)**2 < 1; T[sun & ~((yy > 84) & (yy%8 < (yy-76)//14))] = 7
r = np.abs(np.arange(W)-262)/52; rock = np.where(r < 1, 108-26*(1-np.clip(r,0,1)**4)+2*np.sin(np.arange(W)/5), 999); T[yy > rock] = 2
T[yy > 110-7*np.sin(np.arange(W)/47)-3*np.sin(np.arange(W)/13)] = 9
T[yy > 120-2*np.sin(np.arange(W)/19)-1.5*np.sin(np.arange(W)/5.3)] = 16
rng = np.random.default_rng(4)
for _ in range(150):
    x, h, l = rng.integers(0, W), rng.integers(3, 9), rng.uniform(-.5, .5)
    for k in range(h): T[max(0,120-k), int(x+l*k) % W] = 16
def tree(x, b, s):
    for dx, dy, rx, ry in [(-12,-50,14,9),(10,-58,17,10),(0,-70,14,8),(21,-44,10,6)]:
        T[((xx-x-dx*s)/(rx*s))**2+((yy-b-dy*s)/(ry*s))**2+.14*np.sin(xx*.9)+.14*np.sin(yy*1.7) < 1] = 16
    for k in range(int(62*s)):
        c = x+4*math.sin(k/14); w = max(1.2, 4*s-k*.045); T[b-k, int(c-w):int(c+w)] = 16
    for k in range(int(20*s)): T[int(b-34*s-k), int(x-k*.7):int(x-k*.7+2)] = 16; T[int(b-30*s-k), int(x+k*.9+3):int(x+k*.9+6)] = 16
tree(30, 124, 1.35); tree(296, 122, 1.05)
cells, col = [], []
for r in range(H//8):
    for c in range(W//8):
        a = T[r*8:r*8+8, c*8:c*8+8]; v = a[a > 0]
        k = 0 if not len(v) else 16 if (v == 16).any() else np.bincount(v).argmax()
        cells.append(np.packbits((a == k) & (k > 0), axis=1).ravel().tobytes()); col.append(0 if k == 16 else k)
u = sorted(set(cells)); print(len(u), "title characters"); assert len(u) <= 256
open(f"{ASSETS}/charset-title.bin","wb").write(b"".join(u)+bytes(8*(256-len(u))))
def pack(d):
    """Runs of three or more: 128 + length, byte. Everything else: length, bytes. Then 0."""
    out, single, i = [], [], 0
    def flush():
        while single: out.extend([len(single[:127]), *single[:127]]); del single[:127]
    while i < len(d):
        j = i
        while j < len(d) and d[j] == d[i] and j-i < 127: j += 1
        if j-i >= 3: flush(); out.extend([128+j-i, d[i]]); i = j
        else: single.append(d[i]); i += 1
    flush(); return bytes(out+[0])
open(f"{ASSETS}/screen-title.bin","wb").write(pack([u.index(c) for c in cells])); open(f"{ASSETS}/screen-title-colors.bin","wb").write(pack([int(c) for c in col]))
f = ImageFont.truetype("/usr/share/fonts/noto/NotoSerif-Black.ttf", 25) if os.path.exists("/usr/share/fonts/noto/NotoSerif-Black.ttf") else ImageFont.load_default(25)
d = b""
for ch in "SKIP!":
    b = Image.new("L", (80, 60)); ImageDraw.Draw(b).text((10, 5), ch, 255, font=f); b = b.crop(b.getbbox())
    b = b.resize((min(23, max(8, round(b.width*20/b.height*1.02))), 20), Image.LANCZOS); m = np.zeros((21, 24), bool)
    x = (24-b.width)//2; m[0:20, x:x+b.width] = np.asarray(b) > 115
    d += np.packbits(m, axis=1).tobytes()+b"\0"
write_title_letters(d)
