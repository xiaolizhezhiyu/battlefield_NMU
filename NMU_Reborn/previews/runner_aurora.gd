extends SceneTree
const Runner=preload("res://src/runner.gd")
var cam
var body
var hands
func _initialize():call_deferred("test")
func shot(id):
	for j in 5:await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.save_png("res://previews/runner_aurora_"+id+".png")
func view(a,k,c,r):
	cam.fov=lerpf(74.,51.,a)
	hands.position=Vector3(-.055,-.014,-.08)*a+Vector3(0,.017,.037)*k
	hands.rotation.z=.048*k
	body.prism_pose(a,k,c,r)
	print("view ",a," origin ",cam.to_local(body.prism_origin()), " digits: ",body._digit.text)
func test():
	var park=preload("res://src/park.gd").new()
	root.add_child(park)
	cam=Camera3D.new()
	cam.near=.035
	cam.far=2600.
	cam.current=true
	park.add_child(cam)
	cam.position=park.at(Vector2(1.,32.),1.59)
	cam.look_at(Vector3(1.,1.6,-26.))
	park.env.tonemap_exposure=.89
	park.env.glow_intensity=.31
	park.env.fog_density=.0015
	body=Runner.new()
	park.add_child(body)
	body.setup(0,0)
	body.hide()
	hands=body.make_view(cam,0)
	view(0.,0.,1.,0.)
	await shot("field")
	view(1.,0.,.9167,0.)
	await shot("aim")
	view(0.,1.,.21,0.)
	await shot("pulse")
	view(0.,0.,.07,.46)
	await shot("renew")
	hands.hide()
	body.show()
	body.position=park.at(Vector2(1.,32.))
	body.pose(0.,0.,false)
	var p=body.position
	cam.position=p+Vector3(-1.96,1.52,-2.48)
	cam.look_at(p+Vector3(0,1.17,-.17))
	cam.fov=31.
	await shot("world")
	cam.position=p+Vector3(2.28,1.4,-.63)
	cam.look_at(p+Vector3(0,1.24,-.18))
	await shot("side")
	body.pose(.55,5.3,false)
	await shot("run")
	assert(body._held.is_visible_in_tree())
	body.cycle_pose(.27,0.,0.)
	assert(not body._held.is_visible_in_tree())
	body.pose(.5,2.,true)
	assert(not body._held.is_visible_in_tree())
	body.lost_pose(1.)
	assert(not body._held.is_visible_in_tree())
	body.restore_pose(1.)
	assert(body._held.is_visible_in_tree())
	print("POSE CHECKS PASS")
	quit()
