extends SceneTree
var g
func _initialize():call_deferred("run")
func shot(n):
	if DisplayServer.get_name()=="headless":return
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://previews/race_"+n+".png")
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.audio.set_muted(true)
	g.open_map(true)
	g.set_process(false)
	g.choose_tour("race")
	var failure=0
	for i in 6:
		g.selected=i
		g.deploy()
		g.dive=1.
		g._drop(.02)
		var race=g.race
		g._walk(.02)
		if i==0:await shot("start")
		var misses=0
		for j in 1300:
			if g.state=="end":break
			var stage=race.racers[0].stage
			if stage<10:
				var dest=race.path[stage+1]
				var d=g.pos.direction_to(dest)
				g.yaw=atan2(-d.x,-d.y)
				g.pos=g.pos.move_toward(dest,.455)
			race.tick(.05)
			for r in race.racers:
				if g.terrain.blocked(r.p) or g.terrain.height(r.p)<-.08:misses+=1
			if i==0 and j in [52,78]:
				g.third_person=true
				g._walk(.05)
				g.human.pose(j*.71,8.4,false)
				await shot("run" if j==52 else "gate")
		print("COURSE ",i," blocked ",misses," time ",race.clock," scores ",g.points)
		if misses>0 or g.points[0]+g.points[1]!=210 or g.state!="end":failure=1
		if i==0:await shot("finish")
		g.restart()
	g.selected=0
	g.deploy()
	g.dive=1.
	g._drop(.02)
	for j in 1220:g.race.tick(.05)
	if g.state!="end" or g.race.racers[0].total!=0 or g.points[0]+g.points[1]!=200:failure=1
	print("TIMEOUT ",g.points," failure ",failure)
	g.restart()
	g.queue_free()
	for i in 4:await process_frame
	quit(failure)
