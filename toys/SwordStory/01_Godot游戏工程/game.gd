extends RefCounted

var c = preload("res://data/catalog.tres").get_meta("game")
var s: Dictionary
var zone = 0
var hp = c.max_hp
var regen_time=0.0
var reborn=false
var revive_flash=0.0
var enemy = 60
var delay = 0.85
var counter = 0.0
var dead = 0.0
var paused = false
var hits = 0
var impact = 0.0
var popups=[]
var ritual={}
var forge_clock=0
var magic_impact=false
var history = []
var file = "user://town2"

func weapon(t=0,m=0,q=0):
	return {type=t,mat=m,q=q,mastery=0,skill=0,traits=[],locked=false,old=0,extra=0,carry=0,legacy_traits=[]}

var persist:Callable
var read_only=false
var combat_ready=false
const BATTLE_FIELDS=["hp","dead","enemy","delay","counter","reborn","regen_time","walk",
	"phase_id","burst","burst_scale","burst_time","cast_left","heal_used","regen_count","foe_clock","heal_budget","finisher"]

func _init(path="user://town2",legacy_path="user://forge1",snapshot=null,preview=false):
	read_only=preview
	file = path
	s = {mastery_version=2,sovereign={},beast={},stones=[],rift_foe={},relics=[],active_relic=-1,rare_until=0,hunting=false,sage_recipe=false,expertise=[0,0,0,0,0,0],orders=[],batch=-1,best={},fraction=0,clears=[],tokens=[],map_id=0,stage=1,repeat=false,bag=[weapon()],eq=0,items=c.start.duplicate(),molds=c.molds.duplicate(),gold=0,
		xp=0,rank=0,count=[0,0,0,0,0,0],wins=[],total=0,imprints=[],serial=0,pity=0,
		step=0,failures=0,missed_ore=0,iron_lesson=false,last_loss={},retry_target=[],combat={},
		discovered=[],parcels=0,met_smith=false,knows_molds=false,stock=[],period=-1,speed=0,keep=true,seen=false}
	var src = file
	if (file=="user://town2" or legacy_path!="user://forge1") and not FileAccess.file_exists(file):
		src=legacy_path
	if snapshot!=null or FileAccess.file_exists(src):
		var data=snapshot
		if snapshot==null:
			var f=FileAccess.open(src,FileAccess.READ)
			if f and f.get_length()>0:
				if f.get_8()==123:
					data=JSON.parse_string(FileAccess.get_file_as_string(src))
				else:
					f.seek(0)
					data=f.get_var()
		if data is Dictionary:
			s.merge(data,true)
			# Saves from before the apprenticeship system already belong to returning players.
			s.step=data.get("step",6)
			if data.get("mastery_version",1)<2:
				s.mastery_version=2
				for t in c.active_types:
					var old=float(s.expertise[t])/c.mastery.old_xp
					var lv=floori(old)
					s.expertise[t]=mini(xp_threshold(c.mastery.cap),xp_threshold(lv)+roundi((old-lv)*xp_step(lv)))
				for item in s.bag:
					if item.get("offers",[]).any(func(pair):return 14 in pair):
						item.erase("offers")
			if src!=file:
				var w=weapon()
				var old=data.get("weapon",data)
				w.skill=old.get("skill",0)
				w.mods=old.get("mods",[0,0,0])
				w.extra=old.get("extra",0)
				w.old=old.get("old",0)
				w.legacy_traits=old.get("traits",[])
				w.old=data.get("enhance",w.old)
				s.bag=[w]
				s.eq=0
				s.step=6
				s.count[0]=data.get("crafts",0)
				s.xp=s.count[0]*15
			while s.molds.size()<c.types.size():
				s.molds.append(0)
			s.molds[0]+=s.molds[1]
			s.molds[1]=0
			for data_mold in s.imprints:
				if data_mold.get("type",-1) not in c.active_types:
					data_mold.type=0
			for w in s.bag:
				w.carry=w.get("carry",0)
				w.legacy_traits=w.get("legacy_traits",[])
				if w.type==1:
					w.type=0
				w.skill=clampi(w.skill,0,c.skill_cap)
			if s.has("bonus"):
				current().carry+=s.bonus
				s.erase("bonus")
				save()
			elif src!=file:
				save()
	while s.items.size()<c.items.size():
		s.items.append(c.start[s.items.size()])
	while s.wins.size()<c.zones.size():
		s.wins.append(0)
	for i in s.items.size():
		if s.items[i]>0:
			discover(i)
	if s.best:
		merge_adjustments(s.best.weapon)
		s.best.score=rating(s.best.weapon)
	for w in s.bag:
		merge_adjustments(w)
		if w.has("ritual") and !sage_pool(w):
			w.erase("ritual")
		discover(w.mat)
		discover_sources(w.legacy_traits+w.traits)
	for imprint in s.imprints:
		merge_adjustments(imprint)
		discover_sources(imprint.traits)
		imprint.traits=merged(imprint.traits)
	if !s.clears:
		for i in c.ores.size():
			s.clears.append(10 if i<7 and (s.wins[i]>0 or (i<6 and s.total>=c.kills[i+1])) else 0)
		s.stage=mini(10,s.clears[0]+1)
	zone=s.map_id%7
	if !s.has("encounters"):
		start_stage()
	for w in s.bag:
		record(w)
	if s.rare_until>int(Time.get_unix_time_from_system()) and !s.beast:
		s.beast=make_rift(false)
	if s.hunting and !s.rift_foe:
		s.rift_foe=make_rift(false)
	if unlock_sovereign():
		save()
	if s.step in [4,5] and s.rank==1:
		# Old tutorials may have spent both ores on steel.
		s.items[0]=maxi(1,s.items[0])
	var previous_xp=s.xp
	s.xp=clampi(s.xp,c.need[s.rank],c.need.back())
	if auto_legend()!="" or previous_xp!=s.xp:
		save()
	hp=max_health()
	reset()
	restore_battle(s.combat)
	combat_ready=true
	restock()

func restore_battle(state):
	for field in BATTLE_FIELDS:
		if state.has(field):
			set(field,state[field])
	hp=clampf(hp,0,max_health())

func capture_battle():
	if combat_ready:
		for field in BATTLE_FIELDS:
			s.combat[field]=get(field)

func discover_sources(entries):
	for entry in entries:
		if entry.size()>2:
			discover(entry[2])

func discover(i):
	if i not in s.discovered:
		s.discovered.append(i)

func give(i,n):
	s.items[i]+=n
	discover(i)

func known_name(i):
	return c.items[i] if i in s.discovered else "？？？"

func smith_progress():
	var i=s.rank+1
	if i>=c.need.size():
		return [i,0,0]
	var span=c.need[i]-c.need[s.rank]
	return [i,mini(span,s.xp-c.need[s.rank]),span]

func promotion_count(i):
	# Save counters retain the original order: synthesis, enhancement, tuning, dismantling.
	return s.count[[0,1,3,2,5,4][i]]

func auto_legend():
	if s.rank!=c.ranks.size()-2 or s.xp<c.need.back():
		return ""
	s.rank+=1
	return "自动晋升传说锻造师 · "+grant(c.promotion[s.rank])

func next_area():
	var i=s.clears.slice(depth()*7,depth()*7+7).find_custom(func(n):return n<10)
	return i if i>=0 else c.zones.size()-1

func buy_parcel():
	if s.gold<c.market.price:
		return ""
	s.gold-=c.market.price
	s.parcels+=1
	save()
	return "神秘包裹 +1 · 在背包的特殊物品中开启"

func open_parcel():
	if s.parcels<=0:
		return ""
	var area=next_area()
	var reward=c.market.fallback
	var source="黑市存货"
	if randi_range(1,100)<=c.market.chance:
		var drop=drops(area).pick_random()
		reward=[drop[0],drop[2],drop[3]]
		source=c.zones[area]
	var n=randi_range(reward[1],reward[2])
	s.parcels-=1
	give(reward[0],n)
	save()
	return "%s · %s ×%d"%[source,c.items[reward[0]],n]

func meet_smith():
	if s.met_smith or s.xp<c.need.back():
		return false
	s.met_smith=true
	save()
	return true

func learn_molds():
	if s.knows_molds or !s.met_smith or s.xp<c.need.back() or s.gold<c.market.lesson:
		return ""
	s.gold-=c.market.lesson
	s.knows_molds=true
	save()
	return "习得白板制模 · 传说锻造师可在工坊使用"

func can_split():
	return s.rank==c.ranks.size()-1 and s.knows_molds

func split_weapon(i):
	if !can_split() or i<0 or i>=s.bag.size() or i==s.eq or s.bag[i].locked:
		return ""
	var t=s.bag[i].type
	s.bag.remove_at(i)
	if i<s.eq:
		s.eq-=1
	s.molds[t]+=2
	save()
	return "白板"+mold_name(t)+" ×2"


func save():
	if read_only:
		return
	capture_battle()
	if persist.is_valid():
		persist.call()
		return
	var f=FileAccess.open(file,FileAccess.WRITE)
	if f:
		f.store_var(s)
	else:
		push_error("存档失败")

func restock():
	var period=floori(Time.get_unix_time_from_system()/c.refresh)
	if s.period==period and s.stock.size()==c.items.size():
		return false
	s.period=period
	s.stock.clear()
	for a in c.shop:
		s.stock.append(randi_range(a[1],a[2]))
	while s.stock.size()<c.items.size():
		s.stock.append(-1)
	for a in c.rotation:
		if randi_range(1,100)<=a[1]:
			s.stock[a[0]]=randi_range(a[2],a[3])
	save()
	return true

func limit(i):
	if i<0 or i>=s.stock.size() or s.stock[i]<0:
		return 0
	return mini(s.stock[i],floori(float(s.gold)/c.value[i]))

func buy(i,n):
	restock()
	if n>0 and n<=limit(i):
		s.gold-=n*c.value[i]
		s.stock[i]-=n
		give(i,n)
		save()
		return true
	return false

func current():
	return s.bag[s.eq]

func imprint_at(i):
	var idx=i-c.types.size()
	return s.imprints[idx] if idx>=0 and idx<s.imprints.size() else null

func mold_type(i):
	var data=imprint_at(i)
	return data.type if data else i

func mold_count(i):
	if i in c.active_types:
		return s.molds[i]
	return int(imprint_at(i)!=null)

func mold_name(i):
	var data=imprint_at(i)
	return c.types[mold_type(i)]+"模具"+(" #%d"%data.id if data else "")

func compatible(i,m):
	return c.materials.has(str(m)) and mold_type(i) in c.materials[str(m)].types

func can_make(i,m,gem=-1):
	if gem>=0:
		return gem<s.stones.size() and m==c.rift.ore and mold_count(i)>0 and compatible(i,m)
	return mold_count(i)>0 and compatible(i,m) and s.rank>=c.materials[str(m)].rank and s.items[m]>0

func preview(i,m,q,gem=-1):
	var w=weapon(mold_type(i),m,q)
	if gem>=0 and gem<s.stones.size():
		w.star=s.stones[gem].duplicate(true)
	elif c.materials[str(m)].has("innate"):
		w.innate=c.materials[str(m)].innate.duplicate()
	var imprint=imprint_at(i)
	if imprint:
		w.carry=imprint.carry
		w.legacy_traits=imprint.traits.duplicate(true)
	return w

func inheritance(w):
	return w.carry+level(w)*c.inherit if s.rank>=3 else 0

func inherited_traits(w):
	return merged(w.legacy_traits+w.traits) if s.rank>=3 else []

func weapon_name(t,m):
	var spec=c.materials[str(m)]
	return spec.prefix+c.types[t] if t else spec.sword

func named_weapon(w):
	return "女娲"+c.types[w.type]+" · "+w.star.code if w.has("star") else weapon_name(w.type,w.mat)

func title(w):
	var n=named_weapon(w)
	return "%s · %s +%d"%[c.quality[w.q],n,level(w)]

func level(w):
	return w.old+w.traits.size()+w.get("strikes",0)

func base(w):
	if w.has("star"):
		return w.star.attack
	return c.base[c.materials[str(w.mat)].tier]

func atk(w):
	return maxf(1,(base(w)*(1+c.bonus[w.q]) if w.q==3 else roundi(base(w)*(1+c.bonus[w.q])))+base(w)*w.get("mastery",0)*c.mastery.rate+w.carry+w.old*3+w.extra+effect(w,5)+delta(w,13))

func crit(w):
	return clampf(c.crit+delta(w,14),0,c.cap)

func slots(w):
	return maxi(0,c.slots[c.materials[str(w.mat)].tier]+w.q-w.traits.size()-w.get("strikes",0))

func effect(w,i):
	var n=w.innate[1] if w.has("innate") and w.innate[0]==i else 0
	for a in w.traits+w.get("legacy_traits",[]):
		if a[0]==i:
			n+=a[1]
	return n if i in [13,14] else maxf(0,n)

func price(w):
	return roundi(c.price[w.type]*(2 if c.materials[str(w.mat)].tier else 1)*c.sale[w.q]*(1+level(w)*0.1))

func ready_rank():
	var i=s.rank+1
	return i<c.ranks.size()-1 and s.xp>=c.need[i] and promotion_count(i)>=c.tasks[i]

func grant(pair):
	s.molds[pair[0]]+=1
	s.gold+=pair[1]
	return mold_name(pair[0])+" +1  金币 +%d"%pair[1]

func promote():
	if not ready_rank():
		return ""
	s.rank+=1
	if s.step==3:
		give(0,2)
		s.step+=1
	var i=s.rank
	var msg=c.ranks[i]+"锻造师 · "+c.unlock[i]+"\n"+grant(c.promotion[i])
	var legend=auto_legend()
	if legend!="":
		msg+="\n"+legend
	save()
	return msg

func crit_damage(w):
	return c.crit_damage+effect(w,15)

func artifact_chance(t):
	return c.artifact.chance+mastery(t)*c.artifact.per_level

func roll(t=0):
	if s.step==0:
		return 0
	if s.rank==c.ranks.size()-1 and randf()<artifact_chance(t):
		return 3
	if s.step==2 or s.pity+1>=c.guarantee:
		return 2
	var a=c.odds[s.rank]
	var n=randi_range(1,100)
	var more=maxi(0,s.pity+1-c.pity_start)*c.pity_step
	if n<=a[2]+more:
		return 2
	return int(n<=a[2]+more+a[1])

func lesson_ready(i,m):
	return s.iron_lesson and mold_type(i)==0 and m==0

func craft(i,m,gem=-1):
	if not can_make(i,m,gem):
		return ""
	var lesson=lesson_ready(i,m)
	var q=2 if lesson else roll(mold_type(i))
	if lesson:
		s.iron_lesson=false
	if q!=3:
		s.pity=0 if q==2 else s.pity+1
	s.bag.append(preview(i,m,q,gem))
	if gem>=0:
		s.stones.remove_at(gem)
	else:
		s.items[m]-=1
	record(s.bag.back())
	if imprint_at(i):
		s.imprints.remove_at(i-c.types.size())
	else:
		s.molds[i]-=1
	var gained=mini(c.xp[q],maxi(0,c.need.back()-s.xp)) if s.rank<c.ranks.size()-1 else 0
	s.xp+=gained
	s.count[0]+=1
	if s.step in [0,2]:
		s.step+=1
	var t=s.bag.back().type
	var fresh=s.bag.back().duplicate(true)
	fresh.carry=0
	fresh.legacy_traits=[]
	award_mastery(t,rating(fresh))
	var msg="锻造经验 +%d"%gained if gained else "锻造经验已满"
	var legend=auto_legend()
	if legend!="":
		msg+="\n"+legend
	save()
	return msg

func recycle(i,sell):
	if i<0 or i>=s.bag.size():
		return ""
	var w=s.bag[i]
	if i==s.eq or w.locked:
		return ""
	var msg=""
	if sell:
		s.gold+=price(w)
		msg="金币 +%d"%price(w)
	else:
		var carry=inheritance(w)
		var traits=inherited_traits(w)
		if carry or traits:
			s.serial+=1
			s.imprints.append({id=s.serial,type=w.type,carry=carry,traits=traits.duplicate(true)})
			msg=mold_name(w.type)+" #%d    攻击 +%d    词条 %d 条"%[s.serial,carry,traits.size()]
		else:
			s.molds[w.type]+=1
			msg=mold_name(w.type)+" +1"
		s.count[5]+=1
		if s.step==1:
			s.step+=1
	s.bag.remove_at(i)
	if i<s.eq:
		s.eq-=1
	save()
	return msg

func learn_sage():
	if s.sage_recipe or s.gold<c.sage.price:
		return false
	s.gold-=c.sage.price
	s.sage_recipe=true
	save()
	return true

func can_synthesize():
	if !s.sage_recipe or s.rank<2 or s.step<6:
		return false
	for part in c.sage.recipe:
		if s.items[part[0]]<part[1]:
			return false
	return true

func synthesize():
	if !can_synthesize():
		return false
	for part in c.sage.recipe:
		s.items[part[0]]-=part[1]
	give(c.sage.id,1)
	s.count[2]+=1
	save()
	return true

func enough(a):
	return s.items[a[0]]>int(a[0]==a[1]) and s.items[a[1]]>0

func mix(a):
	if s.rank<2 or s.step<6 or not enough(a):
		return ""
	s.items[a[0]]-=1
	s.items[a[1]]-=1
	give(a[2],1)
	s.count[2]+=1
	save()
	return c.items[a[2]]+" +1"

func enhancement_unlocked():
	return s.rank>=1

func enhancement_block(w):
	if !enhancement_unlocked():
		return "中级锻造师开放强化"
	if w.has("ritual"):
		return "这把武器正在贤者石炉中"
	if slots(w)<=0:
		return "这把武器的强化次数已用完"
	return ""

func can_select_target(w):
	return (w.has("ritual") and enhancement_unlocked()) or enhancement_block(w)==""

func iron_gain(w):
	var tier=c.materials[str(w.mat)].tier
	var scale=float(tier)/(c.base.size()-1)
	return enchanted(w,5,lerpf(c.traits[0][0][2],c.iron_min,scale))

func enhance(i,target=-1):
	if target==-1:
		target=s.eq
	if target<0 or target>=s.bag.size():
		return ""
	var w=s.bag[target]
	if enhancement_block(w)!="" or i<0 or i>=s.items.size() or s.items[i]<=0:
		return ""
	if s.step<6 and (s.step!=5 or i!=0):
		return ""
	if i==0:
		if s.step==5:
			s.step=6
		return add_trait(w,i,5,iron_gain(w))
	var roll_value=randi_range(1,100)
	for entry in c.traits[i]:
		roll_value-=entry[1]
		if roll_value>0:
			continue
		var k=entry[0]
		var n=enchanted(w,k,randi_range(1,entry[2]))
		return add_trait(w,i,k,n)
	return ""

func add_trait(w,i,k,n):
	w.erase("offers")
	w.erase("reroll")
	var before=rating(w)
	w.traits.append([k,n,i])
	award_mastery(w.type,rating(w)-before)
	record(w)
	s.items[i]-=1
	s.count[3]+=1
	save()
	return effect_label(k,n)

func effect_label(k,n):
	if k>=13:
		return stat_name(k)+" "+("+" if n>0 else "")+amount_text(n)+stat_unit(k)
	if k==6:
		return "复生 · 每场首次致命伤恢复 %d%% 生命"%c.rebirth
	var unit=["%","%","%"," / 秒"," 生命"," 攻击","","%","","","","",""][k]
	return "%s +%s%s"%[c.effects[k],amount_text(n),unit]

func multiplier(w):
	return 1.0+mastery(w.type)*c.mastery.rate

func enchanted(w,k,n):
	return 1 if k==6 else snappedf(n*multiplier(w),0.01)

func odds_text(entry,w=null):
	var k=entry[0]
	if k==6:
		return "必出 · "+effect_label(k,1)
	var unit={3:" 点 / 秒",4:" 生命",5:" 攻击"}.get(k,stat_unit(k))
	var low=1 if w==null else enchanted(w,k,1)
	var high=entry[2] if w==null else enchanted(w,k,entry[2])
	return "%s    %d%%    +%s～%s%s"%[c.effects[k],entry[1],amount_text(low),amount_text(high),unit]

func max_health():
	return c.max_hp+effect(current(),4)

func merged(entries):
	var out=[]
	var by_kind={}
	for e in entries:
		if !by_kind.has(e[0]):
			var copy=e.duplicate()
			by_kind[e[0]]=copy
			out.append(copy)
		elif e[0]!=6:
			by_kind[e[0]][1]+=e[1]
			by_kind[e[0]].resize(2)
	return out.filter(func(a):return !is_zero_approx(a[1]))

func sell_material(i,n):
	if i<0 or i>=s.items.size() or n<=0 or s.items[i]<n or s.step<6:
		return false
	var amount=s.fraction+c.value[i]*n
	s.gold+=floori(amount/4.0)
	s.fraction=int(amount)%4
	s.items[i]-=n
	save()
	return true

func interval(w):
	return c.interval[w.type]/(1+minf(c.speed_cap,effect(w,7))*0.01)

func magic(w,weak=-1):
	var total=0.0
	for i in 5:
		total+=effect(w,8+i)*(c.weak_bonus if i==weak else 1.0)
	return total

func rating(w):
	var weights=c.power_score
	var offense=(atk(w)*(1+minf(100,effect(w,0))*weights.pierce)+magic(w))*c.power[w.type]*(1+crit(w)*0.01*(crit_damage(w)*0.01-1))/interval(w)
	var sustain=1+minf(c.combat.leech,effect(w,2))*weights.leech+weights.revive*int(effect(w,6)>0)
	if w.has("star"):
		sustain*=sqrt(1+(w.star.armor+w.star.ward)/200.0)
	return safe_int(weights.scale*offense*sustain*sqrt(1+(effect(w,4)+effect(w,3)*weights.recovery)/float(c.max_hp)))

func record(w):
	var score=rating(w)
	if score>s.best.get("score",0):
		s.best={score=score,weapon=w.duplicate(true)}
		s.best.weapon.erase("ritual")

var wave:
	get:return s.wave
	set(value):s.wave=value
var distance=0.0

func start_stage():
	wave=1
	s.encounters=grassland()[0] if s.map_id==0 else randi_range(c.encounters[0],c.encounters[1])

func grassland():
	return c.journey.grassland[s.stage-1]

var walk=0.0
var enemy_max=60
var enemy_flash=0.0
var casts=0
var magic_hit=false
var last_element=0

func depth():
	return floori(s.map_id/7.0)

func keys(d):
	return s.tokens.filter(func(id):return floori(id/7.0)==d).size()

func unlocked(id):
	return id>=0 and id<c.ores.size() and (id<7 or keys(floori(id/7.0)-1)==7) and (id%7==0 or s.clears[id-1]==10 or s.clears[id]>0)

func enter(id,k=0,advance=false):
	if s.hunting or dead>0 or !unlocked(id) or k<0 or k>mini(10,s.clears[id]+1):
		return false
	var dest=k if k else mini(10,s.clears[id]+1)
	if id!=s.map_id or dest!=s.stage:
		s.failures=0
	s.last_loss={}
	s.retry_target=[]
	s.map_id=id
	zone=id%7
	s.stage=dest
	hp=max_health()
	s.repeat=k>0 and !advance
	start_stage()
	impact=0.0
	popups.clear()
	dead=0
	paused=false
	reset()
	save()
	return true

func drops(i):
	var row=c.drops[i].duplicate(true)
	row[0][0]=c.ores[depth()*7+i]
	row[0][1]=c.journey.ore_rate if i==0 and depth()==0 else c.ore_rate
	row.back()[1]=c.crystal_rate[depth()]
	if depth():
		row.append(c.relics[depth()])
	return row

func boss():
	return !s.hunting and wave==s.encounters and s.stage%5==0

func caster():
	return true if s.hunting else zone in [2,5,6] if boss() else (!elite() and wave%2==0)

func elite():
	return !s.hunting and depth()>0 and wave==s.encounters and !boss()

func foe():
	if s.hunting:
		return s.rift_foe.name
	if elite():
		return c.elites[depth()][zone]
	return c.depth[depth()]+(c.monsters[zone] if boss() and s.stage==10 else c.foes[zone][2 if boss() else int(caster())])

enum {NORMAL, QUICK, HEAVY, CHAIN, SPELL, REGEN, DRAIN, HEAL}
var style_id=0
var phase_id=0
var burst=0
var burst_scale=1.0
var burst_time=0.0
var cast_left=0.0
var heal_used=false
var regen_count=0
var foe_clock=0.0
var heal_budget=0
var heal_flash=0.0
var drain_trail=0.0
var player_trail=0.0
var heal_queue=[0.0,0.0]
var heal_clock=0.0
var critical_flash=0.0
var finisher=false

func enemy_style():
	if s.hunting or boss():
		return NORMAL
	if elite():
		return c.behavior.elite[depth()][zone]
	return c.behavior.regular[zone][int(caster())]

func trait_text():
	if cast_left>0:
		return "治疗 %.1f"%cast_left
	if boss():
		return ["首领",c.behavior.special[zone],"狂暴","濒死 · "+c.behavior.special[zone]][phase_id]
	return c.behavior.types[style_id]

func attack_period():
	var period=c.behavior.period[style_id]
	return (period if period else c.counter[zone])*(c.behavior.rage if phase_id>=2 else 1.0)

func heal_player(amount,drain=false):
	var actual=minf(amount,maxf(0,max_health()-hp))
	hp+=actual
	heal_queue[0]+=actual
	if drain and actual>0:
		player_trail=0.32

func heal_enemy(amount):
	var actual=mini(heal_budget,mini(enemy_max-enemy,roundi(amount)))
	if actual>0:
		enemy+=actual
		heal_budget-=actual
		heal_queue[1]+=actual
		heal_flash=0.55
	return actual

func update_behavior(dt):
	var b=c.behavior
	if boss():
		var ratio=enemy/float(enemy_max)
		while phase_id<3 and ratio<=b.phases[phase_id]:
			phase_id+=1
			if phase_id==2:
				counter*=b.rage
			if phase_id==3:
				finisher=true
				burst=0
				counter=b.last_windup
				if zone==5:
					heal_enemy(enemy_max*b.budget)
	elif style_id==REGEN and regen_count<b.regen_limit:
		foe_clock+=dt
		if foe_clock>=b.regen_period:
			foe_clock-=b.regen_period
			regen_count+=1
			heal_enemy(enemy_max*b.regen)
	elif style_id==HEAL:
		if !heal_used and enemy<=enemy_max*b.heal_threshold:
			heal_used=true
			cast_left=b.cast
		if cast_left>0:
			cast_left=maxf(0,cast_left-dt)
			if cast_left==0:
				heal_enemy(enemy_max*b.budget)
			return
	counter-=dt

func next_blow():
	if s.hunting:
		counter+=rift_interval()
		return 1.0
	var b=c.behavior
	if !burst:
		burst=3 if style_id==CHAIN else 1
		burst_scale=b.damage[style_id]
		if phase_id>0:
			burst=b.strikes[zone]
			burst_scale=b.special_damage[zone]*(b.last_damage if finisher else 1.0)
			finisher=false
		burst_time=attack_period()-(burst-1)*b.burst_gap
	burst-=1
	counter+=b.burst_gap if burst else burst_time
	return burst_scale

func reset():
	style_id=enemy_style()
	phase_id=0
	burst=0
	finisher=false
	cast_left=0
	heal_used=false
	regen_count=0
	foe_clock=0
	heal_flash=0
	drain_trail=0
	heal_queue[1]=0
	reborn=false
	revive_flash=0.0
	enemy_flash=0.0
	walk=c.walk
	var base_hp=c.hp[zone] if !depth() else c.base[s.map_id]*c.combat.advanced_hp
	enemy_max=roundi(base_hp*(1+c.combat.step*(s.stage-1))*(c.combat.boss*c.combat.boss_scale[depth()] if boss() and s.stage==10 else c.combat.mini if boss() else c.combat.elite if elite() else c.combat.mage if caster() else 1.0))
	if s.map_id==0:
		var row=grassland()
		enemy_max=row[3] if boss() else roundi(row[1]*(c.combat.mage if caster() else 1.0))
	if s.hunting:
		enemy_max=s.rift_foe.hp
		walk=0
	enemy=enemy_max
	heal_budget=roundi(enemy_max*c.behavior.budget)
	delay=0.28
	counter=s.rift_foe.pulse if s.hunting else attack_period()

func boss_loot(first,roll_value):
	var id=s.map_id
	if first and roll_value<=c.boss_reward[0]:
		var t=c.first[zone][0]
		s.molds[t]+=1
		return "首通 · "+mold_name(t)
	if first and roll_value<=100-c.boss_reward[2]:
		s.parcels+=1
		return "首通 · 神秘包裹"
	if first or roll_value<=c.boss_reward[2]:
		if id not in s.tokens:
			s.tokens.append(id)
		return c.difficulties[depth()]+c.zones[zone]+"钥匙"
	return ""

func needs_sword_mold():
	if s.rank>=2 or s.molds[0] or s.imprints.any(func(m):return m.type==0):
		return false
	for i in s.bag.size():
		if i!=s.eq and s.bag[i].type==0:
			return false
	return true

func defeat():
	if s.hunting:
		end_rift(true)
		return
	if rare_seconds()==0 and randi_range(1,100)<=c.sage.spawn:
		s.rare_until=int(Time.get_unix_time_from_system())+c.sage.window
		s.beast=make_rift(false)
	var loot=[]
	var id=s.map_id
	if id==0:
		var coins=randi_range(c.journey.coins[0],c.journey.coins[1])
		s.gold+=coins
		loot.append("金币 +%d"%coins)
		s.missed_ore+=1
	for d in drops(zone):
		var guaranteed=d[0]==c.ores[id] and ((boss() and s.stage==5) or (id==0 and s.missed_ore>=c.journey.ore_every))
		if guaranteed or randi_range(1,100)<=d[1]:
			var n=randi_range(d[2],d[3])
			if d[0]==0:
				s.missed_ore=0
			give(d[0],n)
			loot.append(c.items[d[0]]+" ×%d"%n)
	if boss() and s.stage==10:
		for d in c.supplies.boss:
			if d[0]==zone and randi_range(1,100)<=d[2]:
				give(d[1],1)
				loot.append(c.items[d[1]]+" ×1")
	var source="%d-%d  "%[s.stage,wave]
	if wave==s.encounters:
		hp=max_health()
		s.failures=0
		if !s.retry_target:
			s.last_loss={}
		if s.stage==10:
			var reward=boss_loot(s.clears[id]<10,randi_range(1,100))
			if reward:
				loot.push_front(reward)
		if id==0 and s.stage==2 and s.clears[id]>=2 and needs_sword_mold():
			s.molds[0]+=1
			loot.append("补给 · 剑模具 +1")
		if s.stage>s.clears[id]:
			if id==0:
				give(0,c.journey.first_ore)
				loot.append("铁矿石 ×%d"%c.journey.first_ore)
				if s.stage==2:
					s.iron_lesson=true
					s.molds[0]+=1
					loot.append("剑模具 +1 · 下把铁刃必出完美")
				if s.stage==4:
					s.xp=mini(c.need.back(),s.xp+c.journey.lesson_xp)
					s.molds[0]+=1
					loot.append("剑模具 +1 · 锻造经验 +%d"%c.journey.lesson_xp)
					auto_legend()
			s.gold+=c.first[zone][1]*(depth()+1)
			loot.append("金币 +%d"%(c.first[zone][1]*(depth()+1)))
			s.clears[id]=s.stage
			if unlock_sovereign():
				loot.push_front("世界首领已降临")
		if !s.repeat:
			s.stage=mini(10,s.stage+1)
		start_stage()
	else:
		wave+=1
	s.wins[zone]+=1
	s.total+=1
	var msg="  ".join(loot) if loot else "未掉落素材"
	history.push_front(source+msg)
	history.resize(mini(3,history.size()))
	reset()
	save()

func restart_after_loss():
	dead=0
	var prev=s.map_id
	var k=s.stage-1
	if k==0 and prev>0:
		prev-=1
		k=s.clears[prev]
	if s.failures>=c.journey.fallback and k>0 and s.clears[prev]>=k:
		if !s.retry_target:
			s.retry_target=[s.map_id,s.stage]
		s.map_id=prev
		zone=prev%7
		s.stage=k
		s.repeat=true
		s.failures=0
		start_stage()
	else:
		wave=1
	hp=max_health()
	regen_time=0
	reset()
	save()

func retry_failed():
	if !s.retry_target:
		return false
	var target=s.retry_target
	return enter(target[0],target[1],true)

func armor():
	if s.hunting:
		return 1+s.rift_foe.armor/100.0
	return c.combat.boss_armor[zone] if boss() else c.combat.magic_armor if caster() else c.defense[zone]

func ward():
	if s.hunting:
		return 1+s.rift_foe.ward/100.0
	return c.combat.ward if caster() else 1.0

func show_hit(value,element,critical=false):
	# Separate simultaneous hits without advancing the lifetime of earlier ones.
	var duration=0.55+0.18*log(1.0+value)/log(10.0)
	var lane=1 if element>=0 else -1
	var offset=Vector2(randf_range(-4,4)+lane*4,randf_range(-3,3)+lane*3)
	popups.append({value=value,element=element,crit=critical,age=0.0,duration=duration,offset=offset})

func tick(dt):
	hp=minf(hp,max_health())
	if paused or s.step<6 or ritual:
		return
	heal_flash=maxf(0,heal_flash-dt)
	drain_trail=maxf(0,drain_trail-dt)
	player_trail=maxf(0,player_trail-dt)
	critical_flash=maxf(0,critical_flash-dt)
	heal_clock+=dt
	if heal_clock>=0.5:
		heal_clock=fmod(heal_clock,0.5)
		for side in 2:
			if heal_queue[side]>0:
				show_hit(snappedf(heal_queue[side],0.01),-3-side)
				heal_queue[side]=0
	revive_flash=maxf(0,revive_flash-dt)
	for popup in popups:
		popup.age+=dt
	for i in range(popups.size()-1,-1,-1):
		if popups[i].age>=popups[i].duration:
			popups.remove_at(i)
	impact=maxf(0,impact-dt)
	enemy_flash=maxf(0,enemy_flash-dt)
	if dead>0:
		dead-=dt
		if dead<=0:
			restart_after_loss()
		return
	regen_time+=dt
	if regen_time>=1:
		heal_player(floori(regen_time)*effect(current(),3))
		regen_time=fmod(regen_time,1.0)
	if walk>0:
		if impact>0:
			return
		var step=minf(walk,dt)
		distance+=step*72.0
		walk-=step
		return
	delay-=dt
	var w=current()
	if w.skill<c.skill_cap:
		var seconds=w.get("practice",0.0)+dt*(1+effect(w,1)*0.01)
		var points=floori(minf(c.skill_cap,(seconds+0.000001)/c.skill_seconds))
		w.skill=mini(c.skill_cap,w.skill+points)
		w.practice=maxf(0,seconds-points*c.skill_seconds) if w.skill<c.skill_cap else 0.0
	if delay<=0:
		var critical=randf()*100<crit(w)
		var defense=maxf(1,1+(armor()-1)*(1-effect(w,0)*0.01))
		var factor=c.power[w.type]*(crit_damage(w)*0.01 if critical else 1)
		var physical=maxi(1,safe_int(atk(w)*factor/defense))
		var arcane=safe_int(magic(w,-1 if s.hunting else c.weak[zone])*factor/ward())
		var damage=physical+arcane
		if arcane:
			for i in 5:
				if effect(w,8+i):
					last_element=i
					if i==c.weak[zone]:
						break
		var drained=mini(enemy,damage)*minf(c.combat.leech,effect(w,2))*0.01
		if s.hunting and s.rift_foe.world:
			drained=minf(drained,max_health()*c.rift.leech_limit*interval(w))
		heal_player(drained,true)
		if critical:
			critical_flash=0.18
		enemy-=damage
		hits+=1
		magic_impact=arcane>0
		show_hit(physical,-1,critical)
		if arcane:
			show_hit(arcane,last_element,critical)
		impact=0.29
		delay+=interval(w)
		if enemy<=0:
			defeat()
			return
	update_behavior(dt)
	if counter<=0 and cast_left<=0:
		var mult=next_blow()
		casts+=1
		enemy_flash=0.32
		magic_hit=(caster() and !(style_id==QUICK and zone==0)) or (style_id==QUICK and zone==5) or style_id==SPELL or (phase_id>0 and zone in [2,3,5,6])
		var strength=c.damage[zone] if !depth() else c.combat.advanced_attack+(s.map_id-7)*c.combat.attack_growth
		if s.map_id==0:
			strength=grassland()[2]
		strength*=mult
		var physical=strength*(c.combat.mage_physical if magic_hit else 1.0)
		var arcane=strength*(1.0 if magic_hit else 0.0)
		if s.hunting:
			physical=s.rift_foe.physical
			arcane=s.rift_foe.arcane
		var taken=physical/resist(w,false)+arcane/resist(w,true)
		if style_id==DRAIN and heal_enemy(minf(hp,roundi(taken))*c.behavior.drain)>0:
			drain_trail=0.32
		show_hit(roundi(taken),-2)
		hp=maxf(0,hp-roundi(taken))
		if !hp and !reborn and effect(w,6)>0:
			hp=maxf(1,roundf(max_health()*c.rebirth*0.01))
			reborn=true
			revive_flash=1.2
		elif !hp:
			if s.hunting:
				end_rift(false)
				return
			regen_time=0.0
			dead=c.revive
			s.failures+=1
			s.last_loss={area=s.map_id,stage=s.stage,wave=wave,foe=foe(),remaining=enemy}
			save()

func safe_int(n):
	return roundi(clampf(n,-1e18,1e18))

func amount_text(n):
	if absf(n)>=1e9:
		var exponent=floori(log(absf(n))/log(10))
		return "%.2fe%d"%[n/pow(10,exponent),exponent]
	return str(roundi(n)) if is_equal_approx(n,roundf(n)) else String.num(n,2)

func xp_step(lv):
	return int(c.mastery.xp+lv*c.mastery.step)

func xp_threshold(lv):
	return int(lv*c.mastery.xp+c.mastery.step*lv*(lv-1)*0.5)

func level_for_xp(total):
	var low=0
	var high=int(c.mastery.cap)
	while low<high:
		var mid=ceili((low+high)*0.5)
		if xp_threshold(mid)<=total:
			low=mid
		else:
			high=mid-1
	return low

func mastery(t):
	return level_for_xp(s.expertise[t])

func mastery_progress(t):
	var lv=mastery(t)
	var step=xp_step(mini(lv,c.mastery.cap-1))
	return [step if lv>=c.mastery.cap else s.expertise[t]-xp_threshold(lv),step]

func award_mastery(t,increase,limit=-1):
	if increase<=0:
		return 0
	var gained=maxi(1,roundi(increase*c.mastery.share))
	if limit>=0:
		gained=mini(limit,gained)
	gained=mini(gained,xp_threshold(c.mastery.cap)-s.expertise[t])
	s.expertise[t]+=gained
	return gained

# Keep hammer usage tied to original enchant entries, even when a value reaches zero.
func change_stat(w,k,amount):
	var inherited=w.get("legacy_traits",w.traits)
	var rows=w.traits+inherited if w.has("legacy_traits") else inherited
	if amount<0 and w.has("innate"):
		rows=rows+[w.innate]
	for a in rows:
		if a[0]!=k:
			continue
		var change=amount if k==13 or a[1]<0 else maxf(-a[1],amount)
		a[1]=snappedf(a[1]+change,0.01)
		amount-=change
		if is_zero_approx(amount):
			return
	if !is_zero_approx(amount):
		inherited.append([k,amount])

func merge_adjustments(w):
	for entry in w.get("traits",[])+w.get("legacy_traits",[]):
		if entry.size()>=3 and entry[0]==13 and entry[2]==0 and entry[1]>0:
			entry[0]=5
	if w.has("mods"):
		change_stat(w,13,w.mods[0]*c.attack_step)
		change_stat(w,14,w.mods[1]*c.crit_step)
		change_stat(w,9,w.mods[2]*c.combat.fire)
		w.erase("mods")
	for k in w.get("tune",{}):
		change_stat(w,int(k),w.tune[k])
	w.erase("tune")

func delta(w,k):
	return effect(w,k)

func stat(w,k):
	if k==13:
		return atk(w)
	if k==14:
		return crit(w)
	return effect(w,k)

func stat_name(k):
	return c.effects[k]

func stat_unit(k):
	return "%" if k in [0,1,2,7,14,15] else "/秒" if k==3 else ""

func ceiling(k):
	return {0:100,2:c.combat.leech,7:c.speed_cap,14:c.cap}.get(k,999999)

func can_adjust(i):
	return i>=0 and i<3 and s.rank>=4 and current().skill==c.skill_cap

func tuning_options(stone=-1,persist=true):
	var w=current()
	if !can_adjust(0):
		return []
	if !w.has("offers"):
		var pairs=[]
		for a in c.effects.size():
			if a==6 or stat(w,a)<=0 or stat(w,a)>=ceiling(a)-0.005:
				continue
			for b in c.effects.size():
				if b!=6 and b!=a and stat(w,b)>=(1.02 if b==13 else 0.02) and stat(w,b)<=ceiling(b):
					pairs.append([a,b])
		pairs.shuffle()
		w.offers=[]
		for i in 3:
			if pairs.is_empty():
				break
			w.offers.append(pairs[i%pairs.size()])
		if persist:
			save()
	var options=[]
	for i in w.offers.size():
		var a=w.offers[i][0]
		var b=w.offers[i][1]
		var data=c.tuning
		var gain=base(w)*data.gain[i]*data.unit[a]*multiplier(w)
		if w.q==3:
			gain*=c.artifact.multiplier
		gain*=w.get("reroll",1.0)
		var cost=base(w)*data.cost[i]*data.unit[b]
		var plus=snappedf(minf(ceiling(a)-stat(w,a),gain),0.01)
		var available=stat(w,b)-(1 if b==13 else 0)
		var loss=data.loss[w.q]
		if stone in c.supplies.stones and s.items[stone]>0:
			loss*=1-c.supplies.reduce[c.supplies.stones.find(stone)]
		if w.has("ritual") and b not in [13,14] and sage_pool(w).size()==1 and a in [13,14]:
			available=maxf(0.01,available-0.01)
		var minus=maxf(0.01,snappedf(minf(available,cost)*loss,0.01))
		if plus>0 and minus>0:
			options.append([a,plus,b,minus])
	return options

func offer_text(o):
	return "%s +%s%s     %s −%s%s"%[stat_name(o[0]),amount_text(o[1]),stat_unit(o[0]),stat_name(o[2]),amount_text(o[3]),stat_unit(o[2])]

func adjust(i,stone=-1):
	if !can_adjust(i):
		return ""
	if stone!=-1 and (stone not in c.supplies.stones or !s.items[stone]):
		return ""
	var options=tuning_options(stone)
	if i>=options.size():
		return ""
	var o=options[i]
	var w=current()
	var before=rating(w)
	if stone!=-1:
		s.items[stone]-=1
	w.erase("reroll")
	change_stat(w,o[0],o[1])
	change_stat(w,o[2],-o[3])
	w.erase("offers")
	w.skill=0
	w.practice=0.0
	s.count[4]+=1
	award_mastery(w.type,rating(w)-before)
	hp=minf(hp,max_health())
	record(w)
	save()
	return offer_text(o)

func reroll(id):
	if id not in c.supplies.coal or !s.items[id] or !can_adjust(0):
		return false
	var w=current()
	var previous=tuning_options()
	if previous.is_empty():
		return false
	var previous_pairs=w.offers
	var previous_power=w.get("reroll",1.0)
	w.reroll=c.supplies.reroll[c.supplies.coal.find(id)]*randf_range(1.0,c.supplies.variance)
	w.erase("offers")
	if tuning_options(-1,false)==previous:
		w.offers=previous_pairs
		w.reroll=previous_power
		save()
		return false
	s.items[id]-=1
	save()
	return true

func black_buy(id):
	if id not in c.supplies.black or s.gold<c.value[id]:
		return false
	s.gold-=c.value[id]
	give(id,1)
	save()
	return true

func aid_text(id):
	if id==c.sage.id:
		return "中级开放石炉 · 随机翻倍正词条，武器有损毁风险"
	var a=c.supplies
	if id in a.stones:
		return "本次微调降幅再减少 %d%%"%roundi(100*a.reduce[a.stones.find(id)])
	return "重抽三组方案 · 正收益 ×%.2f～%.2f"%[a.reroll[a.coal.find(id)],a.reroll[a.coal.find(id)]*a.variance]

func batch_id():
	return floori(Time.get_unix_time_from_system()/c.orders.seconds)

func refresh_orders():
	var batch=batch_id()
	if s.batch==batch:
		return false
	s.batch=batch
	s.orders=[]
	var pool=[]
	var materials=[]
	var best_base=10
	for t in c.active_types:
		if s.molds[t]>0 or s.imprints.any(func(m):return m.type==t) or s.bag.any(func(w):return w.type==t):
			pool.append(t)
	if pool.is_empty():
		pool=[0]
	pool.shuffle()
	for id in s.discovered:
		if c.materials.has(str(id)) and c.materials[str(id)].rank<=s.rank:
			materials.append(id)
			best_base=maxi(best_base,base(weapon(0,id)))
	if materials.is_empty():
		materials=[0]
	for i in 3:
		var t=pool[i%pool.size()]
		var key=13
		var need=ceili(best_base*c.orders.threshold[i]*randf_range(c.orders.minimum,1.0))
		if i==1 and s.rank>=2:
			var candidates=[]
			for id in s.discovered:
				for entry in c.traits[id]:
					if entry[0]!=6:
						candidates.append(entry)
			if candidates:
				var target=candidates.pick_random()
				key=target[0]
				need=maxi(1,ceili(target[2]*0.4))
		var prize=[maxi(c.orders.gold*(1+s.rank),need*c.orders.per_point),materials.pick_random(),c.active_types.pick_random()][i]
		s.orders.append({type=t,key=key,need=need,prize=prize,done=false})
	save()
	return true

func order_text(o):
	return "%s · %s至少 %d%s"%[c.types[o.type],stat_name(o.key),o.need,stat_unit(o.key)]

func prize_text(i):
	var prize=s.orders[i].prize
	if i==0:
		return "金币 ×%d"%prize
	if i==1:
		return c.items[prize]+" ×%d"%c.orders.materials
	return mold_name(prize)+" ×%d"%c.orders.molds

func eligible(i,j):
	if s.step<6 or i<0 or i>=s.orders.size() or j<0 or j>=s.bag.size() or j==s.eq:
		return false
	var o=s.orders[i]
	var w=s.bag[j]
	return !o.done and !w.locked and w.type==o.type and stat(w,o.key)>=o.need

func deliver(batch,i,j):
	refresh_orders()
	if batch!=s.batch or !eligible(i,j):
		return ""
	var o=s.orders[i]
	o.done=true
	s.bag.remove_at(j)
	if j<s.eq:
		s.eq-=1
	match i:
		0:s.gold+=o.prize
		1:give(o.prize,c.orders.materials)
		2:s.molds[o.prize]+=c.orders.molds
	save()
	return prize_text(i)
func rare_seconds():
	return maxi(0,s.rare_until-int(Time.get_unix_time_from_system()))

func challenge(world=false):
	if dead>0 or s.hunting or ritual or s.step<6:
		return false
	if world:
		if !s.sovereign:
			return false
		s.rift_foe=s.sovereign
	else:
		if !rare_seconds():
			return false
		s.rift_foe=s.beast if s.beast else make_rift(false)
		s.beast={}
		s.rare_until=0
	capture_battle()
	s.before_rift=s.combat.duplicate()
	hp=max_health()
	regen_time=0
	s.hunting=true
	paused=false
	popups.clear()
	impact=0
	reset()
	save()
	return true

func activate_relic(i):
	if i not in s.relics or ritual:
		return false
	s.active_relic=i if s.active_relic!=i else -1
	save()
	return true

func sage_value(w,k):
	if k in [6,13,14]:
		return 0
	var total=0.0
	for entry in w.traits+w.get("legacy_traits",[]):
		if entry[0]==k:
			total+=entry[1]
	return total

func sage_pool(w):
	var pool=[]
	for k in c.effects.size():
		if sage_value(w,k)>0:
			pool.append(k)
	return pool

func sage_block(i):
	if i<0 or i>=s.bag.size():
		return "请选择武器"
	var w=s.bag[i]
	if !enhancement_unlocked():
		return "中级锻造师开放"
	if s.step<6:
		return "请先完成学徒任务"
	if w.locked:
		return "请先解锁武器"
	if i==s.eq and s.bag.size()==1:
		return "请先准备备用武器"
	if !slots(w):
		return "强化次数已用尽"
	if !sage_pool(w):
		return "需正数词条，可先用铁矿石强化并留一锤"
	if !w.has("ritual") and !s.items[c.sage.id]:
		return "缺少贤者之石"
	return ""

func open_sage(i):
	if ritual or sage_block(i):
		return false
	ritual=s.bag[i].get("ritual",{start=slots(s.bag[i]),paid=false,remaining=-1.0,relic=s.active_relic,hits=0,last="首锤消耗 1 颗贤者之石"})
	ritual.target=i
	forge_clock=Time.get_ticks_msec()
	return true

func risk():
	var r=ritual
	var w=s.bag[r.target]
	var d=c.sage
	var first=d.first-(d.shield if r.relic==0 else 0)
	var step=d.step*d.growth[w.q]*(d.slow if r.relic==1 else 1.0)
	return minf(100,first+w.get("strikes",0)*step)

func invincible_left():
	if !ritual or ritual.remaining<0:
		return 0.0
	var now=Time.get_ticks_msec()
	ritual.remaining=maxf(0,ritual.remaining-(now-forge_clock)/1000.0)
	forge_clock=now
	return ritual.remaining

func pause_sage():
	if !ritual:
		return
	invincible_left()
	if ritual.remaining>=0:
		end_sage()
		return
	ritual={}
	save()

func end_sage():
	if !ritual:
		return ""
	var r=ritual
	s.bag[r.target].erase("ritual")
	var msg=title(s.bag[r.target])+" · 成功 %d 锤"%r.hits
	ritual={}
	save()
	return msg

func hammer():
	if !ritual:
		return ""
	var r=ritual
	var w=s.bag[r.target]
	var free=r.remaining>=0
	if free and invincible_left()<=0:
		return "结束"
	if !free:
		if !r.paid and sage_block(r.target):
			return ""
		if !r.paid:
			s.items[c.sage.id]-=1
			r.paid=true
			w.ritual=r
		if randf()*100<risk():
			s.bag.remove_at(r.target)
			if r.target<s.eq:
				s.eq-=1
			elif r.target==s.eq:
				s.eq=0
			hp=minf(hp,max_health())
			ritual={}
			save()
			return "损毁"
		w.strikes=w.get("strikes",0)+1
		s.count[3]+=1
	var k=sage_pool(w).pick_random()
	var old=sage_value(w,k)
	var before=rating(w)
	change_stat(w,k,old)
	var paid=r.get("xp_paid",0)
	r.xp_gain=award_mastery(w.type,rating(w)-before,maxi(0,c.mastery.sage_cap-paid))
	r.xp_paid=paid+r.xp_gain
	w.erase("offers")
	r.hits+=1
	r.last="%s   %s 变为 %s%s"%[c.effects[k],amount_text(old),amount_text(sage_value(w,k)),stat_unit(k)]
	if !free and slots(w)==0:
		w.erase("ritual")
		r.remaining=float(r.start)
		forge_clock=Time.get_ticks_msec()
	record(w)
	save()
	return "无敌" if r.remaining>=0 else "成功"

var rift_result=""

func resist(w,arcane):
	var guard=w.get("star",{}).get("ward" if arcane else "armor",0)
	return 1+guard/100.0+(magic(w) if arcane else effect(w,4))*c.combat.regen_defense

func unlock_sovereign():
	if s.sovereign or s.clears.size()!=c.ores.size() or s.clears.min()!=10:
		return false
	s.sovereign=make_rift(true)
	return true

func make_rift(world,previous={}):
	var d=c.rift
	var w=current()
	for other in s.bag:
		if rating(other)>rating(w):
			w=other
	var generation=previous.get("generation",0)+1
	var life=c.max_hp+effect(w,4)
	var pulse=d.pulse if world else d.beast_pulse
	var guard=d.armor if world else d.beast_guard
	var veil=d.ward if world else d.beast_guard
	var might=maxf(1,sqrt(rating(w)/float(c.base.back()*c.power_score.scale)))
	guard=safe_int(guard*might)
	veil=safe_int(veil*might)
	if previous:
		guard=maxi(guard,safe_int(previous.armor*d.growth))
		veil=maxi(veil,safe_int(previous.ward*d.growth))
	var phys=atk(w)/(1+guard*0.01*(1-minf(100,effect(w,0))*0.01))
	var dps=(phys+magic(w)/(1+veil*0.01))*c.power[w.type]/interval(w)*(1+crit(w)*0.01*(crit_damage(w)*0.01-1))
	var pressure=life*(d.damage if world else d.beast_damage)
	var recovery=effect(w,3)+minf(dps*minf(c.combat.leech,effect(w,2))*0.01,life*d.leech_limit if world else life)
	pressure=maxf(pressure,recovery*pulse*d.sustain_pressure)
	var data={world=world,generation=generation,name="蚀星天衡 · 第%d代"%generation if world else "隙光兽",
		pulse=pulse,armor=guard,ward=veil,score=rating(w),source=title(w),
		hp=maxi(c.max_hp,safe_int(dps*(d.duration if world else c.sage.beast_hp))),
		physical=safe_int(pressure*d.physical_share*resist(w,false)),arcane=safe_int(pressure*(1-d.physical_share)*resist(w,true)),
		attack=safe_int(maxf(c.base.back(),atk(w)*d.forge))}
	if previous:
		for key in ["hp","physical","arcane","attack"]:
			data[key]=maxi(data[key],safe_int(previous[key]*d.growth))
	return data

func rift_interval():
	return s.rift_foe.pulse*(c.rift.haste if enemy<=enemy_max*c.rift.rage else 1.0)

func end_rift(won,retreat=false):
	if !s.hunting:
		return
	var f=s.rift_foe
	var result="已撤离" if retreat else "挑战失败"
	if won and f.world:
		var code=""
		for i in 3:
			code+=String.chr(randi_range(65,90))
		code+="#%06d"%f.generation
		s.stones.append({code=code,attack=f.attack,armor=safe_int(f.armor*c.rift.inherit),ward=safe_int(f.ward*c.rift.inherit)})
		result="获得女娲之石 "+code+" · 已收入主材仓库"
		s.sovereign=make_rift(true,f)
	elif won:
		result="裂隙闭合 · 未发现遗物"
		if randi_range(1,100)<=c.sage.relic_rate:
			var pool=[]
			for i in c.sage.relics.size():
				if i not in s.relics:
					pool.append(i)
			if pool:
				var id=pool.pick_random()
				s.relics.append(id)
				result=c.sage.relics[id]+" · 可在图书馆激活"
			else:
				result="遗物已全部收藏"
	rift_result=f.name+" · "+result
	history.push_front(rift_result)
	history.resize(mini(3,history.size()))
	s.hunting=false
	s.rift_foe={}
	paused=false
	impact=0
	popups.clear()
	hp=max_health()
	regen_time=0
	reset()
	if s.has("before_rift"):
		restore_battle(s.before_rift)
		s.erase("before_rift")
	save()
