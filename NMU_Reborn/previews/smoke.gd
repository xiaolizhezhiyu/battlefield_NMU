extends SceneTree
var g
func _initialize():call_deferred("run")
func shot(n):
	for i in 6:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://previews/"+n+".png")
	print(n," ",g.state,"  ",g.camera.position," fps ",Engine.get_frames_per_second())
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await shot("deployment")
	g.deploy()
	g.dive=.76
	await shot("descent")
	g.dive=1.
	await shot("firstperson")
	g.third_person=true
	await shot("third")
	g.third_person=false
	g.role=1
	g.pos=g.SITES[2]+Vector2(1,2)
	await process_frame
	g.action()
	await shot("capture")
	for i in 480:g._match(.05)
	print("claims ",g.claims," controls ",g.control_side," tickets ",g.points)
	await shot("bridge")
	g.timer=.001
	await shot("results")
	g.restart()
	g.open_map(true)
	await shot("tour")
	for i in 6:
		g.selected=i
		g.deploy()
		g.dive=1.
		await shot("campus"+str(i))
		g.redeploy()
	g.open_map(false,false)
	await shot("return")
	g.shutdown()
