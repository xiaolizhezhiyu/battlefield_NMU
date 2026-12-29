extends SceneTree
func _initialize(): begin.call_deferred()
var old = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D waves:hint_normal,repeat_enable,filter_linear_mipmap;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=wp.xz;
 float axis=-19.+6.5*sin(.059*p.y)+3.5*sin(.122*p.y);
 float shore=abs(p.x-axis);
 float bridge=min(abs(p.y),abs(abs(p.y)-42.));
 float shallows=max(smoothstep(5.,11.,shore),1.-smoothstep(5.,8.,bridge));
 vec2 current=p*.039+vec2(.007,-.0031)*TIME;
 vec2 a=texture(waves,current).rg-.5;
 vec2 b=texture(waves,p.yx*vec2(.18,.083)+vec2(-.014,.011)*TIME+a*.027).rg-.5;
 vec2 c=texture(waves,p*vec2(.17,.48)+vec2(.012,.026)*TIME+b*.023).rg-.5;
 vec2 s=(a*.61+b*.61+c*.38)*.34;
 s.y+=.017*sin(3.12*p.y+.66*sin(.69*p.x)+1.87*TIME);
 NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(s.x,1.,s.y));
 ALBEDO=mix(vec3(.015,.073,.082),vec3(.108,.162,.097),shallows);
 ALBEDO*=.91+.13*a.x+.062*b.y;
 METALLIC=.49;
 ROUGHNESS=.124+.073*shallows;
 SPECULAR=.91;
}"""
func begin():
	var plane=MeshInstance3D.new()
	plane.mesh=PlaneMesh.new()
	plane.mesh.size=Vector2(1020,1020)
	plane.position.y=-1.05
	plane.cast_shadow=0
	var mat=ShaderMaterial.new()
	plane.material_override=mat
	var previous=Shader.new()
	previous.code=old
	root.add_child(plane)
	var camera=Camera3D.new()
	root.add_child(camera)
	camera.position=Vector3(-16.,3.8,24.)
	camera.look_at(Vector3(-16.,-1.,22.))
	var sun=DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees=Vector3(-21,-57,0)
	sun.light_energy=2.15
	var viewport=root.get_viewport_rid()
	print("size ",root.size)
	RenderingServer.viewport_set_measure_render_time(viewport,true)
	for pass_number in 2:
		for mode in ["old","new","rain","underwater"]:
			mat.shader=previous if mode=="old" else preload("res://art/canal.gdshader")
			mat.set_shader_parameter("waves",preload("res://assets/meadow_normal.jpg"))
			if mode!="old":
				mat.set_shader_parameter("swimmer",Vector4(-16.,24.,1.,3.8))
				mat.set_shader_parameter("shower",.94 if mode=="rain" else 0.)
			camera.position.y=-1.87 if mode=="underwater" else 3.8
			camera.look_at(Vector3(-16.,-1.,22.) if mode!="underwater" else Vector3(-16.,-.77,23.71))
			var timings=[]
			for i in 56:
				await process_frame
				if i>=16:timings.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
			timings.sort()
			print(pass_number," ",mode," median GPU ",timings[20]," p95 ",timings[37])
	quit()
