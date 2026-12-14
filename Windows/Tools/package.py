"""Package a Release build and a checked set of exported cursor files."""
import argparse
import hashlib
import json
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

WINDOWS = Path(__file__).resolve().parents[1]
BUILD = WINDOWS / 'bin' / 'Release' / 'net48'
ROLES = {
    'Hand': '链接选择', 'No': '不可用', 'AppStarting': '在后台工作', 'Help': '帮助选择',
    'IBeam': '文本选择', 'Crosshair': '精确选择', 'SizeAll': '移动',
    'SizeWE': '水平调整', 'SizeNS': '垂直调整', 'SizeNWSE': '沿对角线调整 1（↖↘）',
    'SizeNESW': '沿对角线调整 2（↗↙）'
}


ROLE_NAMES = {
    'Hand': 'Link Select', 'No': 'Unavailable', 'AppStarting': 'Working in Background',
    'Help': 'Help Select', 'IBeam': 'Text Select', 'Crosshair': 'Precision Select',
    'SizeAll': 'Move', 'SizeWE': 'Horizontal Resize', 'SizeNS': 'Vertical Resize',
    'SizeNWSE': 'Diagonal Resize 1 (↖↘)', 'SizeNESW': 'Diagonal Resize 2 (↗↙)'
}


def write_zip(path, files):
    with ZipFile(path, 'w') as archive:
        for name, data in sorted(files.items()):
            info = ZipInfo(name)
            info.create_system = 0
            info.external_attr = 0x20
            archive.writestr(info, data, compress_type=ZIP_DEFLATED, compresslevel=9)
    with ZipFile(path) as archive:
        assert set(archive.namelist()) == set(files)
        for name, data in files.items():
            assert archive.read(name) == data


def text_file(text):
    return text.replace('\r\n', '\n').replace('\n', '\r\n').encode('utf-8-sig')


def package(cursors, output, build):
    output.mkdir(parents=True, exist_ok=True)
    app_zip = output / 'DotCursor-Windows11.zip'
    manual_zip = output / 'DotCursor-Windows11-Cursors.zip'
    app = {name: (build / name).read_bytes() for name in ('DotCursor.exe', 'DotCursor.exe.config')}
    assert app['DotCursor.exe'][:2] == b'MZ'
    assert (WINDOWS / 'Assets' / 'DotCursor.pack').read_bytes() in app['DotCursor.exe']
    app['先读我.txt'] = text_file((WINDOWS / 'AppGuide.txt').read_text(encoding='utf-8'))
    app['ReadMe.txt'] = text_file((WINDOWS / 'AppGuide.en.txt').read_text(encoding='utf-8'))
    write_zip(app_zip, app)

    choices = json.loads((WINDOWS.parent / 'Artwork' / 'Choices.json').read_bytes())
    names = {item['id'][4:]: item['title'] for item in choices}
    guide = (WINDOWS / 'CursorGuide.txt').read_text(encoding='utf-8')
    guide += '\nArrows  ·  正常选择\n'
    for name, label in names.items():
        guide += f'  {name:12s}  {label}\n'
    guide += '\nRoles 和 Gentle  ·  其他指针\n'
    for name, label in ROLES.items():
        guide += f'  {name:12s}  {label}\n'
    manual = {'先读我.txt': text_file(guide), 'Index.tsv': (cursors / 'Index.tsv').read_bytes()}
    en = json.loads((WINDOWS.parent / 'Localization' / 'en.json').read_bytes())
    english = (WINDOWS / 'CursorGuide.en.txt').read_text(encoding='utf-8')
    english += '\nArrows  ·  Normal Select\n'
    for name, label in names.items():
        english += f'  {name:12s}  {en[label]}\n'
    english += '\nRoles and Gentle  ·  Other pointers\n'
    for name, label in ROLE_NAMES.items():
        english += f'  {name:12s}  {label}\n'
    manual['ReadMe.txt'] = text_file(english)
    for folder, stems in [('Arrows', names), ('Roles', ROLES), ('Gentle', ROLES)]:
        for stem in stems:
            for ext in (['cur'] if stem == 'still' else ['cur', 'ani']):
                relative = f'{folder}/{stem}.{ext}'
                manual[relative] = (cursors / relative).read_bytes()
    assert len(manual) == 94
    write_zip(manual_zip, manual)
    with (output / 'Windows-SHA256SUMS').open('wb') as checksums:
        for path in (app_zip, manual_zip):
            digest = hashlib.sha256(path.read_bytes()).hexdigest()
            checksums.write(f'{digest}  {path.name}\n'.encode('ascii'))
            print(path.name, path.stat().st_size, digest)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('cursors', type=Path)
    parser.add_argument('output', type=Path)
    parser.add_argument('--build', type=Path, default=BUILD)
    args = parser.parse_args()
    package(args.cursors, args.output, args.build)
