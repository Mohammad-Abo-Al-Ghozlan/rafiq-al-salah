"""Copies the hadiths the app uses out of HadeethEnc's Arabic CSV.

    python3 -I tool/import_hadeethenc.py path/to/HadeethEnc.com_ar-vX.Y.Z.csv

Fields are copied exactly as published. HadeethEnc's permission forbids any
change, so report a mistake to them instead of fixing it here.
"""

import csv
import io
import json
import re
import sys
from pathlib import Path

SEED = Path(__file__).resolve().parent.parent / 'assets' / 'seed'

# Dhikr item id -> HadeethEnc hadith id.
LINKS = {
    'ramadan-iftar': '65511',
    'ramadan-host': '10110',
    'ramadan-call-on-me': '5496',
    'after-salah-istighfar': '10947',
    'after-salah-salam': '10947',
    'after-salah-help-me': '3518',
    'after-salah-tasbih': '10948',
    'after-salah-tahmid': '10948',
    'after-salah-takbir': '10948',
    'after-salah-tahlil': '10948',
    'quran-2-201': '5502',
    'quran-21-87': '65919',
}

FIELDS = {
    'id': 'id',
    'text': 'hadith_text',
    'explanation': 'explanation',
    'benefits': 'benefits',
    'grade': 'grade',
    'takhrij': 'takhrij',
    'link': 'link',
}


def main(path: str) -> None:
    csv.field_size_limit(10**9)
    content = Path(path).read_bytes().decode('utf-8-sig')
    rows = list(csv.reader(io.StringIO(content, newline='')))
    notice, header = rows[0][0], rows[1]
    hadiths = {row[0]: dict(zip(header, row)) for row in rows[2:]}
    version = re.search(r'\((v[\d.]+)\)', notice).group(1)

    missing = sorted(set(LINKS.values()) - hadiths.keys())
    if missing:
        sys.exit(f'Not in this file: {", ".join(missing)}')

    output = {
        'version': version,
        'notice': notice,
        'items': [
            {key: hadiths[number][column] for key, column in FIELDS.items()}
            for number in sorted(set(LINKS.values()), key=int)
        ],
    }
    write(SEED / 'hadiths.json', output)

    adhkar = json.loads((SEED / 'adhkar.json').read_text(encoding='utf-8'))
    for item in adhkar['items']:
        if item['id'] in LINKS:
            item['hadithId'] = LINKS[item['id']]
    write(SEED / 'adhkar.json', adhkar)


def write(path: Path, value: object) -> None:
    text = json.dumps(value, ensure_ascii=False, indent=2) + '\n'
    path.write_bytes(text.encode('utf-8'))


if __name__ == '__main__':
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
