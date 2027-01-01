extends RefCounted
# Original local commuter simulation. A boarded citizen is transferred to a
# destination manifest; only that same recorded passenger can later alight.
const Net=preload("res://network.gd")
const WAIT=0
const DEPART=1
const GAP=2
const ARRIVE=3
const OPEN=4
const INITIAL_WAIT=8.0
const DEPART_TIME=2.4
const ARRIVE_TIME=2.4
const DWELL=19.0
const FIRST_GAP=4.0
const MAX_NEW_VISITORS=36
const MAX_PENDING=12
const MAX_LOCAL=45
const WALK_SPEED=2.2
const PUSH_RANGE=1.35
const PUSH_SPEED=4.2
const GAPS=[-11.0,-7.0,-3.0,1.0,5.0,9.0,13.0]
var game:Node
var state:Dictionary=defaults()
var phase:=WAIT
var timer:=0.0
var gap_time:=FIRST_GAP
var destination:=-1
var doors:Array[Dictionary]=[]
var motions:Dictionary={}
var auto_count:=0
var boarded_count:=0
var arrival_count:=0
var board_label:Label3D
var ticket_label:Label3D
var tickets_processed:=0
const TICKET_SPOTS=[Vector3(-10.7,0,-9.85),Vector3(-9.5,0,-9.85),Vector3(.9,0,-9.85),Vector3(2.1,0,-9.85)]
# Test harnesses may suspend scheduled changes when exercising earlier,
# independent campaign subsystems. The actual game always enables them.
var scheduling_enabled:=true

func _init(owner:Node):
	game=owner

static func defaults()->Dictionary:
	return {"pending":{},"services":0,"visitors":0,"transfers":0,"claimed":0}

static func valid_data(value:Variant)->bool:
	if not value is Dictionary or not value.get("pending") is Dictionary: return false
	for k in ["services","visitors","transfers","claimed"]:
		if not value.get(k) is int or value[k]<0 or value[k]>100000000: return false
	if value["visitors"]>MAX_NEW_VISITORS or value["pending"].size()>Net.CITIES.size(): return false
	var total:=0
	for id in value["pending"]:
		if not id is int or id<0 or id>=Net.CITIES.size(): return false
		var list:Variant=value["pending"][id]
		if not list is Array or list.is_empty() or list.size()>MAX_PENDING: return false
		total+=list.size()
		for row in list:
			if not row is Dictionary or not row.get("infected") is bool or not row.get("immune") is bool or not row.get("commuter") is bool: return false
			if row["infected"] and row["immune"]: return false
			if not row.get("appearance") is int or row["appearance"]<0 or row["appearance"]>10000000: return false
			if not row.get("origin") is int or not Net.connected(int(row["origin"]),id): return false
	return total<=value["transfers"]

func restore(value:Variant):
	state=value.duplicate(true) if valid_data(value) else defaults()

func snapshot()->Dictionary:
	return state.duplicate(true)

func pending_count(id:int)->int:
	return state["pending"].get(id,[]).size()

func pending_infected(id:int)->int:
	var count:=0
	for row in state["pending"].get(id,[]):
		if row["infected"]: count+=1
	return count

func next_destination()->int:
	var neighbors:=Net.neighbors(game.city)
	return neighbors[posmod(int(state["services"])+game.city,neighbors.size())]

func reset_stop():
	motions.clear()
	doors.clear()
	phase=WAIT
	timer=0.0
	gap_time=FIRST_GAP
	auto_count=0
	boarded_count=0
	arrival_count=0
	tickets_processed=0
	destination=next_destination()
	if not is_instance_valid(game.train_root): return
	game.train_root.position.x=0
	board_label=Label3D.new()
	board_label.name="LocalServiceBoard"
	game.station_root.add_child(board_label)
	board_label.position=Vector3(6.4,3.1,7.3)
	board_label.text="LOCAL SERVICE  •  WAITING"
	board_label.font_size=32
	board_label.pixel_size=.009
	board_label.outline_size=6
	board_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	board_label.modulate=Color("d0eff2")
	ticket_label=Label3D.new()
	game.station_root.add_child(ticket_label)
	ticket_label.position=Vector3(-10.7,2.50,-10.6)
	ticket_label.text="TICKET DESK"
	ticket_label.font_size=29
	ticket_label.pixel_size=.007
	ticket_label.outline_size=5
	ticket_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	ticket_label.modulate=Color("f6d8a0")
	for car in game.train_root.get_children():
		for name in ["FrontDoorL","FrontDoorR"]:
			var d:Node3D=car.get_node_or_null(name)
			if d==null: continue
			var closed:=d.position.x
			doors.append({"node":d,"closed":closed,"open":closed+(.72 if closed<0 else -.72),"x":d.global_position.x})

func set_doors(open:bool,delta:float=100.0):
	for entry in doors:
		var d:Node3D=entry["node"]
		if is_instance_valid(d): d.position.x=move_toward(d.position.x,float(entry["open"] if open else entry["closed"]),delta*2.8)

func open_service():
	if not scheduling_enabled: return
	phase=OPEN
	timer=0
	auto_count=0
	boarded_count=0
	arrival_count=0
	game.train_root.position.x=0
	destination=next_destination()
	state["services"]+=1
	# 1–3 actual travelers per service, from saved manifests first. If no
	# inbound manifest exists, a limited lifetime supply of new healthy riders
	# makes the platform lively without unbounded population growth.
	var major:bool=int(Net.CITIES[game.city]["people"])>=15
	var limit:=1+posmod(int(state["services"])+game.city,3)+(1 if major else 0)
	var incoming:Array=state["pending"].get(game.city,[])
	for i in range(limit):
		if game.people.size()>=MAX_LOCAL: break
		var row:Dictionary={}
		if not incoming.is_empty():
			row=incoming.pop_front()
		elif int(state["visitors"])<MAX_NEW_VISITORS and pending_count(game.city)==0 and game.people.size()<int(Net.CITIES[game.city]["people"])+(6 if major else 4):
			state["visitors"]+=1
			row={"infected":false,"immune":false,"commuter":true,"appearance":1000+int(state["visitors"]),"origin":destination}
		else: break
		spawn_arrival(row,i)
		arrival_count+=1
	if incoming.is_empty(): state["pending"].erase(game.city)
	else: state["pending"][game.city]=incoming
	game.audio.play("chime")
	game.status="Local service to "+game.cities[destination]+": "+str(arrival_count)+" arriving. Shift to guide the crowd."

func arrival_ready():
	if scheduling_enabled and pending_count(game.city)>0: open_service()

func tick(delta:float):
	if not scheduling_enabled: return
	timer+=delta
	if is_instance_valid(ticket_label):
		var waiting:=0
		for motion in motions.values():
			if motion["kind"]=="ticket": waiting+=1
		ticket_label.text="TICKETS  •  %d waiting   %d issued"%[waiting,tickets_processed]
	if is_instance_valid(board_label):
		board_label.text=text()
		board_label.modulate=Color("a3efce") if phase==OPEN else Color("d0eff2")
	match phase:
		WAIT:
			if timer>=INITIAL_WAIT:
				phase=DEPART
				timer=0.0
				set_doors(false)
		DEPART:
			var f:=clampf(timer/DEPART_TIME,0,1)
			game.train_root.position.x=35*f*f
			if timer>=DEPART_TIME:
				phase=GAP
				timer=0.0
				game.train_root.position.x=58.0
		GAP:
			if timer>=gap_time:
				phase=ARRIVE
				timer=0.0
				game.train_root.position.x=-35
		ARRIVE:
			var f:=clampf(timer/ARRIVE_TIME,0,1)
			game.train_root.position.x=-35*pow(1.0-f,2)
			if timer>=ARRIVE_TIME: open_service()
		OPEN:
			set_doors(true,delta)
			# A couple of commuters seek the train independently, but can
			# abandon their intentions if they notice a planted cluster.
			if timer>=5.0 and auto_count==0:
				auto_count=1
				choose_boarder()
			if timer>=11.0 and auto_count==1:
				auto_count=2
				choose_boarder()
			if timer>=14.0 and auto_count==2 and int(Net.CITIES[game.city]["people"])>=15:
				auto_count=3
				choose_boarder()
			if timer>=DWELL:
				settle_motions(true)
				set_doors(false)
				phase=DEPART
				timer=0.0
				gap_time=10.0+float(posmod(int(state["services"])+game.city,3))*3.0

func gate_for(x:float)->Dictionary:
	var best:=INF
	var result:Dictionary={}
	for entry in doors:
		for gap in GAPS:
			var cost:=absf(x-gap)+absf(float(entry["x"])-gap)
			if cost<best:
				best=cost
				result={"door":float(entry["x"]),"gap":float(gap)}
	return result

func route_to_door(start:Vector3)->Array[Vector3]:
	var gate:=gate_for(start.x)
	if gate.is_empty(): return []
	var x:float=gate["gap"]
	var door:float=gate["door"]
	var stage:=Vector3(x,0,6.5)
	var path:Array[Vector3]=game.layout.route(start,stage)
	if path.is_empty(): return []
	path.append_array([Vector3(x,0,9.1),Vector3(door,0,9.1),Vector3(door,0,9.76)])
	return path

func spawn_arrival(row:Dictionary,index:int):
	if doors.is_empty(): return
	var entry:Dictionary=doors[posmod(index*2+int(state["services"]),doors.size())]
	var gate:=gate_for(float(entry["x"]))
	var x:float=gate["gap"]
	var door:float=gate["door"]
	var p:Node3D=game.human(Vector3(door,0,9.76),row["infected"],false,int(row["appearance"]))
	p.set_meta("immune",row["immune"])
	p.set_meta("commuter",true)
	game.art.attach_luggage(p)
	p.set_meta("attract_after",game.elapsed+.35)
	p.set_meta("heading", PI)
	game.people.append(p)
	var path:Array[Vector3]=[Vector3(door,0,9.1),Vector3(x,0,9.1),Vector3(x,0,6.5)]
	motions[p]={"path":path,"kind":"exit","forced":true,"stage":Vector3(x,0,6.5)}

func choose_boarder():
	if phase!=OPEN or pending_count(destination)>=MAX_PENDING or game.people.size()<=5: return
	var ranked:Array[Dictionary]=[]
	for p in game.people:
		if motions.has(p) or not game.layout.walkable(p.position) or game.elapsed<float(p.get_meta("attract_after",0)): continue
		if p.get_meta("infected") and game.containment.active(game.city): continue
		if int(p.get_meta("bait_id",0))!=0: continue
		var distance:float=p.position.distance_to(Vector3(0,0,6.5))
		var cost:float=distance-(2.0 if p.get_meta("commuter",false) else 0.0)-(1.0 if p.get_meta("ticketed",false) else 0.0)
		if cost<10.5: ranked.append({"person":p,"cost":cost})
	ranked.sort_custom(func(a:Dictionary,b:Dictionary): return a["cost"]<b["cost"])
	for candidate in ranked:
		if start_boarding(candidate["person"],false): return

func send_to_ticket_desk(person:Node3D)->bool:
	if not game.people.has(person) or person.get_meta("ticketed",false) or not game.layout.walkable(person.position): return false
	var reserved:Array=[]
	for m in motions.values():
		if m["kind"]=="ticket": reserved.append(m["stage"])
	for slot in TICKET_SPOTS:
		var point:Vector3=game.layout.safe_position(slot)
		if point in reserved: continue
		var path:Array[Vector3]=game.layout.route(person.position,point)
		if path.is_empty(): continue
		motions[person]={"path":path,"kind":"ticket","forced":false,"stage":point,"wait":2.5}
		return true
	return false

func start_boarding(person:Node3D,forced:bool)->bool:
	if phase!=OPEN or not game.people.has(person) or pending_count(destination)>=MAX_PENDING: return false
	if not game.layout.walkable(person.position) or timer>=DWELL-2.0: return false
	if person.get_meta("infected") and game.containment.active(game.city):
		if forced: game.status="Clinic screening holds infected passengers; cure them first."
		return false
	var path:=route_to_door(person.position)
	if path.is_empty(): return false
	# Don't send an autonomous boarder racing for a train it cannot catch.
	var length:=0.0
	var previous:Vector3=person.position
	for point in path:
		length+=previous.distance_to(point)
		previous=point
	if length/WALK_SPEED>DWELL-timer: return false
	motions[person]={"path":path,"kind":"board","forced":forced,"stage":path[0]}
	person.set_meta("bait_id",0)
	person.set_meta("bait_path",[])
	if forced: game.status="Passenger redirected toward the train for "+game.cities[destination]+"."
	return true

func special_first(person:Node3D)->bool:
	if not motions.has(person): return false
	var move:Dictionary=motions[person]
	return move["kind"]=="exit" or move["forced"] or not game.layout.walkable(person.position)

func cancel_for_lure(person:Node3D):
	if motions.has(person) and motions[person]["kind"] in ["board","ticket","wait"] and not special_first(person):
		motions.erase(person)

func step_special(person:Node3D,delta:float)->bool:
	if not motions.has(person): return false
	var move:Dictionary=motions[person]
	var path:Array=move["path"]
	var prior:=person.position
	var remaining:=minf(delta,.25)*WALK_SPEED
	while not path.is_empty() and remaining>0:
		var goal:Vector3=path[0]
		var offset:=goal-person.position
		if offset.length()<.015:
			person.position=goal
			path.pop_front()
			continue
		var step:=minf(remaining,offset.length())
		person.rotation.y=atan2(-offset.x,-offset.z)
		person.position+=offset.normalized()*step
		remaining-=step
		if person.position.distance_to(goal)<.015:
			person.position=goal
			path.pop_front()
	var moving:=prior.distance_to(person.position)>.001
	var activity:String=move["kind"] if path.is_empty() else ""
	game.art.animate_person(person,game.elapsed,moving,delta,prior.distance_to(person.position)/maxf(.001,minf(delta,.25)),activity)
	if path.is_empty():
		if move["kind"]=="wait":
			move["wait"]=float(move["wait"])-minf(delta,.25)
			if move["wait"]>0: return true
			motions.erase(person)
		if move["kind"]=="ticket":
			person.rotation.y=0
			move["wait"]=float(move["wait"])-minf(delta,.25)
			if move["wait"]>0: return true
			person.set_meta("ticketed",true)
			game.art.trigger_action(person,"ticket",.6)
			tickets_processed+=1
		motions.erase(person)
		if move["kind"]=="board":
			transfer(person)
		else:
			person.set_meta("heading",PI)
			person.set_meta("attract_after",game.elapsed+.25)
			if move["kind"]=="exit" and game.outbreak.enabled:
				if posmod(int(person.get_meta("appearance")),3)==0: send_to_ticket_desk(person)
				elif posmod(int(person.get_meta("appearance")),3)==1: wait_on_platform(person)
	return true

func wait_on_platform(person:Node3D)->bool:
	var reserved:Array=[]
	for m in motions.values():
		if m["kind"]=="wait": reserved.append(m["stage"])
	for x in [-13.0,-5.0,3.0,11.0]:
		var stage:=Vector3(x,0,6.2)
		if stage in reserved: continue
		var path:Array[Vector3]=game.layout.route(person.position,stage)
		if path.is_empty(): continue
		motions[person]={"path":path,"kind":"wait","forced":false,"stage":stage,"wait":4.0}
		return true
	return false

func transfer(person:Node3D)->bool:
	if not game.people.has(person): return false
	if person.get_meta("infected") and game.containment.active(game.city):
		person.position=game.layout.safe_position(Vector3(person.position.x,0,6.5))
		motions.erase(person)
		person.set_meta("attract_after",game.elapsed+2.0)
		game.containment.state["intercepted"]+=1
		game.status="Screening intercepted an infected traveler."
		return false
	if pending_count(destination)>=MAX_PENDING:
		person.position=game.layout.safe_position(Vector3(person.position.x,0,6.5))
		return false
	var list:Array=state["pending"].get(destination,[])
	list.append({"infected":bool(person.get_meta("infected")),"immune":bool(person.get_meta("immune")),"commuter":true,"appearance":int(person.get_meta("appearance",0)),"origin":game.city})
	state["pending"][destination]=list
	state["transfers"]+=1
	boarded_count+=1
	var sick:bool=person.get_meta("infected")
	if sick:
		game.outbreak.state["last_origin"]=game.city
		game.outbreak.state["last_dest"]=destination
	game.people.erase(person)
	motions.erase(person)
	person.hide()
	person.queue_free()
	game.status=("Infected passenger boarded: " if sick else "Passenger boarded: ")+game.cities[destination]+"."
	return true

func settle_motions(keep_tickets:bool=false):
	for p in motions.keys():
		if keep_tickets and motions[p]["kind"]=="ticket" and is_instance_valid(p) and game.people.has(p): continue
		motions.erase(p)
		if not is_instance_valid(p) or not game.people.has(p): continue
		if not game.layout.walkable(p.position):
			var gate:=gate_for(p.position.x)
			var x:float=gate.get("gap",1.0)
			p.position=game.layout.safe_position(Vector3(x,0,6.5))
		p.set_meta("heading",PI)

func prepare_express():
	settle_motions()
	set_doors(false)
	if is_instance_valid(game.train_root): game.train_root.position.x=0
	phase=WAIT
	timer=0

func save_position(person:Node3D)->Vector3:
	if game.layout.walkable(person.position): return person.position
	var gate:=gate_for(person.position.x)
	return game.layout.safe_position(Vector3(float(gate.get("gap",1.0)),0,6.5))

func push_nearby(previous:Vector3,current:Vector3,delta:float)->int:
	var diff:=current-previous
	diff.y=0
	if diff.length()<.001: return 0
	var dir:=diff.normalized()
	var pushed:=0
	for p in game.people.duplicate():
		if not is_instance_valid(p) or not game.layout.walkable(p.position): continue
		var offset:Vector3=p.position-current
		if offset.length()>PUSH_RANGE or offset.dot(dir)<-.25 or not game.layout.line_clear(current,p.position): continue
		if motions.has(p) and special_first(p): continue
		var distance:=minf(delta,.25)*PUSH_SPEED
		var target:Vector3=p.position+dir*distance
		var moved:=false
		# If the straight push is blocked, allow only a collision-safe slide.
		for candidate in [target,Vector3(target.x,0,p.position.z),Vector3(p.position.x,0,target.z)]:
			if p.position.distance_to(candidate)>.005 and game.layout.line_clear(p.position,candidate):
				p.position=candidate
				moved=true
				break
		if not moved: continue
		motions.erase(p)
		p.set_meta("bait_id",0)
		p.set_meta("bait_path",[])
		p.set_meta("attract_after",game.elapsed+3.0)
		p.set_meta("heading",atan2(dir.x,dir.z))
		p.set_meta("pushed_until",game.elapsed+.35)
		game.art.trigger_action(p,"stagger",.40)
		pushed+=1
		# A forward push near an open platform becomes a boarding order;
		# the passenger follows the real gap and doorway, rather than sliding
		# through the train or inaccessible tracks.
		if phase==OPEN and dir.z>.45 and p.position.z>=5.65 and absf(p.position.x)<16.0:
			start_boarding(p,true)
	return pushed

func text()->String:
	match phase:
		WAIT: return "NEXT LOCAL: %s  ·  %ds" % [game.cities[next_destination()],ceili(maxf(0,INITIAL_WAIT-timer)+DEPART_TIME+gap_time+ARRIVE_TIME)]
		DEPART: return "LOCAL SERVICE: departing"
		GAP: return "NEXT LOCAL: %s  ·  %ds" % [game.cities[next_destination()],ceili(maxf(0,gap_time-timer)+ARRIVE_TIME)]
		ARRIVE: return "LOCAL ARRIVING: "+game.cities[next_destination()]
		OPEN: return "DOORS OPEN  ·  %s  ·  %ds  ·  %d boarded" % [game.cities[destination],ceili(maxf(0,DWELL-timer)),boarded_count]
	return ""
