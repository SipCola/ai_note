extends "res://pixel_places.gd"
# Landmark anchors relative to the illustrated coastline. The town follows the zones.
const POINTS=[
	Vector2(0.213,0.735), Vector2(0.145,0.455), Vector2(0.29,0.197),
	Vector2(0.565,0.815), Vector2(0.585,0.178), Vector2(0.852,0.361),
	Vector2(0.82,0.667), Vector2(0.445,0.55)
]
var ui
var markers=[]
var areas=[]
var last_total=-1
var beast
var gate
var gold=Color("ffca68")
var mint=Color("70efc2")
var ink=Color("101933")

func _ready():
	clip_contents=true
	for i in POINTS.size():
		var town=i==ui.c.zones.size()
		var title="星火镇" if town else ui.c.zones[i]
		var visit=ui.go.bind("星火镇") if town else ui.world_target.bind(i)
		var area=Button.new()
		area.flat=true
		area.focus_mode=FOCUS_NONE
		area.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		for state in ["normal","pressed","hover"]:
			area.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		area.pressed.connect(visit)
		add_child(area)
		areas.append(area)
		var b=Button.new()
		b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		b.add_theme_font_size_override("font_size",16 if ui.portrait else 19)
		b.pressed.connect(visit)
		add_child(b)
		markers.append(b)
		ui.buttons[title]=b
	beast=ui.btn("隙光兽",ui.challenge,self,true)
	beast.custom_minimum_size=Vector2(100,36)
	beast.add_theme_font_size_override("font_size",17)
	beast.visible=ui.g.rare_seconds()>0
	gate=ui.btn("世界首领",ui.go.bind("世界首领"),self,true)
	gate.add_theme_font_size_override("font_size",17)
	gate.custom_minimum_size=Vector2(110,36)
	gate.visible=!ui.s.sovereign.is_empty()
	resized.connect(place)
	refresh()

func refresh():
	last_total=ui.s.total
	for i in markers.size():
		var town=i==ui.c.zones.size()
		var active=!town and i==ui.g.zone
		var id=ui.g.depth()*7+i
		var locked=!town and !ui.g.unlocked(id)
		var b=markers[i]
		var color=gold if town else (mint if active else (Color("b7c6dc") if locked else Color("ffedc4")))
		var bg=Color("653b25") if town else (Color("123e43") if active else Color("101933ed"))
		b.text="星火镇" if town else ui.c.zones[i]
		var description="星火镇" if town else ui.c.monsters[i]
		if locked:
			description+=" · 通关上一地图解锁"
		elif !town and ui.s.clears[id]==10:
			description+=" · 已通关"
			b.text+=" 已得钥匙" if id in ui.s.tokens else " 缺少钥匙"
		b.tooltip_text=description
		areas[i].tooltip_text=description
		var skin=ui.style(bg,color)
		skin.shadow_color=Color("081329aa")
		skin.shadow_size=3
		skin.content_margin_left=22
		b.add_theme_stylebox_override("normal",skin)
		b.add_theme_stylebox_override("hover",ui.style(Color("345584"),gold))
		b.add_theme_color_override("font_color",color)
		b.set_meta("status","town" if town else ("locked" if locked else ("active" if active else ("won" if ui.s.clears[id]==10 else "open"))))
		b.set_meta("accent",color)
		if !b.draw.is_connected(draw_symbol.bind(b)):
			b.draw.connect(draw_symbol.bind(b))
		b.queue_redraw()
	place()

func place():
	gate.position=Vector2(size.x*0.425-55,size.y*0.31)
	beast.position=Vector2(size.x*0.685-50,size.y*0.42)
	for i in markers.size():
		var b=markers[i]
		b.size=Vector2(96 if ui.portrait else 114,32 if ui.portrait else 38)
		b.position=(size*POINTS[i]-Vector2(b.size.x/2,0)).round()
		var height=size.y*(0.085 if ui.portrait else 0.11)
		areas[i].position=b.position-Vector2(0,height)
		areas[i].size=Vector2(b.size.x,height)

func draw_symbol(b):
	var p=Vector2(13,b.size.y/2)
	var color=b.get_meta("accent")
	match b.get_meta("status"):
		"locked":
			b.draw_rect(Rect2(p-Vector2(4,1),Vector2(9,7)),color)
			b.draw_arc(p-Vector2(0,1),3,PI,TAU,10,color,2)
		"won":
			b.draw_polyline(PackedVector2Array([p+Vector2(-5,0),p+Vector2(-1,4),p+Vector2(5,-4)]),color,2)
		"town":
			b.draw_rect(Rect2(p-Vector2(4,0),Vector2(9,6)),color)
			b.draw_colored_polygon(PackedVector2Array([p+Vector2(-6,0),p+Vector2(0,-6),p+Vector2(6,0)]),color)
		_:
			b.draw_circle(p,4,color)
			if b.get_meta("status")=="active":
				b.draw_arc(p,7,0,TAU,24,color,1)

func _process(_dt):
	super._process(_dt)
	beast.visible=ui.g.rare_seconds()>0
	gate.visible=!ui.s.sovereign.is_empty()
	if gate.visible:
		gate.modulate=Color("ff9574").lerp(Color("fff3bb"),0.5+0.5*sin(Time.get_ticks_msec()*0.004))
		queue_redraw()
	if beast.visible:
		beast.modulate=Color.from_hsv(fmod(Time.get_ticks_msec()/3000.0,1.0),0.4,1)
	if last_total!=ui.s.total:
		refresh()

func _draw():
	island(POINTS)
	if gate.visible:
		var center=gate.position+gate.size*0.5
		draw_circle(center,39,Color("170e36dc"))
		for i in 12:
			var angle=i*TAU/12+Time.get_ticks_msec()*0.0006
			draw_arc(center,41+i%2*5,angle,angle+0.36,10,Color("ffac61"),2)
	draw_rect(Rect2(Vector2.ZERO,size),Color("dfbe7e"),false,2)
