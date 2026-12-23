import sys, re
# watchscan.py run.log : flags dark stretches and frames unlike both neighbours
rows = []
for line in open(sys.argv[1], encoding='latin-1'):
    m = re.match(r'\[ *([\d.]+)\] watch: \S*?f(\d+) (.*)', line)
    if m: rows.append((float(m.group(1)), int(m.group(2)), [int(v) for v in m.group(3).split() if "=" not in v]))
print('shots', len(rows))
def mean(g): return sum(g) / len(g)
def dist(a, b): return sum(abs(x - y) for x, y in zip(a, b)) / len(a)
dark = None
for t, f, g in rows:
    d = mean(g) < 12
    if d and dark is None: dark = (t, f)
    if not d and dark is not None:
        if t - dark[0] > 2.0: print(f'dark {dark[0]:.1f}-{t:.1f} s ({t-dark[0]:.1f} s) frames {dark[1]}-{f}')
        dark = None
if dark: print(f'dark from {dark[0]:.1f} s to the end, frame {dark[1]}')
# flicker: middle differs sharply from both neighbours, neighbours alike
for i in range(1, len(rows) - 1):
    a, b, c = rows[i-1][2], rows[i][2], rows[i+1][2]
    ab, bc, ac = dist(a, b), dist(b, c), dist(a, c)
    if ab > 25 and bc > 25 and ac < 0.4 * min(ab, bc): print(f'odd one out {rows[i][0]:.1f} s frame {rows[i][1]} ({ab:.0f}/{bc:.0f} vs {ac:.0f})')
