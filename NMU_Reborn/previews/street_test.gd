extends SceneTree
func _initialize(): begin.call_deferred()

func snap(c: Camera3D, park: Node3D, id: String, at: Vector3, target: Vector3):
	c.position=at
	c.look_at(target)
	for i in 10: await process_frame
	await RenderingServer.frame_post_draw
	print(id," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," prims ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var suffix = "_before" if OS.get_cmdline_user_args().has("--before") else ""
	root.get_texture().get_image().save_png("res://previews/street_"+id+suffix+".png")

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
		var lake=not land.resource_path.ends_with("/park.gd")
		for item in park.bins["sill"]:
			var size=item.basis.get_scale()
			if abs(size.z-1.11)>.01:continue
			for a in [-.5,.5]:
				for b in [-.5,.5]:
					var p=item*Vector3(a,-.5,b)
					var under=p.y-park.height(Vector2(p.x,p.z))
					if under > .02:print("GAP ",item.origin," corner=",p," clearance=",under)
		var x=8. if lake else 0.
		var id="lake" if lake else "park"
		await snap(camera,park,id+"_start",park.at(Vector2(x+.48,64.),1.64),park.at(Vector2(x,0.),1.32))
		await snap(camera,park,id+"_fast",park.at(Vector2(x+1.85,17.),1.64),park.at(Vector2(x,0.),1.32))
		await snap(camera,park,id+"_walk",park.at(Vector2(x+2.04,34),1.64),park.at(Vector2(x-2.,-3),1.55))
		await snap(camera,park,id+"_corner",park.at(Vector2(x-1.8,49.5),1.64),park.at(Vector2(x+15.,39.),1.66))
		await snap(camera,park,id+"_square",park.at(Vector2(x+.65,9.),1.64),park.at(Vector2(x+10.,-10.),.8))
		await snap(camera,park,id+"_bridge",park.at(Vector2(x+4.75,22.),1.66),park.at(Vector2(x+5.6,4.),1.65))
		await snap(camera,park,id+"_north",park.at(Vector2(x-.4,-64.),1.66),park.at(Vector2(x,0.),1.4))
		await snap(camera,park,id+"_side",park.at(Vector2(-42,42.),1.66),park.at(Vector2(-12,42.),1.55))
		park.free()
	quit()
