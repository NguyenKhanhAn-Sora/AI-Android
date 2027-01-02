exec(open('iki-char/inspectrig.py').read().split('print(a.keys')[0])
print(a['motions'].keys(),a['loops'].keys())
for p in a['deformers']+a['parts']:
 if 'arm' in p['id'].lower() or 'elbow' in p['id'].lower():print(str(p)[:260])
