extends Control
const C=Color("75edee")
const ORANGE=Color("ff8054")
const GOLD=Color("f5cb87")
const WHITE=Color("f4f5ed")
const DULL=Color("becbcf")
const BLACK=Color(.017,.031,.043,.84)
const INK=Color("11202a")
const LETTERS="ABCDE"
const SIDES=["蓝队","橙队"]
func team_color(team):
	return C if team==0 else ORANGE
func owner(team):
	if team==2:return "争夺中"
	return "我方控制" if team==g.side else "对方控制"
func room_mode():
	if g.link.mode==0:return "本地"
	if g.link.mode==2 and (not g.link.ready_to_play or g.link.snapshot.is_empty()):return "连接中"
	return "对抗" if g.link.versus else "合作"
func _allied(u):
	return u.team==g.side and u.body.visible

var g
var font=SystemFont.new()
var bold=SystemFont.new()
var num=SystemFont.new()
var areas=[]
var field=LineEdit.new()
var W=1600.
var H=900.
var hover=Vector2.ZERO
var active=""
var options=false
func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	for f in [font,bold]:
		f.font_names=PackedStringArray(["Microsoft YaHei","Microsoft YaHei UI","Noto Sans CJK SC","Arial"])
	bold.font_weight=700
	num.font_names=PackedStringArray(["Bahnschrift","Arial","Microsoft YaHei"])
	num.font_weight=700
	add_child(field)
	field.text="127.0.0.1"
	field.placeholder_text="房主 IPv4 地址"
	field.size=Vector2(260,44)
	field.add_theme_font_override("font",font)
	field.add_theme_font_size_override("font_size",20)
	field.hide()
func close_field():
	field.release_focus()
	field.hide()
func editing():return field.visible and field.has_focus()
func connect_client():
	g.link.join(field.text.strip_edges())
	close_field()
func _process(_dt):
	W=size.x
	H=size.y
	hover=get_local_mouse_position()
	queue_redraw()
func label(s,x,y,sz:=18,c:=WHITE,f=null,center:=false,shadow:=false):
	var ft=font if f==null else f
	var origin=Vector2(x,y)
	if center:origin.x-=ft.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5
	if shadow:draw_string_outline(ft,origin,str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,sz,5,Color(0,0,0,.58))
	draw_string(ft,origin,str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)
func rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)
func gradient(x,y,w,h,a,b,horizontal:=false):
	var poly=PackedVector2Array([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)])
	draw_polygon(poly,PackedColorArray([a,b,b,a] if horizontal else [a,a,b,b]))
func button(code,text,x,y,w,h,chosen:=false,primary:=false):
	var r=Rect2(x,y,w,h)
	var over=r.has_point(hover)
	areas.append([r,code])
	var fill=WHITE if primary else (Color(.09,.21,.25,.91) if chosen else BLACK)
	if over:fill=C if primary else Color(.09,.28,.32,.97)
	draw_rect(r,fill)
	if chosen or over:rect(x,y,4,h,C)
	label(text,x+w*.5,y+h*.5+(8 if primary else 6),23 if primary else 17,INK if primary else (C if chosen else WHITE),bold,true)
func click(p):
	if field.visible and field.get_rect().has_point(p):return
	for i in range(areas.size()-1,-1,-1):
		if not areas[i][0].has_point(p):continue
		var code=areas[i][1]
		g.audio.cue("click")
		if code=="options":
			options=true
			g.online=false
			close_field()
		elif code=="back":options=false
		elif code=="quieter":
			g.muted=not g.muted
			g.profile.save(g)
		elif code=="slower" or code=="faster":
			g.profile.sensitivity=clampi(g.profile.sensitivity+(1 if code=="faster" else -1),0,6)
			g.profile.save(g)
		elif code.begins_with("quality"):
			g.profile.graphics=int(code.right(1))
			g.profile.save(g)
		elif code=="quick":g.quick_play()
		elif code=="go":g.deploy()
		elif code=="tour" and not g.tour:g.open_map(true)
		elif code=="match" and (g.tour or g.lakeside):g.open_map(false,false)
		elif code=="lake" and not g.lakeside:g.open_map(false,true)
		elif code in ["walk","photo","race"]:g.choose_tour(code)
		elif code=="network":
			g.online=not g.online
			if not g.online:close_field()
		elif code=="host" or code=="versus":
			close_field()
			g.link.host(code=="versus")
		elif code=="join":connect_client()
		elif code=="solo" or code=="leave":
			close_field()
			g.leave_room()
		elif code=="fold":
			close_field()
			g.online=false
		elif code=="room_panel":return
		elif code=="resume":g.pause_game(false)
		elif code=="menu":g.redeploy()
		elif code=="reset":g.restart()
		elif code=="exit":g.shutdown()
		elif code.begins_with("role"):
			g.role=int(code.right(1))
			g._avatar()
		elif code.begins_with("joinmate"):g.select_member(int(code.right(1)))
		elif code.begins_with("spot"):
			g.squad_spawn=-1
			g.selected=int(code.right(1))
		return
func mark(p,letter,col,chosen:=false,small:=false):
	var r=15. if small else (29. if chosen else 23.)
	var diamond=PackedVector2Array([p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r),p+Vector2(-r,0)])
	draw_colored_polygon(diamond,col if chosen else BLACK)
	diamond.append(diamond[0])
	draw_polyline(diamond,col,2.,true)
	label(letter,p.x,p.y+(5 if small else 7),15 if small else 21,INK if chosen else col,num,true)
	if chosen and not small:draw_arc(p,r+9.+sin(g.elapsed*3)*2.,0.,TAU,54,Color(col,.7),1.6,true)
func project(pos):
	return g.camera.unproject_position(pos)*size/get_viewport_rect().size
func _draw():
	areas.clear()
	if not g or not g.terrain or W<200:return
	if options:
		_options()
		return
	if g.state=="menu":_menu()
	elif g.state=="drop":
		var h=43.*sin(g.dive*PI)
		rect(0,0,W,h,Color.BLACK)
		rect(0,H-h,W,h,Color.BLACK)
		if g.dive<.84:
			var title="江 宁  /  "+g.terrain.spots[g.selected].name if g.tour else ("湖 畔  /  " if g.lakeside else "暮 澜  /  ")+g.ROLES[g.role]
			if not g.drop_partner.is_empty():title+="     ·     "+("返回基地" if g.drop_partner=="基地" else "与 "+g.drop_partner+" 会合")
			label(title,W*.5,H-106,23,WHITE,bold,true,true)
			label("%03d  M" % maxi(0,int(g.camera.position.y)),W*.5,H-72,17,C,num,true,true)
	elif g.state=="end":_results()
	elif g.state=="play":
		if g.photo.underway:g.photo.draw(self)
		elif g.race.underway:g.race.draw(self)
		elif not g.skip_ui:_play()
		if g.paused:_pause()
	if g.alert_time>0 and g.relay.aiming<.1 and not g.relay.down() and not g.paused and g.state!="end" and not g.skip_ui:
		label(g.alert,W*.5,H*.73,21,WHITE,bold,true,true)
func _options():
	rect(0,0,W,H,Color(.008,.023,.034,.79))
	var x=W*.5-275.
	var y=H*.5-224.
	rect(x-33,y-26,616,492,BLACK)
	rect(x-33,y-26,616,4,C)
	label("游戏设置",x,y+33,32,WHITE,bold)
	label("画面质量",x,y+102,19,DULL,bold)
	for j in 3:
		button("quality"+str(j),g.profile.QUALITY[j],x+166+j*130,y+70,122,48,g.profile.graphics==j)
	label("鼠标灵敏度",x,y+180,19,DULL,bold)
	button("slower","−",x+166,y+148,72,48)
	button("faster","＋",x+476,y+148,72,48)
	for i in 7:rect(x+259+i*29,y+164,23,15,C if i<=g.profile.sensitivity else Color(WHITE,.16))
	label("音乐和音效",x,y+257,19,DULL,bold)
	button("quieter","已静音" if g.muted else "已开启",x+166,y+225,382,48,not g.muted)
	label("设置自动保存在本机。F11 可切换全屏。",x,y+324,17,DULL)
	button("back","完成   /   Esc",x,y+362,548,58,false,true)
func _menu():
	gradient(0,0,W,H*.3,Color(.012,.024,.035,.91),Color(0,0,0,0))
	gradient(0,H*.49,W,H*.51,Color(0,0,0,0),Color(.009,.018,.027,.98))
	gradient(0,0,W*.36,H,Color(.015,.03,.038,.46),Color(0,0,0,0),true)
	var x=54.
	rect(x,44,6,55,C)
	label("战地",x+20,88,46,WHITE,bold)
	label("NMU",x+135,89,53,WHITE,num)
	label("M U L A N    /    O P E R A T I O N   0 1",x+21,120,13,C,num)
	button("quick","前往湖畔枪战" if g.tour else "快速枪战    Space",x,146,224,48,false,true)
	button("options","游戏设置",x,203,130,41)
	button("lake","湖畔争夺",W*.5-265,46,148,46,g.lakeside)
	button("match","暮澜争夺",W*.5-110,46,148,46,not g.tour and not g.lakeside)
	button("tour","江宁实景",W*.5+45,46,148,46,g.tour)
	button("exit","退出",W-132,46,80,46)
	if not g.tour:
		var mode="局域网  ·  本地" if g.link.mode==0 else room_mode()+"  /  "+SIDES[g.side]
		if room_mode()=="连接中":mode="局域网  ·  连接中"
		button("network",mode,W-321,46,176,46,g.online)
	if g.tour:
		button("walk","自由漫游",W-529,46,120,46,not g.photo.enabled and not g.race.enabled)
		button("photo","取景赛  P",W-402,46,120,46,g.photo.enabled)
		button("race","彩门赛  G",W-275,46,120,46,g.race.enabled)
		for i in g.terrain.spots.size():
			var item=g.terrain.spots[i]
			var p=project(item.target)
			p+= [Vector2(58,-54),Vector2(-127,-67),Vector2(58,3),Vector2(-68,25),Vector2(-98,14),Vector2(-80,-32)][i]
			draw_line(project(item.target),p,Color(C,.8),1.4,true)
			var target=Rect2(p-Vector2(58,19),Vector2(116,38))
			button("spot"+str(i),item.name,target.position.x,target.position.y,116,38,i==g.selected)
	else:
		for i in 5:
			var p=project(g.terrain.at(g.SITES[i],2.5))
			if g.online and p.x>W-555. and p.y<455.:
				var anchor=p
				p.x=W-562.
				draw_line(anchor,p,Color(WHITE,.72),1.4,true)
			var col=g.TEAM[g.control_side[i]]
			var chosen=g.selected==i+1
			mark(p,LETTERS[i],col,chosen)
			label(g.NAMES[i],p.x,p.y+54,17,WHITE,bold,true,true)
			if g.control_side[i]==g.side:areas.append([Rect2(p-Vector2(48,38),Vector2(96,98)),"spot"+str(i+1)])
		var base=project(g.terrain.at(g.base_point(g.side)))
		mark(base,"+",team_color(g.side),g.selected==0 and g.squad_spawn<0)
		areas.append([Rect2(base-Vector2(35,35),Vector2(70,70)),"spot0"])
		label(SIDES[g.side]+"基地",base.x,base.y+55,16,team_color(g.side),bold,true,true)
	var summary=g.profile.summary(g)
	if not summary.is_empty():label(summary,x,H-234,17,C,bold,false,true)
	label("南京医科大学  /  江宁校区" if g.tour else ("湖畔校区  /  五区争夺" if g.lakeside else "暮澜行动  /  五区争夺"),x,H-183,32,WHITE,bold)
	if g.tour:
		label("3 对 3，按顺序穿过十道彩门。每门按先后得 6 至 1 分，团队总分高者胜。" if g.race.enabled else "六站限时取景，每站 18 秒。和橙队 AI 比拼构图，累积分数更高的一方获胜。" if g.photo.enabled else "选择观赏点，从高空进入校园。数字键 1 至 6 可快速切换。",x,H-139,18,DULL)
		for i in g.terrain.spots.size():button("spot"+str(i),str(i+1)+"   "+g.terrain.spots[i].name,x+i*145,H-103,136,51,g.selected==i)
	else:
		label("12 对 12   ·   棱镜能量枪对战   ·   突破对方护盾，救援队友，争夺五个旗区。",x,H-144,18,DULL)
		for i in 3:button("role"+str(i),str(i+1)+"    "+g.ROLES[i],x+154*i,H-107,146,52,i==g.role)
		label("E   "+g.SKILLS[g.role]+"   /   "+g.INFO[g.role],x+476,H-74,17,team_color(g.side),bold)
	var location=g.terrain.spots[g.selected].name if g.tour else (SIDES[g.side]+"基地" if g.selected==0 else g.NAMES[g.selected-1])
	if g.allow_squad_spawn():location=_spawn_panel(location)
	label("出发点   /   "+location,W-202,H-143,19,WHITE,bold,true,true)
	button("go","开始彩门赛   ↵" if g.race.enabled else "开始取景赛   ↵" if g.photo.enabled else "进入校园   ↵" if g.tour else "开始部署   ↵",W-344,H-115,288,62,false,true)
	if g.online and not g.tour:_room()
func _spawn_panel(location):
	var x=54.
	var y=266.
	var tint=team_color(g.side)
	var members=g.squad_members()
	rect(x,y,253,43+members.size()*43,Color(.012,.028,.041,.89))
	rect(x,y,253,3,tint)
	label("随队部署",x+14,y+29,17,WHITE,bold)
	label("7   /   8   /   9",x+156,y+29,15,tint,num)
	for i in members.size():
		var member=members[i]
		var focus=g.squad_spawn==member.id
		var ready=g.roster.landing(g,member)!=null
		var row=Rect2(x+6,y+40+i*43,241,40)
		var hovered=row.has_point(hover)
		if ready:areas.append([row,"joinmate"+str(i)])
		if focus or (ready and hovered):
			draw_rect(row,Color(tint,.19))
			rect(row.position.x,row.position.y,3,40,tint)
		var cy=row.position.y+26
		label(i+7,x+23,cy,17,tint if ready else DULL,num,true)
		label(member.name,x+47,cy,17,WHITE if ready else DULL,bold)
		label(g.ROLES[member.role] if ready else "不可用",x+207,cy,15,tint if ready else DULL,font,true)
		if not ready:continue
		var p=project(g.terrain.at(member.p,1.6))
		if not p.is_finite():continue
		if focus:location=member.name
		if not focus and not hovered:continue
		draw_circle(p,15,INK)
		draw_arc(p,19.+sin(g.elapsed*4.)*2.,0.,TAU,36,tint,2.,true)
		label(i+7,p.x,p.y+6,18,tint,num,true)
	return location
func _room():
	var x=W-504.
	var y=106.
	var active_room=g.link.mode!=0
	var waiting=g.link.mode==2 and (not g.link.ready_to_play or g.link.snapshot.is_empty())
	var mine=team_color(g.side)
	var count=g.link.team_counts()
	# This entry prevents a click on unused panel space from selecting a map marker.
	areas.append([Rect2(x,y,452,314),"room_panel"])
	rect(x,y,452,314,Color(.012,.028,.043,.965))
	rect(x,y,452,3,mine)
	label("局域网   /   "+room_mode(),x+21,y+39,21,WHITE,bold)
	if active_room and not waiting:label("你在"+SIDES[g.side],x+242,y+38,17,mine,bold)
	button("fold","收起",x+357,y+12,75,36)
	var status=g.link.status
	if g.link.mode==2 and not waiting:status="已连接房主    /    "+("湖畔争夺" if g.link.snapshot.get("lake",true) else "暮澜争夺")
	label(status,x+21,y+78,17,DULL,bold)
	if active_room and not waiting:
		label("真人",x+21,y+111,16,DULL,bold)
		label("蓝队    %d 人"%count[0],x+93,y+111,17,C,bold)
		label("橙队    %d 人"%count[1],x+219,y+111,17,ORANGE,bold)
		label("%d / 4"%(count[0]+count[1]),x+375,y+111,17,WHITE,num)
	else:
		label("等待房主分配队伍" if waiting else "合作同队出发，对抗自动分队。最多 4 名真人。",x+21,y+111,16,DULL)
	button("host","合作建房",x+20,y+132,128,43,g.link.mode==1 and not g.link.versus)
	button("versus","对抗建房",x+157,y+132,128,43,g.link.mode==1 and g.link.versus)
	if active_room:button("solo","退出房间",x+294,y+132,138,43)
	else:button("fold","返回单人",x+294,y+132,138,43)
	label("房主 IP 地址",x+21,y+206,16,DULL,bold)
	field.position=Vector2(x+20,y+218)
	field.show()
	button("join","加入房间",x+291,y+218,141,44,g.link.mode==2)
	var advice="选择和房主相同的地图，输入地址后加入。"
	if g.link.mode==1:advice="请将本机的局域网 IP 告知队友，再开始部署。"
	elif g.link.mode==2 and not waiting:
		advice="已同步对局，可以部署。" if g.link.snapshot.get("started",false) else "等待房主开始部署。"
	if g.link.mode==2 and not waiting and g.link.snapshot.get("lake",true)!=g.lakeside:advice="地图不同，请选择房主所在地图后重新加入。"
	label(advice,x+21,y+294,15,DULL)
func _pause():
	rect(0,0,W,H,Color(.008,.02,.029,.69))
	var x=W*.5-170
	label("暂停" if g.link.mode==0 else "对局进行中",W*.5,H*.5-154,36,WHITE,bold,true)
	button("resume","继续",x,H*.5-106,340,53,false,true)
	button("menu","退出本轮彩门赛" if g.race.underway else "退出本轮取景赛" if g.photo.underway else "重新选择出发点",x,H*.5-42,340,53)
	button("reset" if g.link.mode==0 else "leave","结束并返回菜单" if g.link.mode==0 else "退出房间",x,H*.5+22,340,53)
	button("options","游戏设置",x,H*.5+86,166,53)
	button("exit","退出游戏",x+174,H*.5+86,166,53)
	label("F11  全屏       M  声音       H  隐藏界面",W*.5,H*.5+197,17,DULL,font,true)
func _results():
	if g.photo.enabled:g.photo.results(self);return
	if g.race.enabled:g.race.results(self);return
	rect(0,0,W,H,Color(.013,.028,.042,.77))
	var c=W*.5
	var y=H*.5
	if g.link.mode!=0:
		y-=106.
		_ranking(c-354,y+240,708)
	label("湖 畔 争 夺     /     行 动 结 算" if g.lakeside else "暮 澜 行 动     /     行 动 结 算",c,y-190,18,DULL,bold,true)
	var won=g.points[g.side]>g.points[1-g.side]
	var tied=is_equal_approx(g.points[0],g.points[1])
	var winner=g.side if won else 1-g.side
	label("势均力敌" if tied else SIDES[winner]+"胜利",c,y-100,61,WHITE if tied else team_color(winner),bold,true)
	for team in 2:
		var offset=-134 if team==0 else 134
		var name=SIDES[team]+("  ·  我方" if team==g.side else "")
		label(name,c+offset,y-52,18,team_color(team),bold,true)
		label(str(ceili(g.points[team])),c+offset,y+5,47,WHITE,num,true)
	label("/",c,y,35,DULL,num,true)
	label("击破  %d     ·     救援  %d     ·     重新部署  %d     ·     占领  %d     ·     协同  %d     ·     积分  %d"%[g.relay.local.outs,g.relay.local.saves,g.relay.local.returns,g.caps,g.relay.local.missions,int(g.score)],c,y+64,20,DULL,bold,true)
	if g.link.mode==1:
		button("reset","下一局   ↵",c-235,y+120,226,61,false,true)
		button("leave","退出房间",c+9,y+120,226,61)
		label("房间保留，所有队员将一起返回部署。",c,y+221,17,DULL,font,true)
	elif g.link.mode==2:
		label("等待房主开局",c,y+135,23,team_color(g.side),bold,true)
		button("leave","退出房间",c-130,y+166,260,54)
	else:button("reset","返回部署   ↵",c-145,y+120,290,61,false,true)

func _play():
	var c=W*.5
	gradient(0,0,W,165,Color(.01,.02,.04,.48),Color(0,0,0,0))
	gradient(0,H-165,W,165,Color(0,0,0,0),Color(.007,.016,.026,.65))
	var ms=roundi(rad_to_deg(-g.yaw))
	for i in range(-50,51):
		var angle=posmod(ms+i,360)
		var x=c+i*5.
		if angle%5==0:
			var offset=17 if g.tour else 113
			rect(x,offset,1.2,9. if angle%15==0 else 4.,Color(WHITE,.76))
			if angle%30==0:label(["北","东","南","西"][angle/90] if angle%90==0 else str(angle),x,offset+28,14,WHITE,bold,true,true)
	if g.tour:
		label("江宁校区",43,58,30,WHITE,bold,false,true)
		label("实景漫游    /    "+g.terrain.spots[g.selected].name,44,92,18,C,bold,false,true)
		if g.swim:
			_swim_info()
			return
		label("WASD  移动      Shift  奔跑      空格  跳跃      Ctrl  下潜      V  视角      R  换地点      H  隐藏界面      Esc  菜单",c,H-39,18,WHITE,font,true,true)
		return
	var remain=ceili(g.timer)
	label("%02d : %02d"%[remain/60,remain%60],c,47,23,WHITE,num,true,true)
	for team in 2:
		var col=team_color(team)
		label(SIDES[team]+("  ·  我方" if team==g.side else ""),c+(-205 if team==0 else 205),65,15,col,bold,true,true)
		var length=176*g.points[team]/g.STRENGTH
		rect(c+(-251 if team==0 else 75),33,176,6,Color(BLACK,.64))
		rect(c-75-length if team==0 else c+75,33,length,6,col)
		label(str(ceili(g.points[team])),c+(-288 if team==0 else 288),46,29,col,num,true,true)
	for i in 5:
		var tint=g.TEAM[g.control_side[i]]
		mark(Vector2(c+(i-2)*48,78),LETTERS[i],tint,g.control_side[i]!=2,true)
		if i==g.bonus_site:draw_arc(Vector2(c+(i-2)*48,78),21.,0.,TAU,36,GOLD,2.4,true)
		var world=g.terrain.at(g.SITES[i],7.9)
		if g.camera.is_position_behind(world):continue
		var p=project(world)
		if p.x<20 or p.x>W-20 or p.y<153 or p.y>H-110:continue
		mark(p,LETTERS[i],tint,g.order_time>0 and g.squad==i,true)
		label(str(roundi(g.pos.distance_to(g.SITES[i])))+" m",p.x,p.y+35,14,WHITE,num,true,true)
	if g.relay.down():
		g.relay.draw(self)
		preload("res://src/squad_ui.gd").draw(self,g)
		if Input.is_key_pressed(KEY_TAB) and not g.paused:_scoreboard()
		return
	for u in g.units:
		if not _allied(u) or u.status.energy==0 or g.pos.distance_to(u.p)>45.:continue
		var top=u.body.position+Vector3.UP*2.04
		if not g.camera.is_position_behind(top):
			var p=project(top)
			if not p.is_finite() or not Rect2(0,0,W,H).has_point(p):continue
			draw_colored_polygon(PackedVector2Array([p+Vector2(-5,-6),p+Vector2(5,-6),p]),team_color(g.side))
	for v in g.visitors.values():
		if not _allied(v) or v.status.energy==0 or g.pos.distance_to(v.p)>45.:continue
		var top=v.body.position+Vector3.UP*2.1
		if v.body.visible and not g.camera.is_position_behind(top):
			var p=project(top)
			if not p.is_finite() or not Rect2(0,0,W,H).has_point(p):continue
			label(callsign(v.id-g.relay.PERSON),p.x,p.y,17,team_color(g.side),bold,true,true)
	if g.current_site>=0:
		var i=g.current_site
		label(LETTERS[i]+"    "+g.NAMES[i]+"     "+owner(g.control_side[i]),c,199,23,WHITE,bold,true,true)
		rect(c-120,215,240,7,BLACK)
		rect(c-120,215,120*(1.+g.claims[i]),7,C)
		rect(c+120*g.claims[i],215,120*(1.-g.claims[i]),7,ORANGE)
	if g.bonus_site>=0:
		label("双倍区    "+LETTERS[g.bonus_site]+"    "+g.NAMES[g.bonus_site]+"     %02ds"%ceili(g.bonus_seconds),W-200,56,19,GOLD,bold,true,true)
	var center=Vector2(c,H*.5)
	draw_circle(center,2.3,WHITE)
	for i in 4:
		var d=Vector2.RIGHT.rotated(i*PI/2.)
		draw_line(center+d*8,center+d*14,Color(WHITE,.78),1.8,true)
	var mini=Vector2(155,H-147)
	draw_circle(mini,110,Color(.012,.032,.045,.77))
	draw_arc(mini,110,0,TAU,96,Color(WHITE,.49),1.5,true)
	for z in [-42,42]:
		draw_line(mini+Vector2(-91,z*.69),mini+Vector2(91,z*.69),Color(WHITE,.26),4.)
	if g.lakeside:
		var canal=PackedVector2Array()
		for z in range(-130,131,3):canal.append(mini+Vector2(g.terrain.axis(z),z)*.69)
		draw_polyline(canal,Color(.17,.43,.57,.73),11.,true)
		for x in [-42.,8.,33.]:
			draw_line(mini+Vector2(x*.69,-71),mini+Vector2(x*.69,71),Color(WHITE,.26),4.)
		draw_arc(mini+Vector2(5.5,0),10.,0.,TAU,32,Color(WHITE,.5),2.,true)
	else:
		draw_line(mini-Vector2(107,0),mini+Vector2(107,0),Color(.17,.43,.57,.54),16.)
		for x in [-82,0,82]:
			draw_line(mini+Vector2(x*.69,-71),mini+Vector2(x*.69,71),Color(WHITE,.26),4.)
	for i in 5:
		var pt=mini+g.SITES[i]*.69
		draw_circle(pt,10,g.TEAM[g.control_side[i]])
		label(LETTERS[i],pt.x,pt.y+5,14,INK,num,true)
	for u in g.units:
		if _allied(u) and u.status.energy>0:draw_circle(mini+u.p*.69,2.5,team_color(g.side))
	for v in g.visitors.values():
		if not _allied(v):continue
		var dot=mini+v.p.limit_length(148)*.69
		if v.status.energy>0:
			draw_circle(dot,5.,INK)
			draw_circle(dot,3.8,team_color(g.side))
		else:
			rect(dot.x-4,dot.y-1.2,8,2.4,Color("75ffbd"))
			rect(dot.x-1.2,dot.y-4,2.4,8,Color("75ffbd"))
	var q=mini+g.pos.limit_length(148)*.69
	var dir=Vector2.UP.rotated(-g.yaw)
	draw_colored_polygon(PackedVector2Array([q+dir*10.,q+dir.rotated(2.39)*8.,q+dir.rotated(-2.39)*8.]),WHITE)
	label("N",mini.x,mini.y-116,15,WHITE,num,true,true)
	label(g.ROLES[g.role]+"    /    "+str(int(g.score))+" 分",294,H-75,21,WHITE,bold,false,true)
	if g.swim:_swim_info()
	else:label("B   下车     W   加速     A/D   转向     空格   刹车     V   视角" if g.riding else "左键   射击      右键   聚焦      R   充能      B   骑行      F   部署      V   视角",294,H-41,16,DULL,font,false,true)
	label(g.SKILLS[g.role]+"    "+("就绪" if g.cooldown<=0 else "%.1f s"%g.cooldown),W-165,H-86,25,team_color(g.side),bold,true,true)
	label("E  能力    /    Shift  加速" if g.riding else "E  能力    /    Q  小队目标",W-165,H-52,17,WHITE,font,true,true)
	g.relay.draw(self)
	preload("res://src/squad_ui.gd").draw(self,g)
	if Input.is_key_pressed(KEY_TAB) and not g.paused:
		_scoreboard()
		return
	if g.riding:
		label("%02d km/h     /     %04d m"%[roundi(g.bike_speed*3.6),int(g.travelled)],c,H-111,21,C,num,true,true)
	elif not g.swim and g.timer>g.DURATION-9 and g.relay.aiming<.05 and g.alert_time<=0.:
		label("WASD  移动     Shift  奔跑     空格  跳跃     Ctrl  蹲下 / 下潜     Tab  计分板",c,H-168,17,WHITE,font,true,true)

func _swim_info():
	var x=W*.5 if g.tour else 294.
	var below=g.water_depth>.31
	var line=("潜水  %.1f m"%g.water_depth if below else "游泳")+"     /     Shift  加速      Ctrl  下潜      空格  上浮      V  视角"
	label(line,x,H-41,17,WHITE,bold,g.tour,true)
func callsign(id):
	if id==1:return "房主"
	var slot=g.link.seats.get(id,g.link.teams.keys().find(id)+1)-1
	return "队员 "+str(slot+1) if slot>=0 else "队员"
func _ranking(x,y,width):
	var rows=g.player_rows()
	var board=Color(.012,.029,.042,.966)
	rect(x,y,width,231,board)
	rect(x,y,width,3,team_color(g.side))
	label("真人排名",x+24,y+38,21,WHITE,bold)
	label("第 %02d 局"%g.current_round,x+width-71,y+37,16,DULL,bold,true)
	var cols=[.11,.38,.56,.68,.80,.92]
	var names=["玩家","角色","击破","救援","占领","积分"]
	for j in cols.size():
		label(names[j],x+width*cols[j],y+73,15,DULL,bold,true)
	for i in rows.size():
		var row=rows[i]
		var cy=y+108+32*i
		var tint=team_color(row.team)
		if row.self:rect(x+10,cy-23,width-20,30,Color(tint,.125))
		rect(x+10,cy-22,3,27,tint)
		var tag=callsign(row.id)
		if row.self:tag+=" · 我"
		var values=[tag,g.ROLES[row.role],row.outs,row.saves,row.caps,row.score]
		for j in cols.size():
			label(values[j],x+width*cols[j]+(10 if j==0 else 0),cy,16 if j<2 else 18,tint if j==0 else WHITE,bold if j<2 else num,true)
func _scoreboard():
	var c=W*.5
	var y=H*.5
	if g.link.mode!=0:
		y-=123.
		_ranking(c-368,y+248,736)
	var own=team_color(g.side)
	var people=g.link.team_counts()
	rect(c-368,y-236,736,472,Color(.01,.025,.035,.955))
	rect(c-368,y-236,736,3,own)
	label("区域概况   /   "+SIDES[g.side],c-326,y-181,24,own,bold)
	label(room_mode()+"    ·    真人",c+19,y-181,16,DULL,bold,true)
	label("蓝队   %d"%people[0],c+155,y-181,17,C,bold,true)
	label("橙队   %d"%people[1],c+275,y-181,17,ORANGE,bold,true)
	for j in 5:
		var line=y-115+j*48
		var tint=g.TEAM[g.control_side[j]]
		mark(Vector2(c-302,line-6),LETTERS[j],tint,false,true)
		label(g.NAMES[j],c-261,line,18,WHITE,bold)
		rect(c-80,line-13,245,7,ORANGE)
		rect(c-80,line-13,122.5*(1.+g.claims[j]),7,C)
		label(owner(g.control_side[j]),c+211,line,17,tint,bold)
	rect(c-326,y+119,652,1,Color(DULL,.26))
	label("击破  %d     /     救援  %d     /     占领  %d     /     积分  %d"%[g.relay.local.outs,g.relay.local.saves,g.caps,int(g.score)],c,y+167,19,own,bold,true)
	label("蓝队   %d      /      橙队   %d"%[ceili(g.points[0]),ceili(g.points[1])],c,y+205,17,WHITE,bold,true)
