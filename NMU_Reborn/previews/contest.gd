extends SceneTree
var g
func _initialize():call_deferred("run")
func shot(n):
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://previews/"+n+".png")
	print(n," ",g.state," ",g.selected)
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.audio.set_muted(true)
	g.open_map(true)
	g.photo.enabled=true
	g.selected=0
	await shot("tour_race")
	g.deploy()
	for i in 6:
		g.dive=1.
		await process_frame
		await process_frame
		if i==0:await shot("photo_ingame")
		g.photo.lens=g.photo.FOV[g.selected]
		for j in 15:g._walk(.04);g.photo.tick(.04)
		g.action()
		await process_frame
		await process_frame
		print("shot count ",g.photo.shots," score ",g.photo.quality," image ",g.photo.thumbnails[i]!=null)
		if g.photo.thumbnails[i]==null:quit(1);return
		for j in 210:
			g.photo.tick(.10)
			if g.state!="play":break
		print(g.photo.tally[-1])
	await shot("photo_results")
	if g.state!="end" or g.photo.tally.size()!=6:quit(2);return
	print("PHOTO_COMPLETE ",g.photo.scores)
	g.restart()
	await process_frame
	g.queue_free()
	for i in 6:await process_frame
	quit()
