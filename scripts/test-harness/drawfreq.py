import struct, sys, collections
fmt = '<4I4Q6Q6Q'; sz = struct.calcsize(fmt)
rt = int(sys.argv[2], 16)
per = collections.Counter(); keys = collections.defaultdict(collections.Counter)
with open(sys.argv[1], 'rb') as f:
    while True:
        b = f.read(sz * 4096)
        if not b: break
        for o in range(0, len(b) - sz + 1, sz):
            r = struct.unpack_from(fmt, b, o)
            if r[4] == rt: per[r[0]] += 1; keys[r[0]][(r[2], r[3], r[6] & 0xffff)] += 1
hist = collections.Counter(per.values()); print('draws into target per present:', dict(sorted(hist.items())))
odd = [p for p, n in per.items() if n != hist.most_common(1)[0][0]]
print('presents with an unusual count:', sorted(odd)[:40])
