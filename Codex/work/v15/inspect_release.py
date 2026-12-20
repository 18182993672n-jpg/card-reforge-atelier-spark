"""Inspect our normal unencrypted Godot 4.3 exports. Run with python3, without -O."""
import argparse
import hashlib
import json
import re
import struct
import wave
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[2]
PROJECT = ROOT / 'outputs' / 'Spark'
BASELINE = ROOT / 'outputs' / 'Opal'


def read_pck(data):
    magic, fmt, major, minor, patch, flags, base = struct.unpack_from('<4sIIIIIQ', data)
    assert (magic, fmt, major, minor, flags) in [(b'GDPC', 2, 4, 3, 0), (b'GDPC', 2, 4, 3, 2)]
    count, = struct.unpack_from('<I', data, 96)
    cursor = 100
    files = {}
    for _ in range(count):
        n, = struct.unpack_from('<I', data, cursor)
        cursor += 4
        name = data[cursor:cursor+n].rstrip(b'\0').decode('utf-8')
        cursor += n
        offset, length, digest, options = struct.unpack_from('<QQ16sI', data, cursor)
        cursor += 36
        assert options == 0 and name.startswith('res://') and name[6:] not in files, name
        assert base + offset + length <= len(data)
        buf = data[base + offset:base + offset + length]
        assert hashlib.md5(buf).digest() == digest, name
        files[name[6:]] = buf
    assert cursor <= base
    return files


def assets(dist):
    with ZipFile(dist / 'SparkAtelier.apk') as apk:
        assert apk.testzip() is None
        yield 'Android', {n[7:]: apk.read(n) for n in apk.namelist() if n.startswith('assets/') and not n.endswith('/')}
    with ZipFile(dist / 'SparkAtelier.zip') as mac:
        assert mac.testzip() is None
        pack, = [n for n in mac.namelist() if n.endswith('.pck')]
        yield 'macOS', read_pck(mac.read(pack))
    exe = (dist / 'SparkAtelier.exe').read_bytes()
    length, = struct.unpack_from('<Q', exe, len(exe)-12)
    assert exe.startswith(b'MZ') and exe.endswith(b'GDPC')
    yield 'Windows', read_pck(exe[-length-12:-12])


def inspect(dist):
    files = []
    with ZipFile(dist / 'SparkAtelier-Source.zip') as z:
        assert z.testzip() is None
        for name in z.namelist():
            assert name.startswith('Spark/') and '..' not in name
            file = name[6:]
            assert not file.startswith('.godot/') and (PROJECT / file).read_bytes() == z.read(name), name
            files.append(file)
    assert len(files) == len(set(files))
    rigs = sorted(name for name in files if name.endswith('.rig'))
    sounds = sorted(name for name in files if name.endswith('.wav'))
    fonts = sorted(name for name in files if name.endswith(('.ttf', '.otf')))
    images = ['art/plates.png', 'art/camp_hd.png']
    print('Source files', len(files), 'rigs', len(rigs), 'WAV', len(sounds), 'fonts', fonts)
    assert len(rigs) == 66 and len(sounds) == 23 and len(fonts) == 3
    for name in sounds:
        with wave.open(str(PROJECT / name)) as w:
            assert w.getnframes() and w.getframerate() and w.getnchannels() in (1,2)
    same = [n for n in rigs + sounds + fonts + images + ['star.svg'] if (BASELINE / n).exists()
            and (BASELINE / n).read_bytes() == (PROJECT / n).read_bytes()]
    print('Byte-identical to Opal', len(same), 'others', sorted(set(rigs+sounds+fonts+images+['star.svg'])-set(same)))
    print('Version', re.search(r'config/version="([^"]+)"', (PROJECT / 'project.godot').read_text())[1])
    risk = re.compile(r'(?:^|/)(?:tests|tools|docs|\.git|\.env|spark-v1\.[01])(?:/|$)|\.(?:p12|pem|jks|keystore|mobileprovision)$', re.I)
    for name in files:
        assert not name.endswith(('.keystore','.pem','.jks','.p12')) and 'spark-v1.' not in name
    required = ['type/OFL.txt','data/rules.json','data/book.json','star.svg', *rigs]
    code = [f[:-3]+'.gdc' for f in files if f.endswith('.gd') and not risk.search(f)]
    check = {}
    for platform, pack in assets(dist):
        assert not any(risk.search(p) for p in pack)
        for p in required:
            assert pack[p] == (PROJECT / p).read_bytes(), p
        assert json.loads(pack['data/rules.json'])['journal_limit'] == 6
        for p in code:
            assert pack[p] and pack[p[:-1]+'.remap'], p
        for p in sounds+fonts+images:
            matches = [name for name in pack if name.startswith('.godot/imported/'+Path(p).name+'-') and not name.endswith('.md5')]
            assert matches and all(pack[n] for n in matches), p
            if p.endswith('.wav'):
                for n in matches:
                    check.setdefault(n, pack[n])
                    assert check[n] == pack[n], n
        print(platform, 'entries',len(pack),'code',len(code),'required files',len(required),'OFL, rules, rigs, audio, font data, plates and cover OK')
    print('No tests, authoring tools, signing keys or save files matched the name checks.')


if __name__ == '__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('dist',nargs='?',type=Path,default=ROOT/'local/v15/dist')
    inspect(parser.parse_args().dist)
