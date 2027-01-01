extends RefCounted

# Original procedural assets: all shapes, palettes and materials are authored for Agent 64.
var materials: Dictionary = {}
var meshes: Dictionary = {}
var textures: Dictionary = {}
const Details=preload("res://character_details.gd")
var character_mesh_cache:Dictionary={}
const CHARACTER_CACHE_LIMIT:=48

# Read source PNGs without requiring Godot's .import/.godot cache.
# A missing or unreadable image uses a matching solid-color fallback.
func texture_from_png(path: String, fallback: Color) -> Texture2D:
	if textures.has(path):
		return textures[path]
	var image := Image.new()
	var error := ERR_FILE_NOT_FOUND
	if FileAccess.file_exists(path):
		error = image.load(path)
	if error != OK or image.is_empty():
		image = Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
		image.fill(fallback)
		push_warning("Texture unavailable, using fallback: " + path)
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	textures[path] = texture
	return texture

func material(color: Color, roughness: float = .8, metallic: float = 0.0, texture: Texture2D = null, emission: bool = false) -> StandardMaterial3D:
	var key := str(color) + str(roughness) + str(metallic) + str(texture) + str(emission)
	if materials.has(key):
		return materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	m.albedo_texture = texture
	if emission:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = .6
	materials[key] = m
	return m

func piece(parent: Node3D, p: Vector3, mesh: Mesh, m: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	parent.add_child(n)
	n.position = p
	return n

func box(parent: Node3D, p: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var key := "b" + str(size)
	if not meshes.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		meshes[key] = mesh
	return piece(parent,p,meshes[key],m)

func cyl(parent: Node3D, p: Vector3, top: float, bottom: float, height: float, m: Material, sides: int = 24) -> MeshInstance3D:
	var key := "c"+str([top,bottom,height,sides])
	if not meshes.has(key):
		var mesh := CylinderMesh.new()
		mesh.top_radius = top
		mesh.bottom_radius = bottom
		mesh.height = height
		mesh.radial_segments = sides
		meshes[key] = mesh
	return piece(parent,p,meshes[key],m)

func ellipsoid(parent: Node3D,p: Vector3,s: Vector3,m: Material) -> MeshInstance3D:
	if not meshes.has("sphere"):
		var mesh := SphereMesh.new()
		mesh.radius = .5
		mesh.height = 1.0
		mesh.radial_segments = 20
		mesh.rings = 12
		meshes["sphere"] = mesh
	var n := piece(parent,p,meshes["sphere"],m)
	n.scale = s
	return n

func pivot(parent: Node3D,p:Vector3, node_name:String) -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	parent.add_child(n)
	n.position = p
	return n

# Per-segment mesh baking: one vertex-coloured draw surface for each articulated
# segment, rather than a draw call for every button, seam, hairpiece and shoe.
func character_material(infected:bool=false) -> StandardMaterial3D:
	var key:="character_fuzz" if infected else "character_normal"
	if materials.has(key): return materials[key]
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.albedo_color=Color("d38dff") if infected else Color.WHITE
	m.roughness=.86
	if infected:
		m.emission_enabled=true
		m.emission=Color("592095")
		m.emission_energy_multiplier=.32
	materials[key]=m
	return m

func bake_segment(segment:Node3D, surfaces:Array[MeshInstance3D]) -> void:
	var verts:=PackedVector3Array()
	var norms:=PackedVector3Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	for node in segment.get_children():
		if not node is MeshInstance3D: continue
		var part:MeshInstance3D=node
		if part.mesh==null: continue
		var tint:Color=part.material_override.albedo_color
		var xf:Transform3D=part.transform
		var normal_basis:=xf.basis.inverse().transposed()
		for si in range(part.mesh.get_surface_count()):
			var arr:Array=part.mesh.surface_get_arrays(si)
			var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
			var no:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
			var offset:=verts.size()
			for i in range(v.size()):
				verts.append(xf*v[i])
				norms.append((normal_basis*no[i]).normalized())
				colors.append(tint)
			if arr[Mesh.ARRAY_INDEX]==null or arr[Mesh.ARRAY_INDEX].is_empty():
				for i in range(v.size()): indices.append(offset+i)
			else:
				for i in arr[Mesh.ARRAY_INDEX]: indices.append(offset+i)
		segment.remove_child(part)
		part.queue_free()
	if verts.is_empty(): return
	var output:Array=[]
	output.resize(Mesh.ARRAY_MAX)
	output[Mesh.ARRAY_VERTEX]=verts
	output[Mesh.ARRAY_NORMAL]=norms
	output[Mesh.ARRAY_COLOR]=colors
	output[Mesh.ARRAY_INDEX]=indices
	var combined:=ArrayMesh.new()
	combined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,output)
	var baked:=piece(segment,Vector3.ZERO,combined,character_material())
	baked.name="ClothingMesh"
	surfaces.append(baked)

func bake_character(segment:Node3D,surfaces:Array[MeshInstance3D],cache_key:String,segment_key:String):
	if not character_mesh_cache.has(cache_key):
		if character_mesh_cache.size()>=CHARACTER_CACHE_LIMIT: character_mesh_cache.erase(character_mesh_cache.keys()[0])
		character_mesh_cache[cache_key]={}
	var cache:Dictionary=character_mesh_cache[cache_key]
	if cache.has(segment_key):
		for node in segment.get_children():
			if node is MeshInstance3D:
				segment.remove_child(node)
				node.queue_free()
		var baked:=piece(segment,Vector3.ZERO,cache[segment_key],character_material())
		baked.name="ClothingMesh"
		surfaces.append(baked)
		return
	bake_segment(segment,surfaces)
	cache[segment_key]=surfaces[-1].mesh

func person(parent:Node3D, p:Vector3, hero:bool, infected:bool, appearance:int=0, style_override:int=-1) -> Node3D:
	var n:=pivot(parent,p,"Agent" if hero else "Passenger")
	# City and resident ordinal give a stable appearance on every revisit/load.
	var style:=Details.wardrobe(appearance,style_override)
	var role:=posmod(style,6)
	var cache_key:=("hero:" if hero else "")+str(appearance)+":"+str(style)
	var jacket:Color=Color("242a34") if hero else Details.COLORS[style]
	var skin:=material(Color("c9a181") if hero else Details.SKINS[posmod(appearance*5+1,Details.SKINS.size())])
	var hair:=material(Color("38291f") if hero else Details.HAIRS[posmod(appearance*7+3,Details.HAIRS.size())])
	var cloth:=material(jacket)
	var seam:=material(jacket.darkened(.24))
	var lapel:=material(jacket.lightened(.13))
	var pants:=material(Color("303840") if hero else [Color("30353c"),Color("364f66"),Color("544d45"),Color("343e3b"),Color("293238"),Color("6a655a")][role])
	var shoe:=material(Color("20262c") if hero or role in [0,2,4] else Color("413931"))
	var sole:=material(Color("15191e"))
	var white:=material(Color("deddd2"))
	var accent:=material(Color("8f55b4") if hero else [Color("8a9eae"),Color("c0b6a0"),Color("be7b48"),Color("e1b16c"),Color("d8c77c"),Color("9cadb3")][role])
	var metal:=material(Color("b1ad95"))
	var body:=pivot(n,Vector3.ZERO,"Body")
	body.scale=Vector3.ONE if hero else Details.proportions(appearance)
	if not hero and style in [2,8,11]: body.scale.x*=1.025
	var surfaces:Array[MeshInstance3D]=[]
	# Contoured torso, shoulders, waist and hip line.
	Details.torso(self,body,cloth,hero,style)
	ellipsoid(body,Vector3(0,.785,.015),Vector3(.38,.23,.275),pants)
	# Distinct lapels, layered shirts and outerwear.
	if hero or role in [0,2,4]:
		box(body,Vector3(0,1.20,-.167),Vector3(.129,.26,.026),white if hero or role==0 else accent)
		for i in [-1,1]:
			var flap:=box(body,Vector3(i*.087,1.195,-.174),Vector3(.083,.255,.027),lapel)
			flap.rotation.z=i*.23
		box(body,Vector3(0,1.19,-.185),Vector3(.034,.20,.018),accent if hero or role==0 else seam)
		for yy in [.99,.91,.83]:
			ellipsoid(body,Vector3(.013,yy,-.155),Vector3(.028,.028,.019),metal if hero else seam)
	else:
		box(body,Vector3(0,1.07,-.168),Vector3(.021,.42,.018),seam)
		if role==1: # hoodie: folded collar and drawstrings
			ellipsoid(body,Vector3(0,1.35,.109),Vector3(.32,.25,.22),lapel)
			for i in [-1,1]: box(body,Vector3(i*.072,1.22,-.176),Vector3(.014,.19,.014),accent)
		if role==3:
			var stripe:=cyl(body,Vector3(0,1.10,0),.218,.206,.065,accent,20)
			stripe.scale.z=.83
		if role==5:
			box(body,Vector3(0,.98,-.163),Vector3(.28,.095,.025),lapel)
	if hero or role in [1,5]:
		# Raised backpack and shoulder straps, or the agent's field kit.
		ellipsoid(body,Vector3(0,1.12,.196),Vector3(.33,.43,.21),seam)
		box(body,Vector3(0,1.08,.298),Vector3(.25,.18,.035),lapel)
		for i in [-1,1]:
			var strap:=box(body,Vector3(i*.155,1.162,-.158),Vector3(.046,.32,.035),seam)
			strap.rotation.z=i*.09
	if hero:
		box(body,Vector3(0,.88,-.15),Vector3(.36,.062,.045),sole)
		box(body,Vector3(0,.88,-.183),Vector3(.086,.054,.025),metal)
		box(body,Vector3(.126,1.23,-.168),Vector3(.054,.065,.024),accent)
	elif role==4:
		box(body,Vector3(-.12,1.22,-.174),Vector3(.084,.045,.022),metal)
	Details.clothes(self,body,style,hero,cloth,seam,lapel,accent,metal,sole)
	# Split thigh, knee, shin and independently rotating ankle.
	for i in [-1,1]:
		var leg:=pivot(body,Vector3(i*.106,.72,0),"LegL" if i<0 else "LegR")
		Details.shape(self,leg,Vector3.ZERO,[Vector3(.078,-.30,.076),Vector3(.087,-.21,.09),Vector3(.105,-.08,.108),Vector3(.101,0,.095)],pants,14)
		ellipsoid(leg,Vector3(0,-.015,0),Vector3(.206,.18,.205),pants)
		var knee:=pivot(leg,Vector3(0,-.30,0),"Knee")
		ellipsoid(knee,Vector3(0,0,0),Vector3(.16,.15,.16),pants)
		Details.shape(self,knee,Vector3.ZERO,[Vector3(.055,-.30,.056),Vector3(.067,-.22,.069),Vector3(.082,-.125,.082),Vector3(.079,0,.080)],pants,14)
		var foot:=pivot(knee,Vector3(0,-.30,0),"Foot")
		ellipsoid(foot,Vector3(0,-.045,-.071),Vector3(.163,.152,.29),shoe)
		ellipsoid(foot,Vector3(0,-.102,-.072),Vector3(.17,.042,.30),sole)
		if hero or style in [7,8,11]:
			for zz in [-.10,-.055]: box(foot,Vector3(0,-.019,zz),Vector3(.097,.022,.018),seam if hero else accent)
		else:
			box(foot,Vector3(0,-.022,-.068),Vector3(.088,.028,.10),shoe)
		if hero or style in [2,8]: cyl(foot,Vector3(0,.015,.009),.061,.069,.10,shoe,12)
		bake_character(foot,surfaces,cache_key,"foot"+str(i))
		bake_character(knee,surfaces,cache_key,"knee"+str(i))
		bake_character(leg,surfaces,cache_key,"leg"+str(i))
		var arm:=pivot(body,Vector3(i*.226,1.295,0),"ArmL" if i<0 else "ArmR")
		arm.rotation.z=i*.09
		ellipsoid(arm,Vector3(0,-.038,0),Vector3(.177,.19,.18),cloth)
		Details.shape(self,arm,Vector3.ZERO,[Vector3(.065,-.28,.063),Vector3(.075,-.18,.071),Vector3(.086,-.06,.083),Vector3(.078,.025,.077)],cloth,14)
		var elbow:=pivot(arm,Vector3(0,-.28,0),"Elbow")
		ellipsoid(elbow,Vector3(0,0,0),Vector3(.129,.129,.13),cloth)
		Details.shape(self,elbow,Vector3.ZERO,[Vector3(.048,-.24,.047),Vector3(.056,-.17,.057),Vector3(.065,-.075,.065),Vector3(.064,0,.063)],cloth,14)
		cyl(elbow,Vector3(0,-.227,0),.056,.052,.055,lapel,16)
		ellipsoid(elbow,Vector3(0,-.283,-.008),Vector3(.10,.141,.104),skin)
		ellipsoid(elbow,Vector3(-i*.042,-.264,-.036),Vector3(.047,.083,.05),skin)
		Details.arm_details(self,arm,elbow,i,style,hero,accent,seam,metal)
		if not hero and role==0 and i==1:
			# Compact commuter briefcase, secured to hand.
			box(elbow,Vector3(.05,-.43,.005),Vector3(.15,.22,.30),shoe)
			box(elbow,Vector3(.05,-.31,.005),Vector3(.065,.06,.13),sole)
			box(elbow,Vector3(-.03,-.43,-.015),Vector3(.020,.027,.075),metal)
		bake_character(elbow,surfaces,cache_key,"elbow"+str(i))
		bake_character(arm,surfaces,cache_key,"arm"+str(i))
	# Independently animated neck, head and detailed original facial geometry.
	cyl(body,Vector3(0,1.427,0),.069,.080,.16,skin,16)
	var head:=pivot(body,Vector3(0,1.47,0),"Head")
	ellipsoid(head,Vector3(0,.115,.008),Vector3(.263,.30,.25),skin)
	ellipsoid(head,Vector3(0,.035,-.031),Vector3(.207,.156,.202),skin)
	for i in [-1,1]:
		ellipsoid(head,Vector3(i*.128,.102,.009),Vector3(.053,.081,.056),skin)
		ellipsoid(head,Vector3(i*.052,.132,-.114),Vector3(.051,.026,.024),white)
		ellipsoid(head,Vector3(i*.052,.133,-.128),Vector3(.022,.024,.014),shoe)
		var brow:=box(head,Vector3(i*.052,.160,-.112),Vector3(.062,.014,.025),hair)
		brow.rotation.z=-i*.11
	ellipsoid(head,Vector3(0,.102,-.131),Vector3(.053,.072,.057),skin)
	ellipsoid(head,Vector3(0,.041,-.123),Vector3(.068,.021,.025),material(skin.albedo_color.darkened(.26)))
	if hero:
		var brim:=cyl(head,Vector3(0,.255,.016),.243,.243,.033,sole,32)
		brim.scale.z=.85
		var crown:=cyl(head,Vector3(0,.346,.016),.129,.164,.18,cloth,32)
		crown.scale.z=.87
		var band:=cyl(head,Vector3(0,.277,.016),.167,.171,.043,accent,32)
		band.scale.z=.89
		ellipsoid(head,Vector3(0,.194,.065),Vector3(.27,.126,.19),hair)
	elif role==4 or role==3:
		# Station uniform cap / knitted cap.
		ellipsoid(head,Vector3(0,.223,.012),Vector3(.296,.177,.273),cloth)
		if role==4: ellipsoid(head,Vector3(0,.208,-.155),Vector3(.275,.028,.144),sole)
		else: box(head,Vector3(0,.193,-.126),Vector3(.27,.049,.035),lapel)
	else:
		ellipsoid(head,Vector3(0,.208,.045),Vector3(.277,.143,.253),hair)
		if role==2 or role==5:
			ellipsoid(head,Vector3(0,.088,.095),Vector3(.26,.30,.18),hair)
			if role==5: ellipsoid(head,Vector3(0,-.035,.145),Vector3(.10,.20,.12),hair)
		else:
			ellipsoid(head,Vector3(-.065,.222,-.069),Vector3(.16,.081,.11),hair)
		if role==0:
			for i in [-1,1]:
				var lens:=box(head,Vector3(i*.057,.132,-.143),Vector3(.080,.035,.011),shoe)
				lens.name="Glasses"
			box(head,Vector3(0,.131,-.153),Vector3(.035,.01,.013),shoe)
	Details.face_details(self,head,appearance,style,hero,skin,hair,shoe,white)
	if not hero:
		var head_shape:=posmod(floori(float(appearance)/3.0),6)
		head.scale=Vector3([1.0,.96,1.05,1.02,.95,1.03][head_shape],[1.0,1.05,.98,.94,1.04,1.01][head_shape],1.0)
	bake_character(head,surfaces,cache_key,"head")
	bake_character(body,surfaces,cache_key,"body")
	# One extra baked surface, normally hidden: eyelids pulse briefly.
	var blink:=pivot(head,Vector3.ZERO,"BlinkLids")
	for i in [-1,1]:
		ellipsoid(blink,Vector3(i*.052,.133,-.148),Vector3(.055,.028,.020),skin)
	var blink_surfaces:Array[MeshInstance3D]=[]
	bake_character(blink,blink_surfaces,cache_key,"blink")
	blink.hide()
	# Eyes glow visibly when infected. Normal complexion and clothing return on cure.
	var infected_eyes:=pivot(head,Vector3.ZERO,"FuzzEyes")
	for i in [-1,1]:
		ellipsoid(infected_eyes,Vector3(i*.052,.132,-.145),Vector3(.047,.031,.022),material(Color("e39aff"),.5,0,null,true))
	if hero:
		var ring:=TorusMesh.new()
		ring.inner_radius=.37
		ring.outer_radius=.42
		piece(n,Vector3(0,.035,0),ring,material(Color("51dfff"),.6,0,null,true))
	else:
		var marker:=TorusMesh.new()
		marker.inner_radius=.29
		marker.outer_radius=.32
		var halo:=piece(n,Vector3(0,.135,0),marker,material(Color("b656ef"),.6,0,null,true))
		halo.name="FuzzHalo"
	n.set_meta("appearance",appearance)
	n.set_meta("outfit",role if not hero else -1)
	n.set_meta("wardrobe",style if not hero else -1)
	n.set_meta("wardrobe_name",Details.NAMES[style] if not hero else "Field agent")
	n.set_meta("visual_yaw",0.0)
	n.set_meta("turn_ready",false)
	n.set_meta("action_name","")
	n.set_meta("action_left",0.0)
	n.set_meta("action_duration",1.0)
	n.set_meta("action_weight",0.0)
	n.set_meta("locomotion_speed",0.0)
	n.set_meta("seated",false)
	n.set_meta("hero",hero)
	n.set_meta("character_surfaces",surfaces)
	n.set_meta("walk_phase",float(posmod(appearance*13,100))/100.0*TAU)
	n.set_meta("walk_blend",0.0)
	set_infected(n,infected)
	return n

# Passenger luggage uses the existing animated hand bones and a handful
# of original low-poly meshes; it doesn't add a collision obstacle.
func attach_luggage(n:Node3D):
	if n.get_meta("hero",false) or n.get_meta("outfit",0)==0: return
	var hand:Node3D=n.get_node("Body/ArmR/Elbow")
	if hand.has_node("RailLuggage"): return
	var bag:=pivot(hand,Vector3(.06,-.43,.025),"RailLuggage")
	var variant:=posmod(int(n.get_meta("appearance")),3)
	var color:Color=[Color("6b4839"),Color("3d5268"),Color("6e456f")][variant]
	if variant==1:
		ellipsoid(bag,Vector3(0,-.07,0),Vector3(.23,.32,.34),material(color,.68))
	elif variant==2:
		box(bag,Vector3(0,-.07,0),Vector3(.19,.34,.26),material(color,.55))
		for z in [-.067,0.0,.067]: box(bag,Vector3(.101,-.07,z),Vector3(.019,.27,.015),material(color.lightened(.17)))
	else:
		box(bag,Vector3(0,-.07,0),Vector3(.19,.34,.30),material(color,.68))
	var trim:=material(color.darkened(.35))
	for z in [-.105,.105]: box(bag,Vector3(0,-.065,z),Vector3(.202,.35,.036),trim)
	box(bag,Vector3(0,.12,0),Vector3(.08,.075,.13),trim)
	box(bag,Vector3(.102,-.02,0),Vector3(.018,.045,.095),material(Color("bbb18f")))
	var surfaces:Array[MeshInstance3D]=[]
	bake_segment(bag,surfaces)

func set_infected(n:Node3D, infected:bool):
	var was_infected:bool=n.get_meta("visual_infected",infected)
	n.set_meta("visual_infected",infected)
	if was_infected!=infected:
		trigger_action(n,"stagger" if infected else "recover",.85)
	n.get_node("Body/Head/BlinkLids").hide()
	var m:=character_material(infected)
	for segment in n.get_meta("character_surfaces"):
		segment.material_override=m
	n.get_node("Body/Head/FuzzEyes").visible=infected
	if n.has_node("FuzzHalo"): n.get_node("FuzzHalo").visible=infected

# Action gestures are visual only: they never lock movement or delay
# gameplay input, curing, collection, crystal planting or boarding.
func trigger_action(n:Node3D,action:String,duration:float=.65):
	if not is_instance_valid(n) or not n.has_meta("action_left"): return
	# Repeated Shift input should sustain, not restart, the same gesture.
	if n.get_meta("action_name")==action and float(n.get_meta("action_left"))>.10: return
	n.set_meta("action_name",action)
	n.set_meta("action_left",maxf(.05,duration))
	n.set_meta("action_duration",maxf(.05,duration))

func blink_face(n:Node3D,time:float):
	var seed_value:=float(posmod(int(n.get_meta("appearance")),37))*.113
	var cycle:=fposmod(time+seed_value,3.7+seed_value*.2)
	n.get_node("Body/Head/BlinkLids").visible=not n.get_meta("visual_infected") and cycle<.105

func animate_person(n:Node3D,time:float,walking:bool,delta:float=.016,speed:float=1.0,activity:String=""):
	var dt:=clampf(delta,0,.25)
	var infected:bool=n.get_meta("visual_infected")
	var hero:bool=n.get_meta("hero")
	var moving_speed:=maxf(0.0,speed) if walking else 0.0
	var pace:=lerpf(float(n.get_meta("locomotion_speed",0.0)),moving_speed,1.0-exp(-dt*14.0))
	n.set_meta("locomotion_speed",pace)
	var blend:=lerpf(float(n.get_meta("walk_blend")),1.0 if walking else 0.0,1.0-exp(-dt*12.0))
	var phase:=float(n.get_meta("walk_phase"))
	var run:=smoothstep(1.6,3.8,pace) if not infected else 0.0
	# Cadence responds to actual displacement speed rather than a fixed
	# loop. Fast boarding runs remain bounded to avoid jitter/strobing.
	var stride:=lerpf(.79,1.55,run)
	if infected: stride=.72
	var cadence:=clampf(TAU*pace/stride,0.0,18.5)
	phase=fposmod(phase+dt*cadence,TAU)
	n.set_meta("walk_phase",phase)
	n.set_meta("walk_blend",blend)
	var body:Node3D=n.get_node("Body")
	var yaw:float=n.get_meta("visual_yaw",n.rotation.y)
	if not n.get_meta("turn_ready",false):
		yaw=n.rotation.y
		n.set_meta("turn_ready",true)
	else: yaw=lerp_angle(yaw,n.rotation.y,1.0-exp(-dt*16.0))
	n.set_meta("visual_yaw",yaw)
	body.rotation.y=angle_difference(n.rotation.y,yaw)
	var bias:=float(posmod(int(n.get_meta("appearance")),13))*.33
	var idle:=1.0-blend
	var amplitude:=lerpf(.30,.75,run)
	if infected: amplitude=.27
	var lean:=-.105 if infected else -lerpf(.035,.16,run)*blend
	var action_left:=maxf(0.0,float(n.get_meta("action_left"))-dt)
	n.set_meta("action_left",action_left)
	var action:String=n.get_meta("action_name")
	var duration:float=n.get_meta("action_duration")
	var raw_weight:=sin(PI*clampf(action_left/duration,0,1)) if action_left>0 else 0.0
	var action_weight:=lerpf(float(n.get_meta("action_weight")),raw_weight,1.0-exp(-dt*18.0))
	n.set_meta("action_weight",action_weight)
	var reach:=0.0
	var crouch:=0.0
	var stagger:=0.0
	match action:
		"plant","collect":
			reach=action_weight*.92
			crouch=action_weight*.15*idle
		"push":
			reach=action_weight*1.25
		"cure","ticket":
			reach=action_weight*.64
		"stagger":
			stagger=action_weight*.24
		"recover":
			stagger=-action_weight*.08
	var idle_activity:=idle if not infected else 0.0
	var gesture:=0.0
	if activity=="ticket" or activity=="clerk": gesture=idle_activity*(.32+.12*sin(time*2.5+bias))
	elif activity=="wait": gesture=idle_activity*.13*maxf(0.0,sin(time*1.6+bias))
	body.rotation.x=lerpf(body.rotation.x,lean-reach*.07-crouch*.56,1.0-exp(-dt*12.0))
	body.rotation.z=sin(phase)*blend*lerpf(.023,.043,run)+sin(time*1.1+bias)*.018*idle+stagger
	var floor_lift:=.09 if Layout.HALL.has_point(Vector2(n.position.x,n.position.z)) else 0.0
	# Maintain contact at the planted ankle, with smooth heel lift and
	# modest vertical body movement; action crouch is visual only.
	body.position.y=floor_lift+absf(sin(phase))*blend*lerpf(.018,.053,run)+sin(time*2.2+bias)*.009*idle-crouch
	for i in [-1,1]:
		var side_phase:=phase+(PI if i>0 else 0.0)
		var leg:Node3D=body.get_node("LegL" if i<0 else "LegR")
		var knee:Node3D=leg.get_node("Knee")
		var foot:Node3D=knee.get_node("Foot")
		var arm:Node3D=body.get_node("ArmL" if i<0 else "ArmR")
		var elbow:Node3D=arm.get_node("Elbow")
		var swing:=sin(side_phase)
		var lift:=pow(maxf(0.0,-sin(side_phase+.34)),1.45)
		leg.rotation.x=swing*amplitude*blend+crouch*1.55
		knee.rotation.x=-lift*blend*(lerpf(.50,1.05,run) if not infected else .25)-crouch*2.5
		foot.rotation.x=-(leg.rotation.x+knee.rotation.x)*.74+sin(side_phase+.55)*.085*blend
		var carrying:bool=i==1 and (n.get_meta("commuter",false) or n.get_meta("outfit",0)==0) and not hero
		var arm_swing:=lerpf(.29,.63,run) if not carrying else .13
		var arm_reach:=reach*(1.0 if i==1 or action=="push" else .35)
		arm.rotation.x=-swing*blend*arm_swing+(.69 if infected else 0.0)+arm_reach+gesture*(1.0 if i==1 else .22)
		arm.rotation.z=i*(.10+(.08 if infected else .0)+absf(stagger)*.65)
		elbow.rotation.x=.12+lift*blend*(lerpf(.25,.92,run) if not infected else .18)+(.24 if infected else 0.0)+gesture*.7+arm_reach*.28
	var head:Node3D=body.get_node("Head")
	head.rotation.x=.10 if infected else -.5*body.rotation.x+crouch*.95
	head.rotation.y=sin(time*1.15+bias)*.16*idle-body.rotation.y*.25
	head.rotation.z=sin(time*3.0+bias)*.065 if infected else -.5*body.rotation.z
	if n.has_node("FuzzHalo"): n.get_node("FuzzHalo").position.y=floor_lift+.035
	blink_face(n,time)

func animate_seated(n:Node3D,time:float,activity:String=""):
	# Sit on the train cushion with feet angled down, not legs inside seat.
	var body:Node3D=n.get_node("Body")
	n.set_meta("seated",true)
	var bias:=float(posmod(int(n.get_meta("appearance")),23))*.31
	body.position.y=.56-.72*body.scale.y+sin(time*1.75+bias)*.006
	body.rotation=Vector3(-.035,sin(time*.52+bias)*.025,.02*sin(time*.93+bias))
	for i in [-1,1]:
		var side:="L" if i<0 else "R"
		body.get_node("Leg"+side).rotation.x=1.42
		body.get_node("Leg"+side+"/Knee").rotation.x=-1.39
		body.get_node("Leg"+side+"/Knee/Foot").rotation.x=-.03
		body.get_node("Arm"+side).rotation.x=.34+(.16*sin(time*1.1+bias) if activity=="read" and i==1 else 0.0)
		body.get_node("Arm"+side+"/Elbow").rotation.x=.74+(.19*sin(time*1.1+bias) if activity=="read" and i==1 else 0.0)
	var head:Node3D=body.get_node("Head")
	head.rotation.y=sin(time*.70+bias)*.22
	head.rotation.x=.16 if activity=="read" else .02*sin(time+bias)
	blink_face(n,time)

func train(parent:Node3D, x:float, accent:Color, variant:int=0):
	var n := pivot(parent,Vector3(x,0,10.75),"RailCar")
	n.set_meta("train_variant",variant)
	var metal := material(Color.WHITE,.31,.38,texture_from_png("res://textures/steel.png",Color("aab2bb")))
	var dark := material(Color("293642"),.6,.2)
	var glass := material(Color("254454"),.25,.16)
	var warm := material(Color("e6c694"),.65,0,null,true)
	var paint := material(accent if variant==0 else Color("347d99") if variant==1 else Color("b27637"),.55,.12)
	box(n,Vector3(0,1.40,0),Vector3(9,1.8,2.18),metal)
	# Rounded roof using a long elliptical cylinder.
	var roof := cyl(n,Vector3(0,2.29,0),1.09,1.09,9.0,metal,32)
	roof.rotation.z = PI/2
	roof.scale.x = .32
	box(n,Vector3(0,.45,0),Vector3(8.55,.34,1.92),dark)
	for dx in [-3.0,3.0]:
		box(n,Vector3(dx,.36,0),Vector3(1.4,.42,1.9),dark)
		for off in [-.48,.48]:
			for side in [-1,1]:
				var wheel := cyl(n,Vector3(dx+off,.27,side*.80),.27,.27,.15,dark,20)
				wheel.rotation.x = PI/2
				var hub := cyl(n,Vector3(dx+off,.27,side*.89),.10,.10,.045,metal)
				hub.rotation.x = PI/2
	for side in [-1,1]:
		var z: float = side*1.10
		box(n,Vector3(0,1.18,z),Vector3(8.95,.16,.027),paint)
		box(n,Vector3(0,.69,z),Vector3(8.95,.055,.026),dark)
		for j in range(7):
			var px := -3.0+float(j)
			box(n,Vector3(px,1.73,z),Vector3(.82,.65,.035),dark)
			box(n,Vector3(px,1.73,z+side*.025),Vector3(.70,.52,.025),glass)
			box(n,Vector3(px,1.91,z+side*.043),Vector3(.67,.08,.015),warm)
		for px in [-4.0,4.0]:
			# Dark doorway and a separate sliding panel with its attached glass/handle.
			box(n,Vector3(px,1.40,z),Vector3(.72,1.57,.042),dark)
			var door_name:String = ("FrontDoor" if side<0 else "BackDoor")+("L" if px<0 else "R")
			var door:=pivot(n,Vector3(px,1.40,z+side*.029),door_name)
			box(door,Vector3.ZERO,Vector3(.63,1.47,.035),metal)
			box(door,Vector3(0,.45,side*.024),Vector3(.34,.42,.025),glass)
			box(door,Vector3(.22,-.06,side*.035),Vector3(.05,.20,.025),dark)
		for px in [-2.2,2.2]:
			box(n,Vector3(px,.90,z+side*.015),Vector3(1.7,.17,.02),metal)
	for px in [-4.5,4.5]:
		box(n,Vector3(px,1.45,0),Vector3(.05,1.48,1.14),dark)
		box(n,Vector3(px,1.45,0),Vector3(.08,1.28,.88),glass)
	if variant==1:
		for side in [-1,1]:
			box(n,Vector3(0,2.18,side*1.10),Vector3(8.95,.16,.045),paint)
			box(n,Vector3(0,.93,side*1.12),Vector3(8.9,.10,.03),paint)
	elif variant==2:
		box(n,Vector3(0,2.91,0),Vector3(7.1,1.02,2.05),metal)
		box(n,Vector3(0,3.48,0),Vector3(7.35,.15,2.18),dark)
		for side in [-1,1]:
			for j in range(7):
				box(n,Vector3(-3.0+j,2.93,side*1.047),Vector3(.78,.55,.04),glass)
			box(n,Vector3(0,3.29,side*1.05),Vector3(7.05,.10,.055),paint)
	box(n,Vector3(0,2.57 if variant!=2 else 3.57,0),Vector3(2.4,.13,1.0),dark)
	for j in range(9):
		box(n,Vector3(-1.0+float(j)*.25,2.65,0),Vector3(.075,.055,.82),metal)

const Layout=preload("res://station_layout.gd")

func sign3d(parent:Node3D,p:Vector3,text:String,width:float,back:Material,size:int=46) -> Label3D:
	box(parent,p-Vector3(0,0,.09),Vector3(width,.66,.16),back)
	var label:=Label3D.new()
	parent.add_child(label)
	label.position=p
	label.text=text
	label.font_size=size
	label.pixel_size=.009
	label.outline_size=4
	label.modulate=Color("fff4dd")
	return label

func station(parent:Node3D, city:int, station_name:String="", region_id:int=0, accent:Color=Color("4d7385"), regional:Dictionary={}) -> Label3D:
	var stone:=material(Color(String(regional.get("wall","ffffff"))).lerp(Color.WHITE,.50),.87,0,texture_from_png("res://textures/limestone.png",Color("ac9e8a")))
	var brick:=material(Color(String(regional.get("wall","ffffff"))).lerp(Color.WHITE,.40),.9,0,texture_from_png("res://textures/brick.png",Color("754031")))
	var trim:=material(Color(String(regional.get("wall","cbbda7"))).lerp(Color("cbbda7"),.40))
	var dark:=material(Color("303b47"),.62)
	var glass:=material(Color(String(regional.get("glass","426a83"))),.22,.15)
	var warm:=material(Color("f7d2a0"),.65,0,null,true)
	var gold:=material(Color("c5ab79"),.43,.28)
	var wood:=material(Color("725139"),.75)
	var wall:Material=brick if city==1 else stone
	var center:=-4.8
	var roof:=pivot(parent,Vector3.ZERO,"UpperStructure")
	var walls:=pivot(parent,Vector3.ZERO,"HighWalls")
	var h:=4.8
	var width:=Layout.EAST-Layout.WEST
	var depth:=Layout.SOUTH-Layout.NORTH
	var spans:=[Vector2(Layout.WEST,Layout.ENTRY_LEFT),Vector2(Layout.ENTRY_RIGHT,Layout.EAST)]
	var plinths:=[Vector4(center,Layout.NORTH,width,.24),Vector4(Layout.WEST,-8.6,.24,depth),Vector4(Layout.EAST,-8.6,.24,depth)]
	for span in spans: plinths.append(Vector4((span.x+span.y)*.5,Layout.SOUTH,span.y-span.x,.24))
	for r in plinths:
		box(parent,Vector3(r.x,.27,r.y),Vector3(r.z,.54,r.w),trim)
		box(walls,Vector3(r.x,(h+.54)*.5,r.y),Vector3(r.z,h-.54,r.w),wall)
		box(walls,Vector3(r.x,h-.14,r.y),Vector3(r.z+.10,.16,r.w+.10),trim)
	box(parent,Vector3(center,.045,-8.6),Vector3(width-.28,.065,depth-.28),material(Color("5b6160"),.45))
	var tile_mats:=[material(Color("c9c0ae"),.58),material(Color("a9a69d"),.58)]
	for x in range(-13,4):
		for z in range(-12,-4):
			box(parent,Vector3(x,.085,z),Vector3(.96,.02,.96),tile_mats[(x+z+26)%2])
	box(parent,Vector3(center,.108,-8.6),Vector3(3.3,.018,7.95),material(accent.darkened(.24),.55))
	for x in [-6.36,-3.24]:
		box(parent,Vector3(x,.122,-8.6),Vector3(.08,.018,7.9),gold)
	var mat_accent:=material(accent,.65)
	box(parent,Vector3(center,.08,-4.17),Vector3(4.35,.025,.48),gold)
	for x in [-12.3,-10.4,-8.5,-1.35,.55,2.45]:
		box(walls,Vector3(x,2.5,-4.24),Vector3(1.4,2.9,.1),dark)
		box(walls,Vector3(x,2.5,-4.17),Vector3(1.18,2.68,.06),glass)
		for y in [1.8,2.9]:
			box(walls,Vector3(x,y,-4.12),Vector3(1.2,.07,.04),trim)
		box(walls,Vector3(x,2.5,-4.12),Vector3(.065,2.72,.045),trim)
	for x in [Layout.ENTRY_LEFT+.05,Layout.ENTRY_RIGHT-.05]:
		box(walls,Vector3(x,2.25,-4.35),Vector3(.28,4.5,.5),trim)
	box(walls,Vector3(center,4.24,-4.35),Vector3(4.5,.42,.5),trim)
	for z in [-11.4,-9.6,-7.8,-6.0]:
		for x in [Layout.WEST-.16,Layout.EAST+.16]:
			box(walls,Vector3(x,2.6,z),Vector3(.11,2.65,1.34),glass)
			box(walls,Vector3(x,2.6,z),Vector3(.15,2.68,.065),trim)
	for x in [-12.0,-9.8,-7.6,-2.0,.2,2.4]:
		box(walls,Vector3(x,2.85,-12.64),Vector3(1.52,2.25,.08),glass)
		box(walls,Vector3(x,2.85,-12.58),Vector3(.08,2.3,.06),trim)
	for i in range(Layout.DESKS.size()):
		var p:Vector2=Layout.DESKS[i]
		box(parent,Vector3(p.x,.52,p.y),Vector3(3.4,1.04,1.1),wood)
		box(parent,Vector3(p.x,1.08,p.y),Vector3(3.5,.12,1.19),trim)
		box(parent,Vector3(p.x,.68,p.y+.565),Vector3(3.12,.14,.025),mat_accent)
		for dx in [-.85,.85]:
			box(parent,Vector3(p.x+dx,1.23,p.y-.20),Vector3(.38,.22,.3),dark)
			box(parent,Vector3(p.x+dx,1.49,p.y-.20),Vector3(.49,.36,.09),dark)
			box(parent,Vector3(p.x+dx,1.49,p.y-.135),Vector3(.43,.30,.025),glass)
		sign3d(parent,Vector3(p.x,2.0,p.y+.22),"TICKETS" if i==0 else "INFORMATION",2.9,dark,32)
	for p in Layout.SEATS:
		box(parent,Vector3(p.x,.54,p.y),Vector3(3.1,.13,.9),wood)
		box(parent,Vector3(p.x,.94,p.y-.39),Vector3(3.1,.71,.12),wood)
		for dx in [-1.3,0,1.3]:
			box(parent,Vector3(p.x+dx,.27,p.y),Vector3(.12,.54,.75),dark)
			box(parent,Vector3(p.x+dx,.85,p.y),Vector3(.075,.11,.7),gold)
	sign3d(parent,Vector3(center,1.95,-12.31),"DEPARTURES",3.6,dark,38)
	box(parent,Vector3(center,1.4,-12.4),Vector3(3.6,.52,.10),dark)
	var info:=Label3D.new()
	parent.add_child(info)
	info.position=Vector3(center,1.43,-12.32)
	info.text="N  ROUTE MAP   •   T  BOARD"
	info.font_size=26
	info.pixel_size=.009
	info.modulate=Color("e5c586")
	for p in Layout.COLUMNS:
		box(parent,Vector3(p.x,.22,p.y),Vector3(.52,.44,.52),trim)
		cyl(walls,Vector3(p.x,2.4,p.y),.19,.22,4.3,trim,12)
		box(walls,Vector3(p.x,4.6,p.y),Vector3(.52,.21,.52),trim)
	box(roof,Vector3(center,4.96,-8.6),Vector3(width+.48,.32,depth+.48),trim)
	box(roof,Vector3(center,5.26,-8.6),Vector3(width+.65,.24,depth+.65),dark)
	var tower_h:float=float([10.0,6.7,8.1][city])+float(region_id%5)*.43
	var tower_w:float=float([9.0,13.5,11.0][city])+float(region_id%3)*.4
	box(roof,Vector3(center,5.4+tower_h*.5,-9.6),Vector3(tower_w,tower_h,5.8),wall)
	for i in range(int(tower_h/1.85)):
		var y:=6.4+float(i)*1.85
		for j in range(int(tower_w/1.3)):
			var x:=center-tower_w*.5+.7+float(j)*1.3
			box(roof,Vector3(x,y,-6.66),Vector3(.96,1.46,.10),dark)
			box(roof,Vector3(x,y,-6.59),Vector3(.78,1.24,.055),glass)
			box(roof,Vector3(x,y,-6.54),Vector3(.045,1.25,.035),trim)
			box(roof,Vector3(x,y-.76,-6.50),Vector3(1.06,.12,.18),trim)
		box(roof,Vector3(center,y+.91,-9.6),Vector3(tower_w+.14,.095,5.94),trim)
	box(roof,Vector3(center,5.4+tower_h+.15,-9.6),Vector3(tower_w+.55,.28,6.3),trim)
	box(roof,Vector3(center,5.4+tower_h+.6,-9.6),Vector3(tower_w-.4,.75,5.3),dark)
	box(roof,Vector3(center,4.65,-3.47),Vector3(8.0,.33,2.25),trim)
	for x in Layout.PORTICO:
		box(parent,Vector3(x,.19,-2.9),Vector3(.62,.38,.62),trim)
		cyl(walls,Vector3(x,2.3,-2.9),.2,.26,4.3,trim,16)
		box(walls,Vector3(x,4.43,-2.9),Vector3(.65,.19,.65),trim)
	var sign:=sign3d(roof,Vector3(center,5.55,-2.31),station_name,8.05,dark,66)
	var soil:=material(Color("454037"))
	var green:=Color(String(regional.get("leaf","546b44")))
	var canopy:=material(green,.95)
	var leaf:=material(green.lightened(.13),.95)
	var plant:String=regional.get("plant","broadleaf")
	for p in Layout.PLANTERS:
		box(parent,Vector3(p.x,.27,p.y),Vector3(2.65,.54,2.05),stone)
		box(parent,Vector3(p.x,.55,p.y),Vector3(2.35,.05,1.75),soil)
		match plant:
			"palm":
				cyl(parent,Vector3(p.x,2.12,p.y),.10,.19,3.14,wood,12)
				for i in range(8):
					var a:=float(i)*TAU/8.0
					var frond:=ellipsoid(parent,Vector3(p.x+cos(a)*.63,3.75,p.y+sin(a)*.63),Vector3(1.75,.23,.40),canopy if i%2==0 else leaf)
					frond.rotation.y=-a
				ellipsoid(parent,Vector3(p.x,3.89,p.y),Vector3(.55,.44,.56),leaf)
			"pine":
				cyl(parent,Vector3(p.x,1.33,p.y),.12,.18,1.55,wood,10)
				for i in range(3):
					cyl(parent,Vector3(p.x,2.0+float(i)*.66,p.y),.035,1.03-float(i)*.21,1.49,canopy if i%2==0 else leaf,12)
			"cypress":
				cyl(parent,Vector3(p.x,1.42,p.y),.10,.16,1.75,wood,12)
				ellipsoid(parent,Vector3(p.x,2.95,p.y),Vector3(1.20,3.1,1.20),canopy)
			_:
				cyl(parent,Vector3(p.x,1.55,p.y),.12,.20,2.1,wood,10)
				ellipsoid(parent,Vector3(p.x,3.05,p.y),Vector3(2.45,2.0,2.05),canopy)
				ellipsoid(parent,Vector3(p.x+.48,3.35,p.y+.12),Vector3(1.40,1.6,1.6),leaf)
		box(parent,Vector3(p.x,.62,p.y+.88),Vector3(2.65,.12,.29),wood)
	var k:=Layout.KIOSK
	box(parent,Vector3(k.x,1.35,k.y),Vector3(3.6,2.7,2.4),dark)
	box(parent,Vector3(k.x,2.80,k.y),Vector3(3.95,.20,2.75),mat_accent)
	box(parent,Vector3(k.x,1.6,k.y+1.23),Vector3(2.7,1.3,.12),glass)
	box(parent,Vector3(k.x,1.12,k.y+1.27),Vector3(3.3,.15,.18),trim)
	sign3d(parent,Vector3(k.x,2.48,k.y+1.38),"NEWS  /  COFFEE",3.25,dark,32)
	for x in [-7.9,-1.7]:
		box(parent,Vector3(x,.08,-.9),Vector3(.26,.12,.26),warm)
	return sign
