extends Control
# Lightweight travelling 3D scene in the main viewport plus an original
# schematic route card. No second viewport, shaders or imported resources.
const Net=preload("res://network.gd")
const Profiles=preload("res://cityscape.gd")
const STAGE=Vector3(180,0,0)
const CABIN_STAGE=Vector3(180,0,100)
const CABIN_LIMIT=Rect2(-10.5,-.68,21.0,1.36)
const DURATION=10.0
const DARK=Color("101d2de8")
const WHITE=Color("f0f5fa")
const CYAN=Color("79e3f1")
const MUTED=Color("b8cbd7")
var game:Node
var world:Node3D
var landscape:Array[Node3D]=[]
var farland:Array[Node3D]=[]
var rails:Array[Node3D]=[]
var train:Node3D
var route:Array[int]=[]
var fraction:=0.0
var gates:Array[Node3D]=[]
var signals:Array[MeshInstance3D]=[]
var freight:Node3D
var cabin_active:=false
var cabin_root:Node3D
var cabin_agent:Node3D
var cabin_goal:Vector3
var cabin_has_goal:=false
var cabin_message:="Walk the aisle. G at the conductor station for a route briefing."
var cabin_clock:=0.0

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()

func box(parent:Node3D,p:Vector3,s:Vector3,color:Color):
	var a=game.art
	var mesh:MeshInstance3D=a.box(parent,p,s,a.material(color,.86))
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func tree(parent:Node3D,p:Vector3,scale:float,pine:bool,col:Color):
	var a=game.art
	var bark:Material=a.material(Color("625448"),.9)
	var leaf:Material=a.material(col,.9)
	a.cyl(parent,p+Vector3(0,scale*.6,0),.075*scale,.14*scale,1.2*scale,bark,8)
	if pine:
		a.cyl(parent,p+Vector3(0,scale*1.35,0),0,.65*scale,1.8*scale,leaf,9)
		a.cyl(parent,p+Vector3(0,scale*1.9,0),0,.46*scale,1.5*scale,leaf,9)
	else:
		a.ellipsoid(parent,p+Vector3(0,scale*1.55,0),Vector3(1.15,1.7,1.0)*scale,leaf)

func bake(parent:Node3D):
	var surfaces:Array[MeshInstance3D]=[]
	game.art.bake_segment(parent,surfaces)
	for mesh in surfaces: mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func add_carriages():
	train=Node3D.new()
	train.name="IntercityTrain"
	world.add_child(train)
	train.position=Vector3(0,0,-10.75)
	var accent:=Color(Net.CITIES[game.travel_from]["accent"])
	var variant:=Net.train_variant(game.travel_to,game.local_service)
	for x in [-10,0,10]: game.art.train(train,float(x),accent,variant)
	# Existing detailed textured cars, with their low-cost shadow policy.
	for car in train.get_children():
		for n in car.find_children("*","MeshInstance3D",true,false):
			n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Original locomotive at the forward end, not a copy of a branded train.
	var loco:=Node3D.new()
	train.add_child(loco)
	loco.position=Vector3(18.8,0,10.75)
	box(loco,Vector3(0,1.45,0),Vector3(7.4,2.0,2.2),Color("879ca9"))
	if variant!=0:
		game.art.ellipsoid(loco,Vector3(3.6,1.4,0),Vector3(3.1,1.75,2.15),game.art.material(Color("c4d0d5"),.32,.24))
	box(loco,Vector3(2.2,2.05,0),Vector3(2.6,.74,2.08),Color("7c929f"))
	box(loco,Vector3(3.55,1.92,0),Vector3(.12,.62,1.82),Color("304c5e"))
	box(loco,Vector3(2.5,1.95,1.11),Vector3(1.6,.55,.04),Color("304c5e"))
	box(loco,Vector3(0,.9,1.115),Vector3(7.3,.20,.04),accent)
	box(loco,Vector3(0,.43,0),Vector3(7.2,.35,1.9),Color("27343f"))
	for x in [-2.5,-1.4,1.4,2.5]:
		for z in [-.83,.83]:
			var wheel:MeshInstance3D=game.art.cyl(loco,Vector3(x,.27,z),.29,.29,.15,game.art.material(Color("26343d")),12)
			wheel.rotation.x=PI/2
	bake(loco)

func start():
	stop()
	route.assign([game.travel_from])
	route.append_array(game.travel_route)
	fraction=0.0
	world=Node3D.new()
	world.name="JourneyStage"
	world.position=STAGE
	game.add_child(world)
	var src:Dictionary=Profiles.profile(game.travel_from)
	var dst:Dictionary=Profiles.profile(game.travel_to)
	var ground:=Color(src["ground"]).lerp(Color(dst["ground"]),.5)
	var leaf:=Color(src["leaf"]).lerp(Color(dst["leaf"]),.5)
	var pine:bool=String(src["plant"])=="pine" or String(dst["plant"])=="pine"
	box(world,Vector3(0,-.34,-3.0),Vector3(160,.6,60),ground)
	box(world,Vector3(0,.015,0),Vector3(160,.10,3.5),Color("555859"))
	for z in [-.80,.80]: box(world,Vector3(0,.14,z),Vector3(160,.11,.10),Color("b1b9bc"))
	for i in range(3):
		var segment:=Node3D.new()
		world.add_child(segment)
		segment.position.x=float(i-1)*40.0
		for j in range(25):
			box(segment,Vector3(-19.2+j*1.6,.065,0),Vector3(.27,.11,2.7),Color("54483f"))
		bake(segment)
		rails.append(segment)
		var near:=Node3D.new()
		world.add_child(near)
		near.position.x=float(i-1)*40.0
		var region_id:int=route[mini(roundi(float(i)*float(route.size()-1)/2.0),route.size()-1)]
		var regional:Dictionary=Profiles.profile(region_id)
		var biome:String=regional["land"]
		var regional_ground:=Color(regional["ground"])
		var regional_leaf:=Color(regional["leaf"])
		near.set_meta("biome",biome)
		near.set_meta("region",Net.region(region_id))
		box(near,Vector3(0,-.045,-11.4),Vector3(40,.12,19),regional_ground)
		for j in range(9):
			var x:float=-18.0+j*4.1
			var z:float=-5.8-float((j*3+i)%5)*1.25
			var sc:=.8+.18*float((j+i)%4)
			if biome=="desert":
				box(near,Vector3(x,sc*.8,z),Vector3(.33,sc*1.6,.33),regional_leaf)
				box(near,Vector3(x+.24,sc*.87,z),Vector3(.48,.18,.24),regional_leaf)
				box(near,Vector3(x+.44,sc*1.1,z),Vector3(.20,sc*.66,.20),regional_leaf)
			elif biome=="coast":
				tree(near,Vector3(x,.01,z),sc*.78,false,regional_leaf)
			else:
				tree(near,Vector3(x,.01,z),sc,regional["plant"]=="pine" or biome=="forest",regional_leaf.darkened(float(j%3)*.07))
		if biome in ["coast","lake","river"]:
			box(near,Vector3(0,.045,-16.9),Vector3(40,.05,6.5),Color("518899"))
			for j in range(8): box(near,Vector3(-18+j*5,.075,-15.0+(j%2)*2),Vector3(2.8,.014,.065),Color("80b6c2"))
		elif biome=="urban":
			for j in range(5):
				var h:=2.6+float((j*3+i)%5)*1.35
				box(near,Vector3(-15+j*7,h*.5,-13),Vector3(4.9,h,3.6),Color(regional["side"]))
				for k in range(floori(h)):
					box(near,Vector3(-15+j*7,.65+k,-11.16),Vector3(3.7,.45,.05),Color(regional["glass"]))
		else:
			var tint:=Color(regional["side"])
			box(near,Vector3(-8,1.15,-12),Vector3(6.8,2.3,4.2),tint)
			box(near,Vector3(-8,2.45,-12),Vector3(7.1,.35,4.5),tint.darkened(.22))
			for xx in [-10,-8,-6]: box(near,Vector3(xx,1.55,-9.87),Vector3(.65,.62,.055),Color(regional["glass"]))
		for xx in [-17,-3,11]:
			box(near,Vector3(xx,2.0,-3.8),Vector3(.13,4,.13),Color("514f4a"))
			box(near,Vector3(xx,3.9,-3.8),Vector3(1.30,.12,.14),Color("514f4a"))
		bake(near)
		landscape.append(near)
		var far:=Node3D.new()
		world.add_child(far)
		far.position.x=float(i-1)*40.0
		far.set_meta("biome",biome)
		for j in range(4):
			var h:=3.0+float((i*7+j*3)%5)*1.2
			var col:=regional_ground.darkened(.17+float(j%2)*.10)
			if biome in ["mountain","desert"]:
				game.art.cyl(far,Vector3(-17+j*10,h*.5,-22-float(j%2)*4),0,8.0,h*(1.8 if biome=="mountain" else .85),game.art.material(col),6)
				if biome=="mountain":
					game.art.cyl(far,Vector3(-17+j*10,h*1.18,-22-float(j%2)*4),0,2.15,h*.45,game.art.material(Color("d8e3e2")),6)
			else:
				game.art.ellipsoid(far,Vector3(-17+j*10,-.7,-20-float(j%2)*4),Vector3(16,h*2.0,16),game.art.material(col))
		bake(far)
		farland.append(far)
	build_rail_details()
	add_carriages()
	exterior_camera()
	show()
	set_progress(0.0)

func build_rail_details():
	# Scenic grade crossings and an independent background freight track.
	for i in range(3):
		var crossing:=Node3D.new()
		landscape[i].add_child(crossing)
		crossing.position.x=5.6
		box(crossing,Vector3(0,.04,-3.0),Vector3(3.1,.08,17),Color("53595a"))
		box(crossing,Vector3(0,.045,-3.0),Vector3(.08,.025,16.5),Color("e1c479"))
		for side in [-1,1]:
			var zz:float=side*2.6
			box(crossing,Vector3(-1.7,1.08,zz),Vector3(.15,2.16,.15),Color("c8ced0"))
			var gate:=Node3D.new()
			crossing.add_child(gate)
			gate.position=Vector3(-1.7,1.05,zz)
			for k in range(6):
				box(gate,Vector3(.25+k*.49,0,0),Vector3(.49,.12,.11),Color("dadaCF") if k%2==0 else Color("b94c42"))
			gates.append(gate)
			var sig:MeshInstance3D=game.art.box(crossing,Vector3(-1.7,2.03,zz),Vector3(.35,.32,.30),game.art.material(Color("f3443d"),.5,0,null,true))
			signals.append(sig)
	for z in [-18.3,-19.7]: box(world,Vector3(0,.13,z),Vector3(160,.10,.10),Color("9ca7ab"))
	freight=Node3D.new()
	freight.name="ScenicFreight"
	world.add_child(freight)
	freight.position.z=-19.0
	for i in range(3):
		var x:=float(i)*6.2
		box(freight,Vector3(x,.40,0),Vector3(5.8,.32,1.75),Color("35434b"))
		box(freight,Vector3(x,1.24,0),Vector3(5.65,1.48,1.85),Color("a6634a") if i%2==0 else Color("537c83"))
		for j in range(6): box(freight,Vector3(x-2.4+j*.96,1.24,.94),Vector3(.085,1.44,.08),Color("a9aaa1"))
		for xx in [-1.9,1.9]:
			for z in [-.78,.78]:
				var wheel:MeshInstance3D=game.art.cyl(freight,Vector3(x+xx,.25,z),.25,.25,.12,game.art.material(Color("27333a")),12)
				wheel.rotation.x=PI/2
	bake(freight)

func set_progress(p:float):
	fraction=clampf(p,0,1)
	for group in [rails,landscape,farland]:
		var speed:=15.0 if group==rails else (11.0 if group==landscape else 4.0)
		for i in range(group.size()):
			# Three repeating 40m sections, with a seam always beyond camera.
			group[i].position.x=fposmod(float(i)*40.0-fraction*DURATION*speed+60.0,120.0)-60.0
	for i in range(gates.size()):
		gates[i].rotation.z=.12+1.25*smoothstep(.15,.85,absf(sin(fraction*TAU+i*.8)))
		signals[i].visible=sin(fraction*DURATION*TAU*1.8+i*PI)>0
	if is_instance_valid(freight): freight.position.x=58-fraction*122
	if is_instance_valid(train):
		train.position.y=.025*sin(fraction*DURATION*TAU*2.0)
	queue_redraw()

func exterior_camera():
	game.camera.size=23.0
	game.camera.position=STAGE+Vector3(10,12,28)
	game.camera.look_at(STAGE+Vector3(2,1.4,-2))

func cabin_camera():
	game.camera.size=16.5
	game.camera.position=CABIN_STAGE+Vector3(5,18,22)
	game.camera.look_at(CABIN_STAGE+Vector3(0,1.1,0))

func cabin_label(p:Vector3,value:String,col:Color=WHITE):
	var l:=Label3D.new()
	cabin_root.add_child(l)
	l.position=p
	l.text=value
	l.font_size=36
	l.pixel_size=.010
	l.modulate=col
	l.outline_size=7
	l.billboard=BaseMaterial3D.BILLBOARD_ENABLED

func build_cabin():
	cabin_root=Node3D.new()
	cabin_root.name="PassengerCarriages"
	cabin_root.position=CABIN_STAGE
	game.add_child(cabin_root)
	var shell:=Node3D.new()
	cabin_root.add_child(shell)
	var metal:=Color("9aa6ae")
	var dark:=Color("263b48")
	var carpet:=Color("5c6775")
	var wood:=Color("8a6d58")
	var seat:=Color(Net.CITIES[game.travel_from]["accent"]).darkened(.08)
	for cx in [-5.5,5.5]:
		box(shell,Vector3(cx,-.16,0),Vector3(10.8,.28,4.2),metal)
		box(shell,Vector3(cx,.005,0),Vector3(10.6,.045,1.39),carpet)
		for side in [-1,1]:
			var z:float=side*2.1
			# Roof and nearest wall are cut away, leaving the window frames
			# and the high window wall opposite the camera.
			box(shell,Vector3(cx,.30,z),Vector3(10.7,.60,.16),metal)
			if side<0:
				box(shell,Vector3(cx,2.37,z),Vector3(10.7,.30,.16),metal)
				for k in range(7):
					var xx:float=cx-4.7+float(k)*1.55
					box(shell,Vector3(xx,1.52,z),Vector3(.11,1.72,.18),metal)
					if k<6: box(shell,Vector3(xx+.775,1.53,z-.015),Vector3(1.38,1.08,.08),Color("6f98a8"))
				box(shell,Vector3(cx,2.07,z+.22),Vector3(10.3,.10,.50),dark)
			for k in range(5):
				var xx:float=cx-3.9+float(k)*1.63
				var zz:float=side*1.43
				box(shell,Vector3(xx,.21,zz),Vector3(.83,.36,1.0),dark)
				box(shell,Vector3(xx,.46,zz),Vector3(.86,.18,1.0),seat)
				box(shell,Vector3(xx-.38,.94,zz),Vector3(.20,.82,1.04),seat.lightened(.10))
				for off in [-.49,.49]:
					box(shell,Vector3(xx,.72,zz+off),Vector3(.65,.09,.09),metal)
		# Low luggage racks and coat hooks along the far side.
		for xx in [cx-3.5,cx+.5,cx+3.5]:
			box(shell,Vector3(xx,2.23,-1.78),Vector3(.80,.28,.43),wood)
	# Real connecting vestibule with two side doorposts leaving an aisle.
	box(shell,Vector3(0,-.10,0),Vector3(.60,.20,2.0),dark)
	for z in [-1.45,1.45]:
		box(shell,Vector3(0,.93,z),Vector3(.21,1.86,1.25),metal)
		box(shell,Vector3(0,1.58,z),Vector3(.25,.53,.94),Color("406270"))
	# Passenger service desk and terminal at the far end (outside walkable aisle).
	box(shell,Vector3(10.03,.68,-1.40),Vector3(.84,1.34,1.24),wood)
	box(shell,Vector3(10.03,1.38,-1.40),Vector3(.95,.10,1.30),metal)
	box(shell,Vector3(10.05,1.62,-1.40),Vector3(.56,.40,.40),dark)
	box(shell,Vector3(9.76,1.62,-1.40),Vector3(.045,.27,.31),Color("61d8de"))
	# End walls and door frames, with a viewable center aisle.
	for xx in [-10.9,10.9]:
		for z in [-1.35,1.35]: box(shell,Vector3(xx,1.05,z),Vector3(.18,2.10,1.30),metal)
	bake(shell)
	cabin_label(Vector3(-5.5,2.52,-2.0),"CARRIAGE 1",CYAN)
	cabin_label(Vector3(5.5,2.52,-2.0),"CARRIAGE 2",CYAN)
	cabin_label(Vector3(9.7,2.12,-1.40),"G  ROUTE BRIEFING",Color("f4c76b"))
	# Four seated background travelers and a conductor give the interior
	# atmosphere; they are not duplicate members of the live city manifests.
	var seats:=[Vector3(-9.4,0,-1.43),Vector3(-6.14,0,1.43),Vector3(1.60,0,-1.43),Vector3(4.86,0,1.43)]
	for i in range(seats.size()):
		var p:Node3D=game.art.person(cabin_root,seats[i]+Vector3(-.15,0,0),false,false,2000+i)
		p.name="SeatedTraveler"+str(i)
		p.rotation.y=-PI*.5
		game.art.animate_seated(p,0.0,"read" if i%2==0 else "look")
		for mesh in p.find_children("*","MeshInstance3D",true,false): mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var conductor:Node3D=game.art.person(cabin_root,Vector3(9.78,0,1.48),false,false,24004,4)
	conductor.name="Conductor"
	conductor.rotation.y=0
	for mesh in conductor.find_children("*","MeshInstance3D",true,false): mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# This is an independent visual avatar: the station hero and campaign
	# inventory cannot move or be modified during the journey.
	cabin_agent=game.art.person(cabin_root,Vector3(-8.5,0,0),true,false,0)
	cabin_agent.rotation.y=-PI*.5
	cabin_goal=cabin_agent.position
	cabin_has_goal=false
	cabin_message="Walk the two-car aisle. G near the conductor terminal for a briefing."

func toggle_cabin():
	if not is_instance_valid(world): return
	cabin_active=not cabin_active
	if cabin_active:
		if not is_instance_valid(cabin_root): build_cabin()
		cabin_root.show()
		world.hide()
		cabin_camera()
	else:
		if is_instance_valid(cabin_root): cabin_root.hide()
		world.show()
		exterior_camera()
	game.audio.pause_journey(cabin_active)
	queue_redraw()

func cabin_walkable(p:Vector3)->bool:
	return p.x>=CABIN_LIMIT.position.x and p.x<=CABIN_LIMIT.end.x and p.z>=CABIN_LIMIT.position.y and p.z<=CABIN_LIMIT.end.y

func set_cabin_goal(p:Vector3)->bool:
	p.y=0
	if not cabin_active or not cabin_walkable(p): return false
	cabin_goal=p
	cabin_has_goal=true
	return true

func cabin_click(screen:Vector2):
	if not cabin_active: return
	var point:Variant=Plane(Vector3.UP,0).intersects_ray(game.camera.project_ray_origin(screen),game.camera.project_ray_normal(screen))
	if point is Vector3: set_cabin_goal(point-CABIN_STAGE)

func update_cabin(delta:float):
	if not cabin_active or not is_instance_valid(cabin_agent): return
	cabin_clock+=delta
	var d:=Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_LEFT): d.x-=1
	if Input.is_physical_key_pressed(KEY_RIGHT): d.x+=1
	if Input.is_physical_key_pressed(KEY_UP): d.z-=1
	if Input.is_physical_key_pressed(KEY_DOWN): d.z+=1
	var before:=cabin_agent.position
	if d.length_squared()>0:
		cabin_has_goal=false
		var p:=before+d.normalized()*minf(delta,.25)*3.4
		p.x=clampf(p.x,CABIN_LIMIT.position.x,CABIN_LIMIT.end.x)
		p.z=clampf(p.z,CABIN_LIMIT.position.y,CABIN_LIMIT.end.y)
		cabin_agent.position=p
	elif cabin_has_goal:
		cabin_agent.position=before.move_toward(cabin_goal,minf(delta,.25)*3.4)
		if cabin_agent.position.distance_to(cabin_goal)<.02: cabin_has_goal=false
	var motion:=cabin_agent.position-before
	if motion.length()>.001: cabin_agent.rotation.y=atan2(-motion.x,-motion.z)
	game.art.animate_person(cabin_agent,cabin_clock,motion.length()>.001,delta,motion.length()/maxf(.001,minf(delta,.25)))
	for i in range(4):
		var traveler:Node3D=cabin_root.get_node_or_null("SeatedTraveler"+str(i))
		if is_instance_valid(traveler): game.art.animate_seated(traveler,cabin_clock,"read" if i%2==0 else "look")
	var conductor:Node3D=cabin_root.get_node_or_null("Conductor")
	if is_instance_valid(conductor): game.art.animate_person(conductor,cabin_clock,false,delta,0.0,"clerk")
	queue_redraw()

func cabin_briefing():
	if not cabin_active or not is_instance_valid(cabin_agent): return
	if cabin_agent.position.x<8.3:
		cabin_message="Walk to the conductor terminal at the front of Carriage 2."
	else:
		var count:int=game.rail.pending_infected(game.travel_to)
		cabin_message="%s  •  %d infected passenger(s) inbound. Protect planted crystals with Shift." % [game.cities[game.travel_to],count]
	queue_redraw()

func stop():
	hide()
	cabin_active=false
	if is_instance_valid(cabin_root):
		cabin_root.get_parent().remove_child(cabin_root)
		cabin_root.queue_free()
	cabin_root=null
	cabin_agent=null
	cabin_has_goal=false
	cabin_clock=0.0
	if is_instance_valid(world):
		world.get_parent().remove_child(world)
		world.queue_free()
	world=null
	train=null
	freight=null
	gates.clear()
	signals.clear()
	landscape.clear()
	rails.clear()
	farland.clear()
	route.clear()

func panel(rect:Rect2):
	var style:=StyleBoxFlat.new()
	style.bg_color=DARK
	style.border_color=Color("587387")
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	draw_style_box(style,rect)

func line(pos:Vector2,value:String,sz:int,color:Color=WHITE):
	draw_string(ThemeDB.fallback_font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)

func map_point(id:int)->Vector2:
	var p:Vector2=Net.CITIES[id]["pos"]
	return Vector2(1452,149)+p*Vector2(405,222)

func _draw():
	if route.size()<2: return
	# Logical resolution follows the base game's 1920x1080 viewport.
	draw_rect(Rect2(0,0,1920,88),Color("091522e9"))
	line(Vector2(48,54),"AGENT 64   /   PASSENGER CARRIAGES" if cabin_active else "AGENT 64   /   "+Net.service_name(route.back(),game.local_service),28,CYAN)
	line(Vector2(770,54),Net.CITIES[route.front()]["name"]+"  →  "+Net.CITIES[route.back()]["name"],28)
	panel(Rect2(1422,100,464,303))
	line(Vector2(1445,135),"RAIL NETWORK",20,MUTED)
	for edge in Net.LINKS: draw_line(map_point(edge.x),map_point(edge.y),Color("516576"),2,true)
	for id in range(Net.CITIES.size()): draw_circle(map_point(id),4.0,Color("a4b2bd"))
	var steps:=route.size()-1
	var progress:=fraction*float(steps)
	var leg:=mini(floori(progress),steps-1)
	for i in range(steps):
		draw_line(map_point(route[i]),map_point(route[i+1]),Color("4fb7c6") if i<=leg else Color("496a7a"),3.5,true)
	var train_pos:=map_point(route[leg]).lerp(map_point(route[leg+1]),progress-float(leg))
	draw_circle(train_pos,9.5,Color("102030"))
	draw_circle(train_pos,6.5,Color("f5c76c"))
	draw_circle(map_point(route.front()),6.0,CYAN,false,2,true)
	draw_circle(map_point(route.back()),6.0,CYAN,false,2,true)
	panel(Rect2(36,868,1848,173))
	line(Vector2(66,918),"ONBOARD  •  JOURNEY CLOCK HELD" if cabin_active else "EN ROUTE TO "+Net.CITIES[route.back()]["name"],32)
	var next_name:String=Net.CITIES[route[leg+1]]["name"]
	line(Vector2(67,956),cabin_message if cabin_active else "Rail leg %d / %d   •   Next: %s  •  %s" % [leg+1,steps,next_name,Net.region(route[leg+1])],21,MUTED)
	line(Vector2(1340,918),"I  Exterior   ·   Space  Arrive" if cabin_active else "I  Explore carriages   ·   Space  Skip",22,CYAN)
	line(Vector2(1340,956),"Arrows / click · Walk  |  G · Briefing" if cabin_active else "M  Sound   ·   Esc  Pause",19,MUTED)
	draw_rect(Rect2(67,987,1782,12),Color("314653"))
	draw_rect(Rect2(67,987,1782*fraction,12),CYAN)
