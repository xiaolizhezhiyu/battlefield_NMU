extends SceneTree
func _initialize(): begin.call_deferred()

func snap(c: Camera3D, park: Node3D, id: String, at: Vector3, target: Vector3):
	c.position=at
	c.look_at(target)
	for i in 9: await process_frame
	await RenderingServer.frame_post_draw
	print(id," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," prims ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var suffix = "_before" if OS.get_cmdline_user_args().has("--before") else ""
	root.get_texture().get_image().save_png("res://previews/river_"+id+suffix+".png")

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
		var env=park.env.duplicate()
		env.fog_density=.15
		env.fog_sun_scatter=.015
		env.fog_light_color=Color("285257")
		env.fog_sky_affect=1.
		env.background_mode=Environment.BG_COLOR
		env.background_color=Color("274343")
		var water
		for node in park.get_children():
			if node is MeshInstance3D and node.material_override is ShaderMaterial:
				var mat=node.material_override
				if mat.shader and mat.shader.resource_path in ["res://art/canal.gdshader","res://art/water.gdshader"]: water=mat
		var lake=not land.resource_path.ends_with("/park.gd")
		var id="canal" if lake else "river"
		var swimmer=Vector3(park.axis(24.),-1.05,24.) if lake else Vector3(24.,-1.05,4.1*sin(.052*24.)+2.4*sin(24.*.095))
		var across=Vector3.RIGHT if lake else Vector3.BACK
		var along=Vector3.FORWARD if lake else Vector3.LEFT
		var shore=swimmer+across*(10. if lake else 18.)
		if lake: shore=swimmer-across*11.
		shore.y=park.height(Vector2(shore.x,shore.z))+1.63
		var bridge=Vector3(park.axis(0.),1.62,4.6) if lake else Vector3(6.,1.76,2.4)
		var above=swimmer+Vector3.UP*4.6+along*4.5
		await snap(camera,park,id+"_bank",shore,swimmer)
		await snap(camera,park,id+"_bridge",bridge,swimmer+Vector3.UP*.23)
		await snap(camera,park,id+"_high",swimmer+Vector3.UP*20.+across*4.2,swimmer+along*4.)
		await snap(camera,park,id+"_calm",above,swimmer)
		if not OS.get_cmdline_user_args().has("--before"):
			water.set_shader_parameter("swimmer",Vector4(swimmer.x,swimmer.z,1.,3.14))
		await snap(camera,park,id+"_ripple",above,swimmer)
		await snap(camera,park,id+"_swim",swimmer+Vector3.UP*.28,swimmer+along*4.+Vector3.UP*.19)
		await snap(camera,park,id+"_near",swimmer+Vector3.UP*.28,swimmer+along*.56)
		if not OS.get_cmdline_user_args().has("--before"):
			water.set_shader_parameter("shower",.94)
		await snap(camera,park,id+"_rain",above,swimmer)
		camera.environment=env
		if not OS.get_cmdline_user_args().has("--before"):
			water.set_shader_parameter("shower",.0)
		await snap(camera,park,id+"_dive",swimmer-Vector3.UP*.82,swimmer+along*1.5)
		await snap(camera,park,id+"_up",swimmer-Vector3.UP*.82,swimmer+along*.085)
		park.free()
	quit()
