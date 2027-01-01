extends SceneTree
# Independent deterministic tests for mouse movement and crystal self-cures.
const Net=preload("res://network.gd")

func _initialize():
	call_deferred("run")

func check(condition:bool,message:String) -> bool:
	if not condition:
		push_error("FAIL: "+message)
		quit(1)
		return false
	print("PASS: "+message)
	return true

func key(game:Node,code:Key):
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=true
	game._unhandled_input(e)

func mouse_event(game:Node,p:Vector3,button:MouseButton,pressed:bool=true) -> InputEventMouseButton:
	var point:=p+Vector3(0,.09 if game.layout.in_hall(p) else 0.0,0)
	var screen:Vector2=game.camera.unproject_position(point)
	var e:=InputEventMouseButton.new()
	e.button_index=button
	e.position=screen
	e.global_position=screen
	e.pressed=pressed
	return e

func mouse_click(game:Node,p:Vector3,button:MouseButton):
	game.update_camera()
	game._unhandled_input(mouse_event(game,p,button))

func finish_route(game:Node) -> bool:
	for i in range(300):
		if game.click_path.is_empty(): return true
		game._process(.10)
	return game.click_path.is_empty()

func place_somewhere(game:Node,at:Vector3) -> Node3D:
	game.crystal(at,true)
	var gem:Node3D=game.gems[-1]
	gem.set_meta("born",game.elapsed-2.0)
	return gem

func isolate(game:Node):
	# Make the tests independent of randomized public-station wander.
	for i in range(game.people.size()):
		var person:Node3D=game.people[i]
		person.position=Vector3(-19.5+(i%3)*.3,0,3.2+(i%4)*.25)
		person.set_meta("infected",i<3)
		person.set_meta("immune",i>=3)
		person.set_meta("bait_id",0)
		person.set_meta("bait_path",[])
		person.set_meta("heading",0.0)
		person.get_node("FuzzGlow").visible=i<3
		game.art.set_infected(person,i<3)

func run():
	seed(144)
	var game=load("res://main.tscn").instantiate()
	var test_path:String="user://a64_mouse_smoke_"+str(OS.get_process_id())+".save"
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(test_path+suffix): DirAccess.remove_absolute(test_path+suffix)
	game.save_path=test_path
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.atmosphere.enabled=false
	game.outbreak.enabled=false
	game.rail.scheduling_enabled=false
	game.menu.choose_mode(1)
	game.menu.start_clicked()
	await process_frame
	isolate(game)
	game.agent.position=Vector3(-9,0,5)
	game.update_camera()
	var p:=Vector3(1,0,4)
	var target:Variant=game.mouse_ground(game.camera.unproject_position(p))
	if not check(target is Vector3 and target.distance_to(p)<.05,"Mouse ray projects accurately onto the isometric station grounds"): return
	# Send a genuine mouse event through Godot's input handling (not just a
	# method call) from a world position outside the HUD and radar.
	var press:=mouse_event(game,p,MOUSE_BUTTON_LEFT)
	var release:=mouse_event(game,p,MOUSE_BUTTON_LEFT,false)
	if not check(not game.hud_panel.get_global_rect().has_point(press.position) and not game.radar.get_global_rect().has_point(press.position),"Clickable world spot is outside UI panels"): return
	# Headless Window is physically tiny; logical viewport uses canvas
	# stretching. Input.parse_input_event expects physical window pixels.
	var stretch:=root.get_final_transform()
	press.position=stretch*press.position
	press.global_position=press.position
	release.position=stretch*release.position
	release.global_position=release.position
	Input.parse_input_event(press)
	await process_frame
	Input.parse_input_event(release)
	await process_frame
	if not check(not game.click_path.is_empty() and game.click_marker.visible and not game.click_plant,"Left mouse button creates a visible destination and path"): return
	if not check(finish_route(game) and game.agent.position.distance_to(p)<.08 and not game.click_marker.visible,"Agent walks to clicked spot without teleporting or leaving marker"): return
	# Indoor point selection uses the raised concourse floor.
	game.agent.position=Vector3(-4.8,0,-9.5)
	game.update_camera()
	var inside:=Vector3(-4.8,0,-7.8)
	var inside_ground:Variant=game.mouse_ground(game.camera.unproject_position(inside+Vector3(0,.09,0)))
	if not check(inside_ground is Vector3 and inside_ground.distance_to(inside)<.10,"Mouse ray selects the raised interior floor"): return
	var outside:=Vector3(13,0,3)
	mouse_click(game,outside,MOUSE_BUTTON_LEFT)
	var valid:bool=not game.click_path.is_empty()
	var previous:Vector3=game.agent.position
	for waypoint in game.click_path:
		valid=valid and game.layout.line_clear(previous,waypoint)
		previous=waypoint
	if not check(valid and game.click_path.size()>1,"Clicking a plaza spot from the ticket hall plans a route around walls"): return
	if not check(finish_route(game) and game.agent.position.distance_to(outside)<.09,"Indoor click-to-move exits the real entrance and reaches plaza"): return
	var stock_before:int=game.stock
	var gem_count:int=game.gems.size()
	if not check(not game.request_click_route(Vector3(-10,0,-4.4),true) and game.stock==stock_before and game.gems.size()==gem_count,"Blocked scenery cannot receive a crystal or spend inventory"): return
	# Right click routes to the exact click location, then plants only on arrival.
	game.agent.position=Vector3(4,0,2)
	var planting:=Vector3(12,0,3)
	game.update_camera()
	var right_press:=mouse_event(game,planting,MOUSE_BUTTON_RIGHT)
	var right_release:=mouse_event(game,planting,MOUSE_BUTTON_RIGHT,false)
	var right_stretch:=root.get_final_transform()
	right_press.position=right_stretch*right_press.position
	right_press.global_position=right_press.position
	right_release.position=right_stretch*right_release.position
	right_release.global_position=right_release.position
	Input.parse_input_event(right_press)
	await process_frame
	Input.parse_input_event(right_release)
	await process_frame
	if not check(game.click_plant and game.click_marker.visible and game.stock==stock_before and game.gems.size()==gem_count,"Right click schedules plant; no resource spent before walking"): return
	if not check(finish_route(game) and game.stock==stock_before-1 and game.gems.size()==gem_count+1,"Right click places one crystal on reaching the destination"): return
	var bait:Node3D=game.gems[-1]
	if not check(bait.get_meta("planted") and bait.position.distance_to(planting)<.08 and not game.click_marker.visible,"Crystal grows at the clicked spot and destination marker clears"): return
	if not check(not game.request_click_route(planting,true) and game.stock==stock_before-1,"Duplicate planting on a crystal is rejected without spending"): return
	# One infected resident approaches a planted lure and cures without
	# any additional cost to the player or use of the C key.
	var infected:Node3D=game.people[0]
	infected.position=planting+Vector3(2.0,0,0)
	var previous_position:Vector3=infected.position
	var cured_before:int=game.cured
	for i in range(12): game._process(.10)
	if not check(infected.position.distance_to(planting)<previous_position.distance_to(planting),"Infected resident deliberately walks toward planted lure"): return
	for i in range(70):
		if not infected.get_meta("infected"): break
		game._process(.10)
	if not check(not infected.get_meta("infected") and infected.get_meta("immune") and game.cured==cured_before+1 and not game.gems.has(bait),"Resident takes one crystal, cures itself, becomes immune and consumes lure"): return
	if not check(game.stock==stock_before-1 and not infected.get_node("FuzzGlow").visible and not infected.get_node("Body/Head/FuzzEyes").visible,"Self-cure spends no extra inventory and restores normal character visuals"): return
	# Two infected touching the same dose cannot both spend it.
	var second:Node3D=game.people[1]
	var third:Node3D=game.people[2]
	var single:=place_somewhere(game,Vector3(12,0,4.9))
	second.position=single.position+Vector3(.2,0,0)
	third.position=single.position+Vector3(-.2,0,0)
	cured_before=game.cured
	game._process(.016)
	if not check(game.cured==cured_before+1 and not game.gems.has(single) and (second.get_meta("infected")!=third.get_meta("infected")),"A single planted crystal cures exactly one resident, even in a crowd"): return
	# Unplanted deposits are reserved for inventory collection.
	var still_infected:Node3D=second if second.get_meta("infected") else third
	var natural:Node3D=game.gems[0]
	still_infected.position=natural.position
	game.agent.position=Vector3(10,0,4)
	game._process(.016)
	if not check(still_infected.get_meta("infected") and game.gems.has(natural),"Unplanted natural deposits are not accidentally consumed by NPCs"): return
	# A detected lure across the front wall takes a real route through the
	# central entrance, not a shortcut through solid scenery.
	var remote:=place_somewhere(game,Vector3(-10,0,-2))
	still_infected.position=Vector3(-10,0,-5.55)
	still_infected.set_meta("bait_id",0)
	still_infected.set_meta("bait_path",[])
	if not check(not game.layout.line_clear(still_infected.position,remote.position) and game.walkable(still_infected.position),"Test lure is across a solid wall from an infected resident"): return
	valid=true
	var passed_entrance:=false
	for i in range(220):
		if not still_infected.get_meta("infected"): break
		game._process(.10)
		valid=valid and game.walkable(still_infected.position)
		if still_infected.position.x>-7 and still_infected.position.x<-2.6 and absf(still_infected.position.z+4.4)<.65: passed_entrance=true
	if not check(valid and passed_entrance and not still_infected.get_meta("infected") and not game.gems.has(remote),"Infected resident follows walkable route through doorway and self-cures"): return
	# Radar maps world coordinates to the same view-relative axes as controls.
	game.agent.position=Vector3(0,0,4)
	game.angle=.78
	game.update_camera()
	var up_in_world:Vector3=game.agent.position+Vector3.FORWARD.rotated(Vector3.UP,game.angle)*3
	var offset:Vector2=game.radar.radar_offset(up_in_world)
	if not check(absf(offset.x)<.02 and offset.y<0 and game.radar.in_range(up_in_world),"Radar aligns with camera-relative up arrow direction"): return
	key(game,KEY_H)
	await process_frame
	if not check(not game.radar.enabled and not game.radar.visible,"H hides radar"): return
	key(game,KEY_H)
	await process_frame
	if not check(game.radar.enabled and game.radar.visible and Rect2(Vector2.ZERO,Vector2(1920,1080)).encloses(game.radar.get_global_rect()),"H restores radar and fits logical viewport"): return
	# Radar is a UI element, not a clickable location in the game world.
	var ui_mouse:=InputEventMouseButton.new()
	ui_mouse.button_index=MOUSE_BUTTON_LEFT
	ui_mouse.pressed=true
	ui_mouse.position=root.get_final_transform()*game.radar.get_global_rect().get_center()
	ui_mouse.global_position=ui_mouse.position
	Input.parse_input_event(ui_mouse)
	await process_frame
	var ui_release:=InputEventMouseButton.new()
	ui_release.button_index=MOUSE_BUTTON_LEFT
	ui_release.pressed=false
	ui_release.position=ui_mouse.position
	ui_release.global_position=ui_mouse.position
	Input.parse_input_event(ui_release)
	await process_frame
	if not check(game.click_path.is_empty(),"Clicking the radar does not send the agent into the world"): return
	# Manual input overrides mouse orders. No planting cost if cancelled.
	game.agent.position=Vector3(0,0,4)
	game.update_camera()
	stock_before=game.stock
	mouse_click(game,Vector3(14,0,4),MOUSE_BUTTON_RIGHT)
	var arrow:=InputEventKey.new()
	arrow.physical_keycode=KEY_LEFT
	arrow.keycode=KEY_LEFT
	arrow.pressed=true
	Input.parse_input_event(arrow)
	await process_frame
	game._process(.1)
	arrow=InputEventKey.new()
	arrow.physical_keycode=KEY_LEFT
	arrow.keycode=KEY_LEFT
	arrow.pressed=false
	Input.parse_input_event(arrow)
	await process_frame
	if not check(game.click_path.is_empty() and not game.click_plant and game.stock==stock_before,"Arrow keys cancel queued mouse movement and planting"): return
	# Save/reload keeps planted bait and cured citizens, with no pending
	# walking command (the save format remains backward-compatible).
	var saved_bait:=place_somewhere(game,Vector3(18,0,5))
	var saved_cures:int=game.cured
	if not check(game.save_campaign(true),"Save campaign with an unclaimed planted crystal and self-cured citizens"): return
	if not check(game.continue_campaign() and game.cured==saved_cures and game.gems[-1].get_meta("planted") and game.click_path.is_empty(),"Continue preserves lure and self-cure state without replaying stale click orders"): return
	var original_stock:int=game.stock
	game.agent.position=Vector3(0,0,4)
	game.update_camera()
	mouse_click(game,Vector3(14,0,5),MOUSE_BUTTON_RIGHT)
	if not check(game.click_plant and game.request_travel(Net.neighbors(game.city)[0]) and not game.click_plant and game.click_path.is_empty() and game.stock==original_stock,"Boarding cancels queued planting and never spends crystal on another city"): return
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(test_path+suffix): DirAccess.remove_absolute(test_path+suffix)
	print("ALL MOUSE AND BAIT TESTS PASSED")
	quit(0)
