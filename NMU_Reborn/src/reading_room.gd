extends RefCounted
## All positions are measured from the centre of the finished floor. No props
## or collision rectangles in the central cross. One block per furniture group.
static func furnish(hall) -> void:
	var oak := ShaderMaterial.new()
	oak.shader = preload("res://art/reading_oak.gdshader")
	var books := ShaderMaterial.new()
	books.shader = preload("res://art/reading_spines.gdshader")
	hall.w.mats["rr_oak"] = oak
	hall.w.mats["rr_books"] = books
	var random := RandomNumberGenerator.new()
	random.seed = 747113
	var ferns := []
	var pots := []
	var lamps := []
	var corners := [
		[-1.,-1.,"01","人文地理","GEOGRAPHY"],
		[1.,-1.,"02","艺术设计","DESIGN"],
		[-1.,1.,"03","自然科学","NATURE"],
		[1.,1.,"04","文学经典","LITERATURE"]]
	for spec in corners:
		var sx: float = spec[0]
		var sz: float = spec[1]
		var inner := sx == sz
		var desk_x := sx * (7.15 if inner else 13.34)
		var shelf_x := sx * (13.39 if inner else 7.07)
		_stack(hall,shelf_x,sz*6.24,sz,sx,spec,random)
		_desk(hall,desk_x,sz*6.21,sz,lamps,pots,ferns,random)
		if inner:
			_exhibit(hall,sx*18.51,sz*6.21,sx,sz)
		else:
			_leaf_island(hall,sx*18.43,sz*6.21,sx,sz,pots,ferns)
	_potted(hall,pots,ferns,random)
	var shade := CylinderMesh.new()
	shade.radial_segments = 14
	shade.rings = 1
	shade.top_radius = .087
	shade.bottom_radius = .172
	shade.height = .142
	hall.w.batch(shade,hall.w.mats["blue"],lamps)

static func _stack(h,x: float,z: float,sz: float,sx: float,spec: Array,random: RandomNumberGenerator) -> void:
	# Double-sided, five shelves per face. Low plinth, solid spine and end caps.
	h.block(x,z,4.25,.739)
	h.box("frame",x,.066,z,4.08,.13,.62)
	h.box("rr_oak",x,1.062,z,4.196,1.913,.044)
	for end in [-1.,1.]:
		h.box("rr_oak",x+end*2.084,1.063,z,.074,1.956,.719)
	for post in [-1.,0.,1.]:
		h.box("rr_oak",x+post*1.037,1.064,z,.041,1.931,.667)
	for level in 6:
		var bottom := .151+level*.369
		h.box("rr_oak",x,bottom,z,4.232,.047,.706)
		if level==5: continue
		for i in 4:
			for face in [-1.,1.]:
				var first := x+(i-2)*1.037+.041
				var gap := random.randf_range(.025,.105)
				var run := (.958-gap)*.3333333
				var start := first+(gap if random.randf()>.5 else .0)
				for section in 3:
					var height := random.randf_range(.213,.303)
					var depth := random.randf_range(.208,.271)
					var center := start+(section+.5)*run
					h.box("rr_books",center,bottom+.024+height*.5,z+face*(.048+depth*.5),run-.004,height,depth)
	# Section sign faces the long aisle. A second end panel is legible from
	# the central entrance. Keep the exterior faces free of floating labels.
	h.box("frame",x,2.089,z,4.24,.146,.724)
	h.box("rr_oak",x,2.184,z,4.312,.062,.766)
	var sign_angle := PI if sz>0. else .0
	h.box("blue",x,2.089,z-sz*.37,2.98,.163,.027)
	h.text(spec[3]+"    /    "+spec[4],x,2.09,z-sz*.39,.108,sign_angle,"eed8ab")
	h.box("blue",x-sx*2.132,1.225,z,.029,1.45,.648)
	h.box("gold",x-sx*2.152,1.26,z,.021,.023,.506)
	h.text(spec[2],x-sx*2.164,1.625,z,.277,-sx*PI*.5,"ffdda0")
	h.text(spec[3].substr(0,2)+"\n"+spec[3].substr(2,2),x-sx*2.164,.938,z,.147,-sx*PI*.5,"fff1d6")
	for face in [-1.,1.]:
		h.box("edge",x,.192,z+face*.355,4.197,.041,.021)
		h.box("lit",x,2.018,z+face*.336,4.12,.019,.021)

static func _desk(h,x: float,z: float,sz: float,lamps: Array,pots: Array,ferns: Array,random: RandomNumberGenerator) -> void:
	h.block(x,z,3.86,2.226)
	h.box("rr_oak",x,.743,z,3.854,.068,1.239)
	h.box("frame",x,.67,z,3.583,.074,1.09)
	h.box("blue",x,.814,z,3.483,.072,.129)
	h.box("edge",x,.856,z,3.431,.015,.095)
	for side in [-1.,1.]:
		for face in [-1.,1.]:
			h.box("frame",x+side*1.675,.34,z+face*.479,.065,.681,.072)
			var px: float = x+side*.934
			var pz: float = z+face*.836
			_chair(h,px,pz,face)
			h.box("frame",px,.862,z+face*.071,.19,.079,.079)
			var accessory: float = side*face*sz
			if accessory>0.:
				_open_book(h,px-.09,.781,z+face*.382,random.randf_range(-.17,.17))
				h.box("ochre",px+.236,.788,z+face*.399,.017,.012,.179,-.24*face)
			elif side>0.:
				_closed_book(h,px+.095,.781,z+face*.379,.146,"red")
				_closed_book(h,px+.068,.821,z+face*.391,-.126,"blue")
			else:
				h.box("porcelain",px-.113,.782,z+face*.383,.222,.006,.29,.089)
				h.box("frame",px+.025,.79,z+face*.412,.014,.013,.144,-.163)
		# Shallow enamel reading shades, weighted bases, brass stems.
		var lamp_x: float = x+side*1.219
		h.box("frame",lamp_x,.881,z,.216,.038,.151)
		h.box("gold",lamp_x,1.111,z,.027,.44,.027)
		h.box("gold",lamp_x,1.406,z,.05,.057,.05)
		h.box("lit",lamp_x,1.258,z,.222,.022,.185)
		lamps.append(Transform3D(Basis.IDENTITY,h.origin+Vector3(lamp_x,1.337,z)))
	_pot_at(h,pots,ferns,x,.853,z,.192)

static func _chair(h,x: float,z: float,face: float) -> void:
	h.box("rr_oak",x,.424,z,.497,.047,.473)
	h.box("blue",x,.466,z,.486,.056,.452)
	h.box("rr_oak",x,.768,z+face*.217,.487,.211,.043)
	h.box("blue",x,.767,z+face*.188,.44,.158,.027)
	for side in [-1.,1.]:
		h.box("frame",x+side*.203,.207,z-face*.18,.029,.413,.028)
		h.box("frame",x+side*.203,.368,z+face*.192,.03,.734,.031)
		h.box("frame",x+side*.203,.238,z,.025,.024,.372)

static func _open_book(h,x: float,y: float,z: float,angle: float) -> void:
	var b := Basis(Vector3.UP,angle)
	h.box("blue",x,y+.005,z,.414,.009,.273,angle)
	for s in [-1.,1.]:
		var p := Vector3(x,y,z)+b*Vector3(.102*s,.015,0.)
		h.box("porcelain",p.x,p.y,p.z,.199,.018,.262,angle)
		for row in 7:
			var pos := p+b*Vector3(0.,.01,-.084+row*.0242)
			h.box("sill",pos.x,pos.y,pos.z,.151 if row%3!=0 else .11,.0019,.0044,angle)

static func _closed_book(h,x: float,y: float,z: float,angle: float,key: String) -> void:
	h.box(key,x,y+.004,z,.207,.008,.259,angle)
	h.box("porcelain",x,y+.019,z,.198,.022,.247,angle)
	h.box(key,x,y+.034,z,.207,.008,.259,angle)
	h.box("gold",x,y+.039,z,.096,.002,.013,angle)

static func _exhibit(h,x: float,z: float,sx: float,sz: float) -> void:
	# A book launch exhibit on a free-standing plinth beside the short aisle.
	h.block(x,z,1.18,2.67)
	h.box("frame",x,.059,z,.892,.118,2.36)
	h.box("rr_oak",x,.454,z,.995,.753,2.492)
	h.box("stone",x,.865,z,1.145,.083,2.632)
	h.box("blue",x-sx*.505,.535,z,.022,.371,2.197)
	h.text("专题书展    /    COLLECTION",x-sx*.524,.542,z,.127,-sx*PI*.5,"ffe8bc")
	h.box("gold",x-sx*.526,.302,z,.011,.021,2.132)
	for j in range(-1,2):
		var pz: float = z+j*.775
		var key: String = ["ochre","blue","red"][j+1]
		var angle := -sx*PI*.5
		h.box("frame",x+sx*.125,1.146,pz,.055,.48,.393)
		h.box("rr_oak",x+sx*.074,.947,pz,.266,.08,.491)
		h.box(key,x+sx*.048,1.204,pz,.081,.454,.359)
		h.box("porcelain",x+sx*.047,1.441,pz,.06,.011,.337)
		h.box("gold",x+sx*.003,1.335,pz,.014,.018,.228)
		h.box("gold",x+sx*.003,1.108,pz,.014,.013,.149)
		var title: String = (["海 风","山 川","溪 谷"] if sz>0. else ["四 季","星 辰","林 野"])[j+1]
		h.text(title,x-sx*.011,1.231,pz,.077,angle,"f8e1b5")
		h.box("porcelain",x-sx*.312,.913,pz,.184,.012,.267)
		for i in 4:
			h.box("sill",x-sx*(.356-i*.031),.921,pz,.008,.003,.188)

static func _leaf_island(h,x: float,z: float,sx: float,sz: float,pots: Array,ferns: Array) -> void:
	h.block(x,z,1.16,2.75)
	h.box("frame",x,.053,z,.913,.106,2.485)
	h.box("rr_oak",x,.242,z,1.031,.306,2.652)
	h.box("stone",x,.41,z,1.119,.053,2.735)
	for i in [-1.,0.,1.]:
		_pot_at(h,pots,ferns,x+.045*i*sx,.435,z+i*.89,.79 if i*sz<.5 else .665)
	h.box("blue",x-sx*.525,.254,z,.026,.228,1.857)
	h.text("阅 览 区   /   请 保 持 安 静",x-sx*.544,.259,z,.103,-sx*PI*.5,"f8e9d6")

static func _pot_at(h,pots: Array,ferns: Array,x: float,y: float,z: float,scale: float) -> void:
	var center: Vector3 = h.origin+Vector3(x,y+.273*scale,z)
	var b := Basis.IDENTITY.scaled(Vector3.ONE*scale)
	pots.append(Transform3D(b,center))
	ferns.append(Transform3D(b,center+Vector3.UP*(.242*scale)))

static func _potted(h,pots: Array,ferns: Array,random: RandomNumberGenerator) -> void:
	var planter := CylinderMesh.new()
	planter.radial_segments=16
	planter.rings=1
	planter.top_radius=.312
	planter.bottom_radius=.242
	planter.height=.546
	h.w.batch(planter,h.w.mats["porcelain"],pots)
	var soil := CylinderMesh.new()
	soil.radial_segments=16
	soil.rings=1
	soil.top_radius=.288
	soil.bottom_radius=.288
	soil.height=.076
	h.w.batch(soil,h.w.mats["dark"],ferns)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 30:
		var a := 2.399963*i
		var dir := Vector3(cos(a),0,sin(a))
		var normal := dir.cross(Vector3.UP)
		var reach := random.randf_range(.203,.566)
		var lift := 1.195-reach*1.47+random.randf_range(-.102,.194)
		var start := dir*random.randf_range(.015,.121)
		var width := random.randf_range(.035,.096)
		var tint := Color("295034").lerp(Color("91ad54"),random.randf())
		for segment in 5:
			for k in [0,1,2,2,1,3]:
				var t := (segment+floorf(k*.5))*.2
				var taper := sin(t*PI)*width
				var mid := start+dir*reach*t*t+Vector3.UP*(lift*t+.19*sin(t*PI))
				var v := mid+normal*taper*(1. if k%2==0 else -1.)
				st.set_color(tint.lerp(Color("acc86a"),.23*t))
				st.set_normal((Vector3.UP*t-dir*(1.-t)).normalized())
				st.add_vertex(v)
	var green=h.w.simple("cfdfb4",.0,.75)
	green.vertex_color_use_as_albedo=true
	green.cull_mode=BaseMaterial3D.CULL_DISABLED
	h.w.batch(st.commit(),green,ferns)
