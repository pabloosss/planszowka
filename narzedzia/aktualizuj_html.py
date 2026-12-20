"""Odśwież wbudowane dane gry offline po zmianie planszy, pól lub ikon."""
from pathlib import Path
from base64 import b64encode
from xml.etree import ElementTree
import json
import re

root = Path(__file__).resolve().parents[1]
html = root / 'Album_zycia.html'

def svg(path):
    return 'data:image/svg+xml;base64,' + b64encode(path.read_bytes()).decode('ascii')

def js(value):
    return json.dumps(value, ensure_ascii=False, separators=(',', ':')).replace('<', r'\u003c')

def update(source):
    board = root / 'Trasa.svg'
    fields = json.loads((root / 'pola.json').read_text(encoding='utf-8'))
    w, h = map(int, ElementTree.parse(board).getroot().get('viewBox').split()[-2:])
    icons = {p.stem: svg(p) for p in sorted((root / 'ikony').glob('*.svg'))}
    for i, field in enumerate(fields):
        assert field['nr'] == i+1 and field['ikona'] in icons
        assert 0 <= field['x'] < w and 0 <= field['y'] < h
        assert all(i < d['pole'] < len(fields) for d in field['dalej'])
    data = f'const fields={js(fields)}, images={js(icons)}, w={w}, h={h};'
    image = f'width="{w}" height="{h}" src="{svg(board)}"'
    result, count = re.subn(r'^const fields=.*?;$', lambda m: data, source, flags=re.MULTILINE)
    assert count == 1, 'Nie znaleziono deklaracji danych'
    result, count = re.subn(r'(<img id="board" [^>]*?)width="[^"]+" height="[^"]+" src="[^"]+"', lambda m: m[1]+image, result)
    assert count == 1, 'Nie znaleziono mapy'
    return result

if __name__ == '__main__':
    new = update(html.read_text(encoding='utf-8'))
    html.write_text(new, encoding='utf-8')
