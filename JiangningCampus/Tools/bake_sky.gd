extends SceneTree
# Run from the Godot project with --rendering-driver vulkan --script ../Tools/bake_sky.gd
# Pipeline setup adapted from starstudio445-max/Godot-Ray-Tracing (MIT).
const SIDE := 2048
const GEN := """#version 460
#extension GL_EXT_ray_tracing : require
layout(set=0,binding=0,std430) buffer Output { float sky[]; };
layout(set=0,binding=1) uniform accelerationStructureEXT scene;
layout(location=0) rayPayloadEXT float occlusion;
void main(){
 vec2 uv = (vec2(gl_LaunchIDEXT.xy)+0.5)/vec2(gl_LaunchSizeEXT.xy);
 vec3 origin = vec3(uv.x*1280.-640.,0.16,uv.y*1280.-640.);
 float total=0.;
 float start=fract(dot(vec2(gl_LaunchIDEXT.xy),vec2(0.75487767,0.56984029)))*6.283185;
 for(int i=0;i<64;i++){
  float a=float(i)*2.399963+start;
  float t=(float(i)+.5)/64.;
  vec3 d=vec3(cos(a)*sqrt(t),sqrt(1.-t),sin(a)*sqrt(t));
  occlusion=0.;
  traceRayEXT(scene,gl_RayFlagsOpaqueEXT,255,0,0,0,origin,0.025,d,36.,0);
  total+=occlusion;
 }
 sky[gl_LaunchIDEXT.x+gl_LaunchIDEXT.y*gl_LaunchSizeEXT.x]=1.-total/64.;
}"""
const MISS := """#version 460
#extension GL_EXT_ray_tracing : require
layout(location=0) rayPayloadInEXT float occlusion;
void main(){occlusion=0.;}"""
const HIT := """#version 460
#extension GL_EXT_ray_tracing : require
layout(location=0) rayPayloadInEXT float occlusion;
void main(){occlusion=exp(-gl_HitTEXT*0.066);}"""

func _initialize():
	call_deferred("bake")

func bake():
	var rd := RenderingServer.create_local_rendering_device()
	if rd == null or not rd.has_feature(RenderingDevice.SUPPORTS_RAYTRACING_PIPELINE):
		push_error("Hardware tracing unavailable")
		quit(1)
		return
	print("RT device ", rd.get_device_name())
	var map := (load("res://map/nmu-jiangning-v2.glb") as PackedScene).instantiate()
	root.add_child(map)
	var points := PackedVector3Array()
	for node: MeshInstance3D in map.find_children("*","MeshInstance3D",true,false):
		if str(node.name).ends_with("_glazing") or str(node.name).ends_with("_roof"):
			points.append_array(node.global_transform * node.mesh.get_faces())
	map.free()
	print("building vertices ", points.size())
	var sphere := SphereMesh.new()
	sphere.radial_segments = 6
	sphere.rings = 3
	var canopy := sphere.get_faces()
	for tree in JSON.parse_string(FileAccess.get_file_as_string("res://landscape/planting.json")):
		var h: float = tree[3]
		var w: float = h * (0.7 if tree[0] == 3 else 0.38)
		var base := Vector3(tree[1],h*0.64,tree[2])
		points.append_array(Transform3D(Basis.from_scale(Vector3(w,h*0.27,w)),base)*canopy)
	var idx := PackedInt32Array()
	idx.resize(points.size())
	for i in idx.size():
		idx[i] = i
	var flags := RenderingDevice.BUFFER_CREATION_DEVICE_ADDRESS_BIT | RenderingDevice.BUFFER_CREATION_ACCELERATION_STRUCTURE_BUILD_INPUT_READ_ONLY_BIT
	var vb := rd.vertex_buffer_create(points.size()*12,points.to_byte_array(),flags)
	var ib := rd.index_buffer_create(idx.size(),RenderingDevice.INDEX_BUFFER_FORMAT_UINT32,idx.to_byte_array(),false,flags)
	var geometry := RDAccelerationStructureGeometry.new()
	geometry.vertex_buffer = vb
	geometry.vertex_count = points.size()
	geometry.vertex_format = RenderingDevice.DATA_FORMAT_R32G32B32_SFLOAT
	geometry.vertex_stride = 12
	geometry.index_buffer = ib
	geometry.index_count = idx.size()
	geometry.flags = RenderingDevice.ACCELERATION_STRUCTURE_GEOMETRY_OPAQUE_BIT
	var blas := rd.blas_create([geometry],RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_TRACE_BIT)
	rd.blas_build(blas)
	var source := RDShaderSource.new()
	source.source_raygen = GEN
	source.source_miss = MISS
	source.source_closest_hit = HIT
	var spirv := rd.shader_compile_spirv_from_source(source)
	for stage in [RenderingDevice.SHADER_STAGE_RAYGEN,RenderingDevice.SHADER_STAGE_MISS,RenderingDevice.SHADER_STAGE_CLOSEST_HIT]:
		var error := spirv.get_stage_compile_error(stage)
		if error:
			push_error(error)
			quit(1)
			return
	var shader := rd.shader_create_from_spirv(spirv)
	var stages := RDPipelineShader.new()
	stages.shader = shader
	var group := RDHitGroup.new()
	group.closest_hit_shader = stages
	var pipeline := rd.raytracing_pipeline_create([stages],[stages],[group],1)
	var sbt := rd.hit_sbt_create(pipeline,1024)
	var entry := rd.hit_sbt_range_alloc(sbt,1)
	rd.hit_sbt_range_update(sbt,entry,0,PackedInt32Array([0]))
	var inst := RDAccelerationStructureInstance.new()
	inst.blas = blas
	inst.hit_sbt_range = entry
	inst.mask = 255
	inst.transform = Transform3D.IDENTITY
	var tlas := rd.tlas_create(1,RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_TRACE_BIT)
	rd.tlas_build(tlas,[inst])
	var output := rd.storage_buffer_create(SIDE*SIDE*4)
	var result := RDUniform.new()
	result.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	result.binding = 0
	result.add_id(output)
	var accel := RDUniform.new()
	accel.uniform_type = RenderingDevice.UNIFORM_TYPE_ACCELERATION_STRUCTURE
	accel.binding = 1
	accel.add_id(tlas)
	var bindings := rd.uniform_set_create([result,accel],shader,0)
	var rays := rd.raytracing_list_begin()
	rd.raytracing_list_bind_raytracing_pipeline(rays,pipeline)
	rd.raytracing_list_bind_uniform_set(rays,bindings,0)
	rd.raytracing_list_trace_rays(rays,0,sbt,SIDE,SIDE,1)
	rd.raytracing_list_end()
	rd.submit()
	rd.sync()
	var img := Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RF,rd.buffer_get_data(output))
	img.convert(Image.FORMAT_L8)
	print("sky bake saved ", img.save_png("res://landscape/sky_visibility.png"))
	for rid in [bindings,output,tlas,sbt,pipeline,shader,blas,ib,vb]:
		rd.free_rid(rid)
	rd.free()
	quit()
