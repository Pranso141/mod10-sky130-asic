"""Reconcile this archived modten DEF with Genus and Innovus reports."""
from pathlib import Path
from collections import Counter
from decimal import Decimal as D
import re

root = Path(__file__).resolve().parents[1]
layout = (root/'results/pnr/modten_final.def').read_text()
def check(actual, expected):
    if actual != expected:
        raise ValueError(f'Found {actual}, expected {expected}')

rows = re.findall(r'^ROW \S+ unithd (\d+) (\d+) \S+ DO (\d+) BY 1 STEP (\d+) 0', layout, re.M)
rows = sorted([tuple(map(int,r)) for r in rows], key=lambda r:r[1])
check(rows, [(11960,11900+2720*i,65,460) for i in range(11)])
check(re.search(r'DIEAREA .*',layout)[0], 'DIEAREA ( 0 0 ) ( 53820 53720 ) ;')
taps = re.findall(r'^- WELLTAP_.*?FIXED \( (\d+) (\d+) \)',layout,re.M)
check(sorted((int(x),int(y)) for x,y in taps), sorted((x,r[1]) for r in rows for x in (11960,24840,37720)))
fill = Counter(map(int,re.findall(r'^- \S+ sky130_fd_sc_hd__fill_(\d+) ',layout,re.M)))
check(fill, {8:60,4:5,2:19,1:20})
usable = sum(r[2] for r in rows)-len(taps)
logic = usable-sum(k*v for k,v in fill.items())
area = logic*D('0.46')*D('2.72')
genus = (root/'reports/synth/genus_area.rpt').read_text()
check(area.quantize(D('.001')),D(re.search(r'modten +NA +16 +([\d.]+)',genus)[1]))
print(f'{logic} logic sites, {area} um^2, {logic/usable:.2%} excluding taps')
special = layout.split('SPECIALNETS 2 ;')[1].split('END SPECIALNETS')[0]
for net in ('VPWR','VGND'):
    section = special.split('- '+net+' ')[1].split('\n- ')[0]
    vias = Counter(re.findall(r'\) (M\dM\d_PR_1)',section))
    check(list(sorted(vias.values())),[4,12,12,12])
    cuts = 0
    for name,n in vias.items():
        via = layout.split('- '+name+'\n')[1].split(';')[0]
        a,b = map(int,re.search(r'ROWCOL (\d+) (\d+)',via).groups())
        cuts += n*a*b
    check(cuts,160)
    print(net, sum(vias.values()),'via instances,',cuts,'cuts')
report = (root/'reports/pnr/innovus_timing.rpt').read_text()
for i,expected in enumerate(('2.291','2.315'),1):
    path = report.split(f'Path {i}:')[1].split('#---')[0]
    def field(label):
        return D(re.search(label+r':[-+=] +([\d.]+)',path)[1])
    arrival = field('Launch Clock') + field('Data Path') + (field('Input Delay') if i==1 else 0)
    required = field('Clock Edge')-field('Uncertainty')-field('Setup' if i==1 else 'Output Delay')
    check(required,field('Required Time'))
    check(required-arrival,field('Slack'))
    check(required-arrival,D(expected))
    print(f'Path {i}: {required} - {arrival} = +{required-arrival} ns')
