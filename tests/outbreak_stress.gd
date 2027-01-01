extends SceneTree
const Net=preload("res://network.gd")
const Rail=preload("res://rail_service.gd")
const Campaign=preload("res://campaign.gd")
const World=preload("res://outbreak_network.gd")
func _initialize(): call_deferred("run")
func fail(message:String):
	push_error("FAIL: "+message)
	quit(1)
func accounting(game:Node)->bool:
	var ids:Dictionary={}
	var total:=0
	for id in range(Net.CITIES.size()):
		var looks:Array=[]
		if id==game.city:
			for p in game.people: looks.append(p.get_meta("appearance"))
		elif game.city_states.has(id):
			for row in game.city_states[id]["people"]: looks.append(row["appearance"])
		elif game.outbreak.state["remote"].has(id):
			for row in game.outbreak.state["remote"][id]: looks.append(row["appearance"])
		else:
			for index in range(int(Net.CITIES[id]["people"])): looks.append(id*31+index)
		for row in game.rail.state["pending"].get(id,[]): looks.append(row["appearance"])
		for code in looks:
			if ids.has(code): return false
			ids[code]=true
			total+=1
	var expected:int=game.rail.state["visitors"]
	for profile in Net.CITIES: expected+=profile["people"]
	return total==expected
func run():
	seed(181818)
	var game=load("res://main.tscn").instantiate()
	var path:="user://a64_outbreak_stress_"+str(OS.get_process_id())+".save"
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	game.save_path=path
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.menu.start_clicked()
	await process_frame
	var original:int=game.outbreak.network_infected()
	for i in range(1200):
		game._process(.25)
		if i%40==0:
			await process_frame
			if not accounting(game) or not Rail.valid_data(game.rail.snapshot()) or not World.valid_data(game.outbreak.snapshot()):
				fail("Population or saved manifest invariant at simulation step %d"%i)
				return
	if not accounting(game) or game.outbreak.state["ticks"]<20 or game.outbreak.state["transfers"]<10 or game.rail.state["services"]<5 or game.outbreak.network_infected()<=original:
		fail("Expected lively local and national activity across five simulated minutes")
		return
	if not game.save_campaign(true) or not Campaign.valid_state(game.saved_campaign()):
		fail("Active stress campaign must remain loadable")
		return
	print("STRESS PASSED: 300 simulated seconds; ",game.outbreak.state["ticks"]," offscreen ticks; ",game.outbreak.state["transfers"]," remote transfers; ",game.rail.state["services"]," station services; ",original," → ",game.outbreak.network_infected()," infected nationally. No duplicate passenger identities.")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	quit(0)
