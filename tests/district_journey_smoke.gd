extends SceneTree
const District=preload("res://district.gd")
const Campaign=preload("res://campaign.gd")
const Net=preload("res://network.gd")
func _initialize(): call_deferred("run")
func check(ok:bool,label:String)->bool:
	if not ok:
		push_error("FAIL: "+label)
		quit(1)
		return false
	print("PASS: "+label)
	return true
func key(game:Node,k:Key):
	var event:=InputEventKey.new()
	event.keycode=k
	event.physical_keycode=k
	event.pressed=true
	game._unhandled_input(event)
func route_clear(game:Node,start:Vector3,finish:Vector3)->bool:
	var route:Array=game.layout.route(start,finish)
	if route.is_empty() or route[-1]!=finish: return false
	for p in route:
		if not game.layout.line_clear(start,p): return false
		start=p
	return true
func walk(game:Node,target:Vector3,plant:bool=false)->bool:
	if not game.request_click_route(target,plant): return false
	for i in range(450):
		if game.click_path.is_empty(): return game.agent.position.distance_to(target)<.1
		game._process(.10)
	return false
func board(game:Node,destination:int)->bool:
	game.menu.hide()
	if not game.request_travel(destination): return false
	for i in range(400):
		if game.travel_phase!=-1: break
		game._process(.10)
	return game.travel_phase==0
func run():
	seed(160)
	var game=load("res://main.tscn").instantiate()
	var path:="user://a64_district_test_"+str(OS.get_process_id())+".save"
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
	var shop:=District.SUPPLY_POINTS[0] as Vector3
	var clinic:=District.SUPPLY_POINTS[1] as Vector3
	var gate:=Vector3(21.25,0,4)
	if not check(game.district.shops.size()==2 and game.district.pickups.size()==2,"Two actual walk-in shops with supply objects built in Detroit"): return
	if not check(game.layout.walkable(gate) and game.layout.in_district(gate) and not game.layout.walkable(Vector3(21.25,0,0)),"Station boundary has a specific east exit, not an invisible open wall"): return
	if not check(route_clear(game,Vector3(-9.701138,0,-12.12146),Vector3(-7,0,6.5)),"Fine pathfinding grid resolves narrow strip behind the original ticket desk"): return
	if not check(route_clear(game,game.agent.position,shop) and route_clear(game,shop,clinic),"AStar connects station, supply shop and clinic through real doorways"): return
	if not check(not game.layout.line_clear(Vector3(28,0,-10.5),Vector3(31,0,-10.5)) and not game.layout.line_clear(Vector3(33,0,-4.9),Vector3(33,0,-6.2)) and not game.layout.walkable(Vector3(35,0,-8.5)),"Shop walls and counters block movement"): return
	if not check(game.layout.line_clear(Vector3(28,0,-8.5),shop) and game.layout.line_clear(Vector3(28,0,1),clinic),"Open doorways allow unobstructed entry"): return
	if not check(not game.layout.walkable(Vector3(38,0,0)) and not game.layout.walkable(Vector3(30,0,-18.9)),"Outside scenery remains outside walkable limits"): return
	var count:=0
	for citizen in game.people:
		if game.layout.in_district(citizen.position): count+=1
	if not check(count==2 and game.people.size()==12,"Two existing residents start in district without changing campaign population"): return
	var stock:int=game.stock
	key(game,KEY_G)
	if not check(game.stock==stock and game.district.mask(0)==0,"Distant interaction cannot claim shop supplies"): return
	# Prevent random population activity from consuming planted test lures.
	for person in game.people:
		person.set_meta("immune",true)
		person.set_meta("infected",false)
		person.set_meta("bait_id",0)
		person.position=Vector3(-19,0,3)
	stock=game.stock
	if not check(walk(game,shop) and game.layout.shop_at(game.agent.position)==0,"Actual point-and-click walks from station into shop"): return
	if not check(not game.district.shops[0].get_node("RoofAndHighWalls").visible and game.camera.is_position_in_frustum(game.agent.position),"Shop cuts away and camera follows the agent into district"): return
	stock=game.stock
	key(game,KEY_G)
	if not check(game.stock==stock+4 and game.district.mask(0)==1,"Supply shop grants four crystals via G"): return
	key(game,KEY_G)
	if not check(game.stock==stock+4 and game.district.pickups.size()==1,"Shop supply cannot be claimed twice"): return
	if not check(walk(game,clinic) and not game.district.shops[1].get_node("RoofAndHighWalls").visible,"Walk into clinic through real doorway with independent cutaway"): return
	key(game,KEY_G)
	if not check(game.district.state["medkits"]==1 and game.district.mask(0)==3,"Clinic grants one equipment kit and marks both shops visited"): return
	var infected:Node3D=game.people[0]
	infected.position=clinic
	infected.set_meta("infected",true)
	infected.set_meta("immune",false)
	game.art.set_infected(infected,true)
	var old_stock:int=game.stock
	key(game,KEY_K)
	if not check(game.district.state["medkits"]==0 and infected.get_meta("immune") and not infected.get_meta("infected") and game.stock==old_stock,"K uses clinic kit as a normal free cure"): return
	var planting:=Vector3(31.0,0,.9)
	if not check(walk(game,planting,true) and game.stock==old_stock-1 and game.gems[-1].position.distance_to(planting)<.08,"Right click routes and plants inside a walkable clinic"): return
	if not check(game.save_campaign(true) and game.continue_campaign() and game.layout.shop_at(game.agent.position)==1 and game.district.mask(0)==3 and game.district.pickups.is_empty(),"Save and Continue restore shop position, claims, planted lure and kit inventory"): return
	if not check(game.saved_campaign()["district"]==game.district.snapshot(),"District state is serialized and verified"): return
	var invalid:=District.defaults()
	invalid["medkits"]=1
	if not check(not District.valid_data(invalid),"Reject unearned clinic kit in saved data"): return
	invalid=District.defaults()
	invalid["claims"][99]=3
	if not check(not District.valid_data(invalid),"Reject invalid city in shop data"): return
	var audio:Node=game.audio
	if not check(audio.players.has("journey") and not audio.players["journey"].stream.loop and absf(audio.players["journey"].stream.get_length()-10.0)<.1,"Original 10-second non-looping Ogg jingle loads without editor imports"): return
	var position_before:Vector3=game.agent.position
	var elapsed:float=game.elapsed
	stock=game.stock
	if not check(board(game,16),"T-style automatic boarding from inside clinic routes back to train"): return
	if not check(game.agent.position.distance_to(position_before)>10 and not game.agent.visible,"Agent travels from district and boards the actual railcar"): return
	game._process(4.0)
	if not check(game.travel_phase==2 and game.journey.visible and game.journey.route.front()==0 and game.journey.route.back()==16 and game.city==0,"Departure starts separate 3D montage with full selected route; city has not changed"): return
	if not check(game.journey.world.position.x==180 and game.camera.is_position_in_frustum(game.journey.world.position) and game.journey.train.get_child_count()==4,"Dedicated 3D train stage is in camera view with locomotive and three carriages"): return
	if not check(audio.journey_active and not game.hud_panel.visible and not game.save_campaign(true),"Montage engages jingle, hides station HUD and blocks saving"): return
	var old_x:float=game.journey.landscape[0].position.x
	game._process(3.0)
	if not check(is_equal_approx(game.journey.fraction,.3) and not is_equal_approx(old_x,game.journey.landscape[0].position.x) and audio.journey_time==3.0 and game.elapsed==elapsed,"Montage advances scenery, audio timeline and route progress while outbreak pauses"): return
	key(game,KEY_M)
	if not check(audio.muted and audio.journey_active,"M mutes audio without cancelling travel"): return
	key(game,KEY_M)
	if not check(not audio.muted and audio.journey_active,"M restores sound at current journey time"): return
	key(game,KEY_ESCAPE)
	if not check(game.menu.visible and audio.journey_paused,"Pause stops journey audio timeline"): return
	game._process(2.0)
	if not check(is_equal_approx(game.journey.fraction,.3) and audio.journey_time==3.0,"Pause freezes travel progress"): return
	game.menu.close_menu()
	if not check(not audio.journey_paused and not game.hud_panel.visible,"Resume continues montage without flashing station HUD"): return
	key(game,KEY_SPACE)
	if not check(game.travel_phase==1 and game.city==16 and not game.journey.visible and not audio.journey_active and game.journey.world==null and not game.agent.visible,"Space skips montage once and begins normal arrival at actual destination"): return
	key(game,KEY_SPACE)
	game._process(2.0)
	if not check(not game.traveling and game.city==16 and game.agent.visible and game.hud_panel.visible and game.stock==stock,"Arrival restores gameplay and inventory; repeat Space does not double transition"): return
	if not check(game.saved_campaign()["city"]==16 and game.district.pickups.size()==2 and game.district.mask(16)==0,"Arrival autosaves and destination shops have independent supplies"): return
	if not check(board(game,0),"Return journey boards normally"): return
	game._process(4.0)
	game._process(9.9)
	if not check(game.travel_phase==2 and audio.players["journey"].volume_db<-20 and game.journey.fraction>.98,"Journey jingle fades toward its ten-second ending"): return
	game._process(.11)
	if not check(game.travel_phase==1 and not audio.journey_active and game.city==0,"Non-skipped montage finishes naturally at correct destination"): return
	game._process(2.0)
	if not check(not game.traveling and game.district.mask(0)==3 and game.district.pickups.is_empty(),"Revisiting Detroit does not respawn claimed supplies"): return
	var old_data:Dictionary=game.saved_campaign()
	old_data.erase("district")
	if not check(Campaign.valid_state(old_data) and Campaign.write(path,old_data) and game.continue_campaign() and game.district.snapshot()==District.defaults(),"Alpha 1.5 campaign loads with fresh district supplies and existing saved progress"): return
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("ALL DISTRICT AND JOURNEY TESTS PASSED")
	quit(0)
