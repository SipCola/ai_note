extends "res://stage.gd"

func _draw():
	var g=ui.g
	var preview=kind=="星渊"
	if !preview and !g.s.hunting:
		return
	var f=g.s.sovereign if preview else g.s.rift_foe
	var fury=!preview and g.enemy<=g.enemy_max*g.c.rift.rage
	scale_px=minf(size.y/88.0,size.x/142.0)
	width=size.x/scale_px
	var height=size.y/scale_px
	var center=Vector2(width*(0.5 if preview else 0.65),height*0.47)
	var flash=0.0 if preview else g.enemy_flash/0.32
	var charge=0.0 if preview else 1-smoothstep(0,0.52,g.counter)
	var hot=Color("ff415f" if fury else "ffac52" if f.world else "8efffb")
	var cold=Color("b33aeb" if f.world else "4276ff")
	var shake=Vector2(sin(time*142),cos(time*113))*flash*1.3
	draw_rect(Rect2(Vector2.ZERO,size),Color("06051b"))
	draw_set_transform(shake*scale_px,0,Vector2.ONE*scale_px)
	for i in 26:
		draw_circle(center,110-i*3.5,Color(cold,0.025))
	for i in 195:
		var p=Vector2(fposmod(i*97.1-time*(1+i%4),width),fposmod(i*i*17.31,height))
		var bright=0.54+0.39*sin(i+time*2)
		box(p.x,p.y,0.35+i%3*0.22,0.8,Color("cedbff",bright))
		if i%15==0:
			draw_line(p-Vector2(2,0),p+Vector2(2,0),Color(hot,bright),0.3)
			draw_line(p-Vector2(0,2),p+Vector2(0,2),Color(hot,bright),0.3)
	for i in 55:
		var a=i*2.4+time*0.09
		var u=Vector2.from_angle(a)
		var pos=center+u*fposmod(127+i*37-time*8,128)
		draw_line(pos,pos+u*(2+i%6),Color(cold,0.44),0.45)
	var ground=height*0.78
	for i in 11:
		var y=ground+pow(i/10.0,2)*height*0.23
		draw_line(Vector2(0,y),Vector2(width,y),Color(cold,0.42),0.36)
	for i in range(-24,25):
		draw_line(Vector2(center.x+i*8,ground),Vector2(center.x+i*22,height),Color(cold,0.3),0.4)
	center.y+=sin(time*1.8)*1.7
	var target=Vector2(width*0.27,ground-12)
	if f.world:
		corona(center,hot,cold,charge,flash)
	else:
		beast(center,hot,cold,charge)
	if preview:
		return
	var hand=target+Vector2(6,2)
	fighter(g,target.x,ground)
	draw_set_transform(shake*scale_px,0,Vector2.ONE*scale_px)
	if g.impact>0:
		var p=1-g.impact/0.29
		var end=hand.lerp(center,minf(1,p*3))
		draw_line(hand.lerp(end,p),end,Color("abffff",1-p),2)
		draw_arc(end,12,-1.8,1.2,20,Color(Color.WHITE,1-p),1.4)
		sparks(center.x,center.y,p,Color(hot,1-p))
	if charge>0:
		draw_line(center,target,Color(hot,charge),0.45)
		draw_arc(target,4+14*(1-charge),0,TAU,32,hot,0.7)
		draw_circle(center,charge*7,Color.WHITE)
	if flash>0:
		for i in [14,8,4,1]:
			draw_line(center,target,Color(Color.WHITE if i==1 else hot,flash*minf(1,3.0/i)),i*flash)
		sparks(target.x,target.y,1-flash,hot)
		draw_arc(target,25*(1-flash),0,TAU,48,Color(hot,flash),1.8)
	drain_particles(g,target,center)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0,0,size.x*g.enemy/float(g.enemy_max),6),hot)
	draw_rect(Rect2(0,size.y-6,size.x*g.hp/g.max_health(),6),Color("55e4b4"))
	hit_numbers(g,target.x,center.x)

func corona(o,hot,cold,charge,flash):
	var eclipse=Color("100925")
	for k in 3:
		var radius=25+6*k+charge*3
		var spin=time*(0.29 if k%2 else -0.4)
		draw_arc(o,radius,0,TAU,100,Color(hot,0.33),0.4)
		for i in 12:
			var a=spin+i*TAU/12
			draw_arc(o,radius,a,a+0.26,12,hot if k==1 else cold,1.1)
			var v=Vector2.from_angle(a)
			draw_line(o+v*radius,o+v*(radius+3),hot,0.6)
	for side in [-1,1]:
		for i in 6:
			var root=o+Vector2(12*side,i*3-10)
			var tip=o+Vector2(side*(38+15*sin(i*0.61)+flash*9),-34+i*13+sin(time*2+i)*4)
			var joint=root.lerp(tip,0.48)+Vector2(side*6,-7)
			var edge=root+Vector2(side*10,5)
			draw_colored_polygon(PackedVector2Array([root,joint,tip,edge]),eclipse)
			draw_polyline(PackedVector2Array([root,joint,tip,edge]),hot,0.76)
			draw_colored_polygon(PackedVector2Array([root,joint,tip.lerp(joint,0.32)]),cold)
			draw_line(edge,tip,Color("fff1b4"),0.38)
	for i in 16:
		var a=i*TAU/16-time*0.13
		var u=Vector2.from_angle(a)
		var v=u.orthogonal()*3.7
		draw_colored_polygon(PackedVector2Array([o+u*16+v,o+u*(31 if i%4==0 else 22),o+u*16-v]),hot)
	for i in 9:
		draw_circle(o,20-i*0.58,Color(hot,0.14))
	draw_circle(o,16,eclipse)
	draw_arc(o,16,0,TAU,64,hot,1.3)
	for i in range(-14,15):
		var h=pow(1-absf(i)/15.0,0.75)*(8+charge*3)
		draw_line(o+Vector2(i,-h),o+Vector2(i,h),hot,1.1)
	draw_circle(o,7,Color("fff2ad"))
	draw_circle(o,5,cold)
	draw_line(o-Vector2(0,6),o+Vector2(0,6),eclipse,3)
	draw_circle(o-Vector2(2,2),1.6,Color.WHITE)

func beast(o,hot,cold,charge):
	var crack=PackedVector2Array()
	for i in 19:
		crack.append(o+Vector2(sin(i*42)*4+i-10,i*4-36))
	for k in [15,10,5,2]:
		draw_polyline(crack,Color(cold if k>2 else hot,2.0/k),k)
	var head=o+Vector2(-3-charge*6,4)
	for i in 9:
		var a=time+i*TAU/9
		var pos=o+Vector2(cos(a)*32,sin(a)*21)
		draw_arc(pos,2,0,TAU,4,hot,0.8)
	for side in [-1,1]:
		for i in 3:
			var p=head+Vector2(side*(10+i*4),-5+i*7)
			draw_polyline(PackedVector2Array([head,p,p+Vector2(side*6,-17+i*5),p+Vector2(side*3,-23+i*6)]),cold,3)
			draw_line(p,p+Vector2(side*6,-17+i*5),hot,1)
	draw_set_transform((head-Vector2(18,18))*scale_px,0,Vector2.ONE*scale_px*2)
	sprite(0,0,["10000000000000001","12000000000000021","12300000400000321","01230004240003210","01222242324222210","00123322222332100","00112233333221100","01244111111144210","01224421112442210","00111122322111100","00012231113221000","00001224442210000","00000122222100000","00000012121000000","00000001010000000"],[Color("11102c"),cold,hot,Color.WHITE])
