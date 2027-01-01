extends RefCounted
# A compact original, pedestrianized commercial block beside each station.
const Layout=preload("res://station_layout.gd")
const Net=preload("res://network.gd")
const SceneProfile=preload("res://cityscape.gd")
const REWARDS=[4,1]
const SUPPLY_POINTS=[Vector3(33.5,0,-8.5),Vector3(33.5,0,1.0)]
const NAMES=["RAIL SUPPLY","FIRST AID"]
const LABELS=["Crystal supply","First-aid kit"]
var game:Node
var state:Dictionary=defaults()
var root:Node3D
var shops:Array[Node3D]=[]
var pickups:Array[Node3D]=[]
var a

func _init(owner:Node):
	game=owner
	a=owner.art

static func defaults()->Dictionary:
	return {"claims":{},"medkits":0}

static func valid_data(value:Variant)->bool:
	if not value is Dictionary or not value.get("claims") is Dictionary or not value.get("medkits") is int: return false
	if value["claims"].size()>Net.CITIES.size() or value["medkits"]<0: return false
	var kit_count:=0
	for id in value["claims"]:
		if not id is int or id<0 or id>=Net.CITIES.size(): return false
		var mask:Variant=value["claims"][id]
		if not mask is int or mask<1 or mask>3: return false
		if mask&2: kit_count+=1
	return value["medkits"]<=kit_count

func restore(value:Variant):
	state=value.duplicate(true) if valid_data(value) else defaults()

func snapshot()->Dictionary:
	return state.duplicate(true)

func mask(id:int)->int:
	return int(state["claims"].get(id,0))

func title(index:int)->String:
	return NAMES[index]

func area(p:Vector3)->String:
	var i:int=game.layout.shop_at(p)
	if i>=0: return NAMES[i]+"  •  CUTAWAY VIEW"
	if game.layout.in_district(p): return "EAST MARKET  •  G: COLLECT SUPPLIES"
	return ""

func b(parent:Node3D,p:Vector3,s:Vector3,c:Color,emission:bool=false)->MeshInstance3D:
	var node:MeshInstance3D=a.box(parent,p,s,a.material(c,.8,0,null,emission))
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func label(parent:Node3D,p:Vector3,text:String,points:int,color:Color=Color("f2f5f7"),billboard:bool=false)->Label3D:
	var l:=Label3D.new()
	parent.add_child(l)
	l.position=p
	l.text=text
	l.font_size=points
	l.pixel_size=.008
	l.outline_size=5
	l.modulate=color
	if billboard: l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	else: l.rotation.y=-PI*.5
	return l

func bake(parent:Node3D):
	var surfaces:Array[MeshInstance3D]=[]
	a.bake_segment(parent,surfaces)
	for mm in surfaces: mm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build():
	if is_instance_valid(root):
		root.get_parent().remove_child(root)
		root.queue_free()
	shops.clear()
	pickups.clear()
	root=Node3D.new()
	root.name="EastMarket"
	game.add_child(root)
	var ground:=Node3D.new()
	root.add_child(ground)
	ground.name="MarketGround"
	var profile:Dictionary=SceneProfile.profile(game.city)
	var stone:=Color(profile["stone"])
	var side:=Color(profile["side"])
	var accent:=Color(Net.CITIES[game.city]["accent"])
	var asphalt:=Color("484c51")
	var concrete:=Color("aeb0a6")
	var dark:=Color("283841")
	b(ground,Vector3(29.75,-.14,-3.0),Vector3(15.5,.26,21.0),concrete)
	b(ground,Vector3(21.25,-.10,4),Vector3(1.5,.20,4),concrete)
	b(ground,Vector3(24.65,.012,-3),Vector3(4.8,.035,21),asphalt)
	b(ground,Vector3(22.15,.025,-3),Vector3(.30,.035,21),Color("d5d1c3"))
	b(ground,Vector3(27.20,.025,-3),Vector3(.30,.035,21),Color("d5d1c3"))
	for z in range(-12,8,2):
		if z in [2,4,6]: continue
		b(ground,Vector3(24.65,.035,float(z)),Vector3(.075,.018,1.0),Color("d2bb72"))
	for n in range(7):
		b(ground,Vector3(22.65+float(n)*.65,.039,4),Vector3(.37,.014,2.6),Color("e6e3d7"))
	# Boundary rail is outside walkable ground, with an unobstructed gate.
	for span in [Vector2(-13.5,2.0),Vector2(6.0,7.5)]:
		var mid:float=(span.x+span.y)*.5
		for y in [.25,.72]:
			b(ground,Vector3(21.83,y,mid),Vector3(.075,.065,span.y-span.x),dark)
		for j in range(ceili((span.y-span.x)/1.5)+1):
			var z:=lerpf(span.x,span.y,float(j)/float(ceili((span.y-span.x)/1.5)))
			b(ground,Vector3(21.83,.43,z),Vector3(.10,.86,.10),dark)
	for x in [22.05,37.45]:
		for z in [-13.5,7.5]:
			b(ground,Vector3(x,.48,z),Vector3(.20,.96,.20),dark)
	for z in [-13.55,7.55]:
		for y in [.25,.72]: b(ground,Vector3(29.75,y,z),Vector3(15.5,.07,.07),dark)
	for span in [Vector2(-13.5,3),Vector2(6,7.5)]:
		for y in [.25,.72]: b(ground,Vector3(37.55,y,(span.x+span.y)*.5),Vector3(.07,.07,span.y-span.x),dark)
	# Plaque over the gate, high enough for the agent.
	for z in [1.80,6.20]: b(ground,Vector3(21.25,1.45,z),Vector3(.19,2.9,.19),dark)
	b(ground,Vector3(21.25,2.80,4),Vector3(.22,.55,4.70),dark)
	label(ground,Vector3(21.10,2.82,4),"EAST MARKET",48,Color("e5f2e9"))
	var back_label:=label(ground,Vector3(21.40,2.82,4),"EAST MARKET",48,Color("e5f2e9"))
	back_label.rotation.y=PI*.5
	# Frontage lighting just beyond the shop walkways.
	for z in [-12.8,7.1]:
		b(ground,Vector3(28.4,1.55,z),Vector3(.10,3.1,.10),dark)
		b(ground,Vector3(28.4,3.14,z),Vector3(.55,.18,.45),dark)
		b(ground,Vector3(28.4,3.01,z),Vector3(.34,.08,.30),Color("ffe1b2"),true)
	bake(ground)
	for i in range(2):
		build_shop(i,stone,side,accent)
		if (mask(game.city)&(1<<i))==0: build_pickup(i)

func build_shop(i:int,stone:Color,side:Color,accent:Color):
	var z:float=Layout.SHOP_Z[i]
	var shop:=Node3D.new()
	shop.name="SupplyShop" if i==0 else "FirstAidClinic"
	root.add_child(shop)
	shops.append(shop)
	var base:=Node3D.new()
	base.name="Interior"
	shop.add_child(base)
	var upper:=Node3D.new()
	upper.name="RoofAndHighWalls"
	shop.add_child(upper)
	var dark:=Color("32424a")
	var trim:=Color("d5c9b9")
	var walls:=stone.lightened(.18) if i==0 else side.lightened(.32)
	var sign_color:=accent.darkened(.25) if i==0 else Color("316268")
	var warm:=Color("f6d6a4")
	b(base,Vector3(32.5,-.005,z),Vector3(7,.055,6),Color("b9ac97") if i==0 else Color("b7c4c1"))
	for xx in range(30,36):
		for zz in range(-2,3):
			b(base,Vector3(float(xx),.026,z+float(zz)),Vector3(.96,.018,.96),Color("beb29f") if (xx+zz)%2==0 else Color("afa898"))
	# Identical footprint to Layout; high sections hide independently.
	for xx in [36.0]:
		b(base,Vector3(xx,.25,z),Vector3(.24,.5,6.0),walls)
		b(upper,Vector3(xx,1.8,z),Vector3(.24,2.6,6.0),walls)
	for side_z in [-1,1]:
		var wallz:float=z+side_z*3
		b(base,Vector3(32.5,.25,wallz),Vector3(7,.5,.24),walls)
		b(upper,Vector3(32.5,1.8,wallz),Vector3(7,2.6,.24),walls)
		var front_z:float=z+side_z*2.05
		b(base,Vector3(29,.25,front_z),Vector3(.24,.5,1.9),trim)
		b(upper,Vector3(29,1.58,front_z),Vector3(.24,2.16,1.9),walls)
		b(upper,Vector3(28.86,1.50,front_z),Vector3(.06,1.64,1.45),Color("526c79"))
		for dz in [-.74,0.0,.74]:
			b(upper,Vector3(28.82,1.5,front_z+dz),Vector3(.075,1.72,.07),trim)
		b(upper,Vector3(28.83,.71,front_z),Vector3(.085,.10,1.59),trim)
		b(upper,Vector3(28.83,2.30,front_z),Vector3(.085,.10,1.59),trim)
	# Open doorway marked by frame (no physical object across the entrance).
	for dz in [-1.12,1.12]: b(upper,Vector3(28.83,1.38,z+dz),Vector3(.18,2.76,.13),trim)
	b(upper,Vector3(29,2.92,z),Vector3(.32,.39,6.2),sign_color)
	label(upper,Vector3(28.80,2.94,z),NAMES[i],43)
	b(upper,Vector3(32.5,3.23,z),Vector3(7.45,.21,6.45),dark)
	b(upper,Vector3(32.5,3.36,z),Vector3(7.18,.08,6.19),walls.darkened(.12))
	# Counter, display cabinet and neatly arranged stock; one solid footprint.
	b(base,Vector3(35,.48,z),Vector3(.85,.96,3.7),dark)
	b(base,Vector3(35,.98,z),Vector3(.91,.095,3.75),trim)
	for j in range(5):
		var zz:float=z-1.4+j*.7
		var c:=Color("5edee9") if i==0 else Color("f1eee3")
		b(base,Vector3(35,1.16,zz),Vector3(.37,.26,.36),c)
		if i==1: b(base,Vector3(34.805,1.17,zz),Vector3(.021,.11,.055),Color("3b8c83"))
	b(base,Vector3(35,1.38,z-1.5),Vector3(.40,.21,.38),dark)
	b(base,Vector3(35,1.49,z-1.5),Vector3(.34,.025,.30),warm,true)
	bake(base)
	bake(upper)

func build_pickup(i:int):
	var n:=Node3D.new()
	n.name="DistrictSupply"+str(i)
	root.add_child(n)
	n.position=SUPPLY_POINTS[i]
	n.set_meta("supply_index",i)
	var c:=Color("64e8ec") if i==0 else Color("88efc2")
	b(n,Vector3(0,.26,0),Vector3(.85,.49,.65),Color("263d4b"))
	b(n,Vector3(0,.52,0),Vector3(.89,.08,.69),c,true)
	for xx in [-.30,.30]: b(n,Vector3(xx,.28,0),Vector3(.09,.49,.68),Color("6d8992"))
	label(n,Vector3(0,.97,0),LABELS[i].to_upper()+"  [G]",32,c,true)
	pickups.append(n)

func nearby()->Node3D:
	for n in pickups:
		if is_instance_valid(n) and game.agent.position.distance_to(n.position)<1.65 and game.layout.line_clear(game.agent.position,n.position): return n
	return null

func interact()->bool:
	var n:=nearby()
	if n==null: return false
	var i:int=n.get_meta("supply_index")
	state["claims"][game.city]=mask(game.city)|(1<<i)
	if i==0:
		game.stock+=REWARDS[0]
		game.status="Rail supply recovered: +4 crystals."
	else:
		state["medkits"]+=1
		game.status="Clinic first-aid kit collected. Press K near an infected citizen."
	pickups.erase(n)
	n.hide()
	n.queue_free()
	game.audio.play("collect")
	return true

func use_medkit()->bool:
	if state["medkits"]<=0: return game.ops.use_medkit()
	var citizen:Node3D=game.nearest_infected()
	if citizen==null:
		game.status="Move within two metres of an infected citizen."
		game.audio.play("deny")
		return false
	if not game.cure_resident(citizen,false): return false
	state["medkits"]-=1
	game.status="Clinic kit used. Citizen cured without spending crystals."
	game.ops.maybe_complete()
	return true

func update_visibility(p:Vector3,angle:float):
	for i in range(shops.size()):
		shops[i].get_node("RoofAndHighWalls").visible=not game.layout.shop_cutaway(p,angle,i)
