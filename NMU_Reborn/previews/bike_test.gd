extends SceneTree
const Bike=preload("res://src/bike.gd")
const Runner=preload("res://src/runner.gd")
func _initialize():
	call_deferred("test")
func picture(s):
	for i in 6:await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.save_png("res://previews/bike_"+s+".png")
func test():
	var env=WorldEnvironment.new()
	root.add_child(env)
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("a5b7c0")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("eaf9ff")
	env.environment.ambient_light_energy=.72
	var floor_mesh=MeshInstance3D.new()
	floor_mesh.mesh=PlaneMesh.new()
	floor_mesh.mesh.size=Vector2(25,25)
	floor_mesh.material_override=StandardMaterial3D.new()
	floor_mesh.material_override.albedo_color=Color("8b9390")
	root.add_child(floor_mesh)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-45,55,0)
	sun.shadow_enabled=true
	sun.light_energy=1.78
	root.add_child(sun)
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.fov=32.
	cam.position=Vector3(2.21,1.02,-.88)
	cam.look_at(Vector3(0,.56,0))
	var start_time=Time.get_ticks_msec()
	var runner=Runner.new()
	root.add_child(runner)
	runner.setup(0,0)
	var b=Bike.new()
	runner.add_child(b)
	b.setup(Color("1bc4bb"))
	runner._root.hide()
	b.ride(1.3,0.,0.)
	print("Bike + runner ready in ",Time.get_ticks_msec()-start_time," ms")
	await picture("side")
	runner._root.show()
	runner.cycle_pose(1.3,0.,0.)
	cam.position=Vector3(3.71,1.39,-.77)
	cam.look_at(Vector3(0,.84,0))
	await picture("rider")
	b.ride(2.8,.36,.23)
	runner.cycle_pose(2.8,.36,.23)
	cam.position=Vector3(-2.32,1.87,-2.74)
	cam.look_at(Vector3(0,.84,0))
	await picture("turn")
	var max_foot=0.
	var max_hand=0.
	for i in 120:
		var t=i*TAU/120.
		var steer=.58*sin(t*2.)
		var lean=.42*sin(t*2.)
		b.ride(t/1.51,steer,lean)
		runner.cycle_pose(t/1.51,steer,lean)
		for side in 2:
			var foot=runner._feet[side].global_transform*Vector3(0,-.11,-.068)
			var hand=runner._elbow[side].global_transform*Vector3(0,-.301,0)
			var grip=Bike.GRIP
			grip.x*=side*2-1
			max_hand=max(max_hand,hand.distance_to(b._fork.global_transform*(grip-Bike.STEM)))
			max_foot=max(max_foot,foot.distance_to(b._platforms[side].global_position))
	print("IK max error - foot ",max_foot," m, hand ",max_hand," m")
	runner.pose(0.,0.,false)
	assert(runner._root.position.is_equal_approx(Vector3(0,.94,0)))
	cam.fov=74.
	cam.position=Vector3(0,1.65,.113)
	cam.rotation=Vector3.ZERO
	runner.hide()
	b.make_view(cam)
	var meters=TAU/1.51
	for i in 92:
		await process_frame
		meters+=b.get_process_delta_time()*10.
		b.ride(meters,0.,0.)
	print("Speed for 10 m/s: ",b._gauge.text," km/h")
	assert(max_foot<.001 and max_hand<.001)
	await picture("view")
	quit()
