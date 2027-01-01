extends SceneTree
const Art=preload("res://visuals.gd")
const Details=preload("res://character_details.gd")
func _initialize(): call_deferred("run")
func check(ok:bool,message:String)->bool:
	if not ok:
		push_error("FAIL: "+message)
		quit(1)
		return false
	print("PASS: "+message)
	return true
func run():
	seed(2121)
	var game=load("res://main.tscn").instantiate()
	var path:="user://a64_character_"+str(OS.get_process_id())+".save"
	game.save_path=path
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.outbreak.enabled=false
	game.atmosphere.enabled=false
	game.rail.scheduling_enabled=false
	game.menu.start_clicked()
	var art=game.art
	var holder:=Node3D.new()
	root.add_child(holder)
	var styles:Dictionary={}
	var shapes:Dictionary={}
	var garments:Dictionary={}
	for i in range(12):
		var p:Node3D=art.person(holder,Vector3(i,0,0),false,false,i)
		styles[p.get_meta("wardrobe_name")]=true
		shapes[p.get_node("Body").scale]=true
		var surfaces:Array=p.get_meta("character_surfaces")
		garments[surfaces[-1].mesh.get_rid()]=true
		if not check(surfaces.size()==12 and p.get_node("Body/Head/BlinkLids/ClothingMesh")!=null,"Wardrobe %s stays at 12 articulated clothing surfaces"%p.get_meta("wardrobe_name")): return
	if not check(styles.size()==12 and garments.size()==12 and shapes.size()>=6,"Twelve original garments with at least six body proportions"): return
	var cylinder:MeshInstance3D=Details.shape(art,holder,Vector3.ZERO,[Vector3(.2,-1,.2),Vector3(.2,1,.2)],art.material(Color.WHITE))
	var arrays:Array=cylinder.mesh.surface_get_arrays(0)
	var score:=0.0
	var count:=0
	for i in range(arrays[Mesh.ARRAY_VERTEX].size()):
		var v:Vector3=arrays[Mesh.ARRAY_VERTEX][i]
		var normal:Vector3=arrays[Mesh.ARRAY_NORMAL][i]
		if Vector2(v.x,v.z).length()>.05:
			score+=normal.dot(Vector3(v.x,0,v.z).normalized())
			count+=1
	if not check(count>0 and score/count>.5,"Original smooth contour mesh has outward-facing normals"): return
	var a:Node3D=art.person(holder,Vector3.ZERO,false,false,46)
	var b:Node3D=art.person(holder,Vector3.ZERO,false,true,46)
	var a_mesh:MeshInstance3D=a.get_node("Body/ClothingMesh")
	var b_mesh:MeshInstance3D=b.get_node("Body/ClothingMesh")
	if not check(a_mesh.mesh==b_mesh.mesh and a_mesh.material_override!=b_mesh.material_override and a.get_meta("wardrobe")==b.get_meta("wardrobe"),"Same identity reuses baked geometry but infection tint is per instance"): return
	art.set_infected(b,false)
	if not check(b_mesh.material_override==a_mesh.material_override and not b.get_node("Body/Head/FuzzEyes").visible,"Cured appearance is restored without rebuilding the model"): return
	var slow:Node3D=art.person(holder,Vector3.ZERO,false,false,50)
	var fast:Node3D=art.person(holder,Vector3.ZERO,false,false,50)
	slow.set_meta("walk_phase",0.0)
	fast.set_meta("walk_phase",0.0)
	art.animate_person(slow,.08,true,.08,.65)
	art.animate_person(fast,.08,true,.08,4.0)
	if not check(float(fast.get_meta("walk_phase"))>float(slow.get_meta("walk_phase")) and fast.get_meta("locomotion_speed")>slow.get_meta("locomotion_speed"),"Gait cadence follows actual speed"): return
	var a_body:Node3D=a.get_node("Body")
	art.animate_person(a,1,false,.1,0)
	a.rotation.y=PI
	art.animate_person(a,1.01,false,.016,0)
	if not check(absf(a_body.rotation.y)>.7,"Abrupt gameplay turns are visually eased without changing path heading"): return
	for i in range(16): art.animate_person(a,1.02+i*.1,false,.1,0)
	if not check(absf(a_body.rotation.y)<.01 and absf(a.rotation.y-PI)<.001,"Smoothed visual yaw converges to the actual movement heading"): return
	var p0:Node3D=art.person(holder,Vector3.ZERO,false,false,0)
	art.animate_person(p0,.04,false,.016,0)
	if not check(p0.get_node("Body/Head/BlinkLids").visible,"Healthy passenger blinks at scheduled phase"): return
	art.animate_person(p0,.5,false,.016,0)
	if not check(not p0.get_node("Body/Head/BlinkLids").visible,"Blink is a short visible event, not a permanent overlay"): return
	art.set_infected(p0,true)
	art.animate_person(p0,.04,false,.016,0)
	if not check(not p0.get_node("Body/Head/BlinkLids").visible and p0.get_node("Body/Head/FuzzEyes").visible,"Infection markers remain visible through blinking"): return
	# Luggage variants are still attached to the animated right hand.
	for id in [7,8,9]:
		var traveler:Node3D=art.person(holder,Vector3.ZERO,false,false,id)
		art.attach_luggage(traveler)
		if not check(traveler.has_node("Body/ArmR/Elbow/RailLuggage/ClothingMesh"),"Commuter luggage variant %d remains a single hand-attached mesh"%id): return
	var agent:Node3D=game.agent
	agent.position=game.layout.safe_position(Vector3(-18,0,5))
	var stock:int=game.stock
	game.plant_crystal()
	if not check(game.stock==stock-1 and agent.get_meta("action_name")=="plant","Planting spends one crystal and immediately triggers a visual gesture"): return
	var low:=0.0
	for i in range(7):
		art.animate_person(agent,game.elapsed+i*.07,false,.07,0)
		low=minf(low,float(agent.get_node("Body").position.y))
	if not check(low<-.045 and agent.get_node("Body/ArmR").rotation.x>.15,"Planting pose bends and extends the hand"): return
	var gem:Node3D=game.gems[-1]
	var healthy:Node3D=null
	var sick:Node3D=null
	for person in game.people:
		if person.get_meta("infected"): sick=person
		else: healthy=person
	if not check(is_instance_valid(healthy) and is_instance_valid(sick),"Both healthy and infected residents exist for action tests"): return
	healthy.position=gem.position
	healthy.set_meta("attract_after",0.0)
	if not check(game.consume_bait(healthy,gem) and healthy.get_meta("action_name")=="collect" and not game.gems.has(gem),"Healthy crystal collection has a reach animation but still consumes one dose"): return
	game.crystal(agent.position,true)
	gem=game.gems[-1]
	sick.position=gem.position
	sick.set_meta("attract_after",0.0)
	if not check(game.consume_bait(sick,gem) and sick.get_meta("action_name")=="collect" and sick.get_meta("immune"),"Self-cure still completes immediately and plays collection gesture"): return
	var cured_id:int=sick.get_meta("appearance")
	var wardrobe_id:int=sick.get_meta("wardrobe")
	if not check(game.save_campaign(true) and game.continue_campaign(),"Original campaign save structure remains valid with new models"): return
	var recovered:Node3D=null
	for person in game.people:
		if person.get_meta("appearance")==cured_id: recovered=person
	if not check(is_instance_valid(recovered) and recovered.get_meta("wardrobe")==wardrobe_id and recovered.get_meta("immune"),"Reload preserves traveler identity, wardrobe and immunity"): return
	# The train cabin uses the same improved characters with seated motion.
	game.agent.position=Vector3(0,0,5.8)
	if not check(game.request_travel(1),"Normal train travel remains available"): return
	for i in range(400):
		if game.travel_phase!=-1: break
		game._process(.1)
	game._process(4.0)
	if not check(game.travel_phase==2,"Exterior travel continues to the cabin-enabled montage"): return
	game.journey.toggle_cabin()
	var seated:Node3D=game.journey.cabin_root.get_node("SeatedTraveler0")
	var body:Node3D=seated.get_node("Body")
	var prior:float=body.get_node("Head").rotation.y
	game.journey.update_cabin(.23)
	if not check(seated.get_meta("seated") and body.get_node("LegL").rotation.x>1.3 and body.get_node("LegL/Knee").rotation.x< -1.2 and not is_equal_approx(body.get_node("Head").rotation.y,prior),"Seated passenger's head moves while knees remain in seated pose"): return
	if not check(game.journey.cabin_root.get_node("Conductor").get_meta("wardrobe")==4,"Cabin conductor has distinct station uniform"): return
	game.journey.toggle_cabin()
	game._process(10.0)
	game._process(2.0)
	if not check(game.city==1 and not game.traveling,"Cabin animation doesn't change travel completion"): return
	game.graphics.preset=0
	game.graphics.apply()
	if not check(not game.cityscape_root.get_node("SidewalkWalkers").visible and game.people.size()>0,"Low mode hides decorative sidewalk walkers without removing real town citizens"): return
	if not check(art.character_mesh_cache.size()<=art.CHARACTER_CACHE_LIMIT,"Character mesh reuse cache has a bounded city-revisit memory budget"): return
	holder.queue_free()
	game.queue_free()
	await process_frame
	for suffix in ["",".bak",".tmp",".graphics"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)
	quit(0)
