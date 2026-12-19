import pathlib
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
p=pathlib.Path('outputs/Glimmer')
out=p/'type'
out.mkdir(exist_ok=True)
text=''.join(f.read_text('utf8') for f in [*p.rglob('*.gd'),*p.rglob('*.json')]) + ''.join(chr(i) for i in range(32,127))
license=''
for src,target in [('Noto Sans SC Medium (TrueType).otf','Body.otf'),('NotoSerifSC-VF.ttf','Title.ttf')]:
 f=TTFont('C:/Windows/Fonts/'+src)
 license+=src+'\n'+f['name'].getDebugName(0)+'\n'
 opts=subset.Options()
 opts.name_IDs=['*'];opts.name_languages=['*']
 opts.layout_features=[]
 sub=subset.Subsetter(options=opts)
 sub.populate(text=text)
 sub.subset(f)
 if 'fvar' in f: f=instantiateVariableFont(f,{'wght':800})
 f.save(out/target)
(out/'OFL.txt').write_text(license+'\n'+pathlib.Path('work/sans.txt').read_text('utf8'),'utf8')
