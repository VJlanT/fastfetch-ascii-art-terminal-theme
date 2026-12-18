"""logo-convert: a photo taken away while it waits to finish arriving is skipped, and the
run goes on (it used to stop on it). In a throwaway home: nothing of yours touched."""
import importlib.machinery, os, subprocess, tempfile, threading, time
d = tempfile.mkdtemp(); os.environ["HOME"] = d
os.makedirs(os.path.join(d, "Pictures", "logos-in"))
m = importlib.machinery.SourceFileLoader("lc", os.path.join(os.path.dirname(os.path.realpath(__file__)), "..", "bin", "logo-convert")).load_module()
p = os.path.join(m.IN_DIR, "gone.jpg")
open(p, "wb").write(b"\xff\xd8 half a jpeg")          # still arriving: never complete
threading.Timer(1.5, os.remove, [p]).start()            # then taken back
t = time.monotonic()
try:
    ok = m.process(p)
    crashed = False
except Exception as e:
    crashed, ok = e, None
print(("PASS  " if not crashed and ok is False and time.monotonic() - t < 10 and not os.listdir(os.path.join(m.IN_DIR))
       else f"FAIL  ({crashed!r}) ") + "logo-convert: a photo taken away while it arrives is skipped, not a crash (the others still go)")
