extends SceneTree
# Field operations tests use a disposable save, never the player's campaign.
const Ops=preload("res://operations.gd")
const Campaign=preload("res://campaign.gd")
const Net=preload("res://network.gd")

func _initialize():
	call_deferred("run")

func check(ok:bool,label:String) -> bool:
	if not ok:
		push_error("FAIL: "+label)
		quit(1)
		return false
	print("PASS: "+label)
	return true

func key(game:Node,code:Key):
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=true
	game._unhandled_input(event)

func interact(game:Node,kind:String)->bool:
	for t in game.ops.targets:
		if t["kind"]==kind:
			game.agent.position=t["node"].position
			key(game,KEY_G)
			return true
	return false

func go(game:Node,id:int)->bool:
	if not game.request_travel(id): return false
	for i in range(400):
		if not game.traveling: break
		game._process(.15)
	return not game.traveling and game.city==id

func run():
	seed(150)
	var game=load("res://main.tscn").instantiate()
	var path:="user://a64_ops_test_"+str(OS.get_process_id())+".save"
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
	if not check(Ops.MISSIONS.size()==30 and Ops.valid_data(Ops.defaults()),"All 30 cities have a field operation with valid starting state"): return
	var titles:Dictionary={}
	for id in range(Ops.MISSIONS.size()):
		var m:=Ops.mission(id)
		var slots:Array=m["targets"].duplicate()
		slots.append(m["cache"])
		var locations:Dictionary={}
		var valid:=not titles.has(m["title"])
		titles[m["title"]]=true
		for slot in slots:
			var p:Vector3=game.layout.safe_position(Ops.SLOTS[slot])
			valid=valid and game.layout.walkable(p) and not locations.has(p) and not game.layout.route(Vector3(-9,0,5),p).is_empty()
			locations[p]=true
		if not check(valid,Net.CITIES[id]["name"]+": distinct mission and accessible targets/cache"): return
	var invalid:=Ops.defaults()
	invalid["scanner"]=1
	if not check(not Ops.valid_data(invalid),"Reject unearned scanner upgrades in campaign validation"): return
	invalid=Ops.defaults()
	invalid["cities"][0]={"mask":0,"harvests":0,"completed":true,"cache":false}
	if not check(not Ops.valid_data(invalid),"Reject impossible mission completion"): return
	var stock:int=game.stock
	key(game,KEY_G)
	if not check(game.stock==stock and game.ops.record(0)["mask"]==0,"Distant G does not collect a target"): return
	if not check(interact(game,"scan") and game.ops.record(0)["mask"]==1 and game.stock==stock,"First Detroit relay logs progress but not reward"): return
	if not check(interact(game,"scan") and game.ops.record(0)["completed"] and game.stock==stock+5,"Second Detroit relay completes assignment and grants five crystals"): return
	key(game,KEY_G)
	if not check(game.stock==stock+5 and not game.ops.maybe_complete(),"A completed assignment cannot pay twice"): return
	if not check(interact(game,"equipment") and game.ops.state["scanner"]==1 and game.ops.radar_range()==16.0,"Detroit equipment cache increases radar range by 3 metres"): return
	if not check(game.ops.targets.is_empty() and game.save_campaign(true),"Completed targets disappear and progress saves"): return
	var data:Dictionary=game.saved_campaign()
	if not check(Campaign.valid_state(data) and data["operations"]==game.ops.snapshot(),"Field operations and gear survive serialized campaign"): return
	if not check(game.continue_campaign() and game.ops.targets.is_empty() and game.ops.radar_range()==16.0,"Continue restores completed mission, claimed cache and radar amplifier"): return
	key(game,KEY_J)
	await process_frame
	await process_frame
	if not check(game.ops_ui.is_open() and game.ops_ui.journal_rows.size()==30 and not game.hud_panel.visible,"J opens a journal listing all 30 missions"): return
	var panel:Rect2=game.ops_ui.journal_panel.get_global_rect()
	if not check(root.get_visible_rect().encloses(panel),"Journal fits the logical 1920 x 1080 game viewport"): return
	var elapsed:float=game.elapsed
	game._process(.5)
	if not check(game.elapsed==elapsed and not game.request_click_route(Vector3(5,0,3),false) and not game.request_travel(1),"Journal pauses infection simulation, movement and travel"): return
	key(game,KEY_ESCAPE)
	if not check(not game.ops_ui.is_open() and game.hud_panel.visible,"Escape closes journal without opening pause menu"): return
	var traffic:Node3D=game.cityscape_root.get_node("Traffic")
	var car:Node3D=traffic.get_child(0)
	var car_pos:=car.position
	var people_count:int=game.people.size()
	game._process(.1)
	if not check(traffic.get_child_count()==4 and car.position!=car_pos and not game.layout.walkable(car.position),"Four decorative vehicles move outside the walkable station"): return
	if not check(game.cityscape_root.get_node("SidewalkWalkers").get_child_count()==2 and people_count==game.people.size(),"Background pedestrians do not alter infection counts"): return
	if not check(go(game,1),"Travel to Chicago after completing optional Detroit mission"): return
	if not check(game.ops.targets.size()==4 and game.ops.record(0)["completed"],"Chicago creates its own three cases and cache; Detroit progress persists"): return
	stock=game.stock
	for i in range(3):
		if not interact(game,"recover"):
			push_error("FAIL: missing Chicago case")
			quit(1)
			return
	if not check(game.ops.record(1)["completed"] and game.stock==stock+7,"Retrieving three Chicago cases grants seven crystals exactly once"): return
	if not check(interact(game,"equipment") and game.ops.state["medkits"]==1,"Chicago cache grants one emergency medkit"): return
	var infected:Node3D=game.people[0]
	game.agent.position=infected.position
	stock=game.stock
	var cured:int=game.cured
	key(game,KEY_K)
	if not check(not infected.get_meta("infected") and infected.get_meta("immune") and game.stock==stock and game.cured==cured+1 and game.ops.state["medkits"]==0,"K consumes one medkit and cures a nearby infected citizen without crystals"): return
	if not check(infected.has_node("CurePulse"),"Cured citizen emits a visible green pulse"): return
	key(game,KEY_K)
	if not check(game.cured==cured+1 and game.stock==stock,"Empty medkit inventory cannot cure or spend crystals"): return
	if not check(go(game,2) and interact(game,"equipment") and game.ops.state["stabilizers"]==1,"New York cache grants a one-use growth stabilizer"): return
	if not check(interact(game,"contain") and not game.ops.record(2)["completed"],"New York terminal logs report but requires a secured city"): return
	game.stock=100
	for person in game.people:
		if person.get_meta("infected"):
			game.agent.position=person.position
			key(game,KEY_C)
	if not check(game.local_infected()==0 and not game.ops.record(2)["completed"],"Clearing local infection alone cannot finish New York while FuzzBomb remains active"): return
	game.agent.position=game.fuzzbomb.position
	stock=game.stock
	key(game,KEY_F)
	if not check(game.bomb_disabled and game.ops.record(2)["completed"] and game.stock==stock-25+9,"Deactivating FuzzBomb completes containment and grants nine crystals"): return
	if not check(go(game,3) and game.ops.state["stabilizers"]==1,"Growth stabilizer survives train travel"): return
	for person in game.people:
		if person.get_meta("infected"): game.cure_resident(person,false)
		person.position=Vector3(-19,0,3)
	var positions:=[Vector3(14,0,4),Vector3(14,0,2),Vector3(16,0,4)]
	for i in range(3):
		var p:Vector3=positions[i]
		game.agent.position=p
		game.crystal(p,true)
		var gem:Node3D=game.gems[-1]
		gem.set_meta("born",game.elapsed-(6.0 if i==0 else 12.0))
		gem.set_meta("ready",true)
		game.agent.position=Vector3(10,0,3)
		game._process(.016)
		if not check(gem.get_node("CrystalBody/MatureOrbit").visible==(i>0),"Crystal maturity indicator matches age for harvest "+str(i+1)): return
		game.agent.position=p
		stock=game.stock
		game._process(.016)
		if i==0:
			if not check(game.stock==stock+2 and game.ops.record(3)["harvests"]==0 and game.ops.state["stabilizers"]==1,"Immature harvest cannot consume a stabilizer or advance mature-harvest mission"): return
		elif i==1:
			if not check(game.stock==stock+5 and game.ops.record(3)["harvests"]==1 and game.ops.state["stabilizers"]==0,"Mature harvest receives +2 stabilizer bonus and advances the mission"): return
		else:
			if not check(game.stock==stock+9 and game.ops.record(3)["completed"],"Second mature harvest grants normal yield and six-crystal mission reward"): return
	if not check(game.ops.completed_count()==4 and game.save_campaign(true) and game.continue_campaign() and game.ops.completed_count()==4,"Four completed operations and consumed equipment persist after reload"): return
	if not check(go(game,0) and game.ops.targets.is_empty() and game.ops.radar_range()==16.0,"Return to Detroit does not regenerate claimed equipment or completed targets"): return
	data=game.saved_campaign()
	data.erase("operations")
	if not check(Campaign.valid_state(data) and Campaign.write(path,data) and game.continue_campaign() and game.ops.snapshot()==Ops.defaults() and game.stock==data["stock"],"Legacy campaign without operations loads with existing stock and fresh optional missions"): return
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("ALL FIELD OPERATIONS TESTS PASSED")
	quit(0)
