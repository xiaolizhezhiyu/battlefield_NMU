extends RefCounted
# A single local profile. Automated games never update a player's records.
var data=ConfigFile.new()
var filename="user://nmu_profile.cfg"
var persist=false
var sensitivity=3
var graphics=2
var new_best=false
const SENS=[.001,.0014,.0018,.0022,.0028,.0035,.0045]
const QUALITY=["流畅","均衡","精细"]
func setup(game):
	var args=OS.get_cmdline_args()
	var extras=OS.get_cmdline_user_args()
	persist=DisplayServer.get_name()!="headless" and not args.has("--script") and not args.has("--write-movie") and not extras.has("--verify-release") and not extras.has("--showcase")
	if persist and FileAccess.file_exists(filename):data.load(filename)
	sensitivity=clampi(int(data.get_value("options","mouse",3)),0,6)
	graphics=clampi(int(data.get_value("options","graphics",2)),0,2)
	game.muted=bool(data.get_value("options","mute",false))
	apply(game)
func apply(game):
	game.drag_sensitivity=SENS[sensitivity]
	game.audio.set_muted(game.muted)
	var viewport=game.get_viewport()
	viewport.scaling_3d_scale=[.67,.84,1.][graphics]
	viewport.msaa_3d=Viewport.MSAA_2X if graphics==2 else Viewport.MSAA_DISABLED
	viewport.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
func save(game):
	data.set_value("options","mouse",sensitivity)
	data.set_value("options","graphics",graphics)
	data.set_value("options","mute",game.muted)
	apply(game)
	_write()
func _write():
	if persist and data.save(filename)!=OK:push_warning("Cannot write local NMU profile.")
func section(game):
	if game.race.enabled:return "run_"+str(game.selected)
	if game.photo.enabled:return "photo"
	if game.tour:return "tour"
	return "lake" if game.lakeside else "valley"
func record(game):
	var key=section(game)
	new_best=false
	if key=="tour":return
	var score=int(game.score)
	if game.photo.enabled:score=int(game.points[0])
	if game.race.enabled:
		var runner=game.race.racers[0]
		score=runner.total
		if runner.time>0. and runner.time<float(data.get_value(key,"fastest",INF)):
			data.set_value(key,"fastest",runner.time)
			new_best=true
	if score>int(data.get_value(key,"best",-1)):
		new_best=true
		data.set_value(key,"best",score)
	data.set_value(key,"played",int(data.get_value(key,"played",0))+1)
	if game.points[game.side]>game.points[1-game.side]:data.set_value(key,"wins",int(data.get_value(key,"wins",0))+1)
	_write()
func summary(game):
	var key=section(game)
	if not data.has_section(key):return ""
	var total=int(data.get_value(key,"played",0))
	var won=int(data.get_value(key,"wins",0))
	var best=int(data.get_value(key,"best",0))
	var result="已赛 %d 局    /    %d 胜    /    最佳 %d 分"%[total,won,best]
	if data.has_section_key(key,"fastest"):result+="    /    最快 %.2f s"%data.get_value(key,"fastest")
	return result
