from play import *
P=["play_music","move_water","move_skip","move_ranger","move_enemies","move_bullets","run_time_bar","move_camera","draw_actors","sort_sprites","swap_screens","draw_ahead","work_on_way_map"]
with Game() as g:
    g.start(int(sys.argv[2])); play(g, limit=int(sys.argv[1]), log=lambda s:0); g.unbrk(g.stop)
    a={g.sym[p]:p for p in P}
    for x in a: g.brk(x)
    rows=[]; cur=[]; seen=set(); off=0; dirs=[0x9,0x5,0x6,0xa,1,2,4,8]
    for k in range(6000):
        g.go(); g.wait(); r=g.cmd(0x31,b"\0"); n=struct.unpack("<H",r[:2])[0]; o=2; v={}
        for _ in range(n): v[r[o+1]]=struct.unpack("<H",r[o+2:o+4])[0]; o+=r[o]+1
        name=a.get(v[3])
        if name=="play_music":
            if cur: rows.append(cur)
            cur=[]; seen=set(); 
            if len(rows)%50==0: g.write("data__joystick_test",[0xff^random.choice(dirs)]); g.write("cnt__hearts",[3]); g.write("cnt__time_left",[60])
        if name in seen or not name: continue
        hi,lo=g.read(0xd011,2); line=((lo+256*(hi>>7))-249)%312; seen.add(name); cur.append((name,line,g.one("cnt__late_frames"),g.one("flag__are_lower_colors_due")))
    A=[[(cur[i+1][0], (cur[i+1][1]-cur[i][1])%312) for i in range(len(cur)-1)] for cur in rows]
    c={}
    for r in A:
        for n,d in r: c.setdefault(n,[]).append(d)
    for n in c: x=sorted(c[n]); print(f"{n:12} until: median {x[len(x)//2]} p95 {x[int(len(x)*.95)]} max {x[-1]}")
    late=[i for i in range(1,len(rows)) if rows[i][0][2]!=rows[i-1][0][2]]; print(len(rows),"frames, late",len(late))
    for i in late[:6]:
        for q in rows[i-1:i+1]: print(" ".join(f"{n[:9]}:{l}" for n,l,_,_ in q))
        print()
