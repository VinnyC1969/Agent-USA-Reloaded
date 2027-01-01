extends RefCounted
# Original, compressed-scale city dioramas. Landmarks are stylized geometric
# interpretations, not survey-accurate models or real-world station geography.
const PROFILES := [
	{"district":"MOTOR CITY","landmark":"Art Deco automotive tower","wall":"d7c0a4","stone":"b4906d","side":"83604d","glass":"53707c","sky":"435970","sun":"ffe2bd","plant":"broadleaf","leaf":"617a45","ground":"6d7462","land":"urban"},
	{"district":"WINDY CITY","landmark":"Twin-antenna skyscraper","wall":"e3c3a9","stone":"57616b","side":"9e8069","glass":"405364","sky":"516983","sun":"f9e3cc","plant":"broadleaf","leaf":"637b58","ground":"69787f","land":"urban"},
	{"district":"MANHATTAN","landmark":"Stepped spire skyscraper","wall":"ddd2bd","stone":"b6b2a0","side":"718391","glass":"3f586b","sky":"536780","sun":"ffdcbc","plant":"broadleaf","leaf":"6e8059","ground":"767c78","land":"urban"},
	{"district":"LAKE ERIE","landmark":"Terminal clock tower","wall":"d7c4b1","stone":"b1a18c","side":"896654","glass":"557380","sky":"657d8b","sun":"f5e8d0","plant":"broadleaf","leaf":"627c56","ground":"637a73","land":"lake"},
	{"district":"THREE RIVERS","landmark":"Golden steel arch bridge","wall":"dfc5a5","stone":"c2ab85","side":"7d6550","glass":"486b78","sky":"577183","sun":"ffe0b7","plant":"broadleaf","leaf":"587746","ground":"738268","land":"river"},
	{"district":"CENTER CITY","landmark":"Ornate civic clock tower","wall":"ddd1bc","stone":"b8b29d","side":"905b4a","glass":"5c7882","sky":"536d85","sun":"ffe9cf","plant":"broadleaf","leaf":"73804e","ground":"69746c","land":"urban"},
	{"district":"HARBOR DISTRICT","landmark":"Red-brick historic clock hall","wall":"d5b09b","stone":"944d3c","side":"c2a28b","glass":"456575","sky":"697f95","sun":"f5e1c1","plant":"broadleaf","leaf":"6f8a5a","ground":"667d78","land":"lake"},
	{"district":"CAPITAL DISTRICT","landmark":"Classical domed capitol","wall":"ece5d8","stone":"ded7c7","side":"b5b2a3","glass":"6b8791","sky":"768fa0","sun":"fff0d2","plant":"broadleaf","leaf":"6c874f","ground":"7b8b69","land":"park"},
	{"district":"PEACHTREE DISTRICT","landmark":"Modern pointed glass tower","wall":"e2d4c0","stone":"8396a0","side":"a37b63","glass":"587e8e","sky":"718b9b","sun":"ffe6b8","plant":"broadleaf","leaf":"617d45","ground":"738765","land":"urban"},
	{"district":"BISCAYNE BAY","landmark":"Pastel Art Deco hotel","wall":"efcfc1","stone":"eed7bb","side":"90c0bb","glass":"65a1ad","sky":"78b6ce","sun":"fff3ca","plant":"palm","leaf":"609855","ground":"83ab96","land":"coast"},
	{"district":"MISSISSIPPI RIVER","landmark":"Gateway-inspired steel arch","wall":"d1aaa0","stone":"c2c6c3","side":"997561","glass":"537683","sky":"66899e","sun":"ffe0b5","plant":"broadleaf","leaf":"719157","ground":"778e71","land":"river"},
	{"district":"CROSSROADS","landmark":"Art Deco crown tower","wall":"d6c4aa","stone":"b7aa8e","side":"8c6451","glass":"52717d","sky":"68869b","sun":"ffdfb1","plant":"broadleaf","leaf":"7b8b4a","ground":"8a896b","land":"park"},
	{"district":"FRONT RANGE","landmark":"Rocky Mountain skyline","wall":"ddd5bd","stone":"b5a28c","side":"857d70","glass":"63888e","sky":"739ebc","sun":"fff0d2","plant":"pine","leaf":"486f55","ground":"8d9175","land":"mountain"},
	{"district":"WASATCH FRONT","landmark":"Granite spire complex","wall":"e1d4c2","stone":"b5b4ac","side":"a99272","glass":"6c8d99","sky":"769cb3","sun":"fff0d3","plant":"pine","leaf":"547953","ground":"9d987a","land":"mountain"},
	{"district":"SOUTHERN CALIFORNIA","landmark":"Palm-lined hillside district","wall":"ecd2aa","stone":"d1bb96","side":"d7a779","glass":"78a5b3","sky":"94bacd","sun":"ffe6ad","plant":"palm","leaf":"78934f","ground":"a49f74","land":"hills"},
	{"district":"THE BAY","landmark":"Red suspension bridge","wall":"ddd3c1","stone":"b95b43","side":"b7c3be","glass":"547e91","sky":"82a4bc","sun":"fff0d4","plant":"cypress","leaf":"50775d","ground":"7d937e","land":"coast"},
	{"district":"PUGET SOUND","landmark":"Needle observation tower","wall":"d0c7b8","stone":"d3d4cb","side":"7f969d","glass":"557b91","sky":"6d8b9e","sun":"eef1e5","plant":"pine","leaf":"456b56","ground":"6d8679","land":"lake"},
	{"district":"TWIN CITIES","landmark":"Glass crown skyscraper","wall":"e2d8cb","stone":"a4aeb4","side":"a0816b","glass":"52798d","sky":"7189a5","sun":"ffe5cd","plant":"pine","leaf":"587a51","ground":"71857a","land":"park"},
	{"district":"PACIFIC NORTHWEST","landmark":"River truss crossing","wall":"c5cbb2","stone":"64856f","side":"6e7971","glass":"507c89","sky":"789ba5","sun":"f7e5c5","plant":"pine","leaf":"47704d","ground":"658471","land":"forest"},
	{"district":"CENTRAL VALLEY","landmark":"Copper-domed civic hall","wall":"e4d4b6","stone":"c6b495","side":"a99476","glass":"6f929a","sky":"92b2bf","sun":"fff1c6","plant":"broadleaf","leaf":"86934a","ground":"a9a67a","land":"park"},
	{"district":"DESERT STRIP","landmark":"Illuminated desert resort tower","wall":"e7c7b3","stone":"c9a7ab","side":"b08c79","glass":"567c96","sky":"7c9fc1","sun":"ffe3b6","plant":"cactus","leaf":"6d9a64","ground":"c6a779","land":"desert"},
	{"district":"SONORAN VALLEY","landmark":"Desert observatory","wall":"e1bea0","stone":"c79a76","side":"9c6d53","glass":"779ba6","sky":"8caec3","sun":"ffecbb","plant":"cactus","leaf":"608e62","ground":"c9a77b","land":"desert"},
	{"district":"RIO GRANDE","landmark":"Adobe terraced tower","wall":"d8b491","stone":"bb8a67","side":"9f6c50","glass":"68838b","sky":"8aa6be","sun":"ffe3b2","plant":"cactus","leaf":"648752","ground":"bd9570","land":"desert"},
	{"district":"TRINITY DISTRICT","landmark":"Spherical observation tower","wall":"ded0b6","stone":"9ea7ae","side":"838f99","glass":"52768d","sky":"7d99b4","sun":"ffe5bc","plant":"broadleaf","leaf":"718d52","ground":"8d9a70","land":"urban"},
	{"district":"GULF COAST","landmark":"Orbital science complex","wall":"dedbd0","stone":"b8c9cf","side":"7c9ba1","glass":"517f96","sky":"80a6bb","sun":"fff0ce","plant":"palm","leaf":"6d995d","ground":"81a186","land":"coast"},
	{"district":"CRESCENT CITY","landmark":"Ironwork balcony hall","wall":"e2cbb7","stone":"c6a884","side":"8b7264","glass":"66868c","sky":"839eaa","sun":"ffe8c3","plant":"broadleaf","leaf":"719257","ground":"80a082","land":"river"},
	{"district":"RIVER BLUFF","landmark":"Music district hall","wall":"dbbba3","stone":"af786a","side":"946956","glass":"67818a","sky":"7994a5","sun":"ffe0b6","plant":"broadleaf","leaf":"738a53","ground":"84976b","land":"river"},
	{"district":"MUSIC DISTRICT","landmark":"Tiered concert auditorium","wall":"e7d4b4","stone":"baaa8c","side":"9e8268","glass":"65838e","sky":"7898ad","sun":"ffe9c6","plant":"broadleaf","leaf":"79934e","ground":"8a9b72","land":"park"},
	{"district":"QUEEN CITY","landmark":"Glass crown tower","wall":"e1dac6","stone":"a4abb4","side":"8b9aa3","glass":"57788b","sky":"809db3","sun":"ffe8c5","plant":"broadleaf","leaf":"718e57","ground":"819877","land":"urban"},
	{"district":"GREAT LAKES","landmark":"Waterfront grain elevators","wall":"d4c9ae","stone":"ada798","side":"777f78","glass":"6a8a98","sky":"778eaa","sun":"e8efda","plant":"pine","leaf":"5b7a59","ground":"798d81","land":"lake"}
]

var art
var buckets:Dictionary={}
var primitive:Dictionary={}
var nodes:=0
const ASPHALT:=Color("41494e")
const CONCRETE:=Color("aeb1a9")
const WARM:=Color("f8d49d")
const DARK:=Color("28343c")
const ROAD_LINE:=Color("c6b77e")

func _init(visuals):
	art=visuals

static func profile(id:int) -> Dictionary:
	return PROFILES[clampi(id,0,PROFILES.size()-1)]

func get_mesh(shape:String) -> Mesh:
	if primitive.has(shape): return primitive[shape]
	var mesh:Mesh
	match shape:
		"tube","cone","spire":
			var m:=CylinderMesh.new()
			m.height=1.0
			m.bottom_radius=.5
			m.top_radius=.5 if shape=="tube" else (0.0 if shape=="cone" else .18)
			m.radial_segments=12
			m.rings=1
			mesh=m
		"round":
			var m:=SphereMesh.new()
			m.radius=.5
			m.height=1.0
			m.radial_segments=12
			m.rings=8
			mesh=m
		_:
			var m:=BoxMesh.new()
			m.size=Vector3.ONE
			mesh=m
	primitive[shape]=mesh
	return mesh

func add(shape:String,pos:Vector3,size:Vector3,color:Color,rot:Basis=Basis.IDENTITY,glow:bool=false) -> void:
	var key:=shape+str(color)+str(glow)
	if not buckets.has(key):
		buckets[key]={"mesh":get_mesh(shape),"material":art.material(color,.82,0,null,glow),"transforms":[]}
	buckets[key]["transforms"].append(Transform3D(rot.scaled_local(size),pos))
	nodes+=1

func b(pos:Vector3,size:Vector3,col:Color) -> void:
	add("box",pos,size,col)

func glow(pos:Vector3,size:Vector3,col:Color) -> void:
	add("box",pos,size,col,Basis.IDENTITY,true)

func tube(pos:Vector3,size:Vector3,col:Color) -> void:
	add("tube",pos,size,col)

func ball(pos:Vector3,size:Vector3,col:Color) -> void:
	add("round",pos,size,col)

func cone(pos:Vector3,size:Vector3,col:Color) -> void:
	add("cone",pos,size,col)

func beam(a:Vector3,c:Vector3,width:float,col:Color,round_bar:bool=false) -> void:
	var diff:=c-a
	if diff.length()<.001: return
	var up:=diff.normalized()
	var right:=Vector3.RIGHT if absf(up.dot(Vector3.RIGHT))<.95 else Vector3.FORWARD
	var side:=right.cross(up).normalized()
	var orthogonal:=side.cross(up).normalized()
	var frame:=Basis(side,up,orthogonal)
	add("tube" if round_bar else "box",(a+c)*.5,Vector3(width,diff.length()+.03,width),col,frame)

func flush(parent:Node3D) -> int:
	var batch_count:=0
	for data in buckets.values():
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=data["mesh"]
		mm.instance_count=data["transforms"].size()
		mm.custom_aabb=AABB(Vector3(-31,-1,-34),Vector3(62,22,50))
		for i in range(mm.instance_count): mm.set_instance_transform(i,data["transforms"][i])
		var instance:=MultiMeshInstance3D.new()
		instance.multimesh=mm
		instance.material_override=data["material"]
		instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(instance)
		batch_count+=1
	buckets.clear()
	return batch_count

func palette(p:Dictionary,key:String) -> Color:
	return Color(String(p[key]))

func tower(o:Vector3,w:float,d:float,h:float,col:Color,glass:Color,mode:int=0) -> void:
	b(o+Vector3(0,h*.5,0),Vector3(w,h,d),col)
	b(o+Vector3(0,.20,0),Vector3(w+.18,.40,d+.18),col.darkened(.2))
	b(o+Vector3(0,h-.05,0),Vector3(w+.16,.19,d+.15),col.lightened(.13))
	var rows:=maxi(2,int(h/.85))
	var columns:=maxi(2,int(w/.69))
	for floor_no in range(rows):
		var y:=.58+float(floor_no)*(h-.6)/float(rows)
		if mode==1:
			b(o+Vector3(0,y,d*.5+.015),Vector3(w-.21,.51,.035),glass)
		else:
			for slot in range(columns):
				var x:=-w*.5+(float(slot)+.5)*w/columns
				var selected:Color=glass.lightened(.21) if (slot+floor_no*2)%7==0 else glass
				b(o+Vector3(x,y,d*.5+.02),Vector3(w/columns*.57,.49,.038),selected)
		for side in [-1,1]:
			b(o+Vector3(side*(w*.5+.015),y,0),Vector3(.032,.48,d*.62),glass)
	if mode==1:
		for slot in range(columns+1):
			var x:=-w*.5+slot*w/columns
			b(o+Vector3(x,h*.5,d*.5+.044),Vector3(.045,h-.42,.055),col.darkened(.18))
	if mode==2:
		for side in [-1,1]:
			b(o+Vector3(side*(w*.5-.12),h*.5,d*.5+.05),Vector3(.23,h,.16),col.lightened(.22))
	b(o+Vector3(0,h+.12,0),Vector3(w*.72,.25,d*.73),col.darkened(.13))

func clock_face(o:Vector3, radius:float, stone:Color) -> void:
	add("tube",o,Vector3(radius*2,.09,radius*2),DARK,Basis(Vector3.RIGHT,PI/2))
	add("tube",o+Vector3(0,0,.055),Vector3(radius*1.75,.08,radius*1.75),stone,Basis(Vector3.RIGHT,PI/2))
	beam(o+Vector3(0,0,.11),o+Vector3(-radius*.32,radius*.48,.11),.05,DARK)
	beam(o+Vector3(0,0,.11),o+Vector3(radius*.52,.02,.11),.045,DARK)

func historic(o:Vector3,w:float,d:float,h:float,col:Color,glass:Color) -> void:
	tower(o,w,d,h,col,glass,2)
	b(o+Vector3(0,h+.17,0),Vector3(w+.5,.33,d+.4),col.lightened(.20))
	b(o+Vector3(0,.85,d*.5+.04),Vector3(w*.30,1.35,.12),DARK)
	for x in [-w*.37,w*.37]:
		b(o+Vector3(x,.8,d*.5+.12),Vector3(.19,1.6,.23),col.lightened(.25))

func dome(o:Vector3, stone:Color,glass:Color) -> void:
	historic(o,8.8,3.5,2.65,stone,glass)
	b(o+Vector3(0,1.5,2.10),Vector3(4.3,.22,1.0),stone)
	for x in [-1.8,-.9,0,.9,1.8]:
		tube(o+Vector3(x,1.5,2.12),Vector3(.30,2.45,.30),stone.lightened(.13))
	b(o+Vector3(0,2.85,2.12),Vector3(4.45,.36,1.1),stone.lightened(.20))
	tube(o+Vector3(0,3.21,0),Vector3(3.5,.85,3.5),stone)
	for i in range(16):
		var a:=i*TAU/16
		b(o+Vector3(cos(a)*1.71,3.22,sin(a)*1.71),Vector3(.23,.68,.23),stone.lightened(.17))
	ball(o+Vector3(0,3.83,0),Vector3(3.33,2.85,3.33),stone.lightened(.14))
	tube(o+Vector3(0,5.36,0),Vector3(.58,.55,.58),stone)
	cone(o+Vector3(0,5.90,0),Vector3(.38,.65,.38),stone.lightened(.27))

func bridge(o:Vector3,steel:Color,suspension:bool) -> void:
	b(o+Vector3(0,.13,0),Vector3(16,.18,2.25),Color("4f5f60"))
	var deck_y:=1.5
	b(o+Vector3(0,deck_y,0),Vector3(14.8,.34,1.75),ASPHALT)
	for z in [-.98,.98]:
		b(o+Vector3(0,deck_y+.28,z),Vector3(14.9,.17,.14),steel)
		if suspension:
			for x in [-4.5,4.5]:
				b(o+Vector3(x,2.9,z),Vector3(.42,5.5,.48),steel)
				b(o+Vector3(x,5.53,0),Vector3(.48,.26,2.28),steel)
				b(o+Vector3(x,4.22,0),Vector3(.39,.22,2.12),steel)
			for k in range(18):
				var x:=-7.0+k*14.0/18.0
				var x2:=-7.0+(k+1)*14.0/18.0
				var f:=func(xx:float): return 2.5+3.1*pow(absf(xx)/4.5,1.8) if absf(xx)<=4.5 else 5.6-(absf(xx)-4.5)*1.02
				var y:float=f.call(x)
				var y2:float=f.call(x2)
				beam(o+Vector3(x,y,z),o+Vector3(x2,y2,z),.11,steel,true)
				beam(o+Vector3(x,deck_y+.20,z),o+Vector3(x,y,z),.052,steel,true)
		else:
			for k in range(24):
				var x:=-7.1+k*14.2/24.0
				var x2:=-7.1+(k+1)*14.2/24.0
				var y:=deck_y+4.0*sqrt(maxf(0.0,1.0-pow(x/7.15,2)))
				var y2:=deck_y+4.0*sqrt(maxf(0.0,1.0-pow(x2/7.15,2)))
				beam(o+Vector3(x,y,z),o+Vector3(x2,y2,z),.17,steel)
				if k%2==0: beam(o+Vector3(x,deck_y+.2,z),o+Vector3(x,y,z),.095,steel)
	for x in [-6.8,6.8]: b(o+Vector3(x,.74,0),Vector3(.65,1.5,2.1),CONCRETE)
	for x in range(-6,7,2): b(o+Vector3(x,deck_y+.18,0),Vector3(.8,.022,.055),ROAD_LINE)

func arch(o:Vector3,col:Color) -> void:
	# Tapered continuous steel-like arch, original faceted geometry.
	for k in range(38):
		var a:=float(k)*PI/38
		var q:=float(k+1)*PI/38
		var p1:=o+Vector3(-5.2*cos(a),8.0*pow(sin(a),.87),0)
		var p2:=o+Vector3(-5.2*cos(q),8.0*pow(sin(q),.87),0)
		beam(p1,p2,.32+.42*pow(absf(cos(a)),1.6),col)
	for x in [-5.2,5.2]: b(o+Vector3(x,.14,0),Vector3(1.23,.28,1.65),CONCRETE)

func mountain(o:Vector3,w:float,h:float,d:float,col:Color,snow:bool) -> void:
	cone(o+Vector3(0,h*.5,0),Vector3(w,h,d),col)
	if snow:
		cone(o+Vector3(0,h*.88,0),Vector3(w*.27,h*.27,d*.27),Color("dce5e6"))

func needle(o:Vector3,stone:Color,glass:Color) -> void:
	tube(o+Vector3(0,.24,0),Vector3(2.3,.48,2.3),stone.darkened(.2))
	for i in range(3):
		var a:=TAU*i/3
		var x:=cos(a)
		var z:=sin(a)
		beam(o+Vector3(x*1.10,.45,z*1.10),o+Vector3(x*.25,5.8,z*.25),.33,stone)
	tube(o+Vector3(0,3.1,0),Vector3(.28,5.7,.28),stone)
	tube(o+Vector3(0,5.72,0),Vector3(2.45,.24,2.45),stone)
	tube(o+Vector3(0,6.00,0),Vector3(2.14,.49,2.14),glass.darkened(.22))
	ball(o+Vector3(0,6.29,0),Vector3(3.20,.60,3.20),stone.lightened(.24))
	tube(o+Vector3(0,6.63,0),Vector3(.13,.75,.13),stone)
	cone(o+Vector3(0,7.14,0),Vector3(.13,.43,.13),stone)

func landmark(id:int,o:Vector3,p:Dictionary) -> void:
	var col:=palette(p,"stone")
	var glass:=palette(p,"glass")
	var side:=palette(p,"side")
	match id:
		0: # Detroit: warm stepped, vertical Art Deco massing.
			historic(o,5.4,3.3,5.5,col,glass)
			tower(o+Vector3(0,5.5,0),3.6,2.5,2.6,col,glass,2)
			tower(o+Vector3(0,8.1,0),2.45,1.85,1.4,col.lightened(.10),glass,2)
			b(o+Vector3(0,9.80,0),Vector3(1.5,.60,1.35),Color("9a6e43"))
			for x in [-1.76,1.76]:
				b(o+Vector3(x,3.0,1.70),Vector3(.23,5.2,.16),Color("c3a16d"))
		1: # Chicago: dark stacked skyscraper with twin aerials.
			tower(o,5.2,4.0,6.5,DARK.lightened(.10),glass,1)
			tower(o+Vector3(-.48,6.5,0),3.9,3.4,3.1,DARK.lightened(.10),glass,1)
			tower(o+Vector3(-.48,9.6,0),2.4,2.4,1.55,DARK,glass,1)
			for x in [-1.02,.10]:
				tube(o+Vector3(x,12.20,0),Vector3(.13,2.0,.13),Color("d7dad5"))
		2: # New York: stepped limestone skyscraper and illuminated crown.
			historic(o,5.8,3.8,3.2,col,glass)
			tower(o+Vector3(0,3.2,0),3.65,2.75,6.2,col,glass,2)
			tower(o+Vector3(0,9.4,0),2.3,1.7,1.42,col,glass,2)
			tube(o+Vector3(0,11.10,0),Vector3(.72,.62,.72),col.lightened(.18))
			cone(o+Vector3(0,11.90,0),Vector3(.34,1.15,.34),Color("e2dfd1"))
			tube(o+Vector3(0,12.71,0),Vector3(.10,.65,.10),Color("e2dfd1"))
		3:
			historic(o,6.0,3.6,3.15,col,glass)
			tower(o+Vector3(0,3.15,0),2.85,2.5,4.45,col,glass,2)
			tower(o+Vector3(0,7.6,0),2.15,2.15,1.37,col.lightened(.12),glass,2)
			clock_face(o+Vector3(0,8.18,1.11),.44,col.lightened(.26))
			cone(o+Vector3(0,9.7,0),Vector3(1.65,1.55,1.65),col.darkened(.12))
		4:
			bridge(o,Color("d5b34e"),false)
		5:
			historic(o,6.3,4.1,2.5,col,glass)
			tower(o+Vector3(0,2.5,0),2.7,2.4,4.3,col,glass,2)
			for x in [-1.27,1.27]: b(o+Vector3(x,5.0,1.25),Vector3(.22,4.4,.22),col.lightened(.12))
			b(o+Vector3(0,7.05,0),Vector3(2.40,.48,2.15),col.lightened(.20))
			clock_face(o+Vector3(0,6.46,1.245),.43,col.lightened(.28))
			cone(o+Vector3(0,7.87,0),Vector3(1.56,1.24,1.56),col.darkened(.17))
			b(o+Vector3(0,8.63,0),Vector3(.35,.35,.35),col)
			ball(o+Vector3(0,9.07,0),Vector3(.28,.89,.29),Color("646e68"))
		6:
			historic(o,7.9,3.4,3.25,col,glass)
			for x in [-3.03,3.03]:
				cone(o+Vector3(x,3.83,0),Vector3(2.05,1.12,3.2),side.darkened(.3))
			tower(o+Vector3(0,3.25,0),2.15,1.95,2.36,col,glass,2)
			clock_face(o+Vector3(0,5.15,1.02),.43,Color("e9ddc5"))
			cone(o+Vector3(0,6.35,0),Vector3(1.78,1.52,1.65),Color("52655e"))
		7:
			dome(o,col,glass)
		8:
			tower(o,4.35,3.65,7.4,col,glass,1)
			tower(o+Vector3(0,7.4,0),3.1,2.7,2.25,col.lightened(.12),glass,1)
			cone(o+Vector3(0,10.85,0),Vector3(2.8,2.6,2.5),Color("c9ae76"))
			tube(o+Vector3(0,12.35,0),Vector3(.11,.64,.11),Color("d5cb9f"))
		9:
			tower(o,7.1,3.6,3.65,col,glass)
			for x in [-2.3,0,2.3]:
				var c:=Color("9ac7c3") if x==0 else Color("efab9e")
				b(o+Vector3(x,3.75,1.8),Vector3(1.95,.68,.25),c)
				b(o+Vector3(x,2.1,1.88),Vector3(1.8,.12,.19),c)
				b(o+Vector3(x,1.18,1.9),Vector3(1.8,.12,.21),c)
			b(o+Vector3(0,4.33,0),Vector3(2.45,.71,2.75),col.lightened(.15))
			glow(o+Vector3(0,3.59,1.98),Vector3(2.55,.12,.04),Color("7cd4e2"))
			b(o+Vector3(0,.96,2.03),Vector3(3.1,.25,1.0),Color("ce8f8f"))
		10:
			arch(o,col.lightened(.08))
		11:
			historic(o,4.7,3.5,5.5,col,glass)
			tower(o+Vector3(0,5.5,0),2.75,2.65,2.4,col,glass,2)
			b(o+Vector3(0,8.15,0),Vector3(2.05,.45,1.92),Color("cbaa6d"))
			for x in [-.84,0,.84]:
				cone(o+Vector3(x,8.66,0),Vector3(.65,.75,.78),Color("cbaa6d"))
			tube(o+Vector3(0,9.24,0),Vector3(.11,.68,.11),Color("d6c390"))
		12:
			historic(o,7.0,3.7,2.75,col,glass)
			tower(o+Vector3(0,2.75,0),2.5,2.4,1.95,col,glass,2)
			clock_face(o+Vector3(0,3.88,1.25),.5,Color("e1dacb"))
			cone(o+Vector3(0,5.15,0),Vector3(2.24,.95,2.24),Color("627568"))
		13:
			historic(o,6.8,3.8,2.8,col,glass)
			for x in [-2.28,0,2.28]:
				var h:=3.15 if x==0 else 2.25
				tower(o+Vector3(x,2.8,0),1.43,1.43,h,col.lightened(.09),glass,2)
				cone(o+Vector3(x,2.8+h+.75,0),Vector3(1.30,1.5,1.3),col.lightened(.16))
				ball(o+Vector3(x,2.8+h+1.62,0),Vector3(.18,.23,.18),Color("c9b17a"))
		14:
			tower(o+Vector3(-1.5,0,0),3.2,3.0,4.5,col,glass,1)
			tower(o+Vector3(1.54,0,0),2.5,2.6,6.1,side.lightened(.17),glass,1)
			tube(o+Vector3(1.54,6.44,0),Vector3(1.9,.63,1.9),col)
			b(o+Vector3(-1.5,4.68,0),Vector3(2.75,.34,2.75),col.lightened(.20))
		15:
			bridge(o,col,true)
		16:
			needle(o,col,glass)
		17:
			tower(o,4.7,3.7,6.2,col,glass,1)
			tower(o+Vector3(0,6.2,0),3.4,3.0,2.5,col.lightened(.12),glass,1)
			for x in [-1.28,0,1.28]:
				b(o+Vector3(x,9.13,0),Vector3(.49,.86,2.60),Color("d5dcdb"))
			b(o+Vector3(0,9.72,0),Vector3(.92,.29,1.1),Color("d5dcdb"))

		18:
			bridge(o,Color("5c7e6d"),false)
		19:
			dome(o,col,glass)
		20:
			tower(o,6.1,3.6,4.8,col,glass,1)
			tower(o+Vector3(0,4.8,0),2.8,2.1,4.2,side,glass,1)
			for y in [2.1,3.8,5.2,8.8]:
				glow(o+Vector3(0,y,1.84 if y<5 else 1.09),Vector3(5.9 if y<5 else 2.6,.14,.09),Color("ea76ae") if y<5 else Color("7ce0eb"))
		21:
			historic(o,7.5,4.2,2.5,col,glass)
			tube(o+Vector3(0,3.1,0),Vector3(3.6,1.2,3.6),col.lightened(.12))
			ball(o+Vector3(0,3.65,0),Vector3(3.3,1.7,3.3),Color("dee0da"))
			beam(o+Vector3(0,4.2,0),o+Vector3(1.0,5.5,-.7),.18,side,true)
		22:
			for k in range(4):
				var w:=7.2-float(k)*1.48
				historic(o+Vector3(0,k*1.7,0),w,3.8-float(k)*.65,1.7,col.lightened(k*.035),glass)
				for x in [-.32,.32]: b(o+Vector3(x*w,1.4+k*1.7,2.05-k*.32),Vector3(.18,.18,.45),side)
		23:
			historic(o,5.2,3.5,2.7,col,glass)
			tube(o+Vector3(0,5.2,0),Vector3(.75,5.2,.75),col)
			ball(o+Vector3(0,8.2,0),Vector3(3.25,3.25,3.25),glass)
			for k in range(12):
				var a:=float(k)*TAU/12
				glow(o+Vector3(cos(a)*1.64,8.2,sin(a)*1.64),Vector3(.18,.18,.18),Color("e9e1bd"))
		24:
			tower(o,7.6,4.1,2.9,col,glass,1)
			for x in [-2.2,2.2]:
				tube(o+Vector3(x,3.5,0),Vector3(1.3,1.4,1.3),side)
				ball(o+Vector3(x,4.15,0),Vector3(2.3,1.15,2.3),glass)
			tube(o+Vector3(0,5.4,0),Vector3(.52,4.9,.52),col)
			cone(o+Vector3(0,8.15,0),Vector3(.52,1.0,.52),col)
		25:
			historic(o,7.7,3.9,4.0,col,glass)
			for y in [1.5,3.0]:
				b(o+Vector3(0,y,2.0),Vector3(7.8,.14,.8),side)
				for k in range(18): b(o+Vector3(-3.7+k*.43,y+.37,2.36),Vector3(.055,.74,.06),DARK)
				b(o+Vector3(0,y+.75,2.36),Vector3(7.8,.075,.08),DARK)
		26:
			historic(o,7.5,3.6,3.8,col,glass)
			b(o+Vector3(0,2.85,2.12),Vector3(5.8,.48,.80),side)
			for x in [-2.2,-1.1,0,1.1,2.2]: glow(o+Vector3(x,2.9,2.54),Vector3(.75,.09,.07),Color("e8ad6c"))
			tower(o+Vector3(0,3.8,0),2.4,2.0,2.0,col,glass)
		27:
			for i in range(4):
				tower(o+Vector3(0,i*1.12,0),8.0-i*1.25,4.1-i*.46,1.12,col.lightened(i*.05),glass,1)
				b(o+Vector3(0,(i+1)*1.12,2.12-i*.23),Vector3(8.1-i*1.25,.13,.26),side)
		28:
			tower(o,4.45,3.5,7.8,col,glass,1)
			tower(o+Vector3(0,7.8,0),3.0,2.6,1.75,side,glass,2)
			for x in [-1.25,0,1.25]:
				cone(o+Vector3(x,10.05,0),Vector3(.75,1.0,.75),col.lightened(.20))
		29:
			for k in range(5):
				var x:float=-3.1+k*1.55
				tube(o+Vector3(x,2.6,0),Vector3(1.48,5.2,1.48),col.lightened(k*.025))
				cone(o+Vector3(x,5.46,0),Vector3(1.49,.56,1.49),side)
			b(o+Vector3(0,5.9,0),Vector3(7.7,.60,.85),side)
			for x in [-2.6,2.6]: b(o+Vector3(x,3.7,.78),Vector3(.57,2.4,.12),glass)

func foliage(o:Vector3,style:String,leaf:Color) -> void:
	var bark:=Color("755947")
	match style:
		"cactus":
			tube(o+Vector3(0,1.15,0),Vector3(.42,2.3,.42),leaf)
			for side in [-1,1]:
				var h:=.72 if side<0 else 1.02
				beam(o+Vector3(0,h,0),o+Vector3(side*.55,h,0),.22,leaf,true)
				tube(o+Vector3(side*.55,h+.40,0),Vector3(.31,.8,.31),leaf)
		"palm":
			tube(o+Vector3(0,1.52,0),Vector3(.23,3.0,.23),bark)
			for i in range(8):
				var a:=float(i)*TAU/8
				var direction:=Vector3(cos(a),0,sin(a))
				var frame:=Basis(Vector3.UP,-a)
				add("round",o+Vector3(0,3.0,0)+direction*.64,Vector3(1.6,.22,.37),leaf if i%2==0 else leaf.lightened(.12),frame)
			ball(o+Vector3(0,3.12,0),Vector3(.52,.36,.52),leaf.darkened(.12))
		"pine","cypress":
			tube(o+Vector3(0,.85,0),Vector3(.22,1.7,.22),bark)
			if style=="pine":
				for i in range(3): cone(o+Vector3(0,1.5+i*.68,0),Vector3(1.9-i*.43,1.45,1.9-i*.43),leaf.lightened(i*.045))
			else:
				ball(o+Vector3(0,2.27,0),Vector3(1.0,3.0,1.0),leaf)
		_:
			tube(o+Vector3(0,.92,0),Vector3(.20,1.84,.20),bark)
			ball(o+Vector3(0,2.23,0),Vector3(1.75,1.7,1.60),leaf)
			ball(o+Vector3(.35,2.48,.05),Vector3(1.08,1.23,1.06),leaf.lightened(.11))

func street_car(o:Vector3,col:Color,reverse:bool) -> void:
	var offset:float=-.25 if reverse else .25
	b(o+Vector3(0,.34,0),Vector3(1.7,.36,.75),col)
	b(o+Vector3(offset,.57,0),Vector3(.82,.27,.68),col.darkened(.06))
	b(o+Vector3(offset,.59,.346),Vector3(.62,.17,.036),Color("76949d"))
	for x in [-.56,.56]:
		for z in [-.37,.37]:
			add("tube",o+Vector3(x,.16,z),Vector3(.33,.14,.33),DARK,Basis(Vector3.RIGHT,PI/2))
	for z in [-.23,.23]:
		b(o+Vector3(.86,.34,z),Vector3(.045,.12,.12),WARM)
		b(o+Vector3(-.86,.34,z),Vector3(.045,.10,.12),Color("b54b43"))

func assemble(parent:Node3D,id:int) -> Node3D:
	var p:=profile(id)
	var root:=Node3D.new()
	root.name="Cityscape"
	root.set_meta("city_id",id)
	root.set_meta("district",p["district"])
	root.set_meta("landmark",p["landmark"])
	root.set_meta("plant",p["plant"])
	parent.add_child(root)
	var ground:=Node3D.new()
	ground.name="StreetLevel"
	root.add_child(ground)
	var skyline:=Node3D.new()
	skyline.name="Skyline"
	root.add_child(skyline)
	var hero:=Node3D.new()
	hero.name="Landmark"
	skyline.add_child(hero)
	var district:=Node3D.new()
	district.name="DistrictBuildings"
	skyline.add_child(district)
	var grass:=palette(p,"ground")
	var green:=palette(p,"leaf")
	var col:=palette(p,"stone")
	var side:=palette(p,"side")
	var glass:=palette(p,"glass")
	nodes=0
	# Scenic roads and frontage stay entirely outside player bounds, at the
	# same elevation as the playable station; no new collision/save geometry.
	b(Vector3(0,-.24,-24.75),Vector3(56,.40,15.7),grass)
	b(Vector3(0,-.02,-18.9),Vector3(55,.09,3.25),ASPHALT)
	b(Vector3(0,.04,-16.97),Vector3(55,.14,.55),CONCRETE)
	b(Vector3(0,.04,-20.80),Vector3(55,.14,.58),CONCRETE)
	for x in range(-26,27,3): b(Vector3(x,.038,-18.90),Vector3(1.45,.018,.09),ROAD_LINE)
	for x in [-20.3,20.3]:
		for i in range(6): b(Vector3(x-.90+i*.36,.04,-18.9),Vector3(.19,.023,2.98),Color("d7d7ca"))
	for x in [-24.5,-16.8,-7.0,2.4,15.4,24.5]:
		b(Vector3(x,1.55,-17.13),Vector3(.105,2.9,.105),DARK)
		b(Vector3(x,3.03,-17.13),Vector3(.55,.13,.46),DARK)
		glow(Vector3(x,2.94,-17.13),Vector3(.36,.09,.31),WARM)
	# Rear boundary garden and corner bollards give the station grounds an edge.
	for x in range(-20,21,2):
		tube(Vector3(x,.39,-15.40),Vector3(.15,.68,.15),DARK)
		tube(Vector3(x,.66,-15.40),Vector3(.23,.13,.23),CONCRETE)
	for x in [-24.75]:
		for z in [-14.8,-8.0,-1.2,5.5]:
			b(Vector3(x,-.01,z),Vector3(5.5,.17,6.85),grass)
			foliage(Vector3(x,.085,z),String(p["plant"]),green)
	# Terrain changes across the rail network.
	if p["land"] in ["lake","coast","river"]:
		var water:=Color("527f90") if p["land"]!="river" else Color("527c7b")
		b(Vector3(11.0,.01,-26.2),Vector3(32,.07,10.6),water)
		for x in range(-2,28,3):
			b(Vector3(x,.067,-27.9+float(x%3)*.6),Vector3(1.15,.009,.055),water.lightened(.18))
		b(Vector3(11.0,.04,-21.48),Vector3(32,.16,.40),CONCRETE)
	if p["land"]=="park":
		b(Vector3(11.5,.05,-26.2),Vector3(27,.09,10.5),grass.lightened(.11))
		for x in [-.8,4.5,18.5,23.4]:
			foliage(Vector3(x,.10,-22.3),String(p["plant"]),green)
	var batches:=flush(ground)
	# A compact, unique recognizable silhouette stands on the east side.
	var o:=Vector3(2.2,.04,-23.65)
	root.set_meta("landmark_center",o+Vector3(0,3.5,0))
	var before_landmark:=nodes
	# Raised pads keep monuments and bridges above the scenic ground/water.
	if id not in [4,15,18]:
		b(o+Vector3(0,-.02,0),Vector3(12.3,.20,5.25),CONCRETE)
	else:
		for x in [-7.4,7.4]: b(o+Vector3(x,.02,0),Vector3(1.8,.28,3.2),CONCRETE)
	landmark(id,o+Vector3(0,.10,0),p)
	var landmark_parts:=nodes-before_landmark
	batches+=flush(hero)
	# Regional supporting skyline (windows, bays, roof cornices), behind street.
	var heights:=[3.5+float(id%4)*.9,4.6+float((id*3)%5)*.7,3.0+float((id+2)%5)*.65]
	for i in range(3):
		if i==2 and id in [4,10,15]: continue
		var x:float=[-21.0,-13.5,-5.6][i]
		var base:=Vector3(x,.12,-26.0+float(i%2)*.65)
		var h:float=heights[i]
		if id in [7,9,12,13,14,15]: h*=.75
		if id in [1,2,8,17]:
			tower(base,5.4,4.3,h,side.lightened(float(i)*.06),glass,1)
		else:
			historic(base,5.5,4.1,h,side.lightened(float(i)*.07),glass)
			if id in [0,3,5,6,11]: b(base+Vector3(0,h+.40,0),Vector3(3.5,.65,2.8),side.darkened(.08))
	if p["land"] in ["mountain","hills","desert"]:
		for i in range(7):
			var h:=3.8+float((id*5+i*7)%6)*.85
			if p["land"] in ["hills","desert"]: h*=.70
			mountain(Vector3(-22.0+i*7.5,.08,-29.4),9.0,h,6.1,grass.darkened(.11+float(i%3)*.08),p["land"]=="mountain")
	if id==9 or id==14:
		for x in [-1.7,3.8,17.6,22.9]:
			foliage(Vector3(x,.17,-22.0),"palm",green)
	elif p["land"] in ["lake","coast","river"]:
		for x in [-1.9,22.7]:
			foliage(Vector3(x,.15,-22.0),String(p["plant"]),green)
	batches+=flush(district)
	root.set_meta("batch_count",batches)
	root.set_meta("geometry_count",nodes)
	root.set_meta("landmark_instances",landmark_parts)
	# Plaque along the rear edge, outside the walkable area. Label identifies
	# the compressed district so the player's destination is evident.
	art.sign3d(ground,Vector3(12.8,1.51,-15.15),String(p["district"]),5.1,art.material(DARK),42)
	for x in [10.7,14.9]:
		art.box(ground,Vector3(x,.62,-15.29),Vector3(.13,1.26,.15),art.material(DARK))
	build_traffic(root,id,side,col)
	return root

func update_visibility(root:Node3D,position:Vector3,angle:float) -> void:
	# Northern camera views close to the rear of the station may otherwise
	# place the skyline in front of the agent. Only tall scenic objects hide.
	root.get_node("Skyline").visible=not (cos(angle)<-.24 and position.z<-5.0)

# Low-cost moving city traffic. Each car has one baked surface, and the
# decorative walkers are kept on sidewalks outside the simulation bounds.
func build_traffic(root:Node3D,id:int,side:Color,col:Color) -> void:
	var traffic:=Node3D.new()
	traffic.name="Traffic"
	root.add_child(traffic)
	var colors:=[side.darkened(.1),col.darkened(.12),Color("557680"),Color("97624d")]
	for i in range(4):
		var car:=Node3D.new()
		car.name="StreetCar"+str(i)
		traffic.add_child(car)
		var reverse:=i>=2
		car.position=Vector3(-18.0+float(i%2)*25.0+float(id%4),.05,-19.74 if reverse else -18.01)
		car.rotation.y=PI if reverse else 0.0
		car.set_meta("speed",(-1.0 if reverse else 1.0)*(2.8+float(i%2)*.4))
		var paint:Material=art.material(colors[(i+id)%colors.size()],.55)
		var glass:Material=art.material(Color("688c9d"),.35,.1)
		var tire:Material=art.material(Color("252c32"),.8)
		var rim:Material=art.material(Color("8d9698"),.5,.25)
		var lamp:Material=art.material(Color("e9d4a3"),.5)
		var tail:Material=art.material(Color("bd4944"),.5)
		art.box(car,Vector3(0,.33,0),Vector3(1.82,.36,.80),paint)
		art.box(car,Vector3(-.10,.59,0),Vector3(.93,.31,.74),paint)
		art.box(car,Vector3(-.10,.60,.38),Vector3(.75,.20,.025),glass)
		art.box(car,Vector3(-.10,.60,-.38),Vector3(.75,.20,.025),glass)
		art.box(car,Vector3(.38,.58,0),Vector3(.035,.21,.64),glass)
		art.box(car,Vector3(-.59,.58,0),Vector3(.035,.21,.64),glass)
		for x in [-.60,.59]:
			for z in [-.39,.39]:
				var wheel:MeshInstance3D=art.cyl(car,Vector3(x,.17,z),.165,.165,.14,tire,12)
				wheel.rotation.x=PI*.5
				var hub:MeshInstance3D=art.cyl(car,Vector3(x,.17,z+signf(z)*.07),.077,.077,.03,rim,12)
				hub.rotation.x=PI*.5
		for z in [-.24,.24]:
			art.box(car,Vector3(.92,.35,z),Vector3(.035,.115,.13),lamp)
			art.box(car,Vector3(-.92,.35,z),Vector3(.035,.10,.13),tail)
		var baked:Array[MeshInstance3D]=[]
		art.bake_segment(car,baked)
		for part in baked: part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var walkers:=Node3D.new()
	walkers.name="SidewalkWalkers"
	root.add_child(walkers)
	for i in range(2):
		var person:Node3D=art.person(walkers,Vector3(-21.0+float(i)*38.0,.08,-16.95),false,false,id*37+i+3)
		person.scale=Vector3.ONE*.78
		for part in person.find_children("*","MeshInstance3D",true,false): part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		person.set_meta("sidewalk_speed",.68 if i==0 else -.62)
		person.rotation.y=-PI*.5 if i==0 else PI*.5

func animate_traffic(root:Node3D,delta:float) -> void:
	var traffic:Node3D=root.get_node_or_null("Traffic")
	if traffic==null: return
	for car in traffic.get_children():
		car.position.x+=float(car.get_meta("speed"))*minf(delta,.25)
		if car.position.x>26.5: car.position.x=-26.5
		elif car.position.x< -26.5: car.position.x=26.5
	var walkers:Node3D=root.get_node("SidewalkWalkers")
	for person in walkers.get_children():
		person.position.x+=float(person.get_meta("sidewalk_speed"))*minf(delta,.25)
		if person.position.x>26.0: person.position.x=-26.0
		elif person.position.x< -26.0: person.position.x=26.0
		person.set_meta("pedestrian_clock",float(person.get_meta("pedestrian_clock",0.0))+delta)
		art.animate_person(person,float(person.get_meta("pedestrian_clock")),true,delta,absf(float(person.get_meta("sidewalk_speed"))))
