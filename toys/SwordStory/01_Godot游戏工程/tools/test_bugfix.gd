extends SceneTree

const Game=preload("res://game.gd")
const Slots=preload("res://slots.gd")

func _initialize():
	var g=Game.new("user://bugfix_no_file","user://forge1",null,true)
	g.s.step=6
	g.s.encounters=5
	g.current().legacy_traits=[[2,4]]
	g.hp=20
	# Overkill must drain only the remaining 1 HP, including its fractional healing.
	for i in 2:
		g.walk=0
		g.delay=0
		g.counter=100
		g.enemy=1
		g.tick(0.01)
		assert(is_equal_approx(g.hp,20+(i+1)*0.04))
	assert(g.player_trail>0 and is_equal_approx(g.heal_queue[0],0.08))
	# Non-lethal attacks also heal by exactly their actual damage.
	g.walk=0
	g.delay=0
	g.counter=100
	g.enemy=1000
	var before=g.hp
	g.tick(0.01)
	assert(is_equal_approx(g.hp-before,(1000-g.enemy)*0.04))
	# Fractional HP survives the existing save codec and battle restore.
	g.capture_battle()
	var restored=Game.new("user://bugfix_no_file","user://forge1",Slots.unpack_state(Slots.pack_state(g.s)),true)
	assert(is_equal_approx(restored.hp,g.hp))
	# A full health bar cannot overflow, including tiny finishing hits.
	g.hp=g.max_health()-0.01
	g.delay=0
	g.enemy=1
	g.tick(0.01)
	assert(is_equal_approx(g.hp,g.max_health()))
	# Keep the world boss healing cap, without rounding its fractional result.
	g.current().legacy_traits=[[2,60],[5,100000]]
	g.s.hunting=true
	g.s.rift_foe=g.make_rift(true)
	g.s.rift_foe.hp=1000000000
	g.reset()
	g.walk=0
	g.delay=0
	g.counter=100
	g.hp=1
	var limit=g.max_health()*g.c.rift.leech_limit*g.interval(g.current())
	g.tick(0.01)
	assert(is_equal_approx(g.hp,1+limit))
	print("PASS fractional leech, consecutive kills, actual damage, save restore, health and world boss caps")
	quit()
