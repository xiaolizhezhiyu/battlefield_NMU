extends SceneTree
func _initialize(): start.call_deferred()

func save_shot(id: String):
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://previews/prism_"+id+".png")

func start():
	var park=preload("res://src/park.gd").new()
	root.add_child(park)
	var camera=Camera3D.new()
	camera.near=.035
	camera.far=2600.
	park.add_child(camera)
	camera.position=park.at(Vector2(1.,32.),1.66)
	camera.look_at(Vector3(1.,1.6,-26))
	park.env.tonemap_exposure=.89
	park.env.glow_intensity=.31
	park.env.fog_density=.0015
	var fx=preload("res://src/prism_fx.gd").new()
	park.add_child(fx)
	fx.setup({"camera":camera})
	fx.cast(Vector3(-4,1.15,25),Vector3(.2,2.08,24),0,0)
	fx.cast(Vector3(6,1.15,25),Vector3(2,2,24),1,0)
	fx.cast(Vector3(-3,1.15,27),Vector3(.2,1.05,25),0,1)
	fx.cast(Vector3(2,1.02,25),Vector3(2,1.02,25),1,2)
	fx.cast(Vector3(5,1.2,27),Vector3(3.2,1.08,25),1,3)
	fx.tick(.105)
	await save_shot("launch")
	fx.tick(.155)
	await save_shot("multiple")
	fx.tick(.78)
	assert(fx._batch.visible_instance_count==0)
	fx.cast(camera.position + Vector3(.285,-.217,-.44),Vector3(.8,1.36,12),0,0)
	fx.tick(.16)
	await save_shot("view")
	fx.tick(.7)
	for i in 32:
		fx.cast(Vector3(1,1,24),Vector3(1,2,24),i%2,i%4)
	assert(fx._batch.visible_instance_count==24)
	fx.tick(.35)
	assert(fx._batch.visible_instance_count==18)
	fx.tick(.45)
	assert(fx._batch.visible_instance_count==0)
	print("PRISM_OK")
	park.free()
	quit()
