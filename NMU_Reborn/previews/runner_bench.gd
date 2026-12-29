extends SceneTree
func _initialize():call_deferred("run")
func run():
	var scene=Node3D.new()
	root.add_child(scene)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-40,35,0)
	sun.light_energy=2.1
	sun.shadow_enabled=true
	scene.add_child(sun)
	var cam=Camera3D.new()
	scene.add_child(cam)
	cam.position=Vector3(0,2.3,6)
	cam.look_at(Vector3(0,1.,0))
	var roster=[]
	var time=Time.get_ticks_msec()
	for i in 24:
		var r=load("res://src/runner.gd").new()
		scene.add_child(r)
		r.setup(i%2,i%3)
		r.position=Vector3(i%6-2.5,0,-floori(i/6.0))
		r.rotation.y=PI
		roster.append(r)
	print("24 initialised in ",Time.get_ticks_msec()-time," ms")
	for frame in 135:
		if frame==30:time=Time.get_ticks_msec()
		for i in 24:roster[i].pose(frame*.11+i,4.0,i%7==0)
		await process_frame
	print("24 actors, mean ms/frame ",(Time.get_ticks_msec()-time)/105.)
	quit()
