extends SceneTree
## Pack standard stereo Vorbis into standalone Godot resources, preserving loop flags.
func _initialize():
	for key in ["surface","depth","wake","entry","rise","sink","left","right"]:
		var clip=AudioStreamOggVorbis.load_from_file(ProjectSettings.globalize_path("res://previews/swim_"+key+".ogg"))
		if not clip or clip.get_length()<.5:quit(1);return
		clip.loop=key in ["surface","depth","wake"]
		clip.loop_offset=0.
		clip.resource_name="Swim_"+key
		if ResourceSaver.save(clip,"res://sound/swim_"+key+".res")!=OK:quit(1);return
		print("Packed ",key," ",clip.get_length()," loop=",clip.loop)
	quit()
