extends RefCounted
## The game provides an allied-only roster, excluding the local player.
const MINT=Color("75ffbd")
const INK=Color(.012,.031,.043,.86)
const WIDTH=282.
const ROW=33.

static func _trim(ui, text:String, max_width:float, size:int) -> String:
	if ui.bold.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=max_width:return text
	var prefix=text
	while not prefix.is_empty():
		prefix=prefix.left(-1)
		if ui.bold.get_string_size(prefix+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=max_width:break
	return prefix+"…"

static func _badge(ui,p,role,tint):
	match role:
		0:
			for x in [-4.,2.]:
				ui.draw_polyline(PackedVector2Array([p+Vector2(x-2,-5),p+Vector2(x+2,0),p+Vector2(x-2,5)]),tint,2.1,true)
		1:
			ui.rect(p.x-6,p.y-1.5,12,3,tint)
			ui.rect(p.x-1.5,p.y-6,3,12,tint)
		_:
			for y in [-3.,2.]:
				ui.draw_polyline(PackedVector2Array([p+Vector2(-6,y+2),p+Vector2(0,y-1),p+Vector2(6,y+2)]),tint,2.,true)

static func draw(ui,g):
	var roster=g.squad_members()
	var count=mini(3,roster.size())
	if count==0:return
	var own=ui.team_color(g.side)
	var x=35.
	var y=ui.H-290.-count*ROW-37.
	var has_order=g.order_time>0. and g.squad>=0 and g.squad<g.NAMES.size()
	var down=g.relay.down()
	var high=37.+ROW*count
	ui.gradient(x,y,WIDTH,high,INK,Color(.012,.031,.043,.71),true)
	ui.rect(x,y,3,high,own)
	ui.rect(x+3,y,WIDTH-3,34,Color(own,.075))
	ui.label("小队",x+14,y+23,16,own,ui.bold)
	if has_order:
		var goal=ui.LETTERS[g.squad]+"  "+g.NAMES[g.squad]
		ui.label(_trim(ui,goal,148,15),x+75,y+23,15,ui.WHITE,ui.bold)
		ui.label("%02d s"%ceili(g.order_time),x+WIDTH-30,y+23,15,ui.GOLD,ui.num,true)
	elif down:
		ui.label("等待队友救援",x+WIDTH-70,y+23,15,ui.DULL,ui.bold,true)
	else:
		ui.label("Q   指定目标",x+WIDTH-66,y+23,15,ui.DULL,ui.bold,true)
	for i in count:
		var m=roster[i]
		var role=clampi(m.role,0,g.ROLES.size()-1)
		var cy=y+51.+i*ROW
		var energy=clampi(m.status.energy,0,3)
		var helping=m.helping and energy>0
		var tint=MINT if helping else (ui.GOLD if energy==0 else own)
		if helping:ui.rect(x+3,cy-16,WIDTH-3,ROW-1,Color(MINT,.075+.03*sin(g.elapsed*5.)))
		if i>0:ui.rect(x+13,cy-17,WIDTH-25,1.,Color(ui.DULL,.14))
		if down:
			var selected=g.get("squad_spawn")==m.id
			if selected:ui.rect(x,cy-13,4,26,ui.GOLD)
			var key_color=ui.GOLD if selected else (ui.DULL if energy==0 else tint)
			ui.rect(x+11,cy-10,18,20,Color(key_color,.18 if energy>0 else .08))
			ui.label(str(7+i),x+20,cy+6,16,key_color,ui.num,true)
		else:
			_badge(ui,Vector2(x+20.,cy),role,tint)
		ui.label(_trim(ui,m.name,80,16),x+36,cy+6,16,ui.WHITE,ui.bold)
		ui.label(g.ROLES[role],x+123,cy+5,14,ui.DULL,ui.font)
		if energy==0:
			ui.label("待援",x+188,cy+5,14,ui.GOLD,ui.bold)
			ui.label("%.1f s"%maxf(0.,m.status.lock),x+249,cy+6,16,ui.GOLD,ui.num,true)
		else:
			var bar_y=cy+8 if helping else cy-3.
			if helping:
				var distance=ceili(g.pos.distance_to(m.p))
				ui.label("来援  %d m"%distance,x+228,cy+2,14,MINT,ui.bold,true)
			for j in 3:
				ui.rect(x+189+j*27,bar_y,23,3. if helping else 6.,tint if j<energy else Color(ui.DULL,.28))
