extends RefCounted
# Fictional crystal-powered screening of outgoing travelers. No citizens
# are removed or forcibly cured by a screen; the player must still cure them.
const Net=preload("res://network.gd")
const Layout=preload("res://station_layout.gd")
const CONSOLE:=Vector3(31.1,0,1)
const LOCKER:=Vector3(48.0,0,-8.1)
const COST:=3
const DURATION:=75.0
const BATCH:=5
var game:Node
var state:Dictionary=defaults()
var root:Node3D
var console_label:Label3D
var locker_label:Label3D
var preview:Label3D
var ring:MeshInstance3D
var screen_sign:Label3D
func _init(owner:Node):
	game=owner
static func defaults()->Dictionary:
	return {"screens":{},"lockers":{},"intercepted":0}
static func valid_data(v:Variant)->bool:
	if not v is Dictionary or not v.get("screens") is Dictionary or not v.get("lockers") is Dictionary: return false
	if not v.get("intercepted") is int or v["intercepted"]<0 or v["intercepted"]>100000000: return false
	for k in ["screens","lockers"]:
		if v[k].size()>Net.CITIES.size(): return false
		for id in v[k]:
			if not id is int or id<0 or id>=Net.CITIES.size(): return false
			var x:Variant=v[k][id]
			if k=="screens":
				if not (x is float or x is int) or not is_finite(float(x)) or x<=0 or x>DURATION: return false
			elif not x is int or x<=0 or x>10000000: return false
	return true
func restore(v:Variant):
	state=v.duplicate(true) if valid_data(v) else defaults()
func snapshot()->Dictionary:
	return state.duplicate(true)
func active(id:int)->bool:
	return float(state["screens"].get(id,0))>0
func left(id:int)->int:
	return ceili(float(state["screens"].get(id,0)))
func banked(id:int)->int:
	return int(state["lockers"].get(id,0))
func tick(delta:float):
	for id in state["screens"].keys():
		var remaining:=float(state["screens"][id])-clampf(delta,0.0,14.0)
		if remaining<=0:
			state["screens"].erase(id)
			if id==game.city: game.status="Clinic screening expired. Infected passengers can board again."
		else: state["screens"][id]=remaining
func near(point:Vector3)->bool:
	return game.agent.position.distance_to(point)<1.55 and game.layout.line_clear(game.agent.position,point)
func interact()->bool:
	if not near(CONSOLE): return false
	if active(game.city):
		game.status="Clinic screening active for %ds. Cure infected passengers before they leave." % left(game.city)
	elif game.stock<COST:
		game.status="Screening costs %d crystals." % COST
		game.audio.play("deny")
	else:
		game.stock-=COST
		state["screens"][game.city]=DURATION
		game.status="Screening activated: infected departures held for 75 seconds. Healthy trains still run."
		game.audio.play("collect")
	update_visuals()
	return true
func locker(deposit:bool)->bool:
	if not near(LOCKER): return false
	var old:=banked(game.city)
	var amount:=mini(BATCH,game.stock if deposit else old)
	if deposit: amount=mini(amount,10000000-old)
	if amount<=0:
		game.status="No crystals available to deposit." if deposit else "This city locker is empty."
		game.audio.play("deny")
		return true
	var balance:=old+amount if deposit else old-amount
	if balance>0: state["lockers"][game.city]=balance
	else: state["lockers"].erase(game.city)
	game.stock+=-amount if deposit else amount
	game.status="%s %d crystals. Hotel locker: %d." % ["Stored" if deposit else "Retrieved",amount,balance]
	game.audio.play("collect")
	update_visuals()
	return true
func label(parent:Node3D,p:Vector3,txt:String,color:Color,points:int=28)->Label3D:
	var l:=Label3D.new()
	parent.add_child(l)
	l.position=p
	l.text=txt
	l.modulate=color
	l.font_size=points
	l.pixel_size=.007
	l.outline_size=6
	l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	return l
func build():
	if is_instance_valid(root):
		root.get_parent().remove_child(root)
		root.queue_free()
	root=Node3D.new()
	root.name="Containment"
	game.add_child(root)
	# Fixtures occupy existing wall/counter footprints rather than nav paths.
	var shop:Node3D=game.district.shops[1].get_node("Interior")
	var hotel:Node3D=game.downtown.buildings[0].get_node("Interior")
	var metal=game.art.material(Color("374857"),.75,.15)
	var glass=game.art.material(Color("82dce8"),.5,0,null,true)
	game.art.box(shop,Vector3(35,1.20,.25),Vector3(.36,.46,.62),metal)
	game.art.box(shop,Vector3(34.80,1.25,.25),Vector3(.035,.25,.49),glass)
	game.art.box(hotel,Vector3(49.36,.77,-8.1),Vector3(.22,1.48,1.05),metal)
	for z in [-8.44,-8.1,-7.76]:
		game.art.box(hotel,Vector3(49.225,.83,z),Vector3(.035,.09,.17),glass)
	screen_sign=label(root,Vector3(0,2.9,7.05),"",Color("f5c166"),31)
	screen_sign.hide()
	var torus:=TorusMesh.new()
	torus.inner_radius=.52
	torus.outer_radius=.59
	torus.rings=24
	torus.ring_segments=8
	ring=game.art.piece(root,CONSOLE+Vector3(0,.045,0),torus,game.art.material(Color("f5c166"),.5,0,null,true))
	ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	console_label=label(root,CONSOLE+Vector3(0,1.2,0),"",Color("f5c166"))
	locker_label=label(root,LOCKER+Vector3(0,1.15,0),"",Color("82d9ec"))
	preview=label(root,Vector3.ZERO,"",Color("f7da8e"),26)
	preview.hide()
	update_visuals()
func update_visuals():
	if not is_instance_valid(root): return
	screen_sign.visible=active(game.city)
	screen_sign.text="SCREENING ACTIVE · %ds"%left(game.city)
	console_label.text="SCREENING: %ds" % left(game.city) if active(game.city) else "[G] SCREENING · 3 CRYSTALS"
	locker_label.text="LOCKER %d  [X] STORE [Z] TAKE"%banked(game.city)
	# Only show the interaction prompts in their respective walk-in buildings.
	if is_instance_valid(game.agent):
		console_label.visible=game.layout.shop_at(game.agent.position)==1
		ring.visible=console_label.visible
		locker_label.visible=game.layout.downtown_building_at(game.agent.position)==0
func update_preview():
	if not is_instance_valid(preview) or not is_instance_valid(game.agent): return
	var target:Node3D=null
	var best:=3.5
	for g in game.gems:
		if not g.get_meta("planted"): continue
		var d:float=g.position.distance_to(game.agent.position)
		if d<best and game.layout.line_clear(game.agent.position,g.position):
			best=d
			target=g
	preview.visible=target!=null
	if target==null: return
	var age:=maxf(0.0,game.elapsed-float(target.get_meta("born")))
	var value:=1+mini(8,int(age/5))
	preview.position=target.position+Vector3(0,1.35,0)
	preview.text=("%d CRYSTALS · MATURE" if age>=10 else "%d CRYSTALS · GROWING")%value
