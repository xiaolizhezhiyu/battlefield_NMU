extends SceneTree
func _initialize():call_deferred("run")
func run():
	var s=load("res://src/sound.gd").new()
	root.add_child(s)
	s.music(true)
	var names=["prism","rescue","offline","shield","return","empty"]
	var errors=0
	if s._voices.size()!=12:quit(1);return
	for id in names:
		var snd=s.CLIPS[id]
		if snd.loop or snd.get_length()<.15 or snd.get_length()>.85:errors+=1
		var idx=s._pool_index
		s.cue(id)
		var v=s._voices[idx]
		if v.stream!=snd or not v.playing or v.volume_db!=s.LEVEL[id]:errors+=1
		var n=s._pool_index
		s.cue(id)
		if s._pool_index!=n:errors+=1
		await create_timer(.101).timeout
		print(id," length ",snd.get_length()," played ",v.get_playback_position()," dB ",v.volume_db)
		if v.get_playback_position()<=0.:errors+=1
		await create_timer(snd.get_length()+.02).timeout
		if v.playing:errors+=1
	s.set_muted(true)
	s.cue("prism")
	for v in s._voices:
		if v.playing:errors+=1
	print("PRISM AUDIO errors ",errors)
	s.queue_free()
	await process_frame
	quit(errors)
