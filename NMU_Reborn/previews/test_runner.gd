extends SceneTree
func _initialize():call_deferred("run")
func run():
	var scene=Node3D.new()
	root.add_child(scene)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-40,35,0)
	sun.light_energy=2.1
	scene.add_child(sun)
	var e=WorldEnvironment.new()
	e.environment=Environment.new()
	e.environment.background_mode=Environment.BG_COLOR
	e.environment.background_color=Color("6e7f90")
	e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color=Color("d0e1ff")
	e.environment.ambient_light_energy=.71
	scene.add_child(e)
	var cam=Camera3D.new()
	scene.add_child(cam)
	cam.position=Vector3(0,1.14,2.6)
	cam.look_at(Vector3(0,1.,0))
	cam.fov=46
	var r
	for i in 3:
		r=load("res://src/runner.gd").new()
		scene.add_child(r)
		r.setup(i%2,i)
		r.position=Vector3(i-1,0,0)
		r.rotation.y=PI+i*1.19
		r.pose(1.3,4. if i==1 else 0.,false)
	for j in 2:
		for i in 6:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://previews/runner"+str(j)+".png")
		if j==0:
			r.make_view(cam,1)
			cam.fov=77
	quit()
