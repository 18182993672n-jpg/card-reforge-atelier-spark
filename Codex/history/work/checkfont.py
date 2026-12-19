from fontTools.ttLib import TTFont
for f in ['Noto Sans SC Medium (TrueType).otf','NotoSerifSC-VF.ttf']:
 t=TTFont('C:/Windows/Fonts/'+f)
 for k in [0,1,13,14]:
  print(t['name'].getDebugName(k))
