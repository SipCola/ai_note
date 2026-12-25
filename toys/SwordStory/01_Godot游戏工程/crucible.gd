extends "res://stage.gd"

var blooms=[]
var flare=0.0
var onset=0.0

func _gui_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		ui.strike_sage()

func burst(first):
	flare=1.0
	if first:
		onset=1.0
	var free=ui.g.ritual.remaining>=0
	var origin=Vector2.ZERO
	if free and !first:
		origin=Vector2(randf_range(-0.32,0.32)*size.x*90/maxf(1,size.y),randf_range(-21,20))
	blooms.append({age=0.0,seed=randf(),origin=origin,free=free,large=first})

func _process(dt):
	time+=dt
	flare=maxf(0,flare-dt*5.5)
	onset=maxf(0,onset-dt*1.45)
	for flower in blooms:
		flower.age+=dt
	while blooms and blooms[0].age>0.7:
		blooms.pop_front()
	queue_redraw()

func hue(h,a=1.0):
	return Color.from_hsv(fposmod(h,1.0),0.78,1,a)

func _draw():
	if !ui.g.ritual:
		return
	var r=ui.g.ritual
	var w=ui.s.bag[r.target]
	var free=r.remaining>=0
	scale_px=size.y/90.0
	width=size.x/scale_px
	var center=Vector2(width/2,43)+Vector2(sin(time*170),cos(time*120))*flare*1.25
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*scale_px)
	box(0,0,width,90,"110e28" if free else "180e20")
	var accent=hue(time*0.32) if free else Color("ff415c")
	for i in range(18,0,-1):
		draw_circle(center,4*i,Color(accent,0.019+flare*0.012))
	for i in 96:
		var angle=i*TAU/96
		var v=Vector2.from_angle(angle)
		var col=hue(i/96.0-time*0.3) if free else accent
		var wave=fposmod(time*(1.6 if free else 0.35)+i*0.313,1.0)
		var start=28+wave*width*0.48
		draw_line(center+v*start,center+v*(start+wave*27),Color(col,0.45 if free else 0.18),0.9)
		if i%2==0:
			var a=angle+time*0.4
			draw_arc(center,34+2*sin(time*4)+onset*6,a,a+0.105,5,col,1.25)
			draw_arc(center,38,-a,-a+0.105,4,Color(col,0.7),0.45)
	for j in 2:
		var poly=PackedVector2Array()
		for i in 7:
			poly.append(center+Vector2.from_angle(i*TAU/6+time*(0.45 if j else -0.45))*31)
		draw_polyline(poly,Color(accent,0.62),0.5)
	for i in 13:
		var y=64+i
		box(center.x-21+minf(i,5),y,42-2*minf(i,5),1,["edeaff","937bad","453755","30233c"][mini(3,i)])
	box(center.x-20,65,40,2,accent)
	box(center.x-20,77,40,2,"836691")
	var ruby=center+Vector2(0,-11+sin(time*4)*2+flare*3)
	for i in range(-10,11):
		var half=10-abs(i)*0.8
		box(ruby.x-half,ruby.y+i,half,1,accent.lightened(0.55) if i<0 else accent)
		box(ruby.x,ruby.y+i,half,1,accent if i<0 else accent.darkened(0.45))
	draw_line(ruby-Vector2(4,0),ruby+Vector2(4,0),Color.WHITE,1)
	draw_line(ruby-Vector2(0,6),ruby+Vector2(0,6),Color.WHITE,1)
	draw_set_transform((center+Vector2(-15,13+flare*3))*scale_px,0,Vector2.ONE*scale_px*1.35)
	blade(w.type,ui.COLORS[w.q],w.mat)
	draw_set_transform((center+Vector2(-36,6))*scale_px,-1.04+flare*1.06,Vector2.ONE*scale_px)
	box(0,-1,35,3,"a1613a")
	box(26,-6,12,12,"433655")
	box(26,-5,12,3,"d5ccfa")
	box(26,4,12,2,gold)
	box(30,-6,4,12,accent)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*scale_px)
	if flare>0:
		draw_arc(center,12+42*(1-flare),0,TAU,60,Color(Color.WHITE,flare),1.5)
	for flower in blooms:
		var p=flower.age/0.7
		var origin=center+flower.origin
		var radius=(88 if flower.large else 29)*(1-pow(1-p,3))
		for i in (72 if flower.large else 32):
			var a=i*TAU/(72 if flower.large else 32)+flower.seed
			var v=Vector2.from_angle(a)
			var tip=origin+v*radius*(0.73+0.26*cos(a*6))+Vector2(0,14*p*p)
			var col=hue(a/TAU+flower.seed,1-p*p) if flower.free else Color(gold,1-p)
			draw_line(tip-v*(10 if flower.free else 6)*(1-p),tip,col,1.25)
			if flower.free and i%4==0:
				var cross=Vector2.RIGHT*(1-p)*3
				draw_line(tip-cross,tip+cross,col,0.8)
				draw_line(tip-cross.rotated(PI/2),tip+cross.rotated(PI/2),Color(Color.WHITE,1-p),1.0)
			box(tip.x,tip.y,1.25,1.25,Color(Color.WHITE,1-p))
	if free:
		for side in [-1,1]:
			for petal in 6:
				var span=width*0.24
				var wing=PackedVector2Array()
				for j in 17:
					var t=j/16.0
					var x=side*(21+span*t)
					var y=6+petal*3.5-29*sin(t*2.1)+4*sin(time*4+t*6+petal*0.4)
					wing.append(center+Vector2(x,y))
				draw_polyline(wing,hue(time*0.25+petal/6.0,0.36+0.52*flare),1.1)
	if onset>0:
		for i in 48:
			draw_arc(center,12+(1-onset)*width*0.6,i*TAU/48,(i+1)*TAU/48,5,hue(i/48.0,onset),5)
	if free:
		for i in 56:
			var color=hue(i/56.0+time*0.52)
			box(i*width/56,0,width/56+1,1.5,color)
			box(i*width/56,88,width/56+1,2,color)
