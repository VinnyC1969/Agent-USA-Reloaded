extends RefCounted
const NAMES:=["LOW","BALANCED","HIGH"]
const SIZES:=[Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]
var game:Node
var preset:=1
var resolution:=1
var path:="user://agent64_graphics.cfg"
func _init(owner:Node):
	game=owner
func load_settings():
	var cfg:=ConfigFile.new()
	if cfg.load(path)==OK:
		preset=clampi(int(cfg.get_value("graphics","preset",1)),0,2)
		resolution=clampi(int(cfg.get_value("graphics","resolution",1)),0,SIZES.size()-1)
func persist():
	var cfg:=ConfigFile.new()
	cfg.set_value("graphics","preset",preset)
	cfg.set_value("graphics","resolution",resolution)
	return cfg.save(path)==OK
func apply_window():
	if DisplayServer.get_name()=="headless": return
	var window:=game.get_window()
	if window.mode==Window.MODE_WINDOWED:
		window.size=SIZES[resolution]
func apply():
	if is_instance_valid(game.weather_sun): game.weather_sun.shadow_enabled=preset!=0
	if is_instance_valid(game.rain): game.rain.amount=[450,1800,2400][preset]
	if is_instance_valid(game.cityscape_root):
		var traffic:Node3D=game.cityscape_root.get_node_or_null("Traffic")
		if traffic!=null: traffic.visible=preset!=0
		var walkers:Node3D=game.cityscape_root.get_node_or_null("SidewalkWalkers")
		if walkers!=null: walkers.visible=preset!=0
	if DisplayServer.get_name()!="headless": Engine.max_fps=30 if preset==0 else 60
func cycle_preset():
	preset=(preset+1)%NAMES.size()
	apply()
	persist()
func cycle_resolution():
	resolution=(resolution+1)%SIZES.size()
	apply_window()
	persist()
func preset_text()->String:
	return "GRAPHICS: "+NAMES[preset]
func resolution_text()->String:
	return "WINDOW: %d × %d" % [SIZES[resolution].x,SIZES[resolution].y]
