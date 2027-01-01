extends SceneTree
const Net=preload("res://network.gd")
const Campaign=preload("res://campaign.gd")
const Containment=preload("res://containment.gd")
const GraphicsSettings=preload("res://graphics_settings.gd")
const Rail=preload("res://rail_service.gd")
func _initialize(): call_deferred("run")
func check(ok:bool,message:String)->bool:
	if not ok:
		push_error("FAIL: "+message)
		quit(1)
		return false
	print("PASS: "+message)
	return true
func key(game:Node,code:int):
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=true
	game._unhandled_input(e)
func run():
	seed(2020)
	var game=load("res://main.tscn").instantiate()
	var path:="user://a64_lockdown_"+str(OS.get_process_id())+".save"
	game.save_path=path
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.outbreak.enabled=false
	game.atmosphere.enabled=false
	if not check(game.menu.slot_picker.item_count==3 and game.save_path==path,"Three title-screen slots; slot 1 preserves the legacy save path"): return
	game.menu.start_clicked()
	game.stock=37
	game.menu.show_pause()
	game.menu.title_clicked()
	game.menu.change_slot(1)
	if not check(game.save_slot==1 and game.saved_campaign().is_empty() and game.menu.continue_button.disabled,"Empty slot cannot continue and doesn't overwrite slot 1"): return
	game.menu.toggle_mission_type()
	game.menu.start_clicked()
	game.stock=21
	game.menu.show_pause()
	game.menu.title_clicked()
	if not check(Campaign.read(path)["stock"]==37 and Campaign.read(path+".slot2")["stock"]==21 and Campaign.read(path+".slot2")["outbreak"]["endless"],"Campaign and Endless independently save to separate slots"): return
	game.menu.change_slot(0)
	game.menu.continue_clicked()
	if not check(game.session_active and game.stock==37 and not game.outbreak.state["endless"],"Continue restores correct selected Campaign slot"): return
	if not check(not game.select_save_slot(2),"Active play cannot silently change save destination"): return
	# Low mode and graphics preferences are independent of campaign data.
	game.graphics.preset=0
	game.graphics.apply()
	if not check(not game.weather_sun.shadow_enabled and game.rain.amount==450 and not game.cityscape_root.get_node("Traffic").visible,"Low preset actually disables shadows, reduces rain particles and hides decorative traffic"): return
	game.graphics.cycle_preset()
	game.graphics.cycle_resolution()
	var settings:=GraphicsSettings.new(game)
	settings.path=game.graphics.path
	settings.load_settings()
	if not check(settings.preset==1 and settings.resolution==2 and game.weather_sun.shadow_enabled and game.rain.amount==1800,"Graphics and resolution choices persist and Balanced restores effects"): return
	# Clinic console is a genuine walkable location; G purchases a temporary screen.
	if not check(game.layout.walkable(Containment.CONSOLE) and game.layout.walkable(Containment.LOCKER),"Clinic console and hotel locker are reachable"): return
	game.agent.position=Containment.CONSOLE
	var stock:int=game.stock
	key(game,KEY_G)
	if not check(game.containment.active(0) and game.containment.left(0)==75 and game.stock==stock-3,"G at clinic activates fictional screening for three crystals"): return
	key(game,KEY_G)
	if not check(game.stock==stock-3 and game.containment.left(0)==75,"Re-interacting with active screen never double charges"): return
	game.menu.show_pause()
	game._process(5.0)
	if not check(game.containment.left(0)==75,"Pause freezes screening timer"): return
	game.menu.close_menu()
	game.containment.tick(5.0)
	if not check(game.containment.left(0)==70,"Active gameplay time reduces screening duration"): return
	game.rail.open_service()
	var sick:Node3D=game.people[0]
	sick.position=Vector3(-7,0,6.5)
	var dest:int=game.rail.destination
	var before:int=game.rail.pending_count(dest)
	if not check(not game.rail.start_boarding(sick,true) and not game.rail.transfer(sick) and game.people.has(sick) and game.rail.pending_count(dest)==before,"Screening stops both attempted and in-progress infected departures without deleting citizens"): return
	var healthy:Node3D=null
	for person in game.people:
		if not person.get_meta("infected"):
			healthy=person
			break
	if not check(healthy!=null and game.rail.transfer(healthy) and game.rail.pending_count(dest)==before+1,"Healthy passengers still transfer during screening"): return
	var origin:=1
	var remote_dest:=17
	var rows:Array=game.outbreak.rows(origin)
	for row in rows:
		row["infected"]=true
		row["immune"]=false
	game.containment.state["screens"][origin]=50.0
	if not check(not game.outbreak.send_passenger(origin,remote_dest,true),"Remote screening prevents infected-only transfers"): return
	rows[0]["infected"]=false
	if not check(game.outbreak.send_passenger(origin,remote_dest,true) and not game.rail.state["pending"][remote_dest][-1]["infected"],"Remote screening allows healthy rail service"): return
	# Hotel storage cannot create stock or be accessed from another location.
	game.agent.position=Containment.LOCKER
	var bank_stock:int=game.stock
	key(game,KEY_X)
	if not check(game.containment.banked(0)==5 and game.stock==bank_stock-5,"X deposits five existing crystals in a city-specific locker"): return
	game.agent.position=Vector3(-9,0,5)
	key(game,KEY_Z)
	if not check(game.containment.banked(0)==5 and game.stock==bank_stock-5,"Locker cannot be withdrawn remotely"): return
	game.agent.position=Containment.LOCKER
	if not check(game.save_campaign(true) and game.continue_campaign() and game.containment.banked(0)==5 and game.containment.left(0)==70,"Screening timer, interceptions and locker balance restore with the saved mission"): return
	key(game,KEY_Z)
	if not check(game.containment.banked(0)==0 and game.stock==bank_stock,"Z withdraws the exact stored crystals"): return
	# Test ordinary growth and the nearest-cluster preview.
	game.agent.position=Vector3(44,0,4.2)
	game.crystal(Vector3(45.5,0,4.2),true)
	var gem:Node3D=game.gems[-1]
	gem.set_meta("born",game.elapsed-12.0)
	game.containment.update_preview()
	if not check(game.containment.preview.visible and game.containment.preview.text=="3 CRYSTALS · MATURE","Only nearby planted clusters display ordinary harvest yield and maturity"): return
	game.agent.position=Vector3(-9,0,5)
	game.containment.update_preview()
	if not check(not game.containment.preview.visible,"Harvest preview hides outside local range"): return
	for i in range(6): game.containment.tick(14)
	if not check(not game.containment.active(0) and not game.containment.active(1),"All screens expire without consuming extra crystals"): return
	# Actual platform waiting motion can be interrupted by a crystal lure.
	var commuter:Node3D=game.people[-1]
	commuter.position=Vector3(-13,0,6.5)
	if not check(game.rail.wait_on_platform(commuter) and game.rail.motions[commuter]["kind"]=="wait","Passengers can route to a real platform waiting spot"): return
	for i in range(5): game.rail.step_special(commuter,.1)
	if not check(game.rail.motions.has(commuter) and game.rail.motions[commuter]["wait"]<4.0,"Passenger pauses briefly at the waiting spot"): return
	game.rail.cancel_for_lure(commuter)
	if not check(not game.rail.motions.has(commuter),"Crystal lure can interrupt waiting passengers"): return
	# Express remains the convenient all-city selection. Local obeys timetable.
	game.local_service=false
	game.route_map.choose(16)
	if not check(game.route_map.destinations().size()==29 and game.travel_reason(16).is_empty(),"Express remains available to all 29 other cities"): return
	game.route_map.toggle_service()
	if not check(game.local_service and game.route_map.destinations()==Net.neighbors(game.city) and Net.connected(game.city,game.route_map.selected),"Local switch shows neighboring routes and chooses a valid adjacent stop"): return
	game.rail.phase=Rail.WAIT
	if not check(not game.travel_reason(game.route_map.selected).is_empty() and game.travel_reason(16).contains("adjacent"),"Local route requires open doors and rejects nonadjacent stops"): return
	game.rail.open_service()
	dest=game.rail.destination
	game.route_map.choose(dest)
	if not check(game.travel_reason(dest).is_empty() and game.request_travel(dest),"Matching scheduled local service can be boarded"): return
	for i in range(400):
		if game.travel_phase!=-1: break
		game._process(.1)
	game._process(4.0)
	game._process(10.0)
	game._process(2.0)
	if not check(not game.traveling and game.city==dest and game.saved_campaign()["local_service"],"Local service arrives and autosaves selected service mode"): return
	var older:Dictionary=game.saved_campaign()
	older.erase("containment")
	older.erase("local_service")
	if not check(Campaign.valid_state(older) and Campaign.write(path,older) and game.continue_campaign() and not game.local_service and game.containment.snapshot()==Containment.defaults(),"Legacy saves with no lockdown fields remain fully compatible"): return
	game.menu.show_pause()
	game.menu.title_clicked()
	game.menu.change_slot(1)
	game.menu.continue_clicked()
	var normal_interval:float=game.pulse_interval()
	var normal_radius:float=game.pulse_radius()
	game.outbreak.state["defeated"]=12
	if not check(game.pulse_interval()<normal_interval and game.pulse_radius()>normal_radius and game.pulse_radius()<=8,"Later Endless waves pulse faster with a wider bounded radius"): return
	var invalid:Dictionary=Containment.defaults()
	invalid["screens"][0]=10000
	if not check(not Containment.valid_data(invalid),"Invalid screening duration cannot load into a saved campaign"): return
	game.queue_free()
	await process_frame
	for base in [path,path+".slot2",path+".slot3"]:
		for suffix in ["",".bak",".tmp",".graphics"]:
			if FileAccess.file_exists(base+suffix): DirAccess.remove_absolute(base+suffix)
	quit(0)
