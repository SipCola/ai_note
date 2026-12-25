extends Control

var target
var bubble
var phase=0.0
var frame

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	frame=StyleBoxFlat.new()
	frame.draw_center=false
	frame.set_corner_radius_all(10)
	frame.set_border_width_all(3)

func _process(dt):
	phase+=dt
	queue_redraw()

func _draw():
	if !is_instance_valid(target):
		return
	var r=target.get_global_rect().grow(4)
	r.position-=global_position
	var tint=Color(0.015,0.025,0.09,0.65)
	draw_rect(Rect2(0,0,size.x,r.position.y),tint)
	draw_rect(Rect2(0,r.end.y,size.x,size.y-r.end.y),tint)
	draw_rect(Rect2(0,r.position.y,r.position.x,r.size.y),tint)
	draw_rect(Rect2(r.end.x,r.position.y,size.x-r.end.x,r.size.y),tint)
	frame.border_color=Color("ffb546").lerp(Color("fff3bd"),0.5+0.5*sin(phase*5))
	draw_style_box(frame,r)
	var x=r.get_center().x
	var above=r.end.y+bubble.size.y+30>size.y
	var edge=r.position.y-18 if above else r.end.y+18
	bubble.position=Vector2(clampf(x-bubble.size.x/2,10,size.x-bubble.size.x-10),edge-bubble.size.y if above else edge)
	var tip=edge+(12+3*sin(phase*5))*(1 if above else -1)
	draw_colored_polygon(PackedVector2Array([Vector2(x-10,edge),Vector2(x+10,edge),Vector2(x,tip)]),Color("ffce76"))
