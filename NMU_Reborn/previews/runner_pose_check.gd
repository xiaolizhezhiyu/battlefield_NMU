extends SceneTree
const Runner=preload("res://src/runner.gd")
var cam
var runner
func _initialize():call_deferred("test")
func shot(id,p,target,fov):
	cam.position=p
	cam.fov=fov
	cam.look_at(target)
	for j in 5:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://previews/runner_"+id+".png")
func snapshot():
	var a=[]
	for m in runner.find_children("*","MeshInstance3D",true,false):a.append(m.global_transform)
	return a
func equal(a,b):
	for i in a.size():
		if not a[i].is_equal_approx(b[i]):return false
	return true
func test():
	var env=WorldEnvironment.new()
	root.add_child(env)
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("7d8e92")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("ddeafa")
	env.environment.ambient_light_energy=.73
	var plane=MeshInstance3D.new()
	plane.mesh=PlaneMesh.new()
	plane.mesh.size=Vector2(80,80)
	plane.material_override=StandardMaterial3D.new()
	plane.material_override.albedo_color=Color("7b8586")
	root.add_child(plane)
	var light=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-53,-141,0)
	light.shadow_enabled=true
	light.light_energy=1.93
	root.add_child(light)
	cam=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	runner=Runner.new()
	root.add_child(runner)
	runner.setup(0,0)
	var idle=snapshot()
	var worst=0.
	var gap=0.
	var sole=runner._feet[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for j in 121:
		var u=j/120.
		runner.lost_pose(u)
		var at_u=snapshot()
		for f in runner._feet:
			var h=INF
			var tr=f.global_transform
			for v in sole:h=minf(h,(tr*v).y)
			gap=maxf(gap,h)
			worst=minf(worst,h)
		runner.restore_pose(1.-u)
		assert(equal(snapshot(),at_u))
	print("Reversible samples: 121/121, maximum sole penetration ",worst," m, clearance ",gap," m")
	var knee_h=1.
	for v in runner._thigh[1].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		knee_h=minf(knee_h,(runner._thigh[1].global_transform*v).y)
	print("Rear knee clearance ",knee_h," m")
	assert(worst>-.001 and absf(knee_h)<.003)
	await shot("kneel",Vector3(-1.77,1.07,-2.33),Vector3(0,.609,-.081),33)
	await shot("side",Vector3(2.29,.79,-.13),Vector3(0,.606,0),39)
	await shot("hands",Vector3(-.9,1.58,-1.31),Vector3(-.05,.677,-.317),28)
	runner.restore_pose(.5)
	await shot("recover",Vector3(-1.77,1.2,-2.33),Vector3(0,.74,-.10),38)
	runner.restore_pose(1.)
	assert(equal(idle,snapshot()))
	runner.lost_pose(1.)
	runner.pose(0.,0.,false)
	assert(equal(idle,snapshot()))
	print("Ordinary and reverse return to idle: PASS")
	for i in 3:
		var body=Runner.new()
		root.add_child(body)
		body.setup(i%2,(i+1)%3)
		body.position.x=(i-1)*1.12
		body.rotation.y=[.55,-.5,2.57][i]
		if i==1:body.lost_pose(1.)
	runner.hide()
	await shot("team",Vector3(0,1.28,-3.8),Vector3(0,.876,0),34)
	quit()
