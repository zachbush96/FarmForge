from PIL import Image,ImageDraw
import json,math
from pathlib import Path
r=Path(__file__).resolve().parents[1];a=json.loads((r/'ASSET_MANIFEST.json').read_text())['assets'];im=Image.new('RGB',(8*180,math.ceil(len(a)/8)*204),'#202830');d=ImageDraw.Draw(im)
for i,x in enumerate(a):
 p=Image.open(r/x['preview_path']).convert('RGB').resize((180,180));xx=i%8*180;yy=i//8*204;im.paste(p,(xx,yy));d.text((xx+4,yy+183),x['id'],fill='white')
im.save(r/'asset_factory/reports/contact_sheet.png')
