extends Node
## In-engine showcase. Optional --showcase / --verify-release arguments after "--".
func key(k,down):
	var ev=InputEventKey.new()
	ev.keycode=k
	ev.physical_keycode=k
	ev.pressed=down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func start(g,verify:bool):
	var tree=get_tree()
	if verify:
		g.audio.set_muted(true)
		for i in 10:await tree.process_frame
		print("NMU QA START ",g.lakeside," ",g.units.size())
		var checks=0
		for entry in [true,false]:
			if not entry:g.open_map(false,false)
			g.deploy()
			for i in 35:g._drop(.075)
			for i in 4:await tree.process_frame
			if g.human.visible and g.camera.position.y>2.:checks+=1
			g.dive=1.
			for i in 5:await tree.process_frame
			if g.state=="play" and g.hands.visible and g.units.size()==23:checks+=1
			g._toggle_bike()
			g._process(.033)
			if g.riding and g.cockpit.visible:checks+=1
			g.timer=155.
			g._process(.033)
			if g.weather._drops.visible and g.weather._clouds.visible:checks+=1
			g._toggle_bike()
			g.timer=g.DURATION
			g._process(.033)
			if not g.weather._drops.visible and not g.riding and g.hands.visible:checks+=1
			var rival=g.units[15]
			rival.p=g.pos+Vector2.UP*5.
			rival.body.position=g.terrain.at(rival.p)
			g.pitch=-.09
			g.yaw=0.
			g._walk(.02)
			g.relay.press()
			if g.relay.local.accepted==1 and rival.status.lock>0.:checks+=1
			for i in 2:
				for j in 5:g.relay.tick(.05)
				g.relay.press()
			if rival.status.energy==0 and g.relay.local.outs==1:checks+=1
			g.relay.recharge()
			if g.relay.warmup>0.:checks+=1
			for j in 32:g.relay.tick(.05)
			if g.relay.charge==1. and g.relay.warmup==0.:checks+=1
			for u in g.units:u.status.recover=25.
			g.pos=g.SITES[2]+Vector2(0,2)
			for i in 160:g._process(.05)
			if rival.status.returns==1 and rival.status.energy==3:checks+=1
			if g.current_site==2 and g.score>0.:checks+=1
			g.timer=.05
			for i in 8:await tree.process_frame
			if g.state!="end":g._process(.06)
			if g.state=="end":checks+=1
			g.restart()
		g.open_map(true)
		for i in g.terrain.spots.size():
			g.selected=i
			g.deploy()
			g.dive=1.
			for j in 4:await tree.process_frame
			if g.state=="play" and not g.terrain.blocked(g.pos):checks+=1
			g.redeploy()
		g.choose_tour("race")
		g.selected=0
		g.deploy()
		g.dive=1.
		g._process(.02)
		if g.race.underway and g.race.racers.size()==6:checks+=1
		for i in 10:
			g.pos=g.race.path[i+1]
			g._process(.05)
		if g.race.racers[0].stage==10:checks+=1
		for i in 1200:
			if g.state=="end":break
			g.race.tick(.05)
		if g.state=="end" and g.points[0]+g.points[1]==210:checks+=1
		g.restart()
		g.open_map(false,true)
		if not g.riding and not g.race.underway and g.units.size()==23:checks+=1
		g.open_map(true)
		for i in 3:await tree.process_frame
		var quick_button=false
		for area in g.hud.areas:
			if area[1]=="quick":
				quick_button=true
				g.hud.click(area[0].get_center())
				break
		if quick_button and g.state=="drop" and g.lakeside and not g.tour:checks+=1
		g.dive=1.
		for i in 4:await tree.process_frame
		if g.state=="play" and g.hands and g.hands.visible and g.pos.distance_to(g.SITES[2])<18.:checks+=1
		g.open_map(false,false)
		key(KEY_SPACE,true)
		key(KEY_SPACE,false)
		if g.state=="drop" and not g.lakeside and not g.tour:checks+=1
		g.dive=1.
		for i in 4:await tree.process_frame
		if g.state=="play" and g.hands.visible and g.pos.distance_to(g.SITES[2])<18.:checks+=1
		for m in g.units:
			m.status.recover=90.
			m.delay=90.
			m.path=PackedVector2Array()
			m.target=-1
		var helper=g.units[1]
		helper.p=g.pos+Vector2(0.,15.)
		helper.body.position=g.terrain.at(helper.p)
		helper.status.recover=0.
		if g.squad_members().size()==3:checks+=1
		for j in 3:g.relay._tag(g.relay.local)
		for j in 20:g._process(.05)
		if helper.status.help_slot==1 and g.squad_members()[0].helping:checks+=1
		for j in 100:g._process(.05)
		if not g.relay.down() and g.relay.local.returns==0 and helper.status.help_slot==0:checks+=1
		g.redeploy()
		for i in 3:await tree.process_frame
		key(KEY_8,true)
		key(KEY_8,false)
		if g.squad_spawn==helper.id:checks+=1
		g.deploy()
		if g.state=="drop" and g.drop_partner=="溪流" and absf(g.pos.distance_to(helper.p)-2.35)<.04:checks+=1
		g.dive=1.
		for i in 4:await tree.process_frame
		var shore=g.pos
		g.third_person=true
		g.pos=Vector2(42,0)
		g._process(.04)
		if g.swim and g.human.visible and not g.hands.visible:checks+=1
		key(KEY_CTRL,true)
		for j in 32:g._process(.05)
		for j in 3:await tree.process_frame
		if g.water_depth>1.0 and g.camera.environment==g.underwater and g.human.position.y<g.water_line-1.:checks+=1
		if g.swimming_fx.garden and g.swimming_fx.garden.cache.size()==4 and g.swimming_fx.motes.visible:checks+=1
		key(KEY_CTRL,false)
		for j in 30:g._process(.05)
		if g.water_depth==0. and g.camera.environment==null:checks+=1
		g.pos=shore
		g.third_person=false
		g._process(.05)
		if g.hands.visible and not g.swim and not g.swimming_fx.garden.visible:checks+=1
		print("NMU QA CHECKS ",checks," / 48")
		if checks!=48:tree.quit(1);return
		print("NMU RELEASE PASS")
		g.shutdown()
		return
	# Use the same deployment, movement, focus and energy inputs as a normal round.
	Engine.max_fps=30
	for i in 640:
		if i==24:g.quick_play()
		if i==138:key(KEY_W,true)
		if i==173:key(KEY_W,false)
		if i in [179,322]:mouse(MOUSE_BUTTON_RIGHT,true)
		if i in [217,360]:mouse(MOUSE_BUTTON_RIGHT,false)
		if i==248:
			g.command(2)
			g.action()
		if i==252:key(KEY_D,true)
		if i==276:key(KEY_D,false)
		if i in [169,323,421]:mouse(MOUSE_BUTTON_LEFT,true)
		if i in [218,361,460]:mouse(MOUSE_BUTTON_LEFT,false)
		if i==227:g.relay.recharge()
		if i==363:g.timer=158.
		if i==474:
			g.third_person=true
			key(KEY_A,true)
		if i==507:
			key(KEY_A,false)
			g.third_person=false
		if i==536:mouse(MOUSE_BUTTON_LEFT,true)
		if i==624:mouse(MOUSE_BUTTON_LEFT,false)
		if i>136 and g.state=="play" and not g.relay.down():
			var found=null
			var best=INF
			for u in g.units:
				if not g.relay._can(u) or (u.team==0 and u.status.energy!=0):continue
				var v=u.p-g.pos
				if v.length()>35. or v.length()<2. or not g.relay._visible(g.pos,u.p):continue
				var merit=v.length()+absf(wrapf(atan2(-v.x,-v.y)-g.yaw,-PI,PI))*11.-(4. if u.team==0 else 0.)
				if merit<best:best=merit;found=u
			if found:
				var v=found.p-g.pos
				g.yaw=lerp_angle(g.yaw,atan2(-v.x,-v.y),.16)
				var level=found.body.position.y+(.76 if found.status.energy==0 else 1.12)-g.camera.position.y
				g.pitch=lerpf(g.pitch,atan2(level,v.length()) if not g.third_person else -.15,.15)
		await tree.process_frame
	for k in [KEY_A,KEY_W,KEY_D]:key(k,false)
	for b in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:mouse(b,false)
	print("SHOWCASE hits ",g.relay.local.accepted," outs ",g.relay.local.outs," saves ",g.relay.local.saves," returns ",g.relay.local.returns)
	g.shutdown()
func mouse(b,down):
	var event=InputEventMouseButton.new()
	event.button_index=b
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
