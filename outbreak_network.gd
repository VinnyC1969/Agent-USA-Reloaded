extends RefCounted
# Low-cost simulation of the original AGENT 64 rail network. Every remote
# resident is a durable data record, not a rendered scene node. Transfers
# use the same passenger manifests as the visible station trains.
const Net=preload("res://network.gd")
const Layout=preload("res://station_layout.gd")
const Rail=preload("res://rail_service.gd")
const STEP:=14.0
const MAX_WAVES:=1000000
var game:Node
var enabled:=true
var state:Dictionary=defaults()

func _init(owner:Node):
	game=owner

static func defaults()->Dictionary:
	return {"remote":{},"seeds":range(18),"clock":0.0,"ticks":0,"spread":0,"transfers":0,"cursor":0,"last_origin":-1,"last_dest":-1,"endless":false,"source":Net.TARGET,"defeated":0,"slot":0}

static func valid_person(row:Variant)->bool:
	if not row is Dictionary: return false
	var p:Variant=row.get("position")
	var h:Variant=row.get("heading")
	if not p is Vector3 or not p.is_finite() or absf(p.x)>=100 or absf(p.y)>=100 or absf(p.z)>=100: return false
	if not (h is int or h is float) or not is_finite(float(h)): return false
	if not row.get("infected") is bool or not row.get("immune") is bool or (row["infected"] and row["immune"]): return false
	if not row.get("commuter") is bool: return false
	return row.get("appearance") is int and row["appearance"]>=0 and row["appearance"]<=10000000

static func valid_data(v:Variant)->bool:
	if not v is Dictionary or not v.get("remote") is Dictionary: return false
	for k in ["ticks","spread","transfers","cursor","last_origin","last_dest","source","defeated"]:
		if not v.get(k) is int: return false
	for k in ["ticks","spread","transfers"]:
		if v[k]<0 or v[k]>100000000: return false
	if v["cursor"]<0 or v["cursor"]>=Net.CITIES.size() or v["source"]<0 or v["source"]>=Net.CITIES.size(): return false
	if not v.get("slot",0) is int or v.get("slot",0)<0 or v.get("slot",0)>=Layout.SOURCE_POINTS.size(): return false
	if not v.get("endless") is bool or v["defeated"]<0 or v["defeated"]>MAX_WAVES: return false
	if not v["endless"] and (v["source"]!=Net.TARGET or v["defeated"]!=0): return false
	if not v.get("seeds") is Array or v["seeds"].size()<2 or v["seeds"].size()>Net.CITIES.size() or not 0 in v["seeds"] or not 1 in v["seeds"]: return false
	var seen:Dictionary={}
	for id in v["seeds"]:
		if not id is int or id<0 or id>=Net.CITIES.size() or seen.has(id): return false
		seen[id]=true
	var clock:Variant=v.get("clock")
	if not (clock is float or clock is int) or not is_finite(float(clock)) or clock<0 or clock>=STEP: return false
	var a:int=v["last_origin"]
	var b:int=v["last_dest"]
	if a!=-1 or b!=-1:
		if not Net.connected(a,b): return false
	if v["remote"].size()>=Net.CITIES.size(): return false
	for id in v["remote"]:
		if not id is int or id<0 or id>=Net.CITIES.size(): return false
		var rows:Variant=v["remote"][id]
		if not rows is Array or rows.size()>100: return false
		for row in rows:
			if not valid_person(row): return false
	return true

func reset(endless:bool=false):
	state=defaults()
	state["endless"]=endless
	if endless:
		state["source"]=randi_range(1,Net.CITIES.size()-1)
		state["slot"]=randi_range(0,Layout.SOURCE_POINTS.size()-1)
	# New missions start with a regional outbreak instead of infecting every
	# city at launch, making the spread visible. Legacy saves retain their
	# existing baseline (defaults above).
	state["seeds"]=[0,1]
	if not state["source"] in state["seeds"]: state["seeds"].append(state["source"])

func restore(value:Variant):
	state=value.duplicate(true) if valid_data(value) else defaults()

func snapshot()->Dictionary:
	return state.duplicate(true)

func rows(id:int)->Array:
	# Called only for unloaded stations. The visited flag is independent
	# from the remotely simulated population.
	if game.city_states.has(id): return game.city_states[id]["people"]
	if not state["remote"].has(id): state["remote"][id]=game.initial_residents(id)
	return state["remote"][id]

func take_unvisited(id:int)->Array:
	if not state["remote"].has(id): return game.initial_residents(id)
	var result:Array=state["remote"][id]
	state["remote"].erase(id)
	return result

func count_infected(rows_list:Array)->int:
	var count:=0
	for row in rows_list:
		if row["infected"]: count+=1
	return count

func unloaded_infected(id:int)->int:
	if game.city_states.has(id): return count_infected(game.city_states[id]["people"])
	if state["remote"].has(id): return count_infected(state["remote"][id])
	return game.initial_infected(id)

func network_infected()->int:
	var count:=0
	for id in range(Net.CITIES.size()): count+=game.infection_count(id)
	return count

func alert_text()->String:
	var dest:int=state["last_dest"]
	if dest<0: return "Monitoring intercity rail traffic"
	return "Infected rail transfer: %s → %s" % [game.cities[state["last_origin"]],game.cities[dest]]

func tick(delta:float):
	if not enabled: return
	# Cap time per call so suspended windows do not cause catch-up bursts.
	state["clock"]+=clampf(delta,0.0,STEP)
	if state["clock"]>=STEP:
		state["clock"]-=STEP
		step()

func receive(id:int):
	if id==game.city: return # Actual doors and platform walkers own local arrivals.
	var pending:Array=game.rail.state["pending"].get(id,[])
	if pending.is_empty(): return
	var residents:=rows(id)
	var amount:=mini(2,mini(pending.size(),maxi(0,Rail.MAX_LOCAL-residents.size())))
	for i in range(amount):
		var row:Dictionary=pending.pop_front()
		residents.append({"position":Vector3(-7+float(i)*4,0,6.25),"heading":PI,"infected":row["infected"],"immune":row["immune"],"commuter":true,"appearance":row["appearance"]})
	if pending.is_empty(): game.rail.state["pending"].erase(id)
	else: game.rail.state["pending"][id]=pending

func infect_one(residents:Array)->bool:
	var candidates:Array[int]=[]
	for i in range(residents.size()):
		if not residents[i]["infected"] and not residents[i]["immune"]: candidates.append(i)
	if candidates.is_empty(): return false
	residents[candidates[randi_range(0,candidates.size()-1)]]["infected"]=true
	state["spread"]+=1
	return true

func spread_at(id:int):
	if id==game.city: return
	var residents:=rows(id)
	var count:=count_infected(residents)
	var source:bool=id==game.source_city() and not game.bomb_disabled
	var rate:float=game.mode_rules()["spread"]
	# At most one remote contact infection per station per step; more
	# crowded outbreaks are faster, and immunity is never bypassed.
	var probability:=clampf(rate*1.5+float(count)*.025,0.0,.70)
	if state["endless"]: probability=minf(.85,probability+minf(.18,float(state["defeated"])*.015))
	if (count>0 and randf()<probability) or (source and int(state["ticks"])%2==0):
		infect_one(residents)

func send_passenger(origin:int,dest:int,prefer_infected:bool=true)->bool:
	if origin==game.city or not Net.connected(origin,dest) or game.rail.pending_count(dest)>=Rail.MAX_PENDING: return false
	var residents:=rows(origin)
	if residents.size()<=5: return false
	# Arrival capacity includes waiting manifests, to avoid indefinitely
	# stranding passengers. This is a small schematic game population.
	var capacity:int=game.people.size() if dest==game.city else rows(dest).size()
	if capacity+game.rail.pending_count(dest)>=Rail.MAX_LOCAL: return false
	var candidates:Array[int]=[]
	var eligible:Array[int]=[]
	for i in range(residents.size()):
		if residents[i]["infected"]:
			if game.containment.active(origin): continue
			candidates.append(i)
		eligible.append(i)
	if eligible.is_empty(): return false
	var index:=eligible[randi_range(0,eligible.size()-1)]
	if prefer_infected and not candidates.is_empty(): index=candidates[randi_range(0,candidates.size()-1)]
	var before:int=game.infection_count(dest)
	var row:Dictionary=residents.pop_at(index)
	var waiting:Array=game.rail.state["pending"].get(dest,[])
	waiting.append({"infected":row["infected"],"immune":row["immune"],"commuter":true,"appearance":row.get("appearance",origin*31+index),"origin":origin})
	game.rail.state["pending"][dest]=waiting
	game.rail.state["transfers"]+=1
	state["transfers"]+=1
	if row["infected"]:
		state["last_origin"]=origin
		state["last_dest"]=dest
		if before==0:
			game.status="OUTBREAK ALERT: infected traveler headed to "+game.cities[dest]+"."
			game.audio.play("alert")
	return true

func step():
	state["ticks"]+=1
	# First arrive previously dispatched riders, then contacts, then new
	# departures. A person cannot be counted at both stations.
	for id in range(Net.CITIES.size()):
		if id!=game.city: receive(id)
	for id in range(Net.CITIES.size()):
		if id!=game.city: spread_at(id)
	# Rotate service origins and destinations rather than spawn infections
	# out of thin air. A remote train also carries healthy riders.
	var start:int=state["cursor"]
	for offset in range(Net.CITIES.size()):
		var origin:=posmod(start+offset,Net.CITIES.size())
		if origin==game.city: continue
		var links:=Net.neighbors(origin)
		var index:=posmod(int(state["ticks"])+origin,links.size())
		var moved:=false
		for hop in range(links.size()):
			if send_passenger(origin,links[(index+hop)%links.size()],int(state["ticks"])%3!=0):
				moved=true
				break
		if moved:
			state["cursor"]=(origin+1)%Net.CITIES.size()
			break

func next_wave()->int:
	var previous:int=state["source"]
	state["defeated"]=mini(MAX_WAVES,int(state["defeated"])+1)
	var choice:=randi_range(0,Net.CITIES.size()-2)
	if choice>=previous: choice+=1
	state["source"]=choice
	state["slot"]=(int(state.get("slot",0))+randi_range(1,Layout.SOURCE_POINTS.size()-1))%Layout.SOURCE_POINTS.size()
	# The new fictional energy source creates a small fresh outbreak.
	# Previously cured residents retain immunity; fresh travelers may enter
	# only if there is room and everyone at the station is immune.
	var residents:=rows(choice)
	var seeded:=false
	for i in range(2+mini(2,floori(float(state["defeated"])/3.0))):
		if infect_one(residents): seeded=true
		else: break
	if not seeded and count_infected(residents)==0 and residents.size()<Rail.MAX_LOCAL:
		residents.append({"position":game.layout.safe_position(Layout.SOURCE_POINTS[int(state["slot"])]+Vector3(0,0,1.5)),"heading":0.0,"infected":true,"immune":false,"commuter":true,"appearance":500000+int(state["defeated"])})
		state["spread"]+=1
	return choice
