import struct, sys, collections
fmt = '<4I4Q6Q6Q'; sz = struct.calcsize(fmt)
P = int(sys.argv[2]); want = set(range(P-4, P+5))
fr = collections.defaultdict(list)
with open(sys.argv[1], 'rb') as f:
    while True:
        b = f.read(sz * 4096)
        if not b: break
        for o in range(0, len(b) - sz + 1, sz):
            r = struct.unpack_from(fmt, b, o)
            if r[0] in want: fr[r[0]].append(r)
names = ['present','ch','count','inst','rt0','zt','vs','fs','vcb0','vcb1','vcb2','fcb0','fcb1','fcb2','vh0','vh1','vh2','fh0','fh1','fh2']
def key(d): return (d[1], d[4], d[5], d[6], d[7], d[2], d[3])
for p in range(P-2, P+3):
    a, b, c = fr[p-2], fr[p], fr[p+2]
    # align by structural key sequence
    ka = collections.Counter(key(d) for d in a); kb = collections.Counter(key(d) for d in b); kc = collections.Counter(key(d) for d in c)
    extra = [k for k in kb if kb[k] > max(ka[k], kc[k])]; missing = [k for k in set(ka) | set(kc) if ka[k] == kc[k] and kb[k] < ka[k]]
    # value differences for draws matched by order within the same key
    da = collections.defaultdict(list); db = collections.defaultdict(list); dc = collections.defaultdict(list)
    for d in a: da[key(d)].append(d)
    for d in b: db[key(d)].append(d)
    for d in c: dc[key(d)].append(d)
    odd = []
    for k in db:
        for i, d in enumerate(db[k]):
            if i < len(da[k]) and i < len(dc[k]):
                x, z = da[k][i], dc[k][i]
                for j in range(8, 20):
                    if x[j] == z[j] and d[j] != x[j]: odd.append((names[j], k, i))
    print(f'present {p}: extra {len(extra)} missing {len(missing)} odd fields {len(odd)}')
    for e in extra[:4]: print('   extra', ' '.join(f'{v:x}' for v in e))
    for m in missing[:4]: print('   missing', ' '.join(f'{v:x}' for v in m))
    for o in odd[:6]: print('   odd', o[0], ' '.join(f'{v:x}' for v in o[1]), 'n', o[2])
