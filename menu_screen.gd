extends Control
const Campaign = preload("res://campaign.gd")
const INK=Color("#eaf2fa")
const MUTED=Color("#a5b8cd")
const CYAN=Color("#6fe7f5")
const PURPLE=Color("#caa1fa")
var game:Node
var title_mode:=true
var selected_difficulty:=1
var selected_endless:=false
var mission_type_button:Button
var confirm_new:=false
var message:Label
var mode_description:Label
var launch_button:Button
var continue_button:Button
var save_button:Button
var difficulty_buttons:Array[Button]=[]
var slot_picker:OptionButton
var graphics_button:Button
var resolution_button:Button

func _ready():
	mouse_filter=Control.MOUSE_FILTER_STOP
	hide()

func box_style(bg:Color,border:Color,radius:int=9)->StyleBoxFlat:
	var skin:=StyleBoxFlat.new()
	skin.bg_color=bg
	skin.border_color=border
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(radius)
	skin.content_margin_left=18
	skin.content_margin_right=18
	skin.content_margin_top=12
	skin.content_margin_bottom=12
	return skin

func label(parent:Control, value:String, font_size:int, color:Color=INK, wrap:bool=false)->Label:
	var node:=Label.new()
	node.text=value
	node.add_theme_font_size_override("font_size",font_size)
	node.add_theme_color_override("font_color",color)
	if wrap: node.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(node)
	return node

func action(parent:Control,value:String,callback:Callable,primary:bool=false)->Button:
	var node:=Button.new()
	node.text=value
	node.custom_minimum_size=Vector2(0,65)
	node.add_theme_font_size_override("font_size",25)
	node.add_theme_color_override("font_color",INK)
	node.add_theme_color_override("font_hover_color",Color.WHITE)
	node.add_theme_color_override("font_pressed_color",Color.WHITE)
	node.add_theme_color_override("font_disabled_color",Color("#72889c"))
	node.add_theme_stylebox_override("normal",box_style(Color("#21596a") if primary else Color("#1b3046"),CYAN if primary else Color("#38546d")))
	node.add_theme_stylebox_override("hover",box_style(Color("#327b8a") if primary else Color("#2b4862"),CYAN))
	node.add_theme_stylebox_override("pressed",box_style(Color("#294656"),CYAN))
	node.add_theme_stylebox_override("disabled",box_style(Color("#132232"),Color("#263d51")))
	node.add_theme_stylebox_override("focus",box_style(Color(0,0,0,0),PURPLE))
	parent.add_child(node)
	node.pressed.connect(callback)
	return node

func show_title():
	title_mode=true
	confirm_new=false
	selected_difficulty=1
	selected_endless=false
	rebuild()
	show()
	game.hud_panel.hide()
	if continue_button.disabled: launch_button.grab_focus()
	else: continue_button.grab_focus()

func show_pause():
	title_mode=false
	confirm_new=false
	rebuild()
	show()
	game.hud_panel.hide()
	game.audio.pause_journey(true)
	launch_button.grab_focus()

func close_menu():
	hide()
	game.audio.pause_journey(game.travel_phase==2 and game.journey.cabin_active)
	if game.travel_phase!=2: game.hud_panel.show()

func rebuild():
	for child in get_children():
		remove_child(child)
		child.queue_free()
	difficulty_buttons.clear()
	var dim:=ColorRect.new()
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color=Color("#060b15cf")
	dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var center:=CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	center.add_child(panel)
	panel.custom_minimum_size=Vector2(1490,850)
	var style:=box_style(Color("#0e1929f5"),Color("#655083"),16)
	style.content_margin_left=48
	style.content_margin_right=48
	style.content_margin_top=40
	style.content_margin_bottom=40
	panel.add_theme_stylebox_override("panel",style)
	var columns:=HBoxContainer.new()
	columns.add_theme_constant_override("separation",55)
	panel.add_child(columns)
	var left:=VBoxContainer.new()
	left.custom_minimum_size.x=660
	left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation",15)
	columns.add_child(left)
	label(left,"AGENT 64",70,CYAN)
	label(left,"THE FUZZ OUTBREAK",32,PURPLE)
	label(left,"ALPHA 2.3  /  QUICK PLANT",19,MUTED)
	var line:=HSeparator.new()
	left.add_child(line)
	label(left,"MISSION BRIEFING" if title_mode else "CAMPAIGN STATUS",27,INK)
	if title_mode:
		label(left,"A strange energy outbreak is spreading through the rail network. Begin in Detroit, grow scarce crystals, and restore infected citizens. Infections can spread by rail even while you are in another city.",26,INK,true)
		label(left,"Campaign: neutralize the New York source and secure the network. Endless: successive sources appear in new cities after each victory.",25,MUTED,true)
	else:
		label(left,"%s  •  %s difficulty"%[game.cities[game.city],Campaign.MODES[game.difficulty]["name"]],29,CYAN,true)
		label(left,"%d of %d cities secured  /  %d citizens cured"%[game.secured_count(),game.cities.size(),game.cured],26,INK,true)
		label(left,"%d crystals in reserve  •  FuzzBomb %s"%[game.stock,"disabled" if game.bomb_disabled else "active"],25,MUTED,true)
		if game.outbreak.state["endless"]: label(left,"ENDLESS  •  WAVE %d   |   %d neutralized"%[int(game.outbreak.state["defeated"])+1,int(game.outbreak.state["defeated"])],23,PURPLE,true)
		if game.traveling: label(left,"Train in transit — resume before saving.",23,PURPLE,true)
	var spacer:=Control.new()
	spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL
	left.add_child(spacer)
	var graphics_row:=HBoxContainer.new()
	left.add_child(graphics_row)
	graphics_row.add_theme_constant_override("separation",8)
	graphics_button=action(graphics_row,game.graphics.preset_text(),change_graphics)
	resolution_button=action(graphics_row,game.graphics.resolution_text(),change_resolution)
	for b in [graphics_button,resolution_button]:
		b.custom_minimum_size=Vector2(0,51)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size",18)
	label(left,"Low: shadows off, lighter rain, no street traffic.",19,MUTED,true)
	label(left,"ARROWS  Move     SHIFT + Move  Guide crowd",23,CYAN,true)
	label(left,"N  Map    T  Train    F1  Controls    F2  Save",21,MUTED,true)
	var right:=VBoxContainer.new()
	right.custom_minimum_size.x=590
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation",14)
	columns.add_child(right)
	if title_mode:
		var summary:Dictionary=game.saved_campaign()
		slot_picker=OptionButton.new()
		slot_picker.custom_minimum_size=Vector2(0,48)
		slot_picker.add_theme_font_size_override("font_size",22)
		for i in range(game.SAVE_SLOTS):
			slot_picker.add_item("SAVE SLOT %d%s"%[i+1," (Legacy)" if i==0 else ""],i)
		slot_picker.select(game.save_slot)
		slot_picker.item_selected.connect(change_slot)
		right.add_child(slot_picker)
		label(right,"SELECT DIFFICULTY",24,MUTED)
		var group:=ButtonGroup.new()
		var modes:=HBoxContainer.new()
		modes.add_theme_constant_override("separation",7)
		right.add_child(modes)
		for i in range(Campaign.MODES.size()):
			var pick:=action(modes,String(Campaign.MODES[i]["name"]),func(): choose_mode(i))
			pick.custom_minimum_size=Vector2(0,58)
			pick.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			pick.add_theme_font_size_override("font_size",19)
			pick.toggle_mode=true
			pick.button_group=group
			pick.set_pressed_no_signal(i==selected_difficulty)
			difficulty_buttons.append(pick)
		mode_description=label(right,"",21,MUTED,true)
		mode_description.custom_minimum_size.y=78
		choose_mode(selected_difficulty)
		mission_type_button=action(right,"MODE: CAMPAIGN  [Change]",toggle_mission_type)
		mission_type_button.custom_minimum_size.y=58
		mission_type_button.add_theme_font_size_override("font_size",22)
		launch_button=action(right,"START NEW MISSION",start_clicked,true)
		continue_button=action(right,"CONTINUE SAVED MISSION",continue_clicked)
		continue_button.disabled=summary.is_empty()
		label(right,"No saved campaign yet." if summary.is_empty() else "%s  •  %s  •  %d crystals"%[NetName(summary["city"]),"ENDLESS" if summary.get("outbreak",{}).get("endless",false) else Campaign.MODES[summary["difficulty"]]["name"],summary["stock"]],21,MUTED,true)
		action(right,"EXIT GAME",func(): get_tree().quit())
	else:
		label(right,"MISSION PAUSED · SLOT %d"%(game.save_slot+1),28,MUTED)
		launch_button=action(right,"RESUME MISSION",close_menu,true)
		save_button=action(right,"SAVE CAMPAIGN",save_clicked)
		save_button.disabled=game.traveling
		var title_button:=action(right,"SAVE & RETURN TO TITLE",title_clicked)
		title_button.disabled=game.traveling
		var exit_button:=action(right,"SAVE & EXIT GAME",exit_clicked)
		exit_button.disabled=game.traveling
		label(right,"Autosaves after each train arrival. F2 saves whenever you are in a station.",21,MUTED,true)
	message=label(right,"",21,PURPLE,true)
	message.custom_minimum_size.y=56

func change_slot(index:int):
	if not game.select_save_slot(index): return
	confirm_new=false
	rebuild()
	mission_type_button.text="MODE: ENDLESS  [Change]" if selected_endless else "MODE: CAMPAIGN  [Change]"
	slot_picker.grab_focus()

func change_graphics():
	game.graphics.cycle_preset()
	graphics_button.text=game.graphics.preset_text()

func change_resolution():
	game.graphics.cycle_resolution()
	resolution_button.text=game.graphics.resolution_text()

func NetName(id:int)->String:
	return game.cities[id]

func choose_mode(id:int):
	selected_difficulty=clampi(id,0,2)
	var mode:Dictionary=Campaign.MODES[selected_difficulty]
	if is_instance_valid(mode_description):
		mode_description.text="%s\nStart: %d crystals   •   Cure: %d   •   FuzzBomb: %d"%[mode["description"],mode["stock"],mode["cure"],mode["bomb"]]

func toggle_mission_type():
	selected_endless=not selected_endless
	mission_type_button.text="MODE: ENDLESS  [Change]" if selected_endless else "MODE: CAMPAIGN  [Change]"
	confirm_new=false
	launch_button.text="START NEW MISSION"
	message.text="Successive outbreak sources, rising costs and rewards." if selected_endless else "One source, followed by nationwide cleanup."

func start_clicked():
	if not game.saved_campaign().is_empty() and not confirm_new:
		confirm_new=true
		launch_button.text="CONFIRM NEW MISSION"
		message.text="Starting again replaces only slot %d. Click once more to confirm."%(game.save_slot+1)
		return
	game.start_campaign(selected_difficulty,selected_endless)
	close_menu()

func continue_clicked():
	if game.continue_campaign():
		close_menu()
	else:
		message.text="The save could not be loaded. The previous valid backup was also unavailable."
		continue_button.disabled=true

func save_clicked():
	message.text="Campaign saved." if game.save_campaign(false) else "Save failed. Your previous valid save was preserved."

func title_clicked():
	if game.save_campaign(false):
		game.session_active=false
		show_title()
	else:
		message.text="Save failed. Resume or try saving again."

func exit_clicked():
	if game.save_campaign(false):
		get_tree().quit()
	else:
		message.text="Save failed. Resume or try saving again."
