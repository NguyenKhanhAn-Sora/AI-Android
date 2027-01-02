import json
a=json.load(open('iki-char/base.iki',encoding='utf8'))
for p in a['parameters']:
 if p['id'].startswith('ParamArm'):p['max']=72
 if p['id'].startswith('ParamElbow'):p['min']=-105
for p in a['deformers']:
 for b in p.get('bindings',[]):
  if b.get('channel')=='rotate':
   if b['parameter'].startswith('ParamArm'):b['to']*=72/32
   if b['parameter'].startswith('ParamElbow'):b['from']*=10.5
def curve(n,keys):return dict(parameter='Param'+n,keys=keys)
for s in 'RL':
 a['motions']['Wave'+s]=[dict(description='Wave hello with the '+s+' arm.',duration=2.4,curves=[curve('Arm'+s,[[0,0],[.25,32],[.55,65],[1.85,65],[2.15,32],[2.4,0]]),curve('Elbow'+s,[[0,0],[.25,-28],[.55,-66],[.84,-42],[1.1,-66],[1.36,-42],[1.62,-66],[1.85,-55],[2.15,-28],[2.4,0]]),curve('AngleZ',[[0,0],[.6,6 if s=='R' else -6],[1.9,4 if s=='R' else -4],[2.4,0]])])]
json.dump(a,open('iki-char/draft.iki','w'),separators=(',',':'))
