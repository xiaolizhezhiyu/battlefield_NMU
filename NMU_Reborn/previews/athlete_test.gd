extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var scene=Node3D.new()
	root.add_child(scene)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-40,35,0)
	sun.light_energy=1.4
	sun.shadow_enabled=true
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
	cam.position=Vector3(0,1.14,2.65)
	cam.look_at(Vector3(0,.87,0))
	cam.fov=46
	var deck=MeshInstance3D.new()
	deck.mesh=PlaneMesh.new()
	deck.mesh.size=Vector2(28,28)
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("819094")
	deck.material_override=mat
	scene.add_child(deck)
	var runners=[]
	for i in 4:
		var r=load("res://src/athlete.gd").new()
		scene.add_child(r)
		r.setup(i%2,3+i)
		r.position=Vector3((i-1.5)*.88,0,0)
		r.rotation.y=[PI,PI+.56,.14,PI*1.52][i]
		r.pose(1.3,5.4 if i%2==1 else 0.,false)
		runners.append(r)
	for j in 2:
		for i in 6:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://previews/athlete"+str(j)+".png")
		if j==0:
			cam.position=Vector3(0,2.85,2.9)
			cam.look_at(Vector3(0,0,0))
			mat.albedo_color=Color("3e96a8")
			for i in 4:
				runners[i].rotation.y=PI+.2
				runners[i].position.x=(i-1.5)*1.28
				runners[i].pose(.07+i*PI*.5,3.,true)
	quit()
