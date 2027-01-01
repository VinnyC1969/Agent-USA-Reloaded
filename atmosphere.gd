extends RefCounted
# A gentle 4-minute lighting cycle; player may lock daylight/night manually.
var game:Node
var enabled:=true
var state:Dictionary=defaults()
var refresh:=0.0
func _init(owner:Node):
	game=owner
static func defaults()->Dictionary:
	return {"phase":0.25,"mode":0,"weather_left":72.0}
static func valid_data(v:Variant)->bool:
	if not v is Dictionary or not v.get("mode") is int or v["mode"]<0 or v["mode"]>2: return false
	for k in ["phase","weather_left"]:
		if not (v.get(k) is float or v.get(k) is int) or not is_finite(float(v[k])): return false
	return v["phase"]>=0 and v["phase"]<1 and v["weather_left"]>=0 and v["weather_left"]<=180
func restore(v:Variant):
	state=v.duplicate(true) if valid_data(v) else defaults()
	refresh=0
func snapshot()->Dictionary:
	return state.duplicate(true)
func daylight()->float:
	if not enabled or state["mode"]==1: return 1.0
	if state["mode"]==2: return 0.0
	return smoothstep(-.3,.4,sin(float(state["phase"])*TAU))
func description()->String:
	if game.storm: return "RAIN"
	if state["mode"]==1: return "DAY (LOCKED)"
	if state["mode"]==2: return "NIGHT (LOCKED)"
	var d:=daylight()
	return "DAY" if d>.85 else ("NIGHT" if d<.15 else "TWILIGHT")
func cycle():
	state["mode"]=(int(state["mode"])+1)%3
	game.apply_city_lighting()
	game.status="Lighting: "+["automatic day/night","daylight locked","night locked"][state["mode"]]
func manual_weather():
	state["weather_left"]=90.0
func tick(delta:float):
	if not enabled: return
	var dt:=clampf(delta,0.0,1.0)
	if state["mode"]==0: state["phase"]=fposmod(float(state["phase"])+dt/240.0,1.0)
	state["weather_left"]=maxf(0.0,float(state["weather_left"])-dt)
	if state["weather_left"]<=0.0:
		game.set_weather(not game.storm)
		state["weather_left"]=randf_range(26,44) if game.storm else randf_range(70,110)
	refresh+=dt
	if refresh>=.4:
		refresh=0.0
		game.apply_city_lighting()
