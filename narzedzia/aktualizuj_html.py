"""Odśwież mapę, opisy, nagrody i ilustracje w jednoplikowej grze offline."""
from pathlib import Path
from base64 import b64encode
from xml.etree import ElementTree
import json
import re
import struct

root = Path(__file__).resolve().parents[1]
html = root / 'Album_zycia.html'

def encode(path):
    return b64encode(path.read_bytes()).decode('ascii')

def svg(path):
    return 'data:image/svg+xml;base64,' + encode(path)

def js(value):
    return json.dumps(value, ensure_ascii=False, separators=(',', ':')).replace('<', r'\u003c')

def webp_size(path):
    with path.open('rb') as f:
        header = f.read(30)
    assert header[:4] == b'RIFF' and header[8:12] == b'WEBP', path
    kind = header[12:16]
    if kind == b'VP8 ':
        return [v & 16383 for v in struct.unpack_from('<HH', header, 26)]
    if kind == b'VP8L':
        value = int.from_bytes(header[21:25], 'little')
        return [1+(value & 16383),1+((value >> 14) & 16383)]
    if kind == b'VP8X':
        return [1+int.from_bytes(header[i:i+3], 'little') for i in [24,27]]
    raise ValueError(f'Nieznany nagłówek WebP w {path}')

def update(source):
    board = root / 'Trasa.svg'
    fields = json.loads((root / 'pola.json').read_text(encoding='utf-8'))
    w, h = map(int, ElementTree.parse(board).getroot().get('viewBox').split()[-2:])
    icons = {p.stem: svg(p) for p in sorted((root / 'ikony').glob('*.svg'))}
    images = {int(p.stem): p for p in sorted((root / 'karty').glob('*.webp'))}
    sheets = {key: webp_size(path) for key,path in images.items()}
    assert len(fields) == len({f['historia'] for f in fields}) == len({tuple(f['kadr']) for f in fields})
    for i, field in enumerate(fields):
        assert field['nr'] == i+1 and field['ikona'] in icons and field['historia'].strip()
        assert 0 <= field['x'] < w and 0 <= field['y'] < h
        assert all(i < d['pole'] < len(fields) for d in field['dalej'])
        k, x, y, cw, ch = field['kadr']
        sw, sh = sheets[k]
        assert 0 <= x < x+cw <= sw and 0 <= y < y+ch <= sh
    art = '\n'.join('.s'+str(k)+'{background-image:url("data:image/webp;base64,'+encode(path)+'")}' for k,path in images.items())
    data = f'const fields={js(fields)}, images={js(icons)}, w={w}, h={h};'
    image = f'width="{w}" height="{h}" src="{svg(board)}"'
    result, count = re.subn(r'^const fields=.*?;$', lambda m: data, source, flags=re.MULTILINE)
    assert count == 1, 'Nie znaleziono deklaracji danych'
    result, count = re.subn(r'^const sheets=.*?;$', lambda m: 'const sheets='+js(sheets)+';', result, flags=re.MULTILINE)
    assert count == 1, 'Nie znaleziono opisu arkuszy'
    result, count = re.subn(r'/\* ARTWORK \*/.*?/\* END ARTWORK \*/', lambda m: '/* ARTWORK */\n'+art+'\n/* END ARTWORK */', result, flags=re.DOTALL)
    assert count == 1, 'Nie znaleziono ilustracji'
    result, count = re.subn(r'(<img id="board" [^>]*?)width="[^"]+" height="[^"]+" src="[^"]+"', lambda m: m[1]+image, result)
    assert count == 1, 'Nie znaleziono mapy'
    return result

if __name__ == '__main__':
    new = update(html.read_text(encoding='utf-8'))
    html.write_text(new, encoding='utf-8')
