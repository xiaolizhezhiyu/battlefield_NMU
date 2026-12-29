extends RefCounted
# A six-round framing contest. Each side keeps its best composition per landmark.
const ROUND=18.0
const FOV=[57.,64.,73.,43.,58.,52.]
const COMPOSE=[Vector2(.52,.48),Vector2(.46,.51),Vector2(.57,.53),Vector2(.47,.46),Vector2(.52,.47),Vector2(.46,.48)]
var game
var enabled=false
var underway=false
var step=0
var first=0
var remaining=ROUND
var scores=[0,0]
var best=[0,0]
var shutter=0.
var frozen=0.
var lens=72.
var aim=Vector2.ZERO
var quality=0
var tally=[]
var thumbnails=[]
var winner=""
var round_over=false
var variation=RandomNumberGenerator.new()
var rival_aim=Vector2.ZERO
var rival_zoom=75.
var rival_delay=0.
var rival_goal=Vector2.ZERO
var seed_zoom=0.
var shots=0
var saved_best=0
var session=0
func reset():
	underway=false
	step=0
	scores=[0,0]
	tally.clear()
	thumbnails.clear()
	session+=1
func start():
	if not underway:
		reset()
		underway=true
		first=game.selected
	game.third_person=false
	remaining=ROUND
	shutter=0.
	frozen=0.
	round_over=false
	best=[0,0]
	quality=0
	shots=0
	lens=74.
	variation.randomize()
	rival_aim=Vector2(.28,.69)
	rival_zoom=75.
	rival_delay=2.4
	rival_goal=Vector2(.5,.5)
	seed_zoom=71.
	winner=""
	thumbnails.append(null)
func _grade(point:Vector2,fov:float)->int:
	var idx=game.selected
	var framing=clampf(1.-point.distance_to(COMPOSE[idx])*4.5,0.,1.)
	var scale=clampf(1.-absf(fov-FOV[idx])*.037,0.,1.)
	return roundi(framing*(56.+44.*scale))
func tick(dt):
	if not underway:return
	shutter=maxf(0.,shutter-dt)
	if round_over:
		frozen-=dt
		if frozen<=0.:
			if step==5:
				underway=false
				game.points=scores.duplicate()
				game._finish()
			else:
				step+=1
				game.selected=(first+step)%6
				game._menu()
				game.deploy()
		return
	remaining=maxf(0.,remaining-dt)
	var target=game.terrain.spots[game.selected].target
	var cam=game.camera
	var size=game.get_viewport().get_visible_rect().size
	aim=cam.unproject_position(target)/size
	quality=0 if cam.is_position_behind(target) else _grade(aim,cam.fov)
	rival_delay-=dt
	rival_aim=rival_aim.lerp(rival_goal,1.-exp(-dt*1.5))
	rival_zoom=lerpf(rival_zoom,seed_zoom,1.-exp(-dt*1.2))
	if rival_delay<=0.:
		best[1]=maxi(best[1],_grade(rival_aim,rival_zoom))
		var err=lerpf(.021,.106,remaining/ROUND)
		rival_goal=COMPOSE[game.selected]+Vector2.RIGHT.rotated(variation.randf()*TAU)*variation.randf_range(.013,err+.017)
		seed_zoom=FOV[game.selected]+variation.randf_range(-10.,10.)
		rival_delay=variation.randf_range(2.25,3.2)
	if remaining<=0.:
		round_over=true
		frozen=2.3
		scores[0]+=best[0]
		scores[1]+=best[1]
		tally.append([game.terrain.spots[game.selected].name,best[0],best[1]])
		winner="平局" if best[0]==best[1] else ("蓝队胜出" if best[0]>best[1] else "橙队胜出")
		game.audio.cue("claim")
func snap():
	if not underway or shutter>0. or round_over:return
	if quality<1:
		game.notice("将白色圆点移入金色取景环",1.2)
		return
	shots+=1
	shutter=.48
	game.audio.cue("click")
	if quality<=best[0]:return
	best[0]=quality
	var s=session
	var k=step
	var ui=game.hud
	ui.hide()
	await RenderingServer.frame_post_draw
	if not is_instance_valid(ui):return
	ui.show()
	if session!=s or not underway or k!=step:return
	var image=game.get_viewport().get_texture().get_image()
	if not image or image.is_empty():return
	image.resize(384,216,Image.INTERPOLATE_BILINEAR)
	thumbnails[k]=ImageTexture.create_from_image(image)
func draw(ui):
	var w=ui.W
	var h=ui.H
	var center=w*.5
	var goal=COMPOSE[game.selected]*ui.size
	var actual=aim*ui.size
	var name=game.terrain.spots[game.selected].name
	ui.gradient(0,0,w,180,Color(.012,.02,.028,.8),Color(0,0,0,0))
	ui.gradient(0,h-170,w,170,Color(0,0,0,0),Color(.01,.02,.03,.9))
	ui.label("江宁  /  取景赛",47,62,25,ui.WHITE,ui.bold)
	ui.label("%02d / 06     %s"%[step+1,name],47,99,18,ui.GOLD,ui.bold)
	ui.label("蓝队   %03d"%scores[0],center-162,61,23,ui.C,ui.bold,true,true)
	ui.label("%02d s"%ceili(remaining),center,65,33,ui.WHITE if remaining>5 else ui.ORANGE,ui.num,true,true)
	ui.label("%03d   橙队 AI"%scores[1],center+162,61,23,ui.ORANGE,ui.bold,true,true)
	ui.rect(center-225,83,450,3,Color(0,0,0,.42))
	ui.rect(center-225,83,450*remaining/ROUND,3,ui.GOLD)
	if round_over:
		ui.rect(center-235,h*.5-76,470,152,ui.BLACK)
		ui.label(name+"    /    "+winner,center,h*.5-22,27,ui.WHITE,ui.bold,true)
		ui.label("%d     :     %d"%best,center,h*.5+44,43,ui.GOLD,ui.num,true)
		return
	var window=Rect2(w*.13,h*.17,w*.74,h*.64)
	for corner in [window.position,window.end,Vector2(window.position.x,window.end.y),Vector2(window.end.x,window.position.y)]:
		var side=(window.get_center()-corner).sign()
		ui.draw_line(corner,corner+Vector2(side.x*33.,0),ui.WHITE,2.)
		ui.draw_line(corner,corner+Vector2(0,side.y*33.),ui.WHITE,2.)
	for f in [1./3.,2./3.]:
		var x=window.position.x+window.size.x*f
		var y=window.position.y+window.size.y*f
		ui.draw_line(Vector2(x,window.position.y),Vector2(x,window.end.y),Color(1,1,1,.19),1.)
		ui.draw_line(Vector2(window.position.x,y),Vector2(window.end.x,y),Color(1,1,1,.19),1.)
	ui.draw_arc(goal,26.,0,TAU,55,ui.C if quality>85 else ui.GOLD,2.4,true)
	ui.draw_circle(actual.clamp(window.position,window.end),6.,Color(0,0,0,.67))
	ui.draw_circle(actual.clamp(window.position,window.end),4.,ui.WHITE)
	ui.label("本轮最佳   %d   /   %d"%best,w-191,63,21,ui.WHITE,ui.bold,true,true)
	ui.label("取景  %d     ·     视角  %d° / %d°"%[quality,roundi(game.camera.fov),roundi(FOV[game.selected])],center,h-89,24,ui.C if quality>=85 else ui.WHITE,ui.bold,true,true)
	ui.label("鼠标移动白点至金环     /     滚轮调整视角     /     单击拍照，保留最高分",center,h-46,18,ui.WHITE,ui.font,true,true)
	if shutter>.34:ui.rect(0,0,w,h,Color(1,1,1,.32*(shutter-.34)/.14))
func results(ui):
	var c=ui.W*.5
	var y=ui.H*.5
	ui.rect(0,0,ui.W,ui.H,Color(.01,.024,.036,.88))
	ui.label("江宁取景赛     /     六站影集",c,83,22,ui.GOLD,ui.bold,true)
	var outcome="平局" if scores[0]==scores[1] else ("蓝队胜利" if scores[0]>scores[1] else "橙队胜利")
	ui.label("%s     %d  :  %d"%[outcome,scores[0],scores[1]],c,155,47,ui.WHITE,ui.bold,true)
	for i in tally.size():
		var p=Vector2(c+(i%3-1)*357.-164.,y-236.+floori(i/3.)*244.)
		var area=Rect2(p,Vector2(328,184))
		ui.draw_rect(area,ui.BLACK)
		if thumbnails[i]:ui.draw_texture_rect(thumbnails[i],area,false)
		else:ui.label("未拍摄",p.x+164,p.y+103,19,ui.DULL,ui.font,true)
		ui.label(tally[i][0],p.x,p.y+215,18,ui.WHITE,ui.bold)
		ui.label("%d   /   %d"%[tally[i][1],tally[i][2]],p.x+267,p.y+215,21,ui.C if tally[i][1]>tally[i][2] else ui.ORANGE,ui.num,true)
	ui.button("reset","返回部署   ↵",c-145,ui.H-105,290,58,false,true)
