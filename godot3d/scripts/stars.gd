extends Control
var line=[]
func _draw():
	var rng=RandomNumberGenerator.new()
	rng.seed=806
	for i in 130:
		draw_circle(Vector2(rng.randf_range(14,size.x-14),rng.randf_range(12,size.y-12)),rng.randf_range(.5,2.2),Color("a3dfeab0"))
	for i in range(1,line.size()):
		draw_line(line[i-1],line[i],Color("fdd36544"),12,true)
		draw_line(line[i-1],line[i],Color("ffe799"),4,true)
