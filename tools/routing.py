"""Render top-level SKY130 routing from this specific modten GDSII export."""
import struct
import sys
from pathlib import Path

data = Path(sys.argv[1]).read_bytes()
colors = {67:'96a8b9', 68:'40cdb7', 69:'f9d471', 70:'68baff', 71:'b594ff', 72:'ff9457'}
names, refs, shapes = set(), set(), []
pos = 0
cell = None
while pos < len(data):
    size, kind, dtype = struct.unpack_from('>HBB', data, pos)
    if size < 4 or pos + size > len(data):
        raise ValueError('Bad GDS record')
    payload = data[pos+4:pos+size]
    pos += size
    value = int.from_bytes(payload, 'big', signed=True)
    if kind == 4:
        break
    if kind == 6:
        cell = payload.rstrip(b'\0')
        names.add(cell)
    if kind == 18:
        refs.add(payload.rstrip(b'\0'))
    if cell != b'modten':
        continue
    if kind in (8, 9, 10, 11, 12):
        element, layer, width, cap = kind, None, 0, 0
    elif kind == 13:
        layer = value
    elif kind == 15:
        width = abs(value)
    elif kind == 33:
        cap = value
    elif kind == 48:
        start_ext = value
    elif kind == 49:
        end_ext = value
    elif kind == 16 and element in (8, 9) and layer in colors:
        coords = list(struct.iter_unpack('>ii', payload))
        if cap == 4:
            for a,b,amount in [(0,1,start_ext),(-1,-2,end_ext)]:
                x,y = coords[a]
                dx,dy = x-coords[b][0], y-coords[b][1]
                coords[a] = x+amount*((dx>0)-(dx<0)), y+amount*((dy>0)-(dy<0))
            cap = 0
        points = ' '.join(f'{x},{53720-y}' for x,y in coords)
        color = '#' + colors[layer]
        if element == 8:
            shapes.append(f'<polygon points="{points}" fill="{color}"/>')
        else:
            end = {0:'butt', 1:'round', 2:'square'}[cap]
            shapes.append(f'<polyline points="{points}" fill="none" stroke="{color}" stroke-width="{width}" stroke-linecap="{end}"/>')
if kind != 4 or refs - names or not shapes:
    raise ValueError('Incomplete hierarchy or missing modten routing')
print('<svg xmlns="http://www.w3.org/2000/svg" viewBox="-2000 -2000 57820 57720">')
print('<rect x="-2000" y="-2000" width="57820" height="57720" rx="1400" fill="#09182b"/>')
print('<rect width="53820" height="53720" stroke="#415675" stroke-width="90" fill="none"/>')
print(*shapes, sep='\n')
print('</svg>')
