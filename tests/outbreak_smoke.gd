extends SceneTree
const Net=preload("res://network.gd")
const World=preload("res://outbreak_network.gd")
const Rail=preload("res://rail_service.gd")
const Campaign=preload("res://campaign.gd")

func _initialize(): call_deferred("run")

func check(condition:bool,message:String)->bool:
	if not condition:
		push_error("FAIL: "+message)
		quit(1)
		return false
	print("PASS: "+message)
	return true

func health(game:Node,n:Node3D,infected:bool,immune:bool):
	n.set_meta("infected",infected)
	n.set_meta("immune",immune)
	n.set_meta("heading",0.0)
	n.set_meta("attract_after",0.0)
	n.get_node("FuzzGlow").visible=infected
	game.art.set_infected(n,infected)

func total_people(game:Node)->int:
	var count:int=game.people.size()
	for id in range(Net.CITIES.size()):
		count+=game.rail.pending_count(id)
		if id==game.city: continue
		if game.city_states.has(id): count+=game.city_states[id]["people"].size()
		elif game.outbreak.state["remote"].has(id): count+=game.outbreak.state["remote"][id].size()
		else: count+=int(Net.CITIES[id]["people"])
	return count

func hop(game:Node,dest:int)->bool:
	if not game.request_travel(dest): return false
	for i in range(400):
		if game.travel_phase!=-1: break
		game._process(.1)
	if game.travel_phase!=0: return false
	game._process(4.0)
	game._process(10.0)
	game._process(2.0)
	return not game.traveling and game.city==dest

func run():
	seed(1818)
	var game=load("res://main.tscn").instantiate()
	var path:="user://a64_outbreak_smoke_"+str(OS.get_process_id())+".save"
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	game.save_path=path
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.atmosphere.enabled=false
	game.menu.start_clicked()
	await process_frame
	if not check(game.outbreak.enabled and game.source_city()==Net.TARGET and not game.outbreak.state["endless"] and game.gems.size()==3,"Default Campaign begins with a fixed New York source and Detroit-only starter deposits"): return
	if not check(game.infection_count(16)==0 and game.infection_count(1)>0 and game.infection_count(2)>0,"New Campaign seeds a regional outbreak; western cities start healthy until rail infection reaches them"): return
	game.rail.scheduling_enabled=false
	for p in game.people:
		health(game,p,false,true)
		p.position=Vector3(-19,0,3)
	var a:Node3D=game.people[0]
	var b:Node3D=game.people[1]
	health(game,a,true,false)
	health(game,b,false,false)
	a.position=Vector3(9,0,2)
	b.position=Vector3(12,0,2)
	var old_distance:float=a.position.distance_to(b.position)
	game.agent.position=Vector3(-8,0,3)
	for i in range(12): game._process(.05)
	if not check(a.position.distance_to(b.position)<old_distance-.1,"Infected local citizens deliberately approach susceptible neighbors"): return
	b.position=a.position+Vector3(.8,0,0)
	# Force repeated contact ticks at a fixed physical position.
	for i in range(100):
		if b.get_meta("infected"): break
		game.sim_timer=1.0
		game._process(.0)
	if not check(b.get_meta("infected"),"Actual local contact spreads infection to healthy susceptible citizen"): return
	for p in game.people: health(game,p,false,true)
	if not check(game.is_city_secured(0),"A fully cured Detroit begins secured"): return
	var origin:Array=game.outbreak.rows(1)
	for row in origin:
		row["infected"]=false
		row["immune"]=true
	origin[0]["infected"]=true
	origin[0]["immune"]=false
	var appearance:int=origin[0]["appearance"]
	var total:int=total_people(game)
	if not check(game.outbreak.send_passenger(1,0,true) and game.rail.pending_infected(0)==1 and game.infection_count(1)==0 and not game.is_city_secured(0),"Real infected Chicago passenger departs, reopens Detroit outbreak before unloading"): return
	game.outbreak.receive(0)
	if not check(game.rail.pending_infected(0)==1 and total_people(game)==total,"Background simulation never spawns or steals a visible station arrival"): return
	game.rail.scheduling_enabled=true
	game.rail.arrival_ready()
	var matches:=0
	var rider:Node3D
	for p in game.people:
		if p.get_meta("appearance")==appearance and p.get_meta("commuter",false):
			matches+=1
			rider=p
	if not check(matches==1 and rider.get_meta("infected") and game.rail.pending_infected(0)==0 and game.local_infected()==1,"Same passenger appears through the local train doorway, once and infected"): return
	# Independent remote-to-remote transfer with exact population accounting.
	var before:int=total_people(game)
	var remote_origin:Array=game.outbreak.rows(3)
	var remote_dest:Array=game.outbreak.rows(4)
	for row in remote_origin: row["infected"]=false; row["immune"]=true
	for row in remote_dest: row["infected"]=false; row["immune"]=false
	remote_origin[0]["infected"]=true
	remote_origin[0]["immune"]=false
	appearance=remote_origin[0]["appearance"]
	if not check(game.outbreak.send_passenger(3,4,true) and game.rail.pending_infected(4)==1 and game.infection_count(4)==1 and game.infection_count(3)==0,"Unloaded Cleveland sends its actual infected passenger to connected Pittsburgh"): return
	game.outbreak.receive(4)
	var received:=0
	for row in remote_dest:
		if row["appearance"]==appearance and row["infected"]: received+=1
	if not check(received==1 and game.rail.pending_count(4)==0 and total_people(game)==before,"Remote arrival consumes only the manifest, preserving resident identity and total population"): return
	var protected:Dictionary=remote_dest[1]
	protected["immune"]=true
	for i in range(80):
		game.outbreak.spread_at(4)
		if game.outbreak.count_infected(remote_dest)>2: break
	if not check(game.outbreak.count_infected(remote_dest)>2 and not protected["infected"],"Background contact spread is real and never infects cured immune citizens"): return
	# Stations must not become marked visited simply because their data ticks.
	if not check(not game.is_city_visited(4) and not game.city_states.has(4),"Background populations preserve the distinction between unvisited and visited cities"): return
	var ticks:int=game.outbreak.state["ticks"]
	game.outbreak.state["clock"]=0.0
	game.outbreak.tick(World.STEP-1.0)
	if not check(game.outbreak.state["ticks"]==ticks,"Background timer batches simulation at bounded intervals"): return
	before=total_people(game)
	game.outbreak.tick(1.1)
	if not check(game.outbreak.state["ticks"]==ticks+1 and total_people(game)==before,"Every active network tick conserves passenger population including riders in transit"): return
	var snapshot:Dictionary=game.outbreak.snapshot()
	game.menu.show_pause()
	game._process(World.STEP)
	game.menu.close_menu()
	game.route_map.open_map()
	game._process(World.STEP)
	game.route_map.hide()
	game.ops_ui.open_journal()
	game._process(World.STEP)
	game.ops_ui.close_journal()
	if not check(game.outbreak.snapshot()==snapshot,"Pause menu, rail map and journal freeze background outbreaks"): return
	# The manifest and all remote infection states save without materializing
	# additional 3D scene nodes.
	if not check(game.save_campaign(true) and Campaign.valid_state(game.saved_campaign()) and World.valid_data(snapshot),"Campaign validates serialized remote populations and the manifest"): return
	game.rail.scheduling_enabled=false
	game.outbreak.enabled=false
	if not check(game.continue_campaign() and game.outbreak.snapshot()==snapshot,"Continue preserves exact remote health, transfer history and simulation clock"): return
	await process_frame
	var malformed:Dictionary=game.saved_campaign().duplicate(true)
	malformed["outbreak"]["remote"][game.city]=[]
	if not check(not Campaign.valid_state(malformed),"Validator rejects duplicate visible and remote city populations"): return
	malformed=game.saved_campaign().duplicate(true)
	malformed["outbreak"]["clock"]=World.STEP
	if not check(not Campaign.valid_state(malformed),"Validator rejects out-of-range background clocks"): return
	# Arrive at a genuinely new station with no scattered deposits.
	var stock:int=game.stock
	var sick:int=game.infection_count(4)
	if not check(hop(game,4) and game.gems.is_empty() and game.stock==stock and game.local_infected()==sick,"First Pittsburgh arrival has no free crystals and loads simulated infection state"): return
	await process_frame
	game.agent.position=Vector3(-5,0,4)
	game.stock=10
	game.plant_crystal()
	var planted_born:float=game.gems[0].get_meta("born")
	if not check(hop(game,5) and game.gems.is_empty(),"Next new station also starts crystal-free"): return
	await process_frame
	if not check(hop(game,4) and game.gems.size()==1 and game.gems[0].get_meta("planted") and game.gems[0].get_meta("born")==planted_born,"Player-grown clusters alone persist on revisits"): return
	await process_frame
	# Actual ticket desk motion and luggage on a real commuter.
	var commuter:Node3D=game.people[0]
	commuter.position=Vector3(-4.8,0,-8)
	commuter.set_meta("commuter",true)
	commuter.set_meta("outfit",1)
	game.art.attach_luggage(commuter)
	if not check(commuter.has_node("Body/ArmR/Elbow/RailLuggage") and game.rail.send_to_ticket_desk(commuter),"Commuter visibly carries luggage and gets a real hall ticket-desk route"): return
	game.rail.settle_motions(true)
	if not check(game.rail.motions.has(commuter),"Ticket-desk queues are independent of a departing local train"): return
	for i in range(250):
		if not game.rail.motions.has(commuter): break
		game.rail.step_special(commuter,.10)
	if not check(commuter.get_meta("ticketed",false) and game.rail.tickets_processed==1 and game.layout.in_hall(commuter.position),"Passenger reaches ticket desk, waits, and completes purchase"): return
	# Major-city service can serve one extra actual passenger.
	if not check(hop(game,1) and game.gems.is_empty(),"Chicago first visit remains crystal-free"): return
	await process_frame
	game.rail.scheduling_enabled=true
	game.rail.state["services"]=0
	game.rail.open_service()
	if not check(game.rail.arrival_count==4,"Major station can unload four actual travelers per service"): return
	# Older saves still use Campaign mode and preserve already-existing loot.
	if not check(game.save_campaign(true),"Save after arrival in a larger station"): return
	var legacy:Dictionary=game.saved_campaign()
	legacy.erase("outbreak")
	if not check(Campaign.valid_state(legacy) and Campaign.write(path,legacy) and game.continue_campaign() and not game.outbreak.state["endless"] and game.source_city()==Net.TARGET,"Alpha 1.7.1 save without background data continues as Campaign"): return
	# Endless is chosen through the real title menu, not a debug setting.
	game.menu.show_title()
	game.menu.mission_type_button.pressed.emit()
	if not check(game.menu.selected_endless and game.menu.mission_type_button.text.contains("ENDLESS"),"Title screen offers selectable Endless mode"): return
	game.menu.start_clicked()
	game.menu.start_clicked()
	game.rail.scheduling_enabled=false
	game.outbreak.enabled=false
	var source:int=game.source_city()
	if not check(game.outbreak.state["endless"] and source>0 and game.outbreak.state["defeated"]==0,"New Endless campaign chooses an initial source outside Detroit"): return
	if not check(hop(game,source) and is_instance_valid(game.fuzzbomb),"Endless source is rendered at the actual selected city"): return
	await process_frame
	game.agent.position=game.fuzzbomb.position+Vector3(1.1,0,0)
	game.stock=200
	var price:int=game.bomb_cost()
	game.disable_fuzzbomb()
	var next:int=game.source_city()
	if not check(next!=source and game.outbreak.state["defeated"]==1 and not game.bomb_disabled and game.stock==200-price+floori(float(price)*.5) and game.bomb_cost()==price+2 and game.infection_count(next)>0,"Defeating Endless source rewards crystals, raises next cost, and creates a different outbreak"): return
	var resident:Node3D=game.people[0]
	health(game,resident,false,false)
	resident.position=game.fuzzbomb.position
	game.update_fuzzbomb(30.0)
	if not check(not resident.get_meta("infected") and game.fuzzbomb.get_node("BombLabel").text=="DEACTIVATED","Previously neutralized visual source cannot generate pulses after relocation"): return
	if not check(Campaign.valid_state(game.saved_campaign()) and game.continue_campaign() and game.source_city()==next and game.outbreak.state["defeated"]==1 and not is_instance_valid(game.fuzzbomb),"Endless auto-save resumes the correct wave without resurrecting old source"): return
	await process_frame
	if not check(hop(game,next) and is_instance_valid(game.fuzzbomb),"Next FuzzBomb appears in new city on arrival"): return
	game.agent.position=game.fuzzbomb.position+Vector3(1.1,0,0)
	game.disable_fuzzbomb()
	if not check(game.outbreak.state["defeated"]==2 and game.source_city()!=next and not game.game_won,"Second Endless defeat continues the run instead of ending Campaign"): return
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("ALL OUTBREAK NETWORK TESTS PASSED")
	quit(0)
