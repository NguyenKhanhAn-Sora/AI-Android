from PIL import Image
import numpy as np
for n,f in dict(face='Lumi-blank-head',hair_front='Lumi-front-hair',eyewhite='the-whites-of-the-two-eyes',iris='two-irises',brow='two-eyebrows',mouth_keyed='mouth_keyed',mouth_interior='mouth_interior').items():
 a=np.array(Image.open(f+'.png'));a[840:,840:]=0;a[a[:,:,3]<30]=0
 if n in ['eyewhite','iris','brow']:a[:,510:]=0
 Image.fromarray(a).save('iki-char/parts/'+n+'.png')
