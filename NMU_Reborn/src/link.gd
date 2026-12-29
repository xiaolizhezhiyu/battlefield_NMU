extends Node
## Local co-op and versus rooms. No network listener is opened until host() is called.
## Snapshots and inputs are sent at the rate chosen by the game. Late packets are
## ignored so that a delayed frame never rewinds a remote player or a capture.
const Snapshot = preload("res://src/snapshot.gd")
const PORT := 26991
const MAX_GUESTS := 3
const CONNECT_TIMEOUT_MS := 8500
const LOCAL := 0
const HOST := 1
const CLIENT := 2

var mode: int = LOCAL
var versus := false
var round_id := 1
var teams := {}
var seats := {}
var finished := {}
var port := PORT
func team_counts() -> Array:
	var counts := [1,0]
	if mode!=LOCAL:
		for id in teams:counts[teams[id]]+=1
	return counts
func next_round():
	if mode!=HOST:return
	round_id+=1
	inputs.clear()
func my_team()->int:
	return int(teams.get(multiplayer.get_unique_id(),0)) if mode==CLIENT else 0

var ready_to_play: bool = false
var status: String = "单人模式"
var peers: Array[int] = []
var inputs: Dictionary = {}
var snapshot: Dictionary = {}
var bind_address: String = "*"

var _peer: ENetMultiplayerPeer
var _sent: int = 0
var _received: int = -1
var _last_input: Dictionary = {}
var _deadline: int = 0
var _generation: int = 0
var _restore_relay: bool = true

func _init() -> void:
	name = "Link"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_connected)
	multiplayer.peer_disconnected.connect(_departed)
	multiplayer.connected_to_server.connect(_joined)
	multiplayer.connection_failed.connect(_lost.bind("未能连接房主"))
	multiplayer.server_disconnected.connect(_lost.bind("房主已离开"))

func host(opposed:=false) -> bool:
	stop()
	var next := ENetMultiplayerPeer.new()
	if bind_address != "*":
		next.set_bind_ip(bind_address)
	var err := next.create_server(port, MAX_GUESTS)
	if err != OK:
		status = "建房失败，请检查端口 26991"
		return false
	_peer = next
	mode = HOST
	versus = opposed
	if multiplayer is SceneMultiplayer:
		_restore_relay = multiplayer.server_relay
		multiplayer.server_relay = false
	multiplayer.multiplayer_peer = next
	ready_to_play = true
	_host_status()
	return true

func join(address: String) -> bool:
	stop()
	var target := address.strip_edges()
	if target.to_lower() == "localhost":
		target = "127.0.0.1"
	if target.ends_with(":26991") and target.count(":") == 1:
		target = target.trim_suffix(":26991")
	if target.is_empty() or not target.is_valid_ip_address():
		status = "请输入房主的局域网 IP"
		return false
	var next := ENetMultiplayerPeer.new()
	var err := next.create_client(target, port)
	if err != OK:
		status = "无法连接，请检查地址"
		return false
	_peer = next
	mode = CLIENT
	status = "正在连接房主…"
	_deadline = Time.get_ticks_msec() + CONNECT_TIMEOUT_MS
	multiplayer.multiplayer_peer = next
	return true

func stop() -> void:
	_generation += 1
	var was_host := mode == HOST
	mode = LOCAL
	teams.clear()
	seats.clear()
	finished.clear()
	versus=false
	round_id=1
	ready_to_play = false
	_deadline = 0
	_sent = 0
	_received = -1
	_last_input.clear()
	peers.clear()
	inputs.clear()
	# Detach instead of clearing a dictionary that the game may still be displaying.
	snapshot = {}
	if _peer != null:
		if is_inside_tree() and multiplayer.multiplayer_peer == _peer:
			multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
			if was_host and multiplayer is SceneMultiplayer:
				multiplayer.server_relay = _restore_relay
		_peer.close()
		_peer = null
	status = "单人模式"

func _exit_tree() -> void:
	stop()

func _process(_dt: float) -> void:
	if mode == CLIENT and _deadline > 0 and Time.get_ticks_msec() >= _deadline:
		stop()
		status = "连接超时，请检查地址或房间人数"

func _host_status() -> void:
	status = "房主在线  %d / 4" % (1 + peers.size())

func _connected(id: int) -> void:
	if mode == HOST and id > 1 and not peers.has(id):
		var counts=team_counts()
		teams[id]=1 if versus and counts[1]<counts[0] else 0
		for number in range(1,MAX_GUESTS+1):
			if not seats.values().has(number):
				seats[id]=number
				break
		peers.append(id)
		_host_status()

func _departed(id: int) -> void:
	if mode == HOST:
		peers.erase(id)
		teams.erase(id)
		seats.erase(id)
		inputs.erase(id)
		_last_input.erase(id)
		_host_status()

func _joined() -> void:
	if mode == CLIENT:
		_deadline = 0
		ready_to_play = true
		status = "正在等待分队"

func _lost(reason: String) -> void:
	if mode == CLIENT:
		ready_to_play = false
		_deadline = 0
		# Finish polling before replacing the peer. Do not tear down a later join.
		_finish_loss.call_deferred(_generation, reason)

func _finish_loss(generation: int, reason: String) -> void:
	if generation == _generation and mode == CLIENT:
		stop()
		status = reason

func push_state(data: Dictionary, final:=false) -> void:
	if mode != HOST or not ready_to_play or peers.is_empty():
		return
	data.teams=teams
	data.seats=seats
	data.versus=versus
	data.round_id=round_id
	_sent += 1
	var packet=Snapshot.encode(data)
	if final:_results.rpc(_sent,packet)
	else:_receive_state.rpc(_sent,packet)

@rpc("authority", "call_remote", "reliable", 0)
func _results(seq:int,packet:PackedByteArray):
	if mode!=CLIENT or multiplayer.get_remote_sender_id()!=1:return
	var data=Snapshot.decode(packet)
	if data.is_empty() or not data.over:return
	finished.clear()
	finished[data.round_id]=data
	if seq>_received:
		_received=seq
		teams=data.teams
		seats=data.seats
		versus=data.versus
		round_id=data.round_id
		snapshot=data

func push_input(data: Dictionary) -> void:
	if mode != CLIENT or not ready_to_play:
		return
	var fields := _validated(data)
	if fields.is_empty():
		return
	fields.round_id=round_id
	_sent += 1
	_receive_input.rpc_id(1, _sent, fields)

@rpc("authority", "call_remote", "unreliable", 0)
func _receive_state(seq: int, packet: PackedByteArray) -> void:
	if mode != CLIENT or multiplayer.get_remote_sender_id() != 1 or seq <= _received:
		return
	var data := Snapshot.decode(packet)
	if data.is_empty():return
	if not data.teams.has(multiplayer.get_unique_id()):return
	_received = seq
	teams=data.teams
	seats=data.seats
	versus=data.versus
	round_id=data.round_id
	status="已加入"+("蓝队" if my_team()==0 else "橙队")
	snapshot = data

@rpc("any_peer", "call_remote", "unreliable", 0)
func _receive_input(seq: int, data: Dictionary) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if mode != HOST or not peers.has(sender) or seq <= int(_last_input.get(sender,-1)):
		return
	var fields := _validated(data)
	if fields.is_empty():
		return
	if data.get("round_id",0)!=round_id:return
	fields.team=teams[sender]
	if inputs.has(sender):
		fields.pulse = maxi(fields.pulse, inputs[sender].pulse)
	_last_input[sender] = seq
	inputs[sender] = fields

func _validated(data: Dictionary) -> Dictionary:
	if typeof(data.get("p")) != TYPE_VECTOR2 or typeof(data.get("active")) != TYPE_BOOL:
		return {}
	for field in ["role", "pulse", "order"]:
		if typeof(data.get(field)) != TYPE_INT:
			return {}
	for field in ["yaw", "speed"]:
		if typeof(data.get(field)) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(data[field])):
			return {}
	if typeof(data.get("depth",0.)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(data.get("depth",0.))):return {}
	if typeof(data.get("order_id",0))!=TYPE_INT:return {}
	if typeof(data.get("seq",0))!=TYPE_INT or typeof(data.get("target",-1))!=TYPE_INT:return {}
	var p: Vector2 = data.p
	if not p.is_finite():
		return {}
	return {
		"p": p.clamp(Vector2(-141., -105.), Vector2(141., 105.)),
		"yaw": wrapf(float(data.yaw), -PI, PI),
		"speed": clampf(float(data.speed), 0., 36.),
		"role": clampi(data.role, 0, 2),
		"depth":clampf(data.get("depth",0.),0.,1.8),
		"pulse": clampi(data.pulse, 0, 2147483647),
		"order": clampi(data.order, -1, 4),
		"order_id": clampi(data.get("order_id",0),0,2147483647),
		"active": data.active,
		"seq": clampi(data.get("seq",0),0,2147483647),
		"target": clampi(data.get("target",-1),-1,2147483670),
		"bike": data.get("bike",false) == true if typeof(data.get("bike")) == TYPE_BOOL else false
	}
