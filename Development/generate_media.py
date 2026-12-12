"""Generate original MIT Realm Tools artwork. Optional authoring dependency: Pillow."""
from pathlib import Path
import hashlib,json

def generate():
 from PIL import Image,ImageDraw,__version__
 root=Path(__file__).resolve().parents[1]
 image=Image.new('RGBA',(128,128),(0,0,0,0));d=ImageDraw.Draw(image)
 gold=(215,181,109,255);blue=(118,184,231,255)
 d.ellipse((2,2,125,125),fill=(17,31,43,255),outline=gold,width=5)
 d.ellipse((11,11,116,116),outline=(57,98,127,255),width=2)
 d.polygon([(34,84),(44,96),(92,47),(81,36)],fill=gold)
 d.ellipse((66,23,105,62),fill=gold)
 d.polygon([(77,19),(76,39),(88,47),(107,36),(112,20)],fill=(17,31,43,255))
 d.ellipse((35,83,45,93),fill=(17,31,43,255))
 for x,y in [(31,32),(48,28),(29,49)]:d.ellipse((x-5,y-5,x+5,y+5),fill=blue)
 d.arc((77,78,101,102),0,330,fill=blue,width=4)
 image=image.resize((32,32),Image.Resampling.LANCZOS)
 target=root/'Source/Mortoizes_RealmTools/Media/RealmTools.tga';target.parent.mkdir(parents=True,exist_ok=True);image.save(target,compression=None)
 facts={'original_art':True,'license':'MIT','size':[32,32],'format':'RGBA TGA','authoring_library':'Pillow '+__version__,'sha256':hashlib.sha256(target.read_bytes()).hexdigest()}
 (root/'Development/media-provenance.json').write_text(json.dumps(facts,indent=2)+'\n',encoding='utf-8',newline='\n')
 return target
if __name__=='__main__':print(generate())
