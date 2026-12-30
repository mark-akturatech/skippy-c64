"""Builds skip.prg.

  python3 tools/build.py          assembles the program (needs Java and KickAssembler 5.25)
  uv run tools/build.py --art     draws the graphics again first (needs pillow and numpy)
  python3 tools/build.py --disk   also makes skip.d64, a disk that keeps the records (needs c1541, which comes with VICE)

KickAssembler is found as the command `kickass`, or as the jar file named in KICKASS_JAR.
"""
import os, shutil, subprocess, sys
TOOLS = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(TOOLS)


def assembler():
    if jar := os.environ.get("KICKASS_JAR"): return ["java", "-jar", jar]
    if shutil.which("kickass"): return ["kickass"]
    sys.exit("KickAssembler not found: put `kickass` on the path or name KickAss.jar in KICKASS_JAR")


def main():
    os.makedirs(f"{ROOT}/build", exist_ok=True)
    if "--art" in sys.argv:
        for name in ("gfx_sprites", "gfx_world", "gfx_title"): subprocess.run([sys.executable, f"{TOOLS}/{name}.py"], check=True)
    if os.path.exists(f"{ROOT}/skip.prg"): os.remove(f"{ROOT}/skip.prg")
    r = subprocess.run([*assembler(), f"{ROOT}/main.asm", "-o", f"{ROOT}/skip.prg", "-vicesymbols"], cwd=ROOT, capture_output=True, text=True)
    if r.returncode or not os.path.exists(f"{ROOT}/skip.prg") or "Error" in r.stdout: sys.exit(r.stdout + r.stderr)
    os.replace(f"{ROOT}/main.vs", f"{ROOT}/build/main.vs")
    print(*(l.strip() for l in r.stdout.split("\n") if "program ends" in l), f"-> skip.prg, {os.path.getsize(f'{ROOT}/skip.prg')} bytes")

    if "--disk" in sys.argv:
        disk = f"{ROOT}/skip.d64"
        start = ["-attach", disk, "-delete", "skip"] if os.path.exists(disk) else ["-format", "skip bush rescue,01", "d64", disk]     # the records stay
        subprocess.run(["c1541", *start, "-write", f"{ROOT}/skip.prg", "skip"], check=True, stdout=subprocess.DEVNULL)
        print("-> skip.d64")


main()
