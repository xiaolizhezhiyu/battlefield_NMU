extends RefCounted
const MINT=Color("75ffbd")
static func draw(ui,r):
	var g=ui.g
	var c=ui.size*.5
	var w=ui.W
	var h=ui.H
	var own=ui.team_color(g.side)
	var other=ui.team_color(1-g.side)
	if r.damage>0.:
		var tint=Color(other,.34*r.damage/.58)
		ui.gradient(0,0,w,96,tint,Color(other,0.))
		ui.gradient(0,h-130,w,130,Color(other,0.),tint)
		ui.gradient(0,0,110,h,tint,Color(other,0.),true)
		ui.gradient(w-110,0,110,h,Color(other,0.),tint,true)
	if r.down():
		ui.gradient(0,h*.52,w,h*.48,Color(0,0,0,0),Color(.012,.02,.03,.97))
		ui.label("护盾耗尽    /    等待救援",c.x,h-253,30,ui.WHITE,ui.bold,true,true)
		ui.label("%.1f s"%r.local.lock,c.x,h-200,37,ui.GOLD,ui.num,true,true)
		ui.rect(c.x-210,h-179,420,4,ui.BLACK)
		ui.rect(c.x-210,h-179,420*r.local.lock/r.WAIT,4,ui.GOLD)
		ui.label("队友可恢复你的护盾。倒计时结束后自动重新部署",c.x,h-140,18,ui.DULL,ui.font,true,true)
		var keys=[0]
		for i in 5:
			if g.control_side[i]==g.side:keys.append(i+1)
		if not keys.has(r.next_spawn):r.next_spawn=0
		for i in keys.size():
			var k=keys[i]
			var x=c.x+(i-(keys.size()-1)*.5)*161.
			var sel=k==r.next_spawn and g.squad_spawn<0
			ui.rect(x-77,h-106,154,48,own if sel else ui.BLACK)
			ui.label(str(k+1)+"   "+(ui.SIDES[g.side]+"基地" if k==0 else g.NAMES[k-1]),x,h-75,17,ui.INK if sel else ui.WHITE,ui.bold,true)
		var selection="1–6  选择基地或旗区      /      7–9  选择左侧队员"
		for m in g.squad_members():
			if m.id==g.squad_spawn:selection="随队部署    /    "+m.name
		ui.label(selection,c.x,h-24,16,MINT if g.squad_spawn>=0 else ui.DULL,ui.font,true,true)
		return
	for j in 3:
		ui.rect(293+j*54,h-123,50,8,Color(.02,.06,.08,.8))
		if j<r.local.energy:ui.rect(294+j*54,h-122,48,6,own if r.local.energy>=2 else ui.GOLD)
	ui.label("护盾",462,h-112,15,ui.WHITE,ui.bold,false,true)
	for i in r.action_log.size():
		var row=r.action_log[i]
		var x=w-155.
		var y=111.+34.*i
		var tint=MINT if row[1]==1 else ui.GOLD
		ui.rect(x-97,y-22,194,30,Color(ui.BLACK,.58))
		ui.rect(x-97,y-22,3,30,tint)
		ui.label(row[0],x,y,16,tint,ui.bold,true,true)
	for id in r.targets:
		var u=r.targets[id]
		if not ui._allied(u) or u.status.energy>0 or g.pos.distance_to(u.p)>45.:continue
		var at=u.body.position+Vector3.UP*1.66
		if g.camera.is_position_behind(at):continue
		var p=ui.project(at)
		if not p.is_finite() or not Rect2(0,0,w,h).has_point(p):continue
		ui.draw_circle(p,15,ui.BLACK)
		ui.draw_arc(p,16.,-PI/2.,-PI/2.+TAU*u.status.lock/r.WAIT,36,MINT,2.,true)
		ui.rect(p.x-7,p.y-2,14,4,MINT)
		ui.rect(p.x-2,p.y-7,4,14,MINT)
	if g.riding or g.swim:return
	var tint=own
	if r.warmup>0.:tint=ui.GOLD
	var cells=roundi(r.charge*12.)
	ui.label("棱镜   /   "+("充能中" if r.warmup>0. else "%02d"%cells),w-168,h-159,20,tint,ui.bold,true,true)
	for i in 12:
		var x=w-266+i*16.5
		ui.rect(x,h-144,13,6,Color(ui.BLACK,.8))
		if i<(cells if r.warmup<=0. else int((1.-r.warmup/1.48)*12.)):ui.rect(x,h-144,13,6,tint)
	if r.warmup>0.:
		ui.draw_arc(c,23.,-PI/2.,-PI/2.+TAU*(1.-r.warmup/1.48),44,ui.GOLD,2.5,true)
	if r.focus>=0 and r.targets.has(r.focus):
		var u=r.targets[r.focus]
		var friend=u.team==g.side
		var color=MINT if friend else other
		for j in 3:ui.rect(c.x-26.+18.*j,c.y-38,15,4,color if j<u.status.energy else ui.BLACK)
		if friend:ui.label("左键  救援" if u.status.energy==0 else "左键  补充护盾",c.x,c.y+52,17,MINT,ui.bold,true,true)
		else:
			for j in 4:ui.draw_arc(c,19.+r.kick*4.,PI*.5*j+.47,PI*.5*j+1.09,10,color,2.1,true)
	if r.blink>0.:
		var col=MINT if r.last_award==50 else (ui.GOLD if r.last_award>=75 else ui.WHITE)
		if r.blink>.29:
			for j in 4:
				var d=Vector2.RIGHT.rotated((j+.5)*PI/2.)
				ui.draw_line(c+d*7.,c+d*15.,col,2.7,true)
		ui.label(r.last_text+"  +%d"%r.last_award,c.x+117,c.y-29,20,col,ui.bold,true,true)
