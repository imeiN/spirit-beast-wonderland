extends Control
var symbol=""
func _draw():
	var c=size*.5
	var ink=Color("ffda88")
	match symbol:
		"日":
			draw_circle(c,30,ink)
			for i in 12:
				var d=Vector2.UP.rotated(i*PI/6)
				draw_line(c+d*38,c+d*51,ink,6,true)
		"月":
			draw_circle(c,44,ink)
			draw_circle(c+Vector2(20,-14),38,Color("153c45"))
		"山":
			for i in [-1,0,1]:
				var x=i*30
				draw_polyline(PackedVector2Array([c+Vector2(x-29,31),c+Vector2(x,-48+abs(i)*29),c+Vector2(x+29,31)]),ink,7,true)
			draw_line(c+Vector2(-61,31),c+Vector2(61,31),ink,7,true)
		"水":
			for i in [-1,0,1]:
				var points=PackedVector2Array()
				for x in 95: points.append(c+Vector2(x-47,8*sin(x*.108)+i*25))
				draw_polyline(points,ink,6,true)
