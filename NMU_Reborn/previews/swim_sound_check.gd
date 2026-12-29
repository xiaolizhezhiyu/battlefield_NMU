extends SceneTree
## Run with normal rendering and --audio-driver Dummy for a silent integration test.
var s
var w
var failed=[]
var n=0
var bus_state=[]
const S=preload("res://src/sound.gd")
const DT=1./60.

func _initialize():call_deferred("run")

func check(ok,title):
	n+=1
	if not ok:
		failed.append(title)
		print("FAIL ",title)

func tick(wet,submerged,speed,frames):
	for i in frames:
		s.water_state(wet,submerged,speed,DT)
		s._process(DT)

func bus_settings():
	var data=[]
	for i in AudioServer.bus_count:
		data.append([AudioServer.get_bus_name(i),AudioServer.get_bus_volume_db(i),AudioServer.is_bus_mute(i),AudioServer.get_bus_effect_count(i)])
	return data

func all_quiet():
	for p in w.get_children():
		if p.playing:return false
	return true

func run():
	bus_state=bus_settings()
	s=S.new()
	root.add_child(s)
	if not s._swim:
		s.water_state(true,true,2.8,DT)
		s.water_state(false,false,0.,DT)
		print("HEADLESS_NO_AUDIO_OK")
		quit()
		return
	s.set_process(false)
	s.music(true)
	w=s._swim
	for key in w.CLIPS:
		var clip=w.CLIPS[key]
		check(clip is AudioStreamOggVorbis and clip.get_length()>.5,key+" embedded stream")
		check(clip.loop==(key in ["surface","depth","wake"]),key+" loop flag")
	tick(false,false,0.,110)
	var music=s._layers[1].volume_db
	var wind=s._layers[2].volume_db
	check(all_quiet(),"no startup water sounds")
	tick(true,false,3.7,1)
	check(w._events[0].stream==w.CLIPS.entry and w._events[0].playing,"single entry")
	tick(true,false,3.7,8)
	tick(false,false,0.,3)
	tick(true,false,3.7,4)
	check(w._next==1,"bank threshold does not retrigger")
	tick(true,false,3.7,25)
	check(w._events[1].stream==w.CLIPS.left,"alternating left stroke")
	tick(true,false,3.7,34)
	check(w._events[2].stream==w.CLIPS.right,"alternating right stroke")
	check(w._beds.surface.playing and w._beds.wake.playing and not w._beds.depth.playing,"surface swim beds")
	var movement=w._beds.wake.volume_db
	await create_timer(.22).timeout
	check(w._beds.surface.get_playback_position()>.01 and w._beds.wake.get_playback_position()>.01,"advancing water streams")
	var next=w._next
	tick(true,false,0.,90)
	check(w._next==next and not w._beds.wake.playing,"idle surface has no strokes or wake")
	tick(true,true,3.7,1)
	check(w._events[next].stream==w.CLIPS.sink and w._events[next].playing,"dive event")
	var initial=w._depth
	tick(true,true,3.7,6)
	check(w._depth>initial and w._depth<.95,"submersion crossfade")
	tick(true,true,3.7,90)
	check(w._beds.depth.playing and w._beds.wake.playing and not w._beds.surface.playing,"underwater beds")
	check(w._beds.wake.volume_db>movement+6.,"underwater motion emphasis")
	check(s._layers[1].volume_db<music-9. and s._layers[2].volume_db<wind-21.,"damped scene wind and music")
	print("DEPTH music=",s._layers[1].volume_db," wind=",s._layers[2].volume_db," ambience=",w._beds.depth.volume_db)
	var other=S.new()
	root.add_child(other)
	other.set_process(false)
	other.music(true)
	for i in 120:other._process(DT)
	check(absf(other._layers[1].volume_db-music)<.001 and absf(other._layers[2].volume_db-wind)<.001,"second scene unaffected")
	other.free()
	await create_timer(1.45).timeout
	next=w._next
	tick(true,false,0.,1)
	check(w._events[next].playing and w._events[next].stream==w.CLIPS.rise,"surfacing event")
	tick(true,false,0.,90)
	check(w._beds.surface.playing and not w._beds.depth.playing,"surface ambience restored")
	var before=w._beds.surface.volume_db
	tick(false,false,0.,3)
	check(w._beds.surface.volume_db<before and w._beds.surface.volume_db>-35.,"shore level ramps down")
	tick(false,false,0.,100)
	check(not w._beds.depth.playing and not w._beds.surface.playing and not w._beds.wake.playing,"shore stops all loops")
	check(absf(s._layers[1].volume_db-music)<.01 and absf(s._layers[2].volume_db-wind)<.01,"dry music and wind exactly restored")
	tick(true,true,2.,35)
	s.set_muted(true)
	check(all_quiet(),"mute immediately silences water")
	tick(true,true,2.,31)
	check(all_quiet(),"muted remains silent")
	s.set_muted(false)
	next=w._next
	tick(true,true,2.,35)
	check(w._beds.depth.playing and w._next==next,"resume depth without repeated entry")
	s.music(false)
	check(all_quiet(),"returning to menu clears water")
	s.music(true)
	tick(true,false,2.,35)
	s.cue("win")
	tick(true,false,2.,10)
	check(all_quiet(),"match results stay dry")
	check(bus_state==bus_settings(),"no global mixer changes")
	s.free()
	# Allow the audio thread to release active Vorbis playback buffers.
	await create_timer(.32).timeout
	check(not is_instance_valid(w),"players released with scene")
	print("WATER_AUDIO_CHECK ",n-failed.size(),"/",n," ",failed)
	quit(0 if failed.is_empty() else 1)
