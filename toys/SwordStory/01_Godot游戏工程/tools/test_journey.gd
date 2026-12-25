extends SceneTree

const Game=preload("res://game.gd")
const Slots=preload("res://slots.gd")

func fresh(data=null):
	var game=Game.new("user://journey_test_no_file","user://forge1",data,true)
	if data==null:
		assert(game.s.step==0)
		game.s.step=6 # Isolate the combat curve for a player who skipped the tutorial.
	return game

func run_stage(game):
	var before=game.s.stage
	var remaining=game.s.encounters
	var initial=game.s.total
	for frame in 12000:
		game.tick(1.0/60)
		if game.dead>0 or game.s.stage!=before or game.s.total-initial==remaining:
			return
	assert(false,"关卡未结束")

func _initialize():
	var gates=[3,5,10,11]
	for j in 4:
		var g=fresh()
		g.s.bag[0]=g.weapon(0,int(j>=2),2 if j==1 else 0)
		if j==3:
			g.current().traits=[[5,3,0],[5,3,0]]
		for k in range(1,11):
			assert(g.s.stage==k)
			run_stage(g)
			if k==gates[j]:
				assert(g.dead>0)
				break
			assert(g.dead==0 and g.hp==100 and g.s.clears[0]==k)
	var supplies=fresh()
	supplies.s.missed_ore=supplies.c.journey.ore_every-1
	var iron=supplies.s.items[0]
	supplies.defeat()
	assert(supplies.s.items[0]>iron and supplies.s.missed_ore==0 and supplies.s.gold>=2)
	supplies.s.clears[0]=2
	supplies.s.molds[0]=0
	assert(supplies.needs_sword_mold() and supplies.enter(0,2))
	run_stage(supplies)
	assert(!supplies.needs_sword_mold() and supplies.s.molds[0]==1)
	run_stage(supplies)
	assert(supplies.s.molds[0]==1)
	var g=fresh()
	assert(g.s.step==6)
	run_stage(g)
	run_stage(g)
	assert(g.s.iron_lesson and g.s.stage==3)
	run_stage(g)
	assert(g.dead>0 and g.s.failures==1 and g.wave==5)
	g.capture_battle()
	g=fresh(Slots.unpack_state(Slots.pack_state(g.s)))
	assert(g.dead>0 and g.hp==0 and g.s.failures==1)
	for n in [2,3]:
		g.tick(g.c.revive)
		assert(g.wave==1 and g.hp==100 and g.s.stage==3)
		run_stage(g)
		assert(g.dead>0 and g.s.failures==n)
	g.tick(g.c.revive)
	assert(g.s.retry_target==[0,3] and g.s.stage==2 and g.s.repeat)
	run_stage(g)
	assert(g.s.retry_target==[0,3] and g.s.stage==2)
	assert(g.craft(0,0)!="" and g.s.bag[1].q==2 and !g.s.iron_lesson)
	g.s.eq=1
	assert(g.retry_failed() and !g.s.repeat)
	g.hp=53
	g.defeat()
	assert(g.hp==53)
	g.capture_battle()
	g=fresh(Slots.unpack_state(Slots.pack_state(g.s)))
	assert(g.hp==53 and g.wave==2)
	assert(g.enter(0))
	run_stage(g)
	run_stage(g)
	assert(g.ready_rank() and g.promote()!="")
	assert(g.craft(0,1)!="")
	g.s.eq=2
	g.current().q=0
	assert(g.enhance(0)=="")
	run_stage(g)
	assert(g.s.clears[0]==5 and g.basic_unlocked())
	assert(g.enhance(1)=="")
	for n in 2:
		assert(g.enhance(0)!="")
	assert(g.atk(g.current())==26 and g.slots(g.current())==0)
	for n in 5:
		run_stage(g)
	assert(g.s.clears[0]==10)
	var w=g.current()
	w.legacy_traits=[[14,7]]
	w.carry=9
	g.s.eq=0
	var molds=g.s.molds[0]
	assert(g.recycle(2,false)!="" and g.s.molds[0]==molds+1 and !g.s.imprints)
	g.s.rank=4
	g.s.bag.append(w)
	assert(g.recycle(2,false)!="" and g.s.imprints[0].carry==13)
	assert(g.s.imprints[0].traits==[[14,7],[5,6]])
	print("PASS grassland gates, three losses, retry, HP, saves, forging, dismantling")
	quit()
