extends RefCounted
const Net = preload("res://network.gd")
const Ops=preload("res://operations.gd")
const District=preload("res://district.gd")
const RailService=preload("res://rail_service.gd")
const Atmosphere=preload("res://atmosphere.gd")
const Containment=preload("res://containment.gd")
const Outbreak=preload("res://outbreak_network.gd")
const MODES := [
	{"name":"CASUAL","stock":15,"cure":1,"bomb":15,"spread":.07,"extra":-1,"pulse":17.0,"description":"More starting crystals, cheaper cures and slower spread."},
	{"name":"STANDARD","stock":8,"cure":2,"bomb":25,"spread":.15,"extra":0,"pulse":12.0,"description":"The original balanced Alpha 0.9.1 campaign."},
	{"name":"CHALLENGE","stock":6,"cure":3,"bomb":35,"spread":.26,"extra":1,"pulse":8.0,"description":"Faster outbreaks, more infected citizens and expensive cures."}
]
const VERSION:=1
const MAGIC:="AGENT64_CAMPAIGN"
const DEFAULT_FILE:="user://agent64_campaign_v1.save"

static func valid_number(value:Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))

static func valid_position(value:Variant) -> bool:
	return value is Vector3 and value.is_finite() and absf(value.x)<100 and absf(value.y)<100 and absf(value.z)<100

static func valid_state(data:Variant) -> bool:
	if not data is Dictionary: return false
	if data.get("magic","")!=MAGIC or data.get("version",-1)!=VERSION: return false
	for key in ["city","difficulty","stock","cured","selected"]:
		if not data.get(key) is int: return false
	if data["city"]<0 or data["city"]>=Net.CITIES.size() or data["selected"]<0 or data["selected"]>=Net.CITIES.size(): return false
	if data["difficulty"]<0 or data["difficulty"]>=MODES.size() or data["stock"]<0 or data["cured"]<0: return false
	for key in ["elapsed","angle","zoom","rotation","bomb_timer"]:
		if not valid_number(data.get(key)): return false
	if data["elapsed"]<0 or data["zoom"]<12 or data["zoom"]>45 or data["bomb_timer"]<0: return false
	if not valid_position(data.get("position")): return false
	for key in ["storm","muted","bomb_disabled","game_won","nationwide_won"]:
		if not data.get(key) is bool: return false
	if data.has("controls_expanded") and not data["controls_expanded"] is bool: return false
	if data.has("operations") and not Ops.valid_data(data["operations"]): return false
	if data.has("district") and not District.valid_data(data["district"]): return false
	if data.has("rail") and not RailService.valid_data(data["rail"]): return false
	if not data.get("states") is Dictionary: return false
	var states:Dictionary=data["states"]
	if data.has("atmosphere") and not Atmosphere.valid_data(data["atmosphere"]): return false
	if data.has("containment") and not Containment.valid_data(data["containment"]): return false
	if data.has("local_service") and not data["local_service"] is bool: return false
	if data.has("outbreak"):
		if not Outbreak.valid_data(data["outbreak"]): return false
		if data["outbreak"]["endless"] and (data["bomb_disabled"] or data["game_won"] or data["nationwide_won"]): return false
		for id in data["outbreak"]["remote"]:
			if id==data["city"] or states.has(id): return false
	if not states.has(data["city"]) or states.size()>Net.CITIES.size(): return false
	for id in states:
		if not id is int or id<0 or id>=Net.CITIES.size(): return false
		var state:Variant=states[id]
		if not state is Dictionary or not state.get("people") is Array or not state.get("gems") is Array: return false
		if state["people"].size()>100 or state["gems"].size()>4096: return false
		for person in state["people"]:
			if not person is Dictionary or not valid_position(person.get("position")) or not person.get("infected") is bool or not person.get("immune") is bool or not valid_number(person.get("heading")): return false
			if person.has("commuter") and not person["commuter"] is bool: return false
			if person.has("appearance") and (not person["appearance"] is int or person["appearance"]<0 or person["appearance"]>10000000): return false
		for gem in state["gems"]:
			if not gem is Dictionary or not valid_position(gem.get("position")) or not valid_number(gem.get("born")) or not gem.get("planted") is bool or not gem.get("ready") is bool: return false
	return true

static func digest(payload:PackedByteArray) -> PackedByteArray:
	var h:=HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(payload)
	return h.finish()

static func read_one(path:String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null: return {}
	# Length and SHA-256 validation prevent truncated/corrupt data from
	# reaching the Variant decoder. Objects are never deserialized.
	var total:=f.get_length()
	if total<36 or total>16*1024*1024: return {}
	var length:=f.get_32()
	if length!=total-36: return {}
	var expected:=f.get_buffer(32)
	var payload:=f.get_buffer(length)
	f.close()
	if payload.size()!=length or digest(payload)!=expected: return {}
	var data:Variant=bytes_to_var(payload)
	if not valid_state(data): return {}
	return data

static func read(path:String) -> Dictionary:
	var data:=read_one(path)
	if data.is_empty(): data=read_one(path+".bak")
	return data

static func write(path:String,data:Dictionary) -> bool:
	if not valid_state(data): return false
	var tmp:=path+".tmp"
	var backup:=path+".bak"
	var f:=FileAccess.open(tmp,FileAccess.WRITE)
	if f==null: return false
	var payload:=var_to_bytes(data)
	f.store_32(payload.size())
	f.store_buffer(digest(payload))
	f.store_buffer(payload)
	f.flush()
	var err:=f.get_error()
	f.close()
	if err!=OK or read_one(tmp).is_empty():
		DirAccess.remove_absolute(tmp)
		return false
	# Keep last valid save; an unreadable primary must not replace a good backup.
	if FileAccess.file_exists(path):
		if not read_one(path).is_empty():
			if FileAccess.file_exists(backup):
				if DirAccess.remove_absolute(backup)!=OK:
					DirAccess.remove_absolute(tmp)
					return false
			if DirAccess.rename_absolute(path,backup)!=OK:
				DirAccess.remove_absolute(tmp)
				return false
		else:
			if DirAccess.remove_absolute(path)!=OK:
				DirAccess.remove_absolute(tmp)
				return false
	if DirAccess.rename_absolute(tmp,path)!=OK:
		# Restore the previous version if the final operation failed.
		if FileAccess.file_exists(backup) and not FileAccess.file_exists(path):
			DirAccess.copy_absolute(backup,path)
		DirAccess.remove_absolute(tmp)
		return false
	return true
