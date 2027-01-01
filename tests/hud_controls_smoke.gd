extends SceneTree
const Campaign=preload("res://campaign.gd")

func _initialize(): call_deferred("run")
func check(ok:bool,message:String)->bool:
	if not ok:
		push_error("FAIL: "+message)
		quit(1)
		return false
	print("PASS: "+message)
	return true

func key(code:Key,pressed:bool,echo:bool=false):
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=pressed
	e.echo=echo
	Input.parse_input_event(e)

func click(point:Vector2,pressed:bool):
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=pressed
	e.position=root.get_final_transform()*point
	e.global_position=e.position
	Input.parse_input_event(e)

func settle():
	for frame in range(4): await process_frame

func run():
	seed(171)
	var game=load("res://main.tscn").instantiate()
	var path:="user://a64_hud_smoke_"+str(OS.get_process_id())+".save"
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	game.save_path=path
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.atmosphere.enabled=false
	game.outbreak.enabled=false
	game.rail.scheduling_enabled=false
	game.menu.start_clicked()
	game._process(.016)
	await settle()
	if not check(game.hud_panel.visible and not game.controls_expanded and not game.controls_help.visible and game.controls_toggle.text=="Show controls [F1]","Campaign starts with compact mission HUD and clickable F1 hint"): return
	if not check(game.hud.text.contains("CRYSTALS") and game.hud.text.contains("INFECTED") and game.hud.text.contains("TRAIN:") and game.hud.text.contains("AREA:") and not game.hud.text.contains("Left-click / Arrows"),"Compact HUD retains live mission information without key-command list"): return
	var compact:Rect2=game.hud_panel.get_global_rect()
	key(KEY_F1,true)
	await settle()
	if not check(game.controls_expanded and game.controls_help.is_visible_in_tree() and game.controls_toggle.text=="Hide controls [F1]","F1 expands the full command reference"): return
	var expanded:Rect2=game.hud_panel.get_global_rect()
	if not check(expanded.size.y>compact.size.y+100 and Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(expanded),"Expanded help occupies more space but fits the configured viewport"): return
	key(KEY_F1,true,true)
	await settle()
	if not check(game.controls_expanded,"Holding F1 does not repeatedly toggle the panel"): return
	key(KEY_F1,false)
	await settle()
	key(KEY_F1,true)
	key(KEY_F1,false)
	await settle()
	var collapsed:Rect2=game.hud_panel.get_global_rect()
	print("HUD size expanded: ",expanded.size," / collapsed: ",collapsed.size)
	if not check(not game.controls_help.visible and collapsed.size.y<=compact.size.y+1 and collapsed.size.x<=compact.size.x+1,"Collapsing actually returns the background and hitbox to compact size"): return
	var freed:Vector2=expanded.end-Vector2(20,20)
	if not check(expanded.has_point(freed) and not collapsed.has_point(freed),"Previously covered playfield is outside the compact HUD mouse-capture rectangle"): return
	game.cancel_click_route()
	var button:Vector2=game.controls_toggle.get_global_rect().get_center()
	click(button,true)
	await settle()
	click(button,false)
	await settle()
	if not check(game.controls_expanded and game.click_path.is_empty() and not game.click_plant,"Clicking the button opens help without issuing a movement or plant order"): return
	button=game.controls_toggle.get_global_rect().get_center()
	click(button,true)
	await settle()
	click(button,false)
	await settle()
	if not check(not game.controls_expanded and game.click_path.is_empty(),"Clicking the same button collapses help without interfering with gameplay"): return
	var radar_enabled:bool=game.radar.enabled
	key(KEY_H,true)
	key(KEY_H,false)
	await settle()
	if not check(game.radar.enabled!=radar_enabled and not game.controls_expanded,"H still controls the radar independently"): return
	game.menu.show_pause()
	await settle()
	key(KEY_F1,true)
	key(KEY_F1,false)
	await settle()
	if not check(not game.controls_expanded and not game.hud_panel.visible,"F1 never opens help above the pause menu"): return
	game.menu.close_menu()
	if not check(game.hud_panel.visible and not game.controls_help.visible,"Resuming preserves the compact HUD"): return
	game.ops_ui.open_journal()
	await settle()
	key(KEY_F1,true)
	key(KEY_F1,false)
	await settle()
	if not check(game.ops_ui.is_open() and not game.controls_expanded and not game.hud_panel.visible,"Journal keeps the controls panel hidden"): return
	game.ops_ui.close_journal()
	game.route_map.open_map()
	await settle()
	key(KEY_F1,true)
	key(KEY_F1,false)
	await settle()
	if not check(game.route_map.visible and not game.controls_expanded,"Map navigation ignores F1"): return
	game.route_map.hide()
	game.set_controls_expanded(true)
	if not check(game.save_campaign(true) and game.saved_campaign().get("controls_expanded")==true,"F2/autosave persist the expanded setting"): return
	game.set_controls_expanded(false)
	if not check(game.continue_campaign() and game.controls_expanded and game.controls_help.visible,"Continue restores the saved setting"): return
	var saved:Dictionary=game.saved_campaign()
	saved["controls_expanded"]="bad"
	if not check(not Campaign.valid_state(saved),"Save validator rejects invalid UI preference"): return
	saved.erase("controls_expanded")
	if not check(Campaign.valid_state(saved) and Campaign.write(path,saved) and game.continue_campaign() and not game.controls_expanded,"Alpha 1.7 saves without preference remain compatible and default compact"): return
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	print("ALL HUD CONTROLS TESTS PASSED")
	quit(0)
