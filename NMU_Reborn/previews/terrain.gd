extends SceneTree
func _initialize():call_deferred("run")
func run():
	var w=load("res://src/park.gd").new()
	root.add_child(w)
	var cam=Camera3D.new()
	w.add_child(cam)
	var n=0
	for v in [Vector3(16,192,131),Vector3(1,2,60),Vector3(11,3,20)]:
		cam.position=v
		cam.look_at(Vector3(0,0,0) if n==0 else Vector3(0,5,-72))
		for i in 14:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://previews/world"+str(n)+".png")
		n+=1
	quit()
