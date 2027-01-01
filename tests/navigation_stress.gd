extends SceneTree
const Layout=preload("res://station_layout.gd")
func _initialize():
	var layout:=Layout.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=160016
	var failed:=0
	var total:=0
	for i in range(1200):
		var p:=Vector3(rng.randf_range(-20.5,63.0),0,rng.randf_range(-14.5,8.5))
		if not layout.walkable(p): continue
		total+=1
		if layout.route(p,Vector3(-7,0,6.5)).is_empty():
			failed+=1
			if failed<15: print("FAILED ",p)
	print("Stress checked ",total," valid positions; ",failed," failures")
	quit(1 if failed>0 else 0)
