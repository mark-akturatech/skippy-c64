from scenes import *
from PIL import ImageFont
def dist(x, y, pts):
    best = 9e9
    for (a,b),(c,d) in zip(pts, pts[1:]):
        t = max(0, min(1, ((x-a)*(c-a)+(y-b)*(d-b))/((c-a)**2+(d-b)**2+1e-9))); best = min(best, math.hypot(x-a-t*(c-a), y-b-t*(d-b)))
    return best
def track(pts, w): return lambda x,y: dist(x,y,pts) > w
def river(pts, w): return lambda x,y: dist(x,y,pts) < w
none = lambda x,y: False
R = {}
# 1 exploring, help bubble on the edge
s = Scene(); s.terrain(track([(0,8),(7,7.5),(12,5),(21,4)],1.7), river([(3,-1),(5,3),(2,4.6),(-1,5)],1.1))
for c,r,v in [(12,5,0),(18,3,1),(33,17,0),(1,18,1),(8,20,0),(29,5,1),(25,19,1)]: s.gum(c,r,v)
for c,r,v in [(24,3,1),(35,10,2),(15,18,3),(6,11,1)]: s.bush(c,r,v)
s.rock(21,17); s.rock(3,14); s.log(27,12)
s.sp(ROO[3],138,82,True,14); s.sp(WOMBAT[0],40,132); s.sp(bubble("HELP!",36),268,50); R["1-explore"]=(s,hud(0,3,150,"SOMEONE NEEDS HELP!",.9))
# 2 river, bridge, croc, dingoes
s = Scene(); s.terrain(track([(0,3),(8,3),(21,3)],1.6), river([(9,-1),(10,3),(9,7),(11,12)],1.7))
s.bridge(13,4,14)
for c,r,v in [(1,14,0),(6,19,1),(33,15,1),(29,20,0),(34,3,0)]: s.gum(c,r,v)
for c,r,v in [(10,10,1),(28,10,2),(4,1,3)]: s.bush(c,r,v)
s.rock(26,14); s.rock(12,17)
s.sp(ROO[2],160,20,True,8); s.sp(DINGO[2],92,34,True); s.sp(DINGO[0],44,48,True); s.sp(CROC[1],150,100); s.sp(SNAKE[0],236,62)
s.sp(bubble("HELP!",36),268,84); R["2-river-crossing"]=(s,hud(2,2,1240,"DINGOES! HOP FOR IT!",.6))
# 3 found: kid in the well
s = Scene(); s.terrain(track([(0,10),(6,8),(10,6),(13,6)],3.0), none)
for c,r,v in [(1,5,0),(8,4,1),(33,7,1),(34,19,0),(27,20,1),(0,20,1)]: s.gum(c,r,v)
s.well(21,9)
for c,r,v in [(30,11,1),(14,17,2),(18,4,3)]: s.bush(c,r,v)
s.rock(29,15); s.log(9,14,5)
s.sp(WELL[0],180,66); s.sp(ROO[0],138,84,True); 
s.sp(bubble("SKIP! GO GET SOME HELP!",86),112,42); s.sp(arrow(),290,76); R["3-kid-in-well"]=(s,hud(2,3,1500,"FIND THE RANGER",.75))
# 4 ranger station
s = Scene(); s.terrain(track([(10,6),(10,9),(3,9.5),(-1,9)],2.0), none)
s.hut(13,3); s.fence(1,8,11); s.fence(27,8,12); s.sign(29,11,"RANGER")
for c,r,v in [(2,6,0),(31,6,1),(34,18,0),(27,20,1)]: s.gum(c,r,v)
for c,r,v in [(8,5,2),(26,14,1),(4,14,3)]: s.bush(c,r,v)
s.sp(RANGER[1],156,78); s.sp(ROO[4],104,118,False,8); s.sp(bubble("LEAD THE WAY, SKIP!",22),146,52); s.sp(np.fliplr(arrow()),6,122)
R["4-ranger-station"]=(s,hud(2,3,1750,"TAKE HIM TO THE WELL",.7))
# 5 night maze, lantern circle
s = Scene(bg=11,mc1=0,mc2=14); s.terrain(track([(0,6),(6,6),(6,2),(12,2),(12,8),(18,8),(21,8)],1.2), none)
for c,r,v in [(16,10,0),(10,17,1),(17,15,1),(29,10,0),(27,20,1),(12,20,0),(18,20,0),(4,8,1)]: s.gum(c,r,v)
for c,r,v in [(9,6,1),(17,16,2),(30,12,1)]: s.bush(c,r,v)
s.rock(27,17)
s.sp(ROO[1],186,92,True); s.sp(RANGER[1],180,48,True); s.sp(eyes(),262,122); s.sp(eyes(),70,60); s.sp(DINGO[3],226,82); s.light([(186,90,74)])
s.sp(bubble("HELP!",36),268,20); R["5-night-maze"]=(s,hud(6,2,5320,"STAY CLOSE TO SKIP",.35,7))
# 6 shooters
s = Scene(mc2=7); s.terrain(track([(-1,6),(21,6)],3.1), none)
for c,r,v in [(2,4,0),(10,3,1),(22,3,0),(30,4,1),(5,20,1),(24,20,0),(33,20,1)]: s.gum(c,r,v)
s.rock(12,12); s.rock(22,9); s.rock(8,8); s.bush(30,15,1); s.log(17,16,4)
s.sp(SHOOTER[1],282,66); s.sp(SHOOTER[2],290,98); s.sp(ROO[3],120,72,False,16); s.sp(RANGER[2],58,100)
B = np.full((21,24),-1); B[9:12,2:9]=0; B[10,3:8]=1; F=np.full((21,24),-1)
for a in range(8):
    for q in range(2,8): F[int(10+q*math.sin(a*math.pi/4)), int(12+q*math.cos(a*math.pi/4))] = 7 if q>3 else 1
F[8:13,10:15]=1
s.spr += [(B,x,y,False,None) for x,y in ((214,66),(160,66),(236,98))]; s.sp(F,260,66)
R["6-shooters"]=(s,hud(9,1,9870,"SHOOTERS! USE THE ROCKS",.5,2))
# 7 rescue
s = Scene(); s.terrain(track([(10,6),(21,7)],3.4), river([(0,12),(3,10),(2,6),(-1,4)],1.3))
for c,r,v in [(1,4,0),(9,3,1),(25,3,0),(34,4,1),(10,20,1),(33,20,0)]: s.gum(c,r,v)
s.log(24,13,5); s.rock(14,15); s.bush(28,17,2); s.bush(11,8,1)
s.sp(HURT[0],160,82); s.sp(RANGER[0],186,80); s.sp(ROO[0],126,80,True); s.sp(bubble("GOOD ON YA, SKIP!",112),76,52)
R["7-rescued"]=(s,hud(3,3,2750,"RESCUED! +1000",1))
import sys
for k,(s,h) in R.items(): s.render(h, f"out/{k}.png")
# 0 title: sunset
a = np.full((236,368),0); T = a[18:218,24:344]
sky=[6,6,4,4,2,10,8,7]; 
for y in range(128):
    q=y/16; i=int(q); T[y]=sky[i]
    if i<7 and q-i>.5 and y%2==(0 if q-i<.8 else 0): T[y]=sky[i+1]
yy,xx=np.mgrid[0:200,0:320]; T[(((xx-160)/46)**2+((yy-122)/42)**2<1)&(yy<128)]=7; T[(((xx-160)/46)**2+((yy-122)/42)**2<1)&(yy<128)&(yy>96)&(yy%6<2)]=8
hill=118-10*np.sin(np.arange(320)/47)-3*np.sin(np.arange(320)/13); T[(yy>hill)&(yy<150)]=9
for y in range(128,200): T[y]=0
uluru=np.where(abs(np.arange(320)-250)<56, 112-22*(1-(abs(np.arange(320)-250)/56)**4),999); T[(yy>uluru)&(yy<128)&(T!=9)]=2
def tree(x,b,sc):
    for (dx,dy,rx,ry) in [(-12,-50,14,9),(10,-58,17,10),(0,-70,14,8),(20,-44,9,6)]:
        T[(((xx-x-dx*sc)/(rx*sc))**2+((yy-b-dy*sc)/(ry*sc))**2+.15*np.sin(xx*1.1)+.15*np.sin(yy*1.7)<1)]=0
    for k in range(int(60*sc)): T[b-k, int(x+4*math.sin(k/14)):int(x+4*math.sin(k/14)+max(2,7*sc-k*.08))]=0
tree(34,140,1.35); tree(292,138,1.1)
K=3.6
im=Image.new("L",(320*4,200*4)); d=ImageDraw.Draw(im)
def L(p,w):                                  # the same figure, drawn large
    for (a,b,u,v) in zip(p,p[1:],w,w[1:]):
        for t in np.linspace(0,1,60):
            X=(160+(12-(a[0]+(b[0]-a[0])*t))*K)*4; Y=(51+(a[1]+(b[1]-a[1])*t)*K)*4; r=(u+(v-u)*t)/2*K*4; d.ellipse([X-r,Y-r,X+r,Y+r],255)
L([(14,13),(9.4,9),(7,6.6),(6,5)],[7.6,4.6,2.7,2.6]); L([(6,5),(2.6,6.2)],[2.7,1.2]); L([(6.6,4.4),(7.4,1.2)],[1.4,.5]); L([(5.8,4.2),(5.6,1.2)],[1.3,.5])
L([(14.5,13),(18.5,17.6),(23,19.6),(27,19.9)],[5,2.6,1.6,.7]); L([(13.6,13.6),(10.4,16)],[6.4,3]); L([(10.4,16),(14.4,18.8)],[2.4,1.4]); L([(14.4,19.6),(7.4,19.9)],[1.5,1])
L([(9,9.6),(6.6,12),(5,11.6)],[1.9,1.2,.8])
m=np.asarray(im,float).reshape(200,4,320,4).mean((1,3))>120; T[m&(yy<128)]=0
f=ImageFont.truetype("/usr/share/fonts/noto/NotoSerif-Black.ttf",46) if __import__("os").path.exists("/usr/share/fonts/noto/NotoSerif-Black.ttf") else ImageFont.load_default(46)
def logo(t,y,f):
    im=Image.new("L",(160,60)); d=ImageDraw.Draw(im); im2=Image.new("L",(320,60)); d=ImageDraw.Draw(im2); w=d.textlength(t,font=f); d.text(((320-w)/2,0),t,255,font=f)
    m=np.asarray(im2)>120; o=m.copy()
    for _ in range(3): o=grow(o)
    top=np.where(m.any(1))[0]; t0,t1=top[0],top[-1]
    for j in range(60):
        if y+j>=200: break
        r=T[y+j]; r[np.roll(o[max(0,j-2)],2)]=0; r[o[j]]=0; c=[1,7,7,10,8,8,2][min(6,max(0,int((j-t0)/(t1-t0+1)*7)))]; r[m[j]]=c
logo("SKIP!",0,f)
for t,y,c in [("BUSH RESCUE",138,7),("FIND THEM.  FETCH HELP.  LEAD THE WAY.",156,13),("PRESS FIRE TO HOP",182,1)]: text(T,160-len(t)*4,y,t,c)
save(a,"out/0-title.png",3)
# hop animation
fr=[]
for k in range(40):
    i=[0,1,2,3,3,3,4,1][k%8]; h=[0,0,8,15,18,14,6,0][k%8]
    g=np.full((60,184),8); g[46:]=5; g[46:48:1, ::2]=13; x=170-k*5
    for j in range(5):
        for q in range(20):
            if ((q-9.5)/9.5)**2+((j-2)/2.4)**2<1 and (q+j)%2==0 and 0<=x+2+q<184: g[43+j,x+2+q]=0
    put(g,ROO[i],x,25-h); fr.append(Image.fromarray(np.kron(np.array(PAL,np.uint8)[g],np.ones((4,4,1),np.uint8))))
fr[0].save("out/hop.gif",save_all=True,append_images=fr[1:],duration=80,loop=0)
ims=[Image.open(f"out/{n}.png").resize((736,472),0) for n in ["0-title",*R]]
S_=Image.new("RGB",(736*2,472*4)); [S_.paste(i,(n%2*736,n//2*472)) for n,i in enumerate(ims)]; S_.save("out/overview.png")
