extends RefCounted

# Only the playing-field surface is flat. All architecture is built from solid
# masses and modular facade elements, sharing the park's material batches.
static func build(w):
	w.mats["court_teal"]=w.simple("297178",.22,.51)
	w.mats["court_sand"]=w.simple("d5c8ae",.11,.69)
	w.mats["court_ice"]=w.simple("eee7d6",.25,.38)
	w.mats["court_bronze"]=w.simple("ae794c",.44,.39)
	_athletics(w)
	# Two parallel teaching wings around an open, walkable courtyard.
	w.building(Vector2(-84,-13),64.,10.,5,"知 行 楼",0)
	w.building(Vector2(-80,15),60.,10.,4,"格 物 楼",0,PI)
	for x in [-106.,-56.]:
		_gallery(w,Vector2(x,1),Vector2(4.8,18.4),5.5)
	_gallery(w,Vector2(-106,1),Vector2(4.55,18.4),12.95)
	# Stepped southern faculty court with an overhead pedestrian link.
	w.building(Vector2(-101,84),38.,16.,5,"明 辨 馆",0,PI)
	w.building(Vector2(-60,78),25.,12.,7,"循 证 楼",1,-PI/2.)
	_gallery(w,Vector2(-74.,85.),Vector2(16.2,4.),7.9)
	# Four residential bars, with open inner courts.
	for i in 2:
		for j in 2:
			var x=53.+i*46.+j*2.
			var z=-90.+j*27.
			w.building(Vector2(x,z),33.,10.5,5+(i+j)%2,"松 苑  %02d"%(i*2+j+1),0,PI*j)
			for k in range(-3,4):
				var bx=x+k*4.25
				for level in range(1,5):
					var h=level*3.75+.88
					var back=1. if j else -1.
					w.box("court_sand",Vector3(bx,h,z+back*5.84),Vector3(3.32,.17,1.08))
					w.box("court_teal",Vector3(bx,h+.47,z+back*6.32),Vector3(3.28,.75,.085))
					w.box("frame",Vector3(bx,h+1.055,z+back*6.32),Vector3(3.36,.066,.093))
					for side in [-1,1]:
						w.box("frame",Vector3(bx+side*1.59,h+.58,z+back*6.32),Vector3(.069,1.04,.105))
						w.box("court_sand",Vector3(bx+side*1.61,h+.48,z+back*5.86),Vector3(.106,.86,.94))
	# East reading hall, detached auditorium and irregular roof lantern.
	w.building(Vector2(108.,5.),24.,17.,3,"礼  堂",0,PI,true)
	_gallery(w,Vector2(91.5,1.),Vector2(9.3,4.3),4.55)
	for i in range(-4,5):
		var e=abs(i)
		w.box("court_sand",Vector3(108+i*2.68,13.42+(4-e)*.51,5),Vector3(2.72,.69,17.5))
		w.box("facade",Vector3(108+i*2.68,12.96+(4-e)*.25,5),Vector3(2.65,.59+(4-e)*.51,17.32))
		w.box("court_bronze",Vector3(108+i*2.68,13.8+(4-e)*.51,5),Vector3(2.72,.099,17.64))
		for offset in [-.89,0.,.89]:
			w.box("edge",Vector3(108+i*2.68+offset,13.892+(4-e)*.51,5),Vector3(.065,.117,17.53))
	# A low terrace and a slender ribbed tower on the southeast garden.
	w.building(Vector2(106.,78.),24.,16.,9,"启 明 楼",0,-PI/2.)
	_gallery(w,Vector2(94.,83.),Vector2(8.3,4.3),7.9)
	for i in range(8):
		w.box("court_bronze",Vector3(99.2+i*1.95,18.,90.6),Vector3(.149,36.,.68))
	_skyline(w)

static func _gallery(w,p:Vector2,size:Vector2,y:float):
	var along_z=size.y>size.x
	var length=maxf(size.x,size.y)
	var depth=minf(size.x,size.y)
	var center=Vector3(p.x,y,p.y)
	var angle=PI/2 if along_z else 0.
	var b=Basis(Vector3.UP,angle)
	w.box("stone",center,Vector3(length,.42,depth+.48),angle)
	w.box("facade",center+Vector3.UP*1.77,Vector3(length,3.2,depth),angle)
	w.box("court_sand",center+Vector3.UP*3.48,Vector3(length,.33,depth+.6),angle)
	for side in [-1,1]:
		var n=ceili(length/2.4)
		for i in range(1,n):
			w.box("frame",center+b*Vector3(length*(float(i)/n-.5),1.74,side*(depth*.5+.05)),Vector3(.115,3.13,.11),angle)
		w.box("court_bronze",center+b*Vector3(0,.79,side*(depth*.5+.058)),Vector3(length,.12,.11),angle)
		w.box("frame",center+b*Vector3(0,2.73,side*(depth*.5+.058)),Vector3(length,.092,.154),angle)
		w.box("lit",center+b*Vector3(0,.19,side*(depth*.5+.194)),Vector3(length-.23,.036,.051),angle)
		for i in n:
			var x=length*((i+.5)/n-.5)
			w.box("court_bronze",center+b*Vector3(x,3.03,side*(depth*.5+.17)),Vector3(length/n-.093,.059,.43),angle)

static func _athletics(w):
	var center=Vector2(-86,-66)
	var origin=w.at(center,.055)
	var surface=MeshInstance3D.new()
	var quad=PlaneMesh.new()
	quad.size=Vector2(40.4,54.8)
	surface.mesh=quad
	surface.position=origin
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var track=ShaderMaterial.new()
	track.shader=Shader.new()
	track.shader.code="""shader_type spatial;
render_mode cull_disabled;
float ink(float d,float w,float a){return 1.-smoothstep(w-a,w+a,abs(d));}
float boxline(vec2 p,vec2 b,float a){vec2 q=abs(p)-b;return ink(max(q.x,q.y),.056,a);}
void fragment(){
 vec2 p=(UV-.5)*vec2(40.4,54.8);
 vec2 u=abs(p);
 float r=length(vec2(p.x,max(0.,u.y-8.)));
 float aa=clamp(length(fwidth(p))*.36,.008,.24);
 float field=1.-smoothstep(13.4-aa,13.4+aa,r);
 vec3 green=mix(vec3(.061,.183,.068),vec3(.075,.227,.093),smoothstep(.47,.51,fract(p.y/6.)));
 vec3 red=mix(vec3(.366,.082,.042),vec3(.301,.061,.036),step(18.8,r));
 vec3 col=mix(red,green,field);
 float lane=ink(fract((r-13.4)/.9+.5)-.5,.034,aa/.9)*step(13.15,r)*step(r,19.1);
 float finish=step(13.4,p.x)*step(p.x,18.8)*ink(p.y-6.,.091,aa);
 float stagger=step(13.4,-p.x)*step(-p.x,18.8)*ink(p.y+5.-floor((r-13.4)/.9),.06,aa);
 float line=max(boxline(p,vec2(9.8,16.),aa),ink(p.y,.05,aa)*step(u.x,9.8));
 line=max(line,ink(length(p)-3.25,.052,aa));
 line=max(line,boxline(vec2(p.x,u.y-13.94),vec2(5.75,2.05),aa));
 line=max(line,boxline(vec2(p.x,u.y-15.12),vec2(3.27,.87),aa));
 line=max(line,1.-smoothstep(.085,.14,length(p)));
 float paint=max(max(lane,finish),max(stagger,line));
 vec2 grain=floor(p*125.);
 float speck=fract(sin(dot(grain,vec2(27.1,87.2)))*1223.547);
 ALBEDO=mix(col,vec3(.82,.79,.66),paint*.87)*(1.+(speck-.5)*.18*(1.-smoothstep(.012,.08,aa)));
 ROUGHNESS=.84;
}"""
	surface.material_override=track
	w.add_child(surface)
	# Open goal frames and a shallow, tensioned back net.
	for s in [-1,1]:
		for k in [-1,1]:
			w.box("court_ice",origin+Vector3(k*2.,1.08,s*16),Vector3(.095,2.16,.095))
			w.box("court_ice",origin+Vector3(k*2.,.042,s*16.57),Vector3(.065,.083,1.18))
			w.box("court_ice",origin+Vector3(k*2.,1.04,s*17.1),Vector3(.054,2.08,.054))
			w.box("court_ice",origin+Vector3(k*2.,2.09,s*16.57),Vector3(.073,.073,1.18))
		w.box("court_ice",origin+Vector3(0,2.16,s*16),Vector3(4.1,.092,.092))
		for k in range(-10,11):
			w.box("court_sand",origin+Vector3(k*.2,1.03,s*17.11),Vector3(.012,2.06,.012))
		for k in 11:
			w.box("court_sand",origin+Vector3(0,.2*k,s*17.11),Vector3(4.,.013,.013))
	# The covered grandstand and steps are entirely outside the track.
	for i in 6:
		var x=-21.4-i*1.06
		var y=.33+i*.43
		w.box("stone",origin+Vector3(x,y*.5,0),Vector3(1.09,y,29.))
		for j in range(-15,16):
			if j%8==0:continue
			var key="court_teal" if (j+i)%7!=0 else "court_ice"
			w.box(key,origin+Vector3(x,y+.09,j*.89),Vector3(.56,.12,.66))
			w.box(key,origin+Vector3(x-.26,y+.28,j*.89),Vector3(.086,.39,.66))
	for z in [-14.,-7.,0.,7.,14.]:
		w.box("frame",origin+Vector3(-27.34,2.83,z),Vector3(.22,5.68,.27))
		w.box("frame",origin+Vector3(-24.1,5.56,z),Vector3(7.58,.25,.17))
	w.box("court_ice",origin+Vector3(-24.2,5.78,0),Vector3(8.,.2,30.))
	w.box("court_teal",origin+Vector3(-20.2,5.75,0),Vector3(.12,.4,30.))
	w.solid.append(Rect2(center+Vector2(-27.9,-14.6),Vector2(7.1,29.2)))

static func _skyline(w):
	# Distant blocks share the same material batches, without extra collision bodies.
	var rng=RandomNumberGenerator.new()
	rng.seed=8907
	for side in [-1,1]:
		for edge in 2:
			for row in 3:
				for i in range(-6,7):
					var p=Vector2(i*33.+rng.randf_range(-4,4),side*(138.+row*46.+rng.randf_range(-5,6)))
					if edge==1:
						if abs(i)>3:continue
						p=Vector2(side*(177.+row*41.+rng.randf_range(-5,6)),i*34.)
					var a=rng.randf_range(13.5,24.)
					var b=rng.randf_range(12.,23.)
					var h=rng.randi_range(3,8)*3.45+(row*8.5 if i%3==0 else 0.)
					var base=w.at(p)
					var key=["court_sand","stone","sill"][rng.randi_range(0,2)]
					w.box(key,base+Vector3.UP*(h*.5-2.),Vector3(a,h+4.,b))
					w.box("edge",base+Vector3.UP*(h+.33),Vector3(a+.6,.68,b+.6))
					w.box("sill",base+Vector3.UP*(h+1.34),Vector3(a*.44,2.3,b*.46))
					for s in [-1,1]:
						w.box("facade",base+Vector3(0,h*.52,s*b*.5),Vector3(a*.73,h*.81,.22))
						w.box("facade",base+Vector3(s*a*.5,h*.52,0),Vector3(.22,h*.81,b*.62))
