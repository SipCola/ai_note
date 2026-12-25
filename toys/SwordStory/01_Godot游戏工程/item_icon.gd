extends Control

var kind
var index
var steel=false
var inscribed=false
var material_id=-1
var tint
const ELEMENTS=["80f071","ff6736","8ffbff","ffe963","ffba83"]
const TONES=["a4b4c6","83d7ff","cd8b52","65e8ce","9c9dfc","ff755e","b587dd","ffd577","d45683","887ac8","30e6cd","a0eaff","ff7a38","9874ff","ffcb68","ff533d"]
const ORE=["0000111000","0011223100","0124422310","1244222310","1222233321","0133333310","0011111100"]
const SHAPES={
	1:["0001111110","0014444411","0144444121","1222221331","1222221310","1333331100","0111111000"],
	2:["0000000010","0000100121","0000121210","0000012100","0111121000","0022210000","0012100000","0121000000"],
	3:["0000110000","0001221000","0012422100","0124422210","0124222310","0122223310","0013333100","0001111000"],
	5:["0110000110","0121111210","0142222310","0012223100","0013233100","0001331000","0000110000"],
	6:["0000111111","0011222310","1122223100","1231333100","1310131000","1100011000","1000001000"],
	10:["0001111000","0012442100","0124422310","1242233321","1223344221","0134422310","0012333100","0001111000"],
	11:["0000011000","0010124100","0121124210","0142124310","0142223310","0122233310","0012333100","0001111000"],
	12:["0001110000","0012321100","0122122310","0131422310","1234413321","1321423310","0132233100","0011111000"],
	13:["0000110000","0011221100","0123443210","1234444321","0123443210","0011221100","0000110000"],
	14:["0001111110","0014444411","0144444121","1224421331","1224421310","1334431100","0111111000"],
	15:["0000010000","0010011000","0121012100","0122122210","1222421210","1232443210","0124443100","0011111000"]
}

var prismatic=false

func _process(_dt):
	if prismatic:
		queue_redraw()
	else:
		set_process(false)

func _draw():
	var center=size/2
	if kind in ["武器","模具"]:
		if kind=="模具":
			draw_rect(Rect2(center-Vector2(24,21),Vector2(48,42)),Color("b57e54"))
			draw_rect(Rect2(center-Vector2(21,18),Vector2(42,36)),Color("553c3e"))
			tint=Color("ffcb69") if inscribed else Color("cda77b")
			if inscribed:
				draw_rect(Rect2(center+Vector2(12,-15),Vector2(6,6)),Color("ffc251"))
		var length=[14,15,18,10,7,11][index]
		var thick=[2,4,1,2,4,4][index]
		if steel:
			thick=3
			length=16
		var factor=1.35 if kind=="模具" else 1.8
		draw_set_transform(center,-0.8,Vector2.ONE*factor)
		draw_rect(Rect2(-12,-1,8,3),Color("d5814f"))
		draw_rect(Rect2(-6,-5,2,11),Color("ffd079"))
		for i in length:
			var h=thick
			if index==2 and i>=12:
				h=3
			if index==5:
				h=4-i/3
			h=mini(h,length-i)
			if prismatic:
				var hue=fposmod(i/float(length)-Time.get_ticks_msec()*0.00065,1)
				draw_rect(Rect2(-4+i,-h-1,1,h*2+3),tint)
				draw_rect(Rect2(-4+i,-h,1,h*2+1),Color.from_hsv(hue,0.86,1))
				draw_rect(Rect2(-4+i,0,1,1),Color.from_hsv(hue,0.28,1))
				continue
			draw_rect(Rect2(-4+i,-h,1,h*2+1),tint)
			draw_rect(Rect2(-4+i,-h,1,h),tint.lightened(0.45))
			if steel and i<length-4:
				draw_rect(Rect2(-4+i,0,1,1),Color("6186ba"))
		if index==3:
			draw_rect(Rect2(-8,6,12,3),tint)
		if material_id>1:
			draw_rect(Rect2(-7,-2,4,4),Color(TONES[material_id%TONES.size()]))
		return
	if index==45:
		for j in 9:
			var w=4+4*(4-abs(j-4))
			draw_rect(Rect2(center+Vector2(-w,j*4-18),Vector2(2*w,4)),Color("ff335b" if j<5 else "a91553"))
			draw_rect(Rect2(center+Vector2(-w,j*4-18),Vector2(w,4)),Color("ff966e" if j<5 else "e02a60"))
		draw_rect(Rect2(center-Vector2(6,10),Vector2(6,8)),Color.WHITE)
		return
	var color=Color(ELEMENTS[index-16] if index in range(16,21) else TONES[index%TONES.size()])
	if index in range(37,45):
		var rim=Color(["b6c2da","64deb2","bd86ff","ffc75e"][floori((index-37)/2.0)])
		draw_set_transform(center,0,Vector2.ONE)
		if index%2==1:
			draw_set_transform(center,-0.42,Vector2.ONE)
			draw_rect(Rect2(-20,-9,40,20),Color("10172d"))
			draw_rect(Rect2(-18,-7,36,16),rim.darkened(0.54))
			draw_rect(Rect2(-18,-7,36,10),rim)
			draw_rect(Rect2(-16,-6,31,2),rim.lightened(0.5))
			for j in 3:
				draw_line(Vector2(j*6-9,1),Vector2(j*6-5,-5),rim.darkened(0.3),2)
		else:
			for offset in [Vector2(0,-8),Vector2(-9,6),Vector2(9,6)]:
				draw_rect(Rect2(offset-Vector2(10,7),Vector2(19,15)),Color("0a0d1b"))
				draw_rect(Rect2(offset-Vector2(7,9),Vector2(14,8)),rim.darkened(0.45))
				draw_rect(Rect2(offset-Vector2(6,8),Vector2(9,3)),rim)
				draw_rect(Rect2(offset-Vector2(8,1),Vector2(7,6)),Color("404456"))
		return
	var palette=[Color.TRANSPARENT,Color("10172d"),color,color.darkened(0.4),color.lightened(0.55)]
	var shape=SHAPES[13] if index in range(16,21) else SHAPES.get(index,ORE)
	for y in shape.size():
		for x in shape[y].length():
			draw_rect(Rect2(center.x-20+x*4,center.y-16+y*4,4,4),palette[int(shape[y][x])])
