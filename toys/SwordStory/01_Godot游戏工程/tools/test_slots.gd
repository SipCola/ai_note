extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var slots=preload("res://slots.gd")
	var game=preload("res://game.gd").new("user://unused_slot_test","user://forge1",null,true)
	var path="user://slot_test_"+str(Time.get_ticks_usec())
	for i in 6:
		game.s.gold=i
		assert(slots.write_slot(path,game.s))
	assert(slots.read_slot(path).gold==5)
	assert(slots.read_slot(path+".3").gold==2)
	var broken=FileAccess.open(path,FileAccess.WRITE)
	broken.store_string("broken")
	broken.close()
	assert(slots.read_slot(path).gold==4)
	for suffix in ["",".1",".2",".3"]:
		DirAccess.remove_absolute(path+suffix)
	print("slot OK, bytes ",slots.pack_state(game.s).length())
	var ui=preload("res://main.tscn").instantiate()
	Engine.set_meta("slot_test_prefix",path+"_")
	root.add_child(ui)
	await process_frame
	assert(!ui.account.picker and ui.g and ui.account.active==1)
	assert(ui.s.step==0 and ui.overlay and ui.overlay.target==ui.buttons["锻造屋"])
	ui.buttons["跳过"].pressed.emit()
	assert(ui.s.step==6 and !ui.overlay and !ui.buttons.has("成长目标"))
	ui.go("世界")
	await process_frame
	assert(ui.buttons.has("     天榜"))
	ui.buttons["设置"].pressed.emit()
	ui.buttons["存档管理"].pressed.emit()
	assert(ui.account.picker!=null)
	ui.account.close_local()
	ui.queue_free()
	await process_frame
	game.s.gold=246
	game.s.step=6
	game.s.clears[0]=8
	game.s.stage=9
	game.s.rank=1
	game.s.combat={"hp":43}
	assert(slots.write_slot(path+"_2",game.s))
	var marker=FileAccess.open(path+"_-active",FileAccess.WRITE)
	marker.store_string("2")
	marker.close()
	ui=preload("res://main.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	assert(!ui.account.picker and ui.account.active==2 and ui.s.gold==246 and ui.g.hp==43)
	assert(ui.s.stage==9 and !ui.overlay)
	check_enhancement(ui)
	ui.account.switch_slots()
	ui.account.confirm_delete(1)
	var dialog=ui.account.picker.get_child(-1)
	assert(dialog is ConfirmationDialog)
	dialog.confirmed.emit()
	assert(!slots.exists(path+"_1") and slots.exists(path+"_2"))
	ui.queue_free()
	await process_frame
	Engine.remove_meta("slot_test_prefix")
	for suffix in ["1","1.1","1.2","1.3","2","2.1","2.2","2.3","-active"]:
		if FileAccess.file_exists(path+"_"+suffix):
			DirAccess.remove_absolute(path+"_"+suffix)
	print("slot menu OK")
	quit()

func check_enhancement(ui):
	var g=ui.g
	var s=g.s
	g.paused=true
	s.speed=2
	s.bag.append(g.weapon(2,1))
	s.bag.append(g.weapon(0,1))
	s.eq=1
	ui.go("锻造屋")
	assert(!ui.buttons["武器强化"].disabled)
	ui.buttons["武器强化"].pressed.emit()
	assert(ui.enhance_target==1 and !ui.buttons["敲击"].disabled)
	var before=g.atk(g.current())
	var stock=s.items[0]
	ui.buttons["敲击"].pressed.emit()
	assert(g.atk(g.current())==before+g.c.journey.power and s.items[0]==stock-1)
	ui.buttons["确认"].pressed.emit()
	ui.buttons["敲击"].pressed.emit()
	ui.buttons["确认"].pressed.emit()
	assert(!ui.buttons.has("敲击") and g.slots(g.current())==0)
	ui.buttons["更换强化武器"].pressed.emit()
	assert(ui.buttons["物品1"].disabled and !ui.buttons["物品2"].disabled)
	ui.buttons["物品2"].pressed.emit()
	ui.buttons["选为强化目标"].pressed.emit()
	assert(ui.enhance_target==2 and s.eq==1 and ui.buttons.has("前往素材商店"))
	assert(g.enhance(0,2)=="" and g.slots(s.bag[2])==2)
	g.give(0,1)
	ui.navigate("背包")
	ui.buttons["物品2"].pressed.emit()
	ui.buttons["强化"].pressed.emit()
	assert(ui.enhance_target==2 and !ui.buttons["敲击"].disabled)
	ui.buttons["敲击"].pressed.emit()
	assert(g.atk(s.bag[2])==23 and s.eq==1 and s.items[0]==0)
	s.rank=2
	ui.go("武器强化")
	assert(ui.buttons.has("选择强化素材") and !ui.buttons.has("敲击"))
	ui.buttons["选择强化素材"].pressed.emit()
	ui.buttons["物品1"].pressed.emit()
	ui.buttons["选用强化素材"].pressed.emit()
	assert(!ui.buttons["敲击"].disabled)
	ui.buttons["敲击"].pressed.emit()
	assert(g.slots(s.bag[2])==0 and s.items[1]==0)
	# Keep the workshop open during the exact kill that unlocks enhancement.
	s.rank=1
	s.clears[0]=4
	assert(g.enter(0))
	g.wave=s.encounters
	g.reset()
	g.walk=0
	g.enemy=1
	g.delay=0
	ui.go("锻造屋")
	assert(ui.buttons["武器强化"].disabled)
	ui._process(0.01)
	assert(s.clears[0]==5 and !ui.buttons["武器强化"].disabled)
	print("PASS stage 9 enhancement, backpack, target selection, limits, material choice and live unlock")
