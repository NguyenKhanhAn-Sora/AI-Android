import json
from PIL import Image
a=json.load(open('iki-char/draft.iki',encoding='utf8'));print(a.keys());print(Image.open('iki-char/views/rest.png').size)
for k in ['parameters','motions','loops','expressions','canvas']:
 v=a.get(k);print(k,str(v)[:170])
 if isinstance(v,list):print([p['id'] for p in v]);print([p for p in v if 'Arm' in p['id'] or 'Elbow' in p['id']][:4])
