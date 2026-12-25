extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var stage=preload("res://stage.gd")
	for heavy in [false,true]:
		var start=21 if heavy else 13
		var last=stage.sword_angle(start*0.01,0,heavy)
		assert(last < -1.0)
		for k in range(start-1,-1,-1):
			var angle=stage.sword_angle(k*0.01,0,heavy)
			assert(angle>=last)
			last=angle
		for k in 15:
			var angle=stage.sword_angle(0.64,0.29-k*0.01,heavy)
			assert(angle>=last-0.0001)
			last=angle
		assert(last>0.3)
	var path="user://test_%d"%Time.get_ticks_usec()
	Engine.set_meta("test_save",path)
	var node=preload("res://main.tscn").instantiate()
	var g=node.g
	var s=g.s
	root.add_child(node)
	assert(s.step==0)
	g.tick(5)
	assert(g.enemy==60)
	for i in 6:
		var actions=0
		while s.step==i:
			actions+=1
			assert(actions<=12)
			if node.mode=="主材" and node.menu:
				node.buttons["选用主材"].pressed.emit()
			elif node.mode=="主材":
				assert(node.results.get_child_count()==1)
				var steel=node.results.get_child(0)
				assert(steel.tooltip_text.contains("精钢") and !steel.disabled)
				steel.pressed.emit()
			else:
				assert(node.overlay and !node.overlay.target.disabled)
				node.overlay.target.pressed.emit()
			await process_frame
		assert(s.step==i+1)
		if node.page=="工序":
			node._process(2.0)
		if node.page=="成品":
			node._process(3.1)
			assert(node.body.find_children("*","ProgressBar",true,false).size()==1)
			node.buttons["立即装备"].pressed.emit()
		else:
			node.buttons["确认"].pressed.emit()
		await process_frame
		if i==2:
			assert(s.xp==45 and s.seen)
	node.go("讨伐")
	assert(g.current().mat==1)
	assert(!node.buttons.has("设置") and !node.buttons.has("星火镇"))
	node.buttons["世界"].pressed.emit()
	assert(node.page=="世界" and !node.buttons.has("角色"))
	node.buttons["头像"].pressed.emit()
	assert(node.mode=="锻造师档案")
	node.buttons["关闭"].pressed.emit()
	node.buttons["星落遗迹"].pressed.emit()
	assert(node.page=="世界" and node.map_note.text.contains("解锁"))
	node.buttons["风铃草原"].pressed.emit()
	assert(node.page=="讨伐")
	node.go("世界")
	node.buttons["设置"].pressed.emit()
	assert(node.mode=="设置")
	node.buttons["关闭"].pressed.emit()
	node.buttons["星火镇"].pressed.emit()
	assert(node.page=="星火镇")
	for place in preload("res://town.gd").PLACES:
		node.buttons[place[0]].pressed.emit()
		assert(node.page==place[1])
		node.go("星火镇")
	node.buttons["‹ 世界"].pressed.emit()
	assert(node.page=="世界")
	node.go("锻造屋")
	assert(!node.buttons["素材合成"].disabled and node.buttons["武器强化"].disabled)
	assert(node.buttons["白板制模"].disabled)
	node.go("讨伐")
	g.current().skill=254
	g.current().traits.append([1,100,2])
	g.walk=0
	g.current().practice=0.0
	g.delay=2.0 # Keep both samples in combat regardless of a preceding critical hit.
	g.tick(0.86)
	assert(g.current().skill==254)
	g.tick(0.9)
	assert(g.current().skill==255)
	g.current().traits.pop_back()
	g.delay=0
	for i in 900:
		node._process(0.05)
	assert(s.total>=5 and s.gold>=80 and g.current().skill==255)
	s.clears[0]=10
	node.target(1)
	assert(g.enemy==g.c.hp[1])
	for p in ["星火镇","图鉴","素材商店","世界","背包","锻造屋"]:
		node.go(p)
		await process_frame
	for i in 4:
		node.tab(i)
	node.go("素材商店")
	node.results.get_child(0).pressed.emit()
	node.buy()
	for id in g.c.items.size():
		g.give(id,100)
	node.navigate("背包")
	node.tab(2)
	node.search_box.text="铁矿"
	node.fill_stock("铁矿")
	node.results.get_child(0).pressed.emit()
	node.buttons["关闭"].pressed.emit()
	assert(!node.menu and node.search_box.text=="铁矿")
	node.tab(1)
	node.results.get_child(0).pressed.emit()
	node.buttons["用于锻造"].pressed.emit()
	assert(node.page=="武器锻造")
	node.navigate("背包")
	node.buttons["物品0"].pressed.emit()
	node.buttons["出售 · %d 金币"%g.price(s.bag[0])].pressed.emit()
	var count=s.bag.size()
	node.buttons["取消"].pressed.emit()
	assert(s.bag.size()==count and node.menu!=null)
	node.buttons["锁定"].pressed.emit()
	assert(s.bag[0].locked)
	node.buttons["物品0"].pressed.emit()
	node.buttons["解锁"].pressed.emit()
	s.xp=g.c.need.back()
	g.mix(g.c.recipes[1])
	node.promote()
	node.go("武器强化")
	node.warehouse("强化素材")
	assert(node.results.get_child_count()==1+g.c.traits.filter(func(a):return !a.is_empty()).size())
	node.search_box.text="龙鳞"
	node.search_box.text_changed.emit("龙鳞")
	g.enemy=1
	g.walk=0
	g.delay=0
	node._process(0.01)
	assert(node.results.get_child_count()==1 and node.search_box.text=="龙鳞")
	node.results.get_child(0).pressed.emit()
	node.buttons["选用强化素材"].pressed.emit()
	assert(node.choice==5 and node.mode=="")
	node.warehouse("主材")
	node.buttons["关闭"].pressed.emit()
	assert(node.main_mat==1)
	assert(!g.can_make(1,7))
	var equipped=s.eq
	node.buttons["强化目标"].pressed.emit()
	node.buttons["物品0"].pressed.emit()
	node.buttons["选为强化目标"].pressed.emit()
	assert(node.enhance_target==0 and s.eq==equipped)
	var stock=s.items[5]
	node.buttons["敲击"].pressed.emit()
	assert(s.items[5]==stock-1 and s.bag[0].traits.size()==1)
	assert(s.eq==equipped and g.current().traits.is_empty())
	node._process(1.6)
	node.buttons["确认"].pressed.emit()
	assert(!node.buttons.has("敲击") and node.buttons.has("更换强化武器") and node.enhance_target==0)
	node.buttons["强化目标"].pressed.emit()
	assert(node.buttons["物品0"].disabled)
	node.buttons["物品%d"%equipped].pressed.emit()
	node.buttons["选为强化目标"].pressed.emit()
	assert(node.enhance_target==equipped)
	node.go("武器强化")
	for i in 3:
		if g.slots(g.current())==0:
			node.equip(1)
		assert(g.enhance(5)!="")
	node.promote()
	assert(s.rank==3)
	for points in [0,10,200,254]:
		g.current().skill=points
		for k in 3:
			assert(g.adjust(k)=="" and g.current().skill==points)
	s.bag[0].skill=87
	node.go("属性调整")
	assert(g.tuning_options().is_empty())
	g.current().practice=3.499
	g.walk=0
	g.delay=0.0
	node._process(0.01)
	assert(g.tuning_options().size()==3)
	assert(node.buttons.has(g.offer_text(g.tuning_options()[0])))
	var sample=g.weapon()
	sample.traits=[[0,3,0],[0,6,0],[1,5,2]]
	sample.mods=[2,3,4]
	g.merge_adjustments(sample)
	s.bag.append(sample)
	var old_molds=s.molds[0]
	g.recycle(s.bag.size()-1,false)
	assert(s.imprints.is_empty() and s.molds[0]==old_molds+1)
	s.rank=4
	s.bag.append(sample)
	g.recycle(s.bag.size()-1,false)
	s.rank=3
	assert(s.imprints[0].carry==sample.traits.size()*g.c.inherit and s.imprints[0].traits==[[13,4],[14,12],[9,12],[0,9],[1,5,2]])
	assert(g.craft(6,8)!="")
	assert(g.effect(s.bag.back(),0)==9 and g.effect(s.bag.back(),9)==12)
	g.recycle(s.bag.size()-1,true)
	assert(s.imprints.is_empty())
	for i in 3:
		g.current().skill=255
		assert(g.adjust(i)!="" and g.current().skill==0)
		assert(s.bag[0].skill==87 and g.adjust(i)=="")
	g.current().skill=255
	g.change_stat(g.current(),14,80)
	assert(g.tuning_options().all(func(o):return o[0]!=14))
	g.current().erase("offers")
	assert(!g.current().has("tune"))
	g.change_stat(g.current(),14,-80)
	node.promote()
	assert(s.rank==5)
	var recycled=s.eq
	var traits=(g.current().legacy_traits+g.current().traits).duplicate(true)
	var inherited=g.current().traits.size()*2
	s.eq=0
	var before=g.atk(g.current())
	s.molds[0]=20
	assert(g.recycle(recycled,false)!="" and s.imprints.size()==1)
	assert(g.atk(g.current())==before and s.molds[0]==20)
	assert(s.imprints[0].traits==g.merged(traits) and !s.imprints[0].has("tune"))
	var saved=preload("res://game.gd").new(path)
	assert(saved.s.imprints==s.imprints)
	node.navigate("背包")
	node.tab(1)
	node.buttons["物品6"].pressed.emit()
	node.buttons["用于锻造"].pressed.emit()
	assert(node.mold==6 and node.page=="武器锻造")
	node.buttons["主材"].pressed.emit()
	node.buttons["物品7"].pressed.emit()
	node.buttons["选用主材"].pressed.emit()
	var expected=g.preview(6,7,2)
	g.c=g.c.duplicate(true)
	g.c.artifact.chance=0
	s.pity=29
	node.buttons["开始锻造"].pressed.emit()
	assert(s.bag.back()==expected and s.imprints.is_empty() and node.mold==0)
	assert(expected.type==0 and expected.carry==inherited and expected.legacy_traits==g.merged(traits))
	assert(is_equal_approx(g.atk(expected),26+inherited+g.effect(expected,5)+g.delta(expected,13)))
	assert(is_equal_approx(g.crit(expected),clampf(g.delta(expected,14),0,65)))
	assert(g.slots(expected)==4 and !expected.skill)
	node.equip(s.bag.size()-1)
	assert(g.enhance(5)!="")
	traits.append(g.current().traits[0])
	recycled=s.eq
	s.eq=0
	g.recycle(recycled,false)
	assert(s.imprints[0].carry==inherited+2 and s.imprints[0].traits==g.merged(traits))
	g.craft(0,1)
	assert(!s.bag.back().carry and s.bag.back().legacy_traits.is_empty())
	g.change_stat(s.bag.back(),13,4)
	g.recycle(s.bag.size()-1,false)
	assert(s.imprints.size()==2)
	assert(g.craft(6,4)!="")
	assert(s.bag.back().type==0 and s.bag.back().legacy_traits==g.merged(traits))
	assert(s.imprints.size()==1 and s.imprints[0].traits==[[13,4]])
	assert(g.mix(g.c.recipes.back())!="")
	for i in g.c.active_types:
		s.molds[i]=10
		for mat in [0,1,4,5,7,8,9]:
			assert(g.craft(i,mat)!="" and s.bag.back().type==i)
			assert(s.bag.back().mat==mat)
		assert(g.weapon_name(i,0)!=g.weapon_name(i,1))
		assert(s.bag.back().type==i)
		node.equip(s.bag.size()-1)
		node.go("讨伐")
		await process_frame
	g.save()
	var restored=preload("res://game.gd").new(path)
	assert(restored.s==s and restored.zone==g.zone and restored.enemy==g.enemy)
	restored.s.bag[0].skill=800
	restored.current().skill=500
	restored.s.molds=[1,2,3,4,5,6]
	restored.s.bonus=17
	restored.save()
	var capped=preload("res://game.gd").new(path)
	assert(capped.current().skill==255 and capped.s.bag[0].skill==255)
	assert(capped.s.molds==[3,0,3,4,5,6] and capped.current().carry==17 and !capped.s.bag[0].carry)
	assert(preload("res://game.gd").new(path).current().carry==17)
	capped.s.imprints[0].erase("type")
	capped.s.molds=[7]
	capped.current().type=1
	capped.save()
	var migrated=preload("res://game.gd").new(path)
	assert(migrated.s.molds==[7,0,0,0,0,0] and migrated.current().type==0)
	assert(migrated.mold_type(6)==0 and migrated.preview(6,4,0).legacy_traits==[[13,4]])
	g.c=g.c.duplicate(true)
	var extra=g.c.items.size()
	g.c.items.append("测试矿石")
	g.c.traits.append(g.c.traits[0].duplicate(true))
	g.c.materials[str(extra)]=g.c.materials["1"].duplicate()
	g.c.materials[str(extra)].sword="测试剑"
	s.items.append(2)
	node.c=g.c
	node.go("武器锻造")
	node.buttons["主材"].pressed.emit()
	node.fill_stock("测试矿石")
	assert(node.results.get_child_count()==1)
	node.results.get_child(0).pressed.emit()
	node.buttons["选用主材"].pressed.emit()
	assert(node.main_mat==extra and g.can_make(0,extra) and s.items[extra]==2)
	assert(g.craft(0,extra)!="" and s.items[extra]==1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var old=FileAccess.open(path,FileAccess.WRITE)
	old.store_var({crafts=7,enhance=3,weapon={skill=50},gold=20})
	old.close()
	var legacy=preload("res://game.gd").new(path+"new",path)
	assert(legacy.s.xp==105 and legacy.atk(legacy.current())==19)
	assert(legacy.current().skill==50 and legacy.s.step==6)
	for suffix in ["","new"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	test_cap(node)
	assert(cap_verified)
	await expansion()
	assert(verified)
	assert(expedition())
	assert(test_commissions(node))
	assert(test_artifact(node))
	assert(test_sage(node))
	assert(test_rift(node))
	assert(test_behavior())
	assert(test_power_xp())
	print("PASS power XP, behavior, rift, sovereign, Nuwa, sage, relics, risk save, transient frenzy, artifact, supplies, popups, migration, commissions, mastery, timing, tuning, crystal drops, 210 stages, keys, rewards, sale, rating, tutorial, combat, shop, ranks, gear, persistence, market, codex, enchants, zones, mold skill")
	quit()

var verified=false

func expansion():
	var path="user://market_test_%d"%Time.get_ticks_usec()
	Engine.set_meta("test_save",path)
	var ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	var g=ui.g
	var s=g.s
	g.c=g.c.duplicate(true)
	ui.c=g.c
	var c=g.c
	g.paused=true
	s.step=6
	assert(g.known_name(0)=="铁矿石" and g.known_name(3)=="？？？")
	ui.go("图鉴")
	assert(ui.live.any(func(pair):return pair[0].text.contains("？？？")))
	assert(!ui.live.any(func(pair):return pair[0].text.contains("星陨铁")))
	g.give(3,1)
	s.rank=1
	assert(g.mix(c.recipes[1])!="" and !s.items[3])
	assert(g.known_name(3)=="史莱姆凝液" and g.known_name(7)==c.items[7])
	assert(g.buy_parcel()=="" and g.open_parcel()=="")
	s.gold=c.market.price*2
	ui.go("星火镇")
	ui.buttons["黑市"].pressed.emit()
	assert(ui.page=="黑市" and !s.met_smith)
	ui.buttons["购买一份 · %d 金币"%c.market.price].pressed.emit()
	assert(s.parcels==1 and s.gold==c.market.price)
	var saved=preload("res://game.gd").new(path)
	assert(saved.s.parcels==1 and saved.known_name(3)==c.items[3])
	s.clears=[10,10,10,0,10,0,0]
	assert(g.next_area()==3)
	c.market.chance=100
	c.drops[3]=[[10,48,1,2]]
	ui.buttons["确认"].pressed.emit()
	ui.buttons["查看包裹 ×1"].pressed.emit()
	ui.buttons["开启一份"].pressed.emit()
	assert(!s.parcels and s.items[10]>0 and !s.wins[3] and g.known_name(10)==c.items[10])
	c.market.chance=0
	var steel=s.items[1]
	assert(g.buy_parcel()!="" and g.open_parcel()!="" and s.items[1]>=steel+2)
	s.clears.fill(10)
	assert(g.next_area()==c.zones.size()-1)
	s.xp=45
	assert(g.smith_progress()==[2,0,60])
	s.xp=c.need.back()-1
	ui.go("黑市")
	assert(!s.met_smith)
	s.xp+=1
	ui.go("黑市")
	assert(ui.page=="炉印" and s.met_smith and g.learn_molds()=="")
	ui.buttons["改日再谈"].pressed.emit()
	assert(ui.page=="黑市")
	s.gold=c.market.lesson
	ui.go("黑市")
	ui.buttons["习得白板制模 · %d 金币"%c.market.lesson].pressed.emit()
	assert(s.knows_molds and !s.gold and !g.can_split() and g.learn_molds()=="")
	s.rank=5
	assert(g.can_split() and g.split_weapon(s.eq)=="")
	var w=g.weapon(3,1,2)
	w.locked=true
	w.mods=[1,2,3]
	w.carry=22
	w.traits=[[5,4,12]]
	s.bag.append(w)
	assert(g.split_weapon(1)=="")
	w.locked=false
	ui.go("锻造屋")
	ui.buttons["白板制模"].pressed.emit()
	assert(ui.buttons["物品0"].disabled)
	ui.buttons["物品1"].pressed.emit()
	ui.buttons["确认制模"].pressed.emit()
	assert(s.bag.size()==1 and s.molds[3]==2 and s.imprints.is_empty() and !s.count[5])
	assert(g.preview(3,1,0)==g.weapon(3,1,0))
	saved=preload("res://game.gd").new(path)
	assert(saved.s.knows_molds and saved.can_split() and !saved.meet_smith())
	for mat in range(10,15):
		for t in c.active_types:
			var preview=g.preview(t,mat,0)
			assert(preview.type==t and g.atk(preview)>20 and g.slots(preview)>=3)
	g.give(12,1)
	g.give(13,1)
	assert(g.mix(c.recipes.back())!="" and s.items[14]==1)
	for row in c.traits:
		for entry in row:
			assert((entry[0]==6)==(entry[1]==100))
	g.give(15,1)
	assert(g.enhance(15).contains("复生"))
	g.current().legacy_traits=[[3,4,10],[4,20,11],[5,15,12],[6,1,15]]
	assert(g.max_health()==120 and g.atk(g.current())==25)
	g.hp=50
	g.tick(1)
	assert(g.hp==50)
	g.paused=false
	g.delay=100
	g.counter=20
	g.tick(1)
	assert(g.hp==54)
	g.hp=1
	g.counter=0
	g.tick(0.01)
	assert(g.hp==60 and g.reborn and g.dead==0)
	g.hp=1
	g.counter=0
	g.tick(0.01)
	assert(g.hp==0 and g.dead>0)
	g.tick(c.revive)
	assert(g.hp==120 and !g.reborn)
	s.total=200
	g.paused=true
	ui.go("讨伐")
	ui.warehouse("关卡")
	for i in c.zones.size():
		assert(g.enter(i,1))
		ui.go("讨伐")
		await process_frame
		assert(g.enemy==c.hp[i])
		g.enemy=1
		g.walk=0
		g.delay=0
		g.tick(0.01)
		assert(g.wave==2 and g.enemy==g.enemy_max and s.total==201+i)
		g.paused=true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	verified=true

var cap_verified=false

func test_cap(ui):
	var path="user://xp_%d"%Time.get_ticks_usec()
	var g=preload("res://game.gd").new(path)
	var s=g.s
	var c=g.c
	s.rank=4
	s.xp=4999
	s.step=6
	s.speed=2
	s.seen=true
	s.keep=false
	s.molds[0]=6
	s.items[1]=6
	var gold=s.gold
	var equipped=s.eq
	assert(!g.ready_rank() and !g.can_split())
	ui.g=g
	ui.s=s
	ui.c=c
	ui.pick(0,1)
	ui.go("武器锻造")
	ui.buttons["开始锻造"].pressed.emit()
	assert(ui.page=="成品" and ui.message.contains("经验 +1") and ui.message.contains("自动晋升"))
	assert(s.rank==5 and s.xp==5000 and g.smith_progress()==[20,0,0])
	assert(s.gold==gold+c.promotion[5][1] and s.molds[0]==6)
	ui.buttons["放入背包"].pressed.emit()
	assert(ui.page=="武器锻造" and ui.main_mat==1 and s.eq==equipped)
	assert(s.bag.size()==2 and s.items[1]==5 and !g.can_split())
	ui.buttons["开始锻造"].pressed.emit()
	assert(ui.message.contains("已满") and s.xp==5000 and s.count[0]==2)
	assert(s.gold==gold+c.promotion[5][1] and s.molds[0]==5)
	ui.buttons["放入背包"].pressed.emit()
	ui.go("世界")
	ui.buttons["头像"].pressed.emit()
	assert(ui.mode=="锻造师档案" and !ui.buttons.has("申请传说"))
	ui.go("黑市")
	assert(ui.page=="炉印" and !g.can_split())
	s.gold=c.market.lesson
	assert(g.learn_molds()!="" and g.can_split())
	s.xp=9999
	g.save()
	var restored=preload("res://game.gd").new(path)
	assert(restored.s.xp==5000 and restored.can_split() and restored.s.gold==0)
	s.rank=4
	s.xp=480
	g.save()
	restored=preload("res://game.gd").new(path)
	assert(restored.s.rank==4 and restored.s.xp==2500)
	s.rank=3
	s.xp=5000
	s.count[4]=3
	assert(g.promote().contains("自动晋升") and s.rank==5)
	g.paused=true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	cap_verified=true
func expedition():
	var path="user://journey_%d"%Time.get_ticks_usec()
	var g=preload("res://game.gd").new(path)
	var s=g.s
	s.step=6
	g.give(2,2)
	assert(g.sell_material(2,1) and s.fraction==2)
	assert(g.sell_material(2,1) and s.gold==1 and !g.sell_material(2,1))
	assert(!g.enter(0,2) and !g.enter(7))
	var w=g.current()
	var initial=g.rating(w)
	w.traits=[[7,40],[9,10]]
	g.record(w)
	assert(g.interval(w)<g.c.interval[0] and g.rating(w)>initial)
	assert(g.magic(w,1)>g.magic(w,0))
	w.traits.clear()
	assert(s.best.score>g.rating(w))
	assert(g.boss_loot(true,92).contains("模具"))
	assert(g.boss_loot(true,93).contains("包裹"))
	assert(g.boss_loot(false,6)=="")
	for id in 21:
		assert(g.enter(id))
		assert(g.drops(id%7)[0][0]==g.c.ores[id])
		for k in range(1,11):
			var count=s.encounters
			assert(count>=3 and count<=9)
			for wave in range(1,count+1):
				assert(s.stage==k and g.wave==wave and s.encounters==count)
				assert(g.boss()==(wave==count and k%5==0))
				var ore=g.c.ores[id]
				var before=s.items[ore]
				g.defeat()
				if wave==count and k==5:
					assert(s.items[ore]==before+1+(g.c.journey.first_ore if id==0 else 0))
			assert(s.clears[id]==k)
		assert(s.stage==10 and g.wave==1)
		assert(g.boss_loot(false,5).contains("钥匙"))
		g.boss_loot(true,96)
		assert(s.tokens.size()==id+1)
		assert(g.enter(id,5))
		for step in s.encounters:
			g.defeat()
		assert(s.stage==5 and g.wave==1)
	g.defeat()
	var count=s.encounters
	g.tick(0.4)
	assert(g.distance>0 and g.hits==0)
	g.paused=true
	var distance=g.distance
	g.tick(1)
	assert(g.distance==distance and g.walk>0)
	g.paused=false
	g.tick(1)
	distance=g.distance
	g.tick(0.3)
	assert(g.hits==1 and g.distance==distance)
	g.dead=0.2
	g.tick(0.3)
	assert(g.wave==1 and s.encounters==count)
	var restored=preload("res://game.gd").new(path)
	assert(restored.wave==1 and restored.s.encounters==count)
	assert(restored.keys(2)==7 and restored.s.repeat and restored.zone==6)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true
func test_commissions(ui):
	var path="user://orders_test_%d"%Time.get_ticks_usec()
	var g=preload("res://game.gd").new(path)
	var s=g.s
	s.step=6
	for d in 3:
		s.map_id=d*7
		for i in 7:
			assert(g.drops(i).any(func(row):return row[0]==16+g.c.element[i]))
	s.map_id=0
	for t in g.c.active_types:
		s.bag[0]=g.weapon(t)
		g.walk=0
		g.counter=100
		g.delay=0
		g.enemy=100000
		for j in 350:
			g.tick(0.01)
		assert(g.current().skill==1)
		g.walk=1
		g.tick(0.5)
		assert(g.current().practice<0.00001)
	s.bag[0]=g.weapon()
	s.bag.append(g.weapon(0,1))
	g.paused=true
	ui.g=g
	ui.s=s
	ui.c=g.c
	ui.go("世界")
	ui.buttons["委托"].pressed.emit()
	assert(ui.mode=="限时委托" and s.orders.size()==3)
	var batch=s.batch
	assert(!g.eligible(0,0) and g.eligible(0,1))
	s.bag[1].locked=true
	assert(g.deliver(batch,0,1)=="" and s.bag.size()==2)
	s.bag[1].locked=false
	assert(g.deliver(batch-1,0,1)=="" and s.bag.size()==2)
	ui.orders_page(0,1)
	ui.buttons["确认交付"].pressed.emit()
	assert(s.gold>0 and s.bag.size()==1 and ui.feedback=="trade")
	s.bag.append(g.weapon(0,1))
	assert(g.deliver(batch,0,1)=="" and s.bag.size()==2)
	var id=s.orders[1].prize
	var amount=s.items[id]
	assert(g.deliver(batch,1,1)!="" and s.items[id]==amount+g.c.orders.materials)
	s.bag.append(g.weapon(0,1))
	id=s.orders[2].prize
	amount=s.molds[id]
	assert(g.deliver(batch,2,1)!="" and s.molds[id]==amount+g.c.orders.molds)
	var saved=preload("res://game.gd").new(path)
	assert(saved.s.orders==s.orders)
	s.batch-=1
	assert(g.refresh_orders() and s.orders.all(func(o):return !o.done))
	s.rank=5
	s.xp=5000
	s.expertise[0]=g.xp_threshold(1)-1
	assert(g.craft(0,0)!="" and g.mastery(0)==1 and g.mastery(2)==0)
	assert(s.bag.back().mastery==0 and is_equal_approx(g.atk(g.preview(0,0,0)),10.0))
	var w=g.current()
	w.skill=255
	w.traits=[[6,1,15],[9,5,17],[14,8,9]]
	var opts=g.tuning_options()
	assert(opts.size()==3)
	for o in opts:
		assert(o[0] in [9,13,14] and o[2] in [9,13,14] and o[0]!=o[2])
		assert(o[1]>0 and o[3]>0)
	saved=preload("res://game.gd").new(path)
	assert(saved.tuning_options()==opts)
	w.offers=[[13,14],[14,13],[9,13]]
	w.mat=11
	var cost=g.tuning_options()[0][3]
	w.q=1
	assert(absf(g.tuning_options()[0][3]-cost*0.75)<=0.00501)
	w.q=2
	assert(absf(g.tuning_options()[0][3]-cost*0.5)<=0.00501)
	var before=g.atk(w)
	var gain=g.tuning_options()[0][1]
	assert(g.adjust(0)!="" and is_equal_approx(g.atk(w),before+gain) and w.skill==0)
	assert(g.effect(w,6)==1 and g.adjust(0)=="")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true
func test_artifact(ui):
	var path="user://art_%d"%Time.get_ticks_usec()
	var g=preload("res://game.gd").new(path)
	g.c=g.c.duplicate(true)
	var c=g.c
	var s=g.s
	s.rank=4
	s.step=6
	s.gold=10000
	s.xp=5000
	s.pity=c.guarantee-1
	assert(is_equal_approx(g.artifact_chance(0),0.001))
	s.expertise[0]=g.xp_threshold(30)
	assert(is_equal_approx(g.artifact_chance(0),0.004) and is_equal_approx(g.artifact_chance(2),0.001))
	var test_weapon=g.weapon()
	var original=g.rating(test_weapon)
	test_weapon.traits=[[14,9,9],[15,35,13]]
	assert(g.crit(test_weapon)==9 and g.crit_damage(test_weapon)==235 and g.rating(test_weapon)>original)
	assert(g.sage_pool(test_weapon)==[15])
	for id in [5,6,9,13]:
		assert(g.odds_text(c.traits[id][0],test_weapon).contains("暴击"))
	g.show_hit(15000,-1,true)
	g.show_hit(2,1)
	assert(g.popups[0].duration>g.popups[1].duration and g.popups[0].age==0)
	g.popups.clear()
	c.artifact.chance=1.0
	assert(g.roll()==2)
	s.rank=5
	s.expertise[0]=g.xp_threshold(5)
	assert(g.craft(0,0)!="" and s.bag.back().q==3 and s.pity==c.guarantee-1)
	s.eq=1
	var w=g.current()
	assert(g.atk(w)==15 and g.enchanted(w,9,10)==10.5)
	assert(g.enchanted(w,9,10)==g.enchanted(g.weapon(),9,10))
	assert(!g.black_buy(43) and g.black_buy(41))
	for i in [41,42,43,44]:
		assert(!g.buy(i,1))
	for row in c.supplies.boss:
		row[2]=100
		s.clears.fill(10)
		assert(g.enter(row[0],10))
		g.wave=s.encounters
		g.defeat()
		assert(s.items[row[1]]==1)
	w.skill=255
	w.legacy_traits=[[14,8,9]]
	w.offers=[[13,14],[14,13],[13,14]]
	var opts=g.tuning_options()
	assert(is_equal_approx(opts[0][1],3.15) and is_equal_approx(opts[0][3],0.06))
	assert(g.tuning_options(41)[0][3]<opts[0][3] and s.items[41]==1)
	assert(g.reroll(44) and !s.items[44] and w.skill==255 and g.tuning_options()!=opts)
	assert(g.adjust(0,41)!="" and !s.items[41] and !w.has("tune") and !w.skill)
	assert(g.slots(w)==4)
	w.traits=[[9,7,17]]
	w.mods=[1,0,1]
	w.tune={9:1.5,13:-1}
	var previous=g.atk(w)
	g.save()
	g=preload("res://game.gd").new(path)
	w=g.current()
	assert(!w.has("tune") and !w.has("mods"))
	assert(is_equal_approx(g.atk(w),previous+1) and g.effect(w,9)==11.5)
	g.walk=0
	g.delay=0
	g.tick(0.01)
	assert(g.popups.size()==2 and g.popups[0].element==-1 and g.popups[1].element==1)
	g.paused=true
	ui.g=g
	ui.s=g.s
	ui.c=g.c
	ui.go("星火镇")
	ui.buttons["图书馆"].pressed.emit()
	assert(ui.page=="图书馆")
	ui.go("武器锻造")
	ui.go("属性调整")
	ui.go("素材商店")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true
func test_sage(ui):
	var path="user://sage_%d"%Time.get_ticks_usec()
	var game=preload("res://game.gd")
	var g=game.new(path)
	g.c=g.c.duplicate(true)
	var c=g.c
	var s=g.s
	s.step=6
	s.rank=5
	s.xp=5000
	s.gold=c.sage.price
	assert(!g.synthesize() and g.learn_sage() and !g.learn_sage())
	for part in c.sage.recipe:
		g.give(part[0],part[1])
	assert(g.synthesize() and s.items[c.sage.id]==1 and !g.synthesize())
	c.sage.spawn=100
	c.sage.relic_rate=100
	g.defeat()
	var wave=g.wave
	assert(g.challenge() and g.foe()=="隙光兽" and !g.challenge())
	g.defeat()
	assert(s.relics.size()==1 and g.wave==wave and !s.hunting)
	assert(g.activate_relic(s.relics[0]))
	s.bag.append(g.weapon(0,1,1))
	s.eq=1
	var w=g.current()
	w.traits=[[6,1,15]]
	assert(!g.open_sage(1))
	w.legacy_traits=[[9,4,17]]
	w.locked=true
	assert(!g.open_sage(1))
	w.locked=false
	assert(g.open_sage(1))
	var risk=g.risk()
	assert(risk>0 and risk<=5)
	g.pause_sage()
	assert(s.items[c.sage.id]==1 and !w.has("ritual"))
	s.active_relic=-1
	c.sage.first=0
	assert(g.open_sage(1) and g.ritual.start==2)
	assert(g.hammer()=="成功" and g.slots(w)==1 and g.effect(w,9)==8)
	assert(!s.items[c.sage.id] and g.risk()>0)
	g.pause_sage()
	w.skill=255
	w.offers=[[9,13],[13,9],[9,13]]
	assert(g.adjust(0)!="")
	var updated=g.effect(w,9)
	g=game.new(path)
	g.c=g.c.duplicate(true)
	s=g.s
	w=g.current()
	assert(g.open_sage(1) and g.ritual.start==2 and g.ritual.hits==1 and g.risk()>5)
	g.c.sage.first=0
	g.c.sage.step=0
	ui.g=g
	ui.c=g.c
	ui.s=s
	ui.go("贤者石炉")
	ui.strike_sage()
	assert(g.ritual.remaining>0 and g.ritual.remaining<=2 and !w.has("ritual"))
	assert(!ui.leave_button.visible and g.slots(w)==0)
	ui.strike_sage()
	assert(is_equal_approx(g.effect(w,9),updated*4) and g.effect(w,6)==1)
	var loaded=game.new(path)
	assert(!loaded.ritual and !loaded.current().has("ritual") and !loaded.open_sage(1))
	assert(loaded.effect(loaded.current(),9)==g.effect(w,9))
	g.forge_clock-=3000
	ui.sage_update()
	assert(!g.ritual and ui.page=="结算")
	s.bag.append(g.weapon(0,1))
	s.eq=2
	g.current().legacy_traits=[[5,2,12]]
	g.give(c.sage.id,1)
	g.c.sage.first=100
	var molds=s.molds.duplicate()
	assert(g.open_sage(2) and g.hammer()=="损毁")
	assert(s.bag.size()==2 and s.eq==0 and !s.items[c.sage.id] and s.molds==molds)
	g.walk=0
	g.counter=0
	g.delay=2
	g.tick(0.01)
	assert(g.popups.back().element==-2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true

func test_rift(ui):
	var path="user://rift_%d"%Time.get_ticks_usec()
	var game=preload("res://game.gd")
	var g=game.new(path)
	g.c=g.c.duplicate(true)
	var s=g.s
	s.step=6
	s.rank=5
	s.xp=5000
	s.clears.fill(10)
	s.clears[20]=9
	assert(!g.unlock_sovereign() and !g.challenge(true))
	s.bag.append(g.weapon(0,34,2))
	var w=s.bag.back()
	s.map_id=20
	g.zone=6
	s.stage=10
	g.wave=s.encounters
	g.defeat()
	var f=s.sovereign.duplicate(true)
	assert(f.score==g.rating(w) and f.physical>0 and f.arcane>0)
	s.eq=1
	var wave=g.wave
	assert(g.challenge(true))
	for i in 600:
		g.tick(0.05)
		if !s.hunting:
			break
	assert(!s.hunting and !s.stones and s.sovereign==f and g.wave==wave)
	w.legacy_traits=[[4,300],[2,30],[3,85],[5,700]]
	g.save()
	var restored=game.new(path)
	assert(restored.s.sovereign==f and !restored.unlock_sovereign())
	assert(g.challenge(true))
	for i in 1500:
		g.tick(0.05)
		if !s.hunting:
			break
	assert(!s.hunting and s.stones.size()==1 and s.sovereign.generation==2)
	assert(s.sovereign.hp>f.hp and s.sovereign.arcane>f.arcane)
	var stone=s.stones[0]
	assert(stone.code.ends_with("#000001") and stone.armor==roundi(f.armor*g.c.rift.inherit))
	ui.g=g
	ui.s=s
	ui.c=g.c
	ui.mold=0
	ui.go("武器锻造")
	ui.warehouse("主材")
	assert(ui.results.get_child(0).text.contains(stone.code))
	ui.results.get_child(0).pressed.emit()
	assert(ui.gem==0 and ui.page=="武器锻造")
	var ore=s.items[34]
	assert(g.craft(0,34,0)!="" and s.stones.is_empty() and s.items[34]==ore)
	var result=s.bag.back()
	assert(g.title(result).contains(stone.code) and g.resist(result,true)>1 and g.resist(result,false)>1)
	assert(!g.can_make(0,34,0))
	s.rare_until=int(Time.get_unix_time_from_system())+20
	g.c.sage.relic_rate=0
	assert(g.challenge() and g.walk==0)
	g.defeat()
	assert(!s.relics and s.map_id==20 and g.wave==wave and !s.hunting)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true

func test_behavior():
	var path="user://behavior_%d"%Time.get_ticks_usec()
	var g=preload("res://game.gd").new(path)
	var s=g.s
	s.step=6
	s.encounters=5
	g.wave=2
	g.reset()
	assert(g.style_id==g.QUICK and g.counter<1.2)
	g.walk=0
	g.delay=100
	g.counter=0
	g.tick(0.01)
	assert(g.hp<g.max_health() and g.max_health()-g.hp<g.c.damage[0])
	g.zone=1
	g.reset()
	g.enemy=floori(g.enemy_max*0.45)
	var low=g.enemy
	var clock=g.counter
	g.update_behavior(0.1)
	assert(g.cast_left>0 and g.counter==clock)
	g.update_behavior(1.5)
	assert(g.enemy>low and g.heal_budget==0)
	g.enemy=low
	g.update_behavior(1)
	assert(!g.cast_left and g.enemy==low)
	g.zone=2
	g.reset()
	assert(g.style_id==g.CHAIN)
	g.walk=0
	g.delay=100
	g.counter=0
	var previous=g.casts
	for i in 3:
		g.tick(0.21)
	assert(g.casts==previous+3 and g.burst==0 and g.counter>1.5)
	g.zone=5
	g.reset()
	g.enemy=1
	for i in 8:
		g.update_behavior(3)
	assert(g.regen_count==5 and g.enemy<=1+roundi(g.enemy_max*0.2))
	s.map_id=15
	g.zone=1
	g.wave=s.encounters
	g.reset()
	g.walk=0
	g.enemy=1
	g.hp=g.max_health()
	g.delay=100
	g.counter=0
	g.tick(0.01)
	assert(g.style_id==g.DRAIN and g.enemy>1 and g.drain_trail>0)
	g.heal_player(3)
	g.heal_player(4)
	g.tick(0.52)
	assert(g.popups.any(func(h):return h.element==-3 and h.value==7))
	assert(g.popups.any(func(h):return h.element==-4))
	s.stage=10
	for z in 7:
		g.zone=z
		s.map_id=z
		g.reset()
		for i in 3:
			g.enemy=floori(g.enemy_max*g.c.behavior.phases[i])
			g.update_behavior(0.01)
			assert(g.phase_id==i+1)
		assert(g.finisher and g.attack_period()<g.c.counter[z])
		assert(g.next_blow()>0 and !g.finisher)
		g.enemy=1
		g.update_behavior(0.01)
		assert(!g.finisher and g.enemy==1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true

func test_power_xp():
	var path="user://xp_%d"%Time.get_ticks_usec()
	var game=preload("res://game.gd")
	var g=game.new(path)
	var s=g.s
	s.step=6
	s.rank=5
	s.xp=5000
	assert(g.crit(g.current())==0 and g.xp_threshold(100)==1090000)
	s.expertise[0]=255
	s.expertise[2]=3000
	s.erase("mastery_version")
	g.current().mat=9
	g.save()
	g=game.new(path)
	s=g.s
	assert(g.mastery(0)==2 and g.mastery_progress(0)==[770,1400])
	assert(g.mastery(2)==30 and g.crit(g.current())==0)
	g.save()
	assert(game.new(path).s.expertise==s.expertise)
	g.current().skill=255
	assert(!g.tuning_options() and !g.adjust(0) and g.current().skill==255)
	var w=g.preview(0,9,0)
	assert(g.crit(w)==5 and g.slots(w)==2 and !g.level(w))
	g.change_stat(w,14,3)
	assert(g.crit(w)==8 and g.crit(g.preview(0,9,0))==5)
	s.bag.append(w)
	g.recycle(1,false)
	assert(s.imprints[0].traits==[[14,3]])
	s.imprints[0].carry=9000
	s.items[9]=1
	var start=s.expertise[0]
	assert(g.craft(6,9)!="")
	w=s.bag.back()
	assert(g.crit(w)==8 and s.expertise[0]-start==roundi(g.rating(g.preview(0,9,w.q))*0.05))
	s.bag.append(g.weapon(2,34))
	w=s.bag.back()
	var score=g.rating(w)
	var base_xp=s.expertise[2]
	s.items[15]=1
	assert(g.enhance(15,2)!="" and g.current().type==0)
	assert(s.expertise[2]-base_xp==roundi((g.rating(w)-score)*0.05))
	s.eq=2
	w.skill=255
	w.legacy_traits=[[1,300]]
	w.offers=[[13,1]]
	base_xp=s.expertise[2]
	score=g.rating(w)
	assert(g.adjust(0)!="")
	assert(s.expertise[2]-base_xp==roundi((g.rating(w)-score)*0.05))
	assert(!g.award_mastery(2,-9) and g.award_mastery(2,1)==1)
	w.legacy_traits=[[5,50000]]
	g.give(g.c.sage.id,1)
	g.c=g.c.duplicate(true)
	g.c.sage.first=0
	base_xp=s.expertise[2]
	assert(g.open_sage(2) and g.hammer()=="成功")
	assert(s.expertise[2]-base_xp==5000)
	g.pause_sage()
	g=game.new(path)
	g.c=g.c.duplicate(true)
	g.c.sage.first=0
	g.c.sage.step=0
	assert(g.open_sage(2) and g.hammer()=="成功" and g.s.expertise[2]==base_xp+5000)
	g.pause_sage()
	g.award_mastery(2,100000000)
	assert(g.mastery(2)==100 and g.s.expertise[2]==1090000 and g.award_mastery(2,100)==0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true
