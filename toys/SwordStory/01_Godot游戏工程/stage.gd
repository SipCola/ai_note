extends Control

var ui
var kind
var time=0.0
var ink=Color("211e3b")
var gold=Color("ffc258")
var width
var scale_px

func _process(dt):
	if kind!="讨伐" or (!ui.g.paused and ui.s.step==6):
		time+=dt
	queue_redraw()

func box(x,y,w,h,col):
	draw_rect(Rect2(round(x),round(y),w,h),Color(col))

func sprite(x,y,pattern,palette):
	for j in pattern.size():
		for i in pattern[j].length():
			var n=int(pattern[j][i])
			if n:
				box(x+i,y+j,1,1,palette[n-1])

# Down is positive Y. Keep the blade at contact while the cooldown resets.
static func sword_angle(remaining,impact,heavy):
	var raised=-1.55 if heavy else -1.32
	var low=0.46 if heavy else 0.39
	var windup=0.56 if heavy else 0.29
	var slash=0.21 if heavy else 0.135
	if impact>0:
		var elapsed=0.29-impact
		if elapsed<0.14:
			return lerpf(-0.08,low,smoothstep(0.035,0.14,elapsed))
		return lerpf(low,-0.38,smoothstep(0.14,0.29,elapsed))
	if remaining>slash:
		return lerpf(raised,-0.38,smoothstep(slash+0.04,windup,remaining))
	return lerpf(raised,-0.08,pow(1-remaining/slash,1.6))

func _draw():
	scale_px=size.y/80.0
	width=size.x/scale_px
	var mid=width/2
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*scale_px)
	var g=ui.g
	if kind=="头像":
		scale_px=1.65
		hero(14,29)
		return
	if kind=="黑市":
		night_market(mid)
		return
	if kind=="成品":
		prize(mid)
		return
	if kind in ["工坊","工序"]:
		smith(mid)
		return
	var z=g.zone if kind=="讨伐" else 0
	var road=g.distance if kind=="讨伐" else 0.0
	var sky=[["368aca","fff4bd"],["b84869","ffcc76"],["241f62","6adbe8"],["163651","40cad2"],["546aaf","ffefed"],["420e32","ff903f"],["0d092f","7963c8"]][z]
	for y in 62:
		box(0,y,width,1,Color(sky[0]).lerp(Color(sky[1]),floor(y/4)*0.065))
	draw_circle(Vector2(mid+44,21),11,Color("fff6c5"))
	for i in 14:
		var x=fposmod(i*71-time*1.2-road*0.09,width+40)-30
		var y=8+i*19%25
		box(x,y,24,2,"ffffff66")
		box(x+5,y-3,10,4,"ffffff66")
	# World-space tile indices keep silhouettes continuous across camera steps.
	var far=road*0.22
	for i in range(floori(far/42)-1,ceili((far+width)/42)+1):
		var x=i*42-far
		var top=20+absi(i*11)%17
		for j in 21:
			box(x+j,top+j*2,42-2*j,2,Color(sky[0]).darkened(0.2).lerp(Color(sky[1]),0.45))
	var scenery=road*0.5
	for i in range(floori(scenery/32)-1,ceili((scenery+width)/32)+1):
		var x=i*32-scenery
		var y=28+abs(i*17)%23
		for j in 10:
			box(x+j,y+j*2,22-2*j,2,["508490","99465c","6153ad","226575","879cce","632738","36335f"][z])
		box(x,y-2,22,4,["a2df77","fd9661","a6fffa","56eac0","f0ffff","ff8640","ae86ff"][z])
		if z==1:
			box(x+11,y-16,3,14,"74374a")
			box(x+4,y-22,17,12,"e55738")
			box(x+7,y-25,12,7,"ff923c")
		if z==3:
			for k in 3:
				box(x+5+5*k,y-14+3*k,2,13-3*k,"ff866d")
				box(x+3+5*k,y-14+3*k,6,3,"ffa48a")
		if z==4:
			for k in 12:
				box(x+10-k,y-25+k*2,2*k+1,2,"f2ffff" if k<6 else "809cca")
		if z==5:
			for k in 12:
				box(x+7-k,y-25+k*2,11+k*2,2,"572837")
				box(x+8+k%3,y-25+k*2,3,2,"ff6433")
		if z==6:
			box(x+6,y-28,7,28,"363366")
			box(x+5,y-27,9,2,"d6a97b")
			box(x+8,y-22,2,11,"c2f8ff")
		if z==2:
			for k in 16:
				box(x+10-k/2,y-32+k*2,k+1,2,"85aeff")
				box(x+10,y-32+k*2,k/2+1,2,"b9fcff")
	box(0,60,width,20,["66434a","614256","333161","144457","48638d","432236","1d1b40"][z])
	for i in range(floori(road/7),ceili((road+width)/7)+1):
		box(i*7-road,62,6,5+i%3,["97634a","986263","5957a7","177884","7d93ab","742f33","46336f"][z])
		box(i*7-road,71+i%3,5,3,"ffffff23")
	box(0,58,width,5,["438958","cd6c43","569ac5","299a96","a6ddeb","ab472e","463881"][z])
	box(0,58,width,2,["c0f373","ffce69","b9fff6","80ffe6","ffffff","ffb444","c4a4ff"][z])
	for i in range(floori(road/23)-1,ceili((road+width)/23)+1):
		var x=i*23-road
		box(x,60,4+i%3,1,"ffffff55")
		box(x+6,56,2,2,"fffabe" if i%3==0 else "18244277")
	var front=road*1.33
	for i in range(floori(front/37)-1,ceili((front+width)/37)+1):
		var x=i*37-front
		for j in 5:
			var h=3+absi(i*7+j*5)%7
			box(x+j*3,78-h,3,h,"11152e99")
			box(x+j*3-1,77-h,3,2,"11152e99")
	for i in 36:
		box(fposmod(i*31-time*2-road*0.7,width),fmod(i*11+time*5,58),1,1,["fff9b7","ff7534","91fffa","aaffef","f5ffff","ffa74f","fff7b3"][z])
	var push=maxf(0,g.impact-0.16)*40
	var t=g.current().type
	var slam=g.hits>0 and g.hits%[5,1,3,3,4,3][t]==0 and push>0
	var shake=sin(time*151)*maxf(g.critical_flash*7,push*0.32 if slam else 0.0)
	draw_set_transform(Vector2(shake,absf(shake))*scale_px,0,Vector2.ONE*scale_px)
	box(0,0,width,2,ink)
	box(0,0,width*g.enemy/g.enemy_max,2,"ff785b")
	box(0,78,width,2,ink)
	box(0,78,width*g.hp/g.max_health(),2,"55e4b4")
	var moving=g.walk>0 and g.impact<=0 and g.dead<=0
	var cycle=road*TAU/28.0
	var x=width*0.36+shake
	mid=x+25
	if g.dead>0:
		box(x-9,56,18,4,ink)
	else:
		fighter(g,x,60,moving,cycle)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*scale_px)
	var windup=0.5 if g.style_id==g.HEAVY else 0.16 if g.style_id==g.QUICK or g.burst else 0.29
	var aim=1-clampf(g.counter/windup,0,1) if !g.cast_left else 0.0
	var lunge=maxf(smoothstep(0.35,1,aim),smoothstep(0,1,g.enemy_flash/0.32))
	var bee=z==0 and g.style_id==g.QUICK
	var roll=z==2 and g.style_id==g.HEAVY
	var ranged=(g.phase_id>0 and z in [2,3,5,6]) or (g.caster() and !bee) or (z==5 and g.style_id==g.QUICK) or g.style_id==g.SPELL
	var brace=sin(aim*PI)
	var recoil=push*(0.4 if g.boss() else 1.0)
	var squash=brace*0.35 if z in [0,3] else 0.0
	var remaining=g.walk/g.c.walk
	var contact=x+40
	var mx=lerpf(contact,width+32,remaining)+recoil+brace*(8 if bee else 4)-lunge*(4 if ranged else 23)
	var my=59-round(abs(sin(cycle if moving else time*3))*3)-lunge*[7,3,1,2,6,10,4][z]-(6 if g.caster() else 0)
	if bee:
		my-=8*(1-lunge)
	if z==0 and !bee:
		my-=sin(lunge*PI)*11
	if g.style_id==g.DRAIN and lunge>0:
		for i in 5:
			draw_circle(Vector2(mx+i*4,my-9),8,Color("ae3dff",0.34-0.06*i))
	var col=preload("res://item_icon.gd").ELEMENTS[g.c.element[z]]
	box(mx-12,58,25,3,"261f4166")
	var sz=2.6 if g.boss() else 1.65 if g.caster() else 2.0
	if g.depth():
		col=Color(col).lerp(Color("f84338" if g.depth()==1 else "973de1"),0.24)
	if g.phase_id>=2:
		col=Color(col).lerp(Color("ff342d"),0.45)
		for i in 14:
			var p=fposmod(time*1.6+i*0.34,1)
			box(mx-16+i*2.4,my-p*32,1,4,Color("ff6e43",1-p))
	col=Color(col).lerp(Color.WHITE,clampf(push*0.16,0,0.85))
	var turn=-TAU*lunge if roll else -lunge*0.18+recoil*0.07
	var stretch=Vector2(1+squash*0.6,1-squash)*sz
	var pivot=Vector2(mx,my-stretch.y*4.5)
	draw_set_transform((pivot-(Vector2(6,4.5)*stretch).rotated(turn))*scale_px,turn,stretch*scale_px)
	if bee or g.style_id==g.HEAL:
		for side in [-1,1]:
			draw_circle(Vector2(6+side*6,-1+sin(time*42)*1.8),3.5,Color("c2fffaaf"))
	if roll:
		draw_arc(Vector2(6,4),7,0,TAU,12,Color("a9a0fd"),1)
	if g.elite():
		for edge in [-3,10]:
			sprite(edge,-2,["10001","21012","22122","12221","01210","01110"],[ink,col])
		box(0,2,12,2,ink)
		box(3,2,5,1,gold)
	if g.boss():
		sprite(2,-3,["10011001","11111111","11211211"],[gold,"ff4444"])
	elif g.caster():
		draw_arc(Vector2(6,-2),4,0,TAU,12,Color("92f5ff"),0.7)
	sprite(0,0,["000011110000","001133331100","012233222210","012222222210","122122221221","122122221221","122224422221","012222222210","001111111100"],[ink,col,"fffac7","f97788"])
	if z==3:
		for k in [-4,11]:
			sprite(k,2,["10001","21012","22122","12221","00100","01110"],[ink,col])
	elif z==4:
		for k in [0,8]:
			sprite(k,-4,["1000","1100","1210","1221","1222"],[ink,col])
		box(3,5,6,2,"fffaff")
		box(5,5,2,1,ink)
	elif z==5:
		for k in [-6,11]:
			sprite(k,-4,["1000001","2100012","2210122","2321232","2233322","1223221","0122210","0012100","0001000"],[ink,col,gold])
		box(5,4,2,2,gold)
	elif z==6:
		box(-1,1,14,4,ink)
		box(2,2,8,1,"74faff")
		for k in [-5,13]:
			sprite(k,3,["0110","1221","1331","1221","0110"],[ink,col,gold])
	elif z:
		for k in [0,8]:
			sprite(k,-5,["1001","2102","1221","0121","0011","0022"],[ink,gold if z==1 else "8dfaff"])
	if z==2:
		for k in [-5,11]:
			sprite(k,1,["011110","122221","121121","110011","100001"],[ink,col])
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*scale_px)
	var hues=preload("res://item_icon.gd").ELEMENTS
	var origin=Vector2(mx,my-10)
	if g.phase_id>0 and z==0 and g.enemy_flash>0:
		draw_arc(Vector2(x,59),3+24*(1-g.enemy_flash/0.32),PI,TAU,24,Color("a0ffbc"),1.5)
	if g.phase_id>0 and z==1 and lunge>0:
		for i in 5:
			draw_line(origin+Vector2(0,i*3-6),origin+Vector2(36*lunge,i*3-6),Color("ffdf96",lunge),1)
	if g.phase_id>0 and z==5 and (g.heal_flash>0 or g.finisher):
		for i in 16:
			var flame=origin+Vector2.from_angle(i*TAU/16+time*2)*19
			draw_line(flame,flame+Vector2(2,-8-4*sin(i+time*25)),Color("ff9833"),2)
	if lunge>0 and !ranged:
		var tip=Vector2(mx-10,my-9)
		match z:
			0:
				draw_arc(tip,6+lunge*7,PI*0.5,PI*1.5,12,Color("83ffff"),1.5)
			1,4:
				for j in [-1,1]:
					draw_line(tip+Vector2(0,j*5),tip+Vector2(-12*lunge,j),Color("fff7d0"),2)
			2,6:
				for j in 3:
					var base=Vector2(mx-8-j*6,59)
					draw_line(base,base+Vector2(-4,-lunge*(10+j*3)),Color("bd9aff"),3)
			3:
				for j in [-1,1]:
					draw_line(tip+Vector2(1,j*7),tip+Vector2(-11,j*(8-7*lunge)),Color("ffb477"),3)
			5:
				sparks(mx-10,my-6,lunge,gold)
	var target=Vector2(x,48)
	if g.style_id==g.HEAL and g.cast_left>0 or g.heal_flash>0:
		var green=Color("61ffb0")
		draw_arc(origin,16+sin(time*8)*2,0,TAU,24,green,0.7)
		for i in 8:
			var v=origin+Vector2.from_angle(time*3+i*TAU/8)*15
			box(v.x-1,v.y,3,1,green)
			box(v.x,v.y-1,1,3,green)
	drain_particles(g,target,origin)
	if z==6 and !ranged and lunge>0:
		var h=origin+Vector2(-7,0)
		draw_line(h,h+Vector2.from_angle(-1.7-1.4*lunge)*18,Color("ffdc90"),2.8)
		draw_arc(h,16,-1.7-1.4*lunge,-1.7,12,Color.WHITE,1)
	if z==3 and ranged and lunge>0:
		for i in 3:
			draw_arc(origin,6+i*5+27*lunge,2.5,3.8,24,Color("85ffff"),1)
	if z==2 and (ranged or g.phase_id>0) and (aim>0 or g.burst):
		for i in 3:
			var v=Vector2(x+8*(i-1),11+34*pow(aim,2)+i*2)
			draw_colored_polygon(PackedVector2Array([v+Vector2(0,6),v+Vector2(3,-3),v+Vector2(0,-5),v+Vector2(-3,-3)]),Color("b891ff"))
	if z==6 and g.phase_id>0 and lunge>0:
		var end=target+Vector2(-15,(1-lunge)*26-9)
		draw_line(origin,end,Color("72faff99"),6*lunge)
		draw_line(origin,end,Color.WHITE,1.4*lunge)
	elif ranged and !g.cast_left and g.counter<0.35:
		var orb=Vector2(mx-9,my-9).lerp(Vector2(x,47),1-g.counter/0.35)
		if z==5:
			for i in 6:
				draw_circle(orb+Vector2(i*2,sin(time*32+i)),3-i*0.4,Color("ff7128"))
		draw_circle(orb,4,Color(hues[g.c.element[z]]))
		draw_circle(orb,2,Color.WHITE)
	if g.enemy_flash>0:
		var progress=1-g.enemy_flash/0.32
		if g.magic_hit:
			var tint=Color(hues[g.c.element[z]])
			draw_arc(Vector2(x,47),3+progress*16,0,TAU,16,tint,2)
			sparks(x,48,progress,tint)
		else:
			for j in 3:
				draw_line(Vector2(x+8+j*3,37),Vector2(x-10+j*3,48+progress*9),Color("ff876a"),1.3)
	if push>0 and g.magic_impact:
		var hue=Color(hues[g.last_element])
		draw_arc(Vector2(mid+12,46),18-push*2,0,TAU,6,hue,2)
		sparks(mid+12,46,1-push/5.2,hue)
	if push>0:
		if g.critical_flash>0:
			for j in 10:
				var v=Vector2.from_angle(j*TAU/10)
				draw_line(origin+v*8,origin+v*(11+push*2),gold,1.2)
		if t!=0:
			draw_arc(Vector2(mid-19,47),25,-1.4,0.6,14,Color.WHITE,2)
		if t==3:
			draw_line(Vector2(mid-9,34),Vector2(mid+9,55),Color.WHITE,2)
		sparks(mid+4,47,1-push/5.2,gold)
	draw_set_transform(Vector2.ZERO)
	hit_numbers(g,x,mid+16)

func drain_particles(g,player,foe):
	for side in 2:
		var left=g.player_trail if side==0 else g.drain_trail
		if left<=0:
			continue
		for i in 7:
			var p=clampf(1-left/0.32+i*0.045,0,1)
			var v=foe.lerp(player,p if side==0 else 1-p)
			v.y-=sin(p*PI)*(6+i*1.6)
			draw_circle(v,1.25,Color("ff4973"))
			draw_circle(v,0.48,Color.WHITE)

func hit_numbers(g,x,target):
	var hues=preload("res://item_icon.gd").ELEMENTS
	for hit in g.popups:
		if hit.age<0 or hit.age>=hit.duration:
			continue
		var p=hit.age/hit.duration
		var player_hit=hit.element in [-2,-3]
		var healing=hit.element in [-3,-4]
		var tint=Color("ff484d") if player_hit else (Color(hues[hit.element]) if hit.element>=0 else (gold if hit.crit else Color("fff5dc")))
		if healing:
			tint=Color("acff98" if player_hit else "40ffbe")
		var fade=1-smoothstep(0.55,1.0,p)
		var font=ui.theme.default_font
		var size_px=roundi(clampf(scale_px*7.5,12,26)*(1.12 if hit.crit else 1.0)*(1+0.12*sin(PI*minf(1,p*3.8))))
		var txt=("+" if healing else "-" if player_hit else "")+g.amount_text(hit.value)+("!" if hit.crit else "")
		var length=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x
		var center=(x if player_hit else target)*scale_px
		var left=center-length/2+scale_px*(hit.offset.x+16*p)
		var height=(24 if player_hit else 25)+hit.offset.y-15*p
		var pos=Vector2(clampf(left,3,maxf(3,size.x-length-3)),maxf(size_px+3,scale_px*height))
		draw_string_outline(font,pos,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,5,Color(ink,fade))
		draw_string(font,pos,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,Color(tint,fade))

func fighter(g,x,floor_y,moving=false,cycle=0.0):
	var w=g.current()
	var t=w.type
	var period=g.interval(w)
	var recovery=minf(period*0.34,0.16)
	var elapsed=0.29-g.impact
	var after=g.impact>0 and elapsed<recovery
	var step=posmod(g.hits-int(after),[5,1,3,3,4,3][t])
	var heavy=step==[4,-1,2,2,3,2][t]
	var lead=clampf(g.delay/minf(period*0.6,0.33),0,1)
	var wind=0.0 if after or moving else sin(lead*PI)
	var recover=clampf((elapsed-(0.035 if g.critical_flash>0 else 0.0))/recovery,0,1)
	var thrust=0.0 if moving else 1-smoothstep(0,1,recover) if after else 1-smoothstep(0,0.54,lead)
	var drive=thrust*(6 if heavy else 3)-wind*2
	var lift=wind*10 if t==0 and heavy else 0.0
	var y=floor_y-lift-(absf(sin(cycle))*1.6 if moving else 0)
	var lean=drive*0.044
	hero(x+drive,y,moving,cycle,lean)
	var angle=-0.38
	var reach=0.0
	var sweep=0.0
	match t:
		0:
			sweep=[-1.2,0.62,-0.83,0.0,-1.52][step]
			angle+=sweep*wind+[0.39,0.11,0.57,0.32,0.63][step]*thrust
			reach=5*thrust if step==3 else 0
		2:
			angle=-0.06-wind*(0.42 if heavy else 0.11)
			reach=thrust*[3,6,9][step]-wind*9
		3:
			sweep=[-0.96,1.15,-1.4][step]
			angle=sweep*wind
			if heavy and !moving:
				angle=-TAU*lead if !after else 0.4*thrust
			reach=thrust*7
		4:
			angle=[-0.05,0.24,0.9,-0.69][step]*wind-0.3*thrust
			reach=thrust*(13 if heavy else 10)-wind*3
		5:
			angle=0.04*sin(time*40)
			reach=thrust*[4,7,9][step]
	if moving:
		angle=-0.44+0.09*cos(cycle)
	var hand=Vector2(x+drive+6+reach,y-11+sin(angle)*2)
	if t==3:
		hand.y-=5
	elif t==0:
		angle=minf(angle,0.32)
	if thrust>0.05:
		var steel=t==0 and w.mat==1
		var tint=Color("73ecff") if steel else ui.COLORS[w.q]
		var tone=Color(gold if heavy else tint,thrust*0.75)
		if t in [0,3] and sweep:
			if steel:
				var power=mini(g.level(w),3)
				draw_arc(hand,20+power,angle+sweep,angle,18,Color(tint,0.32*thrust),5+power*2)
				draw_arc(hand,23+power*2,angle+sweep,angle,18,Color("e0ffff",thrust),1.2)
			for i in 3:
				draw_arc(hand,18+i*2,angle+sweep*(1.0-i*0.17),angle,18,tone,1.1)
		else:
			for i in 4:
				var p=hand+Vector2(0,i*2-3)
				draw_line(p-Vector2(thrust*(10+i),0),p+Vector2(12,0),tone,0.75)
		if heavy and after:
			for i in 10:
				var d=Vector2((i-4.5)*recover*4,-sin(recover*PI)*(2+i%4))
				box(x+17+d.x,floor_y+d.y,2,1,tone)
	draw_set_transform(hand*scale_px,angle,Vector2.ONE*scale_px)
	blade(t,ui.COLORS[w.q],w.mat,w.has("star"),true)
	if t==3:
		draw_set_transform((hand+Vector2(-3,2))*scale_px,-angle-0.54,Vector2.ONE*scale_px*0.86)
		blade(t,ui.COLORS[w.q],w.mat,w.has("star"),true)
	if t==5:
		for i in 4:
			box(6+i*4,sin(time*(52 if heavy else 28)+i)*3,3,1,gold)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*scale_px)

func hero(x,y,moving=false,cycle=0.0,lean=0.0):
	box(x-10,59 if moving else y-1,20,2,"291b4077")
	draw_set_transform((Vector2(x,y)+Vector2(-12,-28).rotated(lean))*scale_px,lean,Vector2.ONE*scale_px*2)
	var body=["000111110000","001222221110","012233222210","012112211100","121551555100","011551551100","001555555100","111444441000","144166671100","110167675100","001666661000","001774771000","001110111000","011110111100"]
	if moving:
		body.resize(12)
		for side in [-1,1]:
			var phase=cycle+PI if side<0 else cycle
			var step=fposmod(phase,TAU)/PI
			var foot=roundi(8.5-7.0*step if step<1 else 1.5+7.0*smoothstep(1,2,step))
			var lift=roundi(maxf(0,-sin(phase))*2)-(60-y)*0.5
			box((foot+5)*0.5,11,2,2,ink)
			box(foot,12-lift,3,2,ink)
			box(foot+1,12-lift,1,1,"b04b36")
	sprite(0,0,body,[ink,"b04b36","ff9951","ef4244","ffdb9c","387c9b","ffd15f"])
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*scale_px)

func blade(t,color,mat,star=false,single=false):
	var length=[22,26,32,15,9,18][t]
	var h=[2,4,1,2,4,4][t]
	var steel=t==0 and mat==1
	if steel:
		h=3
		length=24
		box(4,-6,3,13,"699dda")
	box(-3,-1,9,3,"995443")
	box(3,-h-2,2,h*2+5,gold)
	var tones=preload("res://item_icon.gd").TONES
	var accent=Color(tones[mat%tones.size()])
	if mat>1:
		box(2,-2,4,4,accent)
	for i in length:
		var r=h if t!=5 else 4-i/5
		if t==2 and i>22:
			r=3
		if i>=length-3:
			r=mini(r,length-i)
		if star:
			var hue=fposmod(i/float(length)-time*0.65,1)
			box(5+i,-r-2,1,r*2+5,Color(color,0.28))
			box(5+i,-r-1,1,r*2+3,color)
			box(5+i,-r,1,r*2+1,Color.from_hsv(hue,0.83,1))
			box(5+i,0,1,1,Color.from_hsv(hue,0.32,1))
			if i%4==1:
				box(5+i,-r-2-fposmod(time*9+i,7),1,1,Color.from_hsv(hue,0.45,1))
			continue
		box(5+i,-r,1,r*2+1,color)
		box(5+i,0,1,r,"ffffff" if t!=5 or (i+int(time*40))%4 else "765993")
		if steel and i<length-5:
			box(5+i,-1,1,1,"6186ba")
		elif mat>1 and i<length-3:
			box(5+i,0,1,1,accent)
			if mat in [5,8] and i%5==1:
				box(5+i,-r-1,2,2,accent)
	if star:
		box(5+length,-1,1,3,color)
	if t==3 and !single:
		box(0,5,14,2,color)
		if star:
			for i in 12:
				box(i+1,5,1,1,Color.from_hsv(fposmod(i/12.0-time,1),0.8,1))

func sparks(x,y,p,color):
	for i in 24:
		var v=Vector2.from_angle(i*2.4)*p*(10+i)
		box(x+v.x,y+v.y,1+i%2,1+i%2,color)

func hearth(x):
	box(x-16,0,32,62,"100f1f")
	for j in 8:
		for i in 3:
			var bx=x-14+i*10
			box(bx,j*6,9,5,["514050","4a3744","392e3c"][(i+j*2)%3])
			box(bx,j*6+4,9,1,"302332")
	for i in 2:
		box(x-19,14+i*4,38,4,"2c202c")
		box(x-18,14+i*4,36,2,"855244")
	box(x-19,23,38,36,"30202c")
	for j in 6:
		for side in [-1,1]:
			box(x+side*16-3,23+j*6,6,5,"74413b")
			box(x+side*14-1,23+j*6,2,5,"b05c3c")
	box(x-13,25,26,31,"40182b")
	box(x-11,22,22,6,"40182b")
	box(x-13,35,26,21,"902631")
	for i in 25:
		var h=11+sin(i*0.52+time*6)*4+sin(time*9-i*0.94)*3+7*sin(i*PI/24)
		var fx=x-12+i
		for k in 3:
			var rise=round(h*[1,0.68,0.35][k])
			box(fx,54-rise,1,rise,["ee4920","ff941c","ffea75"][k])
	box(x-20,54,40,9,"211b2b")
	box(x-20,54,40,2,"e6803b")
	for i in 10:
		box(x-19+4*i,52,3,2,"562435")
	for i in 19:
		var f=fposmod(time*(0.44+i%5*0.07)+i*0.37,1)
		box(x+sin(i*39+f*4)*12,51-32*f,1,1,Color("ffec75",1-f))
	for i in 24:
		draw_circle(Vector2(x,46),10+i+sin(time*8),Color(1,0.33,0.04,0.012+0.003*sin(time*11)))

func smith(mid):
	var active=kind=="工序"
	var p=fmod(ui.timer/ui.duration*ui.strokes,1) if active else fmod(time*0.68,1)
	var hit=smoothstep(0.38,0.62,p)-smoothstep(0.77,1.0,p)
	var reach=minf(48,mid*0.68)
	box(0,0,width,80,"151324")
	for j in 11:
		for i in int(width/14)+2:
			var bx=i*14-j%2*7
			box(bx,j*6,13,5,["262037","322639","302336","291f31"][(i*7+j*j)%4])
			box(bx,j*6,12,1,"392c40")
	for i in range(-ceili(mid/56),ceili(mid/56)+1):
		var bx=mid+i*56+24
		box(bx,0,7,63,"160f20")
		box(bx+1,0,4,60,"462332")
		box(bx+1,0,1,60,"784137")
	for j in 4:
		box(0,61+j*5,width,4,["482939","352436","2b2031","211a2d"][j])
		for i in int(width/28)+2:
			box(i*28-j%2*14,61+j*5,1,4,"1e1523")
	box(0,4,width,6,"150f1b")
	box(0,4,width,2,"694039")
	for side in [-1,1]:
		for i in range(1,ceili(mid/58)+1):
			var cx=mid+side*(i*58+13)
			for j in 8:
				draw_rect(Rect2(cx-j%2,7+j*2,3,4),Color("706073"),false,0.8)
			box(cx-4,23,10,12,"201426")
			box(cx-2,25,6,8,"e86a2c")
			box(cx,26,2,6,"ffefa1")
			draw_circle(Vector2(cx+1,29),13,Color("ff842824"))
	hearth(mid-reach)
	for i in 3:
		var dx=mid-9+i*6
		for j in 3+i%2:
			draw_rect(Rect2(dx,8+j*2,2,4),Color("68637a"),false,0.8)
		box(dx,14+i%2*2,2,3,"b2704a")
		box(dx-1,17+i%2*2,4,1,"938998")
		box(dx-1,18+i%2*2,1,2,"68637a")
		box(dx+2,18+i%2*2,1,2,"68637a")
	var rack=mid+reach
	box(rack-16,15,32,29,"171324")
	for j in [21,34]:
		box(rack-17,j,34,4,"4d2c34")
		box(rack-17,j,34,1,"a36145")
	for i in 4:
		var bx=rack-12+8*i
		var by=13+int(i%2)*3
		box(bx,by,2,7,"bf7043")
		box(bx-1,by,4,1,"ffbf69")
		box(bx,by+3,2,1,"753d3a")
		box(bx-3,by+6,8,2,gold)
		box(bx-1,by+8,4,17,"69648a")
		box(bx-1,by+8,1,16,"bac7db")
		box(bx,by+25,2,2,"898fae")
		box(bx+2,by+8,1,15,"434263")
		box(bx,by+8+fposmod(time*6+i*4,15),1,2,"c9e2ed")
	box(rack-16,51,38,13,"211624")
	box(rack-16,51,38,2,"8e5040")
	for i in 6:
		var bx=rack-12+i%3*9+int(i/3.0)*3
		var by=48-int(i/3.0)*3
		box(bx,by,8,3,"575675")
		box(bx+1,by,6,1,"ac9aa6")
	for i in 6:
		box(mid-23+i*2,65+i,48-i*4,1,"150e20")
	var lean=-0.08+hit*0.22
	hero(mid-17+hit*2,64+hit*2,false,0,lean)
	var angle=-1.84+hit*1.88
	var hand=Vector2(mid-13+hit*2,45+hit*1.4)
	draw_set_transform(hand*scale_px,angle,Vector2.ONE*scale_px)
	box(-4,-2,23,4,"442336")
	box(-4,-1,23,2,"d48142")
	box(12,-5,10,10,"161122")
	box(13,-5,8,9,"636581")
	box(13,-5,8,2,"c2cee5")
	box(14,-3,1,5,"969eb8")
	box(19,-3,2,6,"3c3e58")
	box(16,-2,2,2,"464460")
	box(13,3,8,1,"ffad5d")
	box(-2,-2,5,5,"ee9a62")
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*scale_px)
	var y=52+int(p>0.61 and p<0.71)
	box(mid-1,60,20,10,"522938")
	box(mid,62,18,2,"995738")
	for i in 5:
		box(mid+2+i*3,65,1,5,"743533")
	box(mid-2,67,22,2,"30202d")
	box(mid-1,67,20,1,"665169")
	box(mid-6,y,29,3,"a4b5cc")
	box(mid-6,y,29,1,"ffe3ab")
	box(mid-3,y+3,23,2,"706785")
	box(mid+2,y+5,12,6,"484566")
	box(mid+2,y+5,2,6,"b06c53")
	box(mid-1,y+10,18,3,"8092ac")
	var progress=ui.timer/ui.duration if kind=="工序" else 0.65
	var tint={"强化":Color("ff5347"),"调整":Color("6cfbdc"),"合成":Color("9cbcff")}.get(ui.op,gold) if active else gold
	if kind=="工序" and ui.op=="合成":
		for side in [-1,1]:
			box(mid+5+side*7*(1-progress),y-5,5,5,tint)
	elif kind=="工序" and ui.op=="解体" and p>0.61:
		for i in 6:
			box(mid+6+(i-3)*18*(p-0.61),y-3-i*7*(p-0.61),3,2,"deebff")
	else:
		box(mid-1,y-2,9+progress*12,2,"ff6c23")
		box(mid,y-2,7+progress*12,1,"fff39e")
		for i in 12:
			draw_circle(Vector2(mid+6,y),2+i,Color(1,0.38,0.04,0.014+0.014*hit))
		box(mid-4,y+1,17,1,"d48b65")
	if p>0.61:
		var age=(p-0.61)/0.39
		for i in 21:
			var v=Vector2.from_angle(-0.25-i*2.61/21)*age*(12+i*1.1)
			box(mid+6+v.x,y-2+v.y+10*age*age,1+i%2,1,Color(tint,1-age*age))
		if active and ui.op in ["强化","调整"]:
			draw_arc(Vector2(mid+6,y-2),90*(p-0.61),0,TAU,40,tint,1)
	if kind=="工序" and ui.duration-ui.timer<0.08:
		box(0,0,width,80,"fff4caac")

func prize(mid):
	var w=ui.s.bag[ui.selected]
	var color=ui.COLORS[w.q]
	var t=ui.timer
	if w.q>=2 and t<1.2:
		box(0,0,width,80,"fff9ca" if t>=0.8 else "080815")
		if t>0.4:
			for i in 18:
				box(mid+sin(i)*2,i*5,1,5,gold)
		return
	var center=Vector2(mid,40)
	for i in 18:
		var v=Vector2.from_angle(i*TAU/18+time*0.4)
		draw_line(center+v*10,center+v*39,Color(color,0.2),1)
	if w.q>=2 and t>=1.8:
		for r in ([22,27,33,36] if w.q==3 else [30,33]):
			draw_arc(center,r,0,TAU,64,color,0.6)
	sparks(mid,40,1+sin(time)*0.18,gold if !w.q else color)
	var angle=-0.85+maxf(0,ui.duration*0.6-t)*5
	draw_set_transform((center+Vector2(0,2*sin(time*3))-Vector2.from_angle(angle)*19)*scale_px,angle,Vector2.ONE*scale_px*1.5)
	blade(w.type,color,w.mat,w.has("star"))

func night_market(mid):
	box(0,0,width,80,"100f2a")
	for i in 68:
		box(i*41%int(width),i*17%46,1,1,"ccc3fa")
	draw_circle(Vector2(mid+90,18),11,Color("fff1b9"))
	draw_circle(Vector2(mid+95,15),10,Color("100f2a"))
	for i in range(0,int(width)+20,19):
		box(i,23+i%21,18,54,"242043")
		box(i+4,40+i%13,4,6,"a56657")
	box(0,65,width,15,"31203b")
	box(mid-53,7,106,58,"24192e")
	for i in 15:
		box(mid-60+8*i,5,8,12+int(i%2)*3,"79426f" if i%2 else "462951")
		box(mid-60+8*i,17+int(i%2)*3,8,2,gold)
	for side in [-1,1]:
		var x=mid+side*47
		box(x-2,18,4,47,"6b3540")
		box(x-6,23,12,15,"eb7347")
		box(x-4,24,8,13,"ffd178")
		box(x-7,22,14,2,ink)
		box(x-7,38,14,2,ink)
	box(mid-48,56,96,10,"8a4739")
	box(mid-50,54,100,3,"de9156")
	for i in 8:
		box(mid-7-i,24+i*3,14+i*2,4,"734878")
	box(mid-11,35,22,10,ink)
	for side in [-1,1]:
		box(mid+side*5-1,38,3,2,gold)
	for x in [mid-30,mid+29]:
		box(x-7,42,14,12,"c4804c")
		box(x-1,42,2,12,"ffe290")
		box(x-7,46,14,2,"ffe290")
		box(x-2,45,4,4,"cc414b")
	for i in 14:
		box(mid-40+i*6,54-fmod(time*6+i*17,28),1,1,gold)
