extends SceneTree
const Net=preload("res://network.gd")

func _initialize(): call_deferred("run")
func check(ok:bool,description:String)->bool:
	if not ok:
		push_error("FAIL: "+description)
		quit(1)
		return false
	print("PASS: "+description)
	return true

func key(code:Key,pressed:bool,echo:bool=false):
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=pressed
	e.echo=echo
	Input.parse_input_event(e)

func settle():
	for i in range(3): await process_frame

func tap(code:Key):
	key(code,true)
	await settle()
	key(code,false)
	await settle()

func run():
	seed(230)
	var game=load("res://main.tscn").instantiate()
	var path:="user://a64_quickplant_"+str(OS.get_process_id())+".save"
	game.save_path=path
	root.add_child(game)
	await settle()
	game.set_process(false)
	game.atmosphere.enabled=false
	game.outbreak.enabled=false
	game.rail.scheduling_enabled=false
	game.menu.start_clicked()
	await settle()
	game.agent.position=Vector3(4,0,2)
	var before:int=game.stock
	var count:int=game.gems.size()
	key(KEY_SPACE,true)
	await settle()
	if not check(game.stock==before-1 and game.gems.size()==count+1,"Space plants exactly one crystal from a real key press"): return
	var gem:Node3D=game.gems[-1]
	if not check(gem.get_meta("planted") and gem.position.is_equal_approx(Vector3(4,0,2)),"Space plants at the agent's feet"): return
	game.agent.position=Vector3(12,0,3)
	key(KEY_SPACE,true,true)
	await settle()
	if not check(game.stock==before-1 and game.gems.size()==count+1,"Holding Space does not spend more crystals even after moving"): return
	key(KEY_SPACE,false)
	await settle()
	await tap(KEY_SPACE)
	if not check(game.stock==before-2 and game.gems.size()==count+2 and game.gems[-1].position.is_equal_approx(game.agent.position),"Pressing Space again plants at the new position"): return
	await tap(KEY_SPACE)
	if not check(game.stock==before-2 and game.gems.size()==count+2,"Planting too close to another crystal does not spend stock"): return
	game.agent.position=Vector3(1,0,4)
	if not check(game.request_click_route(Vector3(-9,0,5),true) and game.click_plant,"A mouse planting order can be queued"): return
	await tap(KEY_SPACE)
	if not check(game.stock==before-3 and game.gems[-1].position.is_equal_approx(Vector3(1,0,4)) and not game.click_plant and game.click_path.is_empty(),"Space cancels queued mouse planting and spends only once"): return
	game.agent.position=Vector3(-9,0,5)
	await tap(KEY_P)
	if not check(game.stock==before-4 and game.gems[-1].position.is_equal_approx(Vector3(-9,0,5)),"P remains an alternative planting key"): return
	game.agent.position=Vector3(-14,0,4)
	var saved_stock:int=game.stock
	var saved_count:int=game.gems.size()
	game.stock=0
	await tap(KEY_SPACE)
	if not check(game.stock==0 and game.gems.size()==saved_count,"Empty inventory cannot create a crystal"): return
	game.stock=saved_stock
	game.route_map.open_map()
	await settle()
	await tap(KEY_SPACE)
	if not check(game.route_map.visible and game.stock==saved_stock and game.gems.size()==saved_count,"Space does not plant while rail map is open"): return
	game.route_map.hide()
	game.ops_ui.open_journal()
	await settle()
	await tap(KEY_SPACE)
	if not check(game.ops_ui.is_open() and game.stock==saved_stock,"Space does not plant while journal is open"): return
	game.ops_ui.close_journal()
	game.menu.show_pause()
	await settle()
	await tap(KEY_SPACE)
	if not check(game.stock==saved_stock and game.gems.size()==saved_count,"Space does not plant from pause menu"): return
	if game.menu.visible: game.menu.close_menu()
	game.set_controls_expanded(true)
	if not check(game.controls_help.text.contains("Space / P") and game.controls_help.text.contains("Space · Skip"),"F1 help documents both context-sensitive actions"): return
	game.set_controls_expanded(false)
	if not check(game.save_campaign(true) and game.continue_campaign() and game.gems.size()==saved_count and game.stock==saved_stock,"Saved campaign keeps spacebar-planted crystals"): return
	if not check(game.request_travel(Net.neighbors(game.city)[0]),"Board train after planting"): return
	await tap(KEY_SPACE)
	if not check(game.travel_phase==-1 and game.stock==saved_stock and game.gems.size()==saved_count,"Space cannot plant during auto boarding"): return
	for i in range(400):
		if game.travel_phase!=-1: break
		game._process(.1)
	if not check(game.travel_phase==0,"Agent boards normally"): return
	await tap(KEY_SPACE)
	if not check(game.travel_phase==0 and game.stock==saved_stock,"Space cannot plant during departure"): return
	game._process(4.0)
	if not check(game.travel_phase==2 and game.journey.visible,"Train montage begins"): return
	key(KEY_SPACE,true)
	await settle()
	if not check(game.travel_phase==1 and game.stock==saved_stock and not game.journey.visible,"Space skips montage without spending inventory"): return
	game._process(2.0)
	if not check(not game.traveling and game.city==1 and game.gems.is_empty() and game.stock==saved_stock,"Arrival returns to normal gameplay without spawning crystals"): return
	key(KEY_SPACE,true,true)
	await settle()
	if not check(game.stock==saved_stock and game.gems.is_empty(),"Holding Space through arrival cannot plant unexpectedly"): return
	key(KEY_SPACE,false)
	await settle()
	await tap(KEY_SPACE)
	if not check(game.stock==saved_stock-1 and game.gems.size()==1,"A fresh Space press plants normally at the destination"): return
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("ALL SPACEBAR TESTS PASSED")
	quit()
