extends SceneTree
func _initialize():call_deferred("start")
func start():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	var demo=load("res://src/showcase.gd").new()
	game.add_child(demo)
	demo.start(game,false)
