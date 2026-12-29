extends SceneTree
## Render-only UI fixtures. Never open sockets or record matches.
var g
var ui
var errors=0

func _initialize():call_deferred("run")

func verify(ok,description):
	if not ok:
		print("BAD ",description)
		errors+=1

func has_button(code):
	for a in ui.areas:
		if a[1]==code:return true
	return false

func shot(id):
	for j in 3:await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	verify(img.save_png("res://previews/sports_"+id+".png")==OK,id+" capture")
	print(id,"  ",ui.areas.map(func(a):return a[1]))

func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	ui=g.hud
	g.audio.set_muted(true)
	g.online=true
	await shot("room_local")
	for key in ["host","versus","join","fold"]:verify(has_button(key),key+" local room")
	g.link.mode=1
	g.link.ready_to_play=true
	g.link.versus=true
	g.link.teams={110:1,111:0,112:1}
	g.link.status="对抗房间    4 / 4"
	await shot("room_host")
	verify(has_button("solo"),"host may exit")
	verify(has_button("spot1") and not has_button("spot2"),"blue flags")
	g.link.mode=2
	g.link.snapshot={"started":true}
	g.link.status="已加入橙队"
	g._set_side(1)
	await shot("room_orange")
	verify(has_button("spot2") and not has_button("spot1"),"orange flags")
	verify(ui.owner(0)=="对方控制" and ui.owner(1)=="我方控制" and ui.owner(2)=="争夺中","status")
	verify(ui._allied(g.units[11]) and not ui._allied(g.units[0]),"teams")
	g.online=false
	ui.close_field()
	g.state="play"
	g.table_at_finish=[
		{"id":111,"role":1,"team":0,"outs":5,"saves":3,"caps":2,"score":876,"self":false},
		{"id":110,"role":0,"team":1,"outs":6,"saves":2,"caps":1,"score":728,"self":true},
		{"id":1,"role":2,"team":0,"outs":3,"saves":1,"caps":2,"score":650,"self":false},
		{"id":112,"role":0,"team":1,"outs":2,"saves":0,"caps":1,"score":480,"self":false}]
	g.pos=g.base_point(1)
	g.yaw=PI
	g.pitch=-.04
	g._walk(.04)
	g.timer=169.
	g.points=[168,205]
	await shot("orange_hud")
	var key=InputEventKey.new()
	key.keycode=KEY_TAB
	key.pressed=true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await shot("orange_table")
	key.pressed=false
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	g.relay.local.energy=0
	g.relay.local.lock=5.
	g.relay.next_spawn=1
	await shot("orange_rescue")
	verify(g.relay.next_spawn==0,"forbidden revival point")
	g.state="end"
	await shot("orange_result")
	verify(has_button("leave") and not has_button("reset"),"client waits for host")
	g.link.mode=1
	g.table_at_finish[1].self=false
	g.table_at_finish[2].self=true
	g.side=0
	await shot("host_result")
	verify(has_button("leave") and has_button("reset"),"host next match")
	g.link.mode=0
	g.link.versus=false
	g.link.teams.clear()
	g.link.snapshot={}
	await shot("local_result")
	verify(not has_button("leave") and has_button("reset"),"solo restart")
	print("SPORTS_HUD_ERRORS ",errors)
	g.queue_free()
	for j in 4:await process_frame
	quit(errors)
