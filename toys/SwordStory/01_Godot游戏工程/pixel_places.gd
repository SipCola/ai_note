extends Control

const DARK="201c35"
const SUN="ffcd68"
const LIGHT="fff0b2"
var canvas_height=128
var clock=0.0
var frame_id=-1

func _process(dt):
	clock+=dt
	if int(clock*10)!=frame_id:
		frame_id=int(clock*10)
		queue_redraw()

func px(x,y,w,h,c):
	if w<=0 or h<=0:
		return
	var rect=Rect2(round(x),round(y),round(w),round(h)).intersection(Rect2(0,0,192,canvas_height))
	if rect.has_area():
		draw_rect(rect,Color(c))

func disc(x,y,w,h,c):
	for j in range(-h,h+1):
		var span=roundi(w*sqrt(1-pow(j/(h+0.35),2)))
		px(x-span,y+j,span*2+1,1,c)

func water(horizon,height):
	px(0,horizon,192,height,"22476a")
	for i in 320:
		var x=fposmod(71*i+clock*(2+i%3),192)
		var y=horizon+(i*43+i*i*7)%height
		px(x,y,2+i%7,1,"356588" if i%5 else "488aa2")
		if sin(clock*3+i)>0.95:
			px(x,y,3,1,"94dace")

func pine(x,y,autumn=false):
	var a="b55842" if autumn else "286054"
	var b="ef9248" if autumn else "55a36b"
	px(x-1,y-5,3,6,DARK)
	for i in 2:
		var top=y-7-i*4
		for j in 4:
			px(x-j-1,top+j-1,3+j*2,3,DARK)
		for j in 4:
			px(x-j,top+j,2*j+1,1,a)
			px(x-j,top+j,1+j*0.6,1,b)

func peak(x,y,h,snow=false):
	for i in h:
		var w=floori(i*0.78)
		px(x-w-1,y-h+i,2*w+3,2,DARK)
	for i in h:
		var w=floori(i*0.78)
		px(x-w,y-h+i,2*w+1,1,"566089" if snow else "534564")
		px(x-w,y-h+i,w+1,1,"9cbfd5" if snow else "93738a")
		if i<h*0.4:
			px(x-w,y-h+i,w+1,1,"fff0d5")
			px(x+1,y-h+i,w,1,"b8cde1")

func cabin(x,y,tone):
	px(x-6,y-8,13,9,DARK)
	px(x-5,y-6,11,6,"d08b5f")
	px(x-1,y-4,3,5,DARK)
	px(x-4,y-4,2,2,LIGHT)
	for i in 5:
		px(x-i-4,y-12+i,9+2*i,3,DARK)
	for i in 5:
		px(x-i-3,y-11+i,7+2*i,1,tone)
	px(x-3,y-11,7,1,SUN)

func island(points):
	draw_set_transform(Vector2.ZERO,0,size/Vector2(192,128))
	water(0,128)
	for layer in 6:
		for y in range(5,117):
			var spread=83*sqrt(maxf(0,1-pow((y-61)/56.0,2)))
			var l=94-spread+6*sin(y*0.17)+3*cos(y*0.43)
			var r=96+spread+7*sin(y*0.13)-4*cos(y*0.37)
			var d=[5,3,1,0,-1,-3][layer]
			px(l-d,y+[3,4,5,3,1,0][layer],r-l+2*d,2,["5198aa","172b47","473043","976047","d3a659","599462"][layer])
	for pos in [[55,23,21,15,"77638a"],[112,23,28,16,"a3cad2"],[155,45,25,15,"965058"],[150,85,22,16,"546082"],[33,60,19,15,"b97748"]]:
		disc(pos[0],pos[1],pos[2],pos[3],pos[4])
	for i in 170:
		var x=23+i*37%145
		var y=13+i*57%94
		if pow((x-94)/74.0,2)+pow((y-61)/49.0,2)<1:
			px(x,y,2+i%4,1,"23355044")
	for y in range(28,125):
		var x=118+7*sin(y*0.105)-maxf(0,y-72)*0.46
		px(x-4,y,9,1,"346070")
		px(x-3,y,6,1,"4da5b1")
		if (y+frame_id)%8==0:
			px(x-2,y,3,1,"b0efdf")
	var anchors=[]
	for p in points:
		anchors.append(p*Vector2(192,128)-Vector2(0,2))
	for edge in [[0,1],[1,2],[2,4],[4,5],[5,6],[6,3],[3,0],[7,0],[7,2],[7,6]]:
		for j in 38:
			var t=j/38.0
			var v=anchors[edge[0]].lerp(anchors[edge[1]],t)+Vector2(2,4)*sin(t*TAU)
			px(v.x,v.y,3,3,"a77951")
			px(v.x,v.y,2,2,"ffd48c")
	for pos in [[35,78],[46,68],[52,73],[55,58],[65,61],[68,48],[85,35],[94,36],[74,97],[82,103],[132,59],[139,63],[128,95],[49,101],[58,105],[62,99]]:
		pine(pos[0],pos[1])
	for i in 8:
		var x=anchors[i].x
		var y=anchors[i].y
		match i:
			0:
				cabin(x,y,"d35941")
				for j in 4:
					var u=Vector2.from_angle(clock*0.8+j*PI/2)
					for k in 10:
						px(x+u.x*k,y-7+u.y*k,2 if k>4 else 1,2 if k>4 else 1,LIGHT)
			1:
				for j in 5:
					pine(x-10+j*5,y-j%2*5,true)
			2,4:
				for side in [-1,1]:
					peak(x+side*9,y,11,i==4)
				peak(x,y,17,i==4)
				if i==2:
					for k in 3:
						disc(x+6*k-6,y-4,2,4+k%2*3,"ce91fe")
						px(x+6*k-7,y-6,1,4,LIGHT)
			3:
				disc(x,y,13,10,"4d4964")
				disc(x,y,7,7,DARK)
				px(x-11,y-1,23,3,"4794aa")
				px(x-5+sin(clock)*3,y,8,1,"a2fafa")
			5:
				peak(x,y,16)
				px(x-5,y-16,11,3,"ff6331")
				for j in 13:
					px(x+sin(j*0.6)*2,y-15+j,3,1,SUN)
					px(x+j%5-2,y-17-fposmod(j*7+clock*6,10),1,1,"ff8245")
			6:
				for j in [-9,0,9]:
					px(x+j-3,y-12,6,13,DARK)
					px(x+j-2,y-11,3,10,"919aba")
					px(x+j-4,y-13,8,3,"c6c8dc")
				disc(x,y-15+sin(clock*2),2,4,SUN)
			7:
				cabin(x-9,y,"cc5541")
				cabin(x+9,y,"c04543")
				cabin(x,y-5,"f1833c")
	draw_set_transform(Vector2.ZERO)

func shopfront(x,y,id):
	var dark=["85344a","344073","4f3067","663348"][id]
	var roof=["d9563f","437cc1","9256bd","328775"][id]
	var trim=["ff9960","80c5ef","da89cc","70ce96"][id]
	disc(x,y,31,4,"68464a77")
	px(x-24,y-24,49,25,DARK)
	px(x-22,y-21,45,20,"a56349")
	px(x-21,y-20,42,16,"e8ad70")
	for k in [-22,-9,8,20]:
		px(x+k,y-22,3,22,"553245")
		px(x+k,y-20,1,17,"9d5741")
	for side in [-1,1]:
		var a=x+side*15
		px(a-4,y-16,9,11,DARK)
		for j in [-3,1]:
			px(a+j,y-15,3,8,"fa933d")
			px(a+j,y-11,3,4,LIGHT)
		px(a-5,y-10,11,1,"563448")
		px(a-5,y-6,11,2,"703e37")
	px(x-7,y-16,15,16,DARK)
	px(x-5,y-14,11,14,"754035")
	for j in 4:
		px(x-4+3*j,y-13,1,12,"af603d")
	px(x+2,y-7,2,2,SUN)
	if id==0:
		px(x-5,y-14,11,14,DARK)
		for j in 10:
			var h=6+3*sin(clock*9+j*1.2)
			px(x-5+j,y-2-h,1,h,"ff602a")
			px(x-5+j,y-2-h/2,1,h/2,SUN)
		px(x-19,y-41,6,12,DARK)
		px(x-20,y-42,8,3,"67536c")
		for j in 3:
			var p=fposmod(clock*0.4+j*0.33,1)
			disc(x-16+p*6,y-44-p*10,2+j,2,Color("ffe4cb",1-p))
	if id==1:
		for side in [-1,1]:
			var a=x+side*21
			px(a-5,y-34,11,30,DARK)
			px(a-4,y-33,9,29,"d6bd91")
			px(a-2,y-28,5,17,dark)
			for j in 10:
				px(a-floor(j*0.7),y-43+j,1+2*floor(j*0.7),2,roof)
			px(a,y-46,1,4,SUN)
	for j in 13:
		var w=17+j
		px(x-w-1,y-35+j,2*w+3,4,DARK)
	for j in 13:
		var w=17+j
		px(x-w,y-34+j,2*w+1,2,roof if j%4!=3 else dark)
		px(x-w,y-34+j,2,1,trim)
		if j%4==0:
			for k in 6:
				px(x-15+k*6,y-34+j,4,1,trim)
	px(x-18,y-35,37,2,trim)
	for k in [-1,1]:
		px(x+18*k,y-21,2,3,SUN)
		px(x+19*k,y-20,1,2,LIGHT)
	if id==2:
		for j in 9:
			var a=x-27+j*6
			px(a,y-22,6,6,dark if j%2 else roof)
			px(a+1,y-16,4,1,SUN)
		px(x-24,y-5,48,6,"633844")
		for j in 7:
			var a=x-19+j*6
			px(a,y-9,4,4,["8ef0cb","ed73ac","80ccff"][j%3])
			px(a+1,y-11,2,3,LIGHT)
	px(x-8,y-32,17,14,DARK)
	px(x-7,y-31,15,12,"56344a")
	px(x-6,y-31,13,1,SUN)
	match id:
		0:
			for j in 8:
				px(x-4+j,y-22-j,2,2,SUN)
			for j in 6:
				px(x-1+j,y-30+j,3,3,"d6dbe1")
		1:
			for j in 11:
				px(x-5+j,y-27+int(abs(j-5)<2),1,6,LIGHT)
			px(x,y-27,1,7,"b96c45")
		2:
			disc(x,y-24,4,4,"c069d9")
			px(x-1,y-29,3,4,"ffaad8")
			px(x-2,y-24,2,2,LIGHT)
		3:
			for j in 10:
				for side in [-1,1]:
					px(x+side*(j-5),y-30+j,2,2,LIGHT if j<7 else SUN)

func village(bounds,tall,points):
	var h=288 if tall else 128
	draw_set_transform(bounds.position,0,bounds.size/Vector2(192,h))
	px(0,0,192,h,"4d89bc")
	canvas_height=h
	var horizon=91 if tall else 39
	for j in 6:
		px(0,horizon-j*6,192,6,Color("9fe3dc").lerp(Color("4d89bc"),j/5.0))
	for i in 9:
		var x=fposmod(67*i-clock*1.1,240)-24
		var y=5+i*19%(horizon-9)
		px(x-13,y,28,3,"faecd5")
		px(x-7,y-3,12,4,"faecd5")
		px(x-12,y+3,32,1,"bce2de")
	for j in 9:
		peak(j*25,horizon,14+j%3*5,true)
	px(0,horizon,192,h-horizon,"6b9e5e")
	var river=points[2].y+11
	px(87,horizon,19,river-horizon,"d9a669")
	for i in [0,2]:
		px(0,points[i].y-3,192,11,"d9a669")
	for i in 160:
		px(i*47%192,horizon+i*37%int(river-horizon),3,1,"ffe6a558")
	for j in 18:
		pine(j*12,horizon+6+j%2*3)
	for side in [6,181]:
		for j in 6:
			pine(side+j%2*4,horizon+10+j*11,j%3==0)
	water(river,h-int(river))
	px(0,river-4,192,6,"674451")
	px(0,river-5,192,3,"96bd63")
	for j in 80:
		var a=15+j*37%161
		var b=points[0].y+14+j*13%int(points[2].y-points[0].y-15)
		if abs(a-96)>17:
			px(a,b,3,1,"416353")
			px(a+1,b-1,1,1,[SUN,"fe8780","eeefac"][j%3])
	for j in 4:
		shopfront(points[j].x,points[j].y,j)
	var fy=(points[0].y+points[2].y)*0.5
	for side in [-1,1]:
		var x=96+side*23
		px(x-2,fy-9,5,14,DARK)
		px(x,fy-8,1,12,"a06243")
		px(x-4,fy-12,9,7,DARK)
		px(x-2,fy-11,5,5,SUN)
		px(x-1,fy-10,2,4,LIGHT)
		px(x-3,fy-13,7,1,"b57749")
	disc(96,fy,13,6,"51435b")
	disc(96,fy-2,13,5,"dfc49d")
	disc(96,fy-2,10,3,"459bc1")
	px(94,fy-13,5,10,"878198")
	px(90,fy-13,13,3,"f4d99c")
	for side in [-1,1]:
		for j in 11:
			px(96+side*(3+j*0.48),fy-13+j*j*0.1,2,2,"88ecf9" if (j+frame_id)%4 else LIGHT)
	if tall:
		for side in [0,191]:
			for j in 12:
				disc(side,river+j*8,38+int(sin(j)*12),11,"438768")
				pine(side+cos(j)*14+10,river+j*8)
		for j in 12:
			px(83,river+j*4,27,3,"b7724b")
			px(83,river+j*4,27,1,"edb169")
			if j%3==0:
				for x in [82,107]:
					px(x,river+j*4-2,4,7,DARK)
					px(x,river+j*4-2,4,2,SUN)
		disc(128,river+45,11,3,"172c48")
		px(120,river+40,18,5,"995240")
		px(118,river+39,22,2,"e0a160")
		px(127,river+20,1,20,DARK)
		for i in 15:
			px(128,river+21+i,1+i*0.65,1,"ffe3ae")
			px(126-i*0.42,river+21+i,1+i*0.42,1,"e57951")
	draw_set_transform(Vector2.ZERO)
