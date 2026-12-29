extends SceneTree
var terrain
var trees=[]
func _initialize():call_deferred("run")
func run():
	terrain=load("res://src/campus.gd").new()
	root.add_child(terrain)
	var plants=JSON.parse_string(FileAccess.get_file_as_string("res://assets/planting.json"))
	for plant in plants:
		var point=Vector2(plant[1],plant[2])
		if not terrain.clear_view(point,plant[3]):trees.append(point)
	for plant in terrain.garden:trees.append(Vector2(plant[1],plant[2]))
	for i in 6:
		var start=terrain.spots[i].pos
		var route=[start]
		var goal=terrain.spots[i].yaw
		var dir=Vector2.UP.rotated(-goal)
		seed(i+45)
		print(i," ",_solve(route,dir)," ",route)
	quit()
func _solve(route,dir):
	if route.size()==11:return true
	var start=route.back()
	var choices=[]
	for i in range(-8,9):
		if route.size()>1 and abs(i)>4:continue
		var newdir=dir.rotated(i*PI/8.)
		var p=start+newdir*randf_range(21.,33.)
		var blocked=false
		for old in route:
			if p.distance_to(old)<19.:blocked=true
		if blocked:continue
		var score=0.
		for tree in trees:
			if tree.distance_squared_to(start)>1300.:continue
			var dist=tree.distance_to(Geometry2D.get_closest_point_to_segment(tree,start,p))
			if dist<3.:score-=(3.-dist)*2.8
		for x in range(0,41):
			var center=start.lerp(p,x/40.)
			for s in [0,1,-1,.5,-.5]:
				var q=center+s*newdir.orthogonal()*2.82
				if terrain.blocked(q) or terrain.height(q)<-.05:
					blocked=true
					break
			if blocked:break
			if terrain.height(center)>.022:score+=.097
		if not blocked:
			score+=randf()*2.2-abs(i-1)*.36
			if i==0:score-=.8
			choices.append([score,p,newdir])
	choices.sort_custom(func(a,b):return a[0]>b[0])
	for c in choices:
		route.append(c[1])
		if _solve(route,c[2]):return true
		route.pop_back()
	return false
