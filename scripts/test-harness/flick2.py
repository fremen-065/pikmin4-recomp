import sys, re
rows = []
for line in open(sys.argv[1], encoding='latin-1'):
    m = re.match(r'\[ *([\d.]+)\] watch: \S*?f(\d+) (.*)', line)
    if m: rows.append((float(m.group(1)), int(m.group(2)), [int(v) for v in m.group(3).split() if "=" not in v]))
t0 = float(sys.argv[2]) if len(sys.argv) > 2 else 0
n = 0
for i in range(1, len(rows) - 1):
    if rows[i][0] < t0: continue
    a, b, c = rows[i-1][2], rows[i][2], rows[i+1][2]
    cells = [k for k in range(144) if abs(b[k]-a[k]) > 30 and abs(b[k]-c[k]) > 30 and abs(a[k]-c[k]) < 12 and (b[k]-a[k])*(b[k]-c[k]) > 0]
    if len(cells) >= 2:
        n += 1
        if n <= 25: print(f'{rows[i][0]:.1f} s frame {rows[i][1]}: {len(cells)} cells, e.g. cell {cells[0]} {a[cells[0]]}->{b[cells[0]]}->{c[cells[0]]}')
print('flagged', n, 'of', sum(1 for r in rows if r[0] >= t0))
