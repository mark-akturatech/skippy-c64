"""Measures when the title's work for the next frame is done, over the whole tune. It has until line 44."""
from vice import *
with Vice() as v:
    v.until("title_loop", 1, 90); c = v.brk("title_loop"); left = []; frames = []
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 4000
    for k in range(n):
        v.go(); v.wait(); hi, lo = v.read(0xd011, 2); line = lo+256*(hi >> 7)
        left.append((44-line) % 312 if line >= 200 or line < 44 else 44-line)
    late = [k for k, x in enumerate(left) if x <= 0]
    print(n, "frames; lines to spare: least", min(left), "median", sorted(left)[n//2], "| late", len(late), "first at", late[:15])
