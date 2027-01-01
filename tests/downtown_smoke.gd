extends SceneTree
const Layout=preload("res://station_layout.gd")
const Campaign=preload("res://campaign.gd")
const Atmosphere=preload("res://atmosphere.gd")
func _initialize(): call_deferred("run")
func check(ok:bool,message:String)->bool:
	if not ok:
		push_error("FAIL: "+message)
		quit(1)
		return false
	print("PASS: "+message)
	return true
func walk(game:Node,target:Vector3,plant:bool=false)->bool:
	if not game.request_click_route(target,plant): return false
	for j in range(350):
		game._process(.1)
		if game.click_path.is_empty(): return game.agent.position.distance_to(target)<.1
	return false
func run():
	seed(1919)
	var game=load("res://main.tscn").instantiate()
	var path:="user://a64_downtown_test_"+str(OS.get_process_id())+".save"
	game.save_path=path
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.outbreak.enabled=false
	game.rail.scheduling_enabled=false
	game.atmosphere.enabled=false
	game.menu.choose_mode(1)
	game.menu.start_clicked()
	await process_frame
	var hotel:=Vector3(45.75,0,-9.55)
	var cafe:=Vector3(57,0,-7.25)
	var park:=Vector3(44,0,3)
	if not check(game.downtown.buildings.size()==2 and game.downtown.staff.size()==2 and game.people.size()==12,"New hotel, cafe and two decorative staff preserve starting resident count"): return
	if not check(game.layout.walkable(Vector3(38.25,0,4.5)) and not game.layout.walkable(Vector3(38.25,0,0)),"The market-to-downtown gate matches real fence openings"): return
	if not check(not game.layout.walkable(Vector3(42,0,-8)) and not game.layout.walkable(Vector3(53,0,3)) and not game.layout.walkable(Vector3(45.75,0,-10.5)),"Building walls, park fountain and counter block movement"): return
	for target in [hotel,cafe,park]:
		if not check(not game.layout.route(Vector3(-9,0,5),target).is_empty() and not game.layout.route(target,Vector3(-7,0,6.5)).is_empty(),"Continuous round-trip route reaches "+str(target)): return
	for n in game.people:
		n.position=Vector3(-19,0,4)
		n.set_meta("attract_after",10000.0)
	if not check(walk(game,hotel) and game.layout.downtown_building_at(game.agent.position)==0,"Actual left-click movement reaches hotel from starting station"): return
	if not check(not game.downtown.buildings[0].get_node("RoofAndHighWalls").visible and game.camera.is_position_in_frustum(game.agent.position),"Hotel roof cuts away with camera following agent"): return
	var stock:int=game.stock
	if not check(game.downtown.interact() and game.saved_campaign()["position"].distance_to(hotel)<.1,"Hotel G interaction saves downtown position"): return
	if not check(walk(game,cafe) and game.downtown.interact() and game.stock==stock,"Cafe G interaction reports local infection without giving free crystals"): return
	if not check(walk(game,park,true) and game.stock==stock-1 and game.layout.in_downtown(game.agent.position),"Park right-click plants using normal crystal stock"): return
	var gem:Node3D=game.gems[-1]
	if not check(gem.get_node("CrystalBody/Seed").visible and gem.get_meta("stage")==0,"Freshly planted crystal has seed stage"): return
	gem.set_meta("born",game.elapsed-4.0)
	game.update_crystal_visual(gem,0)
	if not check(gem.get_meta("stage")==1 and gem.get_node("CrystalBody/Sprouts").visible and not gem.get_node("CrystalBody/FullSpikes").visible,"Growing crystal has three visible sprouts"): return
	gem.set_meta("born",game.elapsed-12.0)
	game.update_crystal_visual(gem,0)
	if not check(gem.get_meta("stage")==2 and gem.get_node("CrystalBody/FullSpikes").visible and gem.get_node("CrystalBody/MatureOrbit").visible,"Mature crystal has full spikes and orbit"): return
	if not check(game.save_campaign(true) and game.continue_campaign() and game.agent.position.distance_to(park)<.1 and game.gems[-1].get_meta("stage")==2,"Save restores expanded position and visual crystal growth stage"): return
	game.atmosphere.enabled=true
	game.atmosphere.state["phase"]=.75
	game.apply_city_lighting()
	if not check(game.weather_sun.light_energy<.3,"Automatic night lighting reduces sun energy"): return
	game.atmosphere.cycle()
	if not check(is_equal_approx(game.weather_sun.light_energy,1.3),"Y day lock restores daylight"): return
	game.atmosphere.cycle()
	if not check(game.atmosphere.state["mode"]==2 and game.weather_sun.light_energy<.3,"Y night lock restores night"): return
	game.atmosphere.cycle()
	game.atmosphere.state["weather_left"]=.1
	game.atmosphere.tick(.2)
	if not check(game.storm and game.rain.emitting and game.audio.weather,"Automatic weather starts rain, particles and ambient audio"): return
	game.toggle_weather()
	if not check(not game.storm and game.atmosphere.state["weather_left"]==90.0,"Manual R gives weather a 90 second override"): return
	var state:Dictionary=game.atmosphere.snapshot()
	if not check(game.save_campaign(true) and game.continue_campaign() and game.atmosphere.snapshot()==state,"Day/night and weather cycle survive Save/Continue"): return
	var old:Dictionary=game.saved_campaign()
	old.erase("atmosphere")
	old["outbreak"].erase("slot")
	if not check(Campaign.valid_state(old) and Campaign.write(path,old) and game.continue_campaign() and game.atmosphere.snapshot()==Atmosphere.defaults(),"Earlier campaign without new optional state remains compatible"): return
	for pos in Layout.SOURCE_POINTS:
		if not check(game.layout.walkable(pos) and not game.layout.route(park,pos).is_empty(),"Source location reachable "+str(pos)): return
	game.start_campaign(1,true)
	var slot:int=game.outbreak.state["slot"]
	var source:int=game.source_city()
	if not check(game.save_campaign(true) and game.continue_campaign() and game.outbreak.state["slot"]==slot and game.source_city()==source,"Endless source location persists on save"): return
	game.city=source
	game.spawn_fuzzbomb()
	if not check(game.fuzzbomb.position==Layout.SOURCE_POINTS[slot] and game.fuzzbomb.has_node("CoreRotor") and game.fuzzbomb.has_node("PulseRing"),"New source chassis and pulse ring build at randomized location"): return
	game.bomb_timer=0.0
	game.update_fuzzbomb(.2)
	if not check(game.fuzzbomb.get_node("PulseRing").visible,"A visible energy wave expands from the source"): return
	game.agent.position=game.fuzzbomb.position
	game.stock=100
	# Test the wave generator independently (normal travel covered in outbreak suite).
	var next:int=game.outbreak.next_wave()
	if not check(next!=source and game.outbreak.state["slot"]!=slot,"Next Endless wave chooses a different city and local slot"): return
	if not check(game.audio.voices.has("chime") and game.audio.voices.has("pulse"),"New station chime and pulse cues are generated"): return
	game.queue_free()
	await process_frame
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	quit(0)
