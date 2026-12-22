extends Control
var vector=Vector2.ZERO
var owner_index=-1
func _draw():
	var c=size*.5
	draw_circle(c,94,Color("12334977"))
	draw_arc(c,94,0,TAU,64,Color("fff8dabb"),4,true)
	for i in 4:
		var d=Vector2.UP.rotated(i*PI/2)
		draw_circle(c+76*d,5,Color("fffde7"))
	draw_circle(c+vector*59+Vector2.DOWN*5,38,Color("15374877"))
	draw_circle(c+vector*59,38,Color("fffadf"))
	draw_circle(c+vector*59,28,Color("f3c76b"))

func _gui_input(event):
	if event is InputEventScreenTouch:
		if event.pressed and owner_index==-1: owner_index=event.index
		if owner_index==event.index:
			update_pad(event.position,event.pressed)
	elif event is InputEventScreenDrag and owner_index==event.index:
		update_pad(event.position,true)
	elif event is InputEventMouseButton and event.device!=-1 and event.button_index==1:
		update_pad(event.position,event.pressed)
	elif event is InputEventMouseMotion and owner_index<0 and event.button_mask&1 and event.device!=-1:
		update_pad(event.position,true)
	accept_event()

func update_pad(p,pressed):
	if not pressed: owner_index=-1
	vector=((p-size*.5)/68).limit_length() if pressed else Vector2.ZERO
	queue_redraw()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: update_pad(Vector2.ZERO,false)
