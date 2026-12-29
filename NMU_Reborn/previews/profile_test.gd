extends SceneTree
var g
var n=0
var failed=0
func _initialize():call_deferred("test")
func check(ok,label):
	n+=1
	if not ok:
		print("FAIL ",label)
		failed+=1
func shot(name):
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://previews/"+name+".png")
func click(code):
	for a in g.hud.areas:
		if a[1]==code:
			g.hud.click(a[0].get_center())
			return
	check(false,code+" missing")
func test():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	print("uses real save ",g.profile.persist)
	g.profile.filename="user://test_profile_%s.cfg"%Time.get_ticks_usec()
	g.profile.persist=true
	g.profile.data.clear()
	await shot("deployment")
	click("options")
	await shot("settings")
	check(g.hud.options,"settings")
	click("quality0")
	click("slower")
	click("quieter")
	check(g.muted and g.profile.graphics==0 and g.profile.sensitivity==2,"adjust settings")
	click("back")
	check(not g.hud.options,"return")
	g.deploy()
	g.dive=1.
	g._process(.03)
	g.set_process(false)
	for u in g.units:u.status.recover=50.
	var foe=g.units[12]
	foe.p=g.pos+Vector2.UP*6.
	foe.body.position=g.terrain.at(foe.p)
	g.yaw=0.
	g.pitch=-.085
	g._process(.02)
	check(g.relay.focus==12,"focus")
	g.relay.press()
	check(foe.status.lock>0. and g.score==35,"tag")
	g.relay.press()
	check(g.score==35,"cooldown")
	foe.p+=Vector2(15,0)
	foe.body.position=g.terrain.at(foe.p)
	var friend=g.units[0]
	friend.p=g.pos+Vector2.UP*6.
	friend.body.position=g.terrain.at(friend.p)
	g.relay._tag(friend.status)
	g.relay.local.recover=0.
	g.relay.press()
	check(friend.status.lock==0. and g.score==85 and g.relay.local.saves==1,"assist")
	g.relay._tag(g.relay.local)
	g.relay.tick(.04)
	check(g.relay.local.lock>0.,"jam")
	g.role=1
	g.current_site=2
	g.action()
	check(g.relay.local.lock==0.,"support recovery")
	g.points=[77.,43.]
	g._finish()
	g._finish()
	var testfile=ConfigFile.new()
	check(testfile.load(g.profile.filename)==OK,"local file")
	check(testfile.get_value("lake","best")==85 and testfile.get_value("lake","played")==1 and testfile.get_value("lake","wins")==1,"only record once")
	check(testfile.get_value("options","mute")==true,"stored mute")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.profile.filename))
	g.profile.persist=false
	g.restart()
	g.set_process(true)
	await shot("records")
	g.open_map(true)
	g.choose_tour("race")
	await shot("race_menu")
	g.queue_free()
	await create_timer(.32).timeout
	print("PROFILE + RELAY ",n," FAILED ",failed)
	quit(1 if failed else 0)
