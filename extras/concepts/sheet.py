import numpy as np
from PIL import Image, ImageDraw
from sprites import *
import glob
ROM = np.frombuffer(open(glob.glob("/home/mark/Development/c64-ai-training/static-analysis/data/*chargen-901225-01.bin")[0],"rb").read(),np.uint8)
def glyph(c):
    o = ord(c); i = o-64 if 64 <= o < 96 else o
    return np.unpackbits(ROM[i*8:i*8+8]).reshape(8,8).astype(bool)
def text(a, x, y, s, c, sc=1):
    for ch in s:
        g = np.kron(glyph(ch), np.ones((sc,sc),bool)); a[y:y+8*sc, x:x+8*sc][g] = c; x += 8*sc
def save(a, path, sc): Image.fromarray(np.kron(np.array(PAL,np.uint8)[a], np.ones((sc,sc,1),np.uint8))).save(path)
def put(a, s, x, y, flip=False):
    if flip: s = s[:, ::-1]
    h, w = a.shape
    for j in range(s.shape[0]):
        for i in range(s.shape[1]):
            if s[j,i] >= 0 and 0 <= y+j < h and 0 <= x+i < w: a[y+j,x+i] = s[j,i]
if __name__ == "__main__":
    a = np.full((6*42+4, 2*160), 8); 
    for n,(name,fr) in enumerate(GROUPS):
        x, y = 8+(n%2)*160, 4+(n//2)*42
        a[y-2:y+38, x-4:x+148] = 5 if (n//2+n)%2 else 8
        text(a, x, y, name, 1)
        for k,f in enumerate(fr): put(a, f, x+k*28, y+12)
    save(a, "out/sprites.png", 4)
