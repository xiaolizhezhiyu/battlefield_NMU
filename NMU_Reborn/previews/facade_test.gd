extends SceneTree
func _initialize(): begin.call_deferred()

func snap(c: Camera3D, park: Node3D, id: String, at: Vector3, target: Vector3):
	c.position=at
	c.look_at(target)
	for i in 10: await process_frame
	await RenderingServer.frame_post_draw
	print(id," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," prims ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var suffix = "_before" if OS.get_cmdline_user_args().has("--before") else ""
	root.get_texture().get_image().save_png("res://previews/facade_"+id+suffix+".png")

func begin():
	for land in [preload("res://src/park.gd"),preload("res://src/lakeside.gd")]:
		var park = land.new()
		root.add_child(park)
		var camera=Camera3D.new()
		camera.near=.035
		camera.far=2600.
		park.add_child(camera)
		park.env.tonemap_exposure=.89
		park.env.glow_intensity=.31
		park.env.fog_density=.0015
		var boxes=0
		for k in park.bins: boxes+=park.bins[k].size()
		print(land.resource_path, " solids=" ,park.solid.size()," check=",hash(park.solid)," boxes=",boxes)
		if land.resource_path.ends_with("/park.gd"):
			await snap(camera,park,"library",Vector3(26,3,-31),Vector3(50,13,-58))
			await snap(camera,park,"brick",Vector3(-39,2,-42),Vector3(-46,8,-56))
			await snap(camera,park,"lobby",Vector3(-56,2.1,-49),Vector3(-43,3.2,-56))
			await snap(camera,park,"main",Vector3(-8,3.8,-45),Vector3(0,13,-94))
		else:
			await snap(camera,park,"lake",Vector3(25,3,29),Vector3(68,11,-3))
			await snap(camera,park,"court",Vector3(-73,2,1),Vector3(-106,7,-6))
			await snap(camera,park,"roof",Vector3(134,64,27),Vector3(68,13,-12))
			await snap(camera,park,"residence",Vector3(40,4,-40),Vector3(57,9,-66))
		park.free()
	quit()
