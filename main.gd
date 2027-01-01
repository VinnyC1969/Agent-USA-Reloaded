extends Node3D
var agent: Node3D
var camera: Camera3D
var hud: Label
var stock := 8
var people: Array[Node3D] = []
var gems: Array[Node3D] = []
var elapsed := 0.0
var angle := 0.78
var zoom := 34.0
var sim_timer := 0.0
var cured := 0
var city := 0
const Net = preload("res://network.gd")
const Campaign = preload("res://campaign.gd")
const Layout = preload("res://station_layout.gd")
var layout = Layout.new()
var difficulty:=1
var session_active:=false
var menu: Control
var save_path:=Campaign.DEFAULT_FILE
var save_base:=Campaign.DEFAULT_FILE
var save_slot:=0
const SAVE_SLOTS:=3
const Containment=preload("res://containment.gd")
var containment
const GraphicsSettings=preload("res://graphics_settings.gd")
var graphics
var local_service:=false
var cities:Array[String] = []
var city_states:Dictionary = {}
var route_map:Control
var travel_to := -1
var travel_route:Array[int]=[]
var boarding_path:Array[Vector3]=[]
var boarding_door:Node3D
var boarding_door_closed:=0.0
var boarding_door_open:=0.0
const BOARD_SPEED:=7.5
const MOVE_SPEED:=4.0
const BAIT_RANGE:=6.5
const BAIT_REACH:=.60
const BAIT_SPEED:=.90
var click_path:Array[Vector3]=[]
var click_target:=Vector3.ZERO
var click_plant:=false
var click_marker:Node3D
var click_marker_label:Label3D
var click_marker_ring:MeshInstance3D
var click_trail:Node3D
var radar:Control
const Operations=preload("res://operations.gd")
var ops
var ops_ui:Control
const District=preload("res://district.gd")
var district
const Downtown=preload("res://downtown.gd")
var downtown
const Atmosphere=preload("res://atmosphere.gd")
var atmosphere
const RailService=preload("res://rail_service.gd")
var rail
const Outbreak=preload("res://outbreak_network.gd")
var outbreak
const HEALTHY_BAIT_RANGE:=4.8
var journey:Control
const JOURNEY_SECONDS:=10.0
var nationwide_won := false
var banner: Label3D
var storm := false
var weather_env: WorldEnvironment
var weather_sun: DirectionalLight3D
var rain: GPUParticles3D
var paving: Array[MeshInstance3D] = []
var fuzzbomb: Node3D
var bomb_core: MeshInstance3D
var bomb_timer := 0.0
var bomb_disabled := false
var art = preload("res://visuals.gd").new()
var station_root: Node3D
const Cityscape = preload("res://cityscape.gd")
var cityscape_root:Node3D
var scenery
var train_root: Node3D
var local_train_root: Node3D
var express_root: Node3D
const EXPRESS_OFFSET:=5.4
const EXPRESS_CROSS_X:=17.5
var hud_panel: PanelContainer
var controls_help: Label
var controls_toggle: Button
var controls_expanded := false
const CONTROLS_HELP := "Left-click / Arrows · Move      Space / P · Plant here\nRight-click · Plant there      C · Cure\nShift + move · Push passengers\nT · Train      N · Map      H · Radar      J · Journal\nQ/E · Rotate      Wheel · Zoom      R · Rain      Y · Lighting\nG · Interact      K · Medkit      F · Disable FuzzBomb\nX/Z · Hotel locker   L (map) · Rail service\nM · Sound      F2 · Save      Esc · Pause\nDuring travel: I · Interior      Space · Skip"
var game_won := false
var audio: Node
var travel_elapsed := 0.0
var traveling := false
var travel_phase := 0
var travel_from := 0
var travel_saved_angle := 0.78
var travel_saved_zoom := 34.0
var fade: ColorRect
var travel_label: Label
const DEPARTURE_SECONDS := 4.0
const ARRIVAL_SECONDS := 2.0
var status := "Contain the outbreak, or press T to board a train."
func mat(c: Color, glow := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	if glow:
		m.emission_enabled = true
		m.emission = c
	return m
func box(parent: Node3D, p: Vector3, s: Vector3, c: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = s
	n.mesh = mesh
	n.material_override = mat(c)
	parent.add_child(n)
	n.position = p
	return n
func human(p: Vector3, infected: bool, hero := false, appearance:int=-1) -> Node3D:
	var n: Node3D = art.person(self,p,hero,infected,city*31+people.size() if appearance<0 else appearance)
	n.set_meta("commuter",false)
	n.set_meta("attract_after",0.0)
	n.set_meta("infected",infected)
	n.set_meta("immune",false)
	n.set_meta("heading",randf()*TAU)
	var aura := OmniLight3D.new()
	aura.name = "FuzzGlow"
	aura.light_color = Color("b34dff")
	aura.light_energy = 1.8
	aura.omni_range = 2.5
	aura.position.y = 1.0
	aura.visible = infected
	n.add_child(aura)
	return n
func crystal(p: Vector3, planted: bool = false):
	var n := Node3D.new()
	add_child(n)
	n.position = p
	var cyan = art.material(Color("55dff7"),.28,.18,null,true)
	var blue = art.material(Color("2296c9"),.35,.20,null,true)
	var visual:=Node3D.new()
	visual.name="CrystalBody"
	n.add_child(visual)
	visual.position.y=.095 if layout.in_hall(p) else .01
	var seed:=art.ellipsoid(visual,Vector3(0,.15,0),Vector3(.29,.29,.29),cyan)
	seed.name="Seed"
	var sprouts:=Node3D.new()
	sprouts.name="Sprouts"
	visual.add_child(sprouts)
	var full:=Node3D.new()
	full.name="FullSpikes"
	visual.add_child(full)
	for i in range(5):
		var group:Node3D=sprouts if i<3 else full
		var a := float(i)*TAU/5.0
		var dx := cos(a)*.24
		var dz := sin(a)*.24
		var h := .30+float(i%3)*.17
		var shaft = art.cyl(group,Vector3(dx,h*.46,dz),.09,.09,h,cyan if i%2==0 else blue,6)
		shaft.rotation.z = cos(a)*.19
		shaft.rotation.x = sin(a)*.19
		var tip = art.cyl(group,Vector3(dx,h*.96,dz),0,.09,.18,cyan,6)
		tip.rotation = shaft.rotation
	var halo:=TorusMesh.new()
	halo.inner_radius=.34
	halo.outer_radius=.39
	var ring:=art.piece(visual,Vector3(0,.025,0),halo,art.material(Color("f4bd64") if planted else Color("55dff7"),.6,0,null,true))
	ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var orbit:=Node3D.new()
	orbit.name="MatureOrbit"
	visual.add_child(orbit)
	for side in [-1,1]:
		var spark:=art.ellipsoid(orbit,Vector3(side*.43,.55,0),Vector3(.12,.18,.12),cyan)
		spark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orbit.hide()
	n.set_meta("born",elapsed)
	n.set_meta("planted",planted)
	n.set_meta("ready",not planted)
	gems.append(n)
	update_crystal_visual(n,0.0)

func update_crystal_visual(n:Node3D,delta:float):
	var age:=maxf(0.0,elapsed-float(n.get_meta("born")))
	var planted:bool=n.get_meta("planted")
	var stage:=2 if not planted or age>=10.0 else (1 if age>=3.0 else 0)
	n.set_meta("stage",stage)
	var body:Node3D=n.get_node("CrystalBody")
	body.get_node("Seed").visible=stage==0
	body.get_node("Sprouts").visible=stage>=1
	body.get_node("FullSpikes").visible=stage>=2
	var growth:=minf(1.8,(.62 if planted else 1.0)+age*.042)
	body.scale=Vector3.ONE*growth*(1.0+.035*sin(elapsed*3.5))
	body.rotation.y+=delta*.65
	var orbit:Node3D=body.get_node("MatureOrbit")
	orbit.visible=planted and stage==2
	orbit.rotation.y-=delta*2.1

func _ready():
	save_base=save_path
	containment=Containment.new(self)
	graphics=GraphicsSettings.new(self)
	if save_base!=Campaign.DEFAULT_FILE: graphics.path=save_base+".graphics"
	graphics.load_settings()
	ops=Operations.new(self)
	district=District.new(self)
	downtown=Downtown.new(self)
	atmosphere=Atmosphere.new(self)
	rail=RailService.new(self)
	outbreak=Outbreak.new(self)
	scenery=Cityscape.new(art)
	for row in Net.CITIES:
		cities.append(row["name"])
	var env := WorldEnvironment.new()
	weather_env = env
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("35465c")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c0d6ed")
	env.environment.ambient_light_energy = .65
	add_child(env)
	var sun := DirectionalLight3D.new()
	weather_sun = sun
	add_child(sun)
	sun.rotation_degrees = Vector3(-55,-35,0)
	sun.shadow_enabled = true
	sun.light_color = Color("ffe0b8")
	sun.light_energy = 1.3
	box(self,Vector3(0,-.2,-1),Vector3(44,.4,32),Color("777b7d"))
	var paving_material:=art.material(Color.WHITE,.8,0,art.texture_from_png("res://textures/pavers.png",Color("80817b")))
	for x in range(-21,22,2):
		for z in range(-16,15,2):
			if Layout.HALL.has_point(Vector2(x,z)) and Layout.HALL.has_point(Vector2(x+.94,z+.94)) and Layout.HALL.has_point(Vector2(x-.94,z-.94)): continue
			paving.append(art.box(self,Vector3(x,.005,z),Vector3(1.96,.02,1.96),paving_material))
	build_city_visuals()
	# Contrasting platform-edge safety markings, rails, sleepers, ballast.
	box(self,Vector3(0,.027,9.0),Vector3(31,.035,.17),Color("d9ab42"))
	for x in range(-15,16,2):
		box(self,Vector3(x,.026,8.77),Vector3(1.45,.032,.035),Color("ded9bf"))
	box(self,Vector3(0,.015,10.75),Vector3(31,.06,3.0),Color("56535a"))
	for z in [10.0,11.5]:
		box(self,Vector3(0,.1,z),Vector3(31,.12,.12),Color("a8adb0"))
	for x in range(-15,16):
		box(self,Vector3(x,.03,10.75),Vector3(.25,.1,2.1),Color("504438"))
	# Platform furnishings and architectural trim.
	for x in range(-13,14,4):
		for slat in range(4):
			box(self,Vector3(x,.49,7.91+slat*.13),Vector3(1.6,.075,.105),Color("775943"))
		for slat in range(3):
			box(self,Vector3(x,.68+slat*.13,8.35),Vector3(1.6,.105,.065),Color("775943"))
		for dx in [-.65,.65]:
			box(self,Vector3(x+dx,.72,8.32),Vector3(.07,.56,.07),Color("30383d"))
		for dx in [-.6,.6]:
			box(self,Vector3(x+dx,.23,8.1),Vector3(.12,.46,.45),Color("30383d"))
		box(self,Vector3(x,1.7,7.3),Vector3(.12,3.4,.12),Color("30383d"))
		box(self,Vector3(x,3.4,7.3),Vector3(.58,.07,.58),Color("30383d"))
		art.box(self,Vector3(x,3.29,7.3),Vector3(.42,.18,.42),art.material(Color("ffe0ac"),.6,0,null,true))
		var lamp := OmniLight3D.new()
		add_child(lamp)
		lamp.position = Vector3(x,3.25,7.3)
		lamp.light_color = Color("ffd6a0")
		lamp.light_energy = .8
		lamp.omni_range = 5
	agent = human(Vector3(-9,0,5),false,true)
	load_city_state()
	camera = Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	setup_click_marker()
	var layer := CanvasLayer.new()
	add_child(layer)
	hud_panel = PanelContainer.new()
	layer.add_child(hud_panel)
	hud_panel.position = Vector2(22,22)
	var skin := StyleBoxFlat.new()
	skin.bg_color = Color("#101b29ec")
	skin.border_color = Color("#56657c")
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(9)
	skin.content_margin_left = 22
	skin.content_margin_right = 22
	skin.content_margin_top = 14
	skin.content_margin_bottom = 14
	hud_panel.add_theme_stylebox_override("panel",skin)
	var hud_stack := VBoxContainer.new()
	hud_stack.add_theme_constant_override("separation",8)
	hud_panel.add_child(hud_stack)
	hud = Label.new()
	hud_stack.add_child(hud)
	hud.add_theme_font_size_override("font_size",21)
	hud.add_theme_color_override("font_color",Color("#e9eff7"))
	hud.add_theme_color_override("font_shadow_color",Color.BLACK)
	hud.add_theme_constant_override("shadow_offset_x",2)
	hud.add_theme_constant_override("shadow_offset_y",2)
	controls_toggle = Button.new()
	controls_toggle.focus_mode = Control.FOCUS_NONE
	controls_toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	controls_toggle.add_theme_font_size_override("font_size",18)
	controls_toggle.add_theme_color_override("font_color",Color("#b8e9f5"))
	controls_toggle.tooltip_text = "F1 also shows or hides the command reference."
	controls_toggle.pressed.connect(toggle_controls_help)
	hud_stack.add_child(controls_toggle)
	controls_help = Label.new()
	controls_help.text = CONTROLS_HELP
	controls_help.add_theme_font_size_override("font_size",18)
	controls_help.add_theme_color_override("font_color",Color("#c1d5e6"))
	hud_stack.add_child(controls_help)
	set_controls_expanded(false)
	# Audio feedback and the travel overlay are independent of asset imports.
	audio = preload("res://audio_manager.gd").new()
	add_child(audio)
	fade = ColorRect.new()
	layer.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0.02,0.035,0.06,0.0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var centered := CenterContainer.new()
	layer.add_child(centered)
	centered.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centered.mouse_filter = Control.MOUSE_FILTER_IGNORE
	travel_label = Label.new()
	centered.add_child(travel_label)
	travel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	travel_label.add_theme_font_size_override("font_size",36)
	travel_label.add_theme_color_override("font_color",Color("eaf5ff"))
	travel_label.add_theme_color_override("font_shadow_color",Color.BLACK)
	travel_label.add_theme_constant_override("shadow_offset_x",2)
	travel_label.add_theme_constant_override("shadow_offset_y",2)
	travel_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	travel_label.hide()
	route_map = preload("res://rail_map.gd").new()
	route_map.game = self
	layer.add_child(route_map)
	route_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	radar=preload("res://infection_radar.gd").new()
	radar.game=self
	layer.add_child(radar)
	radar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	radar.offset_left=-354
	radar.offset_right=-22
	radar.offset_top=22
	radar.offset_bottom=412
	ops_ui=preload("res://field_ops_ui.gd").new()
	ops_ui.game=self
	layer.add_child(ops_ui)
	ops_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	journey=preload("res://journey.gd").new()
	journey.game=self
	layer.add_child(journey)
	journey.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	setup_rain()
	graphics.apply()
	graphics.apply_window()
	update_camera()
	spawn_fuzzbomb()
	menu=preload("res://menu_screen.gd").new()
	menu.game=self
	layer.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.show_title()

# Resize the entire panel, not merely the label, to release the covered
# playfield and its GUI mouse-capture area immediately after the layout pass.
func set_controls_expanded(value:bool) -> void:
	controls_expanded=value
	controls_help.visible=value
	controls_toggle.text="Hide controls [F1]" if value else "Show controls [F1]"
	hud_panel.call_deferred("reset_size")

func toggle_controls_help() -> void:
	set_controls_expanded(not controls_expanded)

func mode_rules() -> Dictionary:
	return Campaign.MODES[difficulty]

func source_city()->int:
	return int(outbreak.state["source"])

func bomb_cost()->int:
	var cost:int=mode_rules()["bomb"]
	if outbreak.state["endless"]: cost+=mini(24,int(outbreak.state["defeated"])*2)
	return cost

func pulse_interval()->float:
	return float(mode_rules()["pulse"])*(maxf(.50,1.0-float(outbreak.state["defeated"])*.045) if outbreak.state["endless"] else 1.0)

func pulse_radius()->float:
	return 5.0+(minf(3.0,float(outbreak.state["defeated"])*.22) if outbreak.state["endless"] else 0.0)

func initial_infected(id:int) -> int:
	if not id in outbreak.state["seeds"]: return 0
	return clampi(int(Net.CITIES[id]["infected"])+int(mode_rules()["extra"]),1,int(Net.CITIES[id]["people"]))

func clear_local_world():
	for n in people:
		remove_child(n)
		n.queue_free()
	people.clear()
	for n in gems:
		remove_child(n)
		n.queue_free()
	gems.clear()
	if is_instance_valid(fuzzbomb):
		remove_child(fuzzbomb)
		fuzzbomb.queue_free()
	fuzzbomb=null
	bomb_core=null
	boarding_door=null

func reset_transit():
	release_express()
	if is_instance_valid(journey): journey.stop()
	if is_instance_valid(audio): audio.end_journey()
	if is_instance_valid(ops_ui): ops_ui.close_journal()
	cancel_click_route()
	traveling=false
	travel_phase=0
	travel_elapsed=0.0
	travel_to=-1
	travel_route.clear()
	boarding_path.clear()
	boarding_door=null
	route_map.hide()
	fade.color.a=0.0
	travel_label.hide()
	agent.show()

func start_campaign(mode:int,endless:bool=false):
	reset_transit()
	clear_local_world()
	difficulty=clampi(mode,0,2)
	session_active=true
	city=0
	city_states.clear()
	ops.reset()
	containment.restore(Containment.defaults())
	local_service=false
	district.restore(District.defaults())
	rail.restore(RailService.defaults())
	outbreak.reset(endless)
	stock=int(mode_rules()["stock"])
	cured=0
	elapsed=0.0
	sim_timer=0.0
	bomb_disabled=false
	bomb_timer=0.0
	game_won=false
	nationwide_won=false
	agent.position=Vector3(-9,0,5)
	agent.rotation.y=0.0
	angle=.78
	zoom=34.0
	atmosphere.restore(Atmosphere.defaults())
	if storm: set_weather(false)
	build_city_visuals()
	load_city_state()
	route_map.choose(1)
	update_camera()
	status="Left-click to move. Space to plant here; right-click to plant there."
	save_campaign(true)

func select_save_slot(index:int)->bool:
	if session_active or traveling or index<0 or index>=SAVE_SLOTS: return false
	save_slot=index
	save_path=save_base if index==0 else save_base+".slot"+str(index+1)
	return true

func saved_campaign() -> Dictionary:
	return Campaign.read(save_path)

func save_campaign(quiet:bool=false) -> bool:
	if not session_active or traveling:
		if not quiet: status="Save unavailable until you arrive at a station."
		return false
	snapshot_city()
	var data:Dictionary={
		"magic":Campaign.MAGIC,"version":Campaign.VERSION,
		"city":city,"difficulty":difficulty,"stock":stock,"cured":cured,
		"elapsed":elapsed,"angle":angle,"zoom":zoom,"position":agent.position,
		"rotation":agent.rotation.y,"bomb_timer":bomb_timer,
		"selected":route_map.selected,"storm":storm,"muted":audio.muted,
		"controls_expanded":controls_expanded,
		"bomb_disabled":bomb_disabled,"game_won":game_won,"nationwide_won":nationwide_won,
		"states":city_states.duplicate(true),"operations":ops.snapshot(),"district":district.snapshot(),"rail":rail.snapshot(),"outbreak":outbreak.snapshot(),"atmosphere":atmosphere.snapshot(),"containment":containment.snapshot(),"local_service":local_service
	}
	var ok:=Campaign.write(save_path,data)
	if not quiet: status="Campaign saved." if ok else "Save failed. Previous valid save retained."
	elif not ok: status="Autosave failed. Use F2 to try again."
	return ok

func continue_campaign() -> bool:
	var data:=saved_campaign()
	if data.is_empty(): return false
	reset_transit()
	clear_local_world()
	session_active=true
	difficulty=data["difficulty"]
	city=data["city"]
	stock=data["stock"]
	cured=data["cured"]
	elapsed=float(data["elapsed"])
	sim_timer=0.0
	bomb_disabled=data["bomb_disabled"]
	bomb_timer=float(data["bomb_timer"])
	game_won=data["game_won"]
	nationwide_won=data["nationwide_won"] and data["states"].size()==Net.CITIES.size()
	city_states=data["states"].duplicate(true)
	ops.restore(data.get("operations",Operations.defaults()))
	containment.restore(data.get("containment",Containment.defaults()))
	local_service=data.get("local_service",false)
	district.restore(data.get("district",District.defaults()))
	rail.restore(data.get("rail",RailService.defaults()))
	outbreak.restore(data.get("outbreak",Outbreak.defaults()))
	angle=float(data["angle"])
	zoom=float(data["zoom"])
	agent.position=layout.safe_position(data["position"])
	agent.rotation.y=float(data["rotation"])
	atmosphere.restore(data.get("atmosphere",Atmosphere.defaults()))
	if storm!=bool(data["storm"]): set_weather(data["storm"])
	audio.set_muted(data["muted"])
	set_controls_expanded(data.get("controls_expanded",false))
	build_city_visuals()
	load_city_state()
	spawn_fuzzbomb()
	route_map.choose(data["selected"])
	if route_map.selected==city:
		route_map.choose(Net.neighbors(city)[0])
	update_camera()
	rail.arrival_ready()
	status="Saved campaign restored in "+cities[city]+"."
	return true

func _process(delta):
	if is_instance_valid(menu) and menu.visible:
		audio.pause_journey(true)
		return
	audio.pause_journey(traveling and travel_phase==2 and journey.cabin_active)
	if not session_active: return
	if traveling:
		if travel_phase==2 and not journey.cabin_active:
			containment.tick(delta)
			outbreak.tick(delta)
		update_travel(delta)
		return
	if route_map.visible or (is_instance_valid(ops_ui) and ops_ui.is_open()):
		return
	elapsed += delta
	containment.tick(delta)
	atmosphere.tick(delta)
	downtown.animate(elapsed,delta)
	if is_instance_valid(rain): rain.position.x=agent.position.x
	rail.tick(delta)
	outbreak.tick(delta)
	move_agent(delta)
	ops.animate(elapsed)
	if is_instance_valid(cityscape_root) and graphics.preset!=0: scenery.animate_traffic(cityscape_root,delta)
	update_fuzzbomb(delta)
	sim_timer += delta
	if sim_timer >= 1.0:
		sim_timer = 0.0
		for n in people:
			if randf() < .35:
				n.set_meta("heading",randf()*TAU)
			if n.get_meta("infected"):
				for other in people:
					if not other.get_meta("infected") and not other.get_meta("immune") and n.position.distance_to(other.position)<1.4 and layout.line_clear(n.position,other.position) and randf()<float(mode_rules()["spread"]):
						other.set_meta("infected",true)
						art.set_infected(other,true)
						other.get_node("FuzzGlow").visible = true
						status = "Warning: infection spreading!"
						audio.play("alert")
	# Both susceptible and infected citizens seek exposed planted clusters.
	# Natural deposits are protected player supplies, and immune cured citizens
	# no longer compete for doses.
	var baits:Array[Node3D]=[]
	for gem in gems:
		if gem.get_meta("planted") and elapsed-float(gem.get_meta("born"))>=.35:
			baits.append(gem)
	for n:Node3D in people.duplicate():
		if rail.special_first(n) and rail.step_special(n,delta): continue
		if not n.get_meta("immune") and elapsed>=float(n.get_meta("attract_after",0)) and follow_bait(n,baits,delta):
			rail.cancel_for_lure(n)
			continue
		if rail.step_special(n,delta): continue
		var heading:=float(n.get_meta("heading"))
		var pace:=.65
		if n.get_meta("infected"):
			pace=.54+float(int(n.get_meta("appearance",0))%5)*.08
			if outbreak.enabled and elapsed>=float(n.get_meta("attract_after",0)):
				var nearest:Node3D=null
				var best:=4.2
				for other in people:
					if other.get_meta("infected") or other.get_meta("immune"): continue
					var distance:float=n.position.distance_to(other.position)
					if distance<best and layout.line_clear(n.position,other.position):
						nearest=other
						best=distance
				if nearest!=null:
					var direction:Vector3=nearest.position-n.position
					heading=atan2(direction.x,direction.z)
					pace=1.02
					if best<.72: pace=0.0
		var target:=n.position+Vector3(sin(heading),0,cos(heading))*minf(delta,.25)*pace
		var can_move:bool=layout.line_clear(n.position,target)
		if can_move:
			n.position=target
			n.rotation.y=heading+PI
		else:
			n.set_meta("heading",heading+PI*.6+randf()*.7)
		art.animate_person(n,elapsed+heading,can_move and pace>.001,delta,pace)
	for n in gems: update_crystal_visual(n,delta)
	containment.update_visuals()
	containment.update_preview()
	if Input.is_physical_key_pressed(KEY_Q): angle -= delta
	if Input.is_physical_key_pressed(KEY_E): angle += delta
	update_camera()
	for n in gems.duplicate():
		var distance:float = n.position.distance_to(agent.position)
		if distance>1.6:
			n.set_meta("ready",true)
		if distance<.85 and layout.line_clear(agent.position,n.position) and n.get_meta("ready") and elapsed-float(n.get_meta("born"))>1.0:
			var base_value:int = 1 if n.get_meta("planted") else 3
			var age:float=elapsed-float(n.get_meta("born"))
			var bonus:int=ops.on_harvest(n.get_meta("planted"),age)
			stock += base_value+mini(8,int(age/5))+bonus
			art.trigger_action(agent,"collect",.6)
			status = "Mature cluster collected. Stabilizer +2 crystals." if bonus>0 else "Crystal cluster collected."
			audio.play("collect")
			gems.erase(n)
			n.queue_free()
	ops.maybe_complete()
	var count := local_infected()
	hud.text = "AGENT 64   /   %s\nCRYSTALS  %d     INFECTED  %d     CURED  %d\nNETWORK: %d / %d SECURED   |   %s\n%s" % [cities[city],stock,count,cured,secured_count(),cities.size(),mode_rules()["name"],status]
	hud.text += "\nTRAIN: %s · %s  [T | N map]" % [cities[route_map.selected],"LOCAL" if local_service else "EXPRESS"]
	hud.text += "\n"+rail.text()
	if rail.pending_infected(city)>0: hud.text += "  |  %d infected inbound" % rail.pending_infected(city)
	var district_area:String=downtown.area(agent.position)
	if district_area.is_empty(): district_area=district.area(agent.position)
	hud.text += "\nAREA: "+(district_area if not district_area.is_empty() else ("TICKET HALL  •  CUTAWAY VIEW" if layout.in_hall(agent.position) else ("PLATFORM" if agent.position.z>6.5 else "STATION PLAZA")))
	if not layout.in_district(agent.position): hud.text += "\nEAST → Market, hotel, cafe and park"
	elif district.nearby()!=null: hud.text += "\nG  Collect "+District.LABELS[int(district.nearby().get_meta("supply_index"))]
	if layout.in_downtown(agent.position): hud.text += "  |  "+atmosphere.description()
	if containment.active(city): hud.text += "\nSCREENING  %ds · Infected departures held" % containment.left(city)
	if count == 0:
		if city==source_city() and not bomb_disabled:
			hud.text += "\nLocate the FuzzBomb and press F with %d crystals." % bomb_cost()
		else:
			hud.text += "\nCITY SECURED - press T to board your chosen train"
	if is_instance_valid(fuzzbomb) and not bomb_disabled and city==source_city():
		hud.text += "\nFuzzBomb signal: %.1f m | F: Deactivate (%d crystals)" % [agent.position.distance_to(fuzzbomb.position),bomb_cost()]
	elif not bomb_disabled:
		hud.text += "\nFuzzBomb signal: "+cities[source_city()]
	if not outbreak.state["endless"] and bomb_disabled and is_city_secured(source_city()):
		if not game_won:
			game_won=true
			audio.play("win")
		hud.text += "\nMAIN MISSION COMPLETE - continue nationwide cleanup"
	if not outbreak.state["endless"] and secured_count()==cities.size():
		if not nationwide_won:
			nationwide_won=true
			audio.play("win")
		hud.text += "\nNATIONWIDE NETWORK SECURED"
	if outbreak.state["endless"]:
		hud.text += "\nENDLESS  •  WAVE %d  |  %d sources neutralized" % [int(outbreak.state["defeated"])+1,int(outbreak.state["defeated"])]

func local_infected() -> int:
	var count:int=rail.pending_infected(city)
	for n in people:
		if n.get_meta("infected"): count+=1
	return count

func is_city_visited(id:int) -> bool:
	return id==city or city_states.has(id)

func infection_count(id:int) -> int:
	if id==city:
		return local_infected()
	return outbreak.unloaded_infected(id)+rail.pending_infected(id)

func is_city_secured(id:int) -> bool:
	if not is_city_visited(id):
		return false
	return infection_count(id)==0 and (id!=source_city() or bomb_disabled)

func secured_count() -> int:
	var n:=0
	for id in range(Net.CITIES.size()):
		if is_city_secured(id): n+=1
	return n

func city_status_text(id:int) -> String:
	if is_city_secured(id): return "Secured   /   no active outbreak"
	if id==source_city() and not bomb_disabled:
		return "FuzzBomb signal   /   %d infected" % infection_count(id)
	if not is_city_visited(id):
		return "Unvisited   /   %d reported infected" % infection_count(id)
	return "Visited   /   %d infected" % infection_count(id)

func travel_reason(destination:int) -> String:
	if not session_active: return "Start or continue a campaign first."
	if traveling: return "A train is already in transit."
	if is_instance_valid(ops_ui) and ops_ui.is_open(): return "Close the mission journal first."
	if destination<0 or destination>=cities.size(): return "Choose a valid destination."
	if destination==city: return "You are already at this station."
	if local_service:
		if not Net.connected(city,destination): return "Local trains serve adjacent stations only. Press L on the map for Express."
		if rail.phase!=RailService.OPEN or rail.destination!=destination:
			return "Local to %s is not boarding. Close map and wait, or choose Express [L]." % cities[destination]
	if Net.shortest_route(city,destination).is_empty(): return "No rail connection available."
	return ""

func next_city():
	# T boards the previously selected destination immediately.
	if route_map.selected==city:
		var options:Array[int]=Net.neighbors(city)
		if not options.is_empty(): route_map.choose(options[0])
	request_travel(route_map.selected)

func plan_boarding() -> bool:
	boarding_path.clear()
	boarding_door=null
	var best:=INF
	var best_gap:=1.0
	var express:=is_instance_valid(express_root) and train_root==express_root
	# Find a station-side train door and unobstructed gap between platform benches.
	for car in train_root.get_children():
		for name in ["FrontDoorL","FrontDoorR"]:
			var door:Node3D=car.get_node_or_null(name)
			if door==null: continue
			for gap in [-11.0,-7.0,-3.0,1.0,5.0,9.0,13.0]:
				var cost:float=absf(agent.position.x-gap)+absf(door.global_position.x-gap)+.15*absf(agent.position.x-door.global_position.x)
				if cost<best:
					best=cost
					best_gap=gap
					boarding_door=door
	var door_x:float=boarding_door.global_position.x if is_instance_valid(boarding_door) else best_gap
	if express: best_gap=EXPRESS_CROSS_X
	var staging:=Vector3(best_gap,0,6.5)
	var safe_start:Vector3=layout.safe_position(agent.position)
	var route:Array[Vector3]=layout.route(safe_start,staging)
	if route.is_empty(): return false
	agent.position=safe_start
	boarding_path.append_array(route)
	boarding_path.append(Vector3(best_gap,0,9.1))
	if express:
		# Railway staff reserve the end crossing; no tracks crossed beside moving trains.
		boarding_path.append(Vector3(best_gap,0,9.1+EXPRESS_OFFSET))
		boarding_path.append(Vector3(door_x,0,9.1+EXPRESS_OFFSET))
		boarding_path.append(Vector3(door_x,0,9.76+EXPRESS_OFFSET))
	else:
		boarding_path.append(Vector3(door_x,0,9.1))
		boarding_path.append(Vector3(door_x,0,9.76))
	if is_instance_valid(boarding_door):
		boarding_door_closed=boarding_door.position.x
		boarding_door_open=boarding_door_closed+(.72 if boarding_door_closed<0 else -.72)
	return true

func request_travel(destination:int) -> bool:
	var reason:=travel_reason(destination)
	if not reason.is_empty():
		status=reason
		audio.play("deny")
		return false
	cancel_click_route()
	route_map.choose(destination)
	route_map.hide()
	travel_route=Net.shortest_route(city,destination)
	travel_to=destination
	rail.prepare_express()
	if not local_service: prepare_player_express(destination)
	traveling = true
	travel_phase = -1
	travel_from = city
	travel_elapsed = 0.0
	travel_saved_angle = angle
	travel_saved_zoom = zoom
	angle = .78
	zoom = 34.0
	update_camera()
	agent.show()
	if not plan_boarding():
		reset_transit()
		angle=travel_saved_angle
		zoom=travel_saved_zoom
		update_camera()
		status="No clear path to the platform. Walk toward the entrance and try T again."
		audio.play("deny")
		return false
	status = "Walking to the "+("local" if local_service else "express")+" train for " + cities[travel_to]
	travel_label.text = "PLATFORM %d   /   %s" % [1 if local_service else 2,cities[travel_to]]
	travel_label.show()
	return true

func update_boarding(delta:float) -> void:
	if is_instance_valid(boarding_door):
		boarding_door.position.x=move_toward(boarding_door.position.x,boarding_door_open,delta*2.8)
	var remaining:=delta*BOARD_SPEED
	var moved:=false
	while not boarding_path.is_empty() and remaining>0.0:
		var target:Vector3=boarding_path[0]
		var diff:=target-agent.position
		var distance:=diff.length()
		if distance<=.02:
			agent.position=target
			boarding_path.pop_front()
			continue
		agent.rotation.y=atan2(-diff.x,-diff.z)
		var step:=minf(distance,remaining)
		agent.position+=diff.normalized()*step
		remaining-=step
		moved=true
		if step>=distance-.001:
			agent.position=target
			boarding_path.pop_front()
	art.animate_person(agent,elapsed+travel_elapsed,moved,delta,BOARD_SPEED)
	audio.movement(delta,moved)
	update_camera()
	if boarding_path.is_empty():
		agent.hide()
		if is_instance_valid(boarding_door): boarding_door.position.x=boarding_door_closed
		travel_phase=0
		travel_elapsed=0.0
		audio.play("departure")

func update_travel(delta:float) -> void:
	if travel_phase==2 and journey.cabin_active:
		journey.update_cabin(delta)
		return
	travel_elapsed += delta
	if travel_phase==-1:
		update_boarding(delta)
		return
	if travel_phase == 0:
		var progress := clampf((travel_elapsed-.65)/(DEPARTURE_SECONDS-.65),0.0,1.0)
		train_root.position.x = 50.0*progress*progress
		if progress>0.0:
			travel_label.text="DEPARTING   /   "+cities[travel_to]
			if travel_route.size()>1: travel_label.text+="\n"+str(travel_route.size())+" RAIL LEGS  •  AUTOMATIC CONNECTIONS"
		else:
			travel_label.text="BOARDING   /   "+cities[travel_to]
		fade.color.a = smoothstep(.55,.97,progress)
		if travel_elapsed >= DEPARTURE_SECONDS:
			travel_phase=2
			travel_elapsed=0.0
			fade.color.a=0.0
			travel_label.hide()
			hud_panel.hide()
			journey.start()
			audio.begin_journey()
	elif travel_phase==2:
		var progress:=clampf(travel_elapsed/JOURNEY_SECONDS,0.0,1.0)
		journey.set_progress(progress)
		audio.update_journey(travel_elapsed)
		if travel_elapsed>=JOURNEY_SECONDS: finish_journey()
	else:
		var progress := clampf(travel_elapsed/ARRIVAL_SECONDS,0.0,1.0)
		train_root.position.x = -24.0*pow(1.0-progress,2.0)
		fade.color.a = 1.0-smoothstep(0.0,.8,progress)
		if travel_elapsed >= ARRIVAL_SECONDS:
			train_root.position.x = 0.0
			fade.color.a = 0.0
			travel_label.hide()
			angle = travel_saved_angle
			zoom = travel_saved_zoom
			update_camera()
			agent.show()
			hud_panel.show()
			traveling = false
			release_express()
			audio.play("chime")
			rail.arrival_ready()
			route_map.choose(travel_from)
			status = "FuzzBomb located! Gather %d crystals and press F nearby." % bomb_cost() if city==source_city() and not bomb_disabled else "Arrived in " + cities[city]
			save_campaign(true)

func finish_journey():
	if not traveling or travel_phase!=2: return
	journey.stop()
	audio.end_journey()
	fade.color.a=1.0
	complete_city_transition()
	if not local_service: prepare_player_express(travel_to)
	travel_phase=1
	travel_elapsed=0.0
	train_root.position.x=-24.0
	travel_label.text="NOW ARRIVING   /   "+cities[city]+"\n"+String(Cityscape.profile(city)["district"])
	travel_label.show()

func snapshot_city():
	var inhabitants:Array = []
	for n in people:
		inhabitants.append({"position":rail.save_position(n),"infected":n.get_meta("infected"),"immune":n.get_meta("immune"),"heading":n.get_meta("heading"),"commuter":n.get_meta("commuter",false),"appearance":n.get_meta("appearance",0)})
	var crystals:Array = []
	for n in gems:
		crystals.append({"position":n.position,"born":n.get_meta("born"),"planted":n.get_meta("planted"),"ready":n.get_meta("ready")})
	city_states[city]={"people":inhabitants,"gems":crystals}

func initial_residents(id:int)->Array:
	var result:Array=[]
	var data:Dictionary=Net.CITIES[id]
	var indoor_spawns:=[Vector3(-4.8,0,-9.7),Vector3(-9.0,0,-8.0),Vector3(.3,0,-9.0)]
	for i in range(data["people"]):
		var spawn:Vector3=indoor_spawns[i] if i<indoor_spawns.size() else Vector3(randf_range(-19,19),0,randf_range(-13.5,6.5))
		if i>=int(data["people"])-2: spawn=Vector3(27.9,0,-7.0 if i==int(data["people"])-2 else 2.6)
		if i==int(data["people"])-1: spawn=Vector3(44,0,4.2)
		result.append({"position":layout.safe_position(spawn),"infected":i<initial_infected(id),"immune":false,"heading":randf()*TAU,"commuter":false,"appearance":id*31+i})
	return result

func load_city_state():
	var saved:Dictionary=city_states.get(city,{})
	var rows:Array=saved["people"] if not saved.is_empty() else outbreak.take_unvisited(city)
	for row in rows:
		var person:=human(layout.safe_position(row["position"]),row["infected"],false,int(row.get("appearance",-1)))
		person.set_meta("commuter",row.get("commuter",false))
		if row.get("commuter",false): art.attach_luggage(person)
		person.set_meta("immune",row["immune"])
		person.set_meta("heading",row["heading"])
		people.append(person)
	if not saved.is_empty():
		for row in saved["gems"]:
			crystal(layout.safe_position(row["position"]),row["planted"])
			var gem:Node3D=gems[-1]
			gem.set_meta("born",row["born"])
			gem.set_meta("ready",row["ready"])
			update_crystal_visual(gem,0.0)
	elif city==0:
		# Starter deposits only. Other stations require cultivation or
		# voluntary supply-shop pickups, never free scattered clusters.
		for p in [Vector3(-5,0,5),Vector3(9,0,6),Vector3(-4.8,0,-11.05)]:
			crystal(p)

func complete_city_transition():
	snapshot_city()
	for n in people:
		remove_child(n)
		n.queue_free()
	people.clear()
	for n in gems:
		remove_child(n)
		n.queue_free()
	gems.clear()
	if is_instance_valid(fuzzbomb):
		remove_child(fuzzbomb)
		fuzzbomb.queue_free()
	fuzzbomb=null
	bomb_core=null
	bomb_timer=0.0
	city=travel_to
	boarding_door=null
	build_city_visuals()
	agent.position=Vector3(-9,0,5)
	load_city_state()
	update_camera()
	status="Arrived in "+cities[city]
	spawn_fuzzbomb()

func _input(event:InputEvent):
	if is_instance_valid(ops_ui) and ops_ui.is_open():
		if event is InputEventKey and event.pressed and not event.echo:
			if event.physical_keycode in [KEY_J,KEY_ESCAPE]: ops_ui.close_journal()
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(menu) and menu.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ESCAPE and not menu.title_mode:
			menu.close_menu()
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(menu) and session_active and not route_map.visible and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ESCAPE:
		menu.show_pause()
		get_viewport().set_input_as_handled()
		return
	if not is_instance_valid(route_map) or not route_map.visible: return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_N,KEY_ESCAPE:
				route_map.hide()
			KEY_UP,KEY_LEFT:
				route_map.cycle(-1)
			KEY_DOWN,KEY_RIGHT:
				route_map.cycle(1)
			KEY_ENTER,KEY_KP_ENTER,KEY_T:
				route_map.board()
			KEY_PAGEUP:
				route_map.flip_page(-1)
			KEY_PAGEDOWN:
				route_map.flip_page(1)
			KEY_L:
				route_map.toggle_service()
			KEY_M:
				audio.set_muted(not audio.muted)
		get_viewport().set_input_as_handled()

func _unhandled_input(event):
	if is_instance_valid(ops_ui) and ops_ui.is_open():
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_J,KEY_ESCAPE]: ops_ui.close_journal()
		return
	if not session_active or (is_instance_valid(menu) and menu.visible): return
	if is_instance_valid(route_map) and route_map.visible: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			menu.show_pause()
			return
		if event.physical_keycode == KEY_F1 and hud_panel.visible:
			toggle_controls_help()
			return
		if event.physical_keycode == KEY_F2:
			save_campaign(false)
			return
		if event.physical_keycode == KEY_M:
			audio.set_muted(not audio.muted)
			if not traveling:
				status = "Sound muted" if audio.muted else "Sound enabled"
			return
		if traveling:
			if travel_phase==2:
				if event.physical_keycode==KEY_SPACE: finish_journey()
				elif event.physical_keycode==KEY_I: journey.toggle_cabin()
				elif event.physical_keycode==KEY_G: journey.cabin_briefing()
			return
		if event.physical_keycode == KEY_F:
			disable_fuzzbomb()
		if event.physical_keycode == KEY_Y: atmosphere.cycle()
		if event.physical_keycode == KEY_R:
			toggle_weather()
		if event.physical_keycode == KEY_T:
			next_city()
		if event.physical_keycode == KEY_N:
			route_map.open_map()
		if event.physical_keycode == KEY_H:
			radar.set_enabled(not radar.enabled)
		if event.physical_keycode == KEY_G:
			if not district.interact() and not containment.interact() and not downtown.interact(): ops.interact()
		if event.physical_keycode == KEY_X: containment.locker(true)
		if event.physical_keycode == KEY_Z: containment.locker(false)
		if event.physical_keycode == KEY_K:
			if ops.state["medkits"]>0: ops.use_medkit()
			else: district.use_medkit()
		if event.physical_keycode == KEY_J:
			ops_ui.open_journal()
		if event.physical_keycode in [KEY_SPACE, KEY_P]:
			# Outside transit, Space and P share the immediate planting action.
			# Cancel queued mouse planting so one key press cannot spend twice.
			cancel_click_route()
			plant_crystal()
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_C and stock>=int(mode_rules()["cure"]):
			var candidate:=nearest_infected()
			if candidate!=null and cure_resident(candidate,false):
				stock-=int(mode_rules()["cure"])
				ops.maybe_complete()
	if event is InputEventMouseButton and event.pressed and traveling and travel_phase==2 and journey.cabin_active and event.button_index==MOUSE_BUTTON_LEFT:
		journey.cabin_click(event.position)
		return
	if event is InputEventMouseButton and event.pressed and not traveling:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(12,zoom-2)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(45,zoom+2)
		elif event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			var target:Variant=mouse_ground(event.position)
			if target is Vector3:
				request_click_route(target,event.button_index==MOUSE_BUTTON_RIGHT)
			else:
				status="Choose a clear spot on the station floor."
				audio.play("deny")

func walkable(p:Vector3) -> bool:
	return layout.walkable(p)

func setup_rain():
	rain = GPUParticles3D.new()
	rain.amount = 1800
	rain.lifetime = 1.4
	rain.visibility_aabb = AABB(Vector3(-24,-15,-19),Vector3(48,35,38))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(23,.1,17)
	pm.direction = Vector3(.15,-1,0)
	pm.spread = 3
	pm.initial_velocity_min = 12
	pm.initial_velocity_max = 16
	pm.gravity = Vector3(0,-2,0)
	rain.process_material = pm
	var drop := BoxMesh.new()
	drop.size = Vector3(.015,.42,.015)
	drop.material = mat(Color("9abbd5"))
	rain.draw_pass_1 = drop
	add_child(rain)
	rain.position = Vector3(0,13,0)
	rain.emitting = false

func toggle_weather():
	atmosphere.manual_weather()
	set_weather(not storm)

func set_weather(active:bool):
	storm=active
	audio.set_weather(storm)
	rain.emitting = storm
	apply_city_lighting()
	for tile in paving:
		tile.material_override.roughness = .22 if storm else .8
		tile.material_override.metallic = .15 if storm else 0.0
	status = "Rain moving in" if storm else "Rain clearing"


func source_position()->Vector3:
	return Layout.SOURCE_POINTS[int(outbreak.state.get("slot",0)) if outbreak.state["endless"] else 0]

func spawn_fuzzbomb():
	if city != source_city() or bomb_disabled:
		return
	fuzzbomb = Node3D.new()
	add_child(fuzzbomb)
	fuzzbomb.position = source_position()
	art.cyl(fuzzbomb,Vector3(0,.15,0),.9,1.02,.30,mat(Color("34303d")),12)
	art.cyl(fuzzbomb,Vector3(0,.38,0),.70,.88,.19,mat(Color("626575")),12)
	art.cyl(fuzzbomb,Vector3(0,1.88,0),.76,.63,.18,mat(Color("34303d")),12)
	var rotor_mesh:=TorusMesh.new()
	rotor_mesh.inner_radius=.78
	rotor_mesh.outer_radius=.87
	rotor_mesh.rings=24
	rotor_mesh.ring_segments=10
	var rotor=art.piece(fuzzbomb,Vector3(0,1.2,0),rotor_mesh,mat(Color("d76cff"),true))
	rotor.name="CoreRotor"
	var pulse_mesh:=TorusMesh.new()
	pulse_mesh.inner_radius=.95
	pulse_mesh.outer_radius=1.0
	pulse_mesh.rings=32
	pulse_mesh.ring_segments=8
	var pulse_mat:=mat(Color("dd66ff"),true)
	pulse_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var pulse=art.piece(fuzzbomb,Vector3(0,.07,0),pulse_mesh,pulse_mat)
	pulse.name="PulseRing"
	pulse.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pulse.hide()
	bomb_core = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = .65
	sphere.height = 1.3
	bomb_core.mesh = sphere
	bomb_core.material_override = mat(Color("b44cff"),true)
	fuzzbomb.add_child(bomb_core)
	bomb_core.position.y = 1.2
	for i in range(8):
		var a := float(i)*TAU/8.0
		box(fuzzbomb,Vector3(cos(a)*.78,.85,sin(a)*.78),Vector3(.12,1.4,.12),Color("626575"))
	var light := OmniLight3D.new()
	light.name = "BombLight"
	light.light_color = Color("b44cff")
	light.light_energy = 3.0
	light.omni_range = 6.0
	fuzzbomb.add_child(light)
	light.position.y = 1.4
	var label := Label3D.new()
	label.name = "BombLabel"
	label.text = "FUZZBOMB"
	label.font_size = 48
	label.pixel_size = .008
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	fuzzbomb.add_child(label)
	label.position.y = 2.3
	status = "FuzzBomb located! Gather %d crystals and press F nearby." % bomb_cost()

func update_fuzzbomb(delta: float):
	if not is_instance_valid(fuzzbomb) or bomb_disabled or city!=source_city():
		return
	bomb_core.scale = Vector3.ONE*(1.0+sin(elapsed*3.0)*.12)
	var rotor:MeshInstance3D=fuzzbomb.get_node("CoreRotor")
	rotor.rotation=Vector3(elapsed*1.1,elapsed*.7,elapsed*.72)
	bomb_timer += delta
	var pulse:MeshInstance3D=fuzzbomb.get_node("PulseRing")
	pulse.visible=bomb_timer<1.2
	pulse.scale=Vector3.ONE*(.9+(pulse_radius()-.9)*clampf(bomb_timer/1.2,0,1))
	pulse.material_override.albedo_color=Color(0.87,.4,1.0,1.0-clampf(bomb_timer/1.2,0,1))
	if bomb_timer >= pulse_interval():
		bomb_timer = 0.0
		if agent.position.distance_to(fuzzbomb.position)<14: audio.play("pulse")
		var nearest: Node3D = null
		var best := pulse_radius()
		for n in people:
			if not n.get_meta("infected") and not n.get_meta("immune"):
				var distance := n.position.distance_to(fuzzbomb.position)
				if distance < best:
					best = distance
					nearest = n
		if nearest != null:
			nearest.set_meta("infected",true)
			art.set_infected(nearest,true)
			nearest.get_node("FuzzGlow").visible = true
			status = "FuzzBomb pulse infected a nearby citizen!"
			audio.play("alert")

func disable_fuzzbomb():
	if not is_instance_valid(fuzzbomb) or bomb_disabled or city!=source_city():
		return
	if agent.position.distance_to(fuzzbomb.position) > 2.5:
		status = "Move closer to the FuzzBomb."
		return
	if stock < bomb_cost():
		status = "Need %d crystals to deactivate the FuzzBomb." % bomb_cost()
		return
	stock -= bomb_cost()
	bomb_disabled = true
	bomb_core.material_override = mat(Color("52636b"))
	fuzzbomb.get_node("BombLight").visible = false
	fuzzbomb.get_node("CoreRotor").hide()
	fuzzbomb.get_node("PulseRing").hide()
	fuzzbomb.get_node("BombLabel").text = "DEACTIVATED"
	status = "FuzzBomb disabled! Cure any remaining infected citizens."
	audio.play("bomb")
	ops.maybe_complete()
	if outbreak.state["endless"]:
		var reward:=maxi(5,floori(float(bomb_cost())*.5))
		stock+=reward
		var next:int=outbreak.next_wave()
		bomb_timer=0.0
		bomb_disabled=false
		status="Source neutralized! +%d crystals. New signal: %s." % [reward,cities[next]]
		route_map.queue_redraw()
		save_campaign(true)

func apply_city_lighting():
	var p:Dictionary=Cityscape.profile(city)
	var sky:=Color(String(p["sky"]))
	var day:float=atmosphere.daylight()
	weather_sun.light_energy=.25 if storm else lerpf(.16,1.3,day)
	weather_sun.light_color=Color("91acd9") if storm else Color("849cd3").lerp(Color(String(p["sun"])),day)
	weather_sun.rotation_degrees=Vector3(-55,-35+(city%5)*8,0)
	weather_env.environment.background_color=sky.lerp(Color("101b32"),.76) if storm else Color("10182d").lerp(sky,day)
	weather_env.environment.ambient_light_color=Color("b3c9e8") if storm else Color("819acb").lerp(Color("d9e3ea").lerp(sky,.19),day)
	weather_env.environment.ambient_light_energy=.35 if storm else lerpf(.36,.65,day)

func build_city_visuals():
	if is_instance_valid(cityscape_root):
		remove_child(cityscape_root)
		cityscape_root.queue_free()
	if is_instance_valid(station_root):
		remove_child(station_root)
		station_root.queue_free()
	release_express()
	if is_instance_valid(local_train_root):
		remove_child(local_train_root)
		local_train_root.queue_free()
	station_root = Node3D.new()
	add_child(station_root)
	var accent:=Color(String(Net.CITIES[city]["accent"]))
	banner = art.station(station_root,int(Net.CITIES[city]["style"]),String(Net.CITIES[city]["station"]),city,accent,Cityscape.profile(city))
	cityscape_root=scenery.assemble(self,city)
	district.build()
	downtown.build()
	containment.build()
	graphics.apply()
	apply_city_lighting()
	train_root = Node3D.new()
	local_train_root=train_root
	add_child(train_root)
	for x in [-10,0,10]:
		art.train(train_root,float(x),accent)
	rail.reset_stop()
	ops.build()
	add_platform_signage()
	build_express_platform()

func prepare_player_express(destination:int):
	release_express()
	express_root=Node3D.new()
	express_root.name="ExpressTrain"
	add_child(express_root)
	express_root.position.z=EXPRESS_OFFSET
	var variant:=Net.train_variant(destination,false)
	var accent:=Color(String(Net.CITIES[destination]["accent"]))
	for x in [-10,0,10]: art.train(express_root,float(x),accent,variant)
	train_root=express_root

func release_express():
	if is_instance_valid(express_root):
		if express_root.get_parent()==self: remove_child(express_root)
		express_root.queue_free()
	express_root=null
	if is_instance_valid(local_train_root): train_root=local_train_root

func build_express_platform():
	var platform:=Node3D.new()
	platform.name="ExpressPlatform"
	station_root.add_child(platform)
	box(platform,Vector3(0,-.10,14.0),Vector3(38,.20,3.5),Color("a5a9a5"))
	box(platform,Vector3(0,.027,14.40),Vector3(32,.035,.17),Color("d9ab42"))
	box(platform,Vector3(0,.015,16.15),Vector3(38,.06,3.0),Color("56535a"))
	for z in [15.4,16.9]: box(platform,Vector3(0,.1,z),Vector3(38,.12,.12),Color("a8adb0"))
	for x in range(-18,19): box(platform,Vector3(x,.03,16.15),Vector3(.25,.1,2.1),Color("504438"))
	box(platform,Vector3(EXPRESS_CROSS_X,.055,10.8),Vector3(1.5,.11,8.4),Color("b1aa96"))
	for z in [10.0,11.5]:
		box(platform,Vector3(EXPRESS_CROSS_X,.13,z),Vector3(1.5,.06,.09),Color("424d50"))
	for x in [-12,0,12]:
		box(platform,Vector3(x,1.25,12.9),Vector3(.13,2.5,.13),Color("34434b"))
		art.sign3d(platform,Vector3(x,2.55,12.94),"PLATFORM 2  •  EXPRESS",3.1,art.material(Color("194d65")),26)
	var surfaces:Array[MeshInstance3D]=[]
	art.bake_segment(platform,surfaces)
	for mesh in surfaces: mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func update_camera():
	camera.size = zoom
	var cutaway:bool=layout.cutaway(agent.position,angle)
	station_root.get_node("UpperStructure").visible=not cutaway
	station_root.get_node("HighWalls").visible=not cutaway
	if is_instance_valid(cityscape_root): scenery.update_visibility(cityscape_root,agent.position,angle)
	district.update_visibility(agent.position,angle)
	downtown.update_visibility(agent.position,angle)
	var follow:=1.0 if cutaway or layout.in_district(agent.position) else lerpf(1.0,.56,clampf((zoom-12.0)/22.0,0,1))
	var focus:=Vector3(agent.position.x*follow,1.6,agent.position.z*follow)
	# Compose wide views to include more of the regional skyline.
	if not cutaway and not layout.in_district(agent.position): focus+=Vector3(2.5,0,-1.3)*clampf((zoom-26.0)/8.0,0.0,1.0)
	camera.position=focus+Vector3(sin(angle)*25,29,cos(angle)*25)
	camera.look_at(focus)

func plant_crystal():
	if stock < 1:
		status = "Collect a crystal before planting."
		return
	for n in gems:
		if n.position.distance_to(agent.position) < 1.1:
			status = "Choose a clear spot to plant."
			return
	stock -= 1
	crystal(agent.position,true)
	art.trigger_action(agent,"plant",.80)
	status = "Crystal lure planted. Guide healthy onlookers away with Shift + move."
	audio.play("plant")

# --- Point-and-click locomotion and crystal-lure behavior -------------------

func setup_click_marker():
	click_marker=Node3D.new()
	click_marker.name="ClickDestination"
	add_child(click_marker)
	var ring:=TorusMesh.new()
	ring.inner_radius=.31
	ring.outer_radius=.41
	click_marker_ring=art.piece(click_marker,Vector3.ZERO,ring,art.material(Color("6be9f4"),.6,0,null,true))
	click_marker_ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	click_marker_label=Label3D.new()
	click_marker.add_child(click_marker_label)
	click_marker_label.position.y=.18
	click_marker_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	click_marker_label.pixel_size=.007
	click_marker_label.font_size=31
	click_marker_label.outline_size=6
	click_marker.hide()
	click_trail=Node3D.new()
	click_trail.name="ClickRoute"
	add_child(click_trail)

func cancel_click_route():
	click_path.clear()
	click_plant=false
	if is_instance_valid(click_marker): click_marker.hide()
	if is_instance_valid(click_trail):
		for child in click_trail.get_children():
			click_trail.remove_child(child)
			child.queue_free()

func mouse_ground(screen:Vector2) -> Variant:
	if not is_instance_valid(camera): return null
	# Intersect the actual isometric camera ray with ground, not a 2D screen
	# approximation. The ticket hall floor is very slightly raised.
	var origin:=camera.project_ray_origin(screen)
	var ray:=camera.project_ray_normal(screen)
	var result:Variant=Plane(Vector3.UP,0.0).intersects_ray(origin,ray)
	if result==null: return null
	var point:Vector3=result
	if layout.in_hall(point):
		var interior:Variant=Plane(Vector3.UP,.09).intersects_ray(origin,ray)
		if interior!=null and layout.in_hall(interior): point=interior
	point.y=0.0
	return point

func plant_site_clear(p:Vector3) -> bool:
	if not walkable(p): return false
	for n in gems:
		if n.position.distance_to(p)<1.1: return false
	return true

func request_click_route(target:Vector3,plant:bool=false) -> bool:
	if not session_active or traveling or route_map.visible or menu.visible or (is_instance_valid(ops_ui) and ops_ui.is_open()): return false
	target.y=0
	if not walkable(target):
		status="That spot is blocked. Click a clear section of floor."
		audio.play("deny")
		return false
	if plant:
		if stock<1:
			status="Collect a crystal before planting."
			audio.play("deny")
			return false
		if not plant_site_clear(target):
			status="Choose a clear spot away from other crystal clusters."
			audio.play("deny")
			return false
	var route:Array[Vector3]=layout.route(agent.position,target)
	if route.is_empty():
		status="No clear walking route to that spot."
		audio.play("deny")
		return false
	cancel_click_route()
	click_path.assign(route)
	click_target=target
	click_plant=plant
	click_marker.position=target+Vector3(0,.12 if layout.in_hall(target) else .045,0)
	click_marker_ring.material_override=art.material(Color("f4c769") if plant else Color("6be9f4"),.6,0,null,true)
	click_marker_label.text="PLANT" if plant else "MOVE"
	click_marker_label.modulate=Color("ffe7ae") if plant else Color("c0faff")
	click_marker.show()
	build_click_trail()
	status="Walking to crystal planting spot..." if plant else "Moving to selected spot."
	return true

func build_click_trail():
	var previous:Vector3=agent.position
	var color:=Color("c69448") if click_plant else Color("4595a7")
	var trail_mat=art.material(color,.8,0,null,true)
	# Space out dots along the safe route. No updates or shadows for these props.
	var dots:=0
	for point in click_path:
		var count:=ceili(previous.distance_to(point)/1.6)
		for i in range(1,count):
			if dots>=28: break
			var p:=previous.lerp(point,float(i)/count)
			p.y=.115 if layout.in_hall(p) else .045
			var dot:=art.cyl(click_trail,p,.065,.065,.022,trail_mat,8)
			dot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			dots+=1
		previous=point

func advance_click_route(delta:float) -> void:
	var remaining:=minf(delta,.25)*MOVE_SPEED
	while not click_path.is_empty() and remaining>0.0:
		var target:Vector3=click_path[0]
		var diff:=target-agent.position
		var distance:=diff.length()
		if distance<.015:
			agent.position=target
			click_path.pop_front()
			continue
		agent.rotation.y=atan2(-diff.x,-diff.z)
		var step:=minf(remaining,distance)
		var next:=agent.position+diff.normalized()*step
		if not layout.line_clear(agent.position,next):
			cancel_click_route()
			status="Walking route blocked. Click another spot."
			return
		agent.position=next
		remaining-=step
		if step>=distance-.001:
			agent.position=target
			click_path.pop_front()
	if click_path.is_empty():
		var should_plant:=click_plant
		cancel_click_route()
		if should_plant:
			plant_crystal()
		else:
			status="Destination reached."

func move_agent(delta:float) -> void:
	var d:=Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_UP): d.z-=1
	if Input.is_physical_key_pressed(KEY_DOWN): d.z+=1
	if Input.is_physical_key_pressed(KEY_LEFT): d.x-=1
	if Input.is_physical_key_pressed(KEY_RIGHT): d.x+=1
	var previous:=agent.position
	if d.length_squared()>0:
		cancel_click_route()
		var motion:=d.normalized().rotated(Vector3.UP,angle)
		var proposed:=agent.position+motion*minf(delta,.25)*MOVE_SPEED
		if layout.line_clear(agent.position,proposed):
			agent.position=proposed
		elif layout.line_clear(agent.position,Vector3(proposed.x,0,agent.position.z)):
			agent.position.x=proposed.x
		elif layout.line_clear(agent.position,Vector3(agent.position.x,0,proposed.z)):
			agent.position.z=proposed.z
		agent.rotation.y=atan2(-motion.x,-motion.z)
	elif not click_path.is_empty():
		advance_click_route(delta)
	var moved:=agent.position.distance_to(previous)>.001
	if moved and Input.is_physical_key_pressed(KEY_SHIFT):
		var pushed:int=rail.push_nearby(previous,agent.position,delta)
		if pushed>0:
			art.trigger_action(agent,"push",.42)
			if rail.phase!=RailService.OPEN: status="Crowd redirected. Keep your crystals clear."
	art.animate_person(agent,elapsed,moved,delta,agent.position.distance_to(previous)/maxf(.001,minf(delta,.25)))
	audio.movement(delta,moved)

func cure_resident(person:Node3D,from_bait:bool) -> bool:
	if not is_instance_valid(person) or not person.get_meta("infected"): return false
	person.set_meta("infected",false)
	person.set_meta("immune",true)
	person.set_meta("bait_id",0)
	person.set_meta("bait_path",[])
	person.set_meta("attract_after",elapsed+3.0)
	person.get_node("FuzzGlow").visible=false
	art.set_infected(person,false)
	if from_bait: art.trigger_action(person,"collect",.65)
	else: art.trigger_action(agent,"cure",.65)
	cured+=1
	status="An infected passenger collected your crystal and cured themselves!" if from_bait else "Passenger cured and immune."
	var feedback:=Label3D.new()
	person.add_child(feedback)
	feedback.position.y=2.03
	feedback.text="CURED"
	feedback.modulate=Color("9ef6ca")
	feedback.font_size=35
	feedback.pixel_size=.007
	feedback.outline_size=6
	feedback.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	var pulse_mesh:=TorusMesh.new()
	pulse_mesh.inner_radius=.29
	pulse_mesh.outer_radius=.38
	var lift:=.14 if layout.in_hall(person.position) else .045
	var pulse:=art.piece(person,Vector3(0,lift,0),pulse_mesh,art.material(Color("9ef6ca"),.6,0,null,true))
	pulse.name="CurePulse"
	pulse.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var burst:=pulse.create_tween()
	burst.tween_property(pulse,"scale",Vector3(2.4,.55,2.4),.65)
	burst.tween_callback(pulse.queue_free)
	var tween:=feedback.create_tween()
	tween.set_parallel(true)
	tween.tween_property(feedback,"position:y",2.60,1.2)
	tween.tween_property(feedback,"modulate:a",0.0,1.2)
	tween.chain().tween_callback(feedback.queue_free)
	audio.play("cure")
	return true

func consume_bait(person:Node3D,bait:Node3D) -> bool:
	if not is_instance_valid(bait) or not gems.has(bait) or not bait.get_meta("planted"): return false
	if person.get_meta("immune") or elapsed<float(person.get_meta("attract_after",0)): return false
	if person.position.distance_to(bait.position)>BAIT_REACH or not layout.line_clear(person.position,bait.position): return false
	# Only one planted cluster/dose is consumed. Remove it from the live
	# array immediately so a second NPC cannot spend the same crystal.
	gems.erase(bait)
	bait.hide()
	bait.queue_free()
	if person.get_meta("infected"): return cure_resident(person,true)
	art.trigger_action(person,"collect",.65)
	rail.state["claimed"]+=1
	person.set_meta("bait_id",0)
	person.set_meta("bait_path",[])
	person.set_meta("attract_after",elapsed+7.0)
	status="A healthy passenger took a planted crystal! Use Shift to keep the crowd away."
	var notice:=Label3D.new()
	person.add_child(notice)
	notice.position.y=2.05
	notice.text="CRYSTAL TAKEN"
	notice.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	notice.font_size=30
	notice.pixel_size=.007
	notice.outline_size=5
	notice.modulate=Color("f7c66b")
	var tween:=notice.create_tween()
	tween.set_parallel(true)
	tween.tween_property(notice,"position:y",2.55,1.4)
	tween.tween_property(notice,"modulate:a",0.0,1.4)
	tween.chain().tween_callback(notice.queue_free)
	audio.play("collect")
	return true

func follow_bait(person:Node3D,baits:Array[Node3D],delta:float) -> bool:
	var bait:Node3D=null
	var nearest:=INF
	var previous_id:=int(person.get_meta("bait_id",0))
	for candidate in baits:
		if not is_instance_valid(candidate) or not gems.has(candidate): continue
		if candidate.get_instance_id()==previous_id:
			# An already-detected lure remains a goal through a wall detour.
			bait=candidate
			break
		var distance:=candidate.position.distance_to(person.position)
		if distance>=(BAIT_RANGE if person.get_meta("infected") else HEALTHY_BAIT_RANGE): continue
		var cost:=distance+(0.0 if layout.line_clear(person.position,candidate.position) else 2.5)
		if cost<nearest:
			bait=candidate
			nearest=cost
	if bait==null:
		person.set_meta("bait_id",0)
		person.set_meta("bait_path",[])
		return false
	if consume_bait(person,bait):
		art.animate_person(person,elapsed,false,delta,.65)
		return true
	var id:=bait.get_instance_id()
	var cached:Array=person.get_meta("bait_path",[])
	# Recompute a route at a limited cadence, and when the goal changes.
	# This avoids performing A* each frame in the middle of a crowded station.
	if int(person.get_meta("bait_id",0))!=id or elapsed>=float(person.get_meta("bait_replan",0)):
		cached=layout.route(person.position,bait.position)
		person.set_meta("bait_id",id)
		person.set_meta("bait_replan",elapsed+.55)
		person.set_meta("bait_path",cached)
	if cached.is_empty(): return false
	var prior:=person.position
	var pace:=BAIT_SPEED if person.get_meta("infected") else .78
	var remaining:=minf(delta,.25)*pace
	while not cached.is_empty() and remaining>0.0:
		var target:Vector3=cached[0]
		var diff:=target-person.position
		var distance:=diff.length()
		if distance<=.015:
			person.position=target
			cached.pop_front()
			continue
		var amount:=minf(distance,remaining)
		var step:=person.position+diff.normalized()*amount
		if not layout.line_clear(person.position,step):
			cached.clear()
			break
		person.position=step
		person.rotation.y=atan2(-diff.x,-diff.z)
		remaining-=amount
		if amount>=distance-.001: cached.pop_front()
	person.set_meta("bait_path",cached)
	consume_bait(person,bait)
	art.animate_person(person,elapsed,person.position.distance_to(prior)>.001,delta,person.position.distance_to(prior)/maxf(.001,minf(delta,.25)))
	return true

func nearest_infected() -> Node3D:
	var selected:Node3D=null
	var best:=2.0
	for n in people:
		var d:=n.position.distance_to(agent.position)
		if n.get_meta("infected") and d<best and layout.line_clear(agent.position,n.position):
			selected=n
			best=d
	return selected

func add_platform_signage():
	var badges:=Node3D.new()
	badges.name="PlatformSignage"
	station_root.add_child(badges)
	var dark:=art.material(Color("233747"),.75)
	var metal:=art.material(Color("8c9ca5"),.5,.2)
	for x in [-13,3,11]:
		art.box(badges,Vector3(x,2.26,7.30),Vector3(1.50,.48,.095),dark)
		art.box(badges,Vector3(x,2.52,7.30),Vector3(1.53,.045,.11),metal)
		var sign:=Label3D.new()
		badges.add_child(sign)
		sign.text="PLATFORM 1"
		sign.position=Vector3(x,2.25,7.36)
		sign.font_size=42
		sign.pixel_size=.006
		sign.outline_size=3
		sign.modulate=Color("e8eef4")
		var back:=sign.duplicate()
		badges.add_child(back)
		back.position.z=7.24
		back.rotation.y=PI
