from pathlib import Path
from zipfile import ZipFile,ZIP_DEFLATED
game=Path('outputs/Ember')
with ZipFile('outputs/StarlitAtelier-Source.zip','w',ZIP_DEFLATED) as z:
 for f in game.rglob('*'):
  if f.is_file() and '.godot' not in f.parts:z.write(f,f.relative_to(game.parent))
with ZipFile('outputs/StarlitAtelier-Source.zip') as z:print('source',len(z.namelist()),z.testzip())
with ZipFile('outputs/StarlitAtelier.apk') as z:
 names=z.namelist()
 print('APK',z.testzip(),[x for x in names if 'book.json' in x or 'rules.json' in x or 'OFL' in x])
