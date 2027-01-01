extends SceneTree
const Net = preload("res://network.gd")
const Campaign = preload("res://campaign.gd")
const Cityscape = preload("res://cityscape.gd")

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> bool:
	if not condition:
		push_error("FAIL: "+message)
		quit(1)
		return false
	print("PASS: "+message)
	return true

func key(game:Node, code:Key):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	game._unhandled_input(event)

func clear_infected(game:Node):
	for passenger in game.people:
		if passenger.get_meta("infected"):
			game.agent.position = passenger.position
			key(game,KEY_C)

func run():
	var game = load("res://main.tscn").instantiate()
	var test_path:String="user://a64_smoke_"+str(OS.get_process_id())+".save"
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(test_path+suffix): DirAccess.remove_absolute(test_path+suffix)
	game.save_path=test_path
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.atmosphere.enabled=false
	game.outbreak.enabled=false
	game.rail.scheduling_enabled=false
	if not check(game.menu.visible and game.menu.title_mode and not game.session_active,"Title menu opens before gameplay"): return
	await process_frame
	var title_panel:Control=game.menu.get_child(1).get_child(0)
	if not check(Rect2(Vector2.ZERO,game.menu.size).encloses(title_panel.get_global_rect()),"Title panel fits logical 1920x1080 viewport"): return
	if not check(game.menu.continue_button.disabled and game.menu.difficulty_buttons.size()==3,"Empty campaign disables Continue; three difficulty options"): return
	var title_time:float=game.elapsed
	game._process(1.0)
	if not check(game.elapsed==title_time,"Title menu pauses world simulation"): return
	game.menu.choose_mode(0)
	game.menu.start_clicked()
	if not check(game.session_active and not game.menu.visible and game.difficulty==0 and game.stock==15 and game.local_infected()==2,"Casual mode starts with more resources and fewer infected"): return
	if not check(game.mode_rules()["cure"]==1 and game.mode_rules()["bomb"]==15 and game.mode_rules()["spread"]<.15,"Casual cure, bomb and infection rules"): return
	if not check(game.saved_campaign()["difficulty"]==0,"Initial campaign saved"): return
	game.menu.show_title()
	game.menu.choose_mode(2)
	game.menu.start_clicked()
	if not check(game.menu.confirm_new and game.difficulty==0 and game.saved_campaign()["difficulty"]==0,"New campaign requires confirmation before overwriting"): return
	game.menu.start_clicked()
	if not check(game.difficulty==2 and game.stock==6 and game.local_infected()==4 and game.mode_rules()["cure"]==3,"Challenge mode starts with harder rules"): return
	if not check(game.mode_rules()["spread"]>.15 and game.mode_rules()["pulse"]<12.0 and game.mode_rules()["bomb"]==35,"Challenge infection and bomb rules"): return
	game.menu.show_title()
	game.menu.choose_mode(1)
	game.menu.start_clicked()
	game.menu.start_clicked()
	if not check(game.difficulty==1 and game.stock==8 and game.local_infected()==3,"Standard mode preserves previous balance"): return
	if not check(game.saved_campaign()["difficulty"]==1 and FileAccess.file_exists(test_path+".bak"),"New campaign saves with previous valid backup"): return
	key(game,KEY_ESCAPE)
	if not check(game.menu.visible and not game.menu.title_mode,"Escape opens pause menu"): return
	await process_frame
	var pause_panel:Control=game.menu.get_child(1).get_child(0)
	if not check(Rect2(Vector2.ZERO,game.menu.size).encloses(pause_panel.get_global_rect()),"Pause panel fits logical viewport"): return
	title_time=game.elapsed
	game._process(1.0)
	if not check(game.elapsed==title_time,"Pause freezes gameplay"): return
	game.menu.save_clicked()
	if not check(game.menu.message.text=="Campaign saved.","Pause menu saves campaign"): return
	game.menu.close_menu()
	if not check(not game.menu.visible and game.hud_panel.visible,"Resume restores HUD"): return
	key(game,KEY_F2)
	if not check(game.status=="Campaign saved.","F2 quicksave works"): return
	if not check(game.people.size()==12 and game.camera.current and game.station_root.get_child_count()>50,"Detroit loads with new 3D assets"): return
	# Alpha 1.3: each regional model builds actual batched geometry, and
	# all profiles are distinct. A detached scenery builder avoids changing
	# campaign state while exercising all 30 architecture branches.
	if not check(game.cityscape_root.get_meta("city_id")==0 and game.cityscape_root.get_meta("district")=="MOTOR CITY","Detroit builds its own city district"): return
	var center:Vector3=game.cityscape_root.get_meta("landmark_center")
	if not check(game.camera.is_position_in_frustum(center),"Detroit landmark center in the starting isometric camera view"): return
	var scene_holder:=Node3D.new()
	root.add_child(scene_holder)
	var builder=Cityscape.new(game.art)
	var identities:Dictionary={}
	for id in range(Net.CITIES.size()):
		var regional:Node3D=builder.assemble(scene_holder,id)
		var name:String=regional.get_meta("landmark")
		var valid:bool=not identities.has(name) and regional.get_meta("city_id")==id and regional.get_meta("landmark_instances")>=10
		identities[name]=true
		var count:=0
		var batches:=0
		for group_path in ["StreetLevel","Skyline/Landmark","Skyline/DistrictBuildings"]:
			for mesh_node in regional.get_node(group_path).get_children():
				if mesh_node is MultiMeshInstance3D:
					var mm:MultiMesh=mesh_node.multimesh
					valid=valid and mm!=null and mm.mesh!=null and mm.instance_count>0
					count+=mm.instance_count
					batches+=1
		valid=valid and count==regional.get_meta("geometry_count") and batches==regional.get_meta("batch_count") and batches<90 and count>batches*3
		if not check(valid,"Unique batched cityscape: "+Net.CITIES[id]["name"]+" / "+name): return
		scene_holder.remove_child(regional)
		regional.queue_free()
	scene_holder.queue_free()
	if not check(identities.size()==30,"30 distinct landmark identities"): return
	var old_angle:float=game.angle
	var prior_camera_agent:Vector3=game.agent.position
	game.angle=PI
	game.agent.position=Vector3(-4.8,0,-9.0)
	game.update_camera()
	if not check(not game.cityscape_root.get_node("Skyline").visible and game.cityscape_root.get_node("StreetLevel").visible,"North-facing indoor camera hides occluding skyline but retains street level"): return
	game.angle=old_angle
	game.agent.position=prior_camera_agent
	game.update_camera()
	if not check(game.cityscape_root.get_node("Skyline").visible,"Skyline automatically returns to clear camera view"): return
	if not check(game.weather_env.environment.background_color.is_equal_approx(Color(String(Cityscape.profile(0)["sky"]))),"Regional daylight sky palette applied"): return
	if not check(game.agent.get_node("Body/LegL")!=null,"Articulated agent model"): return
	# Alpha 1.2: stable civilian identities and efficient articulated meshes.
	var outfits:Dictionary={}
	var meshes_valid:=true
	var mesh_total:=0
	for person in game.people:
		outfits[person.get_meta("outfit")]=true
		var surfaces:Array=person.get_meta("character_surfaces")
		mesh_total+=surfaces.size()
		for surface in surfaces:
			meshes_valid=meshes_valid and surface.mesh is ArrayMesh and surface.mesh.get_surface_count()==1
			var arrays:Array=surface.mesh.surface_get_arrays(0)
			meshes_valid=meshes_valid and arrays[Mesh.ARRAY_VERTEX].size()==arrays[Mesh.ARRAY_COLOR].size() and arrays[Mesh.ARRAY_VERTEX].size()>0
	if not check(outfits.size()==6,"Six distinct civilian outfit roles"): return
	if not check(meshes_valid and mesh_total<=game.people.size()*12,"Baked vertex-colored character meshes with at most 12 body surfaces each"): return
	if not check(game.agent.get_node("Body/LegL/Knee/Foot")!=null and game.agent.get_node("Body/ArmR/Elbow")!=null and game.agent.get_node("Body/Head")!=null,"Agent has articulated knees, ankles, elbows and head"): return
	var subject:Node3D=game.people[-1]
	var subject_surfaces:Array=subject.get_meta("character_surfaces")
	var original:Material=subject_surfaces[0].material_override
	game.art.set_infected(subject,true)
	if not check(subject.get_node("Body/Head/FuzzEyes").visible and subject.get_node("FuzzHalo").visible and subject_surfaces[0].material_override!=original,"Infected citizens retain distinct outfit geometry but glow and tint purple"): return
	for i in range(12): game.art.animate_person(subject,float(i)*.1,true,.1,.65)
	if not check(subject.get_node("Body").rotation.x<-.065 and subject.get_node("Body/ArmL").rotation.x>.35,"Infected gait hunches and reaches"): return
	game.art.set_infected(subject,false)
	if not check(not subject.get_node("Body/Head/FuzzEyes").visible and not subject.get_node("FuzzHalo").visible and subject_surfaces[0].material_override==original,"Cure restores the original outfit and removes infection markers"): return
	var moving_joints:=false
	for i in range(18):
		game.art.animate_person(game.agent,float(i)*.08,true,.08,4.0)
		if absf(game.agent.get_node("Body/LegL/Knee").rotation.x)>.1 and absf(game.agent.get_node("Body/ArmL/Elbow").rotation.x)>.18: moving_joints=true
	if not check(moving_joints and float(game.agent.get_meta("walk_blend"))>.95,"Walking and running use jointed limbs and blended gait"): return
	for i in range(20): game.art.animate_person(game.agent,2.0,false,.08,4.0)
	if not check(float(game.agent.get_meta("walk_blend"))<.01 and absf(game.agent.get_node("Body/LegL").rotation.x)<.01,"Locomotion smoothly settles to idle"): return
	for image_name in ["pavers","steel","limestone","brick"]:
		var source_texture:Texture2D = game.art.texture_from_png("res://textures/"+image_name+".png",Color.WHITE)
		if not check(source_texture.get_width()==1024 and source_texture.get_height()==1024,"Raw PNG loaded without import: "+image_name): return
	for sound_name in ["station","rain","departure"]:
		if not check(game.audio.players.has(sound_name),"Sound asset loaded without import: "+sound_name): return
		var stream:AudioStreamOggVorbis = game.audio.players[sound_name].stream
		if not check(stream.get_length()>5.0 and FileAccess.file_exists("res://audio/"+sound_name+".ogg"),"Valid stereo Ogg audio: "+sound_name): return
		if sound_name!="departure":
			if not check(stream.loop and stream.loop_offset==0.0,"Ambient loop configured: "+sound_name): return
	for sound_name in ["collect","plant","cure","alert","footstep","deny","bomb","win"]:
		if not check(game.audio.voices[sound_name].get_length()>0.1,"Gameplay audio cue: "+sound_name): return
	key(game,KEY_M)
	if not check(game.audio.muted,"Sound mute key"): return
	key(game,KEY_M)
	if not check(not game.audio.muted,"Sound unmute key"): return
	for code in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		game.agent.position = Vector3(0,0,4)
		var move_event := InputEventKey.new()
		move_event.physical_keycode = code
		move_event.keycode = code
		move_event.pressed = true
		Input.parse_input_event(move_event)
		await process_frame
		var old_position:Vector3 = game.agent.position
		game._process(.1)
		move_event = InputEventKey.new()
		move_event.physical_keycode = code
		move_event.keycode = code
		move_event.pressed = false
		Input.parse_input_event(move_event)
		await process_frame
		if not check(game.agent.position.distance_to(old_position)>.1,"Arrow movement: "+OS.get_keycode_string(code)): return
	if not check(not game.walkable(Vector3(-13,0,8.1)) and game.walkable(Vector3(0,0,5)),"Platform collision boundaries"): return
	# Alpha 1.1 rebuilt floor plan and paths.
	if not check(game.walkable(Vector3(-19,0,-10)) and game.walkable(Vector3(19,0,3)) and not game.walkable(Vector3(21,0,0)),"Expanded station grounds and outer boundary"): return
	if not check(game.layout.in_hall(Vector3(-4.8,0,-9)) and game.walkable(Vector3(-4.8,0,-9)),"Station hall is playable space"): return
	if not check(game.layout.line_clear(Vector3(-4.8,0,-3),Vector3(-4.8,0,-8)),"Open entrance connects plaza and hall"): return
	if not check(not game.layout.line_clear(Vector3(-10,0,-3.5),Vector3(-10,0,-5.5)) and not game.layout.line_clear(Vector3(-4,0,-12),Vector3(-4,0,-13.5)),"Front and rear walls cannot be crossed"): return
	if not check(not game.walkable(Vector3(-10.7,0,-11.25)) and not game.walkable(Vector3(-10.5,0,-6.65)) and not game.walkable(Vector3(-17.6,0,1)) and not game.walkable(Vector3(10,0,-8.5)),"Counters, benches, planters and kiosk block movement"): return
	game.agent.position=Vector3(-4.8,0,-9)
	game.update_camera()
	if not check(not game.station_root.get_node("UpperStructure").visible and not game.station_root.get_node("HighWalls").visible,"Cutaway hides roof and high walls inside"): return
	var indoor_count:=0
	for person in game.people:
		if game.layout.in_hall(person.position): indoor_count+=1
	if not check(indoor_count>=3,"Passengers populate the ticket hall"): return
	if not check(game.layout.in_hall(game.gems[-1].position),"An initial crystal deposit is inside the hall"): return
	game.agent.position=Vector3(0,0,4)
	game.update_camera()
	if not check(game.station_root.get_node("UpperStructure").visible and game.station_root.get_node("HighWalls").visible,"Full station exterior restores outside"): return
	for target in [Vector3(-4.8,0,-11),Vector3(19,0,-13.5),Vector3(-19,0,-13.5),Vector3(1.6,0,-9)]:
		var path:Array[Vector3]=game.layout.route(target,Vector3(1,0,6.5))
		var previous:Vector3=target
		var valid:=not path.is_empty()
		for point in path:
			valid=valid and game.layout.line_clear(previous,point)
			previous=point
		if not check(valid and previous.is_equal_approx(Vector3(1,0,6.5)),"Unobstructed route from expanded area "+str(target)): return
	game.angle=0.0
	game.agent.position=Vector3(-4.8,0,-3.1)
	var movement:=InputEventKey.new()
	movement.physical_keycode=KEY_UP
	movement.keycode=KEY_UP
	movement.pressed=true
	Input.parse_input_event(movement)
	await process_frame
	for i in range(6): game._process(.1)
	movement=InputEventKey.new()
	movement.physical_keycode=KEY_UP
	movement.keycode=KEY_UP
	movement.pressed=false
	Input.parse_input_event(movement)
	await process_frame
	if not check(game.layout.in_hall(game.agent.position),"Arrow keys enter the station without teleporting"): return
	game.angle=.78
	game.agent.position=Vector3(0,0,4)
	for i in range(30): game._process(.016)
	var wandering_valid:=true
	for person in game.people: wandering_valid=wandering_valid and game.walkable(person.position)
	if not check(wandering_valid,"Wandering passengers respect the new floor plan"): return
	key(game,KEY_R)
	if not check(game.storm and game.rain.emitting and game.audio.weather,"Storm toggle on"): return
	if not check(game.weather_env.environment.background_color.is_equal_approx(Color(String(Cityscape.profile(0)["sky"])).lerp(Color("101b32"),.76)),"Storm mixes regional sky with midnight palette"): return
	key(game,KEY_R)
	if not check(not game.storm and not game.audio.weather,"Storm toggle off"): return
	var before:int = game.stock
	game.agent.position = Vector3(-8,0,2)
	key(game,KEY_P)
	if not check(game.stock==before-1 and game.gems.size()==4,"Planting a crystal cluster"): return
	var planted: Node3D = game.gems[-1]
	game.elapsed += 15
	game._process(.016)
	if not check(game.gems.has(planted),"Planted crystals cannot be picked up until leaving"): return
	game.agent.position = Vector3(-8,0,5)
	game._process(.016)
	game.agent.position = Vector3(-8,0,2)
	game._process(.016)
	if not check(game.stock>=before+2 and not game.gems.has(planted),"Crystal growth and return-to-collect"): return
	# Verify graph connectivity and station metadata.
	var discovered:Array[int]=[0]
	var queue:Array[int]=[0]
	while not queue.is_empty():
		var at:int=queue.pop_front()
		for nxt in Net.neighbors(at):
			if nxt not in discovered:
				discovered.append(nxt)
				queue.append(nxt)
	if not check(Net.CITIES.size()==30 and discovered.size()==30,"All 30 stations form one connected railway network"): return
	if not check(Net.LINKS.size()==43,"43 direct rail links"): return
	if not check(game.route_map.size.x>100 and game.route_map.size.y>100,"Map overlay fills viewport"): return
	game.stock=1000
	game.agent.position=Vector3(-4.8,0,-9.7)
	key(game,KEY_N)
	await process_frame
	if not check(game.route_map.visible,"N opens the interactive map"): return
	if not check(game.route_map.destinations().size()==29,"All 29 other cities immediately selectable"): return
	for id in range(1,Net.CITIES.size()):
		if not check(game.travel_reason(id).is_empty() and not Net.shortest_route(0,id).is_empty(),"Detroit may book "+Net.CITIES[id]["name"]): return
	# Actual keyboard and map node selection.
	var initial_selection:int=game.route_map.selected
	var ev:=InputEventKey.new()
	ev.physical_keycode=KEY_DOWN
	ev.keycode=KEY_DOWN
	ev.pressed=true
	Input.parse_input_event(ev)
	await process_frame
	if not check(game.route_map.selected!=initial_selection,"Keyboard changes map destination"): return
	ev=InputEventKey.new()
	ev.physical_keycode=KEY_DOWN
	ev.keycode=KEY_DOWN
	ev.pressed=false
	Input.parse_input_event(ev)
	await process_frame
	var clicked:=InputEventMouseButton.new()
	clicked.button_index=MOUSE_BUTTON_LEFT
	clicked.pressed=true
	clicked.position=game.route_map.ui_offset+game.route_map.city_point(16)*game.route_map.ui_scale
	game.route_map._gui_input(clicked)
	if not check(game.route_map.selected==16,"Click selects Seattle on map"): return
	var time_before:float=game.elapsed
	game._process(2.0)
	if not check(game.elapsed==time_before,"Map pauses simulation"): return
	ev=InputEventKey.new()
	ev.physical_keycode=KEY_ESCAPE
	ev.keycode=KEY_ESCAPE
	ev.pressed=true
	Input.parse_input_event(ev)
	await process_frame
	if not check(not game.route_map.visible and game.route_map.selected==16,"Escape closes map but remembers Seattle selection"): return
	ev=InputEventKey.new()
	ev.physical_keycode=KEY_ESCAPE
	ev.keycode=KEY_ESCAPE
	ev.pressed=false
	Input.parse_input_event(ev)
	await process_frame
	# Depart Detroit while infection is active, far from the platform.
	var active_before:int=game.local_infected()
	var stock_before:int=game.stock
	var position_before:Vector3=game.agent.position
	key(game,KEY_T)
	if not check(game.traveling and game.travel_phase==-1 and game.travel_to==16 and not game.route_map.visible,"T begins automatic boarding, not the map"): return
	if not check(not game.save_campaign(true),"Cannot save mid-journey"): return
	if not check(game.travel_route.size()>1 and game.local_infected()==active_before,"Automatic multi-leg journey despite active infections"): return
	if not check(is_instance_valid(game.boarding_door) and game.agent.visible,"Boarding selects a real train door and agent is visible"): return
	var previous_waypoint:=position_before
	var boarding_clear:=true
	for point in game.boarding_path:
		if point.z>8.5: break
		boarding_clear=boarding_clear and game.layout.line_clear(previous_waypoint,point)
		previous_waypoint=point
	if not check(position_before.z<-4.4 and boarding_clear and previous_waypoint.z==6.5,"Automatic boarding routes out of the indoor hall through the entrance"): return
	game._process(.2)
	if not check(game.agent.position.distance_to(position_before)>.05,"Agent visibly walks toward the carriage"): return
	if not check(absf(game.boarding_door.position.x-game.boarding_door_closed)>.05,"Train door slides open"): return
	key(game,KEY_P)
	if not check(game.stock==stock_before,"Actions locked while traveling"): return
	if not check(finish_boarding(game) and not game.agent.visible,"Agent reaches train door and boards"): return
	if not check(is_equal_approx(game.boarding_door.position.x,game.boarding_door_closed),"Train door closes after boarding"): return
	game._process(2.0)
	if not check(game.train_root.position.x>0 and game.city==0,"Train departure motion"): return
	game._process(2.0)
	if not check(game.travel_phase==2 and game.journey.visible,"Departure begins the travel montage"): return
	game._process(10.0)
	if not check(game.travel_phase==1 and game.train_root.position.x<0,"Arrival animation begins"): return
	game._process(2.0)
	if not check(not game.traveling and game.city==16 and game.agent.visible and game.train_root.position.x==0.0,"Arrived directly in Seattle after automatic connections"): return
	if not check(game.cityscape_root.get_meta("city_id")==16 and game.cityscape_root.get_meta("district")=="PUGET SOUND" and game.cityscape_root.get_meta("plant")=="pine","Arrival replaces Detroit district with Seattle needle skyline and regional foliage"): return
	if not check(game.weather_env.environment.background_color.is_equal_approx(Color(String(Cityscape.profile(16)["sky"]))),"Arrival updates city-specific daylight lighting"): return
	if not check(game.stock==stock_before and game.infection_count(0)==active_before,"Inventory and Detroit outbreak preserved"): return
	if not check(game.saved_campaign()["city"]==16,"Arrival automatically saved"): return
	await process_frame
	# Save in Seattle, then recreate the entire game instance and Continue.
	game.agent.position=Vector3(-4.8,0,-8.3)
	game.angle=.33
	game.zoom=25.0
	game.route_map.choose(14)
	key(game,KEY_R)
	key(game,KEY_M)
	key(game,KEY_P)
	var load_stock:int=game.stock
	var load_gems:int=game.gems.size()
	var load_position:Vector3=game.agent.position
	var saved_looks:Array=[]
	for person in game.people: saved_looks.append(person.get_meta("appearance"))
	key(game,KEY_F2)
	if not check(game.saved_campaign()["city"]==16 and game.saved_campaign()["selected"]==14 and game.saved_campaign()["states"].has(0),"Manual save includes city snapshots and preferred destination"): return
	root.remove_child(game)
	game.queue_free()
	await process_frame
	game=load("res://main.tscn").instantiate()
	game.save_path=test_path
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.atmosphere.enabled=false
	game.outbreak.enabled=false
	if not check(game.menu.visible and not game.menu.continue_button.disabled,"Fresh game instance detects saved campaign"): return
	game.menu.continue_clicked()
	if not check(game.session_active and not game.menu.visible and game.city==16 and game.stock==load_stock,"Continue restores Seattle and inventory"): return
	if not check(game.gems.size()==load_gems and game.agent.position.is_equal_approx(load_position) and is_equal_approx(game.zoom,25.0) and is_equal_approx(game.angle,.33),"Continue restores planted crystals, indoor position and camera"): return
	var restored_looks:Array=[]
	for person in game.people: restored_looks.append(person.get_meta("appearance"))
	if not check(saved_looks==restored_looks,"Civilian appearances stay consistent after saving and loading"): return
	if not check(game.storm and game.audio.muted and game.route_map.selected==14 and game.infection_count(0)==active_before,"Continue restores weather, audio, route and earlier outbreak"): return
	if not check(game.cityscape_root.get_meta("city_id")==16 and game.weather_env.environment.background_color.is_equal_approx(Color(String(Cityscape.profile(16)["sky"])).lerp(Color("101b32"),.76)),"Saved campaign rebuilds matching cityscape and storm lighting"): return
	key(game,KEY_R)
	key(game,KEY_M)

	clear_infected(game)
	if not check(hop(game,0),"Return Seattle-to-Detroit without clearing intermediate stations"): return
	await process_frame
	if not check(game.local_infected()==active_before and game.people.size()==12,"Revisited Detroit retains infection state"): return
	clear_infected(game)
	if not check(game.is_city_secured(0) and game.secured_count()==2,"Detroit and Seattle marked secured"): return
	game.agent.position=Vector3(-6,0,2)
	key(game,KEY_P)
	var saved_gems:int=game.gems.size()
	var saved_born:float=game.gems[-1].get_meta("born")
	key(game,KEY_N)
	game.route_map.choose(1)
	ev=InputEventKey.new()
	ev.physical_keycode=KEY_T
	ev.keycode=KEY_T
	ev.pressed=true
	Input.parse_input_event(ev)
	await process_frame
	if not check(game.traveling and not game.route_map.visible and game.travel_to==1,"T boards selected Chicago train even while map open"): return
	ev=InputEventKey.new()
	ev.physical_keycode=KEY_T
	ev.keycode=KEY_T
	ev.pressed=false
	Input.parse_input_event(ev)
	await process_frame
	if not check(finish_boarding(game),"Map-selected train boarding completes"): return
	game._process(4.0)
	game._process(10.0)
	game._process(2.0)
	if not check(game.city==1 and game.banner.text=="UNION STATION","Chicago arrival and station sign"): return
	await process_frame
	clear_infected(game)
	if not check(hop(game,0),"Return Chicago to Detroit"): return
	await process_frame
	if not check(game.local_infected()==0 and game.gems.size()==saved_gems and game.gems[-1].get_meta("born")==saved_born,"Revisited city retains secured status and planted crystals"): return
	if not check(hop(game,2),"Non-direct Detroit-to-New York journey"): return
	await process_frame
	if not check(game.city==2 and game.people.size()==18 and is_instance_valid(game.fuzzbomb),"New York FuzzBomb spawn"): return
	# The player may now leave New York before the bomb is disabled.
	if not check(hop(game,5),"Leave New York while FuzzBomb is active"): return
	await process_frame
	clear_infected(game)
	if not check(hop(game,2) and is_instance_valid(game.fuzzbomb) and not game.bomb_disabled,"Revisit New York; active bomb is restored"): return
	await process_frame
	game.agent.position=game.fuzzbomb.position+Vector3(1.5,0,0)
	var susceptible:Node3D=game.people[-1]
	susceptible.position=game.fuzzbomb.position
	game.update_fuzzbomb(12.1)
	if not check(susceptible.get_meta("infected"),"FuzzBomb can infect a susceptible citizen"): return
	before=game.stock
	key(game,KEY_F)
	if not check(game.bomb_disabled and game.stock==before-25,"FuzzBomb deactivation costs 25 crystals"): return
	clear_infected(game)
	game._process(.016)
	if not check(game.game_won and not game.nationwide_won,"Main objective complete, national cleanup remains optional"): return
	# Book every remaining destination directly (with auto-connections).
	for destination in range(Net.CITIES.size()):
		if game.is_city_secured(destination): continue
		if not check(hop(game,destination),"Travel to "+Net.CITIES[destination]["name"]): return
		await process_frame
		clear_infected(game)
		if not check(game.is_city_secured(destination),"Secure "+Net.CITIES[destination]["name"]): return
	game._process(.016)
	if not check(game.nationwide_won and game.secured_count()==30,"All 30 stations secured - nationwide victory"): return
	if not check(game.bomb_disabled and not is_instance_valid(game.fuzzbomb),"FuzzBomb stays disabled after leaving"): return
	# Preserve a verified backup, corrupt only the isolated smoke-test save, then recover.
	game.stock=123
	if not check(game.save_campaign(true),"Save after nationwide victory"): return
	game.stock=124
	if not check(game.save_campaign(true),"Second save rotates previous valid version to backup"): return
	var corrupt:=FileAccess.open(test_path,FileAccess.WRITE)
	corrupt.store_string("bad save")
	corrupt.close()
	var recovered:Dictionary=game.saved_campaign()
	if not check(not recovered.is_empty() and recovered["stock"]==123 and recovered["nationwide_won"],"Corrupt primary falls back to verified previous save"): return
	if not check(game.continue_campaign() and game.stock==123 and game.nationwide_won and game.secured_count()==30,"Recovered save restores complete campaign"): return
	if not check(game.save_campaign(true) and Campaign.read_one(test_path)["stock"]==123,"Recovered campaign can be saved again"): return
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(test_path+suffix): DirAccess.remove_absolute(test_path+suffix)
	print("ALL SMOKE TESTS PASSED")
	quit(0)

func finish_boarding(game:Node) -> bool:
	for i in range(200):
		if game.travel_phase!=-1: break
		game._process(.1)
	return game.travel_phase==0 and game.traveling

func hop(game:Node,destination:int) -> bool:
	if not game.request_travel(destination): return false
	if not finish_boarding(game): return false
	game._process(4.0)
	game._process(10.0)
	game._process(2.0)
	return game.city==destination and not game.traveling and game.cityscape_root.get_meta("city_id")==destination
