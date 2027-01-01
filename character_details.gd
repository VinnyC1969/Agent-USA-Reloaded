extends RefCounted
# Original 3D character wardrobe and mesh details for Agent 64.
# Stable IDs determine the look: no random changes when a passenger travels.
const NAMES:=["Office suit","Hooded sweatshirt","Long overcoat","Knit jacket","Station uniform","Travel cardigan","Denim jacket","Sport windbreaker","Field parka","Business blazer","Cable-knit sweater","Weekend vest"]
const COLORS:=[Color("344b65"),Color("66747c"),Color("98704b"),Color("8e4045"),Color("335e59"),Color("59466e"),Color("406984"),Color("255f67"),Color("69774f"),Color("854955"),Color("77614d"),Color("35546a")]
const BODY_TYPES:=[Vector3(1.02,1.04,.98),Vector3(.91,.94,.91),Vector3(1.11,1.0,1.05),Vector3(.93,1.07,.93),Vector3(1.03,.98,1.06),Vector3(1.00,.94,1.0)]
const SKINS:=[Color("e1b596"),Color("b7805b"),Color("83543b"),Color("f0c7a4"),Color("ad8565"),Color("d09c7e"),Color("95664d"),Color("ecbaa2")]
const HAIRS:=[Color("332721"),Color("231d1a"),Color("633b26"),Color("aa8b53"),Color("6c6762"),Color("40352f"),Color("813b27"),Color("a6a09a")]
const PROFILES:=[
	[Vector3(.145,-.215,.113),Vector3(.176,-.15,.126),Vector3(.186,-.047,.125),Vector3(.209,.05,.142),Vector3(.225,.145,.143),Vector3(.192,.198,.122),Vector3(.105,.221,.080)],
	[Vector3(.155,-.218,.122),Vector3(.189,-.14,.143),Vector3(.199,-.03,.14),Vector3(.214,.07,.145),Vector3(.224,.145,.145),Vector3(.189,.199,.132),Vector3(.105,.221,.081)]
]
static func wardrobe(appearance:int,override:int=-1)->int:
	return posmod(appearance,NAMES.size()) if override<0 else clampi(override,0,NAMES.size()-1)
static func proportions(appearance:int)->Vector3:
	return BODY_TYPES[posmod(appearance,6)]
static func shape(art,parent:Node3D,p:Vector3,rings:Array,m:Material,sides:int=18)->MeshInstance3D:
	# Smooth, oval-section loft instead of the straight cylinder torso.
	# Rings are (horizontal radius, height, depth radius).
	var key:="loft"+str(rings)+str(sides)
	if not art.meshes.has(key):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		for j in range(rings.size()-1):
			var lo:Vector3=rings[j]
			var hi:Vector3=rings[j+1]
			for k in range(sides):
				var a:=float(k)*TAU/sides
				var b:=float(k+1)*TAU/sides
				var v0:=Vector3(cos(a)*lo.x,lo.y,sin(a)*lo.z)
				var v1:=Vector3(cos(b)*lo.x,lo.y,sin(b)*lo.z)
				var v2:=Vector3(cos(a)*hi.x,hi.y,sin(a)*hi.z)
				var v3:=Vector3(cos(b)*hi.x,hi.y,sin(b)*hi.z)
				# Godot's front-face winding is clockwise.
				for v in [v0,v1,v2,v1,v3,v2]: st.add_vertex(v)
		for j in [0,rings.size()-1]:
			var ring:Vector3=rings[j]
			for k in range(sides):
				var a:=float(k)*TAU/sides
				var b:=float(k+1)*TAU/sides
				var v0:=Vector3(cos(a)*ring.x,ring.y,sin(a)*ring.z)
				var v1:=Vector3(cos(b)*ring.x,ring.y,sin(b)*ring.z)
				var center:=Vector3(0,ring.y,0)
				for v in ([center,v1,v0] if j==0 else [center,v0,v1]): st.add_vertex(v)
		st.index()
		st.generate_normals()
		art.meshes[key]=st.commit()
	return art.piece(parent,p,art.meshes[key],m)

static func torso(art,parent:Node3D,cloth:Material,hero:bool,style:int):
	shape(art,parent,Vector3(0,1.135,0),PROFILES[1 if style in [1,7,8,10,11] else 0],cloth)
	# A rounded waist and tailored lower coat overlap but no separate
	# cylinder-shaped shoulders. Coat hem stays above moving knees.
	var hem:float=.72 if style in [2,8] else .81
	var hem_rings:=[Vector3(.199,hem,.143),Vector3(.193,.86,.14),Vector3(.174,.97,.126),Vector3(.180,1.0,.127)]
	if hero: hem_rings[0]=Vector3(.201,.77,.143)
	shape(art,parent,Vector3.ZERO,hem_rings,cloth,16)

static func clothes(art,body:Node3D,style:int,hero:bool,cloth:Material,seam:Material,lapel:Material,accent:Material,metal:Material,sole:Material):
	if hero:
		# Field kit, embroidered badge, compact utility pouches, purple collar.
		for i in [-1,1]:
			var pouch:MeshInstance3D=art.box(body,Vector3(i*.183,.87,.055),Vector3(.10,.16,.145),seam)
			pouch.rotation.y=i*.19
			art.box(body,Vector3(i*.18,.932,-.012),Vector3(.09,.026,.035),metal)
		art.box(body,Vector3(-.115,1.215,-.171),Vector3(.047,.033,.014),accent)
		art.box(body,Vector3(-.115,1.215,-.183),Vector3(.025,.009,.015),metal)
		for i in [-1,1]:
			art.box(body,Vector3(i*.192,1.30,.015),Vector3(.096,.036,.17),seam)
		return
	match style:
		0,9:
			for i in [-1,1]:
				art.box(body,Vector3(i*.126,.99,-.139),Vector3(.095,.025,.024),seam)
			if style==9:
				var handkerchief:MeshInstance3D=art.box(body,Vector3(.127,1.23,-.158),Vector3(.076,.038,.024),accent)
				handkerchief.rotation.z=.14
		1:
			# Kangaroo pocket and ribbed waist.
			art.ellipsoid(body,Vector3(0,.956,-.135),Vector3(.24,.15,.058),lapel)
			art.box(body,Vector3(0,.885,-.144),Vector3(.26,.035,.035),seam)
		2,8:
			# Long coat / expedition parka with big flap pockets and scarf.
			for i in [-1,1]:
				art.box(body,Vector3(i*.119,.855,-.131),Vector3(.115,.116,.044),lapel)
				art.box(body,Vector3(i*.119,.916,-.157),Vector3(.12,.039,.025),seam)
			var scarf:MeshInstance3D=art.cyl(body,Vector3(0,1.375,0),.106,.127,.089,accent,16)
			scarf.scale.z=.88
			art.box(body,Vector3(.03,1.19,-.169),Vector3(.101,.27,.041),accent)
		3,10:
			# Raised patterned knit and cuffs, or a contrasting jumper.
			for yy in [1.035,1.08,1.125]:
				for i in [-1,1]:
					var knit:MeshInstance3D=art.box(body,Vector3(i*.078,yy,-.147),Vector3(.058,.019,.017),accent if style==3 else lapel)
					knit.rotation.z=i*.34
		4:
			for i in [-1,1]:
				art.box(body,Vector3(i*.185,1.296,.008),Vector3(.087,.031,.16),metal)
			for yy in [1.00,1.13,1.24]:
				art.ellipsoid(body,Vector3(0,yy,-.159),Vector3(.024,.024,.02),metal)
		5:
			for i in [-1,1]:
				art.box(body,Vector3(i*.13,.955,-.14),Vector3(.077,.086,.038),lapel)
			for yy in [.95,1.045,1.135,1.22]:
				art.ellipsoid(body,Vector3(.007,yy,-.163),Vector3(.024,.024,.015),metal)
		6:
			for i in [-1,1]:
				art.box(body,Vector3(i*.118,1.18,-.152),Vector3(.125,.095,.036),lapel)
				art.box(body,Vector3(i*.118,1.23,-.175),Vector3(.134,.031,.017),seam)
				art.ellipsoid(body,Vector3(i*.118,1.204,-.18),Vector3(.024,.024,.016),metal)
		7:
			for i in [-1,1]:
				var stripe:MeshInstance3D=art.box(body,Vector3(i*.141,1.19,-.137),Vector3(.04,.25,.035),accent)
				stripe.rotation.z=i*.19
		11:
			for yy in [1.0,1.075,1.15,1.225]:
				art.box(body,Vector3(0,yy,-.155),Vector3(.29,.022,.025),lapel)
			art.box(body,Vector3(0,1.12,-.178),Vector3(.025,.35,.017),seam)

static func face_details(art,head:Node3D,appearance:int,style:int,hero:bool,skin:Material,hair:Material,shoe:Material,white:Material):
	var facial:=posmod(floori(float(appearance)/2.0),6)
	var iris_color:Color=[Color("384b47"),Color("755341"),Color("495d77"),Color("394339"),Color("61513c")][posmod(appearance,5)]
	var iris=art.material(iris_color)
	var cheek=art.material(skin.albedo_color.lightened(.055))
	for i in [-1,1]:
		art.ellipsoid(head,Vector3(i*.082,.081,-.087),Vector3(.071,.061,.049),cheek)
		art.ellipsoid(head,Vector3(i*.052,.133,-.136),Vector3(.022,.022,.014),iris)
		art.ellipsoid(head,Vector3(i*.052-.004,.138,-.143),Vector3(.007,.007,.006),white)
	# A subtle jawline, nose wings and a lower lip add depth at close zoom.
	art.ellipsoid(head,Vector3(0,.096,-.149),Vector3(.057,.037,.046),skin)
	art.ellipsoid(head,Vector3(0,.028,-.122),Vector3(.061,.018,.021),art.material(skin.albedo_color.darkened(.13)))
	if hero:
		art.ellipsoid(head,Vector3(0,.006,-.047),Vector3(.173,.072,.151),art.material(skin.albedo_color.darkened(.10)))
	elif facial==1 or facial==4:
		# Short beard and moustache silhouettes.
		art.ellipsoid(head,Vector3(0,.018,-.079),Vector3(.168,.079,.116),hair)
		art.ellipsoid(head,Vector3(0,.058,-.139),Vector3(.10,.019,.021),hair)
	elif facial==2 and style!=0:
		# Thin-frame eyewear, including arms behind the ears.
		for i in [-1,1]:
			art.box(head,Vector3(i*.053,.153,-.148),Vector3(.087,.009,.013),shoe)
			art.box(head,Vector3(i*.053,.112,-.148),Vector3(.087,.008,.013),shoe)
			art.box(head,Vector3(i*.095,.133,-.144),Vector3(.010,.044,.014),shoe)
			art.box(head,Vector3(i*.011,.131,-.149),Vector3(.008,.033,.016),shoe)
			art.box(head,Vector3(i*.112,.135,-.074),Vector3(.015,.012,.132),shoe)
		art.box(head,Vector3(0,.138,-.153),Vector3(.023,.009,.011),shoe)
	if not hero and style in [6,9,10]:
		# Different original hairstyles: side sweep, bob, textured short crop.
		if style==6:
			for i in [-1,1]:
				art.ellipsoid(head,Vector3(i*.109,.163,.035),Vector3(.062,.187,.17),hair)
		elif style==9:
			for i in [-1,1]:
				art.ellipsoid(head,Vector3(i*.11,.09,.052),Vector3(.071,.28,.19),hair)
			art.ellipsoid(head,Vector3(-.063,.222,-.079),Vector3(.18,.068,.086),hair)
		else:
			for i in [-1,0,1]:
				art.ellipsoid(head,Vector3(i*.076,.237,.012),Vector3(.116,.095,.18),hair)

static func arm_details(art,arm:Node3D,elbow:Node3D,i:int,style:int,hero:bool,accent:Material,seam:Material,metal:Material):
	if hero and i==-1:
		art.box(elbow,Vector3(-.046,-.204,-.025),Vector3(.054,.086,.077),seam)
		art.box(elbow,Vector3(-.076,-.204,-.025),Vector3(.014,.059,.052),art.material(Color("68decd")))
	elif style in [6,7,8,11]:
		art.box(arm,Vector3(i*.066,-.082,-.035),Vector3(.028,.118,.06),accent)
	if not hero and style in [0,9] and i==-1:
		art.cyl(elbow,Vector3(0,-.251,0),.054,.054,.027,metal,10)
