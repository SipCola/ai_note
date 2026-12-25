extends Control

const GOLD=Color("ffca68")
const MINT=Color("70efc2")
const SOFT=Color("aec3e6")
const COLORS=[Color("d8d8d8"),Color("b768ff"),Color("ffd700"),Color("ff667d")]
const NAV=["讨伐","世界","锻造屋","背包","素材商店"]
var g=preload("res://game.gd").new(Engine.get_meta("test_save")) if Engine.has_meta("test_save") else null
var c=preload("res://data/catalog.tres").get_meta("game")
var s=g.s if g else null
var account
var page="讨伐"
var root
var body
var live=[]
var trait_badge
var selected=0
var mold=0
var main_mat=0
var gem=-1
var stone=-1
var choice=-1
var enhance_target=-1
var category=0
var filter=6
var order=0
var offset=0
var product=0
var amount=1
var message=""
var back=""
var op=""
var timer=0.0
var duration=0.0
var strokes=0
var sound_index=-1
var orientation=0
var elapsed=0.0
var refresh=0.0

var ui_sound=AudioStreamPlayer.new()
const UI_SOUNDS={"tap":preload("res://audio/tap.mp3"),"open":preload("res://audio/open.mp3"),"close":preload("res://audio/close.mp3"),"trade":preload("res://audio/trade.mp3")}
var feedback="tap"

func click(action,caption):
	var previous=mode
	var had_menu=menu!=null
	feedback="tap"
	action.call()
	if feedback!="trade":
		if caption in ["关闭","取消","返回委托"] or (had_menu and !menu) or (previous and !mode):
			feedback="close"
		elif (mode and mode!=previous) or (!had_menu and menu):
			feedback="open"
	if DisplayServer.get_name()!="headless":
		ui_sound.stream=UI_SOUNDS[feedback]
		ui_sound.play()

var music=AudioStreamPlayer.new()
var swing=AudioStreamPlayer.new()
var strike=AudioStreamPlayer.new()
var COMBAT=preload("res://audio/combat.mp3")
var FORGE=preload("res://audio/forge.mp3")

func _ready():
	for player in [music,swing,strike,ui_sound]:
		add_child(player)
		player.volume_db=-14 if player==music else -10
	COMBAT.loop=true
	FORGE.loop=true
	swing.stream=preload("res://audio/slash.mp3")
	strike.stream=preload("res://audio/claw.mp3")
	theme=Theme.new()
	theme.default_font=preload("res://game.ttf")
	theme.default_font_size=20
	get_window().size_changed.connect(layout)
	layout()
	if Engine.has_meta("test_save"):
		go(page)
	else:
		account=preload("res://integration.gd").new()
		account.start(self)

var insets=[0.0,0.0,0.0,0.0]

func apply_insets(raw):
	var values=JSON.parse_string(raw)
	if values is Array and values.size()==4 and insets!=values:
		insets=values
		layout()

func layout():
	var v=DisplayServer.window_get_size()
	var previous=portrait
	portrait=v.y>v.x if orientation==0 else orientation==1
	if root and previous!=portrait:
		go.call_deferred(page)
	# Insets arrive as fractions of the CSS viewport, independent of device pixel ratio.
	var base=Vector2(540,850) if portrait else Vector2(960,720)
	var extent=Vector2(v)
	if extent.x<=0 or extent.y<=0:
		return
	var available=extent*Vector2(1-insets[0]-insets[2],1-insets[1]-insets[3])
	var scale_factor=maxf(0.01,minf(available.x/base.x,available.y/base.y))
	var logical=(extent/scale_factor).ceil()
	get_window().content_scale_size=Vector2i(logical)
	offset_left=logical.x*insets[0]
	offset_top=logical.y*insets[1]
	offset_right=-logical.x*insets[2]
	offset_bottom=-logical.y*insets[3]
	clip_contents=true

func style(bg,border):
	var p=StyleBoxFlat.new()
	p.bg_color=bg
	p.border_color=border
	p.set_border_width_all(1)
	p.border_width_bottom=2
	p.set_corner_radius_all(7)
	p.content_margin_left=8
	p.content_margin_right=8
	return p

func row(parent=null):
	var h=HBoxContainer.new()
	h.add_theme_constant_override("separation",8)
	(body if parent==null else parent).add_child(h)
	return h

func label(value,color=SOFT,sz=21,parent=null):
	var l=Label.new()
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal=SIZE_EXPAND_FILL
	l.add_theme_color_override("font_color",color)
	l.add_theme_font_size_override("font_size",sz)
	(body if parent==null else parent).add_child(l)
	if value is Callable:
		live.append([l,value])
		l.text=value.call()
	else:
		l.text=value
	return l

func btn(txt,action,parent=null,active=false,off=false):
	var b=Button.new()
	buttons[txt]=b
	b.text=txt
	b.custom_minimum_size.y=48
	b.size_flags_horizontal=SIZE_EXPAND_FILL
	b.disabled=off
	b.add_theme_stylebox_override("normal",style(Color("ffbd60") if active else Color("273756"),Color("bd6d39") if active else Color("405479")))
	b.add_theme_color_override("font_color",Color("321e27") if active else Color("f2f5ff"))
	b.add_theme_stylebox_override("hover",style(Color("436086"),MINT))
	b.add_theme_stylebox_override("disabled",style(Color("19223b"),Color("212e48")))
	b.pressed.connect(click.bind(action,txt))
	(body if parent==null else parent).add_child(b)
	return b

func scene(kind,height=220):
	var a=preload("res://abyss.gd").new() if kind=="星渊" or (kind=="讨伐" and s.hunting) else preload("res://stage.gd").new()
	a.ui=self
	a.kind=kind
	a.custom_minimum_size.y=height
	a.clip_contents=true
	body.add_child(a)

func link_button(txt,action,parent,active=false):
	var b=btn(txt,action,parent)
	var skin=StyleBoxFlat.new()
	skin.bg_color=Color("202942") if active else Color.TRANSPARENT
	skin.border_color=GOLD if active else Color("34415b")
	skin.border_width_bottom=3 if active else 1
	b.add_theme_stylebox_override("normal",skin)
	b.add_theme_color_override("font_color",GOLD if active else SOFT)
	return b

func go(to):
	if s.hunting:
		to="讨伐"
	dismiss_item()
	inventory_kind=""
	close_overlay()
	buttons.clear()
	if g.ritual:
		to="贤者石炉"
	if to!="属性调整":
		stone=-1
	if to=="武器强化" and s.step in [4,5]:
		enhance_target=s.bag.size()-1
		choice=0 if s.step==5 else -1
	elif to=="武器强化" and (enhance_target<0 or enhance_target>=s.bag.size()):
		enhance_target=s.eq
	elif to not in ["武器强化","工序","结算","贤者石炉"]:
		enhance_target=-1
	page="炉印" if to=="黑市" and g.meet_smith() else to
	live.clear()
	trait_badge=null
	if root:
		remove_child(root)
		root.queue_free()
	root=VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(PRESET_FULL_RECT,PRESET_MODE_MINSIZE,14)
	root.add_theme_constant_override("separation",10)
	var cinema=page in ["工序","成品","结算","贤者石炉"]
	if not cinema and page!="世界":
		if page in ["锻造屋","星火镇"]:
			var head=row(root)
			if page=="星火镇":
				link_button("‹ 世界",go.bind("世界"),head).size_flags_horizontal=SIZE_SHRINK_BEGIN
			label(page,GOLD,26,head).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
			label(func():return "金币 %.2f"%(s.gold+s.fraction/4.0),GOLD,19,head).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		elif page=="讨伐":
			label(("终焉星渊" if s.rift_foe.world else "星海裂隙") if s.hunting else c.difficulties[g.depth()]+"   ·   "+c.zones[g.zone],GOLD,24,root)
		else:
			label(func():return "金币 %.2f"%(s.gold+s.fraction/4.0),GOLD,19,root).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var scroll=ScrollContainer.new()
	scroll.size_flags_vertical=SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	content_scroll=scroll
	body=VBoxContainer.new()
	body.add_theme_constant_override("separation",10)
	body.size_flags_horizontal=SIZE_EXPAND_FILL
	body.size_flags_vertical=SIZE_EXPAND_FILL
	scroll.add_child(body)
	if page=="贤者石炉":
		sage_screen()
		return
	if cinema:
		body.alignment=BoxContainer.ALIGNMENT_CENTER
		result()
		return
	var nav=row(root)
	nav.visible=!s.hunting
	for n in NAV:
		var workshop_page=page in ["武器锻造","素材合成","武器强化","属性调整"]
		link_button(n,navigate.bind(n),nav,page==n or (n=="锻造屋" and workshop_page))
	match page:
		"讨伐": battle()
		"锻造屋": workshop()
		"武器锻造": forge()
		"背包": bag()
		"素材商店": shop()
		"素材合成","武器强化","属性调整": cultivate()
		"世界": world()
		"世界首领": boss_preview()
		"星火镇":
			var square=preload("res://town.gd").new()
			square.ui=self
			square.size_flags_vertical=SIZE_EXPAND_FILL
			square.custom_minimum_size.y=330
			body.add_child(square)
		"图书馆": library()
		"黑市","炉印": market()
		"图鉴":
			link_button("< 返回星火镇",go.bind("星火镇"),body)
			for i in c.zones.size():
				label("%s   ·   %s    %s属性 · 弱%s"%[c.zones[i],c.monsters[i],c.effects[8+c.element[i]],c.effects[8+c.weak[i]]],GOLD,25)
				for d in g.drops(i):
					label(func():return "%s    %d%%    ×%d～%d"%[g.known_name(d[0]),d[1],d[2],d[3]])
			label(func():return "素材图鉴    %d / %d"%[s.discovered.size(),c.items.size()],GOLD,25)
			for i in c.items.size():
				label(func():return "%02d     %s"%[i+1,g.known_name(i)])
			label("武器图鉴",GOLD,25)
			for i in c.active_types:
				label("%s   %.2f 秒   ×%.2f"%[c.types[i],c.interval[i],c.power[i]],MINT)
			btn("返回星火镇",go.bind("星火镇"))

	teach()

func market():
	link_button("< 返回星火镇",go.bind("星火镇"),body)
	scene("黑市",180)
	if page=="炉印":
		label("黑市奇遇 · 失传的炉印",GOLD,29)
		label("摊主把一枚烧黑的印章压进湿砂。\n铁水流过剑槽，冷却后竟留下两副一模一样的模具。")
		label("「认得出这道火纹，才有资格学我的手艺。\n留下学费，炉印归你。记住，砂能留形，留不住剑上的附魔。」",MINT)
		lesson_offer()
		btn("改日再谈",go.bind("黑市"))
		return
	label("黑市  ·  神秘包裹",GOLD,28)
	label(func():return "%d%% 抽取%s的掉落物"%[c.market.chance,c.zones[g.next_area()]]+("（最终地区）" if s.clears.slice(g.depth()*7,g.depth()*7+7).min()==10 else "（首个未通关地区）"))
	var alt=c.market.fallback
	label("其余获得 %s ×%d～%d    ·    在背包的特殊物品中开启"%[c.items[alt[0]],alt[1],alt[2]],SOFT,18)
	var h=row()
	btn("购买一份 · %d 金币"%c.market.price,purchase_parcel,h,true,s.gold<c.market.price)
	btn("查看包裹 ×%d"%s.parcels,tab.bind(3),h,false,!s.parcels)
	if s.met_smith and !s.knows_molds:
		lesson_offer()
	elif s.knows_molds:
		label("已习得白板制模 · 传说称号可用",MINT)
	else:
		label("摊主在等一位熟练的匠人    锻造经验 %d / %d"%[s.xp,c.need.back()],SOFT,18)

	if !s.sage_recipe:
		btn("贤者之石配方 · %d 金币"%c.sage.price,learn_sage,null,false,s.gold<c.sage.price)
	else:
		link_button("贤者之石配方已习得  ›  素材合成",go.bind("素材合成"),body)
	var stall=row()
	for id in c.supplies.black:
		var b=btn("%s · %d 金币"%[c.items[id],c.value[id]],black_purchase.bind(id),stall,false,s.gold<c.value[id])
		b.tooltip_text=g.aid_text(id)

func learn_sage():
	if g.learn_sage():
		finish("购买","已习得贤者之石配方 · 可在素材合成中制作","黑市")

func synthesize():
	if g.synthesize():
		finish("合成","贤者之石 ×1","素材合成",1.2,2)

func black_purchase(id):
	if g.black_buy(id):
		finish("购买",c.items[id]+" ×1","黑市")

func library():
	link_button("‹ 返回星火镇",go.bind("星火镇"),body)
	label("图 书 馆",GOLD,30)
	var relics=panel(body)
	label("遗物 · 仅对新开炉次生效",GOLD,20,relics)
	var switches=row(relics)
	for i in c.sage.relics.size():
		var desc=["首锤风险 −%d%%"%c.sage.shield,"风险增长 −%d%%"%roundi(100*(1-c.sage.slow))][i]
		var state="已激活" if i==s.active_relic else "激活" if i in s.relics else "未获得"
		btn("%s · %s\n%s"%[c.sage.relics[i],state,desc],relic_switch.bind(i),switches,i==s.active_relic,i not in s.relics).add_theme_font_size_override("font_size",16)
	label("隙光兽有 %d%% 概率掉落永久遗物，优先获得未收藏的遗物。"%c.sage.relic_rate,SOFT,16,relics)
	var shelf=panel(body)
	label("武器锻造专精",GOLD,23,shelf)
	for t in c.active_types:
		label(mastery_text(t)+"    传说神器率 %.2f%%"%(100*g.artifact_chance(t)),MINT,19,shelf)
	label("锻造不计模具继承。强化、微调按净增战力结算，转化率 %d%%。\n专精上限 %d 级 · 每级提升 %d%% 强化与微调正收益 · 石炉每轮最多 %d 经验。"%[roundi(c.mastery.share*100),c.mastery.cap,roundi(c.mastery.rate*100),c.mastery.sage_cap],SOFT,17,shelf)
	label("微调材料 · 磨刀石降低损失，煤炭重抽方案",GOLD,21)
	for i in 4:
		var source=["商店轮换","商店轮换","黑市专售","晶石山麓 / 烬羽火山 · 第 10 关首领 8%"][i]
		label("%s  /  %s    ·    %s"%[c.items[c.supplies.stones[i]],c.items[c.supplies.coal[i]],source],SOFT,17)
	label("神器 · 传说锻造师每级对应专精增加 %.2f 个百分点\n基础攻击 +50%%   微调正收益 ×3   负面承担 25%%"%(100*c.artifact.per_level),COLORS[3],19)

func relic_switch(i):
	if g.activate_relic(i):
		go("图书馆")

func boss_preview():
	var f=s.sovereign
	label("世界首领   /   "+f.name,GOLD,28)
	scene("星渊",260)
	label("锁定于 "+f.source+"   战力 "+g.amount_text(f.score),MINT,18)
	label(foe_stats(f),GOLD,18)
	label("生命 "+g.amount_text(f.hp)+"    双重打击 · 低血量加速   每秒吸血上限 %d%% 生命"%(100*c.rift.leech_limit),SOFT,18)
	label("必得女娲之石  ·  继承首领 %d%% 双防   下代首领将在击败时锁定"%(100*c.rift.inherit),MINT,18)
	var h=row()
	btn("返回世界",go.bind("世界"),h)
	btn("踏入星渊",challenge.bind(true),h,true,g.dead>0)

func foe_stats(f):
	return "物攻 %s    魔攻 %s    物防 %s    魔防 %s"%[g.amount_text(f.physical),g.amount_text(f.arcane),g.amount_text(f.armor),g.amount_text(f.ward)]

func challenge(world_boss=false):
	if g.challenge(world_boss):
		go("讨伐")

func lesson_offer():
	label("传说技艺 · 一把武器换取两个同类白板模具",GOLD)
	btn("习得白板制模 · %d 金币"%c.market.lesson,learn_molds,null,true,s.gold<c.market.lesson)

func learn_molds():
	finish("交易",g.learn_molds(),"黑市")

func purchase_parcel():
	finish("购买",g.buy_parcel(),"黑市")

func unpack():
	finish("开包",g.open_parcel(),"背包")

func rotate_view(value):
	orientation=value
	layout()
	go(page)

func navigate(n):
	if n=="背包":
		selected=s.eq
		category=0
	go(n)

var map_note
var inspected=-1

func draw_social(b,gift):
	var pixels=["  rr rr  ","  rryrr  ","yyyyyyyyy","rrrryrrrr"," rrryrrr "," rrryrrr "," yyyy y  "] if gift else ["  yyyyy  ","yyyyyyyyy","y yyyyy y"," yyyyyyy ","   yyy   ","    y    ","  yyyyy  "]
	var origin=Vector2(b.size.x/2-49,12)
	for y in pixels.size():
		for x in pixels[y].length():
			var ch=pixels[y][x]
			if ch!=" ":
				b.draw_rect(Rect2(origin+Vector2(x,y)*3,Vector2(3,3)),GOLD if ch=="y" else Color("ed5663"))
	if gift and account.bridge and account.bridge.dot:
		b.draw_circle(Vector2(b.size.x-10,9),5,Color("ff5365"))

func world():
	inspected=-1
	var bar=row()
	var avatar=btn("    %s Lv.%d"%[c.ranks[s.rank],g.smith_progress()[0]],warehouse.bind("锻造师档案"),bar)
	avatar.custom_minimum_size=Vector2(160,54)
	avatar.size_flags_horizontal=SIZE_SHRINK_BEGIN
	avatar.alignment=HORIZONTAL_ALIGNMENT_RIGHT
	avatar.tooltip_text="查看锻造师档案"
	buttons["头像"]=avatar
	var face=preload("res://stage.gd").new()
	face.ui=self
	face.kind="头像"
	face.position=Vector2(5,1)
	face.size=Vector2(48,49)
	face.mouse_filter=MOUSE_FILTER_IGNORE
	face.clip_contents=true
	avatar.add_child(face)
	label(func():return "钥匙  %d / 7"%g.keys(g.depth()),GOLD,20 if portrait else 24,bar)
	link_button("委托",orders_page.bind(-1,-1),bar)
	var settings=link_button("设置",warehouse.bind("设置"),bar)
	settings.custom_minimum_size.x=86 if portrait else 160
	settings.size_flags_horizontal=SIZE_SHRINK_END
	if account:
		var actions=row()
		label(func():return str(account.bridge.status) if account.bridge else account.status,MINT,16,actions)
		if s.step>=6:
			var gift=link_button("     福利",account.open.bind("福利"),actions)
			gift.draw.connect(draw_social.bind(gift,true))
		var board=link_button("     天榜",account.open.bind("天榜"),actions)
		board.draw.connect(draw_social.bind(board,false))
	var levels=row()
	for d in 3:
		var locked=d>0 and g.keys(d-1)<7
		var b=link_button(c.difficulties[d]+(" · 锁" if locked else ""),difficulty.bind(d),levels,d==g.depth())
		b.disabled=locked
		b.tooltip_text="集齐上一难度七把钥匙开启" if locked else "切换难度"
	var frame=AspectRatioContainer.new()
	frame.ratio=1.5
	frame.size_flags_vertical=SIZE_FILL if portrait else SIZE_EXPAND_FILL
	frame.custom_minimum_size.y=340 if portrait else 400
	body.add_child(frame)
	var atlas=preload("res://world.gd").new()
	atlas.ui=self
	frame.add_child(atlas)
	map_note=label(world_status,MINT,18)
	if portrait:
		scene("讨伐",123)
		var summary=panel(body)
		label(func():return g.title(g.current()),COLORS[g.current().q],22,summary)
		label(func():return "生命 %s / %s    金币 %d    讨伐 %d"%[g.amount_text(g.hp),g.amount_text(g.max_health()),s.gold,s.total],SOFT,19,summary)
		label("点击左上角头像查看档案与晋升",SOFT,17,summary)

func difficulty(d):
	if d!=g.depth() and g.enter(d*7):
		inspected=-1
		go("世界")

func world_status():
	if g.rare_seconds():
		return "隙光兽现身 · 剩余 %d 秒 · %d%% 掉落永久遗物"%[g.rare_seconds(),c.sage.relic_rate]
	if s.hunting:
		return "正在挑战隙光兽"
	if inspected>=0 and !g.unlocked(g.depth()*7+inspected):
		return c.zones[inspected]+" · 通关上一地图第 10 关解锁"
	return "钥匙集齐后可进阶  ·  "+c.zones[g.zone]+"  第 %d 关"%s.stage if g.depth()<2 else "噩梦  ·  "+c.zones[g.zone]

func world_target(i):
	if !g.unlocked(g.depth()*7+i):
		inspected=i
		map_note.text=world_status()
		return
	if s.step==6:
		target(i)

func target(i):
	if s.hunting:
		go("讨伐")
		return
	if g.zone!=i and !g.enter(g.depth()*7+i):
		return
	g.paused=false
	go("讨伐")

func select_stage(k):
	if g.enter(s.map_id,k):
		go("讨伐")

func retreat():
	g.end_rift(false,true)
	go("世界")

var retry_button
var loss_label

func retry_stage():
	if g.retry_failed():
		go("讨伐")

func update_journey():
	if page!="讨伐" or s.hunting or !is_instance_valid(retry_button):
		return
	retry_button.visible=!s.retry_target.is_empty()
	retry_button.disabled=g.dead>0
	if retry_button.visible:
		retry_button.text="重试第 %d 关"%s.retry_target[1]
	var d=s.last_loss
	loss_label.visible=!d.is_empty()
	if d:
		var state="已退回挂机" if s.retry_target else "连败 %d/%d"%[s.failures,c.journey.fallback]
		if !d.area and d.stage==1:
			state="首关重试中"
		loss_label.text="%s · 第%d关第%d只 %s 余%d血"%[state,d.stage,d.wave,d.foe,d.remaining]

func supplies_text():
	var mat=c.ores[s.map_id]
	return "金币 %d    %s ×%d    剑模具 ×%d"%[s.gold,c.items[mat],s.items[mat],s.molds[0]]

func smith_text():
	var xp="经验已满" if s.rank+1>=c.ranks.size() else "锻造经验 %d / %d"%[s.xp,c.need[s.rank+1]]
	return "%s锻造师    %s"%[c.ranks[s.rank],xp]

func battle():
	if s.hunting:
		var f=s.rift_foe
		var bar=row()
		btn("撤离",retreat,bar)
		label(f.name,GOLD,22,bar).size_flags_stretch_ratio=3
		btn("继续" if g.paused else "暂停",pause,bar)
		scene("讨伐",240 if portrait else 335)
		label(func():return "敌方生命  %s / %s    每 %.2f 秒物魔双击"%[g.amount_text(g.enemy),g.amount_text(g.enemy_max),g.rift_interval()],GOLD,19)
		label(foe_stats(f),SOFT,18)
		label(func():return "生命 %s / %s    吸血 %s%%    自愈 %s / 秒"%[g.amount_text(g.hp),g.amount_text(g.max_health()),g.amount_text(minf(c.combat.leech,g.effect(g.current(),2))),g.amount_text(g.effect(g.current(),3))],MINT,19)
		label("星渊压制 · 每秒吸血上限 %d%% 生命"%(100*c.rift.leech_limit) if f.world else "裂隙狩猎 · %d%% 掉落永久遗物"%c.sage.relic_rate,SOFT,17)
		return
	var h=row()
	btn("选关",warehouse.bind("关卡"),h,false,s.step<6 or s.hunting)
	label(func():return "第 %d 关   %d / %d   %s"%[s.stage,g.wave,s.encounters,g.foe()],GOLD,19,h).size_flags_stretch_ratio=3
	trait_badge=label(g.trait_text(),MINT,17,h)
	update_trait()
	btn("继续" if g.paused else "暂停",pause,h,false,s.step<6)
	retry_button=btn("重试",retry_stage,null,true)
	loss_label=label("",Color("ffac86"),17)
	update_journey()
	scene("讨伐",318 if portrait else 238)
	label(func():return "敌方 %d/%d    物防 ×%.1f    魔防 ×%.1f    %s属 · 弱%s"%[g.enemy,g.enemy_max,g.armor(),g.ward(),c.effects[8+c.element[g.zone]],c.effects[8+c.weak[g.zone]]],Color("ffab90"),18)
	var info=body if portrait else row()
	var stats=panel(info)
	label(func():return "生命 %s / %s    战力 %d    "%[g.amount_text(g.hp),g.amount_text(g.max_health()),g.rating(g.current())]+("复生！" if g.revive_flash>0 else "复活 %.1f 秒"%g.dead if g.dead>0 else "教学中" if s.step<6 else "已暂停" if g.paused else "本关挂机" if s.repeat or s.stage==10 else "自动推进"),MINT,20,stats)
	var w=g.current()
	label(g.title(w),COLORS[w.q],21,stats)
	label(func():return "物攻 %s    魔攻 %s    熟练度 %d/%d"%[g.amount_text(g.atk(w)),g.amount_text(g.magic(w)),w.skill,c.skill_cap],COLORS[w.q],18,stats)
	var supplies=panel(info)
	label(supplies_text,GOLD,20,supplies)
	label(smith_text,SOFT,18,supplies)
	label("击杀不回血 · 通关回满 · 连败 %d 次退回挂机"%c.journey.fallback,Color("a1b7d5"),16,supplies)
	for i in (3 if portrait else 2):
		label(func():return g.history[i] if g.history.size()>i else ("击败敌人可获得战利品" if i==0 else ""),GOLD if i==0 else Color("a1b7d5"),19 if !i else 16)

func update_trait():
	if trait_badge:
		trait_badge.text=g.trait_text()
		var color=[SOFT,GOLD,Color("ff9977"),Color("ffd379"),Color("92ccff"),MINT,Color("ff7999"),MINT][g.style_id]
		trait_badge.add_theme_color_override("font_color",Color("ff665c") if g.phase_id>=2 else GOLD if g.boss() else color)

func pause():
	g.paused=!g.paused
	go(page)

func rank_info():
	var i=s.rank+1
	var progress=g.smith_progress()
	var xp="满级" if s.rank==c.ranks.size()-1 else ("经验已满" if !progress[2] else "经验 %d / %d"%[progress[1],progress[2]])
	label("%s锻造师   Lv.%d   %s"%[c.ranks[s.rank],progress[0],xp],GOLD,22)
	if i==c.ranks.size()-1:
		label("累计经验 %d / %d · 达标自动晋升传说"%[s.xp,c.need.back()])
		return
	if i<6:
		var task="  %s %d/%d"%[["","","强化","合成","解体","调整"][i],g.promotion_count(i),c.tasks[i]] if i>1 else ""
		label("下一阶段 · %s    累计经验 %d/%d"%[c.unlock[i],s.xp,c.need[i]]+task)
		btn("申请"+c.ranks[i],promote,null,g.ready_rank(),!g.ready_rank())

func promote():
	finish("晋升",g.promote(),"锻造屋")

func workshop():
	var layout_box=VBoxContainer.new() if portrait else HBoxContainer.new()
	layout_box.size_flags_vertical=SIZE_EXPAND_FILL
	layout_box.add_theme_constant_override("separation",14)
	body.add_child(layout_box)
	var left=VBoxContainer.new()
	left.size_flags_horizontal=SIZE_EXPAND_FILL
	left.size_flags_vertical=SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio=2.1
	left.add_theme_constant_override("separation",10)
	layout_box.add_child(left)
	var art=preload("res://stage.gd").new()
	art.kind="工坊"
	art.ui=self
	art.custom_minimum_size.y=185 if portrait else 260
	art.size_flags_vertical=SIZE_EXPAND_FILL
	art.clip_contents=true
	left.add_child(art)
	var info=panel(left)
	info.add_theme_constant_override("separation",7)
	var line=row(info)
	var level=g.smith_progress()[0]
	label("%s锻造师   Lv.%d"%[c.ranks[s.rank],level],GOLD,21,line).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	var next=s.rank+1
	var full=next>=c.ranks.size()
	var goal=c.need.back() if full else c.need[next]
	var xp=label("%d / %d  XP"%[s.xp,goal],MINT,17,line)
	xp.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var meter=ProgressBar.new()
	meter.show_percentage=false
	meter.max_value=goal
	meter.value=s.xp
	meter.custom_minimum_size.y=9
	var fill=StyleBoxFlat.new()
	fill.bg_color=GOLD
	fill.set_corner_radius_all(3)
	meter.add_theme_stylebox_override("fill",fill)
	info.add_child(meter)
	if !full:
		var foot=row(info)
		var req="晋升%s · %s"%[c.ranks[next],c.unlock[next]]
		if c.tasks[next]:
			req+="   %s %d/%d"%[["","","强化","合成","解体","调整"][next],g.promotion_count(next),c.tasks[next]]
		label(req,SOFT,16,foot).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		if next<c.ranks.size()-1:
			var apply=btn("申请"+c.ranks[next],promote,foot,g.ready_rank(),!g.ready_rank())
			apply.size_flags_horizontal=SIZE_SHRINK_END
			apply.custom_minimum_size=Vector2(110,38)
			apply.add_theme_font_size_override("font_size",17)
	else:
		label("已达传说    ·    可锻造神器",SOFT,17,info)
	var actions=GridContainer.new()
	actions.columns=2 if portrait else 1
	actions.size_flags_horizontal=SIZE_EXPAND_FILL
	actions.add_theme_constant_override("v_separation",9)
	actions.add_theme_constant_override("h_separation",9)
	layout_box.add_child(actions)
	work_action(actions,0,"武器锻造","选择模具与主材",go.bind("武器锻造"))
	work_action(actions,2,"武器强化","敲击附加词条",go.bind("武器强化"),1)
	work_action(actions,1,"素材合成","合成矿石与素材",go.bind("素材合成"),2)
	work_action(actions,4,"解体继承" if s.rank>=3 else "普通解体","保留攻击与词条" if s.rank>=3 else "回收白板模具 · 专家可继承",navigate.bind("背包"))
	work_action(actions,3,"属性调整","满熟练度后微调",go.bind("属性调整"),4)
	if s.xp>=c.need.back() and !s.knows_molds:
		work_action(actions,5,"失传的炉印","前往黑市交易",go.bind("黑市"))
	else:
		work_action(actions,5,"白板制模","制作两个同类模具",warehouse.bind("制模武器"),5)

func work_action(parent,id,caption,desc,action,required=0):
	var locked=s.rank<required
	var b=btn(caption,action,parent,id==0,locked)
	b.text=""
	b.custom_minimum_size.y=76
	b.size_flags_vertical=SIZE_EXPAND_FILL
	var icon=preload("res://work_icon.gd").new()
	icon.index=id
	icon.mouse_filter=MOUSE_FILTER_IGNORE
	b.add_child(icon)
	icon.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var text=VBoxContainer.new()
	b.add_child(text)
	text.mouse_filter=MOUSE_FILTER_IGNORE
	text.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	text.offset_left=64
	text.offset_right=-6
	text.alignment=BoxContainer.ALIGNMENT_CENTER
	var note="需"+c.ranks[required]+"锻造师" if locked else desc
	for data in [[caption,21],[note,15]]:
		var color=Color("321d28") if !id else Color("a5afc5") if locked else Color("fff2cf") if data[1]==21 else SOFT
		var l=label(data[0],color,data[1],text)
		l.mouse_filter=MOUSE_FILTER_IGNORE
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	if locked:
		icon.modulate=Color(0.65,0.65,0.74,0.76)

func preference(speed):
	if speed:
		s.speed=(s.speed+1)%3
	else:
		s.keep=!s.keep
	g.save()
	warehouse("设置")

func select_star(i):
	gem=i
	main_mat=c.rift.ore
	go("武器锻造")

func pick(t,m):
	mold=t
	main_mat=m
	go(page)

var overlay
var search_box
var results
var mode=""
var buttons={}
var portrait=false
var content_scroll

func panel(parent):
	var frame=PanelContainer.new()
	frame.size_flags_horizontal=SIZE_EXPAND_FILL
	var skin=style(Color("19253f"),Color("344565"))
	skin.set_content_margin_all(16)
	frame.add_theme_stylebox_override("panel",skin)
	parent.add_child(frame)
	var v=VBoxContainer.new()
	v.add_theme_constant_override("separation",12)
	frame.add_child(v)
	return v

func close_overlay():
	if is_instance_valid(overlay):
		remove_child(overlay)
		overlay.queue_free()
	overlay=null
	mode=""

func hint(key,txt):
	if not buttons.has(key):
		return
	var target=buttons[key]
	var layer=preload("res://guide.gd").new()
	layer.target=target
	overlay=layer
	add_child(layer)
	var box=PanelContainer.new()
	layer.bubble=box
	layer.add_child(box)
	var skin=style(Color("2e2432"),GOLD)
	skin.set_content_margin_all(12)
	box.add_theme_stylebox_override("panel",skin)
	var h=row(box)
	var l=label("学徒任务  %d / 6\n"%[s.step+1]+txt,Color("ffe9be"),20,h)
	l.custom_minimum_size.x=350
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	if content_scroll.is_ancestor_of(target):
		content_scroll.ensure_control_visible.call_deferred(target)

func teach():
	if s.step>=6 or overlay:
		return
	if s.step==1:
		if page!="背包" or category!=0:
			hint("背包","去背包回收刚制作的铁刃")
		elif s.eq==1:
			hint("物品0","点开起始铁刃，换下新剑")
		else:
			hint("物品1","点开新铁刃，回收模具")
	elif s.step==3 and page=="锻造屋":
		hint("申请中级","经验已达标，申请中级锻造师")
	elif s.step in [4,5] and page=="武器强化":
		if s.step==4:
			hint("选择铁矿石","为完美铁刃选用铁矿石")
		else:
			hint("敲击","敲击一次，附加力量词条")
	elif s.step in [0,2] and page=="武器锻造":
		if main_mat!=0:
			hint("主材","打开仓库，选择铁矿石")
		else:
			hint("开始锻造","敲下第一锤，制作铁刃" if s.step==0 else "灵感来了！再做一把铁刃")
	elif page=="锻造屋":
		if s.step>=4:
			hint("武器强化","进入强化台，为完美铁刃附加力量")
		else:
			hint("武器锻造","进入锻造台，打造你的武器")
	else:
		hint("锻造屋","前往锻造屋，"+["制作第一把铁刃","","再次锻造","申请中级","选择强化素材","强化铁刃"][s.step])

func warehouse(kind):
	close_overlay()
	mode=kind
	overlay=ColorRect.new()
	overlay.color=Color("090d1bcc")
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center=CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var v=panel(center)
	v.custom_minimum_size=Vector2(440,490)
	var h=row(v)
	var title_text=kind if kind in ["关卡","历史最高战力","限时委托","锻造专精","设置","锻造师档案"] else "仓库  /  "+kind
	label(title_text,GOLD,25,h).size_flags_stretch_ratio=3
	btn("关闭",go.bind(page),h)
	if kind=="历史最高战力":
		var previous=body
		body=v
		detail(s.best.weapon)
		btn("返回档案",warehouse.bind("锻造师档案"))
		body=previous
		return
	if kind=="锻造师档案":
		if account:
			link_button("查看战力天榜",account.open.bind("天榜"),v)
		v.custom_minimum_size.y=0
		var previous=body
		body=v
		rank_info()
		v.add_child(HSeparator.new())
		detail(g.current())
		v.add_child(HSeparator.new())
		link_button("历史最高战力 %d  ·  %s  ›"%[s.best.score,g.title(s.best.weapon)],warehouse.bind("历史最高战力"),v)
		label(func():return "累计讨伐 %d    制作 %d"%[s.total,s.count[0]],SOFT,18)
		label(func():return "生命 %s / %s    金币 %d"%[g.amount_text(g.hp),g.amount_text(g.max_health()),s.gold],MINT,19)
		body=previous
		return
	if kind=="设置":
		if account:
			label(func():return str(account.bridge.status) if account.bridge else account.status,MINT,18,v)
			btn("存档管理",account.switch_slots,v)
		label("屏幕布局",SOFT,20,v)
		var options=row(v)
		for i in 3:
			btn(["自适应","竖屏","横屏"][i],rotate_view.bind(i),options,orientation==i)
		label("工坊演出",SOFT,20,v)
		btn("播放速度 · "+["完整","两倍速","跳过"][s.speed],preference.bind(true),v)
		btn("保留完美演出 · "+("开" if s.keep else "关"),preference.bind(false),v)
		return
	if kind=="关卡":
		label(("草原固定编队" if s.map_id==0 else "每关随机 3～9 只")+" · 选关后循环挂机",GOLD,18,v)
		label("第 5 关末尾必掉主材\n第 10 关首通   92% 模具   3% 包裹   5% 钥匙\n重刷 5% 钥匙   ·   "+("已获得" if s.map_id in s.tokens else "未获得"),SOFT,17,v)
		for j in 5:
			var line=row(v)
			for k in [j+1,j+6]:
				btn("第 %d 关"%k+(" · 首领" if k%5==0 else ""),select_stage.bind(k),line,k==s.stage,k>s.clears[s.map_id]+1)
		btn("自动推进",select_stage.bind(0),v,true)
		return
	if kind in ["煤炭","磨刀石"]:
		var fuel=kind=="煤炭"
		label("选中立即消耗 1 份并重抽" if fuel else "确定微调方案时消耗 1 份",GOLD,18,v)
		for id in (c.supplies.coal if fuel else c.supplies.stones):
			var b=btn("%s ×%d\n%s"%[c.items[id],s.items[id],g.aid_text(id)],apply_supply.bind(id,fuel),v,id==stone,!s.items[id])
			b.add_theme_font_size_override("font_size",17)
		if !fuel:
			btn("不使用磨刀石",apply_supply.bind(-1,false),v)
		return
	if kind=="锻造专精":
		label("制作、强化和微调按新增战力的 %d%% 积累专精\n每级提升 %d%% 强化和微调正收益"%[roundi(c.mastery.share*100),roundi(c.mastery.rate*100)],MINT,18,v)
		for t in c.active_types:
			label(mastery_text(t),GOLD,19,v)
		return
	if kind=="限时委托":
		order_panel(v)
		return
	inventory(v,"武器" if kind in ["强化武器","制模武器"] else kind)

var menu
var inventory_kind=""
var current_item=-1
var menu_live=0

func inventory(parent,kind):
	inventory_kind=kind
	search_box=LineEdit.new()
	search_box.placeholder_text="搜索物品"
	search_box.clear_button_enabled=true
	search_box.custom_minimum_size.y=42
	var bar=row(parent)
	bar.add_child(search_box)
	search_box.size_flags_horizontal=SIZE_EXPAND_FILL
	search_box.size_flags_stretch_ratio=3
	if kind=="武器" and s.step!=1 and mode=="":
		link_button(c.types[filter] if filter<6 else "全部类型",sort_by.bind(true),bar)
		link_button("按"+["最新","战力","品相","强化"][order],sort_by.bind(false),bar)
	var scroll=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y=250
	parent.add_child(scroll)
	results=GridContainer.new()
	results.columns=3 if mode!="" or portrait else 6
	results.size_flags_horizontal=SIZE_EXPAND_FILL
	results.add_theme_constant_override("h_separation",8)
	results.add_theme_constant_override("v_separation",8)
	scroll.add_child(results)
	search_box.text_changed.connect(fill_stock)
	fill_stock("")

func item_name(i):
	match inventory_kind:
		"武器": return g.named_weapon(s.bag[i])
		"模具": return g.mold_name(i)
	return c.items[i]

func item_icon(parent,i,color):
	var icon=preload("res://item_icon.gd").new()
	icon.kind=inventory_kind
	icon.index=s.bag[i].type if inventory_kind=="武器" else i
	if inventory_kind=="模具":
		icon.index=g.mold_type(i)
		icon.inscribed=g.imprint_at(i)!=null
	icon.prismatic=inventory_kind=="武器" and s.bag[i].has("star")
	icon.material_id=s.bag[i].mat if inventory_kind=="武器" else -1
	icon.steel=inventory_kind=="武器" and icon.index==0 and s.bag[i].mat==1
	icon.tint=color
	icon.custom_minimum_size.y=50
	icon.mouse_filter=MOUSE_FILTER_IGNORE
	parent.add_child(icon)

func tile(i):
	var text=item_name(i)
	var color=Color("e0e9ff")
	var info=""
	var disabled=false
	match inventory_kind:
		"武器":
			var w=s.bag[i]
			color=COLORS[w.q]
			info=("装备 " if i==s.eq else "")+("锁 " if w.locked else "")+"战力 %d"%g.rating(w)
			if mode=="制模武器":
				text="#%d "%(i+1)+text
				disabled=i==s.eq or w.locked
				info="装备中" if i==s.eq else ("已锁定" if w.locked else "白板模具 ×2")
			if mode=="强化武器":
				text="#%d "%(i+1)+text
				info=("装备中 " if i==s.eq else "")+"剩 %d 锤"%g.slots(w)
				disabled=!g.can_select_target(w)
		"模具":
			var data=g.imprint_at(i)
			info="× %d"%g.mold_count(i) if !data else "攻击 +%d · %d 条"%[data.carry,data.traits.size()]
			if data:
				color=GOLD
			disabled=mode!="" and s.step<6 and i!=0
		"商店":
			info="%d 金币"%c.value[i]
			disabled=s.stock[i]<=0
		_:
			info="× %d"%s.items[i]
			if inventory_kind=="主材":
				var rank=c.materials[str(i)].rank
				if s.rank<rank:
					info=c.ranks[rank]+"开放"
				else:
					info=g.weapon_name(g.mold_type(mold),i)+" ×%d"%s.items[i]
				disabled=s.rank<rank or s.step<6 and i!=0
	if inventory_kind in ["商店","素材"] and i==c.sage.id:
		color=Color("ff546b")
	elif inventory_kind in ["商店","素材"] and !c.traits[i]:
		color=[Color("c2cfdf"),MINT,Color("bd86ff"),GOLD][maxi(c.supplies.stones.find(i),c.supplies.coal.find(i))]
	var b=btn("",open_item.bind(i),results,false,disabled)
	buttons["物品%d"%i]=b
	b.custom_minimum_size.y=120
	b.tooltip_text=g.title(s.bag[i]) if inventory_kind=="武器" else text
	var line=color if inventory_kind=="武器" else Color("405479")
	b.add_theme_stylebox_override("normal",style(Color("1c2943"),line))
	var column=VBoxContainer.new()
	b.add_child(column)
	column.set_anchors_and_offsets_preset(PRESET_FULL_RECT,PRESET_MODE_MINSIZE,4)
	column.alignment=BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter=MOUSE_FILTER_IGNORE
	item_icon(column,i,color)
	for data in [[text,color,18],[info,MINT if inventory_kind!="商店" else GOLD,16]]:
		var l=label(data[0],data[1],data[2],column)
		l.autowrap_mode=TextServer.AUTOWRAP_OFF
		l.clip_text=true
		l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		l.mouse_filter=MOUSE_FILTER_IGNORE
	if disabled:
		column.modulate.a=0.48

func fill_stock(query):
	query=query.strip_edges()
	for child in results.get_children():
		results.remove_child(child)
		child.queue_free()
	var size_by_kind={"武器":s.bag.size(),"模具":c.types.size()+s.imprints.size(),"商店":s.stock.size()}
	var container=results.get_parent().get_parent()
	var old_pager=container.get_node_or_null("Pager")
	if old_pager:
		container.remove_child(old_pager)
		old_pager.queue_free()
	var ids=[]
	for i in size_by_kind.get(inventory_kind,c.items.size()):
		if !query.is_empty() and !item_name(i).containsn(query):
			continue
		match inventory_kind:
			"武器":
				if mode=="" and filter!=6 and s.bag[i].type!=filter:
					continue
			"模具":
				if !g.mold_count(i):
					continue
			"商店":
				if s.stock[i]<0:
					continue
			"强化素材":
				if (i==c.sage.id and g.sage_block(enhance_target)!="") or !s.items[i] or (!c.traits[i] and i!=c.sage.id):
					continue
			_:
				if !s.items[i] or inventory_kind=="主材" and !g.compatible(mold,i):
					continue
		ids.append(i)
	if inventory_kind=="武器" and mode=="":
		ids.sort_custom(func(a,b):return score(a)>score(b))
		offset=clampi(offset,0,maxi(0,ceili(ids.size()/12.0)-1))
		if ids.size()>12:
			var pager=row(results.get_parent().get_parent())
			pager.name="Pager"
			btn("上一页",turn.bind(-1),pager,false,!offset)
			label("%d / %d"%[offset+1,ceili(ids.size()/12.0)],SOFT,18,pager)
			btn("下一页",turn.bind(1),pager,false,(offset+1)*12>=ids.size())
		ids=ids.slice(offset*12,offset*12+12)
	if inventory_kind in ["主材","素材"]:
		for j in s.stones.size():
			var data=s.stones[j]
			var title="女娲之石 "+data.code
			if query.is_empty() or title.containsn(query):
				var card=btn(title+"\n物防 %s  魔防 %s"%[g.amount_text(data.armor),g.amount_text(data.ward)],select_star.bind(j),results,true)
				card.add_theme_font_size_override("font_size",16)
				card.tooltip_text="选为锻造主材 · 基础攻击 "+g.amount_text(data.attack)
	for i in ids:
		tile(i)
	if results.get_child_count()==0:
		label("暂无物品",SOFT,18,results)

func dismiss_item():
	if is_instance_valid(menu):
		remove_child(menu)
		menu.queue_free()
		live.resize(menu_live)
	menu=null
	current_item=-1

func cancel_item():
	dismiss_item()
	if mode=="":
		close_overlay()
		teach()

func open_item(i,confirm=""):
	if mode=="":
		close_overlay()
	dismiss_item()
	menu_live=live.size()
	current_item=i
	menu=ColorRect.new()
	menu.color=Color("060b19dc")
	add_child(menu)
	menu.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center=CenterContainer.new()
	menu.add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var previous=body
	body=panel(center)
	body.custom_minimum_size.x=420
	item_icon(body,i,COLORS[s.bag[i].q] if inventory_kind=="武器" else Color.WHITE)
	if inventory_kind=="武器":
		if mode=="制模武器":
			var w=s.bag[i]
			detail(w)
			label("消耗这把武器，获得白板%s ×2\n所有词条、继承攻击与微调将永久消失"%g.mold_name(w.type),GOLD)
			btn("确认制模",split_item.bind(i),null,true,i==s.eq or w.locked)
		elif mode=="强化武器":
			detail(s.bag[i])
			btn("选为强化目标",select_enhance_target.bind(i),null,true,!g.can_select_target(s.bag[i]))
		else:
			selected=i
			weapon_menu(i,confirm)
	else:
		label(item_name(i),GOLD,26)
		if inventory_kind!="模具" and !c.traits[i]:
			label(g.aid_text(i),MINT,18)
		if confirm=="售清":
			var n=s.items[i]
			btn("确认出售 %d 份 · %.2f 金币"%[n,n*c.value[i]/4.0],sell_stock.bind(i,n))
		elif inventory_kind=="商店":
			buy_menu(i)
		else:
			stock_menu(i)
	link_button("取消" if confirm else "关闭",open_item.bind(i,"") if confirm else cancel_item,body)
	body=previous

func weapon_menu(i,confirm):
	var w=s.bag[i]
	detail(w)
	if confirm!="":
		if confirm=="出售":
			label("出售获得 %d 金币"%g.price(w),GOLD)
		elif s.rank<3:
			label("普通解体 · 普通%s ×1"%g.mold_name(w.type),GOLD)
			label("强化、微调和继承属性全部消失。专家解体可保留词条。",Color("ff9785"),18)
		else:
			label("解体继承 · %s ×1 · 继承攻击 +%d"%[g.mold_name(w.type),g.inheritance(w)],GOLD)
			var kept=g.inherited_traits(w)
			var names=PackedStringArray()
			for a in kept:
				names.append(g.effect_label(a[0],a[1]))
			label(("继承 "+"、".join(names) if kept else "无继承词条")+" · 不含主材固定属性",MINT,17)
		label("确认后武器将永久消失")
		btn("确认"+confirm,remove_weapon.bind(confirm),null,true)
		if s.step==1:
			hint("确认解体","确认后，剑模具会回到仓库")
		return
	var h=row()
	if w.has("ritual") and g.sage_block(i)=="":
		btn("继续贤者石炉",begin_sage.bind(i),null,true)
	if i!=s.eq:
		btn("装备",equip.bind(i),h,true)
	else:
		label("已装备",MINT,20,h)
	btn("解锁" if w.locked else "锁定",lock,h)
	if s.step==6 and !w.has("ritual") and g.can_select_target(w):
		btn("强化",select_enhance_target.bind(i),h)
	if i!=s.eq and !w.locked:
		h=row()
		if s.step==6 or (s.step==1 and i==1):
			btn("解体",open_item.bind(i,"解体"),h)
		if s.step==6:
			btn("出售 · %d 金币"%g.price(w),open_item.bind(i,"出售"),h)
	if s.step==1:
		if i==0 and s.eq==1:
			hint("装备","先换上起始铁刃")
		elif i==1 and s.eq==0:
			if w.locked:
				hint("解锁","解锁后才能回收模具")
			else:
				hint("解体","解体新铁刃，取回模具")

func stock_menu(i):
	var is_mold=inventory_kind=="模具"
	label(func():return "持有 × %d"%(g.mold_count(i) if is_mold else s.items[i]),MINT)
	if is_mold:
		var data=g.imprint_at(i)
		if data:
			label("继承攻击 +%d"%data.carry)
			if data.traits:
				var list=ScrollContainer.new()
				list.custom_minimum_size.y=mini(140,32*data.traits.size())
				body.add_child(list)
				var lines=VBoxContainer.new()
				lines.size_flags_horizontal=SIZE_EXPAND_FILL
				list.add_child(lines)
				for a in data.traits:
					var source=c.items[a[2]] if a.size()>2 else "合并 / 旧档"
					label(source+" · "+g.effect_label(a[0],a[1]),MINT,17,lines)
		else:
			label("可锻造%s · 主材决定具体款式"%c.types[g.mold_type(i)])
	else:
		if c.materials.has(str(i)):
			var t=g.mold_type(mold)
			label("搭配%s可制成%s"%[g.mold_name(t),g.weapon_name(t,i)])
			var innate=c.materials[str(i)].get("innate",[])
			if innate:
				label("主材自带 · "+g.effect_label(innate[0],innate[1])+"（不占强化次数）",GOLD,17)
				label("作为强化素材时",SOFT,16)
		if i==0:
			label("必出力量词条 · 武器主材档次越低，增量越高",MINT,18)
		else:
			for entry in c.traits[i]:
				label(g.odds_text(entry),SOFT,18)
	if mode!="":
		btn("选用"+inventory_kind,take.bind(i),null,true)
		return
	if is_mold:
		btn("用于锻造",use_in_forge.bind(i,main_mat),null,true,s.step<6 and i!=0)
		return
	if c.materials.has(str(i)):
		var spec=c.materials[str(i)]
		if s.rank>=spec.rank:
			btn("用作主材",use_in_forge.bind(mold,i),null,true,s.step<6 and i!=0)
		else:
			label(c.ranks[spec.rank]+"开放锻造")
	if s.step>=6:
		var sale=row()
		btn("卖 1 份 · %.2f 金币"%(c.value[i]/4.0),sell_stock.bind(i,1),sale)
		btn("出售全部",open_item.bind(i,"售清"),sale)
	if s.step>=6 and g.enhancement_unlocked() and (c.traits[i] or (i==c.sage.id and g.sage_block(s.eq)=="" and !g.current().has("ritual"))):
		btn("用于强化",use_in_enhance.bind(i))
	if s.rank>=2:
		for recipe in c.recipes:
			if i in recipe.slice(0,2):
				btn("前往合成",go.bind("素材合成"))
				break

func use_in_forge(t,m):
	gem=-1
	mold=t
	main_mat=m
	go("武器锻造")

func use_in_enhance(i):
	if i==c.sage.id:
		enhance_target=s.eq
	choice=i
	go("武器强化")

func take(i):
	match mode:
		"模具": pick(i,main_mat)
		"主材":
			gem=-1
			pick(mold,i)
		"强化素材": choose(i)

func forge():
	var star=s.stones[gem] if gem>=0 and gem<s.stones.size() else {}
	var h=row()
	link_button("< 返回工坊",go.bind("锻造屋"),h)
	label("武器锻造",GOLD,28,h)
	link_button("锻造专精",warehouse.bind("锻造专精"),h)
	var columns=VBoxContainer.new() if portrait else HBoxContainer.new()
	columns.add_theme_constant_override("separation",14)
	body.add_child(columns)
	var left=panel(columns)
	var art=preload("res://stage.gd").new()
	art.ui=self
	art.kind="工坊"
	art.custom_minimum_size.y=88 if portrait else 205
	art.clip_contents=true
	left.add_child(art)
	label("点击槽位从仓库选择",SOFT,18,left)
	for kind in ["模具","主材"]:
		var is_mold=kind=="模具"
		var item=g.mold_name(mold) if is_mold else c.items[main_mat]
		var count=g.mold_count(mold) if is_mold else s.items[main_mat]
		if star and !is_mold:
			item="女娲之石 "+star.code
			count=1
		var slot=btn("%s    %s ×%d    更换  >"%[kind,item,count],warehouse.bind(kind),left)
		slot.custom_minimum_size.y=62
		buttons[kind]=slot
	var right=panel(columns)
	right.alignment=BoxContainer.ALIGNMENT_CENTER
	var t=g.mold_type(mold)
	var icon=preload("res://item_icon.gd").new()
	icon.kind="武器"
	icon.index=t
	icon.prismatic=!star.is_empty()
	icon.material_id=main_mat
	icon.steel=t==0 and main_mat==1
	icon.tint=COLORS[0]
	icon.custom_minimum_size.y=50
	right.add_child(icon)
	label(g.named_weapon(g.preview(mold,main_mat,0,gem)),GOLD,26 if star else 32,right)
	if star:
		label("物防 %s   魔防 %s"%[g.amount_text(star.armor),g.amount_text(star.ward)],MINT,18,right)
	elif c.materials[str(main_mat)].has("innate"):
		var innate=c.materials[str(main_mat)].innate
		label("主材自带 · "+g.effect_label(innate[0],innate[1]),GOLD,18,right)
	label(mastery_text(t),MINT,16,right)
	label("%s    %.2f 秒 / 击    ×%.2f"%[c.types[t],c.interval[t],c.power[t]],SOFT,19,right)
	if g.imprint_at(mold):
		var preview=g.preview(mold,main_mat,0,gem)
		label("继承攻击 +%d   词条 %d 条   暴击 %s%%   火攻 %s"%[preview.carry,preview.legacy_traits.size(),g.amount_text(g.crit(preview)),g.amount_text(g.effect(preview,9))],MINT,18,right)
	right.add_child(HSeparator.new())
	if g.lesson_ready(mold,main_mat):
		label("草原灵感 · 本次必出完美铁刃",GOLD,19,right)
	for q in (4 if s.rank==5 else 3):
		if g.lesson_ready(mold,main_mat) and q!=2:
			continue
		var w=g.preview(mold,main_mat,q,gem)
		var chance=g.artifact_chance(t) if s.rank==5 else 0.0
		var odds=100 if g.lesson_ready(mold,main_mat) else (chance*100 if q==3 else c.odds[s.rank][q]*(1-chance))
		label("%s    %s%%     攻击 %s     强化 %d 次"%[c.quality[q],g.amount_text(odds),g.amount_text(g.atk(w)),g.slots(w)],COLORS[q],20,right)
	right.add_child(HSeparator.new())
	var allowed=s.step==6 or (s.step in [0,2] and mold==0 and main_mat==0)
	var ready_to_make=g.can_make(mold,main_mat,gem)
	label("消耗  1 个模具  +  1 份主材" if ready_to_make else "库存不足，请从仓库更换",MINT if ready_to_make else GOLD,18,right)
	btn("开始锻造",make,right,true,!allowed or !ready_to_make).custom_minimum_size.y=62

func make():
	var t=g.mold_type(mold)
	mastery_before=s.expertise[t]
	var msg=g.craft(mold,main_mat,gem)
	if msg=="":
		return
	gem=-1
	mold=t
	selected=s.bag.size()-1
	category=0
	filter=6
	offset=0
	finish("制作",msg,"武器锻造",1.8,3)

func detail(w):
	if w.has("star"):
		label("女娲之石 · 物防 %s    魔防 %s"%[g.amount_text(w.star.armor),g.amount_text(w.star.ward)],MINT,18)
	label(g.title(w)+("" if page=="成品" else "   战力 %d"%g.rating(w)),COLORS[w.q],24)
	label(func():return "物攻 %s   魔攻 %s   间隔 %.2f 秒   暴击 %s%%   暴伤 %s%%\n熟练度 %d/%d    剩余 %d 锤"%[g.amount_text(g.atk(w)),g.amount_text(g.magic(w)),g.interval(w),g.amount_text(g.crit(w)),g.amount_text(g.crit_damage(w)),w.skill,c.skill_cap,g.slots(w)])
	if w.has("ritual"):
		label("石炉进度已保存  ·  已成功 %d 锤"%w.ritual.hits,GOLD,17)
	if w.q==3:
		label("神器  ·  微调正收益 ×3   负面承担 25%",COLORS[3],18)
	if w.carry or w.legacy_traits:
		label("模具攻击 +%d    继承词条 %d 条"%[w.carry,w.legacy_traits.size()],GOLD,18)
	for group in [[0,1,2],[3,4,5],[7,8,9],[10,11,12],[14,15],[6]]:
		var effects=[]
		for k in group:
			var n=g.effect(w,k)
			if n:
				var text=g.effect_label(k,n)
				if w.has("innate") and w.innate[0]==k and w.innate[1]>0:
					text+="（主材）" if is_equal_approx(n,w.innate[1]) else "（含主材 %s%s）"%[g.amount_text(w.innate[1]),g.stat_unit(k)]
				effects.append(text)
		if effects:
			label("    ".join(effects),GOLD if group[0]==6 else MINT,18)

func bag():
	var h=row()
	for i in 4:
		link_button(["武器","模具","素材","特殊物品"][i],tab.bind(i),h,category==i)
	if category==3:
		if s.parcels>0:
			label("神秘包裹 ×%d"%s.parcels,GOLD,28)
			label(func():return "%d%% 抽取%s掉落"%[c.market.chance,c.zones[g.next_area()]])
			btn("开启一份",unpack,null,true)
		else:
			label("暂无特殊物品")
		btn("前往黑市",go.bind("黑市"))
		return
	inventory(body,["武器","模具","素材"][category])
	if s.step==1 and category==0:
		search_box.hide()

func score(i):
	var w=s.bag[i]
	return [i,g.rating(w),w.q,g.level(w)][order]

func sort_by(by_type):
	if by_type:
		var filters=[6]+c.active_types
		filter=filters[(filters.find(filter)+1)%filters.size()]
	else:
		order=(order+1)%4
	offset=0
	go(page)

func turn(n):
	offset+=n
	fill_stock(search_box.text)
	results.get_parent().scroll_vertical=0

func tab(i):
	category=i
	go("背包")

func equip(i):
	var old=g.rating(g.current())
	s.eq=i
	g.save()
	go("背包")
	animate_score(body,old,g.rating(g.current()))

func lock():
	s.bag[selected].locked=!s.bag[selected].locked
	g.save()
	go(page)

func split_item(i):
	var msg=g.split_weapon(i)
	selected=s.eq
	finish("制模",msg,"锻造屋",1.2,2)

func remove_weapon(action):
	var msg=g.recycle(selected,action=="出售")
	selected=s.eq
	finish(action,msg,"背包",0.8 if action=="解体" else 0,1)

func cultivate():
	btn("返回锻造屋",go.bind("锻造屋"))
	if page=="素材合成":
		if s.rank<2:
			label("高级锻造师开放合成素材",GOLD)
			return
		if s.sage_recipe:
			var box=panel(body)
			var parts=[]
			for part in c.sage.recipe:
				parts.append("%s %d/%d"%[c.items[part[0]],s.items[part[0]],part[1]])
			label("    ".join(parts),SOFT,17,box)
			btn("合成贤者之石",synthesize,box,true,!g.can_synthesize())
		for a in c.recipes:
			btn("%s + %s 合成 %s"%[c.items[a[0]],c.items[a[1]],c.items[a[2]]],mix.bind(a),null,true,!g.enough(a) or s.step<6)
		return
	if page=="属性调整":
		if g.current().has("ritual") and g.sage_block(s.eq)=="":
			btn("继续贤者石炉",begin_sage.bind(s.eq),null,true)
		detail(g.current())
		var w=g.current()
		label(mastery_text(w.type),GOLD,19)
		label("实战每 %.1f 秒 +1 · 领悟加速 · 满 %d 选一项后清零"%[c.skill_seconds,c.skill_cap],SOFT,17)
		var options=g.tuning_options(stone)
		if !options and w.skill==c.skill_cap:
			label("缺少可交换的属性，请先强化。满熟练度已保留。",GOLD,18)
		elif !options:
			label(func():return "熟练度 %d / %d   ·   满后生成三组方案"%[w.skill,c.skill_cap],MINT,20)
		else:
			var helpers=row()
			btn("磨刀石" if stone<0 else c.items[stone]+" 已选",warehouse.bind("磨刀石"),helpers,stone>=0)
			btn("煤炭 · 重抽",warehouse.bind("煤炭"),helpers)
			label("品相承担 %d%% 负面效果"%roundi(c.tuning.loss[w.q]*100)+(" · "+g.aid_text(stone) if stone>=0 else ""),SOFT,17)
			for i in options.size():
				btn(g.offer_text(options[i]),adjust.bind(i))
		return
	var w=s.bag[enhance_target]
	var sage_reason=g.sage_block(enhance_target)
	if choice==c.sage.id and sage_reason!="":
		choice=-1
	label(mastery_text(w.type),MINT,18)
	var target_name="强化目标  #%d   %s    更换  >"%[enhance_target+1,"已装备" if enhance_target==s.eq else "背包"]
	buttons["强化目标"]=btn(target_name,warehouse.bind("强化武器"))
	detail(w)
	var reason=g.enhancement_block(w)
	if reason!="" and !w.has("ritual"):
		label(reason,Color("ffb48c"),20)
		if s.bag.any(g.can_select_target):
			btn("更换强化武器",warehouse.bind("强化武器"),null,true)
		else:
			btn("前往锻造",go.bind("武器锻造"),null,true)
		return
	if s.step==4:
		btn("选择铁矿石",choose.bind(0),null,true)
		return
	if sage_reason=="" and !w.has("ritual") and choice!=c.sage.id:
		btn("选用贤者之石 ×%d · 词条翻倍"%s.items[c.sage.id],choose.bind(c.sage.id),null,true)
	if w.has("ritual") or choice==c.sage.id:
		if sage_reason!="":
			label(sage_reason,SOFT,18)
			return
		label("随机翻倍一个正数词条   ·   损毁后永久消失",COLORS[3],18)
		btn("继续贤者石炉" if w.has("ritual") else "贤者之石 · 进入强化",begin_sage.bind(enhance_target),null,true)
		if w.has("ritual"):
			if s.rank>=4 and enhance_target==s.eq:
				btn("前往微调",go.bind("属性调整"))
			return
	if choice<0 or !s.items[choice]:
		label("先选择本次敲击的素材" if choice<0 else c.items[choice]+"已用完，请更换素材",SOFT,19)
		btn("选择强化素材",warehouse.bind("强化素材"),null,true)
		return
	btn("强化素材    %s ×%d    更换  >"%[c.items[choice],s.items[choice]],warehouse.bind("强化素材"))
	if choice==c.sage.id:
		return
	if choice==0:
		label("必出 · "+g.effect_label(5,g.iron_gain(w)),MINT,19)
	elif choice>0:
		for entry in c.traits[choice]:
			label(g.odds_text(entry,w),SOFT,19)
	btn("敲击",enhance,null,true,choice<0 or !s.items[choice] or g.slots(w)<=0)

func select_enhance_target(i):
	enhance_target=i
	go("武器强化")

func choose(i):
	if s.step==4 and i==0:
		s.step=5
		g.save()
	choice=i
	go(page)

func mix(a):
	finish("合成",g.mix(a),page,1.2,2)

func sell_stock(i,n):
	if g.sell_material(i,n):
		feedback="trade"
		go("背包")

var mastery_before=0
var mastery_type=0
var before_score=0
var after_score=0

func animate_score(parent,first,last):
	var l=label("",MINT,22,parent)
	var update=func(value):l.text="战力  %d   %s"%[roundi(value),("%+d"%(last-first) if first and first!=last else "")]
	l.create_tween().tween_method(update,float(first),float(last),0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func enhance():
	mastery_type=s.bag[enhance_target].type
	mastery_before=s.expertise[mastery_type]
	before_score=g.rating(s.bag[enhance_target])
	var msg=g.enhance(choice,enhance_target)
	if msg!="":
		after_score=g.rating(s.bag[enhance_target])
		finish("强化","#%d  %s\n%s"%[enhance_target+1,g.title(s.bag[enhance_target]),msg],page,1.5,1)

func apply_supply(id,fuel):
	if fuel:
		g.reroll(id)
	else:
		stone=id
	go("属性调整")

func adjust(i):
	mastery_type=g.current().type
	mastery_before=s.expertise[mastery_type]
	before_score=g.rating(g.current())
	var change=g.adjust(i,stone)
	stone=-1
	after_score=g.rating(g.current())
	finish("调整",change,page,1.2,2)

func shop():
	var h=row()
	label(func():return "素材商店    %d 秒后补货"%(c.refresh-int(Time.get_unix_time_from_system())%int(c.refresh)),GOLD,22,h).size_flags_stretch_ratio=2
	link_button("出售武器",navigate.bind("背包"),h)
	amount=1
	inventory(body,"商店")

func buy_menu(i):
	product=i
	amount=clampi(amount,1,maxi(1,g.limit(i)))
	label("%d 金币 / 份    库存 %d    持有 %d"%[c.value[i],s.stock[i],s.items[i]])
	var h=row()
	for entry in [["－",amount-1],["1",1],["10",10],["最大",g.limit(i)],["＋",amount+1]]:
		btn(entry[0],shop_pick.bind(i,entry[1]),h)
	btn("购买 %d 份 · %d 金币"%[amount,amount*c.value[i]],buy,null,true,amount>g.limit(i))

func shop_pick(i,n):
	amount=n
	open_item(i)

func buy():
	if g.buy(product,amount):
		feedback="trade"
	amount=1
	cancel_item()

func finish(name_text,msg,dest,seconds=0.0,n=0):
	if msg=="":
		return
	if name_text in ["购买","出售","交易","交付"]:
		feedback="trade"
	op=name_text
	message=msg
	back=dest
	strokes=n
	timer=0
	sound_index=-1
	duration=seconds
	if seconds>0 and s.speed!=2:
		go("工序")
	else:
		reveal()

func reveal():
	timer=0
	sound_index=-1
	if op=="制作":
		var q=s.bag[selected].q
		duration=[1.2,2.0,3.0,3.4][q]
		if s.speed==2 and !(q>=2 and (s.keep or !s.seen)):
			timer=duration
		go("成品")
	else:
		go("结算")

func result():
	if page=="工序":
		label(op+"中",GOLD,32)
		scene("工序",340)
		return
	if page=="成品":
		var w=s.bag[selected]
		scene("成品",280)
		if timer<duration:
			label(func():return g.title(w) if timer>=duration*0.8 else "",COLORS[w.q],30)
			return
		detail(w)
		animate_score(body,g.rating(g.current()),g.rating(w))
		label(message,MINT)
		mastery_feedback(w.type)
		var h=row()
		btn("立即装备",equip.bind(selected),h,true)
		btn("放入背包",go.bind(back),h)
	else:
		label("武器损毁" if op=="损毁" else "石炉结算" if op=="石炉" else "裂隙结算" if op=="星渊" else op+"成功",COLORS[3] if op=="损毁" else GOLD,34)
		if op in ["强化","调整"]:
			animate_score(body,before_score,after_score)
			mastery_feedback(mastery_type)
		var l=label(message,MINT,26)
		create_tween().tween_property(l,"visible_ratio",1.0,0.35).from(0.0)
		btn("确认",go.bind(back),null,true)

func chime(freq):
	var a=AudioStreamPlayer.new()
	var wav=AudioStreamWAV.new()
	wav.mix_rate=22050
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	var bytes=PackedByteArray()
	bytes.resize(16000)
	for i in 8000:
		var x=i*TAU*freq/22050
		bytes.encode_s16(i*2,int((sin(x)+0.45*sin(x*2.73))*9000*exp(-i/1600.0)))
	wav.data=bytes
	a.stream=wav
	add_child(a)
	a.finished.connect(a.queue_free)
	a.play()

func _process(dt):
	if account and account.tick():
		return
	elapsed+=dt
	if page=="贤者石炉":
		sage_update()
		return
	var hunting=s.hunting
	var area=s.map_id
	var kills=s.total
	var had_enhancement=g.enhancement_unlocked()
	var skill=g.current().skill
	var track=COMBAT if page=="讨伐" and s.step==6 else FORGE
	if music.stream!=track and DisplayServer.get_name()!="headless":
		music.stream=track
		music.play()
	var old_hits=g.hits
	var old_casts=g.casts
	g.tick(dt)
	if area!=s.map_id and page in ["讨伐","世界"]:
		go(page)
	elif page=="锻造屋" and had_enhancement!=g.enhancement_unlocked():
		go(page)
	if hunting and !s.hunting:
		finish("星渊",g.rift_result,"世界")
		return
	if page=="讨伐":
		if old_hits!=g.hits and music.playing:
			swing.play()
		if old_casts!=g.casts and music.playing:
			strike.pitch_scale=1.15 if g.magic_hit else 0.88
			strike.play()
	refresh-=dt
	if refresh<0:
		refresh=0.1
		if page=="世界" and buttons.has("     福利") and is_instance_valid(buttons["     福利"]):
			buttons["     福利"].queue_redraw()
		update_trait()
		update_journey()
		if mode=="限时委托" and s.batch!=g.batch_id():
			orders_page(-1,-1)
		for pair in live:
			pair[0].text=pair[1].call()
		if g.restock() and page=="素材商店":
			go(page)
	if kills!=s.total and page in ["黑市","炉印"] and !overlay:
		go(page)
	elif kills!=s.total and menu and inventory_kind=="商店":
		open_item(product)
	elif kills!=s.total and inventory_kind in ["模具","主材","强化素材","素材"]:
		fill_stock(search_box.text)
	elif !overlay and ((kills!=s.total and page in ["武器锻造","武器强化","素材合成"]) or (page=="属性调整" and skill<c.skill_cap and g.current().skill==c.skill_cap)):
		go(page)
	if page=="工序":
		timer+=dt*(2 if s.speed==1 else 1)
		var beat=floori(timer/duration*strokes-0.62)
		if beat>sound_index:
			chime(580+beat*120)
			sound_index=beat
		if timer>=duration:
			reveal()
	elif page=="成品" and timer<duration:
		var q=s.bag[selected].q
		var full=q>=2 and (s.keep or !s.seen)
		timer+=dt*(2 if s.speed==1 and !full else 1)
		var note=floori((timer-0.8)*4) if q==2 else 0
		if note>sound_index and note<5:
			chime([523,659,784,988,1046][note])
			sound_index=note
		if timer>=duration:
			if q==2:
				s.seen=true
				g.save()
			go(page)
func mastery_feedback(t):
	var total=s.expertise[t]
	var prev=g.level_for_xp(mastery_before)
	var progress_pair=g.mastery_progress(t)
	var step=progress_pair[1]
	var gained=total-mastery_before
	var full=g.mastery(t)>=c.mastery.cap
	var end=progress_pair[0]
	var progress="已满级" if full else "%d / %d"%[end,step]
	var gain_text="   +%d XP"%gained if gained>0 else "" if full else "   +0 XP"
	if prev<g.mastery(t):
		gain_text+="   ↑%d 级"%(g.mastery(t)-prev)
	label("%s专精 Lv.%d%s     %s"%[c.types[t],g.mastery(t),gain_text,progress],GOLD,18)
	var bar=ProgressBar.new()
	bar.show_percentage=false
	bar.custom_minimum_size.y=12
	bar.max_value=step
	bar.value=step if full and gained==0 else step*(mastery_before-g.xp_threshold(prev))/float(g.xp_step(prev))
	var fill=StyleBoxFlat.new()
	fill.bg_color=GOLD if full else MINT
	fill.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("fill",fill)
	body.add_child(bar)
	if gained>0:
		var tween=bar.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		if !full and prev<g.mastery(t):
			tween.tween_property(bar,"value",step,0.35)
			tween.tween_interval(0.12)
			tween.tween_property(bar,"value",0,0.0)
		tween.tween_property(bar,"value",end,0.45)

func mastery_text(t):
	var lv=g.mastery(t)
	var progress="已满级" if lv>=c.mastery.cap else "%d / %d XP"%g.mastery_progress(t)
	return "%s专精 Lv.%d    %s    增幅 +%d%%"%[c.types[t],lv,progress,roundi(lv*c.mastery.rate*100)]

var order_id=-1
var order_weapon=-1

func orders_page(i,j):
	if g.refresh_orders():
		i=-1
		j=-1
	order_id=i
	order_weapon=j
	go("世界")
	warehouse("限时委托")

func order_panel(v):
	label(func():
		var left=maxi(0,(s.batch+1)*c.orders.seconds-int(Time.get_unix_time_from_system()))
		return "%02d:%02d 后换新   ·   交付消耗一把武器"%[floori(left/60.0),int(left)%60],SOFT,17,v)
	if order_id<0:
		for i in s.orders.size():
			var o=s.orders[i]
			var line=panel(v)
			label(g.order_text(o),GOLD,20,line)
			btn("已交付" if o.done else "挑选武器   ·   "+g.prize_text(i),orders_page.bind(i,-1),line,false,o.done)
		return
	var order=s.orders[order_id]
	label(g.order_text(order),GOLD,22,v)
	label("报酬  "+g.prize_text(order_id),MINT,19,v)
	if order_weapon<0:
		var scroll=ScrollContainer.new()
		scroll.custom_minimum_size.y=230
		scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		v.add_child(scroll)
		var list=VBoxContainer.new()
		list.size_flags_horizontal=SIZE_EXPAND_FILL
		scroll.add_child(list)
		for j in s.bag.size():
			if g.eligible(order_id,j):
				var w=s.bag[j]
				btn("#%d  %s  ·  战力 %d"%[j+1,g.title(w),g.rating(w)],orders_page.bind(order_id,j),list)
		if !list.get_child_count():
			label("暂无达标武器",GOLD,19,list)
		label("已装备和锁定武器不参与交付",SOFT,17,v)
	else:
		var w=s.bag[order_weapon]
		label("#%d  %s"%[order_weapon+1,g.title(w)],COLORS[w.q],21,v)
		label("战力 %d    %s %s%s"%[g.rating(w),g.stat_name(order.key),g.amount_text(g.stat(w,order.key)),g.stat_unit(order.key)],SOFT,18,v)
		label("确认后永久消耗这把武器，不返还模具",GOLD,18,v)
		btn("确认交付",submit_order.bind(s.batch,order_id,order_weapon),v,true)
	btn("返回委托",orders_page.bind(-1,-1),v)

func submit_order(batch,i,j):
	var prize=g.deliver(batch,i,j)
	if prize=="":
		orders_page(-1,-1)
		return
	selected=s.eq
	finish("交付",prize,"世界")

var furnace
var forge_status
var forge_outcome
var forge_details
var sage_xp
var sage_meter
var forge_button
var forge_bar
var leave_button

func begin_sage(i):
	if g.open_sage(i):
		enhance_target=i
		go("贤者石炉")

func sage_screen():
	var w=s.bag[g.ritual.target]
	var header=row()
	label("贤者石炉",GOLD,26,header)
	leave_button=link_button("暂离 · 保存进度",leave_sage,header)
	label(g.title(w),COLORS[w.q],23)
	forge_status=label("",GOLD,26)
	forge_bar=ProgressBar.new()
	forge_bar.show_percentage=false
	forge_bar.add_theme_stylebox_override("fill",style(Color.WHITE,Color.WHITE))
	forge_bar.custom_minimum_size.y=7
	body.add_child(forge_bar)
	furnace=preload("res://crucible.gd").new()
	furnace.ui=self
	furnace.kind="贤者石炉"
	furnace.clip_contents=true
	furnace.custom_minimum_size.y=245 if portrait else 210
	furnace.size_flags_vertical=SIZE_EXPAND_FILL
	furnace.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	body.add_child(furnace)
	sage_xp=label("",MINT,16)
	sage_meter=ProgressBar.new()
	sage_meter.custom_minimum_size.y=8
	sage_meter.show_percentage=false
	sage_meter.add_theme_stylebox_override("fill",style(MINT,MINT))
	body.add_child(sage_meter)
	forge_outcome=label("",MINT,23)
	forge_details=label("",SOFT,17)
	forge_button=btn("落锤",strike_sage,null,true)
	forge_button.custom_minimum_size.y=68
	forge_button.add_theme_stylebox_override("normal",style(Color.WHITE,Color.WHITE))
	forge_button.add_theme_font_size_override("font_size",24)
	sage_update()

func leave_sage():
	g.pause_sage()
	choice=-1
	go("武器强化")

func strike_sage():
	if page!="贤者石炉" or !g.ritual:
		return
	var start=g.ritual.remaining<0
	var outcome=g.hammer()
	if outcome=="损毁":
		selected=s.eq
		choice=-1
		enhance_target=s.eq
		finish("损毁","武器已永久损毁，未返还任何材料或模具。","武器强化")
		return
	if outcome=="结束":
		complete_sage()
		return
	if outcome!="":
		furnace.burst(start and outcome=="无敌")
		sage_update()

func complete_sage():
	var summary=g.end_sage()
	choice=-1
	finish("石炉",summary,"武器强化")

func sage_update():
	if !g.ritual:
		return
	var r=g.ritual
	var w=s.bag[r.target]
	var free=r.remaining>=0
	leave_button.visible=!free
	var left=g.invincible_left()
	if free and left<=0:
		complete_sage()
		return
	var glow=Color.from_hsv(fmod(elapsed*0.42,1.0),0.55,1) if free else GOLD
	forge_bar.value=100*left/r.start if free else 100*g.slots(w)/r.start
	forge_bar.modulate=glow
	forge_status.text="无 敌 连 锤    %.2f 秒    ×%d"%[left,r.hits] if free else "剩余 %d 锤    本锤损毁率 %s%%"%[g.slots(w),g.amount_text(g.risk())]
	forge_status.add_theme_color_override("font_color",glow if free else COLORS[3])
	var progress=g.mastery_progress(w.type)
	sage_meter.max_value=progress[1]
	sage_meter.value=progress[0]
	sage_xp.text="%s专精 Lv.%d    +%d XP    本轮 %d / %d"%[c.types[w.type],g.mastery(w.type),r.get("xp_gain",0),r.get("xp_paid",0),c.mastery.sage_cap]
	forge_outcome.text=r.last
	forge_outcome.add_theme_color_override("font_color",glow)
	var relic=c.sage.relics[r.relic] if r.relic>=0 else "无遗物"
	forge_details.text="零风险 · 无限点击 · 无敌时间不保存" if free else "%s   ·   损毁永久消失，无返还   ·   耗尽后无敌 %d 秒"%[relic,r.start]
	forge_button.text="无敌 · 点击翻倍" if free else ("落锤  ×2" if r.paid else "消耗 1 颗贤者之石 · 开锤")
	forge_button.modulate=glow

func _exit_tree():
	if g and g.ritual:
		g.pause_sage()
	if account:
		account.ui=null

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT] and account and account.active and account.pending==null:
		account.save()
