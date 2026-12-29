extends Node
## Original score with matched-length exploration and contest stems.
## No global audio bus changes. All players belong to this scene.

const CLIPS := {
	"horizon": preload("res://sound/horizon.ogg"),
	"relay": preload("res://sound/relay.ogg"),
	"wind": preload("res://sound/wind.ogg"),
	"deploy": preload("res://sound/deploy.ogg"),
	"claim": preload("res://sound/claim.ogg"),
	"pulse": preload("res://sound/pulse.ogg"),
	"click": preload("res://sound/click.ogg"),
	"win": preload("res://sound/win.ogg"),
	"lose": preload("res://sound/lose.ogg"),
	"step0": preload("res://sound/step0.ogg"),
	"step1": preload("res://sound/step1.ogg"),
	"step2": preload("res://sound/step2.ogg"),
	"step3": preload("res://sound/step3.ogg"),
	"water0": preload("res://sound/water0.ogg"),
	"water1": preload("res://sound/water1.ogg"),
	"prism": preload("res://sound/prism.ogg"),
	"rescue": preload("res://sound/rescue.ogg"),
	"offline": preload("res://sound/offline.ogg"),
	"shield": preload("res://sound/shield.ogg"),
	"return": preload("res://sound/return.ogg"),
	"empty": preload("res://sound/empty.ogg")
}
const LEVEL := {
	"step": -12., "water": -13., "claim": -7., "pulse": -9., "click": -12.,
	"deploy": -7.5, "win": -5., "lose": -5.,
	"prism": -10.5, "rescue": -7.5, "offline": -7.5,
	"shield": -9., "return": -10., "empty": -11.5
}
# Suppress repeated state notifications while keeping light pulses responsive.
const GAP_MS := {"step": 90, "water": 215, "prism": 72, "rescue": 340,
	"offline": 320, "shield": 148, "return": 210, "empty": 220}
var _layers: Array[AudioStreamPlayer] = []
var _voices: Array[AudioStreamPlayer] = []
var _spatial: Array[AudioStreamPlayer3D] = []
var _last := {}
var _stride := 0
var _pool_index := 0
var _cross := 0.
var _active := false
var _muted := false
var _finished := false
var _intro := 0.
var _duck := 1.
var _volume := 1.
var _swim
const SwimSound=preload("res://src/swim_sound.gd")

func _ready() -> void:
	if DisplayServer.get_name()=="headless":
		set_process(false)
		return
	_swim=SwimSound.new()
	_swim.name="WaterSound"
	add_child(_swim)
	_swim.set_muted(_muted)
	for id in ["horizon", "relay", "wind"]:
		var player := AudioStreamPlayer.new()
		player.name = id
		player.volume_db = -80.
		var clip := CLIPS[id] as AudioStreamOggVorbis
		clip.loop = true
		player.stream = clip
		add_child(player)
		_layers.append(player)
	for i in 12:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	for n in 10:
		var fx=AudioStreamPlayer3D.new()
		fx.unit_size=7.
		fx.max_distance=54.
		fx.volume_db=-15.
		fx.attenuation_filter_cutoff_hz=4700.
		add_child(fx)
		_spatial.append(fx)
	for player in _layers:
		player.play()

func nearby(point:Vector3,team:int,kind:int):
	if _muted or _finished:return
	for fx in _spatial:
		if fx.playing:continue
		fx.global_position=point
		fx.stream=CLIPS.rescue if kind==1 else CLIPS.prism
		fx.pitch_scale=(1.04 if team==0 else .78)*randf_range(.94,1.05)
		fx.play()
		break

func music(active: bool) -> void:
	_active = active
	if not active and _swim:_swim.reset()
	if _finished:
		for voice in _voices:
			if voice.stream == CLIPS.win or voice.stream == CLIPS.lose:
				voice.stop()
	_finished = false

func set_muted(value: bool) -> void:
	_muted = value
	if _swim:_swim.set_muted(value)
	if value:
		for voice in _spatial:voice.stop()
		for voice in _voices:
			voice.stop()

func cue(id: String) -> void:
	if id == "win" or id == "lose":
		_finished = true
		if _swim:_swim.reset()
	if _muted or not LEVEL.has(id) or _voices.is_empty():
		return
	var now := Time.get_ticks_msec()
	var gap := int(GAP_MS.get(id,60))
	if now - int(_last.get(id,-500)) < gap:
		return
	_last[id] = now
	var key := id
	var speed := 1.0
	if id == "step" or id == "water":
		var variants := 4 if id == "step" else 2
		key = id + str(_stride % variants)
		_stride += 1
		speed = randf_range(.945,1.055)
	if id == "prism":speed = randf_range(.976,1.024)
	var voice := _voices[_pool_index]
	for n in _voices.size():
		voice = _voices[_pool_index]
		_pool_index = (_pool_index+1) % _voices.size()
		if not voice.playing:
			break
	voice.stream = CLIPS[key]
	voice.pitch_scale = speed
	voice.volume_db = LEVEL[id]
	voice.play()

func _process(dt: float) -> void:
	_cross = move_toward(_cross, 1. if _active else 0., dt*.72)
	_volume = move_toward(_volume, 0. if _muted else 1., dt*15.)
	_intro = minf(_intro+dt*.77,1.)
	_duck = move_toward(_duck, .13 if _finished else 1., dt*2.8)
	var level := _intro * _volume * _duck
	if _swim:level*=_swim.music_factor()
	_layers[0].volume_db = linear_to_db(maxf(.00001, (1.-_cross)*level*.43))
	_layers[1].volume_db = linear_to_db(maxf(.00001, _cross*level*.32))
	var wind := _intro*_volume*.125
	if _swim:wind*=_swim.wind_factor()
	_layers[2].volume_db = linear_to_db(maxf(.00001,wind))

func water_state(in_water:bool,submerged:bool,speed:float,dt:float)->void:
	if _swim and not _finished:_swim.tick(in_water,submerged,speed,dt)

func _exit_tree() -> void:
	for player in _voices+_layers+_spatial:
		player.stop()
		player.stream=null
