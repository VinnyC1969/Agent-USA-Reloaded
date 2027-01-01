extends Control
# Scalable full-screen operations map, with mouse and keyboard navigation.
const Net = preload("res://network.gd")
const BASE := Vector2(1920,1080)
const GRAPH := Rect2(160,235,1120,550)
const BOARD := Rect2(1378,814,426,65)
const SERVICE := Rect2(1387,74,264,55)
const CLOSE := Rect2(1670,74,156,55)
const ROW_START := 424.0
const ROW_H := 42.0
const PAGE_SIZE := 16
const PREV := Rect2(1378,766,90,38)
const NEXT := Rect2(1714,766,90,38)
const C_BG := Color("#09121f")
const C_PANEL := Color("#101e2e")
const C_TEXT := Color("#e9f4ff")
const C_MUTED := Color("#9bb0c5")
const C_LINK := Color("#435c73")
const C_CYAN := Color("#5cdef5")
const C_GREEN := Color("#6de1ad")
const C_AMBER := Color("#ffc36e")
const C_PURPLE := Color("#c385f6")

var game:Node
var selected := 1
var page := 0
var ui_scale := 1.0
var ui_offset := Vector2.ZERO
var hover_point := Vector2(-999,-999)

func _ready():
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	resized.connect(queue_redraw)

func open_map():
	if selected==game.city:
		var adjacent:Array[int]=Net.neighbors(game.city)
		selected=adjacent[0] if not adjacent.is_empty() else game.city
	sync_page()
	hover_point=Vector2(-999,-999)
	show()
	queue_redraw()

func choose(id:int):
	if id>=0 and id<Net.CITIES.size():
		selected=id
		sync_page()
		queue_redraw()

func toggle_service():
	game.local_service=not game.local_service
	if game.local_service and not Net.connected(game.city,selected): choose(Net.neighbors(game.city)[0])
	sync_page()
	queue_redraw()

func destinations() -> Array[int]:
	if game.local_service: return Net.neighbors(game.city)
	var result:Array[int]=[]
	for i in range(Net.CITIES.size()):
		if i!=game.city: result.append(i)
	return result

func page_count()->int:
	return maxi(1,ceili(float(destinations().size())/PAGE_SIZE))

func sync_page():
	var i:=destinations().find(selected)
	page=clampi(floori(float(maxi(i,0))/PAGE_SIZE),0,page_count()-1)

func flip_page(step:int):
	page=clampi(page+step,0,page_count()-1)
	var options:=destinations()
	if not options.is_empty(): selected=options[mini(page*PAGE_SIZE,options.size()-1)]
	queue_redraw()

func cycle(step:int):
	var options:Array[int] = destinations()
	if options.is_empty(): return
	var at := options.find(selected)
	choose(options[posmod(at+step,options.size())])

func board():
	if game.request_travel(selected):
		hide()
	else:
		queue_redraw()

func _gui_input(event:InputEvent):
	if not visible: return
	if event is InputEventMouseMotion:
		hover_point=(event.position-ui_offset)/ui_scale
		queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var p:Vector2=(event.position-ui_offset)/ui_scale
		if CLOSE.has_point(p):
			hide()
		elif SERVICE.has_point(p):
			toggle_service()
		elif PREV.has_point(p):
			flip_page(-1)
		elif NEXT.has_point(p):
			flip_page(1)
		elif BOARD.has_point(p):
			board()
		else:
			var options:Array[int]=destinations()
			for i in range(mini(PAGE_SIZE,options.size()-page*PAGE_SIZE)):
				if route_row(i).has_point(p):
					choose(options[i+page*PAGE_SIZE])
					accept_event()
					return
			var nearest := -1
			var distance := 34.0
			for i in range(Net.CITIES.size()):
				var d := p.distance_to(city_point(i))
				if d<distance:
					distance=d
					nearest=i
			if nearest>=0: choose(nearest)
		accept_event()

func route_row(i:int) -> Rect2:
	return Rect2(1378+216.0*float(i%2),ROW_START+ROW_H*floori(float(i)/2.0),210,ROW_H-5)

func city_point(i:int) -> Vector2:
	return GRAPH.position+Net.CITIES[i]["pos"]*GRAPH.size

func color_for(i:int) -> Color:
	if i==game.city: return C_CYAN
	if game.is_city_secured(i): return C_GREEN
	if i==game.source_city() and not game.bomb_disabled: return C_PURPLE
	if game.infection_count(i)>0: return C_AMBER
	return Color("#788ea3")

func txt(value:String,p:Vector2,sz:int=23,col:Color=C_TEXT):
	draw_string(ThemeDB.fallback_font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func card(r:Rect2,col:Color,border:Color=Color.TRANSPARENT):
	draw_rect(r,col)
	if border.a>0: draw_rect(r,border,false,1.5)

func _draw():
	if not is_instance_valid(game): return
	ui_scale=minf(size.x/BASE.x,size.y/BASE.y)
	if ui_scale<=0: return
	ui_offset=(size-BASE*ui_scale)*.5
	draw_rect(Rect2(Vector2.ZERO,size),Color("#050b13eF"))
	draw_set_transform(ui_offset,0,Vector2.ONE*ui_scale)
	card(Rect2(52,40,1816,1000),C_BG,Color("#36516a"))
	txt("AGENT 64   /   RAIL NETWORK",Vector2(88,94),34)
	txt("%d / %d secured   •   %d infected nationwide   •   %d crystals" % [game.secured_count(),Net.CITIES.size(),game.outbreak.network_infected(),game.stock],Vector2(89,133),22,C_MUTED)
	card(SERVICE,Color("#255765") if SERVICE.has_point(hover_point) else C_PANEL,C_CYAN)
	txt("LOCAL [L]" if game.local_service else "EXPRESS [L]",SERVICE.position+Vector2(20,35),22,C_CYAN)
	card(CLOSE,Color("#25374b") if CLOSE.has_point(hover_point) else C_PANEL,C_LINK)
	txt("CLOSE  [N]",CLOSE.position+Vector2(22,35),22)
	card(Rect2(88,157,1244,734),Color("#0c1a28"),Color("#29445b"))
	card(Rect2(1350,157,480,734),C_PANEL,Color("#29445b"))
	txt(game.outbreak.alert_text(),Vector2(108,196),20,C_AMBER)
	txt("Red ring: hotspot   Green ring: screening",Vector2(850,196),18,C_MUTED)
	# Approximate contiguous-US silhouette, a stylized mission map rather than exact geography.
	var outline := PackedVector2Array()
	for v in [Vector2(.012,.02),Vector2(.09,.03),Vector2(.12,.07),Vector2(.23,.10),Vector2(.39,.10),Vector2(.52,.11),Vector2(.61,.13),Vector2(.66,.19),Vector2(.74,.13),Vector2(.80,.17),Vector2(.88,.15),Vector2(.98,.025),Vector2(1.016,.115),Vector2(.99,.27),Vector2(.94,.43),Vector2(.94,.57),Vector2(.88,.72),Vector2(.89,.85),Vector2(.90,.99),Vector2(.85,1.015),Vector2(.82,.83),Vector2(.77,.81),Vector2(.66,.81),Vector2(.57,.89),Vector2(.52,.97),Vector2(.46,.88),Vector2(.43,.82),Vector2(.34,.78),Vector2(.30,.83),Vector2(.22,.76),Vector2(.15,.78),Vector2(.07,.67),Vector2(.028,.55),Vector2(.014,.39),Vector2(.018,.20)]:
		outline.append(GRAPH.position+v*GRAPH.size)
	draw_colored_polygon(outline,Color("#182e3d"))
	var shell := outline.duplicate()
	shell.append(outline[0])
	draw_polyline(shell,Color("#355466"),2.5,true)
	var path:Array[int]=Net.shortest_route(game.city,selected)
	if game.local_service and not Net.connected(game.city,selected): path.clear()
	var highlighted:Array[Vector2i]=[]
	var prior:int=game.city
	for stop in path:
		highlighted.append(Vector2i(prior,stop))
		highlighted.append(Vector2i(stop,prior))
		prior=stop
	for edge in Net.LINKS:
		var a:=city_point(edge.x)
		var b:=city_point(edge.y)
		var active:bool = edge.x==game.city or edge.y==game.city
		var chosen:bool = edge in highlighted
		draw_line(a,b,C_CYAN if chosen else (Color("#6995a7") if active else C_LINK),5.0 if chosen else (3.0 if active else 2.0),true)
	for i in range(Net.CITIES.size()):
		var p:=city_point(i)
		var c:=color_for(i)
		if game.infection_count(i)>=6: draw_arc(p,20,0,TAU,32,Color("#f38d7e"),2.5,true)
		if game.containment.active(i): draw_arc(p,24,0,TAU,32,C_GREEN,3.0,true)
		if i==selected:
			draw_circle(p,16.0,Color("#e9f4ff"),false,3.0,true)
		if i==game.city:
			draw_circle(p,13.0,C_CYAN,false,2.0,true)
		draw_circle(p,8.0,c,true,-1,true)
		draw_circle(p,4.0,Color("#0b1823"),true,-1,true)
		var lp:Vector2=p+Net.CITIES[i]["label"]
		var fs := 16
		var nm:String=Net.CITIES[i]["name"]
		if i==selected or i==game.city or hover_point.distance_to(p)<20 or i in [0,1,2,6,9,12,14,15,16,17,23,25]:
			txt(nm,lp,fs,c if i==selected or i==game.city else C_TEXT)
	# Right sidebar: selected station plus direct rail options.
	txt("CURRENT STATION",Vector2(1378,199),19,C_MUTED)
	txt(Net.CITIES[game.city]["name"],Vector2(1378,236),32,C_CYAN)
	txt("SELECTED DESTINATION",Vector2(1378,286),19,C_MUTED)
	txt(Net.CITIES[selected]["name"],Vector2(1378,324),30)
	var st:String=game.city_status_text(selected)
	txt(st,Vector2(1378,358),20,color_for(selected))
	var why:String=game.travel_reason(selected)
	var routing:String="DIRECT SERVICE" if path.size()==1 else ("%d RAIL LEGS • AUTOMATIC CONNECTIONS" % path.size())
	if path.is_empty(): routing="SELECT ANOTHER STATION"
	txt(routing+"  •  P"+("1" if game.local_service else "2"),Vector2(1378,390),17,C_CYAN)
	txt(Net.region(selected)+"  /  "+str(game.rail.pending_infected(selected))+" INBOUND INFECTED",Vector2(108,821),19,C_MUTED)
	txt("ADJACENT STATIONS" if game.local_service else "ALL DESTINATIONS",Vector2(1378,418),19,C_MUTED)
	var options:Array[int]=destinations()
	for i in range(mini(PAGE_SIZE,options.size()-page*PAGE_SIZE)):
		var id:=options[i+page*PAGE_SIZE]
		var rr:=route_row(i)
		card(rr,Color("#294552") if id==selected else (Color("#1d3448") if rr.has_point(hover_point) else Color("#172a3b")),C_CYAN if id==selected else Color("#2c4559"))
		draw_circle(rr.position+Vector2(13,rr.size.y*.5),5,color_for(id))
		txt(Net.CITIES[id]["name"],rr.position+Vector2(25,25),17)
		if id==selected: txt("›",rr.position+Vector2(rr.size.x-16,25),19,C_CYAN)
	card(PREV,C_PANEL,C_LINK)
	card(NEXT,C_PANEL,C_LINK)
	txt("‹  PREV",PREV.position+Vector2(8,26),16,C_CYAN if page>0 else C_MUTED)
	txt("NEXT  ›",NEXT.position+Vector2(8,26),16,C_CYAN if page+1<page_count() else C_MUTED)
	txt("PAGE %d / %d" % [page+1,page_count()],Vector2(1533,792),17,C_MUTED)
	card(BOARD,Color("#1f7888") if why.is_empty() else Color("#203244"),C_CYAN if why.is_empty() else C_LINK)
	txt("BOARD TRAIN  [T / ENTER]",BOARD.position+Vector2(29,41),24,C_TEXT if why.is_empty() else C_MUTED)
	var instruction:String=("Platform 1: local doors open now. Your agent will walk to the train." if game.local_service else "Platform 2: express service to all 29 other cities with automatic connections.") if why.is_empty() else why
	# Instruction appears below the map so long messages fit without truncation.
	txt(instruction,Vector2(90,937),25,C_CYAN if why.is_empty() else C_AMBER)
	txt("Click city or ↑ / ↓ to select  •  L service  •  T / Enter board  •  N / Esc close",Vector2(90,983),21,C_MUTED)
	var legends := [["Current",C_CYAN],["Secured",C_GREEN],["Infected",C_AMBER],["Unconfirmed",Color("#788ea3")],["FuzzBomb",C_PURPLE]]
	var x:=108.0
	for item in legends:
		draw_circle(Vector2(x,861),7,item[1])
		txt(item[0],Vector2(x+15,868),19,C_MUTED)
		x+=218.0
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
