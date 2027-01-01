extends RefCounted
const WEST := -13.55
const EAST := 3.95
const NORTH := -12.8
const SOUTH := -4.4
const ENTRY_LEFT := -7.0
const ENTRY_RIGHT := -2.6
const BOUNDS := Rect2(-20.5,-14.5,41.0,23.0)
const BLOCK := Rect2(22,-13.5,15.5,21.0)
const GATE := Rect2(20.5,2.0,1.5,4.0)
const DOWNTOWN_GATE := Rect2(37.5,3,1.5,3)
const DOWNTOWN := Rect2(39,-13.5,24,21)
const BUILDINGS := [Rect2(42,-12,7.5,8),Rect2(53,-12,8,8)]
const FURNITURE := [Rect2(43.95,-10.95,3.6,.9),Rect2(54.4,-10.5,1.5,1.5),Rect2(58.1,-10.5,1.5,1.5),Rect2(51.65,1.65,2.7,2.7),Rect2(40.2,-1.7,1.1,1.8),Rect2(60.9,3.5,1.1,2)]
const SOURCE_POINTS := [Vector3(11,0,-1),Vector3(-14,0,4),Vector3(5,0,-13),Vector3(25,0,-5),Vector3(44,0,3),Vector3(56,0,-.7)]
const SHOP_WEST := 29.0
const SHOP_EAST := 36.0
const SHOP_Z := [-8.5,1.0]
const SHOP_DEPTH := 6.0
const HALL := Rect2(WEST,NORTH,EAST-WEST,SOUTH-NORTH)
const WALL_THICK := .24
const CLEARANCE := .28
const DESKS := [Vector2(-10.7,-11.25),Vector2(.9,-11.25)]
const SEATS := [Vector2(-10.5,-6.65),Vector2(.65,-6.65)]
const COLUMNS := [Vector2(-8.1,-9.0),Vector2(-1.5,-9.0)]
const PORTICO := [-8.5,-6.05,-3.6,-1.15]
const PLANTERS := [Vector2(-17.6,-7.0),Vector2(-17.6,1.0),Vector2(17.6,-7.0),Vector2(17.6,1.0)]
const KIOSK := Vector2(10.0,-8.5)
const GRID := .25 # Resolve the narrow but walkable strip behind ticket counters.
var blocked:Array[Rect2]=[]
var grid:=AStarGrid2D.new()
static func centered(p:Vector2, size:Vector2) -> Rect2:
	return Rect2(p-size*.5,size)
func _init():
	blocked.append(centered(Vector2((WEST+EAST)*.5,NORTH),Vector2(EAST-WEST,WALL_THICK)).grow(CLEARANCE))
	for x in [WEST,EAST]:
		blocked.append(centered(Vector2(x,(NORTH+SOUTH)*.5),Vector2(WALL_THICK,SOUTH-NORTH)).grow(CLEARANCE))
	for span in [Vector2(WEST,ENTRY_LEFT),Vector2(ENTRY_RIGHT,EAST)]:
		blocked.append(centered(Vector2((span.x+span.y)*.5,SOUTH),Vector2(span.y-span.x,WALL_THICK)).grow(CLEARANCE))
	for x in PORTICO: blocked.append(centered(Vector2(x,-2.9),Vector2(.62,.62)).grow(CLEARANCE))
	for p in DESKS: blocked.append(centered(p,Vector2(3.4,1.1)).grow(CLEARANCE))
	for p in SEATS: blocked.append(centered(p,Vector2(3.1,.9)).grow(CLEARANCE))
	for p in COLUMNS: blocked.append(centered(p,Vector2(.52,.52)).grow(CLEARANCE))
	for p in PLANTERS: blocked.append(centered(p,Vector2(2.65,2.05)).grow(CLEARANCE))
	blocked.append(centered(KIOSK,Vector2(3.6,2.4)).grow(CLEARANCE))
	for x in range(-13,14,4):
		blocked.append(centered(Vector2(x,8.1),Vector2(2.1,1.1)))
		blocked.append(centered(Vector2(x,7.3),Vector2(.64,.64)))
	# Shop walls have genuine west-facing doorways and solid furnishings.
	for z in SHOP_Z:
		blocked.append(centered(Vector2(SHOP_EAST,z),Vector2(WALL_THICK,SHOP_DEPTH)).grow(CLEARANCE))
		for side in [-1,1]:
			blocked.append(centered(Vector2((SHOP_WEST+SHOP_EAST)*.5,z+side*3.0),Vector2(7.0,WALL_THICK)).grow(CLEARANCE))
			blocked.append(centered(Vector2(SHOP_WEST,z+side*2.05),Vector2(WALL_THICK,1.9)).grow(CLEARANCE))
		blocked.append(centered(Vector2(35.0,z),Vector2(.85,3.7)).grow(CLEARANCE))
	for r:Rect2 in BUILDINGS:
		var mid:=r.get_center()
		blocked.append(centered(Vector2(mid.x,r.position.y),Vector2(r.size.x,WALL_THICK)).grow(CLEARANCE))
		for x in [r.position.x,r.end.x]:
			blocked.append(centered(Vector2(x,mid.y),Vector2(WALL_THICK,r.size.y)).grow(CLEARANCE))
		for span in [Vector2(r.position.x,mid.x-1.2),Vector2(mid.x+1.2,r.end.x)]:
			blocked.append(centered(Vector2((span.x+span.y)*.5,r.end.y),Vector2(span.y-span.x,WALL_THICK)).grow(CLEARANCE))
	for r:Rect2 in FURNITURE: blocked.append(r.grow(CLEARANCE))
	grid.region=Rect2i(-82,-58,335,93)
	grid.cell_size=Vector2(GRID,GRID)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for x in range(grid.region.position.x,grid.region.end.x):
		for z in range(grid.region.position.y,grid.region.end.y):
			if not walkable(Vector3(x*GRID,0,z*GRID)): grid.set_point_solid(Vector2i(x,z))
static func inside_inclusive(rect:Rect2,p:Vector2) -> bool:
	return p.x>=rect.position.x and p.x<=rect.end.x and p.y>=rect.position.y and p.y<=rect.end.y
func in_district(p:Vector3) -> bool:
	return p.x>20.5 and (inside_inclusive(GATE,Vector2(p.x,p.z)) or inside_inclusive(BLOCK,Vector2(p.x,p.z)) or in_downtown(p))
func in_downtown(p:Vector3) -> bool:
	var v:=Vector2(p.x,p.z)
	return inside_inclusive(DOWNTOWN,v) or inside_inclusive(DOWNTOWN_GATE,v)
func downtown_building_at(p:Vector3) -> int:
	for i in range(BUILDINGS.size()):
		if BUILDINGS[i].has_point(Vector2(p.x,p.z)): return i
	return -1
func downtown_cutaway(p:Vector3,angle:float,id:int)->bool:
	var r:Rect2=BUILDINGS[id]
	var v:=Vector2(p.x,p.z)
	if r.grow(.8).has_point(v): return true
	for i in range(1,23):
		if r.has_point(v+Vector2(sin(angle),cos(angle))*float(i)*.7): return true
	return false
func shop_at(p:Vector3) -> int:
	for i in range(SHOP_Z.size()):
		if p.x>=SHOP_WEST and p.x<=SHOP_EAST and absf(p.z-SHOP_Z[i])<=3.0: return i
	return -1
func shop_cutaway(p:Vector3,angle:float,id:int) -> bool:
	var rect:=Rect2(SHOP_WEST,SHOP_Z[id]-3.0,7.0,6.0)
	var at:=Vector2(p.x,p.z)
	if rect.grow(.75).has_point(at): return true
	var dir:=Vector2(sin(angle),cos(angle))
	for i in range(1,23):
		if rect.has_point(at+dir*float(i)*.7): return true
	return false
func walkable(p:Vector3) -> bool:
	var pos:=Vector2(p.x,p.z)
	if not inside_inclusive(BOUNDS,pos) and not inside_inclusive(GATE,pos) and not inside_inclusive(BLOCK,pos) and not in_downtown(p): return false
	for obstacle in blocked:
		if obstacle.has_point(pos): return false
	return true
func line_clear(a:Vector3,b:Vector3) -> bool:
	var steps:=maxi(1,ceili(a.distance_to(b)/.12))
	for i in range(steps+1):
		if not walkable(a.lerp(b,float(i)/steps)): return false
	return true
func nearest_cell(p:Vector3, require_link:bool) -> Vector2i:
	var origin:=Vector2i(roundi(p.x/GRID),roundi(p.z/GRID))
	var best:=INF
	var result:=Vector2i(10000,10000)
	for radius in range(9):
		for x in range(origin.x-radius,origin.x+radius+1):
			for z in range(origin.y-radius,origin.y+radius+1):
				var cell:=Vector2i(x,z)
				if not grid.region.has_point(cell) or grid.is_point_solid(cell): continue
				var pt:=Vector3(x*GRID,0,z*GRID)
				var cost:=pt.distance_squared_to(p)
				if cost<best and (not require_link or line_clear(p,pt)):
					best=cost
					result=cell
		if result.x!=10000: return result
	return result
func safe_position(p:Vector3) -> Vector3:
	p.y=0
	# Clamp old saved positions only if outside the expanded walkable union.
	if p.x>20.5:
		p.x=clampf(p.x,20.5,DOWNTOWN.end.x)
		p.z=clampf(p.z,BLOCK.position.y,BLOCK.end.y)
	else:
		p.x=clampf(p.x,BOUNDS.position.x,BOUNDS.end.x)
		p.z=clampf(p.z,BOUNDS.position.y,BOUNDS.end.y)
	if walkable(p): return p
	var cell:=nearest_cell(p,false)
	return Vector3(cell.x*GRID,0,cell.y*GRID) if cell.x!=10000 else Vector3(-9,0,5)
func route(a:Vector3,b:Vector3) -> Array[Vector3]:
	var result:Array[Vector3]=[]
	if not walkable(a) or not walkable(b): return result
	if line_clear(a,b):
		result.append(b)
		return result
	var start:=nearest_cell(a,true)
	var goal:=nearest_cell(b,true)
	if start.x==10000 or goal.x==10000: return result
	var raw:=grid.get_id_path(start,goal)
	if raw.is_empty(): return result
	var points:Array[Vector3]=[]
	for cell in raw: points.append(Vector3(cell.x*GRID,0,cell.y*GRID))
	points.append(b)
	var last:=a
	var index:=0
	while index<points.size():
		var furthest:=index
		for i in range(index+1,points.size()):
			if line_clear(last,points[i]): furthest=i
			else: break
		if not line_clear(last,points[furthest]): return []
		last=points[furthest]
		result.append(last)
		index=furthest+1
	return result
func in_hall(p:Vector3) -> bool:
	return HALL.has_point(Vector2(p.x,p.z))
func cutaway(p:Vector3, angle:float) -> bool:
	var pos:=Vector2(p.x,p.z)
	if HALL.grow(1.3).has_point(pos): return true
	var toward_camera:=Vector2(sin(angle),cos(angle))
	for i in range(1,17):
		if HALL.has_point(pos+toward_camera*float(i)*.7): return true
	return false
