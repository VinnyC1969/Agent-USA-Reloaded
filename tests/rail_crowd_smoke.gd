extends SceneTree
const Rail=preload("res://rail_service.gd")
const Net=preload("res://network.gd")
const Campaign=preload("res://campaign.gd")
func _initialize(): call_deferred("run")
func check(ok:bool,label:String)->bool:
	if not ok:
		push_error("FAIL: "+label)
		quit(1)
		return false
	print("PASS: "+label)
	return true
func key(game:Node,k:Key):
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=true
	game._unhandled_input(e)
func physical(k:Key,pressed:bool):
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=pressed
	Input.parse_input_event(e)
func set_health(game:Node,p:Node3D,infected:bool,immune:bool):
	p.set_meta("infected",infected)
	p.set_meta("immune",immune)
	p.set_meta("attract_after",0.0)
	p.set_meta("bait_id",0)
	p.set_meta("bait_path",[])
	p.set_meta("heading",0.0)
	p.get_node("FuzzGlow").visible=infected
	game.art.set_infected(p,infected)
func mature_lure(game:Node,at:Vector3)->Node3D:
	game.crystal(at,true)
	var g:Node3D=game.gems[-1]
	g.set_meta("born",game.elapsed-2.0)
	return g
func finish_boarding(game:Node,destination:int)->bool:
	if not game.request_travel(destination): return false
	for i in range(400):
		if game.travel_phase!=-1: break
		game._process(.10)
	return game.travel_phase==0
func run():
	seed(170)
	var game=load("res://main.tscn").instantiate()
	var test_path:="user://a64_rail_smoke_"+str(OS.get_process_id())+".save"
	game.save_path=test_path
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.atmosphere.enabled=false
	game.outbreak.enabled=false
	game.menu.choose_mode(1)
	game.menu.start_clicked()
	await process_frame
	if not check(game.rail.scheduling_enabled and game.rail.phase==Rail.WAIT and Rail.valid_data(game.rail.snapshot()),"Default campaign enables valid timed local railway service"): return
	for p in game.people:
		p.position=Vector3(-19,0,3)
		set_health(game,p,false,true)
	var healthy:Node3D=game.people[0]
	var infected:Node3D=game.people[1]
	var target:=Vector3(11,0,3)
	game.agent.position=Vector3(2,0,2)
	set_health(game,healthy,false,false)
	healthy.position=target+Vector3(2,0,0)
	var lure:=mature_lure(game,target)
	var stock:int=game.stock
	var cured_before:int=game.cured
	var before:float=healthy.position.distance_to(target)
	for i in range(8): game._process(.1)
	if not check(healthy.position.distance_to(target)<before and game.gems.has(lure),"Healthy susceptible citizen deliberately approaches a planted crystal"): return
	for i in range(35):
		if not game.gems.has(lure): break
		game._process(.10)
	if not check(not game.gems.has(lure) and game.rail.state["claimed"]==1 and game.cured==cured_before and game.stock==stock and not healthy.get_meta("infected"),"Healthy traveler takes exactly one cluster without being cured or charging extra inventory"): return
	healthy.position=Vector3(-19,0,3)
	set_health(game,healthy,false,true)
	set_health(game,infected,true,false)
	infected.position=target+Vector3(.25,0,0)
	lure=mature_lure(game,target)
	game._process(.016)
	if not check(not game.gems.has(lure) and infected.get_meta("immune") and game.cured==cured_before+1,"Infected passenger takes a planted cluster and becomes immune"): return
	var natural:Node3D=game.gems[0]
	healthy.position=natural.position
	set_health(game,healthy,false,false)
	game.agent.position=Vector3(11,0,3)
	game._process(.016)
	if not check(game.gems.has(natural),"Natural unplanted emergency supplies remain reserved for the player"): return
	lure=mature_lure(game,Vector3(6,0,3))
	healthy.position=Vector3(6.85,0,3)
	game.agent.position=Vector3(6.05,0,3)
	game.angle=0
	game.update_camera()
	var person_before:=healthy.position
	physical(KEY_SHIFT,true)
	physical(KEY_RIGHT,true)
	await process_frame
	game._process(.10)
	physical(KEY_RIGHT,false)
	physical(KEY_SHIFT,false)
	await process_frame
	if not check(healthy.position.x>person_before.x+.20 and float(healthy.get_meta("attract_after"))>game.elapsed+2.0 and game.gems.has(lure),"Real Shift + arrow movement pushes a healthy crystal seeker away and suspends attraction"): return
	# A stationary player cannot push through solid walls, even when holding Shift.
	healthy.position=Vector3(-13.08,0,-9.7)
	game.agent.position=Vector3(-12.25,0,-9.7)
	game.rail.push_nearby(Vector3(-11.85,0,-9.7),game.agent.position,.25)
	if not check(game.layout.walkable(healthy.position) and healthy.position.x>=-13.15,"Crowd push cannot pass a solid station wall"): return
	# Isolate the remainder from unrelated natural roaming.
	for p in game.people:
		p.position=Vector3(-19,0,3)
		set_health(game,p,false,true)
	game.agent.position=Vector3(0,0,4)
	game.rail.prepare_express()
	game.rail.tick(Rail.INITIAL_WAIT+.01)
	if not check(game.rail.phase==Rail.DEPART,"Initial timetable countdown starts a local departure"): return
	game.rail.tick(1.1)
	if not check(game.train_root.position.x>0,"Scheduled train visibly pulls away"): return
	game.rail.tick(1.4)
	if not check(game.rail.phase==Rail.GAP and game.train_root.position.x>30,"Train clears the platform between services"): return
	game.rail.tick(Rail.FIRST_GAP+.01)
	if not check(game.rail.phase==Rail.ARRIVE and game.train_root.position.x<0,"Next service approaches from the far end of the track"): return
	var old_count:int=game.people.size()
	game.rail.tick(Rail.ARRIVE_TIME+.01)
	if not check(game.rail.phase==Rail.OPEN and game.rail.arrival_count>=1 and game.people.size()==old_count+game.rail.arrival_count,"Scheduled arrival unloads a variable real passenger group"): return
	var arrival_group:Array=[]
	for p in game.people:
		if game.rail.motions.has(p):
			arrival_group.append(p)
	if not check(arrival_group.size()==game.rail.arrival_count and arrival_group[0].position.z>9,"New riders initially at actual carriage doors, not teleported into plaza"): return
	for i in range(42): game._process(.1)
	var walkable_arrivals:=true
	for p in arrival_group:
		walkable_arrivals=walkable_arrivals and game.people.has(p) and game.layout.walkable(p.position) and p.get_meta("commuter",false)
	var door:Dictionary=game.rail.doors[0]
	if not check(walkable_arrivals and absf(door["node"].position.x-float(door["open"]))<.01,"Doors slide open and disembarking riders walk around platform furniture onto legal floor"): return
	# Force the formerly infected test person, now re-infected for the test,
	# toward the train using a genuine keyboard event.
	set_health(game,infected,true,false)
	infected.position=Vector3(-7,0,5.9)
	game.agent.position=Vector3(-7,0,5.05)
	game.angle=0
	var dest:int=game.rail.destination
	var old_dest_infection:int=game.infection_count(dest)
	var origin_count:int=game.local_infected()
	var appearance:int=infected.get_meta("appearance")
	physical(KEY_SHIFT,true)
	physical(KEY_DOWN,true)
	await process_frame
	game._process(.10)
	physical(KEY_DOWN,false)
	physical(KEY_SHIFT,false)
	await process_frame
	if not check(game.rail.motions.has(infected) and game.rail.motions[infected]["kind"]=="board" and game.rail.motions[infected]["forced"],"Shift-pushing a passenger toward open doors gives them a real boarding route"): return
	for i in range(90):
		if not game.people.has(infected): break
		game._process(.10)
	if not check(not game.people.has(infected) and game.rail.pending_infected(dest)==1 and game.infection_count(dest)==old_dest_infection+1 and game.local_infected()==origin_count-1,"Boarded infected citizen transfers to the destination manifest and outbreak count"): return
	if not check(game.rail.state["transfers"]>=1 and Rail.valid_data(game.rail.snapshot()),"Persisted manifest retains real exposure, identity and destination"): return
	if not check(game.rail.auto_count>=1,"Timetable also attempts independent passenger boarding"): return
	var bad:=Rail.defaults()
	bad["visitors"]=Rail.MAX_NEW_VISITORS+1
	if not check(not Rail.valid_data(bad),"Save validator rejects unlimited artificial passengers"): return
	bad=Rail.defaults()
	bad["pending"][dest]=[{"infected":true,"immune":true,"commuter":true,"appearance":1,"origin":game.city}]
	bad["transfers"]=1
	if not check(not Rail.valid_data(bad),"Save validator rejects contradictory infection status"): return
	var manifest:Dictionary=game.rail.snapshot()
	if not check(game.save_campaign(true) and game.continue_campaign() and game.rail.snapshot()==manifest and game.rail.pending_infected(dest)==1,"F2 and Continue retain passenger manifest and claimed crystal totals without duplicating riders"): return
	if not check(finish_boarding(game,dest),"T still dispatches express train during the dynamic timetable"): return
	game._process(4.0)
	if not check(game.travel_phase==2 and game.audio.journey_active and game.journey.visible,"Existing travel montage and original jingle still start"): return
	game._process(1.0)
	var fraction:float=game.journey.fraction
	key(game,KEY_I)
	if not check(game.journey.cabin_active and game.journey.cabin_root.visible and not game.journey.world.visible and game.audio.journey_paused,"I opens two furnished walkable passenger carriages and holds the montage clock"): return
	if not check(game.camera.is_position_in_frustum(game.journey.cabin_agent.global_position) and not game.journey.set_cabin_goal(Vector3(2,0,1.5)),"Cabin camera sees separate agent and seat/wall area cannot be entered"): return
	var goal:=Vector3(9.2,0,0)
	var screen:Vector2=game.camera.unproject_position(game.journey.CABIN_STAGE+goal)
	game.journey.cabin_click(screen)
	for i in range(65): game._process(.10)
	if not check(game.journey.cabin_agent.position.distance_to(goal)<.15 and is_equal_approx(game.journey.fraction,fraction) and game.journey.cabin_active,"Point-and-click walks across the connected cars without running out of travel time"): return
	key(game,KEY_G)
	if not check(game.journey.cabin_message.contains(game.cities[dest]) and game.journey.cabin_message.contains("1 infected"),"Conductor route briefing reads real infected inbound manifest"): return
	key(game,KEY_I)
	if not check(not game.journey.cabin_active and game.journey.world.visible and not game.audio.journey_paused and is_equal_approx(game.journey.fraction,fraction),"I returns to exterior montage and resumes jingle at the same progress"): return
	key(game,KEY_I)
	key(game,KEY_SPACE)
	if not check(game.travel_phase==1 and game.city==dest and not game.journey.cabin_active and game.journey.cabin_root==null,"Space from cabin safely skips and clears all staging geometry"): return
	game._process(2.0)
	if not check(not game.traveling and game.city==dest and game.rail.phase==Rail.OPEN and game.rail.pending_infected(dest)==0,"Arrival opens doors and discharges the saved manifest at the correct destination"): return
	var received:Node3D=null
	var matches:=0
	for p in game.people:
		if int(p.get_meta("appearance"))==appearance and p.get_meta("commuter",false) and p.get_meta("infected"):
			received=p
			matches+=1
	if not check(matches==1 and received!=null and game.rail.motions.has(received),"Same infected passenger arrives exactly once, with preserved appearance and health"): return
	for p in game.people:
		if p!=received and not game.rail.motions.has(p):
			p.position=Vector3(-19,0,3)
			set_health(game,p,false,true)
	for i in range(42): game._process(.1)
	if not check(game.layout.walkable(received.position),"Transferred infected rider exits door and becomes part of the live city crowd"): return
	game.agent.position=Vector3(0,0,2)
	lure=mature_lure(game,received.position)
	received.set_meta("attract_after",0.0)
	var cures:int=game.cured
	game._process(.016)
	if not check(not received.get_meta("infected") and received.get_meta("immune") and game.cured==cures+1 and not game.gems.has(lure),"Transferred infection can be cured normally at the destination"): return
	# Reaching the dwell limit closes doors, settles any unfinished paths and
	# starts the next departure; the train must never take visible riders twice.
	game.rail.tick(Rail.DWELL)
	if not check(game.rail.phase==Rail.DEPART and game.rail.motions.is_empty() and absf(game.rail.doors[0]["node"].position.x-float(game.rail.doors[0]["closed"]))<.01,"Dwell expiration closes doors and safely resolves incomplete passenger movement"): return
	if not check(game.save_campaign(true) and Campaign.valid_state(game.saved_campaign()),"Autosave/F2 validate new passenger and train data"): return
	var legacy:Dictionary=game.saved_campaign()
	legacy.erase("rail")
	if not check(Campaign.valid_state(legacy) and Campaign.write(test_path,legacy) and game.continue_campaign() and game.rail.snapshot()==Rail.defaults(),"Alpha 1.6 campaign without commuter state loads safely"): return
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(test_path+suffix): DirAccess.remove_absolute(test_path+suffix)
	print("ALL RAIL AND CROWD TESTS PASSED")
	quit(0)
