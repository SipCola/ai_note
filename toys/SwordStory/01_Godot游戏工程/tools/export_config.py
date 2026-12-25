import json
from pathlib import Path

root = Path(__file__).resolve().parents[1]
c = json.loads((root / 'config/game.json').read_text(encoding='utf8'))
toy = c['toy']
assert toy['marker'] and toy['mid'].isdigit()
assert all(type(toy[k]) is int and toy[k]>0 for k in ('follow','charge','share','video','panelPrice'))
assert c['encounters']==[3,9] and c['walk']>0
j=c['journey']
assert c['heal']==0 and j['fallback']==3 and len(j['grassland'])==10
assert 0<j['ore_rate']<=100 and 0<j['coins'][0]<=j['coins'][1]
assert all(type(j[k]) is int and j[k]>0 for k in ('power','lesson_xp','ore_every','first_ore'))
assert j['lesson_xp']+c['xp'][2]>=c['need'][1]
for n,(count,hp,damage,boss) in enumerate(j['grassland'],1):
    assert all(type(v) is int and v>0 for v in (count,hp,damage))
    assert type(boss) is int and (boss>0 if n%5==0 else boss==0)
assert 0 < c['cost'] == c['skill_cap']
for size, fields in [(6,'types interval power price ranks need tasks odds promotion unlock'),
                     (len(c['items']),'items traits start'), (len(c['zones']),'monsters kills hp damage counter defense fire first drops'), (4,'quality bonus sale xp'),
                     (4,'quests quota reward')]:
    for key in fields.split():
        assert len(c[key]) == size, key
active = set(c['active_types'])
assert active == {i for i, name in enumerate(c['types']) if name}
assert len(c["molds"]) == len(c["types"]) and all(n >= 0 and (not n or i in active) for i,n in enumerate(c["molds"]))
assert all(i in active or i == -1 for i in c['reward'])
assert all(pair[0] in active for pair in c['first'] + c['promotion'])
ids = range(len(c['items']))
for key, spec in c['materials'].items():
    if 'innate' in spec:
        kind,value=spec['innate']
        assert kind in range(len(c['effects'])) and kind not in (6,13) and value>0
    assert int(key) in ids and spec['rank'] in range(len(c['ranks']))
    assert spec['tier'] in range(len(c['slots'])) and spec['prefix'] and spec['sword']
    assert spec['types'] and set(spec['types']) <= active
for row in c['odds']:
    assert len(row)==3 and min(row)>=0 and sum(row)==100
for price, low, high in c['shop']:
    assert price>0 and 0<low<=high
assert len(c['element'])==len(c['weak'])==len(c['zones'])
for index, area in enumerate(c['drops']):
    assert area[-1][0]==16+c['element'][index]
    assert c['element'][index]!=c['weak'][index]
    for item, chance, low, high in area:
        assert item in ids and 0<chance<=100 and 0<low<=high
assert len(c['base'])==len(c['slots']) and len(c['effects'])==16
assert len(c['value'])==len(ids) and min(c['value'])>0
assert len(c['ores'])==len(c['zones'])*len(c['difficulties']) and all(str(i) in c['materials'] for i in c['ores'])
assert c['value'][:len(c['shop'])]==[row[0] for row in c['shop']]
assert all(0<=e<5 for e in c['weak']+c['element'])
assert all(len(row)==len(c['zones']) for row in c['elites'][1:])
assert len(c['combat']['boss_armor'])==len(c['zones'])
assert all(r[0] in ids and 0<r[1]<=100 for r in c['relics'][1:])
assert sum(c['boss_reward'])==100 and all(len(row)==3 for row in c['foes'])
assert c['skill_seconds']>0 and c['orders']['seconds']>0
m=c['mastery']
assert min(m[k] for k in ('xp','cap','step','old_xp','sage_cap'))>0 and 0<m['share']<=1
assert len(c['tuning']['unit'])==len(c['effects']) and c['tuning']['unit'][6]==0
assert all(len(c['tuning'][k])==3 for k in ('cost','gain'))
levels = c['level_xp']
assert levels == c['need'] and 0 < c['iron_min'] <= c['traits'][0][0][2]
assert len(c['traits'][0]) == 1 and c['traits'][0][0][:2] == [5,100]
assert levels[0]==0 and levels==sorted(set(levels)) and levels[-1]==c['need'][-1]
assert c['need']==sorted(set(c['need'])) and set(c['need']) <= set(levels)
assert levels[1]==c['level'] and len(levels)==len(c['ranks'])
assert c['kills']==sorted(c['kills']) and all(c['drops'])
assert 0<c['rebirth']<=100 and c['max_hp']>0
market=c['market']
assert min(market['price'],market['lesson'])>0 and 0<market['chance']<100
item,low,high=market['fallback']
assert item in ids and 0<low<=high
assert len(c['tuning']['loss'])==4 and 0<c['artifact']['chance']<1
assert c['crit_damage']>=100 and 0==c['crit']<c['cap']<=100
assert 0<c['artifact']['per_level'] and c['artifact']['chance']+c['mastery']['cap']*c['artifact']['per_level']<=1
supplies=c['supplies']
aux=set(supplies['stones']+supplies['coal'])
assert len(aux)==8 and aux<=set(ids)
assert len(supplies['reduce'])==len(supplies['reroll'])==4 and supplies['variance']>=1
assert all(0<r<1 for r in supplies['reduce']) and min(supplies['reroll'])>=1
assert all(zone in range(len(c['zones'])) and item in aux and 0<rate<=100 for zone,item,rate in supplies['boss'])
assert set(supplies['black'])<=aux and set(supplies['black']).isdisjoint(a[1] for a in supplies['boss'])
assert c['artifact']['multiplier']==3 and c['bonus'][3]==0.5
assert all(i in ids and 0<chance<=100 and 0<lo<=hi for i,chance,lo,hi in c['rotation'])
assert {i for i,*_ in c['rotation']}.isdisjoint(supplies['black']+[a[1] for a in supplies['boss']])
for i,row in enumerate(c['traits']):
    if i in aux or i==c['sage']['id']:
        assert not row
        continue
    assert sum(entry[1] for entry in row)==100 and len({entry[0] for entry in row})==len(row)
    for effect,chance,maximum in row:
        assert effect in range(len(c["effects"])) and effect!=13 and 0<chance<=100 and maximum>0
        assert (effect==6 or i==0)==(chance==100)
b=c['behavior']
assert len(b['types'])==len(b['period'])==len(b['damage'])==8
assert min(b['period'][1:])>0 and min(b['damage'])>0 and 0<b['burst_gap']<min(b['period'][1:])/3
assert len(b['regular'])==len(b['special'])==len(b['special_damage'])==len(b['strikes'])==len(c['zones'])
assert all(len(row)==2 for row in b['regular']) and [len(row) for row in b['elite']]==[0,7,7]
assert all(v in range(8) for row in b['regular']+b['elite'] for v in row)
assert 1>b['phases'][0]>b['phases'][1]>b['phases'][2]>0 and 0<b['rage']<1
assert min(b['strikes'])>0 and 0<b['budget']<1 and b['regen_limit']*b['regen']<=b['budget']
rift=c['rift']
assert str(rift['ore']) in c['materials'] and 0<rift['inherit']<=1
assert rift['growth']>1 and rift['forge']>1 and min(rift.values())>0
assert 0<c['sage']['relic_rate']<100 and 0<rift['physical_share']<1 and 0<rift['rage']<1
sage=c['sage']
assert len(sage['growth'])==4 and min(sage['growth'])>0 and sage['step']>0
assert 0<sage['spawn']<=100 and sage['window']>0 and len(sage['relics'])==2
assert 0<sage['slow']<1 and 0<sage['shield']<sage['first']
assert c['items'][c['sage']['id']]=='贤者之石' and c['sage']['price']>0
assert all(i in ids and n>0 for i,n in c['sage']['recipe'])
for recipe in c['recipes']:
    assert len(recipe)==3 and all(i in ids for i in recipe)
(root/'data/catalog.tres').write_text('[gd_resource type="Resource" format=3]\n\n[resource]\nmetadata/game = '+json.dumps(c,ensure_ascii=False,indent=2)+'\n', encoding='utf8')
print('catalog OK')
