extends RefCounted
const Slots=preload("res://slots.gd")
const Game=preload("res://game.gd")
var ui
var bridge
var active=0
var status="请在 B 站 Toy 中登录后管理存档"
var pending
var previous=""
var saved_at=0
var announced=false
var in_tutorial=false
var last_insets=""
var save_callback
var picker
var prefix="user://smith"

func start(owner):
	ui=owner
	if OS.has_feature("web"):
		bridge=JavaScriptBridge.get_interface("Sword")
	if Engine.has_meta("smith_entry"):
		var next=Engine.get_meta("smith_entry")
		Engine.remove_meta("smith_entry")
		enter(next[0],next[1])
	elif bridge:
		bridge.boot(JSON.stringify(ui.c.toy))
	else:
		resume_native()

func resume_native():
	var marker=prefix+"-active"
	var chosen=int(FileAccess.get_file_as_string(marker)) if FileAccess.file_exists(marker) else 0
	if chosen in [1,2,3]:
		var current=Slots.read_slot(prefix+str(chosen))
		if current!=null:
			enter(chosen,current)
			return
	var damaged=false
	for i in range(1,4):
		var data=Slots.read_slot(prefix+str(i))
		if data!=null:
			enter(i,data)
			return
		damaged=damaged or Slots.exists(prefix+str(i))
	if damaged:
		status="本地存档无法读取，已停止覆盖"
		local_menu()
		return
	var old_path="user://town2" if FileAccess.file_exists("user://town2") else "user://forge1"
	if FileAccess.file_exists(old_path):
		var f=FileAccess.open(old_path,FileAccess.READ)
		if !f or f.get_length()==0:
			status="旧存档无法读取，已停止覆盖"
			local_menu()
			return
		var json=f.get_8()==123
		f.seek(0)
		var old=JSON.parse_string(f.get_as_text()) if json else f.get_var()
		if !(old is Dictionary) or old.is_empty():
			status="旧存档无法读取，已停止覆盖"
			local_menu()
			return
		enter(1,Game.new("user://town2","user://forge1",null,true).s)
	else:
		enter(1,null)

func close_local():
	if picker:
		ui.remove_child(picker)
		picker.queue_free()
		picker=null

func local_menu():
	close_local()
	picker=ColorRect.new()
	picker.color=Color("101628")
	ui.add_child(picker)
	picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var content=VBoxContainer.new()
	picker.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_MINSIZE)
	content.custom_minimum_size.x=440
	content.grow_horizontal=Control.GROW_DIRECTION_BOTH
	content.grow_vertical=Control.GROW_DIRECTION_BOTH
	content.add_theme_constant_override("separation",16)
	ui.label("本地存档管理",ui.GOLD,28,content)
	ui.label(status,ui.MINT,18,content)
	for i in range(1,4):
		var data=Slots.read_slot(prefix+str(i))
		var damaged=data==null and Slots.exists(prefix+str(i))
		var text=info(data).summary if data!=null else ("读取异常" if damaged else "空存档")
		var line=ui.row(content)
		ui.btn("存档 0%d  %s%s"%[i,text," · 当前" if i==active else ""],enter.bind(i,data),line,false,damaged or i==active)
		if data!=null and active and i!=active:
			ui.btn("删除",confirm_delete.bind(i),line)
	if active:
		ui.btn("返回游戏",close_local,content)

func confirm_delete(i,confirmed=false):
	if i==active or i not in [1,2,3] or !active:
		return
	var dialog=ConfirmationDialog.new()
	dialog.dialog_text=("确认永久删除存档 0%d？此操作无法撤销。" if confirmed else "删除本地存档 0%d？")%i
	dialog.confirmed.connect(func():
		if !confirmed:
			confirm_delete(i,true)
			return
		for suffix in [".next",".tmp",".1",".2",".3",""]:
			var path=prefix+str(i)+suffix
			if FileAccess.file_exists(path) and DirAccess.remove_absolute(path)!=OK:
				status="删除失败，请检查文件权限"
				break
		local_menu())
	picker.add_child(dialog)
	dialog.popup_centered()

func info(d):
	return {data=Slots.pack_state(d),score=d.best.score,note=str(ui.c.types[d.best.weapon.type])+" · "+str(ui.c.quality[d.best.weapon.q]),summary=ui.c.ranks[d.rank]+"  ·  战力 "+str(d.best.score),progress=ui.c.zones[int(d.map_id)%7]+" 第%d关"%d.stage}

func enter(i,d):
	if active:
		active=0
		Engine.set_meta("smith_entry",[i,d])
		ui.get_tree().reload_current_scene.call_deferred()
		return
	close_local()
	active=i
	if bridge:
		bridge.acceptEntry()
	# Explicit snapshots prevent the constructor from consulting local files.
	ui.g=Game.new("user://cloud_session","user://forge1",d if d!=null else {step=0},true)
	ui.s=ui.g.s
	in_tutorial=ui.s.step<6
	ui.g.persist=save
	ui.g.read_only=false
	if bridge:
		save_callback=JavaScriptBridge.create_callback(func(_args):save())
		bridge.setSaver(save_callback)
	save()
	ui.go("讨伐")

func save():
	if !active:
		return
	ui.g.capture_battle()
	var d=ui.s
	saved_at=Time.get_ticks_msec()
	var signature=Slots.pack_state(d).left(64)
	if signature==previous:
		return
	var snapshot=info(d)
	snapshot.note=ui.g.title(d.best.weapon)+" · "+str(ui.c.quality[d.best.weapon.q])
	if bridge:
		if bridge.save(JSON.stringify(snapshot)):
			previous=signature
	elif Slots.write_current(prefix+str(active),d):
		var marker=FileAccess.open(prefix+"-active",FileAccess.WRITE)
		if marker:
			marker.store_string(str(active))
			marker.close()
			previous=signature
			status="0%d · 未同步"%active
		else:
			status="当前档位标记保存失败"
	else:
		status="本地保存失败，请检查空间"

func switch_slots():
	save()
	if bridge:
		bridge.switchSlots()
	else:
		local_menu()

func open(tab):
	if bridge:
		bridge.open(tab)
	else:
		var dialog=AcceptDialog.new()
		dialog.dialog_text="本地版可离线游玩。福利、天榜及云同步需在 B 站 Toy 中使用。"
		ui.add_child(dialog)
		dialog.popup_centered()
		dialog.confirmed.connect(dialog.queue_free)

func tick():
	if bridge:
		var raw=bridge.insets
		if raw and raw!=last_insets:
			last_insets=raw
			ui.apply_insets(raw)
		var event=bridge.take()
		if event:
			var e=JSON.parse_string(event)
			match e.action:
				"save":
					save()
				"enter":
					var d=Slots.unpack_state(e.data) if e.data else null
					if e.data and d==null:
						bridge.badSave()
					else:
						enter(int(e.slot),d)
				"grant":
					pending=ui.s.duplicate(true)
					pending.items[ui.c.sage.id]+=int(e.amount)
					bridge.stage(JSON.stringify(info(pending)))
				"done":
					ui.g.give(ui.c.sage.id,int(e.amount))
					pending=null
					save()
				"cancel":
					pending=null
	if !active or picker or pending!=null or (bridge and bridge.busy):
		return true
	if bridge and ui.s.step>=6 and !announced and !ui.overlay:
		if in_tutorial and ui.page!="工序":
			announced=true
			bridge.welcome(true)
			return bool(bridge.busy)
		if !in_tutorial and ui.s.clears[0]>=5 and ui.page not in ["工序","成品","结算","贤者石炉"]:
			announced=true
			bridge.welcome()
	if Time.get_ticks_msec()-saved_at>30000:
		save()
	return false
