extends Node
## Per-player stereo water soundscape. The three beds use independent
## loop lengths so a complete swell does not repeat on every stroke.
const CLIPS={
	"surface":preload("res://sound/swim_surface.res"),
	"depth":preload("res://sound/swim_depth.res"),
	"wake":preload("res://sound/swim_wake.res"),
	"entry":preload("res://sound/swim_entry.res"),
	"rise":preload("res://sound/swim_rise.res"),
	"sink":preload("res://sound/swim_sink.res"),
	"left":preload("res://sound/swim_left.res"),
	"right":preload("res://sound/swim_right.res")
}
var _beds:Dictionary={}
var _events:Array[AudioStreamPlayer]=[]
var _rng=RandomNumberGenerator.new()
var _wet=false
var _below=false
var _muted=false
var _last_wet=0.
var _release=0.
var _surface_gate=0.
var _dive_gate=0.
var _stroke=0.
var _right=false
var _speed=0.
var _water=0.
var _depth=0.
var _motion=0.
var _next=0

func _ready():
	_rng.randomize()
	for key in ["surface","depth","wake"]:
		var p=AudioStreamPlayer.new()
		p.name="Water_"+key
		p.volume_db=-80.
		p.stream=CLIPS[key]
		add_child(p)
		_beds[key]=p
	for j in 5:
		var p=AudioStreamPlayer.new()
		p.name="Droplets_"+str(j)
		add_child(p)
		_events.append(p)

func set_muted(flag:bool):
	_muted=flag
	if flag:
		for p in _events:p.stop()
		for p in _beds.values():
			p.stop()
			p.volume_db=-80.
		_water=0.
		_depth=0.
		_motion=0.

func _cue(key:String,gain_db:float,pitch:float):
	if _muted:return
	for i in _events.size():
		var p=_events[_next]
		_next=(_next+1)%_events.size()
		if p.playing:continue
		p.stream=CLIPS[key]
		p.pitch_scale=pitch*_rng.randf_range(.964,1.034)
		p.volume_db=gain_db+_rng.randf_range(-.55,.55)
		p.play()
		return

func _mix_bed(key:String,gain:float):
	var p:AudioStreamPlayer=_beds[key]
	if gain<.0002:
		p.volume_db=-80.
		if p.playing:p.stop()
		return
	p.volume_db=linear_to_db(gain)
	if not p.playing:p.play(_rng.randf_range(0.,p.stream.get_length()*.86))

func tick(in_water:bool,submerged:bool,speed:float,dt:float):
	if not is_finite(dt) or dt<=0.:return
	var d=minf(dt,.10)
	var moving=clampf(speed/3.7,0.,1.) if is_finite(speed) and in_water else 0.
	var below=in_water and submerged
	_surface_gate=maxf(0.,_surface_gate-d)
	_dive_gate=maxf(0.,_dive_gate-d)
	# A narrow strip of shallow terrain can straddle the swimming threshold.
	# Require a short stable interval before playing the shore sound.
	if in_water:
		_release=0.
		_last_wet+=d
		if not _wet:
			if _surface_gate<=0.:
				_cue("entry",-9.4+moving*2.6,.95+moving*.08)
				_surface_gate=.81
			_stroke=.43
		if below and not _below:
			if _dive_gate<=0. and _wet:_cue("sink",-10.4,1.)
			_dive_gate=.53
			_stroke=.33
		elif not below and _below:
			if _dive_gate<.29:_cue("rise",-11.7,1.05)
			_dive_gate=.37
			_stroke=.31
		if not below and moving>.09:
			_stroke-=d
			if _stroke<=0.:
				_cue("right" if _right else "left",-17.3+moving*5.6,.87+moving*.19)
				_right=not _right
				_stroke=lerpf(1.13,.48,sqrt(moving))*_rng.randf_range(.93,1.07)
		elif moving<=.09:
			_stroke=minf(_stroke,.13)
	else:
		if _wet:
			if _last_wet>.28:_release=.12
			_last_wet=0.
		if _release>0.:
			_release-=d
			if _release<=0.:_cue("rise",-15.5,.94)
	_wet=in_water
	_below=below
	_speed=moving
	_water=lerpf(_water,1. if in_water and not _muted else 0.,1.-exp(-d*(9.5 if in_water else 5.9)))
	_depth=lerpf(_depth,1. if below and not _muted else 0.,1.-exp(-d*(10. if below else 7.5)))
	_motion=lerpf(_motion,_speed,1.-exp(-6.5*d))
	if _muted:return
	_mix_bed("surface",_water*(1.-_depth)*(.121+.043*_motion))
	_mix_bed("depth",_water*_depth*.235)
	_mix_bed("wake",_water*_motion*(.052+.115*_depth))
	_beds.wake.pitch_scale=.87+.22*_motion
	for p in _events:
		if not p.playing:continue
		if below and p.stream in [CLIPS.left,CLIPS.right,CLIPS.rise]:
			p.volume_db=move_toward(p.volume_db,-70.,d*96.)
		elif not in_water and p.stream!=CLIPS.rise:
			p.volume_db=move_toward(p.volume_db,-70.,d*64.)

func music_factor()->float:
	return 1.-.74*_depth

func wind_factor()->float:
	return (1.-.49*_water)*(1.-.97*_depth)

func reset():
	_wet=false
	_below=false
	_release=0.
	_last_wet=0.
	_surface_gate=0.
	_dive_gate=0.
	_stroke=0.
	_motion=0.
	_depth=0.
	_water=0.
	for p in _events:p.stop()
	for p in _beds.values():p.stop()

func _exit_tree():
	# Players are owned by this scene and are released with it.
	for p in get_children():
		p.stop()
		p.stream=null
