extends RefCounted
## Ground-floor through-hall. Architecture, furniture and collision share one origin.
var w
var center:Vector2
var half:Vector2
var level:float
var origin:Vector3
var kind:String
var title:String
var floors:int
var bounds:Rect2
var furniture:Array[Rect2]=[]
var lights=[]
var portals=[]
const OPEN=3.10

func _init(world,p,extent,category,count):
	w=world
	center=p
	half=extent
	kind=category
	floors=count
	level=w.natural_height(p)+.1
	origin=Vector3(p.x,level,p.y)
	title="图书馆" if kind=="library" else "水岸咖啡"
	bounds=Rect2(center-half,half*2.)
	for d in [Vector2.DOWN,Vector2.LEFT,Vector2.UP,Vector2.RIGHT]:
		portals.append(center+half*d)

func box(key,x,y,z,sx,sy,sz,angle=0.):
	w.box(key,origin+Vector3(x,y,z),Vector3(sx,sy,sz),angle)
func block(x,z,sx,sz):
	var size=Vector2(sx,sz)
	var r=Rect2(center+Vector2(x,z)-size*.5,size)
	furniture.append(r)
	w.solid.append(r)
func text(value,x,y,z,size,angle=0.,color="fff2dc"):
	w.label3(value,origin+Vector3(x,y,z),size,angle,color)

func _materials():
	if w.mats.has("hall_tile"):return
	for key in ["hall_tile","hall_oak"]:
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://art/hall_tile.gdshader")
		mat.set_shader_parameter("oak",key=="hall_oak")
		mat.set_shader_parameter("grain",preload("res://assets/weathered_brown_planks.jpg") if key=="hall_oak" else preload("res://assets/concrete_wall_004.jpg"))
		mat.set_shader_parameter("relief",preload("res://assets/concrete_wall_004_normal.jpg"))
		w.mats[key]=mat
	var glass=w.simple("8fbdc3",.1,.11)
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(.44,.68,.71,.125)
	glass.cull_mode=BaseMaterial3D.CULL_DISABLED
	w.mats["hall_pane"]=glass
	w.mats["hall_ivory"]=w.simple("e9e2cf",0.,.77)
	w.mats["hall_walnut"]=w.simple("775039",.08,.5)
	w.mats["hall_green"]=w.simple("174548",.2,.36)
	w.mats["hall_lamp"]=w.simple("fff1d6",.04,.36,2.4)
	w.mats["hall_trim"]=w.simple("b58e55",.49,.34)
	w.mats["hall_ceiling"]=w.simple("d4cdbf",0.,.82)

func build():
	_materials()
	var x=half.x
	var z=half.y
	var library=kind=="library"
	var accent="hall_green" if library else "hall_walnut"
	box("dark",0,-.52,0,x*2+.21,.84,z*2+.21)
	box("hall_tile" if library else "hall_oak",0,-.064,0,x*2+.39,.128,z*2+.39)
	box("hall_ceiling",0,4.22,0,x*2+.45,.28,z*2+.45)
	# Reveal joints, luminous rails and raised metal inlays along the two aisles.
	for s in [-1.,1.]:
		for axis in 2:
			var length=(x if axis==0 else z)*2.
			var a=PI*.5*axis
			var at=Basis(Vector3.UP,a)*Vector3(0,0,2.73*s)
			box("hall_trim",at.x,.003,at.z,length,.006,.048,a)
			box(accent,at.x,4.018,at.z,length,.119,.315,a)
			box("hall_lamp",at.x,3.952,at.z,length-.34,.025,.088,a)
	for i in range(-int(x)+1,int(x),2):
		box("edge",i,4.063,0,.019,.032,2.*z)
	for j in range(-int(z)+1,int(z),2):
		box("edge",0,4.06,j,2.*x,.034,.02)
	for i in range(-4,5):
		for s in [-1.,1.]:
			var x1=(x-2.)*i/4.
			box("frame",x1,4.025,s*z*.64,1.61,.094,.39)
			box("hall_lamp",x1,3.969,s*z*.64,1.49,.029,.29)
	for i in 4:_wall(i,accent)
	for x1 in [-.71,0.,.71]:
		for z1 in [-.53,.53]:
			var light=OmniLight3D.new()
			w.add_child(light)
			light.position=origin+Vector3(x1*x,3.49,z1*z)
			light.light_color=Color("fff1d9") if library else Color("ffdbab")
			light.light_energy=2.1
			light.omni_range=10.8
			light.omni_attenuation=1.14
			light.distance_fade_enabled=true
			light.distance_fade_begin=32.
			light.distance_fade_length=17.
			lights.append(light)
	_upper(accent)
	if library:preload("res://src/reading_room.gd").furnish(self)
	else:preload("res://src/cafe_room.gd").furnish(self)

func _wall(index,accent):
	var angle=index*PI*.5
	var frame=Basis(Vector3.UP,angle)
	var across=half.x if index%2==0 else half.y
	var depth=half.y if index%2==0 else half.x
	var part=func(key,x,y,z,sx,sy,sz):
		var p=frame*Vector3(x,y,z+depth)
		box(key,p.x,p.y,p.z,sx,sy,sz,angle)
	for s in [-1.,1.]:
		var length=across-OPEN
		var middle=(across+OPEN)*.5*s
		var reach=Vector2(middle,depth).rotated(-angle)
		var span=Vector2(length,.42) if index%2==0 else Vector2(.42,length)
		w.solid.append(Rect2(center+reach-span*.5,span))
		part.call("stone",middle,.32,0,length,.64,.33)
		part.call(accent,middle,.682,0,length,.087,.395)
		part.call("hall_pane",middle,2.205,0,length,2.97,.048)
		part.call("frame",middle,3.58,0,length,.108,.18)
		part.call("frame",middle,2.93,0,length,.065,.125)
		var bays=maxi(1,roundi(length/2.25))
		for j in range(bays+1):
			var px=s*(OPEN+j*length/bays)
			part.call("frame",px,2.135,0,.106,3.03,.17)
			if j%3==0 and j!=0:part.call("stone",px,2.04,.12,.35,4.06,.53)
		part.call(accent,s*(OPEN+.095),1.94,0,.26,3.88,.68)
		part.call("hall_trim",s*(OPEN+.095),1.94,.35,.056,3.88,.044)
		part.call("hall_lamp",s*(OPEN+.095),1.87,-.35,.036,2.91,.036)
	part.call("stone",0,3.88,0,across*2+.15,.45,.52)
	part.call("hall_trim",0,3.545,.86,7.54,.082,2.22)
	part.call(accent,0,3.303,.94,7.34,.41,2.09)
	part.call("hall_lamp",0,3.088,.97,6.54,.028,.091)
	part.call(accent,0,3.39,-.16,6.38,.63,.33)
	part.call("hall_trim",0,.014,0,6.18,.027,.46)
	var label=frame*Vector3(0,3.31,depth+2.023)
	text(("阅  览  厅     /     LIBRARY" if kind=="library" else "水 岸 咖 啡     /     CAFÉ"),label.x,label.y,label.z,.259,angle)
	var inner=frame*Vector3(0,3.355,depth-.35)
	text("出 口      EXIT",inner.x,inner.y,inner.z,.224,angle+PI,"efffe6")

func _upper(accent):
	var x=half.x
	var z=half.y
	var h=3.75*floors
	var shell="stone" if kind=="library" else "brick"
	box("facade",0,4.36+h*.5,0,2.*x,h,z*2.)
	for s in [-1.,1.]:
		for axis in 2:
			var angle=axis*PI*.5
			var depth=z if axis==0 else x
			var span=x if axis==0 else z
			var frame=Basis(Vector3.UP,angle)
			for i in floors:
				var p=frame*Vector3(0,4.66+i*3.75,s*depth)
				box(shell,p.x,p.y,p.z,span*2+.42,.71,.51,angle)
				box("frame",p.x,p.y+.41,p.z,span*2+.59,.11,.76,angle)
			var n=ceili(span*2./3.75)
			for i in range(n+1):
				var p=frame*Vector3(span*(float(i)*2./n-1.),4.36+h*.5,s*(depth+.12))
				box(shell,p.x,p.y,p.z,.39,h,.61,angle)
				var q=frame*Vector3(.21,0,s*.29)
				box("hall_trim",p.x+q.x,p.y,p.z+q.z,.073,h,.092,angle)
		var front=0. if s>0 else PI
		box(accent,0,4.36+h*.5,s*(z+.54),x*.69,h,.41)
		box("facade",0,4.36+h*.5,s*(z+.79),x*.59,h-.42,.18)
		for i in range(-3,4):
			box("hall_trim",i*x*.097,4.36+h*.5,s*(z+.95),.095,h,.26)
		box(shell,0,3.1+h,s*(z+1.06),13.8,2.34,.31)
		text("图  书  馆" if kind=="library" else "创  新  中  心",0,3.12+h,s*(z+1.28),1.36,front,"35434a" if kind=="library" else "fff1db")
	var roof=h+4.36
	box("sill",0,roof,0,2.*x+1.32,.59,2.*z+1.)
	box("stone",0,roof+.38,0,2.*x+1.44,.27,2.*z+1.18)
	box("dark",0,roof+.54,0,2.*x-.25,.17,2.*z-.25)
	for s in [-1.,1.]:
		box("edge",0,roof+.85,s*z,2.*x,.74,.35)
		box("edge",s*x,roof+.85,0,.35,.74,2.*z)
		box("solar",s*x*.49,roof+1.,z*.42,x*.72,.28,3.2)
		for j in range(3):
			var u=s*(2.7+j*2.81)
			box("porcelain",u,roof+1.15,-z*.39,2.4,1.1,2.13)
			box("frame",u,roof+1.72,-z*.39,2.12,.052,1.79)
			for k in [-1,0,1]:box("edge",u+k*.54,roof+1.76,-z*.39,.097,.043,1.83)
