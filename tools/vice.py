"""Runs the game in a hidden VICE and talks to it through the binary monitor."""
import sys, socket, struct, subprocess, time, os, re, signal, random
import numpy as np
from PIL import Image
from shapes import PAL
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
class Vice:
    def __init__(self, prg="skip.prg", warp=True, extra=()):
        self.port = random.SystemRandom().randrange(20000, 40000)
        cmd = ["xvfb-run", "-n", str(random.SystemRandom().randrange(100, 9000)), "x64sc", "-default", "-pal", "-sounddev", "dummy", "-binarymonitor", "-binarymonitoraddress", f"ip4://127.0.0.1:{self.port}",
               "-autostartprgmode", "1", *(["-warp"] if warp else []), *extra, "-autostart", os.path.join(ROOT, prg)]
        self.p = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        self.id = 0; self.events = []
        for _ in range(100):
            try: self.s = socket.create_connection(("127.0.0.1", self.port), timeout=30); break
            except OSError: time.sleep(.1)
        self.sym = {m[2]: int(m[1], 16) for m in re.finditer(r"al C:([0-9a-f]+) \.(\S+)", open(f"{ROOT}/build/main.vs").read())}
    def _read(self, n):
        b = b""
        while len(b) < n:
            c = self.s.recv(n-len(b))
            if not c: raise EOFError
            b += c
        return b
    def _packet(self):
        h = self._read(12); ln, typ, err, rid = struct.unpack("<IBBI", h[2:]); return typ, err, rid, self._read(ln)
    def cmd(self, c, body=b""):
        self.id += 1; self.s.sendall(struct.pack("<BBIIB", 2, 2, len(body), self.id, c)+body)
        while True:
            t, e, r, b = self._packet()
            if r == self.id:
                if e: raise RuntimeError(f"monitor error {e} on {c:#x}")
                return b
            self.events.append((t, b))
    def read(self, a, n=1):
        a = self.sym.get(a, a) if isinstance(a, str) else a
        return self.cmd(1, struct.pack("<BHHBH", 0, a, a+n-1, 0, 0))[2:]
    def write(self, a, data):
        a = self.sym.get(a, a) if isinstance(a, str) else a; data = bytes(data)
        self.cmd(2, struct.pack("<BHHBH", 0, a, a+len(data)-1, 0, 0)+data)
    def brk(self, a):
        a = self.sym[a] if isinstance(a, str) else a
        return struct.unpack("<I", self.cmd(0x12, struct.pack("<HHBBBB", a, a, 1, 1, 4, 0))[:4])[0]
    def unbrk(self, n): self.cmd(0x13, struct.pack("<I", n))
    def go(self): self.events = [e for e in self.events if e[0] != 0x62]; self.cmd(0xaa)
    def wait(self, timeout=60):
        self.s.settimeout(timeout)
        for k, e in enumerate(self.events):
            if e[0] == 0x62: self.events = self.events[k+1:]; return
        while True:
            t, e, r, b = self._packet()
            if t == 0x62: return
    def until(self, a, n=1, timeout=60):
        c = self.brk(a)
        for _ in range(n): self.go(); self.wait(timeout)
        self.unbrk(c)
    def pic(self, path=None, scale=1):
        b = self.cmd(0x84, bytes([1, 0])); fl, = struct.unpack("<I", b[:4]); w, h, xo, yo, iw, ih, bpp = struct.unpack("<HHHHHHB", b[4:17])
        a = np.frombuffer(b[4+fl+4 if False else len(b)-w*h:], np.uint8).reshape(h, w)[max(0,yo-20):yo+ih+16, max(0,xo-16):xo+iw+16]
        im = Image.fromarray(np.array(PAL+[(255,0,255)]*240, np.uint8)[a])
        if scale > 1: im = im.resize((im.width*scale, im.height*scale), 0)
        if path: im.save(path)
        return im
    def close(self):
        try: self.cmd(0xbb)
        except Exception: pass
        time.sleep(.2)
        try: os.killpg(self.p.pid, signal.SIGTERM)
        except ProcessLookupError: pass
    def __enter__(self): return self
    def __exit__(self, *a): self.close()
