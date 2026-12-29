extends SceneTree
func _initialize():
	start.call_deferred()

func start():
	for landscape in [preload("res://src/lakeside.gd"),preload("res://src/park.gd")]:
		var park=landscape.new()
		root.add_child(park)
		var camera=Camera3D.new()
		camera.far=2600.
		park.add_child(camera)
		var id="lake" if landscape.resource_path.ends_with("lakeside.gd") else "park"
		var at=Vector2(11 if id=="lake" else 2, 34)
		camera.position=park.at(at,1.68)
		camera.look_at(Vector3(-3.,2.,-26))
		var sun=park.find_children("*","DirectionalLight3D",true,false)[0]
		park.env.tonemap_exposure=.89
		park.env.fog_density=.0015
		var game={ "terrain":park,"daylight":park.env,"sunlight":sun,"ambience":null,"camera":camera,"state":"play","muted":true,"paused":false}
		var weather=preload("res://src/weather.gd").new()
		park.add_child(weather)
		weather.setup(game)
		for t in [0,55,82,150,218]:
			weather.update_weather(t,.016)
			for i in 8:
				await process_frame
			await RenderingServer.frame_post_draw
			print(id,t," fog=",park.env.fog_density," sun=",sun.light_energy," wet=",weather._ground.get_shader_parameter("wetness"))
			root.get_texture().get_image().save_png("res://previews/weather_"+id+str(t)+".png")
		game.muted=false
		game.link={"mode":2}
		weather.update_weather(55.,.016)
		weather.update_weather(55.,.016)
		assert(weather._render_clock > 55. and weather._sound.playing)
		game.paused=true
		weather.update_weather(55.,.016)
		assert(not weather._sound.playing)
		game.paused=false
		camera.environment=Environment.new()
		weather.update_weather(55.,.016)
		assert(not weather._sound.playing and not weather._drops.visible)
		camera.environment=null
		game.state="menu"
		weather.update_weather(55.,.016)
		assert(is_equal_approx(sun.light_energy,2.15) and not weather._clouds.visible)
		print(id," passed pause, guest phase, submersion and menu reset")
		await create_timer(.125).timeout
		park.free()
	await create_timer(.125).timeout
	quit()
