extends Node3D
# Recycle four deterministic bed tiles. The upper surface hides them from dry cameras.
const SPAN=18.
const CELLS=[Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]
var cache={}
var previous=Vector2i(1000,1000)
var rock
var leaves
var plants
var stone
var rng=RandomNumberGenerator.new()

func setup():
	hide()
	rock=SphereMesh.new()
	rock.radial_segments=10
	rock.rings=5
	rock.radius=1.
	rock.height=2.
	stone=ShaderMaterial.new()
	stone.shader=preload("res://art/river_pebble.gdshader")
	stone.set_shader_parameter("stone",preload("res://assets/bank_color.jpg"))
	plants=ShaderMaterial.new()
	plants.shader=preload("res://art/river_plant.gdshader")
	leaves=_herb()

func _herb():
	rng.seed=98771
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var angle=TAU*i/10.+rng.randf_range(-.21,.21)
		var dir=Vector3(cos(angle),0.,sin(angle))
		var span=dir.cross(Vector3.UP)*rng.randf_range(.014,.032)
		var base=dir*rng.randf_range(.01,.12)
		var height=rng.randf_range(.32,.82)
		var curve=rng.randf_range(.08,.26)
		var tone=Color("546c37").lerp(Color("b9b65d"),rng.randf())
		for step in 5:
			var t=step*.25
			var middle=base+dir*curve*t*t+Vector3(0.,height*t-.041,.0)
			for k in 2:
				st.set_color(tone)
				st.set_uv(Vector2(float(k),t))
				st.add_vertex(middle+span*(2.*k-1.)*(.42+.7*sin(PI*t))*(1.-smoothstep(.72,1.,t)))
			if step>0:
				var a=i*10+step*2
				for idx in [a-2,a-1,a,a,a-1,a+1]:st.add_index(idx)
	st.generate_normals()
	return st.commit()

func _batch(parent,mesh,mat,instances):
	if instances.is_empty():return
	var b=MultiMesh.new()
	b.transform_format=MultiMesh.TRANSFORM_3D
	b.use_colors=true
	b.mesh=mesh
	b.instance_count=instances.size()
	for j in instances.size():
		b.set_instance_transform(j,instances[j][0])
		b.set_instance_color(j,instances[j][1])
	var visual=MultiMeshInstance3D.new()
	visual.multimesh=b
	visual.material_override=mat
	visual.cast_shadow=0
	parent.add_child(visual)

func _tile(game,key):
	var node=Node3D.new()
	add_child(node)
	var stones=[]
	var grass=[]
	rng.seed=17341+7919*key.x+20089*key.y
	for j in 76:
		var center=Vector2(key)*SPAN+Vector2(rng.randf(),rng.randf())*SPAN
		var depth=game.water_line-game.terrain.height(center)
		if depth<.42:continue
		var size=rng.randf_range(.064,.245)
		var green=rng.randf()<.39
		for k in rng.randi_range(3,8):
			var p=center+Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf_range(0.,1.22)
			var floor_y=game.terrain.height(p)
			var clearance=game.water_line-floor_y
			if clearance<.36:continue
			var rot=Basis(Vector3.UP,rng.randf()*TAU)
			if green and k>0 and clearance>.81:
				var scale_factor=rng.randf_range(.29,.91)
				grass.append([Transform3D(rot.scaled_local(Vector3.ONE*scale_factor),Vector3(p.x,floor_y-.026,p.y)),Color.WHITE])
			else:
				var r=size*rng.randf_range(.29,1.35)
				var basis=rot.scaled_local(Vector3(r*1.36,r*rng.randf_range(.42,.87),r))
				var shade=Color(.38,.44,.37).lerp(Color(1.,.91,.74),rng.randf())
				stones.append([Transform3D(basis,Vector3(p.x,floor_y-.015,p.y)),shade])
	_batch(node,rock,stone,stones)
	_batch(node,leaves,plants,grass)
	return node

func around(game):
	var key=Vector2i((game.pos/SPAN-Vector2.ONE*.5).floor())
	if key==previous:return
	previous=key
	for old in cache.keys():
		if not CELLS.has(old-key):
			cache[old].queue_free()
			cache.erase(old)
	for shift in CELLS:
		if not cache.has(key+shift):cache[key+shift]=_tile(game,key+shift)
