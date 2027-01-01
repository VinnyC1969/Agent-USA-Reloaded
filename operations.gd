extends RefCounted
# Optional field objectives are original to Agent 64. Stable slot indices
# preserve the same targets and caches on each visit, independent of RNG.
const Net=preload("res://network.gd")
const SLOTS:=[
	Vector3(-15.2,0,4),Vector3(-4.8,0,-7.65),Vector3(-19,0,-11.5),
	Vector3(5.5,0,-13.5),Vector3(14.3,0,-4.5),Vector3(19.4,0,5),
	Vector3(-12,0,2.2),Vector3(3,0,4),Vector3(-8,0,-13.8),
	Vector3(2.65,0,-8.6),Vector3(-16,0,-2.4),Vector3(13.5,0,3.8),
	Vector3(-4.8,0,0),Vector3(-12.6,0,-9.2),Vector3(8.5,0,-4.6)
]
const MISSIONS:=[
	{"title":"Motor City Relay","mode":"scan","targets":[6,1],"cache":11,"reward":5,"hint":"Recalibrate the plaza and ticket-hall relays."},
	{"title":"Windy City Recovery","mode":"recover","targets":[2,7,9],"cache":4,"reward":7,"hint":"Retrieve three lost research cases."},
	{"title":"Manhattan Lockdown","mode":"contain","targets":[9],"cache":10,"reward":9,"hint":"Log the terminal, clear local infections and disable any active source here."},
	{"title":"Lakefront Culture","mode":"grow","targets":[],"cache":5,"reward":6,"goal":2,"hint":"Plant and personally harvest two crystals aged 10 seconds or more."},
	{"title":"Three Rivers Survey","mode":"scan","targets":[0,3,14],"cache":13,"reward":7,"hint":"Read three field relays around the station grounds."},
	{"title":"Civic Archive","mode":"recover","targets":[1,8],"cache":11,"reward":5,"hint":"Recover the missing archive cases."},
	{"title":"Harbor Research","mode":"grow","targets":[],"cache":2,"reward":6,"goal":2,"hint":"Harvest two of your planted crystals aged 10 seconds or more."},
	{"title":"Capital Clearance","mode":"contain","targets":[9],"cache":0,"reward":7,"hint":"File a terminal report and clear every local infection."},
	{"title":"Peachtree Signals","mode":"scan","targets":[5,13],"cache":6,"reward":5,"hint":"Calibrate the signal pair in the plaza and hall."},
	{"title":"Biscayne Samples","mode":"recover","targets":[3,12,5],"cache":9,"reward":7,"hint":"Bring three coastal research cases back into circulation."},
	{"title":"Gateway Certificate","mode":"contain","targets":[8],"cache":4,"reward":7,"hint":"Log the perimeter terminal and clear local infection."},
	{"title":"Crossroads Network","mode":"scan","targets":[10,1,11],"cache":3,"reward":7,"hint":"Reconnect all three field relays."},
	{"title":"Alpine Cultivation","mode":"grow","targets":[],"cache":6,"reward":6,"goal":2,"hint":"Harvest two mature, personally planted crystal clusters."},
	{"title":"Wasatch Dispatch","mode":"recover","targets":[2,14],"cache":7,"reward":5,"hint":"Retrieve the two missing dispatch cases."},
	{"title":"Pacific Transmitters","mode":"scan","targets":[0,9,5],"cache":8,"reward":7,"hint":"Activate three monitoring relays across the concourse."},
	{"title":"Bay Containment","mode":"contain","targets":[13],"cache":11,"reward":7,"hint":"Record the control terminal and cure every local infection."},
	{"title":"Sound Research Recovery","mode":"recover","targets":[1,4],"cache":0,"reward":5,"hint":"Recover two Puget Sound research cases."},
	{"title":"North Star Nursery","mode":"grow","targets":[],"cache":9,"reward":6,"goal":2,"hint":"Personally harvest two planted clusters aged 10 seconds or more."},
	{"title":"Cascade Relay","mode":"scan","targets":[0,9,5],"cache":11,"reward":6,"hint":"Calibrate all three station relays."},
	{"title":"Valley Samples","mode":"recover","targets":[1,4],"cache":11,"reward":6,"hint":"Recover both research cases."},
	{"title":"Neon Signal Survey","mode":"scan","targets":[0,9,5],"cache":11,"reward":6,"hint":"Calibrate all three station relays."},
	{"title":"Sonoran Nursery","mode":"grow","targets":[],"cache":11,"reward":6,"hint":"Personally harvest two planted crystals aged 10 seconds or more.","goal":2},
	{"title":"Mesa Research","mode":"recover","targets":[1,4],"cache":11,"reward":6,"hint":"Recover both research cases."},
	{"title":"Trinity Dispatch","mode":"contain","targets":[9],"cache":0,"reward":6,"hint":"Log the terminal and clear local infection."},
	{"title":"Gulf Recovery","mode":"recover","targets":[1,4],"cache":11,"reward":6,"hint":"Recover both research cases."},
	{"title":"Crescent Clearance","mode":"contain","targets":[9],"cache":0,"reward":6,"hint":"Log the terminal and clear local infection."},
	{"title":"Bluff Relay","mode":"scan","targets":[0,9,5],"cache":11,"reward":6,"hint":"Calibrate all three station relays."},
	{"title":"Music District Archive","mode":"recover","targets":[1,4],"cache":11,"reward":6,"hint":"Recover both research cases."},
	{"title":"Queen City Clearance","mode":"contain","targets":[9],"cache":0,"reward":6,"hint":"Log the terminal and clear local infection."},
	{"title":"Great Lakes Nursery","mode":"grow","targets":[],"cache":11,"reward":6,"hint":"Personally harvest two planted crystals aged 10 seconds or more.","goal":2}
]
const GEARS:=["Radar amplifier","Emergency medkit","Growth stabilizer"]
const INTERACT_RANGE:=1.65
const BASE_RADAR:=13.0

var game:Node
var state:Dictionary=defaults()
var world:Node3D
var targets:Array[Dictionary]=[]

func _init(owner:Node):
	game=owner

static func defaults() -> Dictionary:
	return {"cities":{},"scanner":0,"medkits":0,"stabilizers":0}

static func mission(id:int) -> Dictionary:
	return MISSIONS[clampi(id,0,MISSIONS.size()-1)]

static func empty_record() -> Dictionary:
	return {"mask":0,"harvests":0,"completed":false,"cache":false}

static func full_mask(id:int) -> int:
	return (1 << mission(id)["targets"].size())-1

static func bit_count(mask:int) -> int:
	var count:=0
	while mask>0:
		count+=mask&1
		mask >>= 1
	return count

static func valid_data(value:Variant) -> bool:
	if not value is Dictionary: return false
	var data:Dictionary=value
	for key in ["scanner","medkits","stabilizers"]:
		if not data.get(key) is int or data[key]<0 or data[key]>ceili(float(MISSIONS.size())/3.0): return false
	if not data.get("cities") is Dictionary or data["cities"].size()>MISSIONS.size(): return false
	var claimed:=[0,0,0]
	for id in data["cities"]:
		if not id is int or id<0 or id>=MISSIONS.size(): return false
		var rec:Variant=data["cities"][id]
		if not rec is Dictionary: return false
		if not rec.get("mask") is int or rec["mask"]<0 or rec["mask"]>full_mask(id): return false
		if not rec.get("harvests") is int or rec["harvests"]<0 or rec["harvests"]>int(mission(id).get("goal",0)): return false
		if not rec.get("completed") is bool or not rec.get("cache") is bool: return false
		if rec["completed"]:
			if mission(id)["mode"]=="grow":
				if rec["harvests"]!=mission(id)["goal"]: return false
			elif rec["mask"]!=full_mask(id): return false
		if rec["cache"]: claimed[id%3]+=1
	return data["scanner"]==claimed[0] and data["medkits"]<=claimed[1] and data["stabilizers"]<=claimed[2]

func reset():
	state=defaults()

func restore(value:Variant):
	state=value.duplicate(true) if valid_data(value) else defaults()

func snapshot() -> Dictionary:
	return state.duplicate(true)

func record(id:int,create:bool=false) -> Dictionary:
	if state["cities"].has(id): return state["cities"][id]
	var rec:=empty_record()
	if create: state["cities"][id]=rec
	return rec

func completed_count() -> int:
	var count:=0
	for rec in state["cities"].values():
		if rec["completed"]: count+=1
	return count

func radar_range() -> float:
	return BASE_RADAR+3.0*float(state["scanner"])

func progress_text(id:int) -> String:
	var rec:=record(id)
	var m:=mission(id)
	if rec["completed"]: return "COMPLETE"
	match m["mode"]:
		"grow": return "%d / %d mature harvests" % [rec["harvests"],m["goal"]]
		"scan": return "%d / %d relay signals" % [bit_count(rec["mask"]),m["targets"].size()]
		"recover": return "%d / %d cases recovered" % [bit_count(rec["mask"]),m["targets"].size()]
		"contain":
			var logged:bool=rec["mask"]==full_mask(id)
			var secure:bool=game.is_city_secured(id)
			return "%s  /  %s" % ["Report logged" if logged else "Log pending","secured" if secure else "clear outbreak"]
	return ""

func build():
	if is_instance_valid(world):
		var parent:=world.get_parent()
		if parent!=null: parent.remove_child(world)
		world.queue_free()
	targets.clear()
	world=Node3D.new()
	world.name="FieldOperations"
	game.add_child(world)
	var id:int=game.city
	var m:=mission(id)
	var rec:=record(id)
	if not rec["completed"]:
		for i in range(m["targets"].size()):
			if int(rec["mask"])&(1<<i): continue
			spawn_target(int(m["targets"][i]),String(m["mode"]),i)
	if not rec["cache"]:
		spawn_target(int(m["cache"]),"equipment",-1)

func spawn_target(slot:int,kind:String,index:int):
	var n:=Node3D.new()
	world.add_child(n)
	var location:Vector3=game.layout.safe_position(SLOTS[slot])
	n.position=location
	n.name="EquipmentCache" if kind=="equipment" else "MissionTarget"+str(index+1)
	var a=game.art
	var color:=Color("75e5b3") if kind=="equipment" else Color("f4bd64")
	var bright:Material=a.material(color,.48,0,null,true)
	var shell:Material=a.material(Color("324b52") if kind=="equipment" else Color("5b5140"),.58)
	var dark:Material=a.material(Color("212d36"),.75)
	var metal:Material=a.material(Color("a4b6ad"),.42,.2)
	var lift:=.09 if game.layout.in_hall(location) else .02
	var base:=Vector3(0,lift,0)
	var label_text:="FIELD CACHE" if kind=="equipment" else ("RELAY "+str(index+1) if kind=="scan" else ("CASE "+str(index+1) if kind=="recover" else "REPORT TERMINAL"))
	if kind in ["scan","contain"]:
		a.box(n,base+Vector3(0,.12,0),Vector3(.62,.24,.55),dark)
		a.cyl(n,base+Vector3(0,.52,0),.10,.17,.80,metal,12)
		a.box(n,base+Vector3(0,.92,0),Vector3(.62,.37,.42),shell)
		a.box(n,base+Vector3(0,.96,.225),Vector3(.45,.19,.04),bright)
		a.box(n,base+Vector3(0,.96,-.225),Vector3(.45,.19,.04),bright)
		if kind=="scan":
			a.cyl(n,base+Vector3(0,1.25,0),.035,.055,.44,metal,12)
			a.ellipsoid(n,base+Vector3(0,1.50,0),Vector3(.20,.20,.20),bright)
		else:
			a.box(n,base+Vector3(0,.76,0),Vector3(.68,.08,.47),bright)
	else:
		a.box(n,base+Vector3(0,.23,0),Vector3(.73,.46,.55),shell)
		a.box(n,base+Vector3(0,.465,0),Vector3(.76,.10,.58),metal)
		for x in [-.26,.26]:
			a.box(n,base+Vector3(x,.24,0),Vector3(.09,.48,.58),dark)
		a.box(n,base+Vector3(0,.32,.285),Vector3(.27,.15,.03),bright)
		if kind=="equipment":
			a.box(n,base+Vector3(0,.53,0),Vector3(.29,.025,.075),bright)
			a.box(n,base+Vector3(0,.53,0),Vector3(.075,.025,.29),bright)
	var ring:=TorusMesh.new()
	ring.inner_radius=.43
	ring.outer_radius=.49
	var pulse:MeshInstance3D=a.piece(n,base+Vector3(0,.035,0),ring,bright)
	pulse.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pulse.name="Locator"
	var label:=Label3D.new()
	n.add_child(label)
	label.text=label_text
	label.position.y=1.77 if kind=="scan" else (1.37 if kind=="contain" else .83)
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size=32
	label.pixel_size=.007
	label.outline_size=6
	label.modulate=color
	targets.append({"node":n,"kind":kind,"index":index,"label":label_text})

func nearby_target() -> Dictionary:
	var best:=INTERACT_RANGE
	var selected:Dictionary={}
	for t in targets:
		var n:Node3D=t["node"]
		if not is_instance_valid(n): continue
		var d:float=game.agent.position.distance_to(n.position)
		if d<best and game.layout.line_clear(game.agent.position,n.position):
			selected=t
			best=d
	return selected

func nearest_text() -> String:
	var near:=nearby_target()
	if not near.is_empty(): return "G  Interact: "+String(near["label"])
	var selected:Dictionary={}
	var best:=INF
	for t in targets:
		var n:Node3D=t["node"]
		if not is_instance_valid(n): continue
		var d:float=game.agent.position.distance_to(n.position)
		if d<best:
			best=d
			selected=t
	if selected.is_empty(): return "J  View all field operations"
	return "%s  ·  %.1f m" % [selected["label"],best]

func interact() -> bool:
	var t:=nearby_target()
	if t.is_empty():
		game.status="Move near an amber objective or mint equipment cache, then press G."
		game.audio.play("deny")
		return false
	var id:int=game.city
	var rec:=record(id,true)
	if t["kind"]=="equipment":
		if rec["cache"]: return false
		rec["cache"]=true
		match id%3:
			0: state["scanner"]+=1
			1: state["medkits"]+=1
			2: state["stabilizers"]+=1
		game.status=GEARS[id%3]+" collected."
	else:
		var bit:int=1<<int(t["index"])
		if int(rec["mask"])&bit: return false
		rec["mask"]=int(rec["mask"])|bit
		game.status=String(t["label"])+" logged."
	var n:Node3D=t["node"]
	targets.erase(t)
	n.hide()
	n.queue_free()
	game.audio.play("collect")
	maybe_complete()
	game.radar.queue_redraw()
	return true

func mission_ready(id:int) -> bool:
	var rec:=record(id)
	var m:=mission(id)
	if rec["completed"]: return false
	if m["mode"]=="grow": return rec["harvests"]>=m["goal"]
	if rec["mask"]!=full_mask(id): return false
	if m["mode"]=="contain": return game.is_city_secured(id)
	return true

func maybe_complete() -> bool:
	var id:int=game.city
	if not mission_ready(id): return false
	var m:=mission(id)
	var rec:=record(id,true)
	rec["completed"]=true
	game.stock+=int(m["reward"])
	game.status="FIELD OPERATION COMPLETE: "+String(m["title"])+"  +%d crystals" % m["reward"]
	game.audio.play("win")
	return true

func on_harvest(planted:bool,age:float) -> int:
	if not planted or age<10.0: return 0
	var id:int=game.city
	if mission(id)["mode"]=="grow":
		var rec:=record(id,true)
		if not rec["completed"]: rec["harvests"]=mini(int(rec["harvests"])+1,int(mission(id)["goal"]))
	if state["stabilizers"]>0:
		state["stabilizers"]-=1
		return 2
	return 0

func use_medkit() -> bool:
	if state["medkits"]<=0:
		game.status="No emergency medkits. Look for equipment caches."
		game.audio.play("deny")
		return false
	var person:Node3D=game.nearest_infected()
	if person==null:
		game.status="Move within two metres of an infected citizen."
		game.audio.play("deny")
		return false
	if not game.cure_resident(person,false): return false
	state["medkits"]-=1
	game.status="Emergency medkit used. Citizen cured without spending crystals."
	maybe_complete()
	return true

func animate(time:float) -> void:
	for t in targets:
		var n:Node3D=t["node"]
		if is_instance_valid(n):
			var pulse:Node3D=n.get_node("Locator")
			var f:=1.0+sin(time*2.4+float(t["index"])*.7)*.08
			pulse.scale=Vector3(f,1,f)
