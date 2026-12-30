import sys, struct, collections
def load(path):
    d=open(path,'rb').read()
    assert d[:4]==b'MThd'
    hl,fmt,nt,div=struct.unpack('>IHHH',d[4:14]); p=8+hl
    notes=[];metas=[];progs=[]
    ti=0
    while p<len(d)-7:
        cid=d[p:p+4]; ln=struct.unpack('>I',d[p+4:p+8])[0]; q=p+8; end=min(q+ln,len(d)); p=q+ln
        if cid!=b'MTrk': continue
        t=0; st=0; on={}
        def vl():
            nonlocal q
            v=0
            while True:
                b=d[q]; q+=1; v=v<<7|b&127
                if b<128: return v
        while q<end:
            t+=vl(); b=d[q]
            if b==0xff:
                k=d[q+1]; q+=2; n=vl(); metas.append((t,ti,k,d[q:q+n])); q+=n
            elif b in(0xf0,0xf7): q+=1; n=vl(); q+=n
            else:
                if b&128: st=b; q+=1
                h=st>>4; ch=st&15; a=d[q]; q+=1; c=0
                if h not in(12,13): c=d[q]; q+=1
                if h==9 and c: on.setdefault((ch,a),[]).append((t,c))
                elif h in(8,9):
                    if on.get((ch,a)): s,v=on[(ch,a)].pop(0); notes.append((s,t-s,ch,a,v,ti))
                elif h==12: progs.append((t,ti,ch,a))
        ti+=1
    return fmt,div,sorted(notes),sorted(metas,key=lambda m:m[:3]),progs
if __name__=='__main__':
    fmt,div,notes,metas,progs=load(sys.argv[1])
    print('format',fmt,'division',div,'notes',len(notes))
    for t,tr,k,v in metas:
        if k in(0x51,0x58,0x59,3): print(t,'track',tr,{0x51:'tempo',0x58:'timesig',0x59:'key',3:'name'}[k], round(60e6/int.from_bytes(v,'big'),1) if k==0x51 else (repr(v[:60]) if k==3 else list(v)))
    print('programs',progs)
    g=collections.defaultdict(list)
    for n in notes: g[(n[5],n[2])].append(n)
    for k,ns in sorted(g.items()):
        poly=sum(1 for a,b in zip(ns,ns[1:]) if b[0]<a[0]+a[1]-div//16)
        print('track/ch',k,'n',len(ns),'range',min(n[3] for n in ns),max(n[3] for n in ns),'beats',ns[0][0]/div,(ns[-1][0]+ns[-1][1])/div,'overlaps',poly)
        print('   16th grid offsets',collections.Counter(round((n[0]*4/div)%1,2) for n in ns).most_common(6))
