"""Full test battery. Usage (from the project folder): python3 tests/run_all.py [jobs]
Each job runs in its own copy of the project so save files can't collide."""
import os, re, shutil, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.environ.get("OUT", "/tmp/balatro_tests")
JOBS = []
def add(name, args, env=None): JOBS.append((name, args, env or {}))
for t in ["scoring_test", "describe_test", "save_test", "challenge_test", "music_test"]:
    add("unit_" + t, ["tests/%s.lua" % t])
for s in range(1, 5): add("logic_%d" % s, ["tests/logic_fuzz.lua", "500", str(s)])
for s in range(1, 9): add("play_easy_%d" % s, ["tests/ui_fuzz.lua", "60000", str(s), "easy", "mem"])
for s in range(1, 5): add("play_hard_%d" % s, ["tests/ui_fuzz.lua", "60000", str(s), "hard", "mem"])
for s in range(1, 7): add("idle_%d" % s, ["tests/ui_fuzz.lua", "150000", str(s), "easy", "mem"], {"FUZZ_IDLE": "1"})
for s in range(1, 4): add("vram_tight_%d" % s, ["tests/ui_fuzz.lua", "40000", str(s), "easy", "mem", "460"])
for s in range(1, 3): add("pal_leak_%d" % s, ["tests/ui_fuzz.lua", "40000", str(s), "easy", "mem", "9999", "palleak"])
for s in range(1, 3): add("all_leak_%d" % s, ["tests/ui_fuzz.lua", "40000", str(s), "easy", "mem", "9999", "leak"])
add("marathon", ["tests/ui_fuzz.lua", "400000", "77", "easy", "mem"])

def run(job):
    name, args, env = job
    d = os.path.join(OUT, "w_" + name)
    shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
    for item in ["index.lua", "src", "sprites", "soundbanks", "tests"]:
        src = os.path.join(ROOT, item)
        (shutil.copytree if os.path.isdir(src) else shutil.copy)(src, os.path.join(d, item))
    t0 = time.time()
    p = subprocess.run(["lua5.1"] + args, cwd=d, env=dict(os.environ, **env),
                       capture_output=True, text=True)
    out = p.stdout + p.stderr
    with open(os.path.join(OUT, name + ".log"), "w") as f: f.write(out)
    shutil.rmtree(d, ignore_errors=True)
    bad = p.returncode != 0 or re.search(r"FAIL|LEAK|BLACK|MID-FRAME|errors=[1-9]|UI ERROR|lua5.1:|traceback|problems: [1-9]|[1-9]\d* failed", out)
    if re.search(r"frames=\d+ ok", out) is None and "ui_fuzz" in args[0]: bad = True
    return name, (not bad), time.time() - t0, out

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    n = int(sys.argv[1]) if len(sys.argv) > 1 else os.cpu_count()
    results = []
    with ThreadPoolExecutor(max_workers=n) as ex:
        for name, ok, dt, out in ex.map(run, JOBS):
            last = [l for l in out.strip().splitlines() if l][-3:]
            print("%-16s %s %5.0fs  %s" % (name, "PASS" if ok else "FAIL", dt, " | ".join(last)[:160]), flush=True)
            results.append(ok)
    print("\n%d/%d jobs passed" % (sum(results), len(results)))
    sys.exit(0 if all(results) else 1)
