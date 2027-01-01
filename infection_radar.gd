extends Control
const Layout=preload("res://station_layout.gd")
# Lightweight screen-space scanner. Points are camera-relative, matching the
# arrow keys and the on-screen ground plane; no world-geometry imports.
var game:Node
var enabled:=true
var timer:=0.0
const MISSION:=Color("#f4bd64")
const EQUIP:=Color("#75e5b3")
const CENTER:=Vector2(166,180)
const RADIUS:=132.0
const PURPLE:=Color("#eb78ff")
const HEALTHY:=Color("#79b297")
const CRYSTAL:=Color("#68ddf1")
const BAIT:=Color("#f4c769")
const WHITE:=Color("#eff6fd")
const MUTED:=Color("#9eb5c4")
const GRID:=Color("#314b58")

func _ready():
	mouse_filter=Control.MOUSE_FILTER_STOP
	hide()

func _process(delta:float):
	if not is_instance_valid(game): return
	var active:bool=game.session_active and not game.traveling and not game.menu.visible and not game.route_map.visible and not game.ops_ui.is_open() and enabled
	if visible!=active:
		visible=active
		if active: queue_redraw()
	if not active: return
	timer+=delta
	if timer>=.10:
		timer=0.0
		queue_redraw()

func set_enabled(value:bool):
	enabled=value
	if not value: hide()
	else: queue_redraw()

func radar_offset(world:Vector3) -> Vector2:
	var local:Vector3=(world-game.agent.position).rotated(Vector3.UP,-game.angle)
	return Vector2(local.x,local.z)*RADIUS/game.ops.radar_range()

func in_range(world:Vector3) -> bool:
	return radar_offset(world).length()<=RADIUS

func plot(world:Vector3,col:Color,r:float=4.0,outline:bool=false) -> void:
	var d:=radar_offset(world)
	if d.length()>RADIUS-r: return
	draw_circle(CENTER+d,r,col,not outline,2.0 if outline else -1.0,true)

func draw_wall(a:Vector3,b:Vector3) -> void:
	var p:=radar_offset(a)
	var q:=radar_offset(b)
	var d:=q-p
	# Clip each projected segment to the circular display.
	var aa:=d.length_squared()
	if aa<.001: return
	var bb:=2.0*p.dot(d)
	var cc:=p.length_squared()-pow(RADIUS-3.0,2)
	var discriminant:=bb*bb-4.0*aa*cc
	if discriminant<0.0: return
	var r1:=(-bb-sqrt(discriminant))/(2.0*aa)
	var r2:=(-bb+sqrt(discriminant))/(2.0*aa)
	var first:=maxf(0.0,r1)
	var last:=minf(1.0,r2)
	if first>last: return
	draw_line(CENTER+p+d*first,CENTER+p+d*last,Color("#415a69"),2.0,true)

func legend(pos:Vector2,col:Color,value:String) -> void:
	draw_circle(pos+Vector2(4,-5),4,col,true,-1.0,true)
	draw_string(ThemeDB.fallback_font,pos+Vector2(16,0),value,HORIZONTAL_ALIGNMENT_LEFT,-1,17,MUTED)

func _draw():
	if not is_instance_valid(game) or not is_instance_valid(game.agent): return
	var skin:=StyleBoxFlat.new()
	skin.bg_color=Color("#101b29ec")
	skin.border_color=Color("#56657c")
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(9)
	draw_style_box(skin,Rect2(Vector2.ZERO,Vector2(332,390)))
	var font:=ThemeDB.fallback_font
	draw_string(font,Vector2(18,29),"INFECTION RADAR",HORIZONTAL_ALIGNMENT_LEFT,-1,22,WHITE)
	draw_string(font,Vector2(250,28),"%.0f m" % game.ops.radar_range(),HORIZONTAL_ALIGNMENT_LEFT,-1,17,CRYSTAL)
	draw_circle(CENTER,RADIUS,Color("#091920"))
	for ratio in [.33,.66,1.0]:
		draw_arc(CENTER,RADIUS*ratio,0,TAU,64,GRID,1.4,true)
	for a in [0.0,PI*.5,PI,PI*1.5]:
		draw_line(CENTER,CENTER+Vector2(cos(a),sin(a))*RADIUS,GRID,1.0,true)
	# Station outline and open doorway; the selected landing point stays
	# aligned even when the user rotates the isometric camera.
	draw_wall(Vector3(-13.55,0,-12.8),Vector3(3.95,0,-12.8))
	draw_wall(Vector3(-13.55,0,-12.8),Vector3(-13.55,0,-4.4))
	draw_wall(Vector3(3.95,0,-12.8),Vector3(3.95,0,-4.4))
	draw_wall(Vector3(-13.55,0,-4.4),Vector3(-7.0,0,-4.4))
	draw_wall(Vector3(-2.6,0,-4.4),Vector3(3.95,0,-4.4))
	draw_wall(Vector3(-20.5,0,8.5),Vector3(20.5,0,8.5))
	# East gate and commercial-block floor plan; openings match pathfinding.
	for span in [Vector2(-13.5,2.0),Vector2(6.0,7.5)]:
		draw_wall(Vector3(22,0,span.x),Vector3(22,0,span.y))
	for z in Layout.SHOP_Z:
		draw_wall(Vector3(29,0,z-3),Vector3(36,0,z-3))
		draw_wall(Vector3(29,0,z+3),Vector3(36,0,z+3))
		draw_wall(Vector3(36,0,z-3),Vector3(36,0,z+3))
		draw_wall(Vector3(29,0,z-3),Vector3(29,0,z-1.1))
		draw_wall(Vector3(29,0,z+1.1),Vector3(29,0,z+3))
	for r:Rect2 in Layout.BUILDINGS:
		draw_wall(Vector3(r.position.x,0,r.position.y),Vector3(r.end.x,0,r.position.y))
		for x in [r.position.x,r.end.x]: draw_wall(Vector3(x,0,r.position.y),Vector3(x,0,r.end.y))
		draw_wall(Vector3(r.position.x,0,r.end.y),Vector3(r.get_center().x-1.2,0,r.end.y))
		draw_wall(Vector3(r.get_center().x+1.2,0,r.end.y),Vector3(r.end.x,0,r.end.y))
	for n in game.district.pickups:
		var loc:=CENTER+radar_offset(n.position)
		if loc.distance_to(CENTER)<RADIUS-8:
			var col:=EQUIP if int(n.get_meta("supply_index"))==1 else CRYSTAL
			draw_line(loc+Vector2(-5,0),loc+Vector2(5,0),col,2,true)
			draw_line(loc+Vector2(0,-5),loc+Vector2(0,5),col,2,true)
	# Radar sweep, driven by campaign time (frozen when paused).
	var sweep:=float(game.elapsed)*.85
	draw_arc(CENTER,RADIUS-2,sweep-.38,sweep,20,Color("#3f6b6c"),3.0,true)
	for citizen in game.people:
		if citizen.get_meta("infected"):
			plot(citizen.position,PURPLE,5.4)
		else:
			plot(citizen.position,HEALTHY,3.2,not citizen.get_meta("immune"))
	for gem in game.gems:
		plot(gem.position,BAIT if gem.get_meta("planted") else CRYSTAL,4.8,gem.get_meta("planted"))
	for t in game.ops.targets:
		var offset:=radar_offset(t["node"].position)
		var loc:=CENTER+offset.limit_length(RADIUS-8)
		var color:=EQUIP if t["kind"]=="equipment" else MISSION
		var points:=PackedVector2Array([loc+Vector2(0,-6),loc+Vector2(6,0),loc+Vector2(0,6),loc+Vector2(-6,0),loc+Vector2(0,-6)])
		draw_polyline(points,color,2.0,true)
	if is_instance_valid(game.fuzzbomb) and not game.bomb_disabled and game.city==game.source_city():
		var offset:=radar_offset(game.fuzzbomb.position)
		if offset.length()<RADIUS-10: plot(game.fuzzbomb.position,PURPLE,9.0,true)
		else:
			var dir:=offset.normalized()
			var side:=Vector2(-dir.y,dir.x)
			var tip:=CENTER+dir*(RADIUS-3)
			draw_colored_polygon(PackedVector2Array([tip,tip-dir*12+side*7,tip-dir*12-side*7]),PURPLE)
	if not game.click_path.is_empty():
		var target:=radar_offset(game.click_target)
		var loc:=CENTER+target.limit_length(RADIUS-9)
		var col:=BAIT if game.click_plant else CRYSTAL
		draw_line(CENTER,loc,Color(col,.45),1.3,true)
		draw_circle(loc,6.5,col,false,2.0,true)
	# Agent heading from models' forward (-Z), rotated into screen axes.
	var direction:Vector3=Vector3.FORWARD.rotated(Vector3.UP,game.agent.rotation.y-game.angle)
	var heading:=Vector2(direction.x,direction.z).normalized()
	var lateral:=Vector2(-heading.y,heading.x)
	draw_colored_polygon(PackedVector2Array([CENTER+heading*10,CENTER-heading*5+lateral*5,CENTER-heading*5-lateral*5]),WHITE)
	draw_circle(CENTER,2,WHITE,true,-1,true)
	legend(Vector2(18,334),PURPLE,"Infected")
	legend(Vector2(177,334),HEALTHY,"Healthy")
	legend(Vector2(18,358),CRYSTAL,"Crystals")
	legend(Vector2(177,358),BAIT,"Planted bait")
	for item in [[Vector2(22,375),MISSION,"Objective"],[Vector2(181,375),EQUIP,"Cache"]]:
		var pos:Vector2=item[0]
		draw_polyline(PackedVector2Array([pos+Vector2(0,-4),pos+Vector2(4,0),pos+Vector2(0,4),pos+Vector2(-4,0),pos+Vector2(0,-4)]),item[1],1.8,true)
		draw_string(font,pos+Vector2(12,6),item[2],HORIZONTAL_ALIGNMENT_LEFT,-1,16,MUTED)
	draw_string(font,Vector2(269,381),"H Hide",HORIZONTAL_ALIGNMENT_LEFT,-1,14,MUTED)
