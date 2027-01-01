extends RefCounted
# Original schematic gameplay network; not real passenger schedules or routes.
const CITIES := [
	{"name":"DETROIT","station":"MICHIGAN CENTRAL","pos":Vector2(.748,.23),"label":Vector2(-17,-19),"style":0,"accent":"7949a8","people":12,"infected":3},
	{"name":"CHICAGO","station":"UNION STATION","pos":Vector2(.658,.34),"label":Vector2(-68,-18),"style":1,"accent":"a45139","people":15,"infected":4},
	{"name":"NEW YORK","station":"PENN STATION","pos":Vector2(.916,.29),"label":Vector2(-14,-20),"style":2,"accent":"397a89","people":18,"infected":5},
	{"name":"CLEVELAND","station":"LAKEFRONT STATION","pos":Vector2(.798,.38),"label":Vector2(-55,-15),"style":1,"accent":"71814f","people":12,"infected":3},
	{"name":"PITTSBURGH","station":"RIVER JUNCTION","pos":Vector2(.824,.50),"label":Vector2(-110,24),"style":0,"accent":"bd923d","people":13,"infected":3},
	{"name":"PHILADELPHIA","station":"30TH STREET","pos":Vector2(.923,.46),"label":Vector2(12,6),"style":2,"accent":"8a5069","people":14,"infected":4},
	{"name":"BOSTON","station":"SOUTH STATION","pos":Vector2(.975,.135),"label":Vector2(-53,-20),"style":1,"accent":"427c9e","people":14,"infected":4},
	{"name":"WASHINGTON","station":"CAPITAL TERMINAL","pos":Vector2(.887,.615),"label":Vector2(11,8),"style":2,"accent":"625e84","people":15,"infected":4},
	{"name":"ATLANTA","station":"PEACHTREE TERMINAL","pos":Vector2(.765,.76),"label":Vector2(-30,-16),"style":0,"accent":"b2773a","people":13,"infected":3},
	{"name":"MIAMI","station":"BAYFRONT TERMINAL","pos":Vector2(.875,.955),"label":Vector2(12,8),"style":2,"accent":"34998e","people":12,"infected":3},
	{"name":"ST. LOUIS","station":"GATEWAY STATION","pos":Vector2(.655,.60),"label":Vector2(12,19),"style":1,"accent":"a64d4d","people":13,"infected":3},
	{"name":"KANSAS CITY","station":"UNION TERMINAL","pos":Vector2(.555,.54),"label":Vector2(-66,-18),"style":0,"accent":"968453","people":12,"infected":3},
	{"name":"DENVER","station":"MOUNTAIN UNION","pos":Vector2(.415,.51),"label":Vector2(-35,-17),"style":2,"accent":"577a9d","people":13,"infected":3},
	{"name":"SALT LAKE CITY","station":"WASATCH TERMINAL","pos":Vector2(.285,.45),"label":Vector2(-55,-18),"style":1,"accent":"976c52","people":12,"infected":2},
	{"name":"LOS ANGELES","station":"PACIFIC UNION","pos":Vector2(.15,.745),"label":Vector2(-55,25),"style":2,"accent":"a58d58","people":15,"infected":4},
	{"name":"SAN FRANCISCO","station":"GOLDEN GATE TERMINAL","pos":Vector2(.075,.53),"label":Vector2(-42,-18),"style":0,"accent":"b76c50","people":14,"infected":3},
	{"name":"SEATTLE","station":"KING STREET","pos":Vector2(.115,.12),"label":Vector2(-38,-17),"style":1,"accent":"4a8d7d","people":13,"infected":3},
	{"name":"MINNEAPOLIS","station":"NORTH STAR TERMINAL","pos":Vector2(.57,.22),"label":Vector2(-53,-17),"style":0,"accent":"7872aa","people":12,"infected":3},
	{"name":"PORTLAND","station":"CASCADE UNION","pos":Vector2(0.1,0.29),"label":Vector2(-35,-16),"style":1,"accent":"477b65","people":13,"infected":3},
	{"name":"SACRAMENTO","station":"VALLEY TERMINAL","pos":Vector2(0.155,0.48),"label":Vector2(12,-12),"style":0,"accent":"b29a50","people":12,"infected":3},
	{"name":"LAS VEGAS","station":"NEON JUNCTION","pos":Vector2(0.242,0.65),"label":Vector2(-48,-15),"style":2,"accent":"ad5590","people":14,"infected":3},
	{"name":"PHOENIX","station":"SONORAN CENTRAL","pos":Vector2(0.3,0.785),"label":Vector2(-37,20),"style":1,"accent":"bd764d","people":13,"infected":3},
	{"name":"ALBUQUERQUE","station":"MESA TERMINAL","pos":Vector2(0.412,0.72),"label":Vector2(-62,-17),"style":0,"accent":"bd8856","people":12,"infected":2},
	{"name":"DALLAS","station":"TRINITY CENTRAL","pos":Vector2(0.54,0.76),"label":Vector2(-31,-16),"style":2,"accent":"627aaf","people":15,"infected":4},
	{"name":"HOUSTON","station":"GULF UNION","pos":Vector2(0.565,0.89),"label":Vector2(-44,21),"style":2,"accent":"43869d","people":14,"infected":3},
	{"name":"NEW ORLEANS","station":"CRESCENT TERMINAL","pos":Vector2(0.657,0.815),"label":Vector2(13,18),"style":0,"accent":"a27291","people":13,"infected":3},
	{"name":"MEMPHIS","station":"BLUFF CITY STATION","pos":Vector2(0.667,0.71),"label":Vector2(-27,-17),"style":1,"accent":"b2574e","people":12,"infected":3},
	{"name":"NASHVILLE","station":"MUSIC CITY TERMINAL","pos":Vector2(0.742,0.61),"label":Vector2(8,-17),"style":0,"accent":"b59054","people":13,"infected":3},
	{"name":"CHARLOTTE","station":"QUEEN CITY UNION","pos":Vector2(0.85,0.69),"label":Vector2(12,17),"style":2,"accent":"6d81ae","people":14,"infected":3},
	{"name":"BUFFALO","station":"GREAT LAKES UNION","pos":Vector2(0.85,0.25),"label":Vector2(-28,-20),"style":1,"accent":"65938f","people":12,"infected":2}
]
# Each undirected edge is listed once.
const LINKS := [
	Vector2i(0,1),Vector2i(0,3),Vector2i(1,17),Vector2i(1,10),
	Vector2i(1,11),Vector2i(3,4),Vector2i(4,5),Vector2i(4,7),
	Vector2i(5,2),Vector2i(5,7),Vector2i(2,6),Vector2i(7,8),
	Vector2i(8,9),Vector2i(8,10),Vector2i(10,11),Vector2i(11,12),
	Vector2i(17,12),Vector2i(17,16),Vector2i(12,13),Vector2i(13,14),
	Vector2i(13,15),Vector2i(15,14),Vector2i(15,16),Vector2i(13,16),
	Vector2i(16,18),Vector2i(18,19),Vector2i(19,15),Vector2i(14,20),
	Vector2i(20,21),Vector2i(21,22),Vector2i(22,12),Vector2i(22,23),
	Vector2i(23,11),Vector2i(23,24),Vector2i(24,25),Vector2i(25,26),
	Vector2i(26,10),Vector2i(26,27),Vector2i(27,8),Vector2i(27,28),
	Vector2i(28,7),Vector2i(3,29),Vector2i(29,2)
]
const TARGET := 2

static func neighbors(id:int) -> Array[int]:
	var result:Array[int] = []
	for edge in LINKS:
		if edge.x==id: result.append(edge.y)
		elif edge.y==id: result.append(edge.x)
	return result

static func connected(a:int,b:int) -> bool:
	return b in neighbors(a)

# Returns the ordered stations on a shortest connection path, excluding origin.
# Intermediate transfers are handled by the intercity cutscene.
static func shortest_route(origin:int,destination:int) -> Array[int]:
	var result:Array[int]=[]
	if origin<0 or destination<0 or origin>=CITIES.size() or destination>=CITIES.size() or origin==destination:
		return result
	var frontier:Array[int]=[origin]
	var parents:Dictionary={origin:-1}
	while not frontier.is_empty():
		var at:int=frontier.pop_front()
		if at==destination: break
		for n in neighbors(at):
			if not parents.has(n):
				parents[n]=at
				frontier.append(n)
	if not parents.has(destination): return result
	var cursor:=destination
	while cursor!=origin:
		result.push_front(cursor)
		cursor=parents[cursor]
	return result


static func region(id:int)->String:
	if id in [14,15,16,18,19]: return "PACIFIC"
	if id in [12,13,20,21,22]: return "MOUNTAIN & DESERT"
	if id in [23,24,25,26,27,28,8,9]: return "SOUTH"
	if id in [2,3,4,5,6,7,29]: return "EAST"
	return "MIDWEST"

static func train_variant(id:int,local:bool)->int:
	if local: return 0
	return 2 if id in [12,13,14,15,16,18,19,20,21,22] else 1

static func service_name(id:int,local:bool)->String:
	if local: return "REGIONAL LOCAL"
	return "PANORAMA EXPRESS" if train_variant(id,false)==2 else "STREAMLINE EXPRESS"
