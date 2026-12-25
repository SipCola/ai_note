extends "res://pixel_places.gd"

const TALL_Y=[0.39,0.39,0.68,0.68]
const PLACES=[
	["星火锻造屋","锻造屋",0.245,0.44],
	["图书馆","图书馆",0.78,0.44],
	["黑市","黑市",0.245,0.86],
	["冒险图鉴","图鉴",0.78,0.86]
]
var ui
var areas=[]
var tags=[]
var bounds=Rect2()

func _ready():
	for place in PLACES:
		var visit=ui.go.bind(place[1])
		var area=Button.new()
		area.flat=true
		area.focus_mode=FOCUS_NONE
		area.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		for state in ["normal","pressed","hover"]:
			area.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		area.pressed.connect(ui.click.bind(visit,place[0]))
		add_child(area)
		areas.append(area)
		var tag=ui.btn(place[0],visit,self)
		tag.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		tag.add_theme_stylebox_override("normal",ui.style(Color("13172af5"),ui.GOLD))
		tag.add_theme_color_override("font_color",Color("fff0bf"))
		tag.add_theme_font_size_override("font_size",18 if ui.portrait else 20)
		tag.custom_minimum_size=Vector2(112,39)
		tags.append(tag)
	resized.connect(place_tags)
	place_tags()

func place_tags():
	var ratio=2.0/3 if ui.portrait else 1.5
	var w=minf(size.x,size.y*ratio)
	bounds.size=Vector2(w,w/ratio)
	bounds.position=(size-bounds.size)/2
	for i in tags.size():
		var tag=tags[i]
		var p=bounds.position+bounds.size*anchor(i)
		tag.size=tag.get_combined_minimum_size()
		tag.position=(p-tag.size/2).round()
		areas[i].size=bounds.size*Vector2(0.35,0.125 if ui.portrait else 0.29)
		areas[i].position=p-areas[i].size*Vector2(0.5,1)
	queue_redraw()

func anchor(i):
	return Vector2(PLACES[i][2],TALL_Y[i] if ui.portrait else PLACES[i][3])

func _draw():
	var points=[]
	for i in 4:
		points.append(anchor(i)*Vector2(192,288 if ui.portrait else 128)-Vector2(0,5))
	village(bounds,ui.portrait,points)
	draw_rect(bounds,Color("d9ac6a"),false,2)
