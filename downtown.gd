extends RefCounted
# Original, walkable downtown plaza with public park, hotel and cafe.
const Layout=preload("res://station_layout.gd")
const Net=preload("res://network.gd")
const Cityscape=preload("res://cityscape.gd")
const NAMES=["CITY HOTEL","PLATFORM CAFE"]
const DESKS=[Vector3(45.75,0,-9.55),Vector3(57,0,-7.25)]
var game:Node
var a
var root:Node3D
var buildings:Array[Node3D]=[]
var water:MeshInstance3D
var staff:Array[Node3D]=[]
func _init(owner:Node):
	game=owner
	a=owner.art
func b(parent:Node3D,p:Vector3,s:Vector3,c:Color,glow:bool=false)->MeshInstance3D:
	var n:MeshInstance3D=a.box(parent,p,s,a.material(c,.78,0,null,glow))
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n
func label(parent:Node3D,p:Vector3,value:String,points:int=36,billboard:bool=false)->Label3D:
	var l:=Label3D.new()
	parent.add_child(l)
	l.position=p
	l.text=value
	l.font_size=points
	l.pixel_size=.008
	l.outline_size=5
	if billboard: l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	return l
func bake(parent:Node3D):
	var surfaces:Array[MeshInstance3D]=[]
	a.bake_segment(parent,surfaces)
	for m in surfaces: m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func tree(parent:Node3D,p:Vector3):
	b(parent,p+Vector3(0,.85,0),Vector3(.25,1.7,.25),Color("64503a"))
	for i in range(3):
		var leaf:MeshInstance3D=a.ellipsoid(parent,p+Vector3((i-1)*.45,1.8+float(i%2)*.5,0),Vector3(1.1,1.15,1.1),a.material(Color("426b48").lightened(i*.06)))
		leaf.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func build():
	if is_instance_valid(root):
		root.get_parent().remove_child(root)
		root.queue_free()
	buildings.clear()
	staff.clear()
	root=Node3D.new()
	root.name="Downtown"
	game.add_child(root)
	var ground:=Node3D.new()
	root.add_child(ground)
	var profile:Dictionary=Cityscape.profile(game.city)
	var stone:=Color(profile["stone"])
	var side:=Color(profile["side"])
	var accent:=Color(Net.CITIES[game.city]["accent"])
	b(ground,Vector3(51,-.135,-3),Vector3(24,.26,21),Color("b3afa3"))
	b(ground,Vector3(38.25,-.10,4.5),Vector3(1.5,.20,3),Color("b3afa3"))
	b(ground,Vector3(51,.015,-1.9),Vector3(24,.035,3.5),Color("777d80"))
	for x in range(40,63,2):
		b(ground,Vector3(float(x),.039,-1.9),Vector3(1.1,.018,.07),Color("d4bc77"))
	b(ground,Vector3(51,.010,4),Vector3(21,.027,6.4),Color("76906b"))
	b(ground,Vector3(51,.030,4.5),Vector3(24,.035,2.0),Color("c7bdac"))
	b(ground,Vector3(53,.033,3),Vector3(4.0,.040,4.4),Color("c9c5b7"))
	b(ground,Vector3(53,.35,3),Vector3(2.7,.65,2.7),stone)
	b(ground,Vector3(53,.704,3),Vector3(2.43,.08,2.43),Color("71b8c1"))
	b(ground,Vector3(53,.98,3),Vector3(.45,1.12,.45),stone)
	for i in [4,5]:
		var r:Rect2=Layout.FURNITURE[i]
		var mid:=r.get_center()
		b(ground,Vector3(mid.x,.20,mid.y),Vector3(r.size.x,.4,r.size.y),stone)
		tree(ground,Vector3(mid.x,.4,mid.y))
	for x in [40.0,47.0,58.5,62.0]:
		b(ground,Vector3(x,1.5,7.28),Vector3(.13,3,.13),Color("34434b"))
		b(ground,Vector3(x,3.07,7.28),Vector3(.45,.18,.45),Color("34434b"))
	for z in [-13.55,7.55]:
		for y in [.3,.8]: b(ground,Vector3(51,y,z),Vector3(24,.06,.06),Color("34434b"))
	for y in [.3,.8]: b(ground,Vector3(63.04,y,-3),Vector3(.06,.06,21),Color("34434b"))
	for span in [Vector2(-13.5,3),Vector2(6,7.5)]:
		for y in [.3,.8]: b(ground,Vector3(38.96,y,(span.x+span.y)*.5),Vector3(.06,.06,span.y-span.x),Color("34434b"))
	b(ground,Vector3(38.25,2.8,4.5),Vector3(.23,.55,3.2),Color("34434b"))
	var gate:=label(ground,Vector3(38.09,2.8,4.5),"DOWNTOWN",39)
	gate.rotation.y=-PI*.5
	var reverse:=label(ground,Vector3(38.41,2.8,4.5),"STATION",39)
	reverse.rotation.y=PI*.5
	label(ground,Vector3(53,3.05,3),Net.CITIES[game.city]["name"]+" CIVIC PARK",27,true)
	bake(ground)
	for x in [40.0,47.0,58.5,62.0]:
		b(root,Vector3(x,2.95,7.28),Vector3(.33,.13,.33),Color("ffe1b0"),true)
	var ripple:=TorusMesh.new()
	ripple.inner_radius=.49
	ripple.outer_radius=.54
	ripple.rings=24
	ripple.ring_segments=12
	water=a.piece(root,Vector3(53,.77,3),ripple,a.material(Color("c7e9e9"),.35,0,null,true))
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A compact original sculpture differs by city, atop the existing
	# fountain pedestal. No changes to walkable geometry or population.
	var art_group:=Node3D.new()
	art_group.name="CivicSculpture"
	root.add_child(art_group)
	var bronze= a.material(side.lightened(.16),.42,.36)
	match game.city%6:
		0:
			for i in range(3):
				var beam:MeshInstance3D=b(art_group,Vector3(53+(i-1)*.20,1.76+i*.18,3),Vector3(.15,.65+i*.15,.22),accent)
				beam.rotation.z=(i-1)*.28
		1:
			var arch:=TorusMesh.new()
			arch.inner_radius=.28
			arch.outer_radius=.43
			var arch_node:MeshInstance3D=a.piece(art_group,Vector3(53,1.96,3),arch,bronze)
			arch_node.rotation.x=PI*.5
			arch_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		2:
			a.cyl(art_group,Vector3(53,1.88,3),.08,.25,.67,bronze,8)
			a.ellipsoid(art_group,Vector3(53,2.27,3),Vector3(.32,.32,.32),a.material(accent))
		3:
			for i in range(3):
				var slab:MeshInstance3D=b(art_group,Vector3(53,1.66+i*.22,3),Vector3(.57-i*.10,.17,.50-i*.08),accent.lightened(i*.15))
				slab.rotation.y=i*.55
		4:
			for i in [-1,1]:
				var pillar:MeshInstance3D=b(art_group,Vector3(53+i*.17,1.91,3),Vector3(.16,.78,.20),stone)
				pillar.rotation.z=i*.42
		5:
			a.cyl(art_group,Vector3(53,1.64,3),.23,.20,.28,bronze,8)
			var orb:MeshInstance3D=a.ellipsoid(art_group,Vector3(53,2.04,3),Vector3(.68,.62,.68),a.material(accent,.36,.15))
			orb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bake(art_group)
	for i in range(2): build_building(i,stone,side,accent)
	# Staff are scenery only; actual passenger simulation is unchanged.
	for i in range(2):
		var p:Vector2=Layout.DESKS[i]
		var clerk:Node3D=a.person(root,Vector3(p.x,0,p.y-1.10),false,false,40+i,4)
		clerk.rotation.y=PI
		label(clerk,Vector3(0,1.98,0),"STAFF",23,true)
		staff.append(clerk)
func build_building(i:int,stone:Color,side:Color,accent:Color):
	var r:Rect2=Layout.BUILDINGS[i]
	var center:=r.get_center()
	var shop:=Node3D.new()
	shop.name="Hotel" if i==0 else "Cafe"
	root.add_child(shop)
	buildings.append(shop)
	var base:=Node3D.new()
	base.name="Interior"
	shop.add_child(base)
	var upper:=Node3D.new()
	upper.name="RoofAndHighWalls"
	shop.add_child(upper)
	var wall:=stone.lightened(.12) if i==0 else side.lightened(.21)
	var trim:=Color("d5cbb9")
	var dark:=Color("39424c")
	b(base,Vector3(center.x,.005,center.y),Vector3(r.size.x,.05,r.size.y),Color("b6a58b"))
	for x in range(ceili(r.position.x+.4),floori(r.end.x-.2)):
		for z in range(ceili(r.position.y+.4),floori(r.end.y-.2)):
			b(base,Vector3(x,.037,z),Vector3(.97,.018,.97),Color("c5b7a0") if (x+z)%2==0 else Color("ab9c86"))
	b(base,Vector3(center.x,.25,r.position.y),Vector3(r.size.x,.5,.24),wall)
	b(upper,Vector3(center.x,1.95,r.position.y),Vector3(r.size.x,2.9,.24),wall)
	for x in [r.position.x,r.end.x]:
		b(base,Vector3(x,.25,center.y),Vector3(.24,.5,r.size.y),wall)
		b(upper,Vector3(x,1.95,center.y),Vector3(.24,2.9,r.size.y),wall)
	for span in [Vector2(r.position.x,center.x-1.2),Vector2(center.x+1.2,r.end.x)]:
		var xx:float=(span.x+span.y)*.5
		var w:float=span.y-span.x
		b(base,Vector3(xx,.25,r.end.y),Vector3(w,.5,.24),wall)
		b(upper,Vector3(xx,1.94,r.end.y),Vector3(w,2.88,.24),wall)
		b(upper,Vector3(xx,1.65,r.end.y+.14),Vector3(w-.35,1.65,.075),Color("567786"))
		for x in [span.x+.2,xx,span.y-.2]:
			b(upper,Vector3(x,1.65,r.end.y+.2),Vector3(.07,1.85,.075),trim)
	b(upper,Vector3(center.x,3.11,r.end.y+.08),Vector3(r.size.x,.51,.38),accent.darkened(.25))
	label(upper,Vector3(center.x,3.11,r.end.y+.30),Net.CITIES[game.city]["name"]+" HOTEL" if i==0 else NAMES[i],31 if i==0 else 41)
	b(upper,Vector3(center.x,3.55,center.y),Vector3(r.size.x+.4,.24,r.size.y+.4),dark)
	b(upper,Vector3(center.x,3.71,center.y),Vector3(r.size.x,.1,r.size.y),wall.darkened(.12))
	for j in ([0] if i==0 else [1,2]):
		var f:Rect2=Layout.FURNITURE[j]
		var mid:=f.get_center()
		b(base,Vector3(mid.x,.45,mid.y),Vector3(f.size.x,.9,f.size.y),dark)
		b(base,Vector3(mid.x,.94,mid.y),Vector3(f.size.x+.05,.09,f.size.y+.05),trim)
		if i==0:
			b(base,Vector3(mid.x,.99,mid.y),Vector3(.55,.16,.47),Color("323d44"))
		else:
			for offset in [-.39,.39]:
				b(base,Vector3(mid.x+offset,1.04,mid.y),Vector3(.29,.1,.29),Color("ebe4d1"))
	bake(base)
	bake(upper)
	label(base,DESKS[i]+Vector3(0,1.0,0),"[G] SAVE" if i==0 else "[G] LOCAL REPORT",25,true)
func area(p:Vector3)->String:
	var i:int=game.layout.downtown_building_at(p)
	if i>=0: return NAMES[i]+"  •  CUTAWAY VIEW"
	return "DOWNTOWN / CIVIC PARK" if game.layout.in_downtown(p) else ""
func interact()->bool:
	for i in range(DESKS.size()):
		if game.agent.position.distance_to(DESKS[i])>1.55 or not game.layout.line_clear(game.agent.position,DESKS[i]): continue
		if i==0:
			if game.save_campaign(true): game.status="Hotel desk: campaign saved."
		else:
			game.status="Cafe bulletin: %d infected in %s. No free crystals." % [game.local_infected(),game.cities[game.city]]
		game.audio.play("collect")
		return true
	return false
func update_visibility(p:Vector3,angle:float):
	for i in range(buildings.size()):
		buildings[i].get_node("RoofAndHighWalls").visible=not game.layout.downtown_cutaway(p,angle,i)
func animate(time:float,delta:float):
	if is_instance_valid(water): water.scale=Vector3.ONE*(.7+.95*fposmod(time*.45,1.0))
	for i in range(staff.size()):
		var clerk:Node3D=staff[i]
		if is_instance_valid(clerk): a.animate_person(clerk,time+i*2,false,delta,0.0,"clerk")
