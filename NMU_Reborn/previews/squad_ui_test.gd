extends SceneTree
## Render the actual HUD from a frozen match while varying only member state.
func _initialize():call_deferred("run")

func shot(id):
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var output=root.get_texture().get_image()
	var err=output.save_png("res://previews/squad_"+id+".png")
	if err!=OK:quit(1)
	print("SQUAD_CAPTURE ",id,"  ",output.get_size())

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.audio.set_muted(true)
	g.state="play"
	g.timer=152.
	g.pos=g.base_point(0)
	g.yaw=-.03
	g.pitch=-.044
	g._walk(.03)
	g.order_time=12.5
	g.squad=2
	var blue=g.squad_members()
	if blue.size()!=3:quit(1);return
	blue[1].status.energy=2
	blue[2].status.energy=0
	blue[2].status.lock=4.34
	await shot("normal")
	g._set_side(1)
	g.pos=g.base_point(1)
	g.yaw=PI
	g._walk(.03)
	g.order_time=0.
	g.relay.local.energy=0
	g.relay.local.lock=5.
	var orange=g.squad_members()
	if orange.size()!=3:quit(2);return
	for m in orange:
		if g.units[m.id].team!=1:quit(3);return
	orange[1].status.help_slot=1
	orange[1].status.energy=2
	orange[2].status.energy=0
	orange[2].status.lock=4.3
	if not g.squad_members()[0].helping:quit(4);return
	if g.get("squad_spawn")!=null:g.squad_spawn=g.squad_members()[0].id
	await shot("helping")
	g.relay.local.energy=3
	orange[1].status.help_slot=0
	orange[2].status.energy=1
	await shot("orange")
	g.queue_free()
	await create_timer(.4).timeout
	print("SQUAD_UI_COMPLETE")
	quit()
