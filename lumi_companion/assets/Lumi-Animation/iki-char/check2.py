import cv2,numpy as np
from PIL import Image
files='the-whites-of-the-two-eyes two-irises upper-eyelashes lower-eyelashes eyelid-creases two-eyebrows'.split()
out=Image.new('RGB',(1000,510),'#638785')
for i,f in enumerate(files):
 a=Image.open(f+'.png');print(f,a.size,a.mode);m=np.array(a.convert('RGBA'))[:,:,3];print(cv2.connectedComponentsWithStats((m>127).astype('uint8'))[2][1:].tolist()[:5]);a=a.resize((500,500)).crop((0,130,500,300));out.paste(a,(i%2*500,i//2*170),a)
out.save('iki-char/face/check.png')
from PIL import ImageChops
def base(f):return Image.open('Lumi-'+f+'.png').convert('RGBA').resize((1100,1100)).crop((355,85,755,485)).resize((1024,1024))
head=base('blank-head')
sheet=Image.new('RGB',(1440,640),'#638785')
for i,dx in enumerate([None,0,-24,24]):
 a=head.copy()
 if dx is None:a=Image.open('iki-char/face/crop.png').convert('RGBA').resize(a.size)
 else:
  for j,f in enumerate(files):
   b=Image.open(f+'.png')
   if j==0:w=b.getchannel('A')
   if j==1:
    b=ImageChops.offset(b,dx,0);b.putalpha(ImageChops.multiply(w,b.getchannel('A')))
   a.alpha_composite(b)
  a.alpha_composite(base('front-hair'))
 a=a.crop((62,265,962,665)).resize((720,320));sheet.paste(a,(i%2*720,i//2*320),a)
sheet.save('iki-char/face/review.png')
