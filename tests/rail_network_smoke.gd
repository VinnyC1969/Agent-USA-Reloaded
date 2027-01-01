extends SceneTree
const Net=preload("res://network.gd")
const Ops=preload("res://operations.gd")
const Campaign=preload("res://campaign.gd")
func _initialize(): call_deferred("run")
func check(ok:bool,label:String)->bool:
	if not ok:
		push_error("FAIL: "+label)
		quit(1)
		return false
	print("PASS: "+label)
	return true
func run():
	seed(222)
	var game=load("res://main.tscn").instantiate()
	var path:="user://a64_network_test_"+str(OS.get_process_id())+".save"
	game.save_path=path
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.atmosphere.enabled=false
	game.outbreak.enabled=false
	game.rail.scheduling_enabled=false
	game.menu.choose_mode(1)
	game.menu.start_clicked()
	await process_frame
	if not check(Net.CITIES.size()==30 and Net.LINKS.size()==43 and Ops.MISSIONS.size()==30,"Thirty stable cities, 43 edges and 30 field assignments"): return
	for a in range(Net.CITIES.size()):
		for b in range(Net.CITIES.size()):
			if a==b: continue
			var legs:=Net.shortest_route(a,b)
			var prev:=a
			for stop in legs:
				if not Net.connected(prev,stop):
					check(false,"Every automatic connection uses a rail link")
					return
				prev=stop
			if prev!=b:
				check(false,"Every city pair is connected")
				return
	if not check(true,"All 870 ordered city pairs have valid route paths"): return
	var railmap:Control=game.route_map
	railmap.open_map()
	await process_frame
	if not check(railmap.page_count()==2 and railmap.destinations().size()==29,"All destinations fit on two pages"): return
	var next:=InputEventMouseButton.new()
	next.button_index=MOUSE_BUTTON_LEFT
	next.pressed=true
	next.position=railmap.ui_offset+railmap.NEXT.get_center()*railmap.ui_scale
	railmap._gui_input(next)
	if not check(railmap.page==1 and railmap.selected==17,"Mouse Next selects first destination on page 2"): return
	var last:=InputEventMouseButton.new()
	last.button_index=MOUSE_BUTTON_LEFT
	last.pressed=true
	last.position=railmap.ui_offset+railmap.route_row(12).get_center()*railmap.ui_scale
	railmap._gui_input(last)
	if not check(railmap.selected==29,"Last destination on second page is reachable with mouse"): return
	railmap.cycle(1)
	if not check(railmap.selected==1 and railmap.page==0,"Keyboard selection wraps across pages"): return
	railmap.choose(21)
	if not check(railmap.page==1 and railmap.selected==21,"Selecting a new city switches to correct page"): return
	railmap.hide()
	var old_save:Dictionary=game.saved_campaign()
	if not check(not old_save.is_empty() and Campaign.valid_state(old_save),"Existing version-one save format remains valid"): return
	if not check(game.station_root.has_node("ExpressPlatform") and game.train_root==game.local_train_root,"Platform 2 exists separately from local commuter trains"): return
	if not check(game.request_travel(21),"Book express service to Phoenix"): return
	if not check(game.train_root==game.express_root and game.train_root!=game.local_train_root and game.train_root.get_child(0).get_meta("train_variant")==2,"Panorama express uses separate double-decker rail cars"): return
	if not check(game.boarding_path[-1].z>15.0 and game.boarding_path.has(Vector3(game.EXPRESS_CROSS_X,0,14.5)),"Reserved crossing routes agent to the express platform"): return
	for i in range(400):
		if game.travel_phase!=-1: break
		game._process(.1)
	if not check(game.travel_phase==0 and not game.agent.visible,"Agent completes reserved crossing and boards express"): return
	game._process(4.0)
	if not check(game.travel_phase==2 and game.journey.train.get_child(0).get_meta("train_variant")==2,"Montage uses same type of express train"): return
	var types:Dictionary={}
	for scene in game.journey.landscape: types[scene.get_meta("biome")]=true
	if not check(types.has("desert") and types.size()>=2,"Cross-country travel includes destination desert and other regional scenery"): return
	var gate:Node3D=game.journey.gates[0]
	var old_rot:float=gate.rotation.z
	var old_x:float=game.journey.freight.position.x
	game._process(3.0)
	if not check(gate.rotation.z!=old_rot and game.journey.freight.position.x!=old_x,"Crossing gate and scenic freight animate during montage"): return
	game._process(7.0)
	if not check(game.city==21 and game.travel_phase==1 and game.train_root==game.express_root,"Express arrives at separate platform in Phoenix"): return
	game._process(2.0)
	if not check(not game.traveling and game.city==21 and game.train_root==game.local_train_root and game.express_root==null,"Arrival restores normal local rail scheduler"): return
	if not check(game.gems.is_empty() and game.local_infected()==0 and game.cityscape_root.get_meta("plant")=="cactus","Previously unvisited Phoenix is healthy, has no free crystals and builds desert scenery"): return
	if not check(game.save_campaign(true) and game.continue_campaign() and game.city==21,"New city autosave and continue work"): return
	game.local_service=true
	game.rail.phase=game.rail.OPEN
	game.rail.destination=20
	if not check(game.request_travel(20) and game.train_root==game.local_train_root and game.boarding_path[-1].z<10.0,"Local service still boards platform 1"): return
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("ALL RAIL NETWORK TESTS PASSED")
	quit()
