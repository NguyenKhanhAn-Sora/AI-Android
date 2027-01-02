from PIL import Image, ImageDraw
import numpy as np,cv2,glob,os
D='iki-char/layers/'
def read(f):
 a=np.array(Image.open(f+'.png').convert('RGBA'));a[840:,840:]=0;a[a[:,:,3]<32]=0
 return Image.fromarray(a)
def blank():return Image.new('RGBA',(1100,1200))
def save(a,n):a.save(D+n+'.png')
def mount(n):
 a=blank();a.paste(read('Lumi-'+n).resize((1100,1100),1),(0,55));return a
def split(a,n):
 for i,s in enumerate('RL'):
  b=a.copy();b.paste((0,0,0,0),(550*(1-i),0,550*(2-i),1200));save(b,n+'_'+s)
for f in glob.glob(D+'mouth*.png')+glob.glob(D+'lip*.png'):
 src='iki-char/'+os.path.basename(f)
 if not os.path.exists(src):Image.open(f).save(src)
 a=blank();a.paste(Image.open(src).crop((510,560,590,640)).resize((44,44),1),(542,391));a.save(f)
body=mount('body')
a=blank();a.paste(body.crop((539,451,588,457)).resize((49,45)),(539,409));a.alpha_composite(body);a.paste(body.crop((543,454,584,456)).resize((41,44)),(543,411));save(a,'body')
arms=mount('arms');a=blank();p=ImageDraw.Draw(a)
for x in [471,648]:p.ellipse((x-19,441,x+19,490),fill='#f8edef',outline='#654961',width=2)
a.alpha_composite(arms);split(a,'arm')
face=mount('blank-head')
nose=blank();nose.paste(face.crop((556,373,572,389)),(556,373));save(nose,'nose')
face.paste(face.crop((571,373,587,389)),(556,373));save(face,'face')
back=mount('long-back-hair');front=mount('front-hair')
# Retain the original long locks on the back, with a soft overlap under the crown.
y,x=np.mgrid[:1200,:1100]
def fade(a,t):
 a.putalpha(Image.fromarray((np.array(a.getchannel('A'))*np.clip(t,0,1)).astype('uint8')));return a
save(fade(front,(448-y)/26),'hair_front')
save(back,'hair_back')
for n,f in zip(['eye','iris','lash','lash_lower','crease','brow'],'the-whites-of-the-two-eyes two-irises upper-eyelashes lower-eyelashes eyelid-creases two-eyebrows'.split()):
 a=blank();a.paste(read(f).resize((400,400),1),(355,140));split(a,n)
