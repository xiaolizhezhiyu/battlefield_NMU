extends SceneTree
var g
var checks=0
var fails=[]
func _initialize():call_deferred("run")
func test(ok,reason):
	checks+=1
	if not ok:
		fails.append(reason)
		print("FAIL ",reason)
func advance(n):
	for i in n:g._process(1./60.)
func tap(code):
	for pressed in [true,false]:
		var e=InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()
func shot(label):
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	test(root.get_texture().get_image().save_png("res://previews/squad_deploy_"+label+".png")==OK,"capture "+label)
func freeze_ai():
	for u in g.units:
		u.delay=120.
		u.status.recover=120.
		u.path=PackedVector2Array()
		u.target=-1
		u.index=0
	for i in 3:
		var m=g.units[i]
		m.p=g.SITES[2]+Vector2(1.5,19.+i*8.)
		m.body.position=g.terrain.at(m.p)
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.audio.set_muted(true)
	g.set_process(false)
	for lake in [true,false]:
		if not lake:g.open_map(false,false)
		var tag="lake" if lake else "park"
		tap(KEY_7)
		test(g.squad_spawn==-1,"no standby deployment")
		tap(KEY_ENTER)
		tap(KEY_ESCAPE)
		advance(2)
		freeze_ai()
		var member=g.units[1]
		tap(KEY_F)
		advance(1)
		tap(KEY_8)
		test(g.squad_spawn==member.id,"keyboard selected second member")
		await shot(tag)
		var buttons={}
		for a in g.hud.areas:buttons[a[1]]=a[0].get_center()
		test(buttons.has("joinmate1") and buttons.has("spot0"),"panel hit areas")
		g.hud.click(buttons.spot0)
		test(g.squad_spawn==-1,"base cancels squad")
		g.hud.click(buttons.joinmate1)
		test(g.squad_spawn==member.id,"mouse selection")
		var base=g.base_point(0)
		tap(KEY_ENTER)
		test(g.state=="drop" and g.drop_partner!="" and g.drop_partner!="基地" and absf(g.pos.distance_to(member.p)-2.35)<.01,"spawn follows member")
		advance(143)
		await shot(tag+"_sky")
		tap(KEY_ESCAPE)
		advance(3)
		test(g.state=="play" and not g.swim and not g.terrain.blocked(g.pos),"dry and free")
		tap(KEY_F)
		tap(KEY_8)
		member.status.energy=0
		member.status.lock=5.
		advance(2)
		test(g.squad_spawn==-1 and g.selected==0,"lost member safety fallback")
		tap(KEY_ENTER)
		test(g.pos.distance_to(base)<.05,"fallback landing")
		tap(KEY_ESCAPE)
		advance(3)
		member.status.energy=3
		member.status.lock=0.
		var dry=member.p
		member.p=Vector2(g.terrain.axis(23),23) if lake else Vector2(42.,0.)
		test(g.roster.landing(g,g.squad_members()[1])==null,"underwater unavailable")
		member.p=dry
		for i in 3:g.relay._tag(g.relay.local)
		advance(55)
		tap(KEY_8)
		test(g.squad_spawn==member.id and g.relay.down(),"choose while waiting")
		await shot(tag+"_wait")
		advance(370)
		test(g.relay.local.returns==1 and g.state=="drop" and g.pos.distance_to(member.p)<2.5,"timeout followed squad")
		tap(KEY_ESCAPE)
		advance(3)
		test(g.state=="play" and not g.swim and g.squad_spawn==-1,"after drop")
		g.restart()
	g.open_map(true)
	tap(KEY_8)
	test(not g.allow_squad_spawn() and g.squad_members().is_empty(),"tour isolation")
	print("SQUAD_DEPLOY_CHECKS ",checks," failures=",fails)
	g.queue_free()
	for i in 4:await process_frame
	quit(0 if fails.is_empty() else 1)
