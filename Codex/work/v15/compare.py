"""Compare matched runs using the same starting purchases and steering policy."""
import json
import re
from pathlib import Path
from statistics import median
from collections import Counter


def load(name):
    text = Path(__file__).with_name(name).read_text()
    assert 'FAILED=0' in text and 'ERROR:' not in text and 'FAIL ' not in text
    out = {}
    for line in text.splitlines():
        if not line.startswith('JOURNEY '):
            continue
        tag = line.split()[1]
        assert tag not in out
        row = dict(re.findall(r'(\w+)=([0-9./-]+)', line))
        row['ids'] = json.loads(line.split(' ids=')[1])
        row.update(json.loads(line.split(' counts=')[1].split(' ids=')[0]))
        out[tag] = row
    assert len(out) == 90
    return out


active, passive = load('active.txt'), load('passive.txt')
for size in (3,5,8):
    tags = [f'{size}-{k}' for k in range(10000,10030)]
    for tag in tags:
        a,b = active[tag],passive[tag]
        assert a['ids'] == b['ids'] and a['map'] == b['map']
        assert b['fan'] == b['dashes'] == 0
        assert all(r['clear'] == '0' or r['rooms'] == '24' for r in (a,b))
    for kind,rows in [('active',active),('movement only',passive)]:
        group = [rows[key] for key in tags]
        wins = sum(int(r['clear']) for r in group)
        net = median(float(r['net']) for r in group)
        rate = median(60*float(r['net'])/float(r['time']) for r in group)
        stops = Counter(r['stop'] for r in group if r['clear']=='0')
        print(f'{size} {kind}  clears={wins}/30  median_net={net:.0f}  median_net_per_minute={rate:.2f}  stops={dict(stops)}')
    pairs = [k for k in tags if active[k]['clear'] == passive[k]['clear'] == '1']
    times = [[float(group[k]['time']) for k in pairs] for group in [active, passive]]
    diff = [b-a for a,b in zip(*times)]
    print(f'  paired clears={len(pairs)}  active={median(times[0]):.2f}s  movement only={median(times[1]):.2f}s  median within-pair saving={median(diff):.2f}s  faster={sum(d>0 for d in diff)}')
