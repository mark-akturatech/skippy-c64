from scenes import *
import sprites as Q
from PIL import Image
def dist(x, y, pts):
    best = 9e9
    for (a,b),(c,d) in zip(pts, pts[1:]):
        t = max(0, min(1, ((x-a)*(c-a)+(y-b)*(d-b))/((c-a)**2+(d-b)**2+1e-9))); best = min(best, math.hypot(x-a-t*(c-a), y-b-t*(d-b)))
    return best
def variant(ground, m1, body, dark, chest):
    s = Scene(bg=ground, mc1=m1); s.terrain(lambda x,y: dist(x,y,[(0,8),(7,7.5),(12,5),(21,4)])>1.7, lambda x,y: dist(x,y,[(3,-1),(5,3),(2,4.6),(-1,5)])<1.1)
    for c,r,v in [(12,5,0),(18,3,1),(8,20,0)]: s.gum(c,r,v)
    s.rock(21,14)
    def rec(f):
        g=f.copy(); g[f==15]=body; g[f==11]=dark; g[f==10]=chest; return g
    s.sp(rec(ROO[0]),120,82,True); s.sp(rec(ROO[3]),180,56,True,10); s.sp(rec(ROO[1]),150,120); s.sp(rec(ROOD[0]),90,96); s.sp(DINGO[0],210,90)
    return s.render()[20:150, 60:290]
V=[variant(8,9,10,9,7),variant(8,9,9,0,10),variant(9,0,8,0,10),variant(9,0,8,0,7),variant(8,9,7,9,1),variant(10,9,8,9,7)]
save(np.vstack([np.hstack(V[:2]),np.hstack(V[2:4]),np.hstack(V[4:])]),"out/colortest.png",3)
