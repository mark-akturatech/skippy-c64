"""Makes resources/skip.sid and its song lengths from the game's own player."""
import hashlib, os, struct, subprocess, sys
TOOLS = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(TOOLS)
sys.argv = [sys.argv[0]]
KICKASS = ["java", "-jar", os.environ["KICKASS_JAR"]] if "KICKASS_JAR" in os.environ else ["kickass"]
FRAMES = [3488, 6614, 140, 4, 9, 25, 10, 12, 46, 33, 9, 18, 16, 10, 24, 18, 29, 26, 33]        # title, game, death, then the effects
os.makedirs(f"{ROOT}/build", exist_ok=True)
subprocess.run([*KICKASS, f"{TOOLS}/sid.asm", "-o", f"{ROOT}/build/sid.prg"], check=True, stdout=subprocess.DEVNULL)
text = lambda s: s.encode("latin-1").ljust(32, b"\0")
head = struct.pack(">4sHHHHHHHI", b"PSID", 2, 0x7C, 0, 0x1000, 0x1003, len(FRAMES), 1, 0)
head += text("Skip! Bush Rescue") + text("Eric Jupp, arranged") + text("2026") + struct.pack(">HBBH", 0b010100, 0, 0, 0)
data = head + open(f"{ROOT}/build/sid.prg", "rb").read()
open(f"{ROOT}/resources/skip.sid", "wb").write(data)
length = lambda f: "%d:%02d" % divmod(max(1, round(f / 50.12)), 60)
open(f"{ROOT}/resources/skip.songlengths", "w").write(f"[Database]\n; skip.sid\n{hashlib.md5(data).hexdigest()}={' '.join(map(length, FRAMES))}\n")
print("resources/skip.sid,", len(data), "bytes,", len(FRAMES), "songs")
