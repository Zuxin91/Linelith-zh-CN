extends Node2D

onready var tilemap = get_node("tilemap")
onready var tilemap_shadows = get_node("tilemap_shadows")
onready var tilemap_solid = get_node("tilemap_solid")

var reduce_visual_effects = false
var slow_walking_speed = false
var set_fullscreen_true_next = false

var cardinals: Array
var symbol_offsets: Array
var symbol_offsets_from_tile: Array

var tiles_texture = load("res://images/tiles.png")
var actors_texture = load("res://images/actors.png")
var symbols_texture = load("res://images/symbols.png")
var shadows_texture = load("res://images/shadows.png")
var hint_cursor_texture = load("res://images/hint_cursor.png")
var font
var latin_font
var font_data = load("res://font/ZCOOLKuaiLe-Regular.ttf")
const font_size = 50
var rng = RandomNumberGenerator.new()

const current_save_file_version = "4"
const save_file_paths = ["user://save1.txt", "user://save2.txt", "user://save3.txt"]
var current_prefs_version = "1"
const prefs_path = "user://prefs.txt"
var save_file_num = 123
var chose_save_file = false


var first_world_init = true

const ts = 64
var cam_w = ts * 32
var cam_h = ts * 18
var cam_x = 0
var cam_y = 0
var static_cam = false
var grid_w
var grid_h
var x_min
var x_max
var y_min
var y_max
var num_solved = 0
var num_puzzles = 0
var frame_count = 0
var space_pause_frame_count = false
const win_spacing = 2
const win_fade_duration = 10
const fail_duration = 100

var hint_cursor_x_start = 112 * ts + ts / 2
var hint_cursor_y_start = 167 * ts + ts / 2 - ts
var hint_cursor_x = hint_cursor_x_start
var hint_cursor_y = hint_cursor_y_start
var hint_cursor_state = 0
var hint_cursor_t = 0
var hint_cursor_dark = false
var hint_cursor_alpha = 0
var hint_wasd_pressed = false
var hint_wasd_alpha_start = 2.0
var hint_wasd_alpha = hint_wasd_alpha_start

var tiles_grid
var actors_grid
var symbols_grid
var actors: Array
var space_symbols: Array
var perma_lit: PoolByteArray

class Obj:
	var tile: int
	var grid_x: int
	var grid_y: int
	
	
	var lit: bool
	var perma_lit: bool
	var left: bool
	var right: bool
	var up: bool
	var down: bool
	
	
	var active: float
	var endpoint: bool
	var win_t: float
	var fail_t: float
	var fail_red: bool
	
	
	var visit_count: int
	var perma_lit_just_reset: bool
	var debug_flag: bool
	var space: bool
	
	
	var x: int
	var y: int
	var bump_x: int
	var bump_y: int
	var is_actor: bool

class Symbol:
	var symbol: int
	var count: int
	var visit_count: int
	var fail_t: float
	var red_boop_sound_played: bool

var player
var player_x
var player_y
var arrows_input = []
const walk_speed_normal = 8
const walk_speed_slow = 4
var walk_dx
var walk_dy
var walk_last = false
var moving = []
enum D{
	Up, 
	Down, 
	Left, 
	Right, 
}

var drag_tile
var drag_coords = []
var drag_objs = []
var drag_num_components

enum S{
	Idle, 
	Drag, 
	Walk, 
	Menu, 
}
var state = S.Idle

class V2i:
	var x: int
	var y: int
	func _init(_x, _y):
		self.x = _x
		self.y = _y
		
onready var menu = get_node("menu")
onready var achievements = get_node("achievements")

const ACH_ALL_SOLVED = "ACH_ALL_SOLVED"
const ACH_SOME_SOLVED = "ACH_SOME_SOLVED"
const ACH_SPACE = "ACH_SPACE"



var walk_sound_playing = false
var push_sound_playing = false
var win_sound_tile = - 1
var win_sound_t = 0
var bump_x_prev = 0
var bump_y_prev = 0
var bump_sound_wait = false


var wow_bus_lerp_t = 0
var master_bus_index = AudioServer.get_bus_index("Master")
var music_bus_index = AudioServer.get_bus_index("Music volume knob")
var ambiance_bus_index = AudioServer.get_bus_index("Ambiance volume knob")
var sfx_bus_index = AudioServer.get_bus_index("FX volume knob")
var master_volume = 0.8
var music_volume = 1.0
var ambiance_volume = 1.0
var sfx_volume = 1.0

const tile_sound_names = ["space", "glass", "bronze", "pink", "[unused]", "jade", "darkrock"]
func play_tile_sound(sound_name, tile_index):
	play_sound(tile_sound_names[tile_index] + "_" + sound_name)

func play_sound(sound_name):
	var node_path = "audio/" + sound_name
	var audio_stream_player = get_node(node_path)
	if audio_stream_player == null:
		print("cannot find AudioStreamPlayer with node path " + node_path)
	else:
		audio_stream_player.play()

func update_bus_volume(bus_index, volume):
	
	var t = quad_out(volume)
	var vol = lerp( - 80, 0, t)
	AudioServer.set_bus_volume_db(bus_index, vol)



func grid_index(x, y):
	return y * grid_w + x

func in_bounds(x, y):
	return x >= 0 and x < grid_w and y >= 0 and y < grid_h

func compute_bounds(cam_leeway):
	x_min = floor(cam_x / ts) - cam_leeway
	x_max = x_min + cam_w / ts + cam_leeway * 2 + 1
	y_min = floor(cam_y / ts) - cam_leeway
	y_max = y_min + cam_h / ts + cam_leeway * 2 + 1
	x_min = clamp(x_min, 0, grid_w - 1)
	x_max = clamp(x_max, 0, grid_w - 1)
	y_min = clamp(y_min, 0, grid_h - 1)
	y_max = clamp(y_max, 0, grid_h - 1)

var steam_init = false

func _ready():
	steam_init = Steam.is_init()
	
	$audio / music.play()
	$audio / space_rumble.play()
	
	cardinals = [V2i.new( - 1, 0), V2i.new(1, 0), V2i.new(0, - 1), V2i.new(0, 1)]
	symbol_offsets = [V2i.new( - 1, - 1), V2i.new( - 1, 0), V2i.new(0, - 1), V2i.new(0, 0)]
	symbol_offsets_from_tile = [V2i.new(1, 1), V2i.new(1, 0), V2i.new(0, 1), V2i.new(0, 0)]
	
	font = DynamicFont.new()
	font.font_data = font_data
	font.size = font_size
	menu.font = font
	latin_font = DynamicFont.new()
	latin_font.font_data = load("res://font/BOMBARD_.ttf")
	latin_font.size = font_size
	menu.latin_font = latin_font
	
	load_prefs()
	
	
	
	
	init_world()
	
	
	state = S.Menu
	menu.menu = menu.M.Pause
	menu.populate_options()
	
	
	
func save_prefs():
	var f = File.new()
	f.open(prefs_path, File.WRITE)
	f.store_line("version " + current_prefs_version)
	f.store_line("fullscreen " + str(OS.window_fullscreen))
	f.store_line("vsync " + str(OS.vsync_enabled))
	f.store_line("reduce_visual_effects " + str(reduce_visual_effects))
	f.store_line("slow_walking_speed " + str(slow_walking_speed))
	f.store_line("master_volume " + str(master_volume))
	f.store_line("music_volume " + str(music_volume))
	f.store_line("ambiance_volume " + str(ambiance_volume))
	f.store_line("sfx_volume " + str(sfx_volume))
	f.close()
	
func load_prefs():
	var f = File.new()
	if f.file_exists(prefs_path):
		f.open(prefs_path, File.READ)
		while not f.eof_reached():
			var line = f.get_line()
			if len(line) == 0: continue
			var args = line.split(" ")
			if args[0] == "version":
				if args[1] != current_prefs_version:
					print("unrecognized prefs version " + args[1] + ", ignoring/overwriting prefs file")
					break
			elif args[0] == "fullscreen":
				
				
				
				set_fullscreen_true_next = args[1] == "True"
				
			elif args[0] == "vsync":
				OS.vsync_enabled = args[1] == "True"
			elif args[0] == "reduce_visual_effects":
				reduce_visual_effects = args[1] == "True"
				var s = get_node("space_shader")
				s.visible = not reduce_visual_effects;
			elif args[0] == "slow_walking_speed":
				slow_walking_speed = args[1] == "True"
			elif args[0] == "master_volume":
				master_volume = float(args[1])
			elif args[0] == "music_volume":
				music_volume = float(args[1])
			elif args[0] == "ambiance_volume":
				ambiance_volume = float(args[1])
			elif args[0] == "sfx_volume":
				sfx_volume = float(args[1])
			else:
				print("unrecognized item in prefs: " + args[0])
		f.close()
	
	update_bus_volume(master_bus_index, master_volume)
	update_bus_volume(music_bus_index, music_volume)
	update_bus_volume(ambiance_bus_index, ambiance_volume)
	update_bus_volume(sfx_bus_index, sfx_volume)

func init_world():
	num_solved = 0
	win_sound_t = 0
	
	var save_file_path = "user://this_path_should_not_exist"
	if chose_save_file:
		save_file_path = save_file_paths[save_file_num]
	
	
	var f = File.new()
	var save_file_exists = f.file_exists(save_file_path)
	if save_file_exists:
		f.open(save_file_path, File.READ)
		var line = f.get_line()
		var args = line.split(" ")
		
		if args[0] == "version":
			if args[1] != current_save_file_version:
				print("unrecognized save file version " + args[1] + ", ignoring/overwriting save file")
				save_file_exists = false
	f.close()
	f = null
	
	
	f = File.new()
	f.open("res://levels/level.txt", File.READ)
	while not f.eof_reached():
		var line = f.get_line()
		var args = line.split(" ")
		
		if args[0] == "version":
			assert (args[1] == "1")
		elif args[0] == "width":
			grid_w = int(args[1])
		elif args[0] == "height":
			grid_h = int(args[1])
			
			perma_lit.resize(grid_w * grid_h)
			
			tiles_grid = []
			tiles_grid.resize(grid_w * grid_h)
			
			for i in range(tiles_grid.size()):
				tiles_grid[i] = Obj.new()
				perma_lit.set(i, 0)
			actors_grid = []
			actors_grid.resize(grid_w * grid_h)
			symbols_grid = []
			symbols_grid.resize(grid_w * grid_h)
			
			flood_fill_queue.resize(grid_w * grid_h)
			
			actors.clear()
		
		elif args[0] == "tile":
			var x = int(args[1])
			var y = int(args[2])
			var n = int(args[3])
			var obj = tiles_grid[grid_index(x, y)]
			obj.tile = n
			obj.grid_x = x
			obj.grid_y = y
			if n == 2 or n == 5 or n == 6:
				tilemap_shadows.set_cell(x, y, 0, false, false, false, Vector2(0, 0))
		
		elif args[0] == "symbol":
			var x = int(args[1])
			var y = int(args[2])
			var n = int(args[3])
			var symbol = Symbol.new()
			symbol.symbol = n
			symbols_grid[grid_index(x, y)] = symbol
		
		elif args[0] == "actor":
			if not save_file_exists:
				var x = int(args[1])
				var y = int(args[2])
				var n = int(args[3])
				add_actor(x, y, n)
	f.close()
	f = null
	
	
	
	
	for x in range(grid_w):
		for y in range(grid_h):
			var i = grid_index(x, y)
			var obj = tiles_grid[i]
			obj.grid_x = x
			obj.grid_y = y
	
	
	
	if first_world_init:
		visit_count += 1
		for x in range(grid_w):
			for y in range(grid_h):
				var o = tiles_grid[grid_index(x, y)]
				if o.visit_count != visit_count:
					num_puzzles += 1
					flood_fill(x, y, o, "count_components", false, false, true)
	
	
	flood_fill(0, 0, tiles_grid[0], "assign_space")
	
	
	if save_file_exists:
		f = File.new()
		f.open(save_file_path, File.READ)
		while not f.eof_reached():
			var line = f.get_line()
			var args = line.split(" ")
			
			if args[0] == "num_solved":
				num_solved = int(args[1])
			
			elif args[0] == "actor":
				var x = int(args[1])
				var y = int(args[2])
				var n = int(args[3])
				add_actor(x, y, n)
			
			elif args[0] == "lit":
				var all_perma_lit = true
				perma_lit = f.get_buffer(grid_w * grid_h)
				for i in len(perma_lit):
					var o = tiles_grid[i]
					var m = perma_lit[i]
					o.perma_lit = m & 1
					o.up = m & 2
					o.down = m & 4
					o.left = m & 8
					o.right = m & 16
					if not o.perma_lit: all_perma_lit = false
				
				
				if all_perma_lit and num_solved != num_puzzles:
					print("all perma lit fallback")
					num_solved = num_puzzles
				break
		
		f.close()
		f = null
	
	if num_solved == 0:
		hint_wasd_alpha = hint_wasd_alpha_start
	
	scroll_camera()
	
	first_world_init = false

func add_actor(x, y, n):
	var obj = Obj.new()
	obj.grid_x = x
	obj.grid_y = y
	obj.x = x * ts
	obj.y = y * ts
	obj.tile = 6
	obj.is_actor = true
	actors_grid[grid_index(x, y)] = obj
	actors.append(obj)
	if n == 0:
		player = obj
		player_x = x
		player_y = y

func save():
	var save_file_path = save_file_paths[save_file_num]
	
	
	if num_solved == 0:
		var d = Directory.new()
		d.remove(save_file_path)
		return
		
	var f = File.new()
	f.open(save_file_path, File.WRITE)
	
	f.store_line("version " + current_save_file_version)
	f.store_line("num_solved " + str(num_solved))
	for a in actors:
		var n = 1
		if a == player: n = 0
		f.store_line("actor %s %s %s" % [a.grid_x, a.grid_y, n])
	f.store_line("lit")
	f.store_buffer(perma_lit)
	
	f.close()

func scroll_camera():
	
	if not static_cam:
		cam_x = player.x + ts / 2 - cam_w / 2
		cam_y = player.y + ts / 2 - cam_h / 2
	tilemap.position.x = - cam_x
	tilemap.position.y = - cam_y
	tilemap_solid.position.x = - cam_x
	tilemap_solid.position.y = - cam_y
	tilemap_shadows.position.x = - cam_x + ts / 8
	tilemap_shadows.position.y = - cam_y + ts / 8
	$stars.position.x = - cam_x * 0.02
	$stars.position.y = - cam_y * 0.02
	$space_shader.position.x = - cam_x * 0.02
	$space_shader.position.y = - cam_y * 0.02

func _physics_process(_delta):
	if set_fullscreen_true_next:
		set_fullscreen_true_next = false
		OS.window_fullscreen = true
	
	
	update()
	
	
	
	
	
	if true:
		var wow_dt = 0.01
		if player.grid_y < 34 and state != S.Menu:
			wow_bus_lerp_t += wow_dt
		else:
			wow_bus_lerp_t -= wow_dt
		wow_bus_lerp_t = clamp(wow_bus_lerp_t, 0, 1)
		var t = quad_in(wow_bus_lerp_t)
		
		var vol = music_volume * (1 - t)
		vol = clamp(vol, 0, 1)
		update_bus_volume(music_bus_index, vol)
	
	
	if state == S.Idle:
		if Input.is_action_just_pressed("ui_cancel"):
			state = S.Menu
			menu.menu = menu.M.Pause
			menu.populate_options()
			play_sound("menu_click")
	
	
	elif state == S.Menu:
		menu.menu_process()
		return
	
	walk_last = state == S.Walk
	
	if not space_pause_frame_count:
		frame_count += 1
	
	var mouse_screen_pixels = get_global_mouse_position().floor()
	mouse_screen_pixels.x = clamp(mouse_screen_pixels.x, 0, get_viewport_rect().size.x)
	mouse_screen_pixels.y = clamp(mouse_screen_pixels.y, 0, get_viewport_rect().size.y)
	var mouse_world = mouse_screen_pixels + Vector2(cam_x, cam_y)
	var mouse_tile = (mouse_world / ts).floor()
	var x = mouse_tile.x
	var y = mouse_tile.y
	var i = grid_index(x, y)
	var obj = tiles_grid[i]
	
	
	compute_bounds(1)
	
	
	if true:
		for a in actors:
			a.bump_x = 0
			a.bump_y = 0
		
		if not bump_sound_wait:
			bump_sound_wait = true
		else:
			bump_x_prev = 0
			bump_y_prev = 0
	
	
	if state == S.Idle and Input.is_action_pressed("mouseleft"):
		var neighbors
		obj = actors_grid[i]
		if obj:
			neighbors = count_neighbors(x, y, obj.tile)
		else:
			obj = tiles_grid[i]
			neighbors = count_neighbors(x, y, obj.tile)
		
		if neighbors == 1 or neighbors == 0:
			play_tile_sound("start", obj.tile)
			win_sound_t = 0
			state = S.Drag
			drag_tile = obj.tile
			drag_coords.clear()
			drag_coords.append(V2i.new(x, y))
			drag_objs.clear()
			drag_objs.append(obj)
			count_components_tiles.clear()
			
			
			if obj.space:
				for j in range(grid_w * grid_h):
					var o = tiles_grid[j]
					if o.space:
						reset( - 1, - 1, o, false)
			else:
				flood_fill(x, y, obj, "reset")
			
			obj.lit = true
			obj.endpoint = true
			
			
			if neighbors == 1:
				if neighbor_up: obj.up = true
				if neighbor_down: obj.down = true
				if neighbor_left: obj.left = true
				if neighbor_right: obj.right = true
			if neighbors == 0:
				obj.down = true
			
			
			for xx in range(x_min, x_max):
				for yy in range(y_min, y_max):
					var symbol = symbols_grid[grid_index(xx, yy)]
					if symbol:
						symbol.fail_t = 0
			
			
			if drag_tile != 6:
				if obj.perma_lit_just_reset:
					num_solved -= 1
					if num_solved < 0: num_solved = 0
				drag_num_components = 1
			
			else:
				drag_num_components = 0
				visit_count += 1
				
				
				
				
				
				for o in count_components_tiles:
					if o.visit_count != visit_count:
						drag_num_components += 1
						if o.perma_lit_just_reset:
							num_solved -= 1
							if num_solved < 0: num_solved = 0
					flood_fill(o.grid_x, o.grid_y, o, "count_components", false, false)
			
	
	
	if state == S.Drag:
		
		
		var first_coord = drag_coords[0]
		var last_coord = drag_coords[len(drag_coords) - 1]
		if not (x == first_coord.x and y == first_coord.y):
			var dx = x - last_coord.x
			var dy = y - last_coord.y
			if abs(dx) > abs(dy):
				y = last_coord.y
				x = last_coord.x + sign(dx)
			else:
				x = last_coord.x
				y = last_coord.y + sign(dy)
			i = grid_index(x, y)
			obj = tiles_grid[i]
		
		
		if x != last_coord.x or y != last_coord.y:
			
			var second_to_last_coord = null
			if len(drag_coords) >= 2: second_to_last_coord = drag_coords[len(drag_coords) - 2]
			var backtrack = second_to_last_coord != null and x == second_to_last_coord.x and y == second_to_last_coord.y
			
			var dx = x - last_coord.x
			var dy = y - last_coord.y
			var cardinal = (dx == 1 and dy == 0) or (dx == - 1 and dy == 0) or (dx == 0 and dy == 1) or (dx == 0 and dy == - 1)
			
			
			if backtrack:
				play_sound("drag")
				var cut = drag_objs[len(drag_objs) - 1]
				cut.lit = false
				cut.endpoint = false
				cut.left = false
				cut.right = false
				cut.up = false
				cut.down = false
				drag_coords.remove(len(drag_coords) - 1)
				drag_objs.remove(len(drag_objs) - 1)
				obj = drag_objs[len(drag_objs) - 1]
				if len(drag_coords) > 1:
					if dx == - 1: obj.right = false
					if dx == 1: obj.left = false
					if dy == - 1: obj.down = false
					if dy == 1: obj.up = false
			
			
			elif cardinal:
				obj = actors_grid[i]
				var obj_ok
				if obj:
					obj_ok = obj.tile == drag_tile and not obj.lit
				else:
					obj = tiles_grid[i]
					obj_ok = obj.tile == drag_tile and not obj.lit
				
				
				
				
				
				
				if obj_ok:
					play_sound("drag")
					obj.lit = true
					drag_coords.append(V2i.new(x, y))
					drag_objs.append(obj)
					
					
					var prev = drag_objs[len(drag_objs) - 2]
					if dx == 1:
						prev.right = true
						obj.left = true
					elif dx == - 1:
						prev.left = true
						obj.right = true
					elif dy == 1:
						prev.down = true
						obj.up = true
					elif dy == - 1:
						prev.up = true
						obj.down = true
						
					
					if count_neighbors(x, y, drag_tile) == 1:
						play_tile_sound("end", drag_tile)
		
		
		if true:
			for xx in range(x_min, x_max):
				for yy in range(y_min, y_max):
					var ii = grid_index(xx, yy)
					var symbol = symbols_grid[ii]
					if not symbol: continue
					var symbol_last_count = symbol.count
					symbol.count = 0
					for c in symbol_offsets:
						var xc = xx + c.x
						var yc = yy + c.y
						var iii = grid_index(xc, yc)
						var ob = tiles_grid[iii]
						if ob.tile == drag_tile and ob.lit and not ob.perma_lit:
							symbol.count += 1
						ob = actors_grid[iii]
						if ob and ob.lit:
							symbol.count += 1
					
					if symbol.count != symbol_last_count:
						if symbol.count > symbol.symbol:
							if not symbol.red_boop_sound_played:
								play_sound("dot_red")
								symbol.red_boop_sound_played = true
						else:
							play_sound("dot_" + str(symbol.count))
							symbol.red_boop_sound_played = false
		
		
		
		last_coord = drag_coords[len(drag_coords) - 1]
		x = last_coord.x
		y = last_coord.y
		
		var neighbors = count_neighbors(x, y, drag_tile)
		var ending_tile_ok = neighbors == 1 and len(drag_objs) > 1
		
		if ending_tile_ok:
			drag_objs[len(drag_objs) - 1].endpoint = true
		
		
		if Input.is_action_just_released("mouseleft"):
			first_coord = drag_coords[0]
			
			
			ending_tile_ok_for_check_symbol = ending_tile_ok
			if drag_objs[0].space:
				symbols_pass = true
				visit_count += 1
				for s in space_symbols:
					check_symbol(s.x, s.y, null, false)
			else:
				symbols_pass = true
				flood_fill(first_coord.x, first_coord.y, drag_objs[0], "check_symbol")
			
			if ending_tile_ok and symbols_pass:
				
				
				play_sound("win")
				
				var max_win_t = 0
				
				var last_obj = drag_objs[len(drag_objs) - 1]
				
				
				
				
				
				
				var read = []
				var write = []
				
				
				
				for o in drag_objs:
					o.lit = false
				
				
				
				
				read.append(last_obj)
				
				last_obj.lit = false
				last_obj.perma_lit = true
				if not last_obj.is_actor:
					write_perma_lit(grid_index(last_coord.x, last_coord.y), last_obj)
				last_obj.win_t = frame_count + win_fade_duration
				last_obj.active = 0
				
				while true:
					while len(read) > 0:
						
						obj = read[len(read) - 1]
						read.remove(len(read) - 1)
						x = obj.grid_x
						y = obj.grid_y
						i = grid_index(x, y)
						
						
						for c in cardinals:
							var xc = x + c.x
							var yc = y + c.y
							if not in_bounds(xc, yc): continue
							var ic = grid_index(xc, yc)
							var n = tiles_grid[ic]
							if n.tile == drag_tile and not n.perma_lit:
								if not n.up and not n.down and not n.left and not n.right:
									n.up = true
									n.down = true
									n.left = true
									n.right = true
								n.perma_lit = true
								write_perma_lit(ic, n)
								n.win_t = obj.win_t + win_spacing
								max_win_t = max(max_win_t, n.win_t)
								n.active = 0
								write.append(n)
							else:
								n = actors_grid[ic]
								if n and n.tile == drag_tile and not n.perma_lit:
									n.perma_lit = true
									n.win_t = obj.win_t + win_spacing
									max_win_t = max(max_win_t, n.win_t)
									n.active = 0
									write.append(n)
					
					if len(write) == 0:
						break
					else:
						var tmp = write
						write = read
						read = tmp
						write.clear()
						
				
				
				
				
				
				num_solved += drag_num_components
				if num_solved > num_puzzles: num_solved = num_puzzles
				save()
				
				
				if drag_objs[0].space:
					achievements.unlock(achievements.ACH_SPACE)
				if num_solved >= 100:
					achievements.unlock(achievements.ACH_SOME_SOLVED)
				if num_solved >= num_puzzles:
					achievements.unlock(achievements.ACH_ALL_SOLVED)
				
				
				win_sound_tile = drag_tile
				if drag_objs[0].space:
					play_sound("big_space_woosh")
					win_sound_t = 110 * win_spacing
					space_pause_frame_count = true
					space_pause()
				else:
					
					win_sound_t = max_win_t - frame_count - 6
			
			else:
				
				if ending_tile_ok:
					play_sound("fail")
				else:
					play_sound("fail_minor")
				
				
				if drag_objs[0].space:
					fail_red = false
					for j in range(grid_w * grid_h):
						var o = tiles_grid[j]
						if o.space:
							fail( - 1, - 1, o, false)
					if not ending_tile_ok:
						drag_objs[len(drag_objs) - 1].fail_red = true
				else:
					fail_red = false
					flood_fill(first_coord.x, first_coord.y, drag_objs[0], "fail")
					if not ending_tile_ok:
						drag_objs[len(drag_objs) - 1].fail_red = true
					
					
					
				save()
			
			state = S.Idle
	
	
	if state == S.Idle:
		if Input.is_action_pressed("left"):
			if not arrows_input.has(D.Left): arrows_input.append(D.Left)
		else: arrows_input.erase(D.Left)
		if Input.is_action_pressed("right"):
			if not arrows_input.has(D.Right): arrows_input.append(D.Right)
		else: arrows_input.erase(D.Right)
		if Input.is_action_pressed("up"):
			if not arrows_input.has(D.Up): arrows_input.append(D.Up)
		else: arrows_input.erase(D.Up)
		if Input.is_action_pressed("down"):
			if not arrows_input.has(D.Down): arrows_input.append(D.Down)
		else: arrows_input.erase(D.Down)
		
		if len(arrows_input) > 0:
			var dir = arrows_input[len(arrows_input) - 1]
			var dx = 0
			var dy = 0
			if dir == D.Left: dx = - 1
			if dir == D.Right: dx = 1
			if dir == D.Up: dy = - 1
			if dir == D.Down: dy = 1
			
			
			var clear
			moving.clear()
			var xx = player_x
			var yy = player_y
			var hit_space = false
			while true:
				var actor = actors_grid[grid_index(xx, yy)]
				if not actor:
					clear = true
					break
				
				moving.append(actor)
				
				var next_i = grid_index(xx + dx, yy + dy)
				if not walkable(tiles_grid[next_i].tile):
					clear = false
					if tiles_grid[next_i].tile == 0:
						hit_space = true
					break
				
				xx += dx
				yy += dy
				if not in_bounds(xx, yy):
					clear = false
					break
			
			if clear:
				
				state = S.Walk
				walk_dx = dx * ts
				walk_dy = dy * ts
				hint_wasd_pressed = true
				
				
				actors_grid[grid_index(player_x, player_y)] = null
				xx = player_x + dx
				yy = player_y + dy
				for j in range(len(moving)):
					actors_grid[grid_index(xx, yy)] = moving[j]
					xx += dx
					yy += dy
				
				
				xx = player_x - dx
				yy = player_y - dy
				while true:
					var actor = actors_grid[grid_index(xx, yy)]
					if not actor: break
					
					actors_grid[grid_index(xx, yy)] = null
					actors_grid[grid_index(xx + dx, yy + dy)] = actor
					moving.append(actor)
					
					xx -= dx
					yy -= dy
					
					
					break
				
				for m in moving:
					m.grid_x += dx
					m.grid_y += dy
				
				player_x += dx
				player_y += dy
			
			else:
				
				xx = player_x - dx
				yy = player_y - dy
				while true:
					var actor = actors_grid[grid_index(xx, yy)]
					if not actor: break
					moving.append(actor)
					xx -= dx
					yy -= dy
					
					break
				
				for m in moving:
					m.bump_x = dx * 4
					m.bump_y = dy * 4
				
				if (bump_x_prev != dx or bump_y_prev != dy) and not hit_space:
					play_sound("walk_bump")
				bump_x_prev = dx
				bump_y_prev = dy
				bump_sound_wait = false
			
	
	var just_stopped_walking = false
	if state == S.Walk:
		var dx = 0
		var dy = 0
		if slow_walking_speed:
			dx = sign(walk_dx) * walk_speed_slow
			dy = sign(walk_dy) * walk_speed_slow
		else:
			dx = sign(walk_dx) * walk_speed_normal
			dy = sign(walk_dy) * walk_speed_normal
		for m in moving:
			m.x += dx
			m.y += dy
		walk_dx -= dx
		walk_dy -= dy
		if walk_dx == 0 and walk_dy == 0:
			state = S.Idle
			
			
			just_stopped_walking = true
	
	scroll_camera()
	
	
	if true:
		
		
		
		
		
		
		
		if hint_wasd_pressed:
			hint_wasd_alpha -= 0.02
		
		
		
		if hint_cursor_state == 0:
			if hint_cursor_alpha < 1:
				hint_cursor_alpha += 0.1
			else:
				hint_cursor_state = 1
		
		elif hint_cursor_state == 1:
			hint_cursor_t += 1
			if hint_cursor_t == 10:
				hint_cursor_state = 2
				hint_cursor_t = 0
		
		elif hint_cursor_state == 2:
			hint_cursor_y += 3
			var y_target = hint_cursor_y_start + ts * 3
			if hint_cursor_y >= y_target:
				hint_cursor_y = y_target
				hint_cursor_state = 3
				hint_cursor_t = 0
			
			
			
			
			
			
			
		
		
		elif hint_cursor_state == 3:
			hint_cursor_t += 1
			if hint_cursor_t == 10:
				hint_cursor_state = 4
				hint_cursor_t = 0
		
		elif hint_cursor_state == 4:
			if hint_cursor_alpha > 0:
				hint_cursor_alpha -= 0.1
				if hint_cursor_alpha < 0:
					hint_cursor_alpha = 0
			else:
				hint_cursor_alpha = 0
				hint_cursor_state = 0
				hint_cursor_t = 0
				hint_cursor_x = hint_cursor_x_start
				hint_cursor_y = hint_cursor_y_start
	
	
	if true:
		
		
		var walking = state == S.Walk or (player.bump_x != 0 or player.bump_y != 0)
		if walking and not walk_sound_playing:
			walk_sound_playing = true
			$audio / walk.play()
		elif not walking and walk_sound_playing and not just_stopped_walking:
			walk_sound_playing = false
			$audio / walk.stop()
			play_sound("walk_stop")
			
		
		var pushing = state == S.Walk and len(moving) > 1
		if pushing and not push_sound_playing:
			push_sound_playing = true
			$audio / rock_push.play()
			$audio / rock_push.seek(rng.randf_range(0, $audio / rock_push.stream.get_length()))
		elif not pushing and push_sound_playing and not just_stopped_walking:
			push_sound_playing = false
			$audio / rock_push.stop()
			
		
		if win_sound_t > 0:
			win_sound_t -= 1
			if int(win_sound_t) % win_spacing == 0:
				
				play_sound("win_rapid")

var neighbor_up = false
var neighbor_down = false
var neighbor_left = false
var neighbor_right = false
func count_neighbors(x, y, tile):
	var neighbors = 0
	neighbor_up = false
	neighbor_down = false
	neighbor_left = false
	neighbor_right = false
	
	for c in cardinals:
		var xc = x + c.x
		var yc = y + c.y
		var i = grid_index(xc, yc)
		
		var obj = actors_grid[i]
		if obj:
			if obj.tile == tile:
				neighbors += 1
				if c.y == - 1: neighbor_up = true
				elif c.y == 1: neighbor_down = true
				elif c.x == - 1: neighbor_left = true
				elif c.x == 1: neighbor_right = true
		else:
			if tiles_grid[i].tile == tile:
				neighbors += 1
				if c.y == - 1: neighbor_up = true
				elif c.y == 1: neighbor_down = true
				elif c.x == - 1: neighbor_left = true
				elif c.x == 1: neighbor_right = true
	
	return neighbors

var queue_length
var flood_fill_queue: Array
func flood_fill(x, y, start_obj, fun, cross_actors = true, increment_visit_count = true, decrement_outside_tiles = false):
	
	
	if start_obj.tile != 6:
		cross_actors = false
	
	var flood_fill_tile = start_obj.tile
	if increment_visit_count: visit_count += 1
	
	start_obj.visit_count = visit_count
	flood_fill_queue[0] = start_obj
	queue_length = 1
	
	while queue_length > 0:
		queue_length -= 1
		var obj = flood_fill_queue[queue_length]
		x = obj.grid_x
		y = obj.grid_y
		
		if obj.tile == flood_fill_tile:
			call(fun, x, y, obj, obj.is_actor)
		elif not cross_actors:
			continue
		else:
			if decrement_outside_tiles:
				obj.visit_count -= 1
			obj = actors_grid[grid_index(x, y)]
			if obj and obj.tile == flood_fill_tile:
				call(fun, x, y, obj, true)
			else:
				continue
		
		
		if x > 0:
			var xc = x - 1
			var yc = y
			var o = tiles_grid[grid_index(xc, yc)]
			if (o.tile == flood_fill_tile or cross_actors) and o.visit_count != visit_count:
				o.visit_count = visit_count
				
				flood_fill_queue[queue_length] = o
				queue_length += 1
		if x < grid_w - 1:
			var xc = x + 1
			var yc = y
			var o = tiles_grid[grid_index(xc, yc)]
			if (o.tile == flood_fill_tile or cross_actors) and o.visit_count != visit_count:
				o.visit_count = visit_count
				
				flood_fill_queue[queue_length] = o
				queue_length += 1
		if y > 0:
			var xc = x
			var yc = y - 1
			var o = tiles_grid[grid_index(xc, yc)]
			if (o.tile == flood_fill_tile or cross_actors) and o.visit_count != visit_count:
				o.visit_count = visit_count
				
				flood_fill_queue[queue_length] = o
				queue_length += 1
		if y < grid_h - 1:
			var xc = x
			var yc = y + 1
			var o = tiles_grid[grid_index(xc, yc)]
			if (o.tile == flood_fill_tile or cross_actors) and o.visit_count != visit_count:
				o.visit_count = visit_count
				
				flood_fill_queue[queue_length] = o
				queue_length += 1

var visit_count = 0
func visit_count_check(obj):
	if obj.visit_count != visit_count:
		obj.visit_count = visit_count
		return true
	return false

func reset(x, y, obj, is_actor):
	obj.perma_lit_just_reset = not is_actor and obj.perma_lit
	if obj.perma_lit_just_reset:
		perma_lit[grid_index(x, y)] = false
	if obj.tile == 6 and not is_actor:
		count_components_tiles.append(obj)
	obj.perma_lit = false
	obj.endpoint = false
	obj.left = false
	obj.right = false
	obj.up = false
	obj.down = false
	obj.active = 1
	obj.win_t = 0
	obj.fail_t = 0

var fail_red
func fail(_x, _y, obj, _is_actor):
	obj.lit = false
	
	obj.active = 0
	obj.fail_t = frame_count + fail_duration
	obj.fail_red = fail_red


var symbols_pass
var ending_tile_ok_for_check_symbol
func check_symbol(x, y, _obj, _is_actor):
	for c in symbol_offsets_from_tile:
		var xc = c.x + x
		var yc = c.y + y
		if in_bounds(xc, yc):
			var i = grid_index(xc, yc)
			var symbol = symbols_grid[i]
			if symbol and visit_count_check(symbol):
				if symbol.count != symbol.symbol:
					if ending_tile_ok_for_check_symbol:
						symbols_pass = false
						symbol.fail_t = frame_count + fail_duration
				symbol.count = 0
	







var count_components_tiles: Array
func count_components(_x, _y, _obj, _is_actor):
	pass

func assign_space(x, y, obj, _is_actor):
	obj.space = true
	var symbol = symbols_grid[grid_index(x, y)]
	if symbol:
		space_symbols.append(V2i.new(x, y))

func write_perma_lit(i, obj):
	perma_lit[i] = 1 | (int(obj.up) << 1) | (int(obj.down) << 2) | (int(obj.left) << 3) | (int(obj.right) << 4)

func space_pause():
	yield(get_tree(), "idle_frame")
	yield(get_tree(), "idle_frame")
	space_pause_frame_count = false

func _draw():
	
	
	
	compute_bounds(0)
	
	
	for x in range(x_min, x_max):
		for y in range(y_min, y_max):
			var obj = tiles_grid[grid_index(x, y)]
			if obj.tile == 1 or obj.tile == 3:
				var screen_x = x * ts - cam_x
				var screen_y = y * ts - cam_y
				draw_obj(screen_x, screen_y, obj, false)
	
	
	
	if false:
		for x in range(x_min, x_max):
			for y in range(y_min, y_max):
				var obj = tiles_grid[grid_index(x, y)]
				if not (obj.tile == 0 or obj.tile == 1 or obj.tile == 3):
					var screen_x = x * ts - cam_x
					var screen_y = y * ts - cam_y
					
					draw_texture_rect_region(shadows_texture, 
							Rect2(screen_x, screen_y, ts * 2, ts * 2), 
							Rect2(0, 0, ts * 2, ts * 2), 
							Color.white)
	
	
	for x in range(x_min, x_max):
		for y in range(y_min, y_max):
			var obj = tiles_grid[grid_index(x, y)]
			if not (obj.tile == 1 or obj.tile == 3):
				var screen_x = x * ts - cam_x
				var screen_y = y * ts - cam_y
				draw_obj(screen_x, screen_y, obj, false)
	
	
	for obj in actors:
		draw_obj(obj.x - cam_x + obj.bump_x, obj.y - cam_y + obj.bump_y, obj, true)
				
	
	if true:
		for x in range(x_min, x_max):
			for y in range(y_min, y_max):
				var symbol = symbols_grid[grid_index(x, y)]
				if symbol:
					draw_texture_rect_region(symbols_texture, 
							Rect2(x * ts - ts / 2 - cam_x, y * ts - ts / 2 - cam_y, ts, ts), 
							Rect2(symbol.symbol * ts, symbol.count * ts, ts, ts))
					if symbol.fail_t > frame_count:
						draw_texture_rect_region(symbols_texture, 
							Rect2(x * ts - ts / 2 - cam_x, y * ts - ts / 2 - cam_y, ts, ts), 
							Rect2(symbol.symbol * ts, 0, ts, ts), 
							
							
							
							Color(1, 0, 0, (symbol.fail_t - frame_count) / (fail_duration / 4)))
	
	
	if num_solved > 0:
		var bar_w = 384 * 2
		var bar_h = 64
		var bar_x = 16
		var bar_y = cam_h - bar_h - 16
		var bar_thick = 8
		draw_rect(Rect2(bar_x, bar_y, bar_w, bar_thick), Color.white)
		draw_rect(Rect2(bar_x, bar_y + bar_h - bar_thick, bar_w, bar_thick), Color.white)
		draw_rect(Rect2(bar_x, bar_y, bar_thick, bar_h), Color.white)
		draw_rect(Rect2(bar_x + bar_w - bar_thick, bar_y, bar_thick, bar_h), Color.white)
		
		var fill_w = lerp(0, bar_w - bar_thick * 2, float(num_solved) / num_puzzles)
		draw_rect(Rect2(bar_x + bar_thick, bar_y + bar_thick, fill_w, bar_h - bar_thick * 2), Color.white)
	
		
		var puzzle_str = str(num_solved)
		
		puzzle_str += "/" + str(num_puzzles)
		draw_string(font, Vector2(bar_x, bar_y - 30), puzzle_str)
		
		if num_solved >= num_puzzles:
			draw_string(font, Vector2(bar_x, bar_y - 90), "恭喜通关！感谢游玩！ :)")
	
	
	
	
	
	
	if num_solved == 0 and (state == S.Idle or state == S.Walk or state == S.Drag):
		var color
		var cy = hint_cursor_y
		if hint_cursor_dark:
			
			color = Color(1, 1, 1, hint_cursor_alpha)
			cy += 6
		else:
			color = Color(1, 1, 1, hint_cursor_alpha)
		draw_texture_rect(hint_cursor_texture, 
				Rect2(floor(hint_cursor_x) - cam_x, floor(cy) - cam_y, 80, 80), 
				false, color)
				
	
	if num_solved == 0 and hint_wasd_alpha > 0 and state != S.Menu:
		var xc = player.x - cam_x + 16
		var yc = player.y - cam_y + 56
		var color = Color(1, 1, 1, hint_wasd_alpha)
		draw_string(latin_font, Vector2(xc, yc - ts), "W", color)
		draw_string(latin_font, Vector2(xc, yc + ts), "S", color)
		draw_string(latin_font, Vector2(xc - ts, yc), "A", color)
		draw_string(latin_font, Vector2(xc + ts, yc), "D", color)
		
	
	
	
		
	
	
	

func draw_obj(screen_x, screen_y, obj, is_actor):
	
	
	var x_src = obj.tile * ts
	var y_src = 0
	var w = ts
	var h = ts
	var transpose = false
	var flip_x = false
	var flip_y = false
	var tx = obj.tile
	var ty = 0
	
	var fail = obj.fail_t > frame_count and (obj.left or obj.right or obj.up or obj.down)
	
	
	if obj.tile == 1:
		tx = 7 + obj.grid_x % 2
		ty = 0 + obj.grid_y % 2
		x_src = tx * ts
		y_src = ty * ts
	if obj.tile == 3:
		tx = 7 + obj.grid_x % 2
		ty = 2 + obj.grid_y % 2
		x_src = tx * ts
		y_src = ty * ts
	
	
	
	
	
	
	
	
	
	
	
	if not obj.lit:
		if is_actor:
			var walk = obj == player and (state == S.Walk or walk_last or (obj.bump_x != 0 or obj.bump_y != 0))
			if walk:
				
				draw_texture_rect_region(actors_texture, 
					Rect2(screen_x, screen_y, ts, ts), 
					Rect2(1 * ts, (frame_count / 6 % 2) * ts, ts, ts))
				screen_y -= ts / 8
			
			
			draw_texture_rect_region(actors_texture, 
				Rect2(screen_x, screen_y, ts, ts), 
				Rect2(0, 0, ts, ts))
			
			
			
			
			
			
		else:
			var tm = tilemap
			if obj.tile == 2 or obj.tile == 5 or obj.tile == 6: tm = tilemap_solid
			tm.set_cell(obj.grid_x, obj.grid_y, 0, false, false, false, Vector2(obj.tile, 0))
			
			
			
			
			
		
		
		
		
	
	
	
	if obj.lit or (obj.perma_lit and obj.win_t - frame_count <= win_fade_duration) or (obj.perma_lit and (obj.left or obj.right or obj.up or obj.down)) or fail:
		var sum = 0
		if obj.left: sum += 1
		if obj.right: sum += 1
		if obj.up: sum += 1
		if obj.down: sum += 1
		
		
		if sum == 0 or sum == 1 or sum == 2 or sum == 3:
			x_src = obj.tile * ts
			y_src = 0
			tx = obj.tile
			ty = 0
		
		if sum == 0:
			y_src = 1 * ts
			ty = 1
		elif sum == 1:
			
			if obj.endpoint or obj.perma_lit:
				y_src = 2 * ts
				ty = 2
				if obj.left:
					pass
				elif obj.right:
					w = - ts
					flip_x = true
				elif obj.up:
					transpose = true
				elif obj.down:
					transpose = true
					h = - ts
					flip_y = true
			else:
				if obj.left or obj.right:
					y_src = 3 * ts
					ty = 3
				else:
					y_src = 3 * ts
					ty = 3
					transpose = true
		elif sum == 2:
			if obj.left and obj.right:
				y_src = 3 * ts
				ty = 3
			elif obj.up and obj.down:
				y_src = 3 * ts
				ty = 3
				transpose = true
			elif obj.left and obj.up:
				y_src = 4 * ts
				ty = 4
			elif obj.left and obj.down:
				y_src = 4 * ts
				ty = 4
				h = - ts
				flip_y = true
			elif obj.right and obj.up:
				y_src = 4 * ts
				ty = 4
				w = - ts
				flip_x = true
			elif obj.right and obj.down:
				y_src = 4 * ts
				ty = 4
				w = - ts
				h = - ts
				flip_x = true
				flip_y = true
	
	var alpha = 1
	if fail:
		
		
		
		
		alpha = min((obj.fail_t - frame_count) / (fail_duration / 4), 1) * 1
		
	
	
	if obj.perma_lit and obj.up and obj.down and obj.left and obj.right and obj.win_t - frame_count <= win_fade_duration:
		x_src = obj.tile * ts
		y_src = 5 * ts
		tx = obj.tile
		ty = 5
	
	
	if obj.lit or not is_actor:
		if is_actor:
			
			
			
			draw_texture_rect_region(tiles_texture, 
			Rect2(screen_x, screen_y, ts, ts), 
			Rect2(x_src, y_src, w, h), 
			Color(1, 1, 1, alpha), 
			transpose)
		else:
			var tm = tilemap
			if obj.tile == 2 or obj.tile == 5 or obj.tile == 6: tm = tilemap_solid
			tm.set_cell(obj.grid_x, obj.grid_y, 0, flip_x, flip_y, transpose, Vector2(tx, ty))
	
	
	
	
	if fail and obj.fail_red:
		
		draw_texture_rect_region(tiles_texture, 
			Rect2(screen_x, screen_y, ts, ts), 
			Rect2(9 * ts, y_src, w, h), 
			Color(1, 1, 1, alpha), 
			transpose)
	
	
	if (obj.active > 0 or obj.perma_lit):
		draw_rect(Rect2(screen_x, screen_y, ts, ts), Color(1, 1, 1, obj.active * 0.1))
	
	
	if obj.perma_lit:
		var d = obj.win_t - frame_count
		if d >= 0 and d <= win_fade_duration:
			var t = d / win_fade_duration
			alpha = quad_out(t) * 0.3
			draw_rect(Rect2(screen_x, screen_y, ts, ts), Color(1, 1, 1, alpha))
	
	
	
	

func walkable(tile):
	return tile == 1 or tile == 3

func quad_in(x):
	return x * x

func quad_out(x):
	return x * (2 - x)
	
func quad_oscillate(x):
	x *= 4
	if x < 1:
		return quad_in(x) * 0.5
	elif x < 2:
		return 0.5 + quad_out(x - 1) * 0.5
	elif x < 3:
		return 1 - quad_in(x - 2) * 0.5
	else:
		return 0.5 - quad_out(x - 3) * 0.5















