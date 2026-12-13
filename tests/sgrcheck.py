import re, sys
allowed = {tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) for h in sys.argv[1:]}
ok_codes = {"", "0", "1", "2", "3", "4", "7", "22", "23", "24", "27", "39", "49", "21"}
bad = set()
for m in re.finditer(r"\x1b\[([0-9;]*)m", sys.stdin.read()):
    p = m.group(1).split(";") if m.group(1) else [""]
    i = 0
    while i < len(p):
        if p[i] in ("38", "48") and i + 1 < len(p) and p[i+1] == "2":
            rgb = tuple(int(x) for x in p[i+2:i+5])
            if p[i] == "48" or rgb not in allowed:
                bad.add(";".join(p))
            i += 5; continue
        if p[i] in ("38", "48") and i + 1 < len(p) and p[i+1] == "5":
            bad.add(";".join(p)); i += 3; continue
        if p[i] not in ok_codes:
            bad.add(";".join(p))
        i += 1
print("OK" if not bad else "NOT IN IMAGE: " + " ".join(sorted(bad)))
