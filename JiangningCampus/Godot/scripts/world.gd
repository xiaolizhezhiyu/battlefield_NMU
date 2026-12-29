extends Node3D

# ENet hosting and replicated spawning adapted from FPS Multiplayer Template 1.2.4.
const PLAYER := preload("res://player.tscn")
const PORT := 9999
@onready var menu: PanelContainer = $UI/Menu
@onready var controls: VBoxContainer = $UI/Menu/Margin/Actions
var in_room := false

func _ready() -> void:
	$Overview.look_at(Vector3.ZERO)
	for mesh in $Map.find_children("*", "MeshInstance3D", true, false):
		if not mesh.visible:
			continue
		var blocks_feet := mesh.name == &"campus_ground" or str(mesh.name).ends_with("_glazing")
		mesh.create_trimesh_collision()
		if blocks_feet:
			continue
		for child in mesh.get_children():
			if child is StaticBody3D:
				child.collision_layer = 4
				child.collision_mask = 0
	multiplayer.peer_connected.connect(_peer_connected)
	multiplayer.peer_disconnected.connect(_peer_disconnected)
	multiplayer.connected_to_server.connect(_entered_room)
	multiplayer.connection_failed.connect(_leave.bind("连接失败，请核对房主地址。"))
	multiplayer.server_disconnected.connect(_leave.bind("房主已离开。"))
	controls.get_node("Host").pressed.connect(host)
	controls.get_node("Join").pressed.connect(join)
	controls.get_node("Resume").pressed.connect(_resume)
	controls.get_node("Leave").pressed.connect(_leave.bind("已离开房间。"))

func host() -> void:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(PORT, 16)
	if error != OK:
		controls.get_node("Status").text = "无法创建房间，请检查 UDP 9999 端口。"
		return
	multiplayer.multiplayer_peer = peer
	_add_player(multiplayer.get_unique_id())
	_entered_room()

func join() -> void:
	var address: String = controls.get_node("Address").text.strip_edges()
	if address.is_empty():
		controls.get_node("Status").text = "请输入房主地址。"
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, PORT) != OK:
		controls.get_node("Status").text = "地址无效，无法发起连接。"
		return
	multiplayer.multiplayer_peer = peer
	controls.get_node("Host").disabled = true
	controls.get_node("Join").disabled = true
	controls.get_node("Leave").show()
	controls.get_node("Status").text = "正在连接房主…"

func _entered_room() -> void:
	in_room = true
	for button in ["Host", "Address", "Join"]:
		controls.get_node(button).hide()
	controls.get_node("Resume").show()
	controls.get_node("Leave").show()
	controls.get_node("Status").text = "已进入房间 · UDP 9999"
	_resume()

func _resume() -> void:
	menu.hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if in_room and event.is_action_pressed("ui_cancel"):
		if menu.visible:
			_resume()
		else:
			menu.show()
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			controls.get_node("Resume").grab_focus()
		get_viewport().set_input_as_handled()

func _add_player(peer_id: int) -> void:
	var player := PLAYER.instantiate()
	player.name = str(peer_id)
	$Visitors.add_child(player)

func _peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_add_player(peer_id)

func _peer_disconnected(peer_id: int) -> void:
	if multiplayer.is_server():
		var player := $Visitors.get_node_or_null(str(peer_id))
		if player:
			player.queue_free()

func _leave(message: String) -> void:
	in_room = false
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	for player in $Visitors.get_children():
		player.queue_free()
	$Overview.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.show()
	for button in ["Host", "Address", "Join"]:
		controls.get_node(button).show()
	for button in ["Host", "Join"]:
		controls.get_node(button).disabled = false
	controls.get_node("Resume").hide()
	controls.get_node("Leave").hide()
	controls.get_node("Status").text = message
