import struct, sys, collections
# texodd.py draws.bin P : draws of present P whose texture surfaces differ from both same-parity neighbours that agree
fmt = '<4I4Q6Q6Q6Q6I'; sz = struct.calcsize(fmt)
P = int(sys.argv[2]); want = set(range(P-5, P+6))
fr = collections.defaultdict(list)
with open(sys.argv[1], 'rb') as f:
    while True:
        b = f.read(sz * 4096)
        if not b: break
        for o in range(0, len(b) - sz + 1, sz):
            r = struct.unpack_from(fmt, b, o)
            if r[0] in want: fr[r[0]].append(r)
def key(d): return (d[1], d[4], d[5], d[6], d[7], d[2], d[3])
for p in range(P-2, P+3):
    for step in (1, 2):
        a, b, c = fr[p-step], fr[p], fr[p+step]
        da, db, dc = (collections.defaultdict(list) for _ in range(3))
        for d in a: da[key(d)].append(d)
        for d in b: db[key(d)].append(d)
        for d in c: dc[key(d)].append(d)
        odd = []
        for k in db:
            for i, d in enumerate(db[k]):
                if i < len(da[k]) and i < len(dc[k]):
                    x, z = da[k][i], dc[k][i]
                    for j in range(20, 26):
                        if x[j] == z[j] and d[j] != x[j]: odd.append((j - 20, k, i, x[j], d[j], d[j+6]))
        print(f'present {p} vs +-{step}: {len(odd)} odd textures')
        for o in odd[:6]: print(f'   tex{o[0]} draw rt={o[1][1]:x} vs={o[1][4]&0xffffffff:x} fs={o[1][4]>>32:x} n{o[2]}: {o[3]:x} -> {o[4]:x} (handle {o[5]:x})')
