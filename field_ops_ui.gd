extends Control
const Ops=preload("res://operations.gd")
const Net=preload("res://network.gd")
const BG=Color("#101b29ec")
const INK=Color("#eaf2fa")
const MUTED=Color("#a7b8c8")
const AMBER=Color("#f4bd64")
const MINT=Color("#75e5b3")
const CYAN=Color("#6fe7f5")
var game:Node
var card:PanelContainer
var heading:Label
var title_text:Label
var hint:Label
var progress:Label
var proximity:Label
var cache:Label
var inventory:Label
var journal:Control
var journal_panel:PanelContainer
var journal_rows:Array[Label]=[]
var timer:=0.0

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	build_card()
	build_journal()
	hide()

func skin(bg:Color=BG,border:Color=Color("#56657c"),radius:int=9,margin:int=14)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left=margin
	s.content_margin_right=margin
	s.content_margin_top=margin
	s.content_margin_bottom=margin
	return s

func line(parent:Control,text:String,points:int,col:Color=INK,wrap:bool=false)->Label:
	var node:=Label.new()
	node.text=text
	node.add_theme_font_size_override("font_size",points)
	node.add_theme_color_override("font_color",col)
	if wrap: node.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node

func build_card():
	card=PanelContainer.new()
	add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	card.offset_left=-354
	card.offset_right=-22
	card.offset_top=422
	card.custom_minimum_size.x=332
	card.mouse_filter=Control.MOUSE_FILTER_STOP
	card.add_theme_stylebox_override("panel",skin())
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",7)
	card.add_child(stack)
	heading=line(stack,"FIELD OPERATION   0/30",17,AMBER)
	title_text=line(stack,"",23,INK,true)
	hint=line(stack,"",17,MUTED,true)
	progress=line(stack,"",18,CYAN,true)
	proximity=line(stack,"",17,AMBER,true)
	cache=line(stack,"",17,MINT,true)
	stack.add_child(HSeparator.new())
	inventory=line(stack,"",17,INK,true)
	line(stack,"G  Interact   ·   K  Medkit   ·   J  Journal",16,MUTED,true)

func build_journal():
	journal=Control.new()
	add_child(journal)
	journal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	journal.mouse_filter=Control.MOUSE_FILTER_STOP
	var dim:=ColorRect.new()
	journal.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color=Color("#050c17e0")
	dim.mouse_filter=Control.MOUSE_FILTER_STOP
	var center:=CenterContainer.new()
	journal.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	journal_panel=panel
	center.add_child(panel)
	panel.custom_minimum_size=Vector2(1500,830)
	panel.add_theme_stylebox_override("panel",skin(Color("#101c2ef9"),Color("#7960a1"),12,30))
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",12)
	panel.add_child(stack)
	var top:=HBoxContainer.new()
	stack.add_child(top)
	var left:=VBoxContainer.new()
	left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(left)
	line(left,"FIELD OPERATIONS JOURNAL",32,INK)
	line(left,"Optional station assignments · complete them in any order",19,MUTED)
	var close:=Button.new()
	close.text="Close  [J / Esc]"
	close.custom_minimum_size=Vector2(195,49)
	close.add_theme_font_size_override("font_size",20)
	close.focus_mode=Control.FOCUS_NONE
	close.add_theme_stylebox_override("normal",skin(Color("#1b334a"),Color("#52788e"),8,10))
	close.add_theme_stylebox_override("hover",skin(Color("#285267"),CYAN,8,10))
	close.pressed.connect(close_journal)
	top.add_child(close)
	var cols:=HBoxContainer.new()
	cols.add_theme_constant_override("separation",16)
	stack.add_child(cols)
	for column in range(3):
		var group:=VBoxContainer.new()
		group.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		group.add_theme_constant_override("separation",5)
		cols.add_child(group)
		for k in range(10):
			var id:=column*10+k
			var row:=PanelContainer.new()
			row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			row.custom_minimum_size.y=58
			row.add_theme_stylebox_override("panel",skin(Color("#1a293b"),Color("#32465b"),6,7))
			group.add_child(row)
			var rs:=VBoxContainer.new()
			rs.add_theme_constant_override("separation",1)
			row.add_child(rs)
			line(rs,String(Net.CITIES[id]["name"])+"  ·  "+String(Ops.mission(id)["title"]),16,INK)
			var detail:=line(rs,"",15,MUTED,true)
			journal_rows.append(detail)
	stack.add_child(HSeparator.new())
	line(stack,"Amber beacons or cases: G to interact. Mint equipment caches: G to collect.  K uses one medkit.",18,MUTED,true)
	journal.hide()

func _process(delta:float):
	if not is_instance_valid(game) or not is_instance_valid(game.menu): return
	var active:bool=game.session_active and not game.menu.visible and not game.route_map.visible and not game.traveling
	visible=active
	if not active:
		journal.hide()
		return
	card.visible=not journal.visible
	card.position.y=422.0 if game.radar.enabled else 22.0
	timer+=delta
	if timer>=.10:
		timer=0.0
		refresh()
		card.size.y=card.get_combined_minimum_size().y

func refresh():
	var id:int=game.city
	var m:Dictionary=Ops.mission(id)
	var rec:Dictionary=game.ops.record(id)
	heading.text="FIELD OPERATION  •  %d / 30" % game.ops.completed_count()
	title_text.text=String(m["title"])
	hint.text=String(m["hint"]) if not rec["completed"] else "Assignment completed. Continue your nationwide mission."
	progress.text=game.ops.progress_text(id)+("  ·  +%d crystals" % m["reward"] if not rec["completed"] else "  ·  reward claimed")
	progress.add_theme_color_override("font_color",MINT if rec["completed"] else CYAN)
	proximity.text=game.ops.nearest_text()
	cache.text="Cache: "+String(Ops.GEARS[id%3])+("  ·  claimed" if rec["cache"] else "  ·  available")
	inventory.text="Radar %.0fm   |   Medkits %d\nGrowth stabilizers %d" % [game.ops.radar_range(),int(game.ops.state["medkits"])+int(game.district.state["medkits"]),game.ops.state["stabilizers"]]

func open_journal() -> void:
	if not game.session_active or game.traveling or game.menu.visible or game.route_map.visible: return
	visible=true
	card.hide()
	for id in range(Ops.MISSIONS.size()):
		var rec:Dictionary=game.ops.record(id)
		var m:Dictionary=Ops.mission(id)
		var row:Label=journal_rows[id]
		var state_text:String=game.ops.progress_text(id)
		if not game.is_city_visited(id) and not rec["completed"]: state_text="Unvisited · "+state_text
		row.text=state_text+"  ·  "+("reward claimed" if rec["completed"] else "+%d crystals" % m["reward"])+"  ·  Cache "+("claimed" if rec["cache"] else "available")
		row.add_theme_color_override("font_color",MINT if rec["completed"] else (AMBER if id==game.city else MUTED))
	journal.show()
	game.radar.hide()
	game.hud_panel.hide()

func close_journal() -> void:
	if not journal.visible: return
	journal.hide()
	card.show()
	if game.session_active and not game.menu.visible: game.hud_panel.show()
	refresh()

func is_open() -> bool:
	return is_instance_valid(journal) and journal.visible
