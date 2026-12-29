extends RefCounted
## Independent coffee-lounge fit-out. All measurements are in hall-local metres.
const SURFACE=preload("res://src/cafe_finish.gdshader")
const OAK="cf_oak"
const WALNUT="cf_walnut"
const FOREST="cf_fern"
const SIENNA="cf_sienna"
const CREAM="cf_cream"
const IVORY="cf_ivory"
const BRONZE="cf_bronze"
const INK="cf_ink"
const GLOW="cf_glow"
const STEEL="cf_steel"
const LEAF="cf_leaf"
const MOSS="cf_moss"
const ROAST="cf_roast"
const BREAD="cf_bread"
const PANE="cf_pane"
var h
var groups={}
var forms={}

static func furnish(hall):
	var cafe=load("res://src/cafe_room.gd").new()
	cafe.h=hall
	cafe._materials()
	cafe._bar()
	cafe._seats()
	cafe._reading()
	cafe._flush()

func _finish(col,mode,rough):
	var m=ShaderMaterial.new()
	m.shader=SURFACE
	m.set_shader_parameter("pigment",Color(col))
	m.set_shader_parameter("finish",mode)
	m.set_shader_parameter("rough",rough)
	return m

func _materials():
	var w=h.w
	var palette={
		OAK:_finish("ae7043",0,.43),WALNUT:_finish("633c2b",0,.49),
		FOREST:_finish("225449",1,.75),SIENNA:_finish("ad5338",1,.63),
		CREAM:_finish("e6d5b7",2,.34),IVORY:w.simple("f5e9ce",.03,.25),
		BRONZE:w.simple("bc8548",.74,.29),INK:w.simple("172526",.33,.38),
		GLOW:w.simple("ffdb9c",.06,.34,2.3),STEEL:w.simple("97a09d",.75,.27),
		LEAF:w.simple("356443",.01,.67),MOSS:w.simple("668346",.01,.64),
		ROAST:w.simple("40241d",.02,.56),BREAD:w.simple("d48b3b",.0,.61)}
	var glass=w.simple("aaceca",.11,.14)
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(.59,.79,.78,.19)
	palette[PANE]=glass
	for key in palette:
		if not w.mats.has(key):w.mats[key]=palette[key]
	for kind in ["round","bowl","shade"]:
		var cylinder=CylinderMesh.new()
		cylinder.radial_segments=18
		cylinder.rings=1
		cylinder.height=1.
		cylinder.top_radius=.5 if kind!="shade" else .22
		cylinder.bottom_radius=.5 if kind!="bowl" else .38
		forms[kind]=cylinder
	var oval=SphereMesh.new()
	oval.radius=.5
	oval.height=1.
	oval.radial_segments=12
	oval.rings=6
	forms["oval"]=oval
	var ring=TorusMesh.new()
	ring.inner_radius=.338
	ring.outer_radius=.50
	ring.rings=16
	ring.ring_segments=6
	forms["loop"]=ring

func _shape(kind,key,p,scale_v,rot:=Vector3.ZERO):
	var group=kind+"|"+key
	if not groups.has(group):groups[group]=[]
	groups[group].append(Transform3D(Basis.from_euler(rot).scaled_local(scale_v),h.origin+p))

func _disc(key,x,y,z,d,ht,kind:="round"):
	_shape(kind,key,Vector3(x,y,z),Vector3(d,ht,d))

func _flush():
	for group in groups:
		var keys=group.split("|")
		var node=h.w.batch(forms[keys[0]],h.w.mats[keys[1]],groups[group])
		if node:
			node.name="Cafe_"+keys[0]+"_"+keys[1]
			if keys[1]==GLOW:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.visibility_range_end=88.
			node.visibility_range_end_margin=8.

func _lamp(x,z,base,d):
	_disc(INK,x,4.018,z,.17,.083)
	_disc(INK,x,(4.+base+.26)*.5,z,.018,4.-base-.26)
	_disc(BRONZE,x,base+.266,z,.081,.142)
	_disc(INK,x,base+.13,z,d,.23,"shade")
	_disc(BRONZE,x,base+.011,z,d+.012,.023)
	_disc(GLOW,x,base-.006,z,d-.032,.016)
	_shape("oval",GLOW,Vector3(x,base-.018,z),Vector3(.132,.096,.132))

func _cup(x,y,z,angle:=0.):
	_disc(IVORY,x,y+.012,z,.173,.018)
	_disc(IVORY,x,y+.062,z,.099,.085,"bowl")
	_disc(ROAST,x,y+.106,z,.086,.003)
	_shape("loop",IVORY,Vector3(x+.054*cos(angle),y+.068,z-.054*sin(angle)),Vector3(.063,.067,.063),Vector3(PI*.5,angle,0))

func _pastry(x,y,z,a):
	for i in range(-2,3):
		var s=.093-abs(i)*.015
		var local=Vector3(i*.034,0,.012*i*i)
		var change=Basis(Vector3.UP,a)*local
		_shape("oval",BREAD,Vector3(x,y+.028,z)+change,Vector3(.064,s*.73,s),Vector3(0,a-i*.24,.07*i))

func _plant(x,z,sz):
	var y=.47*sz
	_disc(CREAM,x,.235*sz,z,.51*sz,y,"bowl")
	_disc(BRONZE,x,y-.063*sz,z,.512*sz,.026*sz)
	_disc(ROAST,x,y,z,.465*sz,.013)
	for i in 12:
		var a=2.39996*i
		var side=Vector3(cos(a),0,sin(a))
		var rise=(.39+.14*(i%4)+.062*sin(i))*sz
		var spread=(.24+.065*(i%3))*sz
		var p=Vector3(x,y,z)+side*spread
		p.y+=rise
		var stem=Vector3(x,y-.007,z)
		var vec=p-stem
		_shape("round",LEAF,stem+vec*.5,Vector3(.013*sz,vec.length(),.013*sz),Quaternion(Vector3.UP,vec.normalized()).get_euler())
		_shape("oval",MOSS if i%3==0 else LEAF,p,Vector3(.19,.031,.49)*sz,Vector3(.66-.1*(i%4),PI*.5-a,.21*sin(i)))

func _bar():
	# Espresso island with a recessed kick plate, oak flutes and stone counter.
	h.block(-10.,-3.978,11.92,.978)
	h.block(-10.,-6.04,12.54,.82)
	h.box(INK,-10.,.08,-3.96,11.64,.16,.83)
	h.box(WALNUT,-10.,.55,-3.96,11.78,.83,.92)
	for i in 109:h.box(OAK,-15.83+i*.108,.55,-3.479,.059,.824,.046)
	h.box(BRONZE,-10.,.139,-3.45,11.85,.03,.032)
	h.box(GLOW,-10.,.951,-3.454,11.80,.022,.036)
	h.box(CREAM,-10.,1.001,-3.96,12.,.094,1.082)
	h.box(INK,-10.,.57,-3.418,3.48,.475,.035)
	h.text("水岸咖啡    /    RIVERSIDE",-10.,.574,-3.395,.232,0.,"ffdfab")
	# Service wall. The three menu panels have raised brass dividers.
	h.box(FOREST,-10.,2.01,-6.414,12.63,3.93,.15)
	h.box(OAK,-10.,.489,-6.018,12.37,.96,.72)
	h.box(CREAM,-10.,1.,-6.006,12.52,.078,.832)
	for j in 14:
		var x=-15.76+j*.886
		h.box(WALNUT,x,.479,-5.65,.861,.84,.04)
		h.box(BRONZE,x,.787,-5.613,.203,.023,.042)
	for i in 3:
		var x=-12.95+2.95*i
		h.box(BRONZE,x,2.473,-6.312,2.83,1.622,.063)
		h.box(INK,x,2.473,-6.271,2.775,1.57,.031)
		h.box(BRONZE,x,2.703,-6.249,2.35,.012,.013)
		h.text(["咖啡     COFFEE","手冲     FILTER","烘焙     BAKERY"][i],x,2.95,-6.235,.214,0.,"ffd798")
		h.text(["美式    Americano      18\n拿铁    Latte                24\n澳白    Flat white        26","花香    Yirgacheffe     32\n坚果    Cerrado           28\n冷萃    Cold brew        24","黄油可颂    Croissant    14\n肉桂卷       Cinnamon    16\n芝士蛋糕    Cheesecake  22"][i],x,2.223,-6.231,.148)
	# A suspended fascia frames the open service aisle.
	h.box(WALNUT,-10.,3.75,-3.934,12.06,.49,.42)
	h.box(BRONZE,-10.,3.515,-3.702,12.05,.022,.044)
	h.text("R I V E R S I D E      •      C O F F E E     &     B A K E R Y",-10.,3.77,-3.712,.289)
	for i in 6:_lamp(-15.+i*2.,-3.95,2.69+.096*(i%2),.411)
	_display(-13.975)
	_machine(-9.89)
	for sign_x in [-15.41,-4.59]:
		for j in 3:
			var y=1.58+j*.66
			h.box(OAK,sign_x,y,-6.108,1.446,.049,.448)
			h.box(GLOW,sign_x,y-.033,-5.958,1.394,.012,.022)
			for k in 4:
				var xx=sign_x+(k-1.5)*.31
				h.box(IVORY if (k+j)%3 else SIENNA,xx,y+.203,-6.083,.214,.355,.14,.047*(k-1))
				h.box(FOREST,xx,y+.202,-6.007,.154,.133,.013)
				h.box(BRONZE,xx,y+.341,-6.01,.207,.016,.016)
	for i in 4:
		var x=-11.12+i*.465
		_disc(INK,x,1.216,-5.942,.236,.346)
		_disc(BRONZE,x,1.395,-5.942,.248,.036)
		h.box(IVORY,x,1.24,-5.826,.112,.114,.018)
	# Point-of-sale screen and nested paper cups at the pickup end.
	h.box(INK,-6.84,1.067,-3.824,.43,.037,.302)
	h.box(STEEL,-6.84,1.204,-3.824,.12,.266,.066)
	h.box(INK,-6.84,1.361,-3.831,.538,.329,.059)
	h.box(FOREST,-6.84,1.361,-3.792,.499,.285,.027)
	h.text("取餐  /  PICK UP",-6.84,1.361,-3.774,.052)
	for k in 3:
		var x=-5.96+k*.211
		_disc(IVORY,x,1.132,-3.865,.107,.163,"bowl")
		for j in range(6-k):
			_disc(IVORY,x,1.215+j*.025,-3.865,.115,.021)
			_disc(OAK,x,1.225+j*.025,-3.865,.114,.004)
	for i in 3:_cup(-8.59+i*.24,1.049,-3.701,i*.9)

func _display(x):
	var z=-3.926
	h.box(INK,x,1.089,z,3.16,.08,.807)
	for s in [-1,1]:
		for t in [-1,1]:h.box(BRONZE,x+s*1.547,1.462,z+t*.368,.036,.709,.036)
		h.box(PANE,x+s*1.545,1.466,z,.012,.646,.698)
	h.box(PANE,x,1.467,z+.37,3.062,.649,.014)
	h.box(INK,x,1.821,z,3.17,.072,.816)
	h.box(GLOW,x,1.779,z+.29,3.038,.016,.048)
	for shelf in 2:
		var y=1.142+shelf*.312
		h.box(STEEL,x,y,z,3.062,.025,.692)
		h.box(BRONZE,x,y+.02,z+.341,3.062,.028,.017)
		for i in 3:
			var xx=x+(i-1)*1.006
			h.box(CREAM,xx,y+.031,z,.945,.023,.518)
			h.box(IVORY,xx,y+.082,z+.295,.224,.113,.014)
			h.box(ROAST,xx,y+.082,z+.305,.15,.012,.004)
			for k in 4:
				var mx=xx+(k-1.5)*.212
				if (i+shelf)%2==0:_pastry(mx,y+.046,z,.17*(k-1))
				else:
					_disc(ROAST,mx,y+.089,z,.151,.09,"bowl")
					_shape("oval",BREAD,Vector3(mx,y+.141,z),Vector3(.149,.081,.149))

func _machine(x):
	var z=-4.025
	h.box(INK,x,1.099,z,1.49,.093,.759)
	h.box(STEEL,x,1.365,z-.207,1.47,.494,.323)
	h.box(FOREST,x,1.544,z,1.58,.247,.751)
	h.box(BRONZE,x,1.658,z,1.62,.044,.77)
	for s in [-1,1]:
		h.box(FOREST,x+s*.736,1.357,z,.084,.457,.746)
		h.box(STEEL,x+s*.648,1.304,z+.243,.03,.306,.027)
	for k in 3:
		var xx=x+(k-1)*.407
		_disc(STEEL,xx,1.397,z+.113,.146,.077)
		_disc(INK,xx,1.352,z+.113,.053,.041)
		h.box(INK,xx+.069,1.382,z+.232,.055,.043,.268,-.42)
		h.box(INK,xx,1.558,z+.383,.27,.102,.021)
		for i in 4:h.box(GLOW,xx+(i-1.5)*.048,1.56,z+.398,.021,.019,.007)
		_cup(xx,1.149,z+.118)
		_cup(xx-.124,1.681,z-.123)
	for j in 2:
		var xx=x-1.23-.39*j
		_disc(INK,xx,1.103,z,.339,.097)
		_disc(STEEL,xx,1.326,z,.226,.416)
		_disc(ROAST,xx,1.659,z,.312,.246,"bowl")
		_disc(INK,xx,1.803,z,.335,.046)
		h.box(INK,xx,1.394,z+.13,.096,.13,.116)

func _table(x,z,d,wood,top:=.75):
	_disc(INK,x,.035,z,.53,.059)
	_disc(BRONZE,x,.079,z,.145,.086)
	_disc(INK,x,top*.5,z,.077,top-.106)
	_disc(BRONZE,x,top-.059,z,d-.03,.031)
	_disc(wood,x,top-.022,z,d,.049)

func _chair(x,z,dir,key):
	# Bentwood back, upholstered seat and slender steel legs.
	var turn=Basis(Vector3.UP,dir)
	for sx in [-1.,1.]:
		for sz in [-1.,1.]:
			var p=turn*Vector3(.179*sx,0,.18*sz)
			h.box(INK,x+p.x,.224,z+p.z,.034,.436,.034,dir)
		var strut=turn*Vector3(.205*sx,0,.193)
		h.box(OAK,x+strut.x,.59,z+strut.z,.039,.413,.042,dir)
	h.box(WALNUT,x,.431,z,.468,.046,.465,dir)
	h.box(key,x,.482,z,.476,.068,.473,dir)
	for j in [-1,0,1]:
		var p=turn*Vector3(.151*j,0,.224-.027*abs(j))
		h.box(OAK,x+p.x,.786,z+p.z,.171,.153,.044,dir-.28*j)
		h.box(key,x+p.x,.786,z+p.z,.158,.122,.061,dir-.28*j)

func _bench(x,z,length,dir,key):
	h.box(WALNUT,x,.181,z,length-.07,.349,.686)
	h.box(BRONZE,x,.112,z-.351*dir,length-.12,.021,.034)
	h.box(key,x,.631,z+.282*dir,length,.808,.179)
	h.box(OAK,x,1.047,z+.282*dir,length+.04,.057,.19)
	var n=ceili(length/.588)
	var w=length/n
	for j in n:
		var xx=x+(j-(n-1)*.5)*w
		h.box(key,xx,.423,z-.058*dir,w-.008,.145,.632)
		h.box(key,xx,.754,z+.171*dir,w-.008,.516,.121)
		h.box(BRONZE,xx,.757,z+.106*dir,.019,.019,.015)
	for s in [-1,1]:
		h.box(OAK,x+s*(length*.5-.035),.351,z,.079,.655,.733)

func _seats():
	# Three booth alcoves and a quieter low lounge across the entrance.
	for i in 3:
		var x=5.65+i*4.51
		h.block(x,-4.98,3.53,2.52)
		_bench(x,-5.966,3.41,-1,FOREST)
		h.box(CREAM,x,.74,-4.898,1.94,.073,.847)
		h.box(BRONZE,x,.698,-4.898,1.91,.024,.807)
		for s in [-1,1]:
			_disc(INK,x+.634*s,.039,-4.898,.445,.064)
			_disc(INK,x+.634*s,.376,-4.898,.076,.68)
			_chair(x+.58*s,-4.016,-.07*s,SIENNA)
		_lamp(x,-4.9,2.46,.558)
		_cup(x-.64,.779,-4.745)
		if i!=1:_cup(x+.574,.779,-5.045,PI*.92)
		h.box(WALNUT,x,.887,-4.988,.168,.219,.05)
		h.box(IVORY,x,.895,-4.959,.144,.186,.014)
		h.box(FOREST,x,.916,-4.95,.097,.034,.005)
		var xx=-x
		h.block(xx,5.038,3.43,2.415)
		_bench(xx,5.936,3.337,1,SIENNA if i!=1 else FOREST)
		_table(xx,4.892,.961,OAK,.56)
		for sign_x in [-1,1]:
			var seat_x=xx+sign_x*1.169
			_disc(WALNUT,seat_x,.187,4.37,.486,.348)
			_disc(BRONZE,seat_x,.075,4.37,.491,.046)
			_disc(FOREST,seat_x,.392,4.37,.552,.145)
		_cup(xx-.189,.563,4.823)
		h.box(IVORY,xx+.148,.575,4.87,.247,.029,.314,.12)
		h.box(FOREST,xx+.148,.595,4.87,.25,.011,.319,.12)
		_lamp(xx,4.998,2.363,.578)
	# Leaves break up the straight lines of the fixed upholstery.
	for x in [-12.415,-7.905,7.905,12.415]:
		var z=-5.857 if x>0 else 5.857
		_plant(x,z,1.16)
		h.block(x,z,.64,.64)

func _reading():
	# Shared reading table and a low wall of books in the fourth corner.
	h.block(10.073,4.815,10.94,2.58)
	h.box(WALNUT,10.073,.747,4.835,10.523,.091,1.037)
	h.box(BRONZE,10.073,.69,4.835,10.47,.034,.989)
	for j in 4:
		var x=5.255+j*3.21
		h.box(INK,x,.366,4.835,.076,.686,.842)
		h.box(BRONZE,x,.044,4.835,.128,.057,.878)
	for j in 7:
		var x=5.492+j*1.526
		_chair(x,3.902,PI+.054*sin(j),FOREST)
		_chair(x,5.776,.079*cos(j),SIENNA)
		if j%2==0:
			_cup(x-.288,.797,4.604,.71*j)
			h.box(IVORY,x+.085,.815,4.653,.361,.037,.254,.096)
			h.box(SIENNA,x+.085,.84,4.653,.368,.014,.261,.096)
		else:
			_disc(BRONZE,x,.913,4.828,.047,.24)
			_disc(FOREST,x,1.068,4.828,.289,.145,"shade")
			_disc(GLOW,x,.996,4.828,.274,.012)
			_disc(BRONZE,x,.803,4.828,.158,.018)
		if j%2==1:_lamp(x,4.835,2.398,.451)
	for i in 2:
		var x=4.2+12.08*i
		_plant(x,4.988,1.36)
		h.block(x,4.988,.743,.743)
	# A compact end bookcase faces inward from the short wall.
	h.block(17.085,4.91,.54,2.84)
	h.box(WALNUT,17.271,1.081,4.91,.123,2.162,2.845)
	for i in 6:
		var y=.133+i*.389
		h.box(OAK,17.071,y,4.91,.48,.053,2.834)
		if i==5:break
		for j in 16:
			var z=3.654+j*.159
			if (j+i*3)%13==0:continue
			var ht=.215+.097*(.5+.5*sin(16*i+j*6.88))
			var key=[FOREST,IVORY,SIENNA,INK,OAK][(j*3+i)%5]
			h.box(key,17.066,y+.027+ht*.5,z,.281,ht,.132)
			h.box(BRONZE,16.922,y+.083,z,.009,.017,.103)
	for s in [-1,1]:h.box(OAK,17.058,1.064,4.91+s*1.391,.512,2.116,.066)
	h.box(FOREST,17.075,2.306,4.91,.123,.418,2.807)
	h.box(BRONZE,17.006,2.504,4.91,.018,.023,2.807)
	h.text("阅 读 角    /    READ",17.,2.306,4.91,.217,-PI*.5)
